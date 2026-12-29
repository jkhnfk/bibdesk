//
//  BDSKWebView.h
//  Bibdesk
//
//  Created by Christiaan Hofman on 10/24/10.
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

#import <Cocoa/Cocoa.h>
#import <WebKit/WebKit.h>

NS_ASSUME_NONNULL_BEGIN

enum {
    BDSKWebMenuItemTagOpenLinkInBrowser = 1001,
    BDSKWebMenuItemTagBookmarkLink,
    BDSKWebMenuItemTagRevealLink,
    BDSKWebMenuItemTagMakeTextLarger,
    BDSKWebMenuItemTagMakeTextSmaller,
    BDSKWebMenuItemTagAddBookmark,
    BDSKWebMenuItemTagSavePage
};

@class BDSKWebDelegate;
@protocol BDSKWebViewDelegate;

@interface BDSKWebView : WebView {
    BDSKWebDelegate *webDelegate;
    NSString *title;
    NSURLSessionTask *faviconDownload;
    NSImage *favicon;
    BOOL faviconFromOrigin;
    NSTimer *urlTimer;
}

@property (nonatomic, nullable, weak) id<BDSKWebViewDelegate> delegate;

@property (nonatomic, nullable, strong) NSURL *URL;

- (IBAction)addBookmark:(nullable id)sender;
- (IBAction)saveSource:(nullable id)sender;

- (void)monitorURL;
- (void)stopMonitoringURL;

@end

#pragma mark -

@protocol BDSKWebViewDelegate <NSObject>
@optional

- (void)webView:(WebView *)webView didStartLoadForFrame:(WebFrame *)frame;
- (void)webView:(WebView *)webView didFinishLoadForFrame:(WebFrame *)frame;
- (void)webView:(WebView *)webView didFailLoadForFrame:(WebFrame *)frame;

- (void)webView:(WebView *)webView setTitle:(NSString *)title;
- (void)webView:(WebView *)webView setStatusText:(nullable NSString *)text;

- (WebView *)webViewCreateWebView:(WebView *)webView;
- (void)webViewShow:(WebView *)webView;
- (void)webViewClose:(WebView *)webView;
- (void)webViewRunModal:(WebView *)webView;

- (void)webView:(WebView *)webView setResizable:(BOOL)resizable;
- (void)webView:(WebView *)webView setFrame:(NSRect)frame;
- (void)webView:(WebView *)webView setStatusBarVisible:(BOOL)visible;

- (NSArray<NSMenuItem *> *)webView:(WebView *)webView contextMenuItemsForElement:(NSDictionary<NSString *, id> *)element defaultMenuItems:(NSArray<NSMenuItem *> *)defaultMenuItems;

@end

NS_ASSUME_NONNULL_END
