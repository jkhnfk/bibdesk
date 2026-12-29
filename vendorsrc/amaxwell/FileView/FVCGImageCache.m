//
//  FVCGImageCache.m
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

#import "FVCGImageCache.h"
#import "FVCGImageDescription.h"
#import "FVCacheFile.h"

static CGImageRef FVCreateCGImageWithData(NSData *data);
static NSData *FVCreateDataWithCGImage(CGImageRef image);

#if !defined(MAC_OS_X_VERSION_10_8) || MAC_OS_X_VERSION_MAX_ALLOWED < MAC_OS_X_VERSION_10_8

@interface NSKeyedUnarchiver (FVMountainLionExtensions)
@property BOOL rquiresSecureCoding;
@end

#endif

#if !defined(MAC_OS_X_VERSION_10_12) || MAC_OS_X_VERSION_MAX_ALLOWED < MAC_OS_X_VERSION_10_12

@interface NSKeyedArchiver (FVSerriaExtensions)
- (NSData *)encodedData;
@end

#endif

#if !defined(MAC_OS_X_VERSION_10_13) || MAC_OS_X_VERSION_MAX_ALLOWED < MAC_OS_X_VERSION_10_13

@interface NSKeyedArchiver (FVHighSerriaExtensions)
- (instancetype)initRequiringSecureCoding:(BOOL)requiresSecureCoding;
@end

@interface NSKeyedUnarchiver (FVHighSerriaExtensions)
- (nullable instancetype)initForReadingFromData:(NSData *)data error:(NSError **)error;
@end

#endif

@implementation FVCGImageCache

static FVCacheFile *_bigImageCache = nil;
static FVCacheFile *_smallImageCache = nil;

+ (void)handleAppTerminate:(NSNotification *)notification
{
    // avoid writing to a closed file
    FVCacheFile *bigImageCache = _bigImageCache;
    FVCacheFile *smallImageCache = _smallImageCache;
    _bigImageCache = nil;
    _smallImageCache = nil;
    [bigImageCache closeFile];
    [smallImageCache closeFile];
    [[NSNotificationCenter defaultCenter] removeObserver:self];
}

+ (void)initialize
{
    FVINITIALIZE(FVCGImageCache);

    _bigImageCache = [FVCacheFile new];
    [_bigImageCache setName:@"full size images"];
    _smallImageCache = [FVCacheFile new];
    [_smallImageCache setName:@"thumbnail images"];
    [[NSNotificationCenter defaultCenter] addObserver:self
                                             selector:@selector(handleAppTerminate:)
                                                 name:NSApplicationWillTerminateNotification
                                               object:nil];
}

#pragma mark Class methods

#pragma clang diagnostic push
// Proper warning is unknown by Xcode 3.2.  Starting to think clang sucks.
#pragma clang diagnostic ignored "-Wincompatible-pointer-types"
+ (id)newKeyForURL:(NSURL *)aURL;
{
    return (id)[FVCacheFile newKeyForURL:aURL];
}
#pragma clang diagnostic pop

+ (CGImageRef)newThumbnailForKey:(id)aKey;
{
    NSData *data = [_smallImageCache dataForKey:aKey];
    CGImageRef image = FVCreateCGImageWithData(data);
    return image;
}

+ (void)cacheThumbnail:(CGImageRef)image forKey:(id)aKey;
{
    NSData *data = FVCreateDataWithCGImage(image);
    [_smallImageCache saveData:data forKey:aKey];
}

+ (CGImageRef)newImageForKey:(id)aKey;
{
    NSData *data = [_bigImageCache dataForKey:aKey];
    CGImageRef image = FVCreateCGImageWithData(data);
    return image;
}

+ (void)cacheImage:(CGImageRef)image forKey:(id)aKey;
{
    NSData *data = FVCreateDataWithCGImage(image);
    [_bigImageCache saveData:data forKey:aKey];
}

+ (void)invalidateCachesForKey:(id)aKey;
{
    [_bigImageCache invalidateDataForKey:aKey];
    [_smallImageCache invalidateDataForKey:aKey];
}

@end

#pragma mark -

#ifdef USE_IMAGEIO
#undef USE_IMAGEIO
#endif

#define USE_IMAGEIO 0

// PNG and JPEG2000 are too slow when drawing, and TIFF is too big (although we could compress it)
#define IMAGEIO_TYPE kUTTypeTIFF

static CGImageRef FVCreateCGImageWithData(NSData *data)
{
    CGImageRef toReturn = NULL;
    
    if (0 == [data length])
        return toReturn; 

#if USE_IMAGEIO
    static NSDictionary *imageProperties = nil;
    if (nil == imageProperties)
        imageProperties = [[NSDictionary alloc] initWithObjectsAndKeys:[NSNumber numberWithInt:1.0], (__bridge id)kCGImageDestinationLossyCompressionQuality, nil];
    
    CGImageSourceRef imsrc = CGImageSourceCreateWithData((CFDataRef)data, (CFDictionaryRef)imageProperties);
    if (imsrc && CGImageSourceGetCount(imsrc))
        toReturn = CGImageSourceCreateImageAtIndex(imsrc, 0, NULL);
    if (imsrc) CFRelease(imsrc);
#else
    NSKeyedUnarchiver *unarchiver = nil;
#if !defined(MAC_OS_X_VERSION_10_13) || MAC_OS_X_VERSION_MIN_REQUIRED < MAC_OS_X_VERSION_10_13
    if ([NSKeyedUnarchiver respondsToSelector:@selector(initForReadingFromData:error:)] == NO)
        unarchiver = [[NSKeyedUnarchiver alloc] initForReadingWithData:data];
    else
#endif
    unarchiver = [[NSKeyedUnarchiver alloc] initForReadingFromData:data error:NULL];
#if !defined(MAC_OS_X_VERSION_10_8) || MAC_OS_X_VERSION_MIN_REQUIRED < MAC_OS_X_VERSION_10_8
    if ([unarchiver respondsToSelector:@selector(setRequiresSecureCoding:)])
#endif
    [unarchiver setRequiresSecureCoding:NO];
    // only retained by unarchiver
    FVCGImageDescription *imageDescription = [unarchiver decodeObject];
    [unarchiver finishDecoding];
    toReturn = [imageDescription newImage];
#endif
    return toReturn;
}

static NSData *FVCreateDataWithCGImage(CGImageRef image)
{
    NSData *data = nil;
#if USE_IMAGEIO
    CFMutableDataRef mdata = CFDataCreateMutable(CFAllocatorGetDefault(), 0);
    CGImageDestinationRef dest = CGImageDestinationCreateWithData(mdata, IMAGEIO_TYPE, 1, NULL);
    CGImageDestinationAddImage(dest, image, NULL);
    CGImageDestinationFinalize(dest);
    if (dest) CFRelease(dest);
    data = (NSData *)CFBridgingRelease(mdata);
#else
    FVCGImageDescription *imageDescription = [[FVCGImageDescription alloc] initWithImage:image];
    
    NSKeyedArchiver *archiver = nil;
    
#if !defined(MAC_OS_X_VERSION_10_13) || MAC_OS_X_VERSION_MIN_REQUIRED < MAC_OS_X_VERSION_10_13
    if ([NSKeyedArchiver respondsToSelector:@selector(initRequiringSecureCoding:)] == NO) {
        // do not call setLength:, even before writing the archive!
        size_t approximateLength = CGImageGetBytesPerRow(image) * CGImageGetHeight(image) + 20 * sizeof(size_t);
        NSMutableData *mdata = [[NSMutableData alloc] initWithCapacity:approximateLength];
        archiver = [[NSKeyedArchiver alloc] initForWritingWithMutableData:mdata];
        [archiver encodeObject:imageDescription];
        [archiver finishEncoding];
        data = mdata;
    } else
#endif
    {
        archiver = [[NSKeyedArchiver alloc] initRequiringSecureCoding:NO];
        [archiver encodeObject:imageDescription];
        [archiver finishEncoding];
        data = [archiver encodedData];
    }
#endif
    return data;
}
