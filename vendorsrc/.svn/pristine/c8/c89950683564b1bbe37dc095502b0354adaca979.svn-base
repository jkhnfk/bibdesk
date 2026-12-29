//
//  FVImageIcon.m
//  FileView
//
//  Created by Adam Maxwell on 10/21/07.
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

#import "FVImageIcon.h"
#import "FVFinderIcon.h"

@implementation FVImageIcon

static CFDictionaryRef _imsrcOptions = NULL;

+ (void)initialize
{
    FVINITIALIZE(FVImageIcon);
    _imsrcOptions = CFDictionaryCreate(NULL, (const void **)&kCGImageSourceShouldAllowFloat, (const void **)&kCFBooleanTrue, 1, &kCFTypeDictionaryKeyCallBacks, &kCFTypeDictionaryValueCallBacks);
}

+ (BOOL)canInitWithURL:(NSURL *)aURL withType:(NSString *)type
{
    NSParameterAssert(type);
    
    if (false == UTTypeConformsTo((__bridge CFStringRef)type, kUTTypeImage))
        return NO;
    
    // should never be called in this case, but ImageIO lies about support for PDF rdar://problem/5447874
    if (UTTypeEqual((__bridge CFStringRef)type, kUTTypePDF)) return NO;
    
    static NSArray *types = nil;
    if (types == nil) {
        types = (NSArray *)CFBridgingRelease(CGImageSourceCopyTypeIdentifiers());
    }
    
    return [types containsObject:type];
}

- (id)initWithURL:(NSURL *)aURL drawsLinkBadge:(BOOL)drawsLinkBadge
{
    self = [super initWithURL:aURL drawsLinkBadge:drawsLinkBadge];
    if (self) {
        
        _fullImage = NULL;
        _thumbnail = NULL;
        _thumbnailSize = NSZeroSize;

        // QTMovie fails regularly, and I've also seen a few images that ImageIO won't load; this avoids looping trying to render them
        _fallbackIcon = nil;
        _loadFailed = NO;
    }
    return self;
}

- (void)dealloc
{
    CGImageRelease(_thumbnail);
    CGImageRelease(_fullImage);
}

- (BOOL)canReleaseResources;
{
    return NULL != _fullImage || NULL != _thumbnail || [_fallbackIcon canReleaseResources];
}

- (void)releaseResources
{
    [self lock];
    CGImageRelease(_fullImage);
    _fullImage = NULL;
    CGImageRelease(_thumbnail);
    _thumbnail = NULL;
    [_fallbackIcon releaseResources];
    [self unlock];
}

- (void)recache;
{
    [FVCGImageCache invalidateCachesForKey:_cacheKey];
    [self releaseResources];
}

- (BOOL)needsRenderForSize:(NSSize)size
{
    // faster without trylock... why?
    // trylock needed for scrolling, though
    BOOL needsRender = NO;
    if ([self tryLock]) {
        if (_loadFailed)
            needsRender = [_fallbackIcon needsRenderForSize:size];
        else if (FVShouldDrawFullImageWithThumbnailSize(size, _thumbnailSize))
            needsRender = (NULL == _fullImage);
        else
            needsRender = (NULL == _thumbnail);
        [self unlock];
    }
    return needsRender;
}

// overridden by subclasses to provide their own source image
// if isFullSize is set to YES, the result can be used for _fullImage without resampling
- (CGImageRef)_copySourceImageAtFullSize:(BOOL *)isFullSize {
    CGImageRef image = NULL;
    NSData *imageData = [[NSData alloc] initWithContentsOfURL:_fileURL options:NSDataReadingUncached error:NULL];

    if (imageData) {
        CGImageSourceRef src = CGImageSourceCreateWithData((__bridge CFDataRef)imageData, _imsrcOptions);
        if (src) {
            if (CGImageSourceGetCount(src) > 0)
                image = CGImageSourceCreateImageAtIndex(src, 0, _imsrcOptions);
            CFRelease(src);
        }
    }
    
    *isFullSize = NO;
    
    return image;
}

- (void)renderForSize:(NSSize)size
{      
    [[self class] _startRenderingForKey:_cacheKey];

    [self lock];
    
    if ([NSThread instancesRespondToSelector:@selector(setName:)] && pthread_main_np() == 0)
        [[NSThread currentThread] setName:[_fileURL path]];

    [_fallbackIcon renderForSize:size];
    
    // !!! early returns here after a cache check
    if (NULL != _fullImage && NULL != _thumbnail) {
        // may be non-NULL if we were added to the FVOperationQueue multiple times before renderForSize: was actually called
        [self unlock];
        [[self class] _stopRenderingForKey:_cacheKey];
        return;
    }
    else {
                
        // initialize size since it could have been cached by some other instance
        // always load the thumbnail for the fast drawing path
        if (NULL == _thumbnail) {
            _thumbnail = [FVCGImageCache newThumbnailForKey:_cacheKey];
            _thumbnailSize = FVCGImageSize(_thumbnail);
        }
        
        // if thumbnail was non-NULL, full image should also be non-NULL, unless some other instance cached the thumbnail and hasn't yet finished
        if (NULL != _thumbnail) {
            
            NSParameterAssert(NSEqualSizes(_thumbnailSize, NSZeroSize) == NO);
            
            if (FVShouldDrawFullImageWithThumbnailSize(size, _thumbnailSize) && NULL == _fullImage) {
                _fullImage = [FVCGImageCache newImageForKey:_cacheKey];
                if (_fullImage) {
                    [self unlock];
                    [[self class] _stopRenderingForKey:_cacheKey];
                    return;
                }
            }
            else {
                // have full image or don't need to draw it
                [self unlock];
                [[self class] _stopRenderingForKey:_cacheKey];
                return;
            }
        }
    }
    
    // At this point, neither icon should be present, unless ImageIO failed previously or caching failed.  However, if multiple views are caching icons at the same time, we can end up here with a thumbnail but no full image.  Make sure we don't leak in that case.
    NSAssert1(NULL == _fullImage, @"unexpected full image for %@", [_fileURL path]);
    
    // local references for disk caching so we can unlock and draw earlier
    CGImageRef fullImage = NULL, thumbnail = NULL;
    
    BOOL isFullSize = NO;
    CGImageRef sourceImage = [self _copySourceImageAtFullSize:&isFullSize];
    
    // Now we have a thumbnail, create the full image so we have both of them in the cache.  Originally only the large image was cached to disk, and then only if it was actually resampled.  ImageIO is fast, in general, so FVCGImageCache doesn't really benefit us significantly.  The problem is FVMovieIcon, which hits the main thread to get image data.  To avoid hiccups in the subclass, then, we'll just cache both images for consistency.
    if (sourceImage) {
        
        // limit the size for better drawing/memory performance if it's not yet ok
        if (isFullSize)
            _fullImage = CGImageRetain(sourceImage);
        else
            _fullImage = FVCreateResampledFullImage(sourceImage);
        fullImage = CGImageRetain(_fullImage);
        
        // resample the original image for better quality
        if (NULL == _thumbnail) {
            _thumbnail = FVCreateResampledThumbnail(sourceImage);
            thumbnail = CGImageRetain(_thumbnail);
        }
        
        CGImageRelease(sourceImage);
        sourceImage = NULL;
        
        // always initialize sizes
        if (_thumbnail) {
            _thumbnailSize = FVCGImageSize(_thumbnail);
        }
        else {
            _thumbnailSize = NSZeroSize;
        }

        // dispose of this immediately if we're not going to draw it; we can read from the cache if it's needed later
        if (FVShouldDrawFullImageWithThumbnailSize(size, _thumbnailSize) == NO) {
            CGImageRelease(_fullImage);
            _fullImage = NULL;
        }                
    } 
    
    if (NULL == _thumbnail && NULL == _fullImage) {
        _loadFailed = YES;
        // _fallbackicon is created lazily in (fast)drawinRect:inContext: on the main thread
    }        
    
    [self unlock];
    
    // now cache to disk; we're still holding the lock that keeps any other instance from rendering these icons
    if (fullImage) [FVCGImageCache cacheImage:fullImage forKey:_cacheKey];
    CGImageRelease(fullImage);
    
    if (thumbnail) [FVCGImageCache cacheThumbnail:thumbnail forKey:_cacheKey];
    CGImageRelease(thumbnail);

    [[self class] _stopRenderingForKey:_cacheKey];
}    

- (FVIcon *)_fallbackIcon {
    if (_loadFailed && _fallbackIcon == nil)
        _fallbackIcon = [FVFinderIcon newWithURL:_fileURL drawsLinkBadge:_drawsLinkBadge];
    return _fallbackIcon;
}

- (void)fastDrawInRect:(NSRect)dstRect ofContext:(CGContextRef)context;
{
    if ([self tryLock]) {
        
        if (_loadFailed && nil != [self _fallbackIcon]) {
            [_fallbackIcon fastDrawInRect:dstRect ofContext:context];
            if (_drawsLinkBadge)
                [self _badgeIconInRect:dstRect ofContext:context];
        }
        else if (_thumbnail) {
            [self _drawImage:_thumbnail inRect:dstRect ofContext:context];
            [self unlock];
            if (_drawsLinkBadge) {
                [self _badgeIconInRect:dstRect ofContext:context];
            }
        }
        else {
            [self unlock];
            // let drawInRect: handle the rect conversion
            [self drawInRect:dstRect ofContext:context];
        }
    }
    else {
        [self _drawPlaceholderInRect:dstRect ofContext:context];
    }
}

- (void)drawInRect:(NSRect)dstRect ofContext:(CGContextRef)context;
{
    // locking immediately blocks the main thread if we have a huge image that's loading via ImageIO
    if ([self tryLock]) {
        
        if (NULL != _thumbnail || NULL != _fullImage) {
            CGImageRef image;

            // compare against dstRect, since that's what needsRenderForSize: uses
            if (FVShouldDrawFullImageWithThumbnailSize(FVSizeForRectInContext(dstRect, context), _thumbnailSize) && _fullImage)
                image = _fullImage;
            else 
                image = _thumbnail;
            
            [self _drawImage:image inRect:dstRect ofContext:context];
            [self unlock];
            if (_drawsLinkBadge)
                [self _badgeIconInRect:dstRect ofContext:context];
        }
        else if (_loadFailed && nil != [self _fallbackIcon]) {
            [self unlock];
            [_fallbackIcon drawInRect:dstRect ofContext:context];
            if (_drawsLinkBadge)
                [self _badgeIconInRect:dstRect ofContext:context];
        }
        else {
            [self unlock];
            [self _drawPlaceholderInRect:dstRect ofContext:context];
        }
    }
    else {
        [self _drawPlaceholderInRect:dstRect ofContext:context];
    }
}

@end
