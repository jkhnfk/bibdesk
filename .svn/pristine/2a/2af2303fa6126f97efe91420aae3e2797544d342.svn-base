//
//  BDSKWKWebView.m
//  BibDesk
//
//  Created by Christiaan Hofman on 27/08/2025.
/*
 This software is Copyright (c) 2025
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

#import "BDSKWKWebView.h"
#import "NSEvent_BDSKExtensions.h"

@interface BDSKScriptMessageHandler : NSObject <WKScriptMessageHandler>
+ (BDSKScriptMessageHandler *)sharedMessageHandler;
@end

@implementation BDSKWKWebView

@dynamic UIDelegate;

- (void)addScriptObserversIfNeeded {
    NSString *jsSource = @""
        "function changeSelection(){ window.webkit.messageHandlers.didChangeSelection.postMessage(document.getSelection().toString()); };\n"
        "document.addEventListener('selectionchange', changeSelection);\n"
        "function hover(){ window.webkit.messageHandlers.mouseDidMoveOverLink.postMessage(this.href); }\n"
        "function unhover(){ window.webkit.messageHandlers.mouseDidMoveOverLink.postMessage(null); }\n"
        "const links = document.links;\n"
        "for(let i = 0; i < links.length; i++){\n"
        "  links[i].addEventListener('mouseover', hover);\n"
        "  links[i].addEventListener('mouseout', unhover);\n"
        "}";
    WKUserContentController *userController = [[self configuration] userContentController];
    if ([[userController userScripts] count] == 0 || [[[userController userScripts] valueForKey:@"source"] containsObject:jsSource] == NO) {
        BDSKScriptMessageHandler *messageHandler = [BDSKScriptMessageHandler sharedMessageHandler];
        [userController addScriptMessageHandler:messageHandler name:@"didChangeSelection"];
        [userController addScriptMessageHandler:messageHandler name:@"mouseDidMoveOverLink"];
        WKUserScript *script = [[WKUserScript alloc] initWithSource:jsSource injectionTime:WKUserScriptInjectionTimeAtDocumentEnd forMainFrameOnly:NO];
        [userController addUserScript:script];
    }
}

- (id)initWithFrame:(CGRect)frame configuration:(WKWebViewConfiguration *)configuration {
    self = [super initWithFrame:frame configuration:configuration];
    [self addScriptObserversIfNeeded];
    return self;
}

- (id)initWithCoder:(NSCoder *)coder {
    self = [super initWithCoder:coder];
    [self addScriptObserversIfNeeded];
    return self;
}

- (void)willOpenMenu:(NSMenu *)menu withEvent:(NSEvent *)event {
    [super willOpenMenu:menu withEvent:event];
    
    if ([[self UIDelegate] respondsToSelector:@selector(webView:willOpenMenu:)])
        [[self UIDelegate] webView:self willOpenMenu:menu];
}

- (void)reload:(id)sender {
    if (([NSEvent standardModifierFlags] & NSEventModifierFlagShift) != 0)
        [self reloadFromOrigin:sender];
    else
        [super reload:sender];
}

@end

#pragma mark -

@implementation BDSKScriptMessageHandler

+ (BDSKScriptMessageHandler *)sharedMessageHandler {
    static BDSKScriptMessageHandler *sharedMessageHandler = nil;
    if (sharedMessageHandler == nil)
        sharedMessageHandler = [[self alloc] init];
    return sharedMessageHandler;
}

- (void)userContentController:(WKUserContentController *)userContentController didReceiveScriptMessage:(WKScriptMessage *)message {
    WKWebView *webView = [message webView];
    if ([webView isKindOfClass:[BDSKWKWebView class]] == NO)
        return;
    id<BDSKUIDelegate> delegate = [(BDSKWKWebView *)webView UIDelegate];
    if (delegate == nil)
        return;
    
    NSString *name = [message name];
    NSString *body = [message body];
    if ([body isKindOfClass:[NSString class]] == NO)
        body = nil;
    
    if ([name isEqualToString:@"mouseDidMoveOverLink"]) {
        if ([delegate respondsToSelector:@selector(webView:mouseDidMoveOverLink:)])
            [delegate webView:webView mouseDidMoveOverLink:body];
    } else if ([name isEqualToString:@"didChangeSelection"]) {
        if ([delegate respondsToSelector:@selector(webView:didChangeSelection:)])
            [delegate webView:webView didChangeSelection:body];
    }
}

@end
