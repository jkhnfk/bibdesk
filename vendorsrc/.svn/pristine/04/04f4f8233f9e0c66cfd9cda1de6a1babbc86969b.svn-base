//
//  FVIcon_Private.m
//  FileView
//
//  Created by Adam Maxwell on 2/26/08.
/*
 This software is Copyright (c) 2007
 Adam Maxwell. All rights reserved.
 
 Redistribution and use in source and binary forms, with or without
 modification, are permitted provided that the following conditions
 are met:
 
 - Redistributions of source code must retain the above copyright
 notice, this list of conditions and the following disclaimer.
 
 - Redistributions in binary form must reproduce the above copyright
 notice, this list of conditions and the following disclaimer in
 the documentation and/or other materials provided with the
 distribution.
 
 - Neither the name of Adam Maxwell nor the names of any
 contributors may be used to endorse or promote products derived
 from this software without specific prior written permission.
 
 THIS SOFTWARE IS PROVIDED BY THE COPYRIGHT HOLDERS AND CONTRIBUTORS
 "AS IS" AND ANY EXPRESS OR IMPLIED WARRANTIES, INCLUDING, BUT NOT
 LIMITED TO, THE IMPLIED WARRANTIES OF MERCHANTABILITY AND FITNESS FOR
 A PARTICULAR PURPOSE ARE DISCLAIMED. IN NO EVENT SHALL THE COPYRIGHT
 OWNER OR CONTRIBUTORS BE LIABLE FOR ANY DIRECT, INDIRECT, INCIDENTAL,
 SPECIAL, EXEMPLARY, OR CONSEQUENTIAL DAMAGES (INCLUDING, BUT NOT
 LIMITED TO, PROCUREMENT OF SUBSTITUTE GOODS OR SERVICES; LOSS OF USE,
 DATA, OR PROFITS; OR BUSINESS INTERRUPTION) HOWEVER CAUSED AND ON ANY
 THEORY OF LIABILITY, WHETHER IN CONTRACT, STRICT LIABILITY, OR TORT
 (INCLUDING NEGLIGENCE OR OTHERWISE) ARISING IN ANY WAY OUT OF THE USE
 OF THIS SOFTWARE, EVEN IF ADVISED OF THE POSSIBILITY OF SUCH DAMAGE.
 */

#import "FVIcon_Private.h"
#import "FVPlaceholderImage.h"
#import "FVAliasBadge.h"

#import <objc/runtime.h>

#if !defined(MAC_OS_X_VERSION_10_7) || MAC_OS_X_VERSION_MAX_ALLOWED < MAC_OS_X_VERSION_10_7

@interface NSScreen (FVLionDeclarations)
- (CGFloat)backingScaleFactor;
@end

#endif

@interface _FVQueuedKeys : NSObject
{
    NSCountedSet   *_keys;
    pthread_mutex_t _keyLock;
    pthread_cond_t  _keyCondition;
}
- (void)startRenderingForKey:(id)aKey;
- (void)stopRenderingForKey:(id)aKey;
@end


@implementation FVIcon (Private)

// key = Class, object = _FVQueuedKeys
static CFDictionaryRef _queuedKeysByClass = NULL;

// Walk the runtime's class list and get all subclasses of FVIcon, then add an _FVQueuedKeys instance to _queuedKeysByClass for each subclass.  This avoids adding them lazily, which would require locking around the dictionary, but also means that all classes must be loaded by this time.  Since +initialize is pretty late, and bundles are loaded first, this assumption is safe.
+ (void)_processIconSubclasses
{
    int numClasses = objc_getClassList(NULL, 0);
    
    CFMutableDictionaryRef queuedKeysByClass;
    queuedKeysByClass = CFDictionaryCreateMutable(NULL, 0, NULL, &kCFTypeDictionaryValueCallBacks);
    
    if (numClasses > 0) {
        Class *classes = (Class *)NSZoneCalloc(NULL, numClasses, sizeof(Class));
        numClasses = objc_getClassList(classes, numClasses);
        
        Class FVIconClass = [FVIcon self];
        int classIndex;
        
        for (classIndex = 0; classIndex < numClasses; classIndex++) {
            Class aClass = classes[classIndex];
            Class superClass = class_getSuperclass(aClass);
            
            while (Nil != superClass) {

                if (superClass == FVIconClass) {
                    _FVQueuedKeys *qkeys = [_FVQueuedKeys new];
                    CFDictionaryAddValue(queuedKeysByClass, (__bridge void *)aClass, (__bridge void *)qkeys);
                    break;
                }
                superClass = class_getSuperclass(superClass);
            }
        }
        NSZoneFree(NULL, classes);
    }
    _queuedKeysByClass = CFDictionaryCreateCopy(CFGetAllocator(queuedKeysByClass), queuedKeysByClass);
    CFRelease(queuedKeysByClass);
}

+ (void)_initializeCategory;
{
    static bool didInit = false;
    NSAssert(false == didInit, @"attempt to initialize category again");
    didInit = true;    

    // This is called /after/ +[FVIcon initialize] has set up statics and loaded the Leopard bundle, so all subclasses should be available by now.  If a plugin architecture is ever implemented, the class will have to register for NSBundleDidLoadNotification and add new classes.
    [self _processIconSubclasses];
    
    if ([NSScreen instancesRespondToSelector:@selector(backingScaleFactor)] &&
        NO == [[NSUserDefaults standardUserDefaults] boolForKey:@"FVDisableHighResolutionIcons"]) {
        for (NSScreen *screen in [NSScreen screens]) {
            if ([screen backingScaleFactor] >= 2.0) {
                FVDefaultScale = 2.0;
                break;
            }
        }
    }
}

+ (void)_startRenderingForKey:(id)aKey;
{
    _FVQueuedKeys *qkeys = [(__bridge NSDictionary *)_queuedKeysByClass objectForKey:self];
    NSParameterAssert(nil != qkeys);
    [qkeys startRenderingForKey:aKey];
}

+ (void)_stopRenderingForKey:(id)aKey;
{
    _FVQueuedKeys *qkeys = [(__bridge NSDictionary *)_queuedKeysByClass objectForKey:self];
    NSParameterAssert(nil != qkeys);
    [qkeys stopRenderingForKey:aKey];   
}

- (void)_badgeIconInRect:(NSRect)dstRect ofContext:(CGContextRef)context;
{
    CGContextSaveGState(context);
    CGContextSetShadowWithColor(context, CGSizeZero, 0, NULL);
    CGContextDrawLayerInRect(context, NSRectToCGRect(dstRect), [FVAliasBadge aliasBadgeWithSize:dstRect.size]);
    CGContextRestoreGState(context);
}

- (void)_drawImage:(CGImageRef)image inRect:(NSRect)dstRect ofContext:(CGContextRef)context
{
    NSRect drawRect = FVDrawingRectForRectInContext(dstRect, FVCGImageSize(image), context);
    CGContextDrawImage(context, NSRectToCGRect(drawRect), image);
}

- (void)_drawPlaceholderInRect:(NSRect)dstRect ofContext:(CGContextRef)context
{
    CGContextSaveGState(context);
    CGContextSetShadowWithColor(context, CGSizeZero, 0, NULL);
    CGContextDrawLayerInRect(context, NSRectToCGRect(dstRect), [FVPlaceholderImage placeholderWithSize:dstRect.size]);
    CGContextRestoreGState(context);
}

@end

#pragma mark Image sizing

bool FVShouldDrawFullImageWithThumbnailSize(const NSSize desiredSize, const NSSize thumbnailSize)
{
    return (desiredSize.height > 1.4 * thumbnailSize.height || desiredSize.width > 1.4 * thumbnailSize.width);
}

NSSize FVSizeForRectInContext(const NSRect rect, CGContextRef context)
{
    CGSize size = CGRectApplyAffineTransform(NSRectToCGRect(rect), CGContextGetCTM(context)).size;
    return NSMakeSize(fabs(size.width), fabs(size.height));
}

// handles centering and aspect ratio, since most of our icons have weird sizes, but they'll be drawn in a square box
NSRect FVDrawingRectForRectInContext(const NSRect rect, const NSSize size, CGContextRef context)
{
    // for empty rect, use a 1:1 aspect; should never happen
    CGFloat dx = 0.0, dy = 0.0;
    CGFloat ratio = (size.width <= 0 || size.height <= 0) ? 1.0 : size.width / size.height;
    if (NSWidth(rect) < NSHeight(rect) * ratio)
        dy = (NSHeight(rect) - NSWidth(rect) / ratio) / 2.0;
    else
        dx = (NSWidth(rect) - NSHeight(rect) * ratio) / 2.0;
    
    CGRect dstRect = CGRectInset(NSRectToCGRect(rect), dx, dy);
    
    // The view uses centerScanRect:, which should be correct for resolution independence.  It's just annoying to return lots of decimals here.
    // The CTM should transform from user space to pixels space.
    CGAffineTransform t = CGContextGetCTM(context);
    dstRect = CGRectApplyAffineTransform(dstRect, t);
    dstRect = CGRectIntegral(dstRect);
    dstRect = CGRectApplyAffineTransform(dstRect, CGAffineTransformInvert(t));
    
    return NSRectFromCGRect(dstRect);
}

// these are compromises based on memory constraints and readability at high magnification
const CGFloat FVMaxThumbnailDimension = 200.0;
const CGFloat FVMaxImageDimension     = 512.0;

/*
 Global variables are evil, but NSPrintInfo and CUPS are more evil.  Since NSPrintInfo must be used from the main thread and it can block for a long time in +initialize if CUPS is jacked up, we'll just assume some values since the main need is to have page-like proportions.  The default for CGPDFContextCreate is 612x792 pts, and NSPrintInfo on my system has 1" left and 1.25" top margins.
 */
const CGFloat FVDefaultPaperWidth = 612.0;
const CGFloat FVDefaultPaperHeight = 792.0;
const CGFloat FVSideMargin      = 72.0;
const CGFloat FVTopMargin       = 90.0;

CGFloat FVDefaultScale = 1.0;

// used to constrain thumbnail size for huge pages
static inline bool __FVIconLimitSize(NSSize *size, CGFloat maxDimension)
{
    CGFloat dimension = fmax(size->width, size->height);
    if (dimension <= maxDimension)
        return false;
    
    size->width = round(size->width * maxDimension / dimension);
    size->height = round(size->height * maxDimension / dimension);
    return true;
}

// used to constrain thumbnail size for huge pages
bool FVIconLimitThumbnailSize(NSSize *size)
{
    return __FVIconLimitSize(size, FVMaxThumbnailDimension * FVDefaultScale);
}

bool FVIconLimitFullImageSize(NSSize *size)
{
    return __FVIconLimitSize(size, FVMaxImageDimension * FVDefaultScale);
}

CGImageRef FVCreateResampledThumbnail(CGImageRef image)
{
    NSSize size = FVCGImageSize(image);
    return (FVIconLimitThumbnailSize(&size) || FVImageIsIncompatible(image)) ? FVCreateResampledImageOfSize(image, size) : CGImageRetain(image);
}

CGImageRef FVCreateResampledFullImage(CGImageRef image)
{
    NSSize size = FVCGImageSize(image);
    return (FVIconLimitFullImageSize(&size) || FVImageIsIncompatible(image)) ? FVCreateResampledImageOfSize(image, size) : CGImageRetain(image);    
}

#pragma mark -

@implementation _FVQueuedKeys

- (id)init
{
    self = [super init];
    if (self) {
        _keys = [NSCountedSet new];
        pthread_mutex_init(&_keyLock, NULL);
        pthread_cond_init(&_keyCondition, NULL);
    }
    return self;
}

- (void)dealloc
{
    pthread_mutex_destroy(&_keyLock);
    pthread_cond_destroy(&_keyCondition);
}

- (void)startRenderingForKey:(id)aKey
{
    int ret = 0;
    pthread_mutex_lock(&_keyLock);
    // block this thread while the key we need is being rendered
    while ([_keys countForObject:aKey] > 0 && 0 == ret) {
        ret = pthread_cond_wait(&_keyCondition, &_keyLock);
    }
    [_keys addObject:aKey];
    pthread_mutex_unlock(&_keyLock);
}

- (void)stopRenderingForKey:(id)aKey
{
    pthread_mutex_lock(&_keyLock);
    // there should be only a single instance rendering at any given time
    FVAPIParameterAssert([_keys countForObject:aKey] == 1);
    [_keys removeObject:aKey];
    pthread_mutex_unlock(&_keyLock);
    // wake up any threads waiting in startRenderingForKey:
    pthread_cond_broadcast(&_keyCondition);
}

@end

