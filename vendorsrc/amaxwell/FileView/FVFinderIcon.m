//
//  FVFinderIcon.m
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

#import "FVFinderIcon.h"

@interface FVIconFinderIcon : FVFinderIcon
{
@protected
    NSImage        *_icon;
    BOOL            _drawsLinkBadge;
}
- (id)initWithIcon:(NSImage *)icon drawsLinkBadge:(BOOL)drawsLinkBadge NS_DESIGNATED_INITIALIZER;
- (id)init NS_UNAVAILABLE;
@end

// Apple seems to use JPEG2000 storage for icons, and decompressing them is a serious performance hit on the main thread (when scrolling).  Hence, we'll create the images here and burn some memory to handle the common cases.  Custom icons still get their own instance and are drawn as needed with Icon Services.
@interface FVSharedFinderIcon : FVFinderIcon
{
@protected;
    CGImageRef _thumbnail;
    CGImageRef _fullImage;
}
- (id)initWithType:(NSString *)type badgeType:(NSString *)badgeType NS_DESIGNATED_INITIALIZER;
- (id)init NS_UNAVAILABLE;
@end

@implementation FVFinderIcon

+ (BOOL)_isSavedSearchURL:(NSURL *)aURL
{
    if ([aURL isFileURL] == NO)
        return NO;
    
    // rdar://problem/6028378 .savedSearch files have a dynamic UTI that does not conform to the UTI for a saved search
    
    CFStringRef extension = (__bridge CFStringRef)[aURL pathExtension];
    CFStringRef UTIFromExtension = UTTypeCreatePreferredIdentifierForTag(kUTTagClassFilenameExtension, extension, NULL);
    BOOL isSavedSearch = NO;
    if (NULL != UTIFromExtension) {
        CFStringRef savedSearchUTI = UTTypeCreatePreferredIdentifierForTag(kUTTagClassFilenameExtension, FVSTR("savedSearch"), NULL);
        if (savedSearchUTI) {
            isSavedSearch = UTTypeEqual(UTIFromExtension, savedSearchUTI);
            CFRelease(savedSearchUTI);
        }
        CFRelease(UTIFromExtension);
    }
    return isSavedSearch;
}

- (BOOL)needsRenderForSize:(NSSize)size
{
    return NO;
}

- (void)renderForSize:(NSSize)size
{
    // no-op
}

- (id)initWithURL:(NSURL *)aURL drawsLinkBadge:(BOOL)drawsLinkBadge {
    self = nil;
    if (aURL == nil)
        return [FVFinderIcon newMissing];
    else if ([aURL isFileURL] == NO)
        return [FVFinderIcon newWithURLScheme:[aURL scheme]];
    else
        return [FVFinderIcon newWithURL:aURL drawsLinkBadge:drawsLinkBadge];
}

+ (id)sharedMissingFinderIcon {
    static id missingIcon = nil;
    if (nil == missingIcon) {
        NSString *type = NSFileTypeForHFSTypeCode(kGenericDocumentIcon);
        NSString *badgeType = NSFileTypeForHFSTypeCode(kQuestionMarkIcon);
        missingIcon = (id)[[FVSharedFinderIcon alloc] initWithType:type badgeType:badgeType];
    }
    return missingIcon;
}

+ (id)sharedGenericFolderIcon {
    static id genericFolderIcon = nil;
    if (nil == genericFolderIcon) {
        NSString *type = NSFileTypeForHFSTypeCode(kGenericFolderIcon);
        genericFolderIcon = (id)[[FVSharedFinderIcon alloc] initWithType:type badgeType:nil];
    }
    return genericFolderIcon;
}

+ (id)sharedSavedSearchIcon {
    static id savedSearchIcon = nil;
    if (nil == savedSearchIcon) {
        NSString *type = CFBridgingRelease(UTTypeCreatePreferredIdentifierForTag(kUTTagClassFilenameExtension, FVSTR("savedSearch"), NULL));
        savedSearchIcon = (id)[[FVSharedFinderIcon alloc] initWithType:type badgeType:nil];
    }
    return savedSearchIcon;
}

+ (id)newMissing {
    return (id)[FVFinderIcon sharedMissingFinderIcon];
}

+ (id)newWithURLScheme:(NSString *)scheme {
    scheme = [scheme lowercaseString];
    if ([scheme hasPrefix:@"http"]) {
        static id httpURLIcon = nil;
        if (nil == httpURLIcon) {
            NSString *type = NSFileTypeForHFSTypeCode(kInternetLocationHTTPIcon);
            httpURLIcon = (id)[[FVSharedFinderIcon alloc] initWithType:type badgeType:nil];
        }
        return httpURLIcon;
    } else if ([scheme isEqualToString:@"ftp"]) {
        static id ftpURLIcon = nil;
        if (nil == ftpURLIcon) {
            NSString *type = NSFileTypeForHFSTypeCode(kInternetLocationFTPIcon);
            ftpURLIcon = (id)[[FVSharedFinderIcon alloc] initWithType:type badgeType:nil];
        }
        return ftpURLIcon;
    } else if ([scheme rangeOfString:@"mail"].length) {
        static id mailURLIcon = nil;
        if (nil == mailURLIcon) {
            NSString *type = NSFileTypeForHFSTypeCode(kInternetLocationMailIcon);
            mailURLIcon = (id)[[FVSharedFinderIcon alloc] initWithType:type badgeType:nil];
        }
        return mailURLIcon;
    } else {
        static id genericURLIcon = nil;
        if (nil == genericURLIcon) {
            NSString *type = NSFileTypeForHFSTypeCode(kGenericURLIcon);
            genericURLIcon = (id)[[FVSharedFinderIcon alloc] initWithType:type badgeType:nil];
        }
        return genericURLIcon;
    }
}

+ (id)newWithURL:(NSURL *)aURL drawsLinkBadge:(BOOL)drawsLinkBadge;
{
    NSParameterAssert([aURL isFileURL]);
    
    BOOL isPlainFolder = NO;
    NSImage *icon = NULL;
    
    if (NO == drawsLinkBadge) {
        // see if this is a plain folder; we don't want to show FVGenericFolderIcon for a package/app/custom icon
        CFTypeRef aUTI = NULL;
        if (CFURLCopyResourcePropertyForKey((__bridge CFURLRef)aURL, kCFURLTypeIdentifierKey, &aUTI, NULL) && aUTI) {
            if (UTTypeEqual(aUTI, kUTTypeFolder)) {
                if ([aURL getResourceValue:&icon forKey:NSURLCustomIconKey error:NULL])
                    isPlainFolder = (icon == nil);
            }
            CFRelease(aUTI);
        }
    }
    
    if (isPlainFolder) {
        return [FVFinderIcon sharedGenericFolderIcon];
    } else if (NO == drawsLinkBadge && [self _isSavedSearchURL:aURL]) {
        return [FVFinderIcon sharedSavedSearchIcon];
    } else {
        if (icon == nil)
            [aURL getResourceValue:&icon forKey:NSURLEffectiveIconKey error:NULL];
        if (icon == nil && drawsLinkBadge == NO)
            return [FVFinderIcon newMissing];
        return [[FVIconFinderIcon alloc] initWithIcon:icon drawsLinkBadge:drawsLinkBadge];
    }
}

- (void)releaseResources
{
    // do nothing
}

@end

#pragma mark Custom icon

@implementation FVIconFinderIcon

- (id)initWithIcon:(NSImage *)icon drawsLinkBadge:(BOOL)drawsLinkBadge;
{
    self = [super init];
    if (self) {
        _drawsLinkBadge = drawsLinkBadge;
        _icon = icon;
    }
    return self;
}


- (void)drawInRect:(NSRect)dstRect ofContext:(CGContextRef)context;
{    
    if (NULL == _icon) {
        [[FVFinderIcon sharedMissingFinderIcon] drawInRect:dstRect ofContext:context];
    }
    else {
        [NSGraphicsContext saveGraphicsState];
        [NSGraphicsContext setCurrentContext:[NSGraphicsContext graphicsContextWithGraphicsPort:context flipped:NO]];
        
        // get rid of any shadow, as the image draws it
        CGContextSetShadowWithColor(context, CGSizeZero, 0, NULL);
        
        [_icon drawInRect:FVDrawingRectForRectInContext(dstRect, NSMakeSize(1.0, 1.0), context)];
        
        [NSGraphicsContext restoreGraphicsState];
    }
    
    // We could use Icon Services to draw the badge, but it draws pure alpha with a centered badge at large sizes.  It also results in an offset image relative to the grid.
    if (_drawsLinkBadge) {
        // get rid of any shadow, or we may draw a text shadow if the page is transparent
        CGContextSaveGState(context);
        CGContextSetShadowWithColor(context, CGSizeZero, 0, NULL);
        [self _badgeIconInRect:dstRect ofContext:context];
        CGContextRestoreGState(context);
    }
}

@end

#pragma mark Base singleton

static CGImageRef __FVCreateImageWithIcon(NSImage *icon, NSImage *badgeIcon, CGFloat width, CGFloat height)
{
    FVBitmapContext *context = [FVBitmapContext bitmapContextWithSize:NSMakeSize(width, height)];
    CGContextRef ctxt = [context graphicsPort];
    CGRect rect = CGRectZero;
    rect.size = CGSizeMake(width, height);
    CGContextClearRect(ctxt, rect);
    [NSGraphicsContext saveGraphicsState];
    [NSGraphicsContext setCurrentContext:[context graphicsContext]];
    [icon drawInRect:NSRectFromCGRect(rect)];
    [badgeIcon drawInRect:NSRectFromCGRect(NSInsetRect(rect, 0.25 * NSWidth(rect), 0.25 * NSHeight(rect)))];
    [NSGraphicsContext restoreGraphicsState];
    return CGBitmapContextCreateImage(ctxt);
}

@implementation FVSharedFinderIcon

- (id)initWithType:(NSString *)type badgeType:(NSString *)badgeType
{
    self = [super init];
    if (self) {
        NSImage *icon = nil;
        NSImage *badgeIcon = nil;
        if (type)
            icon = [[NSWorkspace sharedWorkspace] iconForFileType:type];
        if (badgeType)
            badgeIcon = [[NSWorkspace sharedWorkspace] iconForFileType:badgeType];
        CGFloat dim = FVMaxImageDimension * FVDefaultScale;
        CGFloat thumbDim = FVMaxThumbnailDimension * FVDefaultScale;
        /*
         Crash under _ISGetCGImageRefForISImageRef as of 10.7.3.  This seems to avoid the crash,
         but I've no idea if it's a truly good workaround.  Apply to all 10.7.x systems for now.
         rdar://problem/10809538
         */
        if ((NSInteger)floor(NSAppKitVersionNumber) == 1138)
            dim = 200;
        _thumbnail = __FVCreateImageWithIcon(icon, badgeIcon, thumbDim, thumbDim);
        _fullImage = __FVCreateImageWithIcon(icon, badgeIcon, dim, dim);
    }
    return self;
}

- (void)dealloc
{
    FVAPIAssert1(0, @"attempt to deallocate %@", self);
}

- (void)drawInRect:(NSRect)dstRect ofContext:(CGContextRef)context;
{    
    CGContextSaveGState(context);
    // get rid of any shadow, as the image draws it
    CGContextSetShadowWithColor(context, CGSizeZero, 0, NULL);
    
    if (FVShouldDrawFullImageWithThumbnailSize(FVSizeForRectInContext(dstRect, context), FVCGImageSize(_thumbnail)))
        [self _drawImage:_fullImage inRect:dstRect ofContext:context];
    else
        [self _drawImage:_thumbnail inRect:dstRect ofContext:context];
        
    CGContextRestoreGState(context);
}

@end
