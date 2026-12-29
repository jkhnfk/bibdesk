//
//  BDSKWebViewModalDialogController.m
//  Bibdesk
//
//  Created by Christiaan Hofman on 10/31/10.
/*
 This software is Copyright (c) 2010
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

#import "BDSKWebViewModalDialogController.h"
#import "BDSKWebView.h"
#import "BDSKStatusBar.h"


@implementation BDSKWebViewModalDialogController

@synthesize webView;

- (instancetype)init {
    NSUInteger mask = NSWindowStyleMaskTitled | NSWindowStyleMaskClosable | NSWindowStyleMaskMiniaturizable | NSWindowStyleMaskResizable;
    NSWindow *window = [[NSWindow alloc] initWithContentRect:NSMakeRect(0.0, 0.0, 200.0, 200.0) styleMask:mask backing:NSBackingStoreBuffered defer:YES];
    self = [self initWithWindow:window];
    if (self) {
        [window setTabbingMode:NSWindowTabbingModeDisallowed];
        [window setDelegate:self];
        webView = [[BDSKWebView alloc] init];
        [webView setDelegate:self];
        NSView *contentView = [window contentView];
        [webView setFrame:[contentView bounds]];
        [webView setTranslatesAutoresizingMaskIntoConstraints:NO];
        [contentView addSubview:webView];
        NSArray *constraints = @[
            [[webView leadingAnchor] constraintEqualToAnchor:[contentView leadingAnchor]],
            [[contentView trailingAnchor] constraintEqualToAnchor:[webView trailingAnchor]],
            [[webView topAnchor] constraintEqualToAnchor:[contentView topAnchor]],
            [[contentView bottomAnchor] constraintEqualToAnchor:[webView bottomAnchor]],
        ];
        [NSLayoutConstraint activateConstraints:constraints];
        bottomConstraint = [constraints lastObject];
    }
    return self;
}

- (void)dealloc {
    [webView setDelegate:nil];
}

- (void)windowWillClose:(NSNotification *)notification {
    [NSApp stopModal];
}

#pragma mark BDSKWebViewDelegate protocol

- (void)webView:(WebView *)sender setTitle:(NSString *)title {
    [[self window] setTitle:title];
}

- (void)webView:(WebView *)sender setStatusText:(NSString *)text {
    [statusBar setStringValue:text ?: @""];
}

- (void)webViewClose:(WebView *)sender {
    [[self window] close];
}

- (void)webViewRunModal:(WebView *)sender {
    // we can't use [NSApp runModalForWindow], because otherwise the webview does not download, and also it won't receive any close message from javascript
    // http://www.dejal.com/blog/2007/01/cocoa-topics-case-modal-webview
    NSModalSession session = [NSApp beginModalSessionForWindow:[self window]];
    for (;;) {
        if (NSModalResponseContinue != [NSApp runModalSession:session]) break;
        // tickle the default run loop to let the webview download or let a close message come through
        [[NSRunLoop currentRunLoop] limitDateForMode:NSDefaultRunLoopMode];
    }
    [NSApp endModalSession:session];
}

- (void)webView:(WebView *)sender setResizable:(BOOL)resizable {
    NSWindow *window = [self window];
    [window setShowsResizeIndicator:resizable];
    [[window standardWindowButton:NSWindowZoomButton] setEnabled:resizable];
    if (resizable) {
        [window setMinSize:NSMakeSize(100.0, 100.0)];
        [window setMaxSize:[([window screen] ?: [NSScreen mainScreen]) visibleFrame].size];
    } else {
        [window setMinSize:[window frame].size];
        [window setMaxSize:[window frame].size];
    }
}

- (void)webView:(WebView *)sender setFrame:(NSRect)frame {
    [[self window] setFrame:frame display:YES];
    if ([[self window] showsResizeIndicator] == NO) {
        [[self window] setMinSize:frame.size];
        [[self window] setMaxSize:frame.size];
    }
}

- (void)webView:(WebView *)sender setStatusBarVisible:(BOOL)visible {
    if (visible != [statusBar isVisible]) {
        if (visible && statusBar == nil) {
            statusBar = [[BDSKStatusBar alloc] initWithFrame:NSMakeRect(0.0, 0.0, NSWidth([webView frame]), 22.0)];
            [statusBar setTranslatesAutoresizingMaskIntoConstraints:NO];
            [[[statusBar heightAnchor] constraintEqualToConstant:22.0] setActive:YES];
            [statusBar setBottomConstraint:bottomConstraint];
        }
        [statusBar toggleBelowView:webView animate:NO];
    }
}

@end
