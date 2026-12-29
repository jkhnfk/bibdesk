//
//  BDSKWebGroupViewController.m
//  Bibdesk
//
//  Created by Michael McCracken on 1/26/07.

/*
 This software is Copyright (c) 2007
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
 
 - Neither the name of Michael McCracken nor the names of any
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

#import "BDSKWebGroupViewController.h"
#import <WebKit/WebKit.h>
#import "BDSKWebView.h"
#import "BDSKEdgeView.h"
#import "BDSKAddressTextField.h"
#import "BDSKAddressTextFieldCell.h"
#import "BDSKFieldEditor.h"
#import "BibDocument.h"
#import "BDSKBookmarkController.h"
#import "BDSKBookmark.h"
#import "NSMenu_BDSKExtensions.h"
#import "NSImage_BDSKExtensions.h"
#import "NSString_BDSKExtensions.h"
#import "NSURL_BDSKExtensions.h"
#import "NSPasteboard_BDSKExtensions.h"
#import "BDSKWebIconDatabase.h"

static char BDSKWebViewObservationContext;

#define MAX_HISTORY 50
#define BACK_SEGMENT_INDEX 0
#define FORWARD_SEGMENT_INDEX 1

@implementation BDSKWebGroupViewController

@synthesize urlField, backForwardButton;
@dynamic webView;

- (instancetype)initWithNibName:(NSString *)nibNameOrNil bundle:(NSBundle *)nibBundleOrNil {
    self = [super initWithNibName:@"BDSKWebGroupView" bundle:nil];
    return self;
}

- (void)dealloc {
    [urlField setDelegate:nil];
}

- (void)updateNavigationButtons {
    BDSKWebView *webView = [self webView];
    NSButton *button = [urlField button];
    [backForwardButton setEnabled:[webView canGoBack] forSegment:BACK_SEGMENT_INDEX];
    [backForwardButton setEnabled:[webView canGoForward] forSegment:FORWARD_SEGMENT_INDEX];
    if ([webView isLoading]) {
        [button setImage:[NSImage imageNamed:NSImageNameStopProgressTemplate]];
        [button setToolTip:NSLocalizedString(@"Cancel download", @"Tool tip message")];
        [button setKeyEquivalent:@"."];
    } else {
        [button setImage:[NSImage imageNamed:NSImageNameRefreshTemplate]];
        [button setToolTip:NSLocalizedString(@"Reload page", @"Tool tip message")];
        [button setKeyEquivalent:@"r"];
    }
}

- (void)viewDidLoad {
    [super viewDidLoad];
    
    // navigation views
    BDSKEdgeView *edgeView = (BDSKEdgeView *)[self view];
    [edgeView setEdges:BDSKRectEdgesMinY];
    [edgeView setColor:[edgeView colorForEdge:NSRectEdgeMaxY] forEdge:NSRectEdgeMinY];
    [edgeView setReflectViewEnabled:NO];
    
    NSMenu *menu = [[NSMenu alloc] init];
    [menu setDelegate:self];
    [backForwardButton setMenu:menu forSegment:BACK_SEGMENT_INDEX];
    menu = [[NSMenu alloc] init];
    [menu setDelegate:self];
    [backForwardButton setMenu:menu forSegment:FORWARD_SEGMENT_INDEX];
    
    // update the buttons, we should not be loading at this point
    [self updateNavigationButtons];
    
    [urlField registerForDraggedTypes:@[NSPasteboardTypeURL, NSPasteboardTypeFileURL, NSURLPboardType, NSFilenamesPboardType]];
    
    NSButton *button = [urlField button];
    [button setTarget:self];
    [button setAction:@selector(stopOrReloadAction:)];
    [button setKeyEquivalentModifierMask:NSEventModifierFlagCommand];
    [button setEnabled:YES];
}

#pragma mark Accessors

- (BDSKWebView *)webView {
    return [self representedObject];
}

- (void)setWebView:(BDSKWebView *)newWebView {
    BDSKWebView *oldWebView = [self representedObject];
    if (oldWebView != newWebView) {
        if (oldWebView) {
            @try {
                [oldWebView removeObserver:self forKeyPath:@"URL" context:&BDSKWebViewObservationContext];
                [oldWebView removeObserver:self forKeyPath:@"mainFrameIcon" context:&BDSKWebViewObservationContext];
                [oldWebView removeObserver:self forKeyPath:@"loading" context:&BDSKWebViewObservationContext];
            }
            @catch (id e) {}
        }
        [self setRepresentedObject:newWebView];
        if (newWebView) {
            [newWebView addObserver:self forKeyPath:@"URL" options:NSKeyValueObservingOptionInitial context:&BDSKWebViewObservationContext];
            [newWebView addObserver:self forKeyPath:@"mainFrameIcon" options:NSKeyValueObservingOptionInitial context:&BDSKWebViewObservationContext];
            [newWebView addObserver:self forKeyPath:@"loading" options:NSKeyValueObservingOptionInitial context:&BDSKWebViewObservationContext];
        }
    }
}

#pragma mark Actions

- (IBAction)changeURL:(id)sender {
    NSString *newURLString = [sender stringValue];
    
    if ([NSString isEmptyString:newURLString] == NO) {
        NSURL *theURL = [NSURL URLWithStringByNormalizingPercentEscapes:newURLString];
        if ([theURL scheme] == nil) {
            if ([newURLString isAbsolutePath])
                theURL = [NSURL fileURLWithPath:newURLString isDirectory:NO];
            else
                theURL = [NSURL URLWithStringByNormalizingPercentEscapes:[@"https://" stringByAppendingString:newURLString]];
        }
        [[self webView] setURL:theURL];
    }
}

- (IBAction)goBackForward:(id)sender {
    WebView *webView = [self webView];
    if([sender selectedSegment] == 0)
        [webView goBack:sender];
    else
        [webView goForward:sender];
}

- (IBAction)stopOrReloadAction:(id)sender {
    WebView *webView = [self webView];
	if ([webView isLoading])
		[webView stopLoading:sender];
	else
		[webView reload:sender];
}

- (void)goBackForwardInHistory:(id)sender {
    WebHistoryItem *item = [sender representedObject];
    if (item)
        [[self webView] goToBackForwardItem:item];
}

#pragma mark KVO

- (void)observeValueForKeyPath:(NSString *)keyPath ofObject:(id)object change:(NSDictionary<NSKeyValueChangeKey,id> *)change context:(void *)context {
    if (context == &BDSKWebViewObservationContext) {
        BDSKWebView *webView = [self webView];
        if ([keyPath isEqualToString:@"URL"])
            [urlField setURL:[webView URL]];
        else if ([keyPath isEqualToString:@"mainFrameIcon"])
            [[urlField imageView] setImage:[webView mainFrameIcon] ?: [NSImage imageNamed:@"Bookmark"]];
        else if ([keyPath isEqualToString:@"loading"])
            [self updateNavigationButtons];
    } else {
        [super observeValueForKeyPath:keyPath ofObject:object change:change context:context];
    }
}

#pragma mark NSMenu delegate protocol

- (void)menuNeedsUpdate:(NSMenu *)menu {
    WebBackForwardList *backForwardList = [[self webView] backForwardList];
    id items = nil;
    if (menu == [backForwardButton menuForSegment:BACK_SEGMENT_INDEX])
        items = [[backForwardList backListWithLimit:MAX_HISTORY] reverseObjectEnumerator];
    else if (menu == [backForwardButton menuForSegment:FORWARD_SEGMENT_INDEX])
        items = [backForwardList forwardListWithLimit:MAX_HISTORY];
    else
        return;
    [menu removeAllItems];
    for (WebHistoryItem *item in items) {
        NSString *title = [item title];
        if ([NSString isEmptyString:title]) {
            NSURL *url = [NSURL URLWithString:[item URLString]];
            title = [url isFileURL] ? [url lastPathComponent] : [[url absoluteString] stringByRemovingPercentEncoding];
        }
        NSMenuItem *menuItem = [menu addItemWithTitle:title action:@selector(goBackForwardInHistory:) keyEquivalent:@""];
        [menuItem setImageAndSize:[[BDSKWebIconDatabase sharedDatabase] iconForURLString:[item URLString]] ?: [NSImage imageNamed:@"Bookmark"]];
        [menuItem setTarget:self];
        [menuItem setRepresentedObject:item];
    }
}

#pragma mark TextField delegates

- (id)windowWillReturnFieldEditor:(NSWindow *)sender toObject:(id)anObject {
    if (anObject == urlField) {
        if (fieldEditor == nil) {
            fieldEditor = [[BDSKFieldEditor alloc] init];
            [(BDSKFieldEditor *)fieldEditor registerForDelegatedDraggedTypes:@[NSPasteboardTypeURL, NSPasteboardTypeFileURL, NSURLPboardType, NSFilenamesPboardType]];
        }
        return fieldEditor;
	}
    return nil;
}

- (NSDragOperation)dragTextField:(BDSKDragTextField *)textField validateDrop:(id <NSDraggingInfo>)sender {
    if ([sender draggingSource] != [urlField imageView] &&
        [[sender draggingPasteboard] canReadURL])
        return NSDragOperationEvery;
    return NSDragOperationNone;
}

- (BOOL)dragTextField:(BDSKDragTextField *)textField acceptDrop:(id <NSDraggingInfo>)sender {
    NSPasteboard *pboard = [sender draggingPasteboard];
    NSArray *urls = [pboard readURLs];
    
    if ([urls count] > 0) {
        NSURL *url = [urls objectAtIndex:0];
        if ([url isFileReferenceURL])
            url = [url filePathURL];
        NSString *urlString = [url absoluteString];
        [textField setStringValue:urlString];
        if ([textField currentEditor])
            [[textField currentEditor] setSelectedRange:NSMakeRange([urlString length], 0)];
        [self changeURL:textField];
        return YES;
    }
    return NO;
}

- (BOOL)control:(NSControl *)control textViewShouldAutoComplete:(NSTextView *)textView {
    return control == urlField;
}

- (NSRange)control:(NSControl *)control textView:(NSTextView *)textView rangeForUserCompletion:(NSRange)charRange {
    if (control == urlField) {
        // always complete the whole string
        return NSMakeRange(0, [[textView string] length]);
    } else {
        return charRange;
    }
}

static inline void addMatchesFromBookmarks(NSMutableArray *bookmarks, BDSKBookmark *bookmark, NSString *string) {
    if ([bookmark bookmarkType] == BDSKBookmarkTypeBookmark) {
        NSURL *url = [bookmark URL];
        NSString *urlString = [url absoluteString];
        NSUInteger loc = [urlString rangeOfString:string options:NSCaseInsensitiveSearch].location;
        if (loc == NSNotFound && [string rangeOfString:@"//:"].length == 0)
            loc = [urlString rangeOfString:[@"www." stringByAppendingString:string] options:NSCaseInsensitiveSearch].location;
        if (loc <= [[url scheme] length] + 3)
            [bookmarks addObject:urlString];
    } else if ([bookmark bookmarkType] == BDSKBookmarkTypeFolder) {
        NSUInteger i, iMax = [bookmark countOfChildren];
        for (i = 0; i < iMax; i++)
            addMatchesFromBookmarks(bookmarks, [bookmark objectInChildrenAtIndex:i], string);
    }
}

- (NSArray *)control:(NSControl *)control textView:(NSTextView *)textView completions:(NSArray *)words forPartialWordRange:(NSRange)charRange indexOfSelectedItem:(NSInteger *)anIndex {
    if (control == urlField) {
        NSMutableArray *matches = [NSMutableArray array];
        NSString *string = [textView string];
        if ([@"http://" hasCaseInsensitivePrefix:string] == NO && [@"https://" hasCaseInsensitivePrefix:string] == NO)
            addMatchesFromBookmarks(matches, [[BDSKBookmarkController sharedBookmarkController] bookmarkRoot], string);
        return matches;
    } else {
        return words;
    }
}

@end
