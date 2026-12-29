//
//  FVTextIcon.m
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

#import "FVTextIcon.h"
#import "FVIcon_Private.h"
#import "FVUtilities.h"

@implementation FVTextIcon

+ (BOOL)canInitWithURL:(NSURL *)aURL withType:(NSString *)type
{
    return FVCanInitTextWithURLOfType(aURL, type);
}

- (id)initWithURL:(NSURL *)aURL drawsLinkBadge:(BOOL)drawsLinkBadge isPlainText:(BOOL)isPlainText
{
    self = [super initWithURL:aURL drawsLinkBadge:drawsLinkBadge];
    if (self) {
        _isPlainText = isPlainText;
    }
    return self;
}

- (id)initWithURL:(NSURL *)aURL drawsLinkBadge:(BOOL)drawsLinkBadge
{
    return [self initWithURL:aURL drawsLinkBadge:drawsLinkBadge isPlainText:NO];
}

// overridden from FVImageIcon to get an image based on an attributed string
- (CGImageRef)_copySourceImageAtFullSize:(BOOL *)isFullSize
{
    // originally kept the attributed string as an ivar, but it's not worth it in most cases
    
    NSDictionary *documentAttributes = nil;
    NSMutableAttributedString *attrString = nil;
    
    /*
     This is a minor optimization: NSAttributedString creates a bunch of temporary objects for pasteboard
     translation when reading a file, but we avoid that by loading with NSString directly.  Interestingly,
     this also appears to be at least a partial workaround for rdar://problem/5775728 (CoreGraphics memory leaks),
     since Instruments shows I'm only leaking a single NSConcreteAttributedString here now.
     */
    if (_isPlainText) {
        NSStringEncoding enc;
        NSString *text = [[NSString alloc] initWithContentsOfURL:_fileURL usedEncoding:&enc error:NULL];
        if (nil == text)
            text = [[NSString alloc] initWithContentsOfURL:_fileURL encoding:NSMacOSRomanStringEncoding error:NULL];
        
        if (text) {
            attrString = [[NSMutableAttributedString alloc] initWithString:text];
        }
    }
    
    // not plain text, so try to load with NSAttributedString
    if (nil == attrString) {
        /*
         Occasionally NSAttributedString might end up calling NSHTMLReader/WebKit to load a file, which raises
         an exception and crashes on 10.4.  The workaround is to always load on the main thread on 10.4.
         */
        attrString = [[NSMutableAttributedString alloc] initWithURL:_fileURL options:[NSDictionary dictionary] documentAttributes:&documentAttributes error:NULL];
    }
    
    // plain text failed and so did NSAttributedString, so display a mildly unhelpful error message
    if (nil == attrString) {
        NSBundle *bundle = [NSBundle bundleForClass:[FVTextIcon class]];
        NSString *err = [NSLocalizedStringFromTableInBundle(@"Unable to read text file ", @"FileView", bundle, @"error message with single trailing space") stringByAppendingString:[_fileURL path]];
        attrString = [[NSMutableAttributedString alloc] initWithString:err];
    }
    FVAPIParameterAssert(nil != attrString);
    
    CFMutableAttributedStringRef cfAttrString = (CFMutableAttributedStringRef)CFBridgingRetain(attrString);
    
    // set up page layout parameters
    CGRect paperRect = CGRectMake(0.0, 0.0, FVDefaultPaperWidth, FVDefaultPaperHeight);
    CGRect textRect = CGRectZero;
    CGFloat left, right, top, bottom;
    // use a symmetric margins by default
    left = right = FVSideMargin;
    top = bottom = FVTopMargin;

    // white page background
    CGFloat backgroundComps[4] = { 1.0, 1.0, 1.0, 1.0 };
    
    // use a monospaced font for plain text
    if (nil == documentAttributes || [[documentAttributes objectForKey:NSDocumentTypeDocumentAttribute] isEqualToString:NSPlainTextDocumentType]) {
        CTFontRef font = CTFontCreateUIFontForLanguage(kCTFontUIFontUserFixedPitch, 0, NULL);
        CFAttributedStringSetAttribute(cfAttrString, CFRangeMake(0, [attrString length]), kCTFontAttributeName, font);
        CFRelease(font);
    }
    else if (nil != documentAttributes) {
        
        id value;
        if ((value = [documentAttributes objectForKey:NSLeftMarginDocumentAttribute]))
            left = [value doubleValue];
        if ((value = [documentAttributes objectForKey:NSRightMarginDocumentAttribute]))
            right = [value doubleValue];
        if ((value = [documentAttributes objectForKey:NSTopMarginDocumentAttribute]))
            top = [value doubleValue];
        if ((value = [documentAttributes objectForKey:NSBottomMarginDocumentAttribute]))
            bottom = [value doubleValue];
        if ((value = [documentAttributes objectForKey:NSPaperSizeDocumentAttribute]))
            paperRect.size = NSSizeToCGSize([value sizeValue]);
        
        NSColor *nsColor = [documentAttributes objectForKey:NSBackgroundColorDocumentAttribute];
        nsColor = [nsColor colorUsingColorSpaceName:NSDeviceRGBColorSpace];
        [nsColor getRed:&backgroundComps[0] green:&backgroundComps[1] blue:&backgroundComps[2] alpha:&backgroundComps[3]];
    }
    
    textRect.size.width = paperRect.size.width - left - right;
    textRect.size.height = paperRect.size.height - top - bottom;
    textRect.origin.x = left;
    textRect.origin.y = bottom;

    FVBitmapContext *context = [FVBitmapContext bitmapContextWithSize:NSMakeSize(paperRect.size.width * FVDefaultScale, paperRect.size.height * FVDefaultScale)];
    CGContextRef ctxt = [context graphicsPort];
    
    /*
     NSGraphicsContext is required for NSColor attributes.  See http://lists.apple.com/archives/Quartz-dev/2008/Jun/msg00043.html
     Unfortunately, colored underlines apparently aren't supported by CT; CTStringAttributes.h says that the color of those
     attributes is taken from the foreground text color, which is kind of lame.  Strikethrough apparently isn't supported at all.
     */
    [NSGraphicsContext saveGraphicsState];
    [NSGraphicsContext setCurrentContext:[context graphicsContext]];

    CGContextScaleCTM(ctxt, FVDefaultScale, FVDefaultScale);
    
    CGContextSetTextMatrix(ctxt, CGAffineTransformIdentity);
    CGContextSetRGBFillColor(ctxt, backgroundComps[0], backgroundComps[1], backgroundComps[2], backgroundComps[3]);
    CGContextFillRect(ctxt, paperRect);
    
    CTFramesetterRef framesetter = CTFramesetterCreateWithAttributedString(cfAttrString);
    
    CGMutablePathRef framePath = CGPathCreateMutable();
    CGPathAddRect(framePath, NULL, textRect);
    CTFrameRef frame = CTFramesetterCreateFrame(framesetter, CFRangeMake(0, 0), framePath, NULL);
    CFRelease(framePath);
    CFRelease(framesetter);
    
    CTFrameDraw(frame, ctxt);
    CGContextFlush(ctxt);
    CFRelease(frame);
    
    [NSGraphicsContext restoreGraphicsState];
    
    CGImageRef image = CGBitmapContextCreateImage(ctxt);
    
    CFRelease(cfAttrString);
    
    // don't need to resample for _fullImage
    *isFullSize = YES;
    
    return image;
}

@end
