/*
 *  FVIcon_Private.h
 *  FileView
 *
 *  Created by Adam Maxwell on 10/21/07.
 *
 */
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

#import <Cocoa/Cocoa.h>
#import "FVIcon.h"

// subclasses use various functions from these headers
#import "FVBitmapContext.h"
#import "FVCGImageCache.h"
#import <pthread.h>
#import "FVCGImageUtilities.h"
#import "FVUtilities.h"

/** @file FVIcon_Private.h  FVIcon internal methods. */

/** @internal 
 
 @brief For FVIcon subclass usage only.
 
 Most icon subclasses use these methods, but should not invoke locking methods or methods with a leading underscore on each other.
 */
@interface FVIcon (Private)

/** @internal Called after FVIcon::initialize */
+ (void)_initializeCategory;

/** @internal
 
 \warning Subclasses should never have a need to override this method.
 
 Call FVIcon::_startRenderingForKey: for classes that should avoid multiple render requests for the same icon; useful for multiple views, since the operation queue only ensures uniqueness of rendering requests per-view.  Requires synchronous caching to be effective, and must be called as @code [[self class] _startRenderingForKey:aKey] @endcode rather than @code [FVIcon _startRenderingForKey:aKey] @endcode in order to achieve proper granularity.  Each FVIcon::_startRenderingForKey: must be matched by FVIcon::_stopRenderingForKey: or bad things will happen. */
+ (void)_startRenderingForKey:(id)aKey;

/** @internal Call when bitmap caching to disk is complete */
+ (void)_stopRenderingForKey:(id)aKey;

// dstRect is modified using FVrawingRectForRect
- (void)_drawImage:(CGImageRef)image inRect:(NSRect)dstRect ofContext:(CGContextRef)context;
- (void)_drawPlaceholderInRect:(NSRect)dstRect ofContext:(CGContextRef)context;
- (void)_badgeIconInRect:(NSRect)dstRect ofContext:(CGContextRef)context;

@end

/** @internal 
 Determine which image should be drawn, based on the desired size and the thumbnail representation's size.
 @param desiredSize The desired size in pixels. Should be the same size passed to FVIcon::needsRenderForSize: and the pixel size for the rect passed to FVDrawingRectForRectInContext, not the return value of FVDrawingRectForRectInContext.
 @param thumbnailSize Current size of the instance's thumbnail image, if it has one (and if not, it shouldn't be calling this).
 @return true if the full (largest) image representation should be drawn. */
FV_PRIVATE_EXTERN bool FVShouldDrawFullImageWithThumbnailSize(const NSSize desiredSize, const NSSize thumbnailSize);

/** @internal
 Return the size in pixels for a rect in a context. Can be used as input for FVShouldDrawFullImageWithThumbnailSize.
 @param rect Rect in user space coordinates.
 @param context The graphics context in which to draw.
 @return The size in pixels for the graphics context. */
FV_PRIVATE_EXTERN NSSize FVSizeForRectInContext(const NSRect rect, CGContextRef context);

/** @internal
 Return a rect to draw fit inside another rect with a given aspect ratio.
 @param rect Rect to draw in.
 @param size The size of the image to draw, only used for its aspect ratio.
 @param context The graphics context in which to draw.
 @return The rect with a ratio determined by size fit inside rect. */
FV_PRIVATE_EXTERN NSRect FVDrawingRectForRectInContext(const NSRect rect, const NSSize size, CGContextRef conetxt);

// best not to use these at all, but FVMaxThumbnailDimension is exported for the QL icon bundle

/** @internal @var FVMaxThumbnailDimension
 Maximum dimension of a thumbnail image. 
 @warning Exported only for FVQuickLookIcon bundle linkage. */
FV_EXTERN const CGFloat FVMaxThumbnailDimension;

/** @internal @var FVMaxImageDimension
 Maximum dimension of a full image. */
FV_EXTERN const CGFloat FVMaxImageDimension;

/** @internal @var FVDefaultPaperWidth
 Nominal paper width to avoid using NSPrintInfo. */
FV_EXTERN const CGFloat FVDefaultPaperWidth;

/** @internal @var FVDefaultPaperHeight
 Nominal paper height to avoid using NSPrintInfo. */
FV_EXTERN const CGFloat FVDefaultPaperHeight;

/** @internal @var FVTopMargin
 Nominal top margin to avoid using NSPrintInfo. */
FV_EXTERN const CGFloat FVTopMargin;

/** @internal @var FVSideMargin
 Nominal side margin to avoid using NSPrintInfo. */
FV_EXTERN const CGFloat FVSideMargin;

/** @internal @var FVDefaultScale
 Default point to pixel scale to use for bitmap images. */
FV_EXTERN CGFloat FVDefaultScale;

/** @internal 
 Determine if a full image needs to be resampled.  Used by the resampling functions below.
 @param size On input, current image size.  On return, the required size.
 @return true if size pointer was modified. */
FV_PRIVATE_EXTERN bool FVIconLimitFullImageSize(NSSize *size);

/** @internal 
 Determine if a thumbnail image needs to be resampled.  Used by the resampling functions below.
 @param size On input, current image size.  On return, the required size.
 @return true if size pointer was modified. */
FV_PRIVATE_EXTERN bool FVIconLimitThumbnailSize(NSSize *size);

/** @internal
 Create a thumbnail image with maximum dimension of FVIcon_Private.h::FVMaxThumbnailDimension.
 @param image The image to scale.
 @return Will simply retain the argument and return it if possible. */
FV_PRIVATE_EXTERN CGImageRef FVCreateResampledThumbnail(CGImageRef image);

/** @internal
 Create a full size image with maximum dimension of FVIcon_Private.h::FVMaxImageDimension.  
 @param image The image to scale.
 @return Will simply retain the argument and return it if possible. */
FV_PRIVATE_EXTERN CGImageRef FVCreateResampledFullImage(CGImageRef image);
