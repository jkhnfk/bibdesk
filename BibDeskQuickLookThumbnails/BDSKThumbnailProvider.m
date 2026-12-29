//
//  BDSKThumbnailProvider.m
//  BibDeskQuickLookThumbnails
//
//  Created by Christiaan Hofman on 21/05/2026.
/*
 This software is Copyright (c) 2026
 Christiaan Hofman. All rights reserved.

 Redistribution and use in source and binary forms, with or without
 modification, are permitted provided that the following conditions
 are met:

 - Redistributions of source code must retain the above copyright
   notice, this list of conditions and the following disclaimer.

 - Redistributions in binary form must reproduce the above copyright
    notice, this list of conditions and the following disclaimer in
    the documentation and/or other materials provided with the
    distribution.

 - Neither the name of Christiaan Hofman nor the names of any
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

#import "BDSKThumbnailProvider.h"
#import "BDSKSyntaxHighlighter.h"

// Same size as [[NSPrintInfo sharedPrintInfo] paperSize] on my system
// NSPrintInfo must not be used in a non-main thread (and it's hellishly slow in some circumstances)
static const CGSize _paperSize = (CGSize) { 612, 792 };

// page margins 20 pt on all edges
static const CGFloat _horizontalMargin = 20;
static const CGFloat _verticalMargin = 20;

// readable in Cover Flow view, and distinguishable as text in icon view
static const CGFloat _fontSize = 20;

static const CGFloat _lineSpacing = 24;

static const CGFloat _textFontSize = 12;

@implementation BDSKThumbnailProvider

+ (void)addAttribute:(NSString *)attribute forKey:(NSString *)key ofItem:(id)item conditional:(BOOL)conditional toArray:(NSMutableArray *)array {
    id value = [item valueForKey:key];
    if ([value isKindOfClass:[NSArray class]]) {
        for (id aValue in value) {
            [array addObject:@{@"attributeName":attribute, @"attributeValue":aValue}];
            attribute = @"";
        }
    } else if (conditional == NO || value != nil) {
        [array addObject:@{@"attributeName":attribute, @"attributeValue":value ?: @""}];
    }
}

+ (NSArray *)valuesForMetadata:(id)anItem {
    NSMutableArray *values = [[NSMutableArray alloc] init];
    
    NSDateFormatter *dateFormatter = [[NSDateFormatter alloc] init];
    [dateFormatter setLocale:[NSLocale localeWithLocaleIdentifier:@"en_US_POSIX"]];
    [dateFormatter setCalendar:[NSCalendar calendarWithIdentifier:NSCalendarIdentifierGregorian]];
    [dateFormatter setDateFormat:@"yyyy"];
    
    // anItem is key-value coding compliant
    [self addAttribute:@"Container:" forKey:@"net_sourceforge_bibdesk_container" ofItem:anItem conditional:NO toArray:values];
    [self addAttribute:@"Title:" forKey:(__bridge NSString *)kMDItemTitle ofItem:anItem conditional:NO toArray:values];
    [self addAttribute:@"Year:" forKey:@"net_sourceforge_bibdesk_publicationdate" ofItem:anItem conditional:NO toArray:values];
    [self addAttribute:@"Authors:" forKey:(__bridge NSString *)kMDItemAuthors ofItem:anItem conditional:YES toArray:values];
    [self addAttribute:@"Editors:" forKey:(__bridge NSString *)kMDItemEditors ofItem:anItem conditional:YES toArray:values];
    [self addAttribute:@"Keywords:" forKey:(__bridge NSString *)kMDItemKeywords ofItem:anItem conditional:YES toArray:values];
    
    return values;
}

+ (NSArray *)valuesForSearch:(id)anItem {
    NSMutableArray *values = [[NSMutableArray alloc] init];
    
    // anItem is key-value coding compliant
    [self addAttribute:@"Name:" forKey:@"name" ofItem:anItem conditional:NO toArray:values];
    [self addAttribute:@"Type:" forKey:@"type" ofItem:anItem conditional:NO toArray:values];
    [self addAttribute:@"Database:" forKey:@"database" ofItem:anItem conditional:NO toArray:values];
    [self addAttribute:@"Host:" forKey:@"host" ofItem:anItem conditional:YES toArray:values];
    [self addAttribute:@"Port:" forKey:@"port" ofItem:anItem conditional:YES toArray:values];
    [self addAttribute:@"Search term:" forKey:@"search term" ofItem:anItem conditional:YES toArray:values];
    
    return values;
}

// returns a string with monospaced font
+ (NSAttributedString *)attributedStringWithContentsOfURLByGuessingEncoding:(NSURL *)url isBibTeX:(BOOL)isBibTeX {
    NSStringEncoding usedEncoding;
    // this will try NSUTF8StringEncoding if the xattr fails
    NSString *content = [[NSString alloc] initWithContentsOfURL:(NSURL *)url usedEncoding:&usedEncoding error:NULL];
    if (nil == content)
        content = [[NSString alloc] initWithContentsOfURL:(NSURL *)url encoding:[NSString defaultCStringEncoding] error:NULL];
    if (nil == content)
        content = [[NSString alloc] initWithContentsOfURL:(NSURL *)url encoding:NSISOLatin1StringEncoding error:NULL];
    
    NSMutableAttributedString *attrString = nil;
    
    if (content) {
        NSString *shortString = [content substringToIndex:MIN(7000, [content length])];
        if (isBibTeX)
            attrString = [[BDSKSyntaxHighlighter highlightedStringWithBibTeXString:shortString] mutableCopy];
        else
            attrString = [[NSMutableAttributedString alloc] initWithString:shortString];
    }
    
    if (attrString) {
        NSFont *fpFont = [NSFont userFixedPitchFontOfSize:_textFontSize];
        [attrString addAttribute:NSFontAttributeName value:fpFont range:NSMakeRange(0, [attrString length])];
    }
    
    return attrString;
}

// returns a string with monospaced font
+ (NSAttributedString *)attributedStringWithItems:(NSArray *)items {
    NSMutableAttributedString *attrString = [[NSMutableAttributedString alloc] init];
    NSInteger length = 2 + [[items valueForKeyPath:@"@max.attributeName.length"] integerValue];
    
    for (NSDictionary *item in items) {
        NSMutableString *string = [[item valueForKey:@"attributeName"] mutableCopy];
        while ((NSInteger)[string length] < length)
            [string appendString:@" "];
        NSString *value = [item valueForKey:@"attributeValue"];
        [string appendString:value];
        [string appendString:@"\n"];
        [[attrString mutableString] appendString:string];
    }
    
    if (attrString) {
        NSFont *fpFont = [NSFont userFixedPitchFontOfSize:_fontSize];
        [attrString addAttribute:NSFontAttributeName value:fpFont range:NSMakeRange(0, [attrString length])];
        NSMutableParagraphStyle *parStyle = [[NSMutableParagraphStyle alloc] init];
        [parStyle setLineSpacing:_lineSpacing];
        [attrString addAttribute:NSParagraphStyleAttributeName value:parStyle range:NSMakeRange(0, [attrString length])];
    }
    
    return attrString;
}

// creates a new NSTextStorage/NSLayoutManager/NSTextContainer system suitable for drawing in a thread
static NSTextStorage *createTextStorage(NSSize size)
{
    NSTextStorage *textStorage = [[NSTextStorage alloc] init];
    NSLayoutManager *lm = [[NSLayoutManager alloc] init];
    NSTextContainer *tc = [[NSTextContainer alloc] init];
    [tc setContainerSize:size];
    [lm addTextContainer:tc];
    // don't let the layout manager use its threaded layout (see header)
    [lm setBackgroundLayoutEnabled:NO];
    [textStorage addLayoutManager:lm];
    
    return textStorage;
}

// assumes that the current NSGraphicsContext is the destination
static void drawAttributedString(CGContextRef context, NSAttributedString *attrString)
{
    NSRect stringRect = NSMakeRect(0, 0, _paperSize.width - 2 * _horizontalMargin, _paperSize.height - 2 * _verticalMargin);
    NSTextStorage *textStorage = createTextStorage(stringRect.size);
    [textStorage beginEditing];
    [textStorage setAttributedString:attrString];
    
    [textStorage endEditing];
    
    CGContextSaveGState(context);
    
    CGRect thumbnailRect = CGContextGetClipBoundingBox(context);
    
    CGContextSetGrayFillColor(context, 1, 1);
    CGContextFillRect(context, thumbnailRect);
    
    CGFloat scale = thumbnailRect.size.height / _paperSize.height;
    CGAffineTransform pageTransform = CGAffineTransformScale(CGAffineTransformTranslate(CGAffineTransformMakeScale(scale, scale), _horizontalMargin, _paperSize.height - _verticalMargin), 1, -1);
    CGContextConcatCTM(context, pageTransform);
    
    // objectAtIndex:0 is safe, since we added these to the text storage (so there's at least one)
    NSLayoutManager *lm = [[textStorage layoutManagers] objectAtIndex:0];
    NSTextContainer *tc = [[lm textContainers] objectAtIndex:0];
    
    // we now have a properly flipped graphics context, so force layout and then draw the text
    NSRange glyphRange = [lm glyphRangeForBoundingRect:stringRect inTextContainer:tc];
    stringRect = [lm usedRectForTextContainer:tc];
    
    // NSRunStorage raises if we try drawing a zero length range (happens if you have an empty text file)
    if (glyphRange.length > 0) {
        NSGraphicsContext *nsContext = [NSGraphicsContext graphicsContextWithCGContext:context flipped:YES];
        [NSGraphicsContext saveGraphicsState];
        [NSGraphicsContext setCurrentContext:nsContext];
        [lm drawBackgroundForGlyphRange:glyphRange atPoint:stringRect.origin];
        [lm drawGlyphsForGlyphRange:glyphRange atPoint:stringRect.origin];
        [NSGraphicsContext restoreGraphicsState];
    }
    CGContextRestoreGState(context);
    
}

static void drawLookingGlass(CGContextRef context)
{
    CGRect rect = CGContextGetClipBoundingBox(context);
    CGFloat d = 0.02 * CGRectGetHeight(rect);
    CGFloat m = CGRectGetMidX(rect);
    CGContextSaveGState(context);
    CGContextSetGrayStrokeColor(context, 0.6, 1);
    CGContextSetLineWidth(context, d);
    CGContextAddEllipseInRect(context, CGRectMake(m - 7 * d, 12 * d, 10 * d, 10 * d));
    CGContextStrokePath(context);
    CGContextSetLineWidth(context, 2 * d);
    CGContextMoveToPoint(context, m + 1.5 * d, 13.5 * d);
    CGContextAddLineToPoint(context, m + 7 * d, 8 * d);
    CGContextStrokePath(context);
    CGContextRestoreGState(context);
}

- (void)provideThumbnailForFileRequest:(QLFileThumbnailRequest *)request completionHandler:(void (^)(QLThumbnailReply *, NSError *))handler {
    NSURL *fileURL = [request fileURL];
    NSString *type = [[NSWorkspace sharedWorkspace] typeOfFile:[fileURL path] error:NULL];
    CGSize size = [request maximumSize];;
    
    if (_paperSize.height <= size.height)
        size = _paperSize;
    else
        size.width = size.height * _paperSize.width / _paperSize.height;

    // Second way: Draw the thumbnail into a context passed to your block, set up with Core Graphics's coordinate system.
    handler([QLThumbnailReply replyWithContextSize:size drawingBlock:^BOOL(CGContextRef context) {
        // Draw the thumbnail here.
        NSWorkspace *ws = [NSWorkspace sharedWorkspace];
        NSAttributedString *attrString = nil;
        BOOL isSearch = NO;
        
        if ([ws type:type conformsToType:@"net.sourceforge.bibdesk.bdskcache"]) {
            NSDictionary *dictionary = [NSDictionary dictionaryWithContentsOfURL:fileURL error:NULL];
            NSArray *values = [BDSKThumbnailProvider valuesForMetadata:dictionary];
            attrString = [BDSKThumbnailProvider attributedStringWithItems:values];
        } else if ([ws type:type conformsToType:@"net.sourceforge.bibdesk.bdsksearch"]) {
            NSDictionary *dictionary = [NSDictionary dictionaryWithContentsOfURL:fileURL error:NULL];
            NSArray *values = [BDSKThumbnailProvider valuesForSearch:dictionary];
            attrString = [BDSKThumbnailProvider attributedStringWithItems:values];
            isSearch = YES;
        } else if ([ws type:type conformsToType:@"org.tug.tex.bibtex"]) {
            attrString = [BDSKThumbnailProvider attributedStringWithContentsOfURLByGuessingEncoding:fileURL isBibTeX:YES];
        } else if ([ws type:type conformsToType:(__bridge NSString *)kUTTypePlainText]) {
            attrString = [BDSKThumbnailProvider attributedStringWithContentsOfURLByGuessingEncoding:fileURL isBibTeX:NO];
        }
        
        if (attrString) {
            drawAttributedString(context, attrString);
        }
        
        if (isSearch) {
            drawLookingGlass(context);
        }
        
        // Return YES if the thumbnail was successfully drawn inside this block.
        return attrString != nil;
    }], NULL);
}

@end
