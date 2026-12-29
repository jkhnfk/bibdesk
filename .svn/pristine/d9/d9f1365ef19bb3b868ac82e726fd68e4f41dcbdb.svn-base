//
//  BDSKDocumentPreviewController.m
//  BibDesk
//
//  Created by Christiaan Hofman on 10/04/2026.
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

#import "BDSKDocumentPreviewController.h"
#import "BibDocument.h"
#import "BibDocument_DataSource.h"
#import "BibDocument_UI.h"
#import "BDSKZoomableTextView.h"
#import <FileView/FileView.h>
#import "BDSKTemplateParser.h"
#import "BDSKTemplate.h"
#import "BDSKTemplateObjectProxy.h"
#import "BDSKPreviewer.h"
#import "BDSKZoomablePDFView.h"
#import "BDSKStringConstants.h"
#import "NSFileManager_BDSKExtensions.h"
#import "NSString_BDSKExtensions.h"
#import "NSAttributedString_BDSKExtensions.h"
#import "NSTextView_BDSKExtensions.h"


@implementation BDSKDocumentPreviewController

@synthesize document, tabView, textView, fileView, previewDisplayTemplate;
@dynamic previewDisplay, PDFScaleFactor, currentScrollView, currentSelectionString;

- (NSString *)nibName {
    return @"DocumentPreview";
}

- (void)viewDidLoad {
    [super viewDidLoad];
    [textView setDelegate:document];
    [fileView setDelegate:document];
    [fileView setDataSource:document];
}

- (void)setDocument:(BibDocument *)newDocument {
    if (document != newDocument) {
        if (newDocument == nil) {
            [textView setDelegate:nil];
            [fileView setDataSource:nil];
            [fileView setDelegate:nil];
            [previewer terminate];
        }
        document = newDocument;
    }
}

- (void)prepareForTeXPreview {
    if (previewer == nil && [[NSUserDefaults standardUserDefaults] boolForKey:BDSKUsesTeXKey]) {
        previewer = [[BDSKPreviewer alloc] init];
        // make sure the views are loaded
        (void)[previewer window];
        [[previewer pdfView] setScaleFactor:pdfScaleFactor];
        [[tabView tabViewItemAtIndex:BDSKPreviewDisplayTeX] setView:[previewer tabView]];
    }
}

- (CGFloat)PDFScaleFactor {
    PDFView *pdfView = [previewer pdfView];
    if (pdfView)
        return [pdfView autoScales] ? 0.0 : [pdfView scaleFactor];
    else
        return pdfScaleFactor;
}

- (void)setPDFScaleFactor:(CGFloat)scaleFactor {
    PDFView *pdfView = [previewer pdfView];
    if (pdfView)
        [pdfView setScaleFactor:scaleFactor];
    pdfScaleFactor = scaleFactor;
}

- (void)displayTemplatedPreview {
    
    if([textView isHiddenOrHasHiddenAncestor] || NSIsEmptyRect([textView visibleRect]))
        return;
    
    NSArray *items = [document selectedPublications];
    NSUInteger maxItems = [[NSUserDefaults standardUserDefaults] integerForKey:BDSKPreviewMaxNumberKey];
    
    if (maxItems > 0 && [items count] > maxItems)
        items = [items subarrayWithRange:NSMakeRange(0, maxItems)];
    
    BDSKTemplate *template = [BDSKTemplate templateForStyle:previewDisplayTemplate] ?: [BDSKTemplate templateForStyle:[BDSKTemplate defaultPreviewTemplateName]] ?: [BDSKTemplate templateForStyle:[BDSKTemplate defaultStyleNameForFileType:@"rtf"]];
    NSAttributedString *templateString = nil;
    NSDictionary *docAttributes = nil;
    NSURL *tmpDirURL = nil;
    
    // make sure this is really one of the attributed string types...
    if(([template templateFormat] & BDSKTemplateFormatRichText)){
        templateString = [BDSKTemplateObjectProxy attributedStringByParsingTemplate:template withObject:document publications:items documentAttributes:&docAttributes];
    } else if (template) {
        // parse as plain text, so the HTML is interpreted properly by NSAttributedString
        NSString *str = [BDSKTemplateObjectProxy stringByParsingTemplate:template withObject:document publications:items];
        NSArray *accessoryURLs = [template accessoryFileURLs];
        // we generally assume UTF-8 encoding for all template-related files
        if ([accessoryURLs count] > 0) {
            NSFileManager *fm = [NSFileManager defaultManager];
            tmpDirURL = [fm uniqueTemporaryDirectoryURLWithBasename:@""];
            for (NSURL *accessoryURL in accessoryURLs)
                [fm createSymbolicLinkAtURL:[tmpDirURL URLByAppendingPathComponent:[accessoryURL lastPathComponent] isDirectory:NO] withDestinationURL:accessoryURL error:NULL];
        }
        if ([template templateFormat] == BDSKTemplateFormatPlainHTML) {
            templateString = [[NSAttributedString alloc] initWithHTML:[str dataUsingEncoding:NSUTF8StringEncoding] baseURL:tmpDirURL documentAttributes:&docAttributes];
        } else if (tmpDirURL) {
            NSURL *tmpFileURL = [[NSFileManager defaultManager] uniqueFileURLWithName:[@"templatepreview" stringByAppendingPathExtension:[template fileExtension]] atURL:tmpDirURL isDirectory:NO];
            [str writeToURL:tmpFileURL atomically:NO encoding:NSUTF8StringEncoding error:NULL];
            templateString = [[NSAttributedString alloc] initWithURL:tmpFileURL options:@{} documentAttributes:&docAttributes error:NULL];
        } else {
            templateString = [[NSAttributedString alloc] initWithString:str attributes:@{NSFontAttributeName:[NSFont userFontOfSize:0.0]}];
        }
    }
    
    NSColor *backgroundColor = [docAttributes objectForKey:NSBackgroundColorDocumentAttribute];
    
    // do this _before_ messing with the text storage; otherwise you can have a leftover selection that ends up being out of range
    static NSArray *zeroRanges = nil;
    if (zeroRanges == nil) zeroRanges = [[NSArray alloc] initWithObjects:[NSValue valueWithRange: NSMakeRange(0, 0)], nil];
    
    NSTextStorage *textStorage = [textView textStorage];
    [textView setSelectedRanges:zeroRanges];
    [textStorage beginEditing];
    if (templateString)
        [textStorage setAttributedString:templateString];
    else
        [[textStorage mutableString] setString:@""];
    if (@available(macOS 10.14, *)) {
        if (backgroundColor == nil)
            [textStorage addTextColorAttribute];
    }
    [textStorage endEditing];
    [textView didChangeText];
    
    if (tmpDirURL)
        [[NSFileManager defaultManager] cleanupTemporaryDirectoryAtURL:tmpDirURL];
    
    [textView setBackgroundColor:backgroundColor ?: [NSColor controlBackgroundColor]];
    
    NSString *searchString = [document searchString];
    if ([NSString isEmptyString:searchString] == NO)
        [textView highlightComponentsOfSearchString:searchString];
}

- (void)updatePreview {
    switch ([self previewDisplay]) {
        case BDSKPreviewDisplayText:
            [self displayTemplatedPreview];
            break;
        case BDSKPreviewDisplayFiles:
            // this is updated separately
            break;
        case BDSKPreviewDisplayTeX:
            [[previewer tabView] selectFirstTabViewItem:nil];
            [document updatePreviewer:previewer];
            break;
    }
}

- (BDSKPreviewDisplay)previewDisplay {
    return [tabView indexOfTabViewItem:[tabView selectedTabViewItem]];
}

- (void)setPreviewDisplay:(BDSKPreviewDisplay)previewDisplay {
    BDSKPreviewDisplay currentDisplay = [self previewDisplay];
    if (previewDisplay != currentDisplay) {
        if (previewDisplay == BDSKPreviewDisplayTeX)
            [self prepareForTeXPreview];
        else if (currentDisplay == BDSKPreviewDisplayTeX)
            [previewer updateWithoutBibTeXString];
        [tabView selectTabViewItemAtIndex:previewDisplay];
    }
}

- (NSScrollView *)currentScrollView {
    if ([[self view] isHiddenOrHasHiddenAncestor])
        return nil;
    switch ([self previewDisplay]) {
        case BDSKPreviewDisplayText:
            return [textView enclosingScrollView];
        case BDSKPreviewDisplayFiles:
            return [fileView enclosingScrollView];
        case BDSKPreviewDisplayTeX:
            return [[previewer logView] window] ? [[previewer logView] enclosingScrollView] : [[previewer pdfView] scrollView];
    }
}

- (NSString *)currentSelectionString {
    if ([[self view] isHiddenOrHasHiddenAncestor])
        return nil;
    NSString *string = nil;
    switch ([self previewDisplay]) {
        case BDSKPreviewDisplayText:
        {
            NSRange selRange = [textView selectedRange];
            if (selRange.length > 0)
                string = [[textView string] substringWithRange:selRange];
            break;
        }
        case BDSKPreviewDisplayTeX:
            if ([[previewer logView] window]) {
                NSRange selRange = [[previewer logView] selectedRange];
                if (selRange.length > 0)
                    string = [[[previewer logView] string] substringWithRange:selRange];
            } else {
                string = [[[previewer pdfView] currentSelection] string];
            }
            break;
        default:
            break;
    }
    return [NSString isEmptyString:string] ? nil : string;
}

@end
