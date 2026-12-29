//
//  NSImage_BDSKExtensions.h
//  BibDesk
//
//  Created by Sven-S. Porst on Thu Jul 29 2004.
/*
 This software is Copyright (c) 2004
 Sven-S. Porst. All rights reserved.

 Redistribution and use in source and binary forms, with or without
 modification, are permitted provided that the following conditions
 are met:

 - Redistributions of source code must retain the above copyright
   notice, this list of conditions and the following disclaimer.

 - Redistributions in binary form must reproduce the above copyright
    notice, this list of conditions and the following disclaimer in
    the documentation and/or other materials provided with the
    distribution.

 - Neither the name of Sven-S. Porst nor the names of any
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

NS_ASSUME_NONNULL_BEGIN

extern NSImageName const BDSKImageNameToolbarAddBookmarkTemplate;
extern NSImageName const BDSKImageNameToolbarAddFolderTemplate;
extern NSImageName const BDSKImageNameToolbarAddSeparatorTemplate;
extern NSImageName const BDSKImageNameToolbarDeleteTemplate;
extern NSImageName const BDSKImageNameToolbarEditTemplate;

extern NSImageName const BDSKImageNameTouchBarAddBookmarkTemplate;
extern NSImageName const BDSKImageNameTouchBarAddSeparatorTemplate;

extern NSImageName const BDSKImageNameTouchBarReplaceTemplate;
extern NSImageName const BDSKImageNameTouchBarReplaceAllTemplate;
extern NSImageName const BDSKImageNameTouchBarReplaceAndFindTemplate;

extern NSImageName const BDSKImageNamePreviewDisplayTextTemplate;
extern NSImageName const BDSKImageNamePreviewDisplayFilesTemplate;
extern NSImageName const BDSKImageNamePreviewDisplayTeXTemplate;

extern NSImageName const BDSKImageNameSeparator;

extern NSImageName const BDSKImageNameCautionIcon;

@interface NSImage (BDSKExtensions)

+ (void)makeNamedImages;

+ (nullable NSImage *)imageForURL:(NSURL *)aURL;

@property (class, nonatomic, readonly) NSImage *missingFileImage;
@property (class, nonatomic, readonly) NSImage *paperclipImage;
@property (class, nonatomic, readonly) NSImage *redPaperclipImage;
@property (class, nonatomic, readonly) NSImage *annotatedPaperclipImage;
@property (class, nonatomic, readonly) NSImage *redAnnotatedPaperclipImage;
@property (class, nonatomic, readonly) NSImage *URLImage;
@property (class, nonatomic, readonly) NSImage *menuIcon;
@property (class, nonatomic, readonly) NSImage *overflowImage;

- (NSImage *)dragImageWithCount:(NSInteger)count;
- (NSImage *)dragImageWithCount:(NSInteger)count inside:(BOOL)inside size:(NSSize)size;

// creates an image with a single bitmap image rep of the given size and scale
- (instancetype)initBitmapWithSize:(NSSize)size scale:(CGFloat)scale drawingHandler:(void (^)(NSRect dstRect))drawingHandler;
// creates an image with a two bitmap image reps of the given size and scales 1 and 2
- (instancetype)initBitmapWithSize:(NSSize)size drawingHandler:(void (^)(NSRect dstRect))drawingHandler;
// creates an image with a four bitmap image reps of sizes 32 and 16 and scales 1 and 2
// note that dstRect will vary in the calls of the drawingHandler
- (instancetype)initSmallBitmapWithDrawingHandler:(void (^)(NSRect dstRect))drawingHandler;

@end


@interface NSBitmapImageRep (BDSKExtensions)

+ (instancetype)imageRepWithSize:(NSSize)size scale:(CGFloat)scale drawingHandler:(void (^)(NSRect dstRect))drawingHandler;

@end


NS_ASSUME_NONNULL_END
