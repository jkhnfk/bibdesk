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

#import <AppKit/AppKit.h>
#include <CoreFoundation/CoreFoundation.h>
#include <CoreServices/CoreServices.h>
#include <QuickLook/QuickLook.h>
#import "BDSKSyntaxHighlighter.h"
#import <QuartzCore/QuartzCore.h>

/* -----------------------------------------------------------------------------
    Generate a thumbnail for file

   This function's job is to create thumbnail for designated file as fast as possible
   ----------------------------------------------------------------------------- */

// Same size as [[NSPrintInfo sharedPrintInfo] paperSize] on my system
// NSPrintInfo must not be used in a non-main thread (and it's hellishly slow in some circumstances)
static const NSSize _paperSize = (NSSize) { 612, 792 };

// page margins 20 pt on all edges
static const CGFloat _horizontalMargin = 20;
static const CGFloat _verticalMargin = 20;

// readable in Cover Flow view, and distinguishable as text in icon view
static const CGFloat _fontSize = 20;

static const CGFloat _lineSpacing = 24;

static void addDictionaryWithAttributeAndValue(NSMutableArray *array, NSString *attribute, id value, BOOL conditional)
{
    if (conditional == NO || value != nil) {
        NSDictionary *dict = [[NSDictionary alloc] initWithObjectsAndKeys:attribute, @"attributeName", value ?: @"", @"attributeValue", nil];
        [array addObject:dict];
    }
}

static void addDictionariesFromMultivaluedAttribute(NSMutableArray *array, NSString *attribute, NSArray *values)
{
    for (id value in values) {
        addDictionaryWithAttributeAndValue(array, attribute, value, NO);
        // empty attribute name for the rest
        attribute = @"";
    }
}

static NSArray *createValuesForMetadata(id anItem)
{
    NSMutableArray *values = [[NSMutableArray alloc] init];
    
    NSDateFormatter *dateFormatter = [[NSDateFormatter alloc] init];
    [dateFormatter setLocale:[NSLocale localeWithLocaleIdentifier:@"en_US_POSIX"]];
    [dateFormatter setCalendar:[NSCalendar calendarWithIdentifier:NSCalendarIdentifierGregorian]];
    [dateFormatter setDateFormat:@"yyyy"];
    
    // anItem is key-value coding compliant
    addDictionaryWithAttributeAndValue(values, @"Container:", [anItem valueForKey:@"net_sourceforge_bibdesk_container"], NO);
    addDictionaryWithAttributeAndValue(values, @"Title:", [anItem valueForKey:(__bridge NSString *)kMDItemTitle], NO);
    addDictionaryWithAttributeAndValue(values, @"Year:", [dateFormatter stringFromDate:[anItem valueForKey:@"net_sourceforge_bibdesk_publicationdate"]], NO);
    addDictionariesFromMultivaluedAttribute(values, @"Authors:", [anItem valueForKey:(__bridge NSString *)kMDItemAuthors]);
    addDictionariesFromMultivaluedAttribute(values, @"Editors:", [anItem valueForKey:(__bridge NSString *)kMDItemEditors]);
    addDictionariesFromMultivaluedAttribute(values, @"Keywords:", [anItem valueForKey:(__bridge NSString *)kMDItemKeywords]);
    
    return values;
}

static NSArray *createValuesForSearch(id anItem)
{
    NSMutableArray *values = [[NSMutableArray alloc] init];
    
    // anItem is key-value coding compliant
    addDictionaryWithAttributeAndValue(values, @"Name:", [anItem valueForKey:@"name"], NO);
    addDictionaryWithAttributeAndValue(values, @"Type:", [anItem valueForKey:@"type"], NO);
    addDictionaryWithAttributeAndValue(values, @"Database:", [anItem valueForKey:@"database"], YES);
    addDictionaryWithAttributeAndValue(values, @"Host:", [anItem valueForKey:@"host"], YES);
    addDictionaryWithAttributeAndValue(values, @"Port:", [anItem valueForKey:@"port"], YES);
    addDictionaryWithAttributeAndValue(values, @"Search term:", [anItem valueForKey:@"search term"], YES);
    
    return values;
}

// returns a string with monospaced font
static NSAttributedString *createAttributedStringWithContentsOfURLByGuessingEncoding(NSURL *url, bool isBibTeX)
{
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
        if (true == isBibTeX)
            attrString = [[BDSKSyntaxHighlighter highlightedStringWithBibTeXString:shortString] mutableCopy];
        else
            attrString = [[NSMutableAttributedString alloc] initWithString:shortString];
    }
    
    if (attrString) {
        NSFont *fpFont = [NSFont userFixedPitchFontOfSize:_fontSize];
        [attrString addAttribute:NSFontAttributeName value:fpFont range:NSMakeRange(0, [attrString length])];
    }
    
    return attrString;
}

// returns a string with monospaced font
static NSAttributedString *createAttributedStringWithItems(NSArray *items)
{
    NSMutableAttributedString *attrString = [[NSMutableAttributedString alloc] init];
    NSInteger length = 2 + [[items valueForKeyPath:@"@max.attributeName.length"] integerValue];
    
    for (NSDictionary *item in items) {
        NSMutableString *string = [[item valueForKey:@"attributeName"] mutableCopy];
        while ([string length] < length)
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
static void drawAttributedStringInContext(CGContextRef context, NSAttributedString *attrString)
{
    NSRect stringRect = NSMakeRect(0, 0, _paperSize.width - 2 * _horizontalMargin, _paperSize.height - 2 * _verticalMargin);
    NSTextStorage *textStorage = createTextStorage(stringRect.size);
    [textStorage beginEditing];
    [textStorage setAttributedString:attrString];
    
    [textStorage endEditing];
    
    CGContextSaveGState(context);
    
    CGContextSetGrayFillColor(context, 1, 1);
    CGContextFillRect(context, (CGRect){CGPointZero, NSSizeToCGSize(_paperSize)});
    
    CGAffineTransform t1 = CGAffineTransformMakeTranslation(_horizontalMargin, _paperSize.height - _verticalMargin);
    CGAffineTransform t2 = CGAffineTransformMakeScale(1, -1);
    CGAffineTransform pageTransform = CGAffineTransformConcat(t2, t1);
    CGContextConcatCTM(context, pageTransform);
    
    // objectAtIndex:0 is safe, since we added these to the text storage (so there's at least one)
    NSLayoutManager *lm = [[textStorage layoutManagers] objectAtIndex:0];
    NSTextContainer *tc = [[lm textContainers] objectAtIndex:0];
    
    // we now have a properly flipped graphics context, so force layout and then draw the text
    NSRange glyphRange = [lm glyphRangeForBoundingRect:stringRect inTextContainer:tc];
    stringRect = [lm usedRectForTextContainer:tc];
    
    // NSRunStorage raises if we try drawing a zero length range (happens if you have an empty text file)
    if (glyphRange.length > 0) {
        NSGraphicsContext *nsContext = [NSGraphicsContext graphicsContextWithGraphicsPort:context flipped:YES];
        [NSGraphicsContext saveGraphicsState];
        [NSGraphicsContext setCurrentContext:nsContext];
        
        [lm drawBackgroundForGlyphRange:glyphRange atPoint:stringRect.origin];
        [lm drawGlyphsForGlyphRange:glyphRange atPoint:stringRect.origin];
        
        [NSGraphicsContext restoreGraphicsState];
    }
    CGContextRestoreGState(context);
}

OSStatus GenerateThumbnailForURL(void *thisInterface, QLThumbnailRequestRef thumbnail, CFURLRef url, CFStringRef contentTypeUTI, CFDictionaryRef options, CGSize maxSize)
{
    bool didGenerate = false;
    
    @autoreleasepool {
        NSAttributedString *attrString = nil;
        
        if (UTTypeEqual(contentTypeUTI, CFSTR("net.sourceforge.bibdesk.bdskcache"))) {
            NSDictionary *dictionary = [NSDictionary dictionaryWithContentsOfURL:(__bridge NSURL *)url error:NULL];
            NSArray *values = createValuesForMetadata(dictionary);
            attrString = createAttributedStringWithItems(values);
        } else if (UTTypeEqual(contentTypeUTI, CFSTR("net.sourceforge.bibdesk.bdsksearch"))) {
            NSDictionary *dictionary = [NSDictionary dictionaryWithContentsOfURL:(__bridge NSURL *)url error:NULL];
            NSArray *values = createValuesForSearch(dictionary);
            attrString = createAttributedStringWithItems(values);
        } else if (UTTypeEqual(contentTypeUTI, CFSTR("org.tug.tex.bibtex"))) {
            attrString = createAttributedStringWithContentsOfURLByGuessingEncoding((__bridge NSURL *)url, YES);
        } else if (UTTypeConformsTo(contentTypeUTI, kUTTypeText)) {
            // this handles RIS and other plain text types that we support, sans highlighting
            attrString = createAttributedStringWithContentsOfURLByGuessingEncoding((__bridge NSURL *)url, NO);
        }
        
        if (attrString) {
            CGContextRef ctxt = QLThumbnailRequestCreateContext(thumbnail, NSSizeToCGSize(_paperSize), FALSE, NULL);
            
            drawAttributedStringInContext(ctxt, attrString);
            
            QLThumbnailRequestFlushContext(thumbnail, ctxt);
            CGContextRelease(ctxt);
            
            didGenerate = true;
        }
    }
    
    /* fallback case: draw the file icon using Icon Services */
    if (false == didGenerate) {
        
        NSImage *icon = [[NSWorkspace sharedWorkspace] iconForFile:[(__bridge NSURL *)url path]];
        CGFloat size = MIN(maxSize.width, maxSize.height);
        NSRect drawFrame = NSMakeRect(0.0, 0.0, size, size);
        CGRect cgrect = *(CGRect *)&drawFrame;
        
        if (icon) {
            CGContextRef ctxt = QLThumbnailRequestCreateContext(thumbnail, cgrect.size, TRUE, NULL);
            [NSGraphicsContext setCurrentContext:[NSGraphicsContext graphicsContextWithGraphicsPort:ctxt flipped:NO]];
            CGContextClearRect(ctxt, cgrect);
            CGContextSetInterpolationQuality(ctxt, kCGInterpolationHigh);
            [icon drawInRect:drawFrame];
            QLThumbnailRequestFlushContext(thumbnail, ctxt);
            CGContextRelease(ctxt);
        }
    }
        
    return noErr;
}

void CancelThumbnailGeneration(void* thisInterface, QLThumbnailRequestRef thumbnail)
{
    // implement only if supported
}
