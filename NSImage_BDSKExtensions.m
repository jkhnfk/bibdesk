//
//  NSImage_BDSKExtensions.m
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

#import "NSImage_BDSKExtensions.h"
#import "NSBezierPath_BDSKExtensions.h"
#import "NSAttributedString_BDSKExtensions.h"
#import "NSString_BDSKExtensions.h"
#import "NSColor_BDSKExtensions.h"

NSImageName const BDSKImageNameToolbarAddBookmarkTemplate = @"BDSKToolbarAddBookmark";
NSImageName const BDSKImageNameToolbarAddFolderTemplate = @"BDSKToolbarAddFolder";
NSImageName const BDSKImageNameToolbarAddSeparatorTemplate = @"BDSKToolbarAddSeparator";
NSImageName const BDSKImageNameToolbarDeleteTemplate = @"BDSKToolbarDelete";
NSImageName const BDSKImageNameToolbarEditTemplate = @"BDSKToolbarEdit";

NSImageName const BDSKImageNameTouchBarAddBookmarkTemplate = @"BDSKTouchBarAddBookmark";
NSImageName const BDSKImageNameTouchBarAddSeparatorTemplate = @"BDSKTouchBarAddSeparator";

NSImageName const BDSKImageNameTouchBarReplaceTemplate = @"BDSKTouchBarReplace";
NSImageName const BDSKImageNameTouchBarReplaceAllTemplate = @"BDSKTouchBarReplaceAll";
NSImageName const BDSKImageNameTouchBarReplaceAndFindTemplate = @"BDSKTouchBarReplaceAndFind";

NSImageName const BDSKImageNamePreviewDisplayTextTemplate = @"BDSKPreviewDisplayText";
NSImageName const BDSKImageNamePreviewDisplayFilesTemplate = @"BDSKPreviewDisplayFiles";
NSImageName const BDSKImageNamePreviewDisplayTeXTemplate = @"BDSKPreviewDisplayTeX";

NSImageName const BDSKImageNameSeparator = @"BDSKSeparator";

NSImageName const BDSKImageNameCautionIcon = @"BDSKCautionIcon";

@implementation NSImage (BDSKExtensions)

+ (void)makePreviewDisplayImages {
    static NSImage *previewDisplayTextImage = nil;
    static NSImage *previewDisplayFilesImage = nil;
    static NSImage *previewDisplayTeXImage = nil;
    
    if (previewDisplayTextImage == nil) {
        
        previewDisplayTextImage = [[NSImage alloc] initBitmapWithSize:NSMakeSize(25.0, 10.0) drawingHandler:^(NSRect rect){
            NSBezierPath *path = [NSBezierPath bezierPath];
            [path moveToPoint:NSMakePoint(5.0, 0.5)];
            [path lineToPoint:NSMakePoint(16.0, 0.5)];
            [path moveToPoint:NSMakePoint(5.0, 3.5)];
            [path lineToPoint:NSMakePoint(16.0, 3.5)];
            [path moveToPoint:NSMakePoint(5.0, 6.5)];
            [path lineToPoint:NSMakePoint(16.0, 6.5)];
            [path moveToPoint:NSMakePoint(5.0, 9.5)];
            [path lineToPoint:NSMakePoint(16.0, 9.5)];
            [path stroke];
            path = [NSBezierPath bezierPath];
            [path moveToPoint:NSMakePoint(19.0, 6.0)];
            [path lineToPoint:NSMakePoint(21.5, 3.0)];
            [path lineToPoint:NSMakePoint(24.0, 6.0)];
            [path setLineCapStyle:NSRoundLineCapStyle];
            [path stroke];
        }];
        [previewDisplayTextImage setTemplate:YES];
        [previewDisplayTextImage setAccessibilityDescription:NSLocalizedString(@"text", @"Accessibility description")];
        [previewDisplayTextImage setName:BDSKImageNamePreviewDisplayTextTemplate];
        
        previewDisplayFilesImage = [[NSImage alloc] initBitmapWithSize:NSMakeSize(11.0, 10.0) drawingHandler:^(NSRect rect){
            NSBezierPath *path = [NSBezierPath bezierPath];
            [path appendBezierPathWithRect:NSMakeRect(0.5, 0.5, 3.0, 3.0)];
            [path appendBezierPathWithRect:NSMakeRect(7.5, 0.5, 3.0, 3.0)];
            [path appendBezierPathWithRect:NSMakeRect(0.5, 6.5, 3.0, 3.0)];
            [path appendBezierPathWithRect:NSMakeRect(7.5, 6.5, 3.0, 3.0)];
            [path stroke];
        }];
        [previewDisplayFilesImage setTemplate:YES];
        [previewDisplayFilesImage setAccessibilityDescription:NSLocalizedString(@"files", @"Accessibility description")];
        [previewDisplayFilesImage setName:BDSKImageNamePreviewDisplayFilesTemplate];
        
        previewDisplayTeXImage = [[NSImage alloc] initBitmapWithSize:NSMakeSize(11.0, 10.0) drawingHandler:^(NSRect rect){
            NSBezierPath *path = [NSBezierPath bezierPath];
            [path appendBezierPathWithOvalInRect:NSMakeRect(1.5, 1.5, 3.0, 3.0)];
            [path appendBezierPathWithOvalInRect:NSMakeRect(6.5, 1.5, 3.0, 3.0)];
            [path moveToPoint:NSMakePoint(6.5, 3.0)];
            [path appendBezierPathWithArcWithCenter:NSMakePoint(5.5, 3.0) radius:1.0 startAngle:0.0 endAngle:180.0];
            [path moveToPoint:NSMakePoint(1.5, 3.0)];
            [path lineToPoint:NSMakePoint(0.5, 3.0)];
            [path appendBezierPathWithArcFromPoint:NSMakePoint(2.5, 10.0) toPoint:NSMakePoint(4.5, 8.0) radius:1.0];
            [path moveToPoint:NSMakePoint(9.5, 3.0)];
            [path lineToPoint:NSMakePoint(10.5, 3.0)];
            [path appendBezierPathWithArcFromPoint:NSMakePoint(8.5, 10.0) toPoint:NSMakePoint(6.5, 8.0) radius:1.0];
            [path stroke];
        }];
        [previewDisplayTeXImage setTemplate:YES];
        [previewDisplayTeXImage setAccessibilityDescription:NSLocalizedString(@"tex preview", @"Accessibility description")];
        [previewDisplayTeXImage setName:BDSKImageNamePreviewDisplayTeXTemplate];
    }
}

- (instancetype)initToolbarImageWithSize:(NSSize)size drawingHandler:(void (^)(void))drawingHandler {
    if (@available(macOS 11.0, *)) {
        CFMutableDataRef pdfData = CFDataCreateMutable(NULL, 0);
        CGDataConsumerRef consumer = CGDataConsumerCreateWithCFData(pdfData);
        CGRect rect = CGRectMake(0.0, 0.0, size.width, size.height);
        CGContextRef context = CGPDFContextCreate(consumer, &rect, NULL);
        CGDataConsumerRelease(consumer);
        CGPDFContextBeginPage(context, NULL);
        [NSGraphicsContext saveGraphicsState];
        [NSGraphicsContext setCurrentContext:[NSGraphicsContext graphicsContextWithCGContext:context flipped:NO]];
        if (drawingHandler) drawingHandler();
        [NSGraphicsContext restoreGraphicsState];
        CGPDFContextEndPage(context);
        CGPDFContextClose(context);
        CGContextRelease(context);
        self = [self initWithData:(__bridge NSData *)pdfData];
        CFRelease(pdfData);
    } else {
        self = [self initWithSize:size];
        if (self) {
            [self lockFocus];
            if (drawingHandler) drawingHandler();
            [self unlockFocus];
        }
    }
    [self setTemplate:YES];
    return self;
}

+ (void)makeBookmarkToolbarImages {
    static NSImage *addBookmarkToolbarImage = nil;
    static NSImage *addFolderToolbarImage = nil;
    static NSImage *addSeparatorToolbarImage = nil;
    static NSImage *deleteToolbarImage = nil;
    static NSImage *editToolbarImage = nil;
    
    if (addBookmarkToolbarImage == nil) {
        
        addBookmarkToolbarImage = [[NSImage alloc] initToolbarImageWithSize:NSMakeSize(21.0, 19.0) drawingHandler:^{
            NSBezierPath *path = [NSBezierPath bezierPath];
            [path moveToPoint:NSMakePoint(16.25, 16.5)];
            [path lineToPoint:NSMakePoint(16.25, 9.0)];
            [path moveToPoint:NSMakePoint(12.5, 12.75)];
            [path lineToPoint:NSMakePoint(20.0, 12.75)];
            [path setLineWidth:1.5];
            [path stroke];
            path = [NSBezierPath bezierPath];
            [path moveToPoint:NSMakePoint(1.0, 18.0)];
            [path lineToPoint:NSMakePoint(14.5, 18.0)];
            [path lineToPoint:NSMakePoint(14.5, 14.5)];
            [path lineToPoint:NSMakePoint(11.5, 14.5)];
            [path lineToPoint:NSMakePoint(11.5, 11.0)];
            [path lineToPoint:NSMakePoint(14.5, 11.0)];
            [path lineToPoint:NSMakePoint(14.5, 8.0)];
            [path lineToPoint:NSMakePoint(20.0, 8.0)];
            [path lineToPoint:NSMakePoint(20.0, 1.0)];
            [path lineToPoint:NSMakePoint(1.0, 1.0)];
            [path closePath];
            [path addClip];
            path = [NSBezierPath bezierPathWithOvalInRect:NSMakeRect(3.5, 2.5, 14.0, 14.0)];
            [path stroke];
            path = [NSBezierPath bezierPathWithOvalInRect:NSMakeRect(7.5, 2.5, 6.0, 14.0)];
            [path moveToPoint:NSMakePoint(3.5, 9.5)];
            [path lineToPoint:NSMakePoint(17.5, 9.5)];
            [path moveToPoint:NSMakePoint(5.5, 14.5)];
            [path curveToPoint:NSMakePoint(10.5, 12.0) controlPoint1:NSMakePoint(8.5, 12.0) controlPoint2:NSMakePoint(7.5, 13.0)];
            [path curveToPoint:NSMakePoint(15.5, 14.5) controlPoint1:NSMakePoint(13.5, 13.0) controlPoint2:NSMakePoint(12.5, 13.0)];
            [path moveToPoint:NSMakePoint(5.5, 4.5)];
            [path curveToPoint:NSMakePoint(10.5, 6.0) controlPoint1:NSMakePoint(8.5, 6.0) controlPoint2:NSMakePoint(7.5, 6.0)];
            [path curveToPoint:NSMakePoint(15.5, 4.5) controlPoint1:NSMakePoint(13.5, 6.0) controlPoint2:NSMakePoint(12.5, 6.0)];
            [path setLineWidth:0.8];
            [path stroke];
        }];
        [addBookmarkToolbarImage setName:BDSKImageNameToolbarAddBookmarkTemplate];
        
        addFolderToolbarImage = [[NSImage alloc] initToolbarImageWithSize:NSMakeSize(21.0, 19.0) drawingHandler:^{
            NSBezierPath *path = [NSBezierPath bezierPath];
            [path moveToPoint:NSMakePoint(11.5, 14.0)];
            [path appendBezierPathWithArcFromPoint:NSMakePoint(7.8, 14.0) toPoint:NSMakePoint(6.7, 15.1) radius:1.2];
            [path appendBezierPathWithArcFromPoint:NSMakePoint(6.7, 15.1) toPoint:NSMakePoint(3.0, 15.1) radius:1.2];
            [path appendBezierPathWithArcFromPoint:NSMakePoint(3.0, 15.1) toPoint:NSMakePoint(3.0, 13) radius:1.2];
            [path appendBezierPathWithArcFromPoint:NSMakePoint(3.0, 4.5) toPoint:NSMakePoint(16.3, 4.5) radius:1.2];
            [path appendBezierPathWithArcFromPoint:NSMakePoint(16.4, 4.5) toPoint:NSMakePoint(16.4, 14.0) radius:1.2];
            [path lineToPoint:NSMakePoint(16.4, 9.0)];
            [path stroke];
            path = [NSBezierPath bezierPath];
            [path moveToPoint:NSMakePoint(3.0, 11.6)];
            [path lineToPoint:NSMakePoint(14.5, 11.6)];
            [path setLineWidth:0.8];
            [path stroke];
            path = [NSBezierPath bezierPath];
            [path moveToPoint:NSMakePoint(16.25, 17.5)];
            [path lineToPoint:NSMakePoint(16.25, 10.0)];
            [path moveToPoint:NSMakePoint(12.5, 13.75)];
            [path lineToPoint:NSMakePoint(20.0, 13.75)];
            [path setLineWidth:1.5];
            [path stroke];
        }];
        [addFolderToolbarImage setName:BDSKImageNameToolbarAddFolderTemplate];
        
        addSeparatorToolbarImage = [[NSImage alloc] initToolbarImageWithSize:NSMakeSize(21.0, 19.0) drawingHandler:^{
            NSBezierPath *path = [NSBezierPath bezierPath];
            [path moveToPoint:NSMakePoint(16.25, 17.5)];
            [path lineToPoint:NSMakePoint(16.25, 10.0)];
            [path moveToPoint:NSMakePoint(12.5, 13.75)];
            [path lineToPoint:NSMakePoint(20.0, 13.75)];
            [path setLineWidth:1.5];
            [path stroke];
            path = [NSBezierPath bezierPath];
            [path moveToPoint:NSMakePoint(2.0, 8.5)];
            [path lineToPoint:NSMakePoint(19.0, 8.5)];
            [path setLineWidth:2.0];
            [[NSColor colorWithGenericGamma22White:0.0 alpha:0.8] setFill];
            [path stroke];
        }];
        [addSeparatorToolbarImage setName:BDSKImageNameToolbarAddSeparatorTemplate];
        
        deleteToolbarImage = [[NSImage alloc] initToolbarImageWithSize:NSMakeSize(21.0, 19.0) drawingHandler:^{
            NSBezierPath *path = [NSBezierPath bezierPath];
            [path moveToPoint:NSMakePoint(5.75, 14.25)];
            [path appendBezierPathWithArcFromPoint:NSMakePoint(6.25, 3.5) toPoint:NSMakePoint(14.0, 3.5) radius:1.5];
            [path appendBezierPathWithArcFromPoint:NSMakePoint(14.0, 3.5) toPoint:NSMakePoint(14.5, 14.25) radius:1.5];
            [path lineToPoint:NSMakePoint(14.5, 14.25)];
            [path moveToPoint:NSMakePoint(4.5, 14.25)];
            [path lineToPoint:NSMakePoint(15.75, 14.25)];
            [path moveToPoint:NSMakePoint(12.5, 14.25)];
            [path appendBezierPathWithArcFromPoint:NSMakePoint(12.5, 16.75) toPoint:NSMakePoint(7.75, 16.75) radius:1.0];
            [path appendBezierPathWithArcFromPoint:NSMakePoint(7.75, 16.75) toPoint:NSMakePoint(8.0, 14.25) radius:1];
            [path lineToPoint:NSMakePoint(8.0, 14.25)];
            [path setLineCapStyle:NSRoundLineCapStyle];
            [path stroke];
            path = [NSBezierPath bezierPath];
            [path moveToPoint:NSMakePoint(10.125, 5.5)];
            [path lineToPoint:NSMakePoint(10.125, 12.0)];
            [path moveToPoint:NSMakePoint(8.25, 5.5)];
            [path lineToPoint:NSMakePoint(8.0, 12.0)];
            [path moveToPoint:NSMakePoint(12.0, 5.5)];
            [path lineToPoint:NSMakePoint(12.25, 12.0)];
            [path setLineWidth:0.8];
            [path setLineCapStyle:NSRoundLineCapStyle];
            [path stroke];
        }];
        [deleteToolbarImage setName:BDSKImageNameToolbarDeleteTemplate];
        
        editToolbarImage = [[NSImage alloc] initToolbarImageWithSize:NSMakeSize(21.0, 19.0) drawingHandler:^{
            NSBezierPath *path = [NSBezierPath bezierPathWithOvalInRect:NSMakeRect(4.5, 4.0, 12.0, 12.0)];
            [path stroke];
            path = [NSBezierPath bezierPath];
            [path moveToPoint:NSMakePoint(9.0, 6.9)];
            [path lineToPoint:NSMakePoint(12.3, 6.9)];
            [path moveToPoint:NSMakePoint(10.7, 6.9)];
            [path lineToPoint:NSMakePoint(10.7, 10.7)];
            [path lineToPoint:NSMakePoint(9.2, 10.7)];
            [path setLineWidth:0.8];
            [path stroke];
            path = [NSBezierPath bezierPathWithOvalInRect:NSMakeRect(9.7, 12.3, 1.5, 1.5)];
            [path fill];
        }];
        [editToolbarImage setName:BDSKImageNameToolbarEditTemplate];
    }
}

+ (void)makeBookmarkTouchBarImages {
    static NSImage *addBookmarkTouchBarImage = nil;
    static NSImage *addSeparatorTouchBarImage = nil;
    
    if (addBookmarkTouchBarImage == nil) {
        addBookmarkTouchBarImage = [[NSImage alloc] initToolbarImageWithSize:NSMakeSize(28.0, 30.0) drawingHandler:^{
            NSBezierPath *path = [NSBezierPath bezierPath];
            [path moveToPoint:NSMakePoint(20.5, 18.25)];
            [path lineToPoint:NSMakePoint(28.0, 18.25)];
            [path moveToPoint:NSMakePoint(24.25, 14.5)];
            [path lineToPoint:NSMakePoint(24.25, 22.0)];
            [path setLineWidth:1.5];
            [path stroke];
            path = [NSBezierPath bezierPath];
            [path moveToPoint:NSMakePoint(0.0, 30.0)];
            [path lineToPoint:NSMakePoint(22.5, 30.0)];
            [path lineToPoint:NSMakePoint(22.5, 20.0)];
            [path lineToPoint:NSMakePoint(19.5, 20.0)];
            [path lineToPoint:NSMakePoint(19.5, 16.5)];
            [path lineToPoint:NSMakePoint(22.5, 20.0)];
            [path lineToPoint:NSMakePoint(22.5, 13.5)];
            [path lineToPoint:NSMakePoint(28.0, 13.5)];
            [path lineToPoint:NSMakePoint(28.0, 0.0)];
            [path lineToPoint:NSMakePoint(0.0, 0.0)];
            [path closePath];
            [path addClip];
            path = [NSBezierPath bezierPathWithOvalInRect:NSMakeRect(4.0, 5.0, 20.0, 20.0)];
            [path stroke];
            path = [NSBezierPath bezierPathWithOvalInRect:NSMakeRect(10.0, 5.0, 8.0, 20.0)];
            [path moveToPoint:NSMakePoint(4.0, 15.0)];
            [path lineToPoint:NSMakePoint(24.0, 15.0)];
            [path moveToPoint:NSMakePoint(7.0, 22.0)];
            [path curveToPoint:NSMakePoint(14.0, 20.0) controlPoint1:NSMakePoint(12.0, 20.0) controlPoint2:NSMakePoint(10.0, 20.0)];
            [path curveToPoint:NSMakePoint(21.0, 22.0) controlPoint1:NSMakePoint(18.0, 20.0) controlPoint2:NSMakePoint(16.0, 20.0)];
            [path moveToPoint:NSMakePoint(7.0, 8.0)];
            [path curveToPoint:NSMakePoint(14.0, 10.0) controlPoint1:NSMakePoint(12.0, 10.0) controlPoint2:NSMakePoint(10.0, 10.0)];
            [path curveToPoint:NSMakePoint(21.0, 8.0) controlPoint1:NSMakePoint(18.0, 10.0) controlPoint2:NSMakePoint(16.0, 10.0)];
            [path setLineWidth:0.8];
            [path stroke];
        }];
        [addBookmarkTouchBarImage setName:BDSKImageNameTouchBarAddBookmarkTemplate];
        
        addSeparatorTouchBarImage = [[NSImage alloc] initToolbarImageWithSize:NSMakeSize(28.0, 30.0) drawingHandler:^{
            NSBezierPath *path = [NSBezierPath bezierPath];
            [path moveToPoint:NSMakePoint(20.5, 18.25)];
            [path lineToPoint:NSMakePoint(28.0, 18.25)];
            [path moveToPoint:NSMakePoint(24.25, 14.5)];
            [path lineToPoint:NSMakePoint(24.25, 22.0)];
            [path setLineWidth:1.5];
            [path stroke];
            path = [NSBezierPath bezierPath];
            [path moveToPoint:NSMakePoint(1.0, 12.0)];
            [path lineToPoint:NSMakePoint(27.0, 12.0)];
            [path setLineWidth:2.0];
            [[NSColor colorWithGenericGamma22White:0.0 alpha:0.8] setStroke];
            [path stroke];
        }];
        [addSeparatorTouchBarImage setName:BDSKImageNameTouchBarAddSeparatorTemplate];
    }
}

+ (void)makeFindTouchBarImages {
    static NSImage *replaceAllTouchBarImage = nil;
    static NSImage *replaceTouchBarImage = nil;
    static NSImage *replaceAndFindTouchBarImage = nil;
    
    if (replaceAllTouchBarImage == nil) {
        replaceAllTouchBarImage = [[NSImage alloc] initToolbarImageWithSize:NSMakeSize(36.0, 30.0) drawingHandler:^{
        NSBezierPath *path = [NSBezierPath bezierPath];
        [path moveToPoint:NSMakePoint(23.0, 22.5)];
        [path appendBezierPathWithArcFromPoint:NSMakePoint(31.5, 22.5) toPoint:NSMakePoint(31.5, 9.0) radius:4.0];
        [path lineToPoint:NSMakePoint(31.5, 11.0)];
        [path moveToPoint:NSMakePoint(35.0, 14.0)];
        [path lineToPoint:NSMakePoint(31.5, 10.5)];
        [path lineToPoint:NSMakePoint(28.0, 14.0)];
        [path moveToPoint:NSMakePoint(2.0, 22.5)];
        [path appendBezierPathWithArcFromPoint:NSMakePoint(21.5, 22.5) toPoint:NSMakePoint(21.5, 9.0) radius:4.0];
        [path lineToPoint:NSMakePoint(21.5, 11.0)];
        [path moveToPoint:NSMakePoint(25.0, 14.0)];
        [path lineToPoint:NSMakePoint(21.5, 10.5)];
        [path lineToPoint:NSMakePoint(18.0, 14.0)];
        [path moveToPoint:NSMakePoint(34.0, 7.5)];
        [path appendBezierPathWithArcFromPoint:NSMakePoint(4.5, 7.5) toPoint:NSMakePoint(4.5, 23.0) radius:4.0];
        [path lineToPoint:NSMakePoint(4.5, 19.0)];
        [path moveToPoint:NSMakePoint(1.0, 16.0)];
        [path lineToPoint:NSMakePoint(4.5, 19.5)];
        [path lineToPoint:NSMakePoint(8.0, 16.0)];
        [path setLineCapStyle:NSRoundLineCapStyle];
        [path stroke];
        }];
        [replaceAllTouchBarImage setName:BDSKImageNameTouchBarReplaceAllTemplate];
        
        replaceTouchBarImage = [[NSImage alloc] initToolbarImageWithSize:NSMakeSize(30.0, 30.0) drawingHandler:^{
        NSBezierPath *path = [NSBezierPath bezierPath];
        [path moveToPoint:NSMakePoint(2.0, 22.5)];
        [path appendBezierPathWithArcFromPoint:NSMakePoint(25.5, 22.5) toPoint:NSMakePoint(25.5, 9.0) radius:4.0];
        [path lineToPoint:NSMakePoint(25.5, 11.0)];
        [path moveToPoint:NSMakePoint(29.0, 14.0)];
        [path lineToPoint:NSMakePoint(25.5, 10.5)];
        [path lineToPoint:NSMakePoint(22.0, 14.0)];
        [path moveToPoint:NSMakePoint(28.0, 7.5)];
        [path appendBezierPathWithArcFromPoint:NSMakePoint(4.5, 7.5) toPoint:NSMakePoint(4.5, 23.0) radius:4.0];
        [path lineToPoint:NSMakePoint(4.5, 19.0)];
        [path moveToPoint:NSMakePoint(1.0, 16.0)];
        [path lineToPoint:NSMakePoint(4.5, 19.5)];
        [path lineToPoint:NSMakePoint(8.0, 16.0)];
        [path setLineCapStyle:NSRoundLineCapStyle];
        [path stroke];
        }];
        [replaceTouchBarImage setName:BDSKImageNameTouchBarReplaceTemplate];
        
        replaceAndFindTouchBarImage = [[NSImage alloc] initToolbarImageWithSize:NSMakeSize(36.0, 30.0) drawingHandler:^{
        NSBezierPath *path = [NSBezierPath bezierPath];
        [path moveToPoint:NSMakePoint(2.0, 22.5)];
        [path lineToPoint:NSMakePoint(13.0, 22.5)];
        [path moveToPoint:NSMakePoint(23.0, 22.5)];
        [path appendBezierPathWithArcFromPoint:NSMakePoint(31.5, 22.5) toPoint:NSMakePoint(31.5, 9.0) radius:4.0];
        [path lineToPoint:NSMakePoint(31.5, 11.0)];
        [path moveToPoint:NSMakePoint(35.0, 14.0)];
        [path lineToPoint:NSMakePoint(31.5, 10.5)];
        [path lineToPoint:NSMakePoint(28.0, 14.0)];
        [path appendBezierPathWithOvalInRect:NSMakeRect(13.0, 11.0, 10.0, 10.0)];
        [path moveToPoint:NSMakePoint(22.0, 13.0)];
        [path lineToPoint:NSMakePoint(27.0, 8.0)];
        [path moveToPoint:NSMakePoint(34.0, 7.5)];
        [path lineToPoint:NSMakePoint(30.0, 7.5)];
        [path moveToPoint:NSMakePoint(24.0, 7.5)];
        [path appendBezierPathWithArcFromPoint:NSMakePoint(4.5, 7.5) toPoint:NSMakePoint(4.5, 23.0) radius:4.0];
        [path lineToPoint:NSMakePoint(4.5, 19.0)];
        [path moveToPoint:NSMakePoint(1.0, 16.0)];
        [path lineToPoint:NSMakePoint(4.5, 19.5)];
        [path lineToPoint:NSMakePoint(8.0, 16.0)];
        [path setLineCapStyle:NSRoundLineCapStyle];
        [path stroke];
        }];
        [replaceAndFindTouchBarImage setName:BDSKImageNameTouchBarReplaceAndFindTemplate];
    }
}

+ (void)makeMiscellaneousImages {
    static NSImage *cautionImage = nil;
    static NSImage *separatorImage = nil;
    
    if (cautionImage == nil) {
        cautionImage = [[[NSWorkspace sharedWorkspace] iconForFileType:NSFileTypeForHFSTypeCode(kAlertCautionIcon)] copy];
        [cautionImage setName:BDSKImageNameCautionIcon];
        [cautionImage setAccessibilityDescription:NSLocalizedString(@"warning", @"Accessibility description")];
        
        separatorImage = [[NSImage alloc] initWithSize:NSMakeSize(2.0, 2.0)];
        [separatorImage lockFocus];
        [[NSColor gridColor] setFill];
        [NSBezierPath fillRect:NSMakeRect(0.0, 0.0, 2.0, 2.0)];
        [separatorImage unlockFocus];
        [separatorImage setName:BDSKImageNameSeparator];
        [separatorImage setAccessibilityDescription:NSLocalizedString(@"separator", @"Accessibility description")];
    }

}

+ (void)makeNamedImages {
    [self makePreviewDisplayImages];
    [self makeBookmarkToolbarImages];
    [self makeMiscellaneousImages];
    [self makeBookmarkTouchBarImages];
    [self makeFindTouchBarImages];
}

+ (NSImage *)menuIcon
{
    static NSImage *menuIcon = nil;
    if (menuIcon == nil) {
        NSShadow *s = [[NSShadow alloc] init];
        [s setShadowColor:[NSColor colorWithGenericGamma22White:0.0 alpha:0.33333]];
        [s setShadowBlurRadius:2.0];
        [s setShadowOffset:NSMakeSize(0.0, -1.0)];
        NSBezierPath *path = [NSBezierPath bezierPath];
        [path moveToPoint:NSMakePoint(2.0, 2.0)];
        [path lineToPoint:NSMakePoint(2.0, 15.0)];
        [path lineToPoint:NSMakePoint(7.0, 15.0)];
        [path lineToPoint:NSMakePoint(7.0, 13.0)];
        [path lineToPoint:NSMakePoint(14.0, 13.0)];
        [path lineToPoint:NSMakePoint(14.0, 2.0)];
        [path closePath];
        NSGradient *gradient = [[NSGradient alloc] initWithStartingColor:[NSColor colorWithGenericGamma22White:0.0 alpha:0.1] endingColor:[NSColor colorWithGenericGamma22White:0.0 alpha:0.0]];
        menuIcon = [[NSImage alloc] initBitmapWithSize:NSMakeSize(16.0, 16.0) drawingHandler:^(NSRect rect){
            [[NSColor colorWithGenericGamma22White:0.0 alpha:0.2] setFill];
            [NSBezierPath fillRect:NSMakeRect(1.0, 1.0, 14.0, 13.0)];
            [NSGraphicsContext saveGraphicsState];
            [[NSColor whiteColor] setFill];
            [s set];
            [path fill];
            [NSGraphicsContext restoreGraphicsState];
            [[NSColor colorWithCalibratedRed:0.162 green:0.304 blue:0.755 alpha:1.0] setFill];
            NSRectFill(NSMakeRect(2.0, 13.0, 5.0, 2.0));
            [[NSColor colorWithCalibratedRed:0.894 green:0.396 blue:0.202 alpha:1.0] setFill];
            NSRectFill(NSMakeRect(3.0, 4.0, 1.0, 1.0));
            NSRectFill(NSMakeRect(3.0, 7.0, 1.0, 1.0));
            NSRectFill(NSMakeRect(3.0, 10.0, 1.0, 1.0));
            [[NSColor colorWithGenericGamma22White:0.666 alpha:1.0] setFill];
            NSRectFill(NSMakeRect(5.0, 4.0, 1.0, 1.0));
            NSRectFill(NSMakeRect(5.0, 7.0, 1.0, 1.0));
            NSRectFill(NSMakeRect(5.0, 10.0, 1.0, 1.0));
            NSUInteger i, j;
            for (i = 0; i < 7; i++) {
                for (j = 0; j < 3; j++) {
                    [[NSColor colorWithGenericGamma22White:0.5 + 0.1 * rand() / RAND_MAX alpha:1.0] set];
                    NSRectFill(NSMakeRect(6.0 + i, 4.0 + 3.0 * j, 1.0, 1.0));
                }
            }
            [gradient drawInRect:NSMakeRect(2.0, 2.0, 12.0,11.0) angle:90.0];
        }];
    }
    return menuIcon;
}

+ (NSImage *)missingFileImage {
    static NSImage *image = nil;
    if (image == nil) {
        NSImage *genericDocImage = [[NSWorkspace sharedWorkspace] iconForFileType:NSFileTypeForHFSTypeCode(kGenericDocumentIcon)];
        NSImage *questionMark = [[NSWorkspace sharedWorkspace] iconForFileType:NSFileTypeForHFSTypeCode(kQuestionMarkIcon)];
        image = [[NSImage alloc] initSmallBitmapWithDrawingHandler:^(NSRect rect){
            [genericDocImage drawInRect:rect fromRect:NSZeroRect operation:NSCompositingOperationCopy fraction:0.7];
            [questionMark drawInRect:rect fromRect:NSZeroRect operation:NSCompositingOperationSourceOver fraction:0.7];
        }];
        [image setAccessibilityDescription:NSLocalizedString(@"missing file", @"Accessibility description")];
   }
    return image;
}

+ (NSImage *)overflowImage {
    static NSImage *image = nil;
    if (image == nil) {
        image = [[NSImage alloc] initBitmapWithSize:NSMakeSize(12.0, 10.0) drawingHandler:^(NSRect rect){
            NSBezierPath *path = [NSBezierPath bezierPath];
            [path moveToPoint:NSMakePoint(1.0, 1.0)];
            [path lineToPoint:NSMakePoint(5.0, 5.0)];
            [path lineToPoint:NSMakePoint(1.0, 9.0)];
            [path moveToPoint:NSMakePoint(7.0, 1.0)];
            [path lineToPoint:NSMakePoint(11.0, 5.0)];
            [path lineToPoint:NSMakePoint(7.0, 9.0)];
            [path setLineCapStyle:NSRoundLineCapStyle];
            if (@available(macOS 11.0, *))
                [path setLineWidth:1.5];
            else
                [path setLineWidth:2.0];
            [path stroke];
        }];
        [image setTemplate:YES];
    }
    return image;
}

+ (NSImage *)imageForURL:(NSURL *)aURL{
    NSImage *image = nil;
    if (aURL == nil) {
        image = nil;
    } else if ([aURL isFileURL]) {
        image = [[NSWorkspace sharedWorkspace] iconForFile:[aURL path]];
        [image setAccessibilityDescription:NSLocalizedString(@"file", @"Accessibility description")];
    } else {
        NSString *scheme = [aURL scheme];
        OSType typeCode = kInternetLocationGenericIcon;
        
        if([scheme isCaseInsensitiveEqual:@"http"] || [scheme isCaseInsensitiveEqual:@"https"])
            typeCode = kInternetLocationHTTPIcon;
        else if([scheme isCaseInsensitiveEqual:@"ftp"])
            typeCode = kInternetLocationFTPIcon;
        else if([scheme isCaseInsensitiveEqual:@"mailto"])
            typeCode = kInternetLocationMailIcon;
        else if([scheme isCaseInsensitiveEqual:@"news"])
            typeCode = kInternetLocationNewsIcon;
        
        image = [[NSWorkspace sharedWorkspace] iconForFileType:NSFileTypeForHFSTypeCode(typeCode)];
        [image setAccessibilityDescription:NSLocalizedString(@"URL", @"Accessibility description")];
    }
    return image;
}

static NSImage *createPaperclipImageWithColor(NSColor *color, BOOL annotated) {
    NSAffineTransform *t = [NSAffineTransform transform];
    [t rotateByDegrees:-45.0];
    
    // start at the outside (right) and work inward
    NSBezierPath *path = [NSBezierPath bezierPath];
    [path moveToPoint:NSMakePoint(6.0, 30.0)];
    [path appendBezierPathWithArcWithCenter:NSMakePoint(0.0, 12.0) radius:6.0 startAngle:0.0 endAngle:180.0 clockwise:YES];
    [path appendBezierPathWithArcWithCenter:NSMakePoint(-2.0, 34.0) radius:4.0 startAngle:180.0 endAngle:0.0 clockwise:YES];
    [path appendBezierPathWithArcWithCenter:NSMakePoint(0.0, 16.0) radius:2.0 startAngle:0.0 endAngle:180.0 clockwise:YES];
    [path lineToPoint:NSMakePoint(-2.0, 30.0)];
    [path transformUsingAffineTransform:t];
    if (annotated) {
        [path moveToPoint:NSMakePoint(25.0, 13.0)];
        [path lineToPoint:NSMakePoint(31.0, 13.0)];
        [path lineToPoint:NSMakePoint(31.0, 5.0)];
        [path lineToPoint:NSMakePoint(27.0, 1.0)];
        [path lineToPoint:NSMakePoint(19.0, 1.0)];
        [path lineToPoint:NSMakePoint(19.0, 7.0)];
        [path moveToPoint:NSMakePoint(31.0, 5.0)];
        [path lineToPoint:NSMakePoint(27.0, 5.0)];
        [path lineToPoint:NSMakePoint(27.0, 1.0)];
    }
    [path setLineWidth:2.0];
    
    NSImage *image = [[NSImage alloc] initSmallBitmapWithDrawingHandler:^(NSRect rect){
        NSAffineTransform *transform = [NSAffineTransform transform];
        [transform scaleBy:NSWidth(rect) / 32.0];
        [transform concat];
        [color setStroke];
        [path stroke];
    }];
    
    return image;
}

+ (NSImage *)paperclipImage;
{
    static NSImage *image = nil;
    if (image == nil) {
        image = createPaperclipImageWithColor([NSColor colorWithGenericGamma22White:0.0 alpha:0.9], NO);
        [image setTemplate:YES];
        [image setAccessibilityDescription:NSLocalizedString(@"attachment", @"Accessibility description")];
    }
    return image;
}

+ (NSImage *)redPaperclipImage;
{
    static NSImage *image[2] = {nil, nil};
    NSUInteger i = BDSKHasDarkAppearance(NSApp);
    if (image[i] == nil) {
        NSImage *img = nil;
        if (i == 1) {
            if (@available(macOS 10.14, *)) {
                NSAppearance *appearance = [NSAppearance currentAppearance];
                [NSAppearance setCurrentAppearance:[NSAppearance appearanceNamed:NSAppearanceNameDarkAqua]];
                img = createPaperclipImageWithColor([NSColor systemRedColor], NO);
                [NSAppearance setCurrentAppearance:appearance];
            }
        }
        if (img == nil)
            img = createPaperclipImageWithColor([NSColor systemRedColor], NO);
        [img setAccessibilityDescription:NSLocalizedString(@"missing attachment", @"Accessibility description")];
        image[i] = img;
    }
    return image[i];
}

+ (NSImage *)redAnnotatedPaperclipImage;
{
    static NSImage *image[2] = {nil, nil};
    NSUInteger i = BDSKHasDarkAppearance(NSApp);
    if (image[i] == nil) {
        NSImage *img = nil;
        if (i == 1) {
            if (@available(macOS 10.14, *)) {
                NSAppearance *appearance = [NSAppearance currentAppearance];
                [NSAppearance setCurrentAppearance:[NSAppearance appearanceNamed:NSAppearanceNameDarkAqua]];
                img = createPaperclipImageWithColor([NSColor systemRedColor], YES);
                [NSAppearance setCurrentAppearance:appearance];
            }
        }
        if (img == nil)
            img = createPaperclipImageWithColor([NSColor systemRedColor], YES);
        [img setAccessibilityDescription:NSLocalizedString(@"missing attachment with notes", @"Accessibility description")];
        image[i] = img;
    }
    return image[i];
}

+ (NSImage *)annotatedPaperclipImage;
{
    static NSImage *image = nil;
    if (image == nil) {
        image = createPaperclipImageWithColor([NSColor colorWithGenericGamma22White:0.0 alpha:0.9], YES);
        [image setTemplate:YES];
        [image setAccessibilityDescription:NSLocalizedString(@"attachment with notes", @"Accessibility description")];
    }
    return image;
}

+ (NSImage *)URLImage;
{
    static NSImage *image = nil;
    if(image == nil) {
        image = [[NSWorkspace sharedWorkspace] iconForFileType:NSFileTypeForHFSTypeCode(kGenericURLIcon)];
        [image setAccessibilityDescription:NSLocalizedString(@"URL", @"Accessibility description")];
    }
    return image;
}

- (NSImage *)dragImageWithCount:(NSInteger)count;
{
    return [self dragImageWithCount:count inside:NO size:NSMakeSize(32.0, 32.0)];
}

- (NSImage *)dragImageWithCount:(NSInteger)count inside:(BOOL)inside size:(NSSize)size;
{
    if (NSEqualSizes(size, NSZeroSize))
        size = [self size];
    
    NSImage *labeledImage;
    NSRect targetRect = {NSZeroPoint, size};
    
    if (count > 1) {
        
        NSFont *countFont = [NSFont fontWithName:@"Helvetica" size:11.0] ?: [NSFont systemFontOfSize:11.0];
        NSDictionary *countAttrs = [NSDictionary dictionaryWithObjectsAndKeys:countFont, NSFontAttributeName, [NSColor whiteColor], NSForegroundColorAttributeName, nil];
        NSAttributedString *countString = [[NSAttributedString alloc] initWithString:[NSString stringWithFormat:@"%ld", (long)count] attributes:countAttrs];
        NSRect countRect = {NSZeroPoint, [countString size]};
        CGFloat countOffset = 0.5 * NSHeight(countRect);

        if (inside) {
            // large image, draw it inside the corner
            countRect.origin = NSMakePoint(NSMaxX(targetRect) - NSWidth(countRect) - countOffset - 2.0, 3.0);
        } else {
            // small image, draw it outside the corner
            countRect.origin = NSMakePoint(NSMaxX(targetRect), 0.0);
            size.width += ceil(NSWidth(countRect) + countOffset);
            size.height += ceil(countOffset);
            targetRect.origin.y += ceil(countOffset);
        }
        
        labeledImage = [[NSImage alloc] initWithSize:size];
        
        [labeledImage lockFocus];
        
        [self drawInRect:targetRect fromRect:NSZeroRect operation:NSCompositingOperationCopy fraction:1.0];
        
        // draw a count of the rows being dragged, similar to Mail.app
        [[NSColor systemRedColor] setFill];
        [NSBezierPath fillHorizontalOvalInRect:NSInsetRect(countRect, -countOffset, 0.0)];
        [countString drawInRect:countRect];
        
        [labeledImage unlockFocus];
        
        targetRect.size = size;
        targetRect.origin = NSZeroPoint;
        
    } else {
        
        labeledImage = self;
        
    }
	
    NSImage *dragImage = [[NSImage alloc] initWithSize:size];
	
	[dragImage lockFocus];
    [labeledImage drawInRect:targetRect fromRect:NSZeroRect operation:NSCompositingOperationCopy fraction:1.0];
	[dragImage unlockFocus];
	
	return dragImage;
}

- (instancetype)initBitmapWithSize:(NSSize)size scale:(CGFloat)scale drawingHandler:(void (^)(NSRect dstRect))drawingHandler {
    self = [self initWithSize:size];
    if (self) {
        [self addRepresentation:[NSBitmapImageRep imageRepWithSize:size scale:scale drawingHandler:drawingHandler]];
    }
    return self;
}

- (instancetype)initBitmapWithSize:(NSSize)size drawingHandler:(void (^)(NSRect dstRect))drawingHandler {
    self = [self initWithSize:size];
    if (self) {
        CGFloat scale;
        for (scale = 1.0; scale <= 2.0; scale *= 2.0)
            [self addRepresentation:[NSBitmapImageRep imageRepWithSize:size scale:scale drawingHandler:drawingHandler]];
    }
    return self;
}

- (instancetype)initSmallBitmapWithDrawingHandler:(void (^)(NSRect dstRect))drawingHandler {
    self = [self initWithSize:NSMakeSize(32.0, 32.0)];
    if (self) {
        CGFloat size;
        NSBitmapImageRep *imageRep = nil;
        for (size = 16.0; size <= 32.0; size *= 2.0) {
            CGFloat scale;
            for (scale = 1.0; scale <= 2.0; scale *= 2.0) {
                if (imageRep && [imageRep pixelsWide] == (NSInteger)(size * scale)) {
                    imageRep = [imageRep copy];
                    [imageRep setSize:NSMakeSize(size, size)];
                } else {
                    imageRep = [NSBitmapImageRep imageRepWithSize:NSMakeSize(size, size) scale:scale drawingHandler:drawingHandler];
                }
                [self addRepresentation:imageRep];
            }
        }
    }
    return self;
}

@end


@implementation NSBitmapImageRep (BDSKExtensions)

+ (instancetype)imageRepWithSize:(NSSize)size scale:(CGFloat)scale drawingHandler:(void (^)(NSRect dstRect))drawingHandler {
    NSBitmapImageRep *bmpImageRep = [[self alloc] initWithBitmapDataPlanes:NULL
                                            pixelsWide:size.width * scale
                                            pixelsHigh:size.height * scale
                                         bitsPerSample:8
                                       samplesPerPixel:4
                                              hasAlpha:YES
                                              isPlanar:NO
                                        colorSpaceName:NSCalibratedRGBColorSpace
                                          bitmapFormat:NSAlphaFirstBitmapFormat
                                           bytesPerRow:0
                                          bitsPerPixel:0];
    bmpImageRep = [bmpImageRep bitmapImageRepByRetaggingWithColorSpace:[NSColorSpace sRGBColorSpace]];
    [bmpImageRep setSize:size];
    [NSGraphicsContext saveGraphicsState];
    [NSGraphicsContext setCurrentContext:[NSGraphicsContext graphicsContextWithBitmapImageRep:bmpImageRep]];
    if (drawingHandler) drawingHandler((NSRect){NSZeroPoint, size});
    [NSGraphicsContext restoreGraphicsState];
    return bmpImageRep;
}

@end

