//
//  FVMovieIcon.m
//  FileView
//
//  Created by Adam Maxwell on 2/22/08.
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

#import "FVMovieIcon.h"

#if defined(MAC_OS_X_VERSION_10_7) && MAC_OS_X_VERSION_MAX_ALLOWED >= MAC_OS_X_VERSION_10_7
#import <AVFoundation/AVFoundation.h>
#endif


@implementation FVMovieIcon

static Class AVURLAssetClass = Nil;
static Class AVAssetImageGeneratorClass = Nil;

+ (void)initialize
{
    FVINITIALIZE(FVMovieIcon);
#if defined(MAC_OS_X_VERSION_10_7) && MAC_OS_X_VERSION_MAX_ALLOWED >= MAC_OS_X_VERSION_10_7
    if (floor(NSAppKitVersionNumber) >= NSAppKitVersionNumber10_7) {
        AVURLAssetClass = NSClassFromString(@"AVURLAsset");
        AVAssetImageGeneratorClass = NSClassFromString(@"AVAssetImageGenerator");
    }
#endif
}

+ (BOOL)canInitWithURL:(NSURL *)aURL withType:(NSString *)type
{
    if (false == UTTypeConformsTo((__bridge CFStringRef)type, kUTTypeMovie))
        return NO;
    
    /*
     Flip4Mac WMV plugin puts up a stupid progress bar and calls into WebCore, and it gives nothing
     if you uncheck "Open local files immediately" in its pref pane.  Bypass it entirely if we have
     Quick Look.  No idea if this is a QT bug or Flip4Mac bug, so I suppose I should file something...
     */
    if (UTTypeEqual((__bridge CFStringRef)type, FVSTR("com.microsoft.windows-media-wmv")))
        return NO;
    
#if !defined(MAC_OS_X_VERSION_10_7) || MAC_OS_X_VERSION_MAX_ALLOWED < MAC_OS_X_VERSION_10_7
    return NO;
#else
#if MAC_OS_X_VERSION_MIN_REQUIRED < MAC_OS_X_VERSION_10_7
    if (floor(NSAppKitVersionNumber) < NSAppKitVersionNumber10_7)
        return NO;
#endif
    static NSArray *types = nil;
    if (types == nil) {
        if (AVURLAssetClass)
            types = [[AVURLAssetClass audiovisualTypes] copy];
        else
            types = [NSArray new];
    }
    
    return [types containsObject:type];
#endif
}

#if defined(MAC_OS_X_VERSION_10_7) && MAC_OS_X_VERSION_MAX_ALLOWED >= MAC_OS_X_VERSION_10_7

// overridden from FVImageIcon to provide a movie frame rather than an image from an image source
- (CGImageRef)_copySourceImageAtFullSize:(BOOL *)isFullSize {
    if (AVURLAssetClass == Nil)
        return NULL;
    AVAsset *asset = [[AVURLAssetClass alloc] initWithURL:_fileURL options:nil];
    AVAssetImageGenerator *imageGenerator = [[AVAssetImageGeneratorClass alloc] initWithAsset:asset];
    CMTime time = [asset duration];
    // 4% or 10 seconds, whichever is smaller
    time.value = MIN(time.value / 25, 10 * (CMTimeValue)time.timescale);
    CGImageRef image = [imageGenerator copyCGImageAtTime:time actualTime:NULL error:NULL];
    
    *isFullSize = NO;
    
    return image;
}

#endif

@end
