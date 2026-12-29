//
//  BDSKWebView.m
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

#import "BDSKWebView.h"
#import "NSWorkspace_BDSKExtensions.h"
#import "BDSKBookmarkController.h"
#import "BDSKDownloadManager.h"
#import "BDSKWebViewModalDialogController.h"
#import "BDSKStringConstants.h"
#import "NSString_BDSKExtensions.h"
#import "NSURL_BDSKExtensions.h"
#import "NSEvent_BDSKExtensions.h"
#import "NSFileManager_BDSKExtensions.h"
#import "NSArray_BDSKExtensions.h"
#import "DOMNode_BDSKExtensions.h"
#import "BDSKDownloader.h"
#import "BDSKWebIconDatabase.h"


@interface BDSKWebDelegate : NSObject <WebFrameLoadDelegate, WebPolicyDelegate, WebUIDelegate, WebEditingDelegate> {
    __weak id <BDSKWebViewDelegate> delegate;
    NSUndoManager *undoManager;
}

@property (nonatomic, nullable, weak) id<BDSKWebViewDelegate> delegate;

@end

#pragma mark -

// workaround for loading a URL from a javasecript window.open event http://stackoverflow.com/questions/270458/cocoa-webkit-having-window-open-javascipt-links-opening-in-an-instance-of-safa
@interface BDSKNewWebWindowHandler : NSObject <WebPolicyDelegate> {
    WebView *webView;
}
+ (id)sharedHandler;
@property (nonatomic, readonly) WebView *webView;
@end

#pragma mark -

@interface BDSKWebView ()
- (void)clearFavicon;
@end

@implementation BDSKWebView

@dynamic delegate, URL;

- (instancetype)initWithFrame:(NSRect)frameRect frameName:(NSString *)frameName groupName:(NSString *)groupName {
    self = [super initWithFrame:frameRect frameName:frameName groupName:@"BibDeskWebGroup"];
    if (self) {
        [self setAutoresizingMask:NSViewWidthSizable | NSViewHeightSizable];
        webDelegate = [[BDSKWebDelegate alloc] init];
        [self setFrameLoadDelegate:webDelegate];
        [self setPolicyDelegate:webDelegate];
        [self setUIDelegate:webDelegate];
        [self setEditingDelegate:webDelegate];
        [self setDownloadDelegate:[[BDSKDownloadManager sharedManager] webDownloadDelegate]];
        [self setApplicationNameForUserAgent:[NSString stringWithFormat:@"%@/%@", [[NSBundle mainBundle] objectForInfoDictionaryKey:(__bridge NSString *)kCFBundleNameKey], [[NSBundle mainBundle] objectForInfoDictionaryKey:@"CFBundleShortVersionString"]]];
    }
    return self;
}

- (void)dealloc {
    [urlTimer invalidate];
    urlTimer = nil;
    [faviconDownload cancel];
    [webDelegate setDelegate:nil];
    [self setFrameLoadDelegate:nil];
    [self setPolicyDelegate:nil];
    [self setUIDelegate:nil];
    [self setEditingDelegate:nil];
    [self setDownloadDelegate:nil];
}

- (NSURL *)URL {
    WebFrame *mainFrame = [self mainFrame];
    WebDataSource *dataSource = [mainFrame provisionalDataSource] ?: [mainFrame dataSource];
    return [[dataSource request] URL];
}

- (void)setURL:(NSURL *)newURL {
    if (newURL && [[[[[self mainFrame] dataSource] request] URL] isEqual:newURL] == NO) {
        faviconFromOrigin = NO;
        [self clearFavicon];
        [self stopMonitoringURL];
        [[self mainFrame] loadRequest:[NSURLRequest requestWithURL:newURL]];
    }
}

- (id<BDSKWebViewDelegate>)delegate { return [webDelegate delegate]; }

- (void)setDelegate:(id<BDSKWebViewDelegate>)newDelegate { [webDelegate setDelegate:newDelegate]; }

#pragma mark Actions

- (IBAction)reload:(id)sender {
    if (([NSEvent standardModifierFlags] & NSEventModifierFlagShift) != 0) {
        [self reloadFromOrigin:sender];
        return;
    }
    faviconFromOrigin = NO;
    [self stopMonitoringURL];
    [super reload:self];
}

- (IBAction)reloadFromOrigin:(id)sender {
    faviconFromOrigin = YES;
    [self stopMonitoringURL];
    [super reloadFromOrigin:sender];
}

- (IBAction)goForward:(id)sender {
    faviconFromOrigin = NO;
    [self stopMonitoringURL];
    [super goForward:sender];
}

- (IBAction)goBack:(id)sender {
    faviconFromOrigin = NO;
    [self stopMonitoringURL];
    [super goBack:sender];
}

- (IBAction)addBookmark:(id)sender {
	WebDataSource *datasource = [[self mainFrame] dataSource];
	NSURL *theURL = [[datasource request] URL];
	NSString *name = [datasource pageTitle] ?: [theURL lastPathComponent];
    if (theURL)
        [[BDSKBookmarkController sharedBookmarkController] addBookmarkWithURL:theURL proposedName:name modalForWindow:[self window]];
}

- (IBAction)saveSource:(id)sender {
    WebDataSource *datasource = [[self mainFrame] dataSource];
    NSString *filename = [[datasource response] suggestedFilename];
    NSString *extension = [filename pathExtension];
   
    NSString *downloadsDirectory = [[[NSUserDefaults standardUserDefaults] stringForKey:BDSKDownloadsDirectoryKey] stringByExpandingTildeInPath];
    NSURL *downloadsURL = nil;
    if (downloadsDirectory)
        downloadsURL = [NSURL fileURLWithPath:downloadsDirectory isDirectory:YES];
    else
        downloadsURL = [[NSFileManager defaultManager] downloadFolderURL];
    
    NSSavePanel *sPanel = [NSSavePanel savePanel];
    if (NO == [extension isEqualToString:@""])
        [sPanel setAllowedFileTypes:@[extension]];
    [sPanel setAllowsOtherFileTypes:YES];
    [sPanel setCanSelectHiddenExtension:YES];
    [sPanel setNameFieldStringValue:filename];
    [sPanel setDirectoryURL:downloadsURL];
    
    [sPanel beginSheetModalForWindow:[self window] completionHandler:^(NSModalResponse returnCode){
        if (returnCode) {
            [[[datasource mainResource] data] writeToURL:[sPanel URL] atomically:YES];
        }
    }];
}

- (void)bookmarkLink:(id)sender {
	NSDictionary *element = (NSDictionary *)[sender representedObject];
	NSURL *theURL = [element objectForKey:WebElementLinkURLKey];
	NSString *name = [element objectForKey:WebElementLinkLabelKey] ?: [theURL lastPathComponent];
    if (theURL)
        [[BDSKBookmarkController sharedBookmarkController] addBookmarkWithURL:theURL proposedName:name modalForWindow:[self window]];
}

- (void)revealLink:(id)sender {
	NSURL *linkURL = (NSURL *)[[sender representedObject] objectForKey:WebElementLinkURLKey];
    if ([linkURL isFileURL])
        [[NSWorkspace sharedWorkspace] activateFileViewerSelectingURLs:@[linkURL]];
    else
        NSBeep();
}

- (void)openLinkInBrowser:(id)sender {
    NSDictionary *element = (NSDictionary *)[sender representedObject];
	NSURL *theURL = [element objectForKey:WebElementLinkURLKey];
    if (theURL)
        [[NSWorkspace sharedWorkspace] openURLWithDefaultApp:theURL];
}

#pragma mark Title

// mainFrameTitle is not functional, it always returns an empty string

- (void)setTitle:(NSString *)aTitle {
    if (aTitle != title) {
        title = aTitle;
    }
    if ([[self frameLoadDelegate] respondsToSelector:@selector(webView:didReceiveTitle:forFrame:)])
        [[self frameLoadDelegate] webView:self didReceiveTitle:title forFrame:nil];
}

- (void)loadTitle {
    NSString *aTitle = [super mainFrameTitle];
    if ([NSString isEmptyString:aTitle]) {
        aTitle = [[[[self mainFrameDocument] nodesForXPath:@"/html/head/title"] firstObject] textString];
        if ([NSString isEmptyString:aTitle]) {
            NSURL *url = [[[[self mainFrame] dataSource] request] URL];
            if ([url isFileURL]) {
                aTitle = [url lastPathComponent];
            } else {
                aTitle = [[url host] stringByRemovingPercentEncoding];
                if ([NSString isEmptyString:title])
                    aTitle = [[url absoluteString] stringByRemovingPercentEncoding];
                else
                    aTitle = [aTitle stringByAppendingString:[[url path] stringByRemovingPercentEncoding] ?: @""];
            }
        }
    }
    [self setTitle:aTitle];
}

- (NSString *)mainFrameTitle {
    return title ?: [super mainFrameTitle];
}

#pragma mark Favicon

// mainFrameIcon is not functional, it always returns the default icon

- (void)setFavicon:(NSImage *)icon {
    [self willChangeValueForKey:@"mainFrameIcon"];
    if (icon != favicon) {
        favicon = icon;
    }
    [self didChangeValueForKey:@"mainFrameIcon"];
    if ([[self frameLoadDelegate] respondsToSelector:@selector(webView:didReceiveIcon:forFrame:)])
        [[self frameLoadDelegate] webView:self didReceiveIcon:favicon forFrame:nil];
}

- (void)retrieveFavicon {
    NSImage *icon = [[BDSKWebIconDatabase sharedDatabase] recentIconForURLString:[self mainFrameURL]];
    if (icon) {
        if (icon != favicon)
            [self setFavicon:icon];
        if (faviconFromOrigin == NO)
            return;
    }
    
    NSMutableArray *favicons = [NSMutableArray array];
    WebFrame *frame = [self mainFrame];
    NSArray *nodes = [[frame DOMDocument] nodesForXPath:@"/html/head/link[@rel='icon' or @rel='shortcut icon' or @rel='apple-touch-icon' or @rel='apple-touch-icon-precomposed']"];
    NSArray *iconTypes = @[@"icon", @"shortcut icon", @"apple-touch-icon", @"apple-touch-icon-precomposed"];
    for (DOMElement *node in nodes) {
        NSString *url = [node getAttribute:@"href"];
        if (url == nil) continue;
        NSUInteger type = [iconTypes indexOfObject:[node getAttribute:@"rel"]];
        NSArray *sizes = [[node getAttribute:@"sizes"] componentsSeparatedByString:@" "];
        BOOL foundSize = NO;
        for (NSString *sizeString in sizes) {
            NSArray *widthAndHeight = [[sizeString lowercaseString] componentsSeparatedByString:@"x"];
            if ([widthAndHeight count] == 2) {
                [favicons addObject:@{@"url": url, @"type": [NSNumber numberWithUnsignedInteger:type], @"width": [NSNumber numberWithInteger:[[widthAndHeight firstObject] integerValue]], @"height": [NSNumber numberWithInteger:[[widthAndHeight lastObject] integerValue]]}];
                foundSize = YES;
            }
        }
        if (foundSize == NO)
            [favicons addObject:@{@"url": url, @"type": [NSNumber numberWithUnsignedInteger:type]}];
    }
    NSString *urlString = nil;
    if ([favicons count] > 1) {
        // get favicons of the preferred type
        [favicons sortUsingDescriptors:@[[[NSSortDescriptor alloc] initWithKey:@"type" ascending:YES]]];
        NSUInteger preferredType = [[[favicons firstObject] valueForKey:@"type"] unsignedIntegerValue];
        while ([favicons count] > 1) {
            if ([[[favicons lastObject] valueForKey:@"type"] unsignedIntegerValue] == preferredType)
                break;
            [favicons removeLastObject];
        }
        if ([favicons count] > 1) {
            // get favicon with the preferred size
            [favicons sortUsingDescriptors:@[[[NSSortDescriptor alloc] initWithKey:@"width" ascending:YES]]];
            NSInteger preferredSize = 16 * (NSInteger)[([[frame webView] window] ?: [[frame webView] hostWindow] ?: (id)[NSScreen mainScreen]) backingScaleFactor];
            for (NSDictionary *info in favicons) {
                NSInteger width = [[info valueForKey:@"width"] integerValue];
                if (width >= preferredSize) {
                    urlString = [info valueForKey:@"url"];
                    break;
                }
            }
        }
    }
    if (urlString == nil)
        urlString = [[favicons lastObject] valueForKey:@"url"] ?: @"/favicon.ico";
    if (urlString == nil) {
        faviconFromOrigin = NO;
        return;
    }
    NSURL *faviconURL = [NSURL URLWithString:urlString relativeToURL:[[[frame dataSource] request] URL]];
    if (faviconURL == nil) {
        faviconFromOrigin = NO;
        return;
    }
    if (faviconDownload) {
        [faviconDownload cancel];
        faviconDownload = nil;
    }
    
    // different pages from the same site can have the same favicon
    icon = faviconFromOrigin ? nil : [[BDSKWebIconDatabase sharedDatabase] recentIconForIconURLString:[faviconURL absoluteString]];
    urlString = [self mainFrameURL];
    NSUInteger fragmentLoc = [urlString rangeOfString:@"#" options:NSBackwardsSearch].location;
    if (urlString && fragmentLoc != NSNotFound)
        urlString = [urlString substringToIndex:fragmentLoc];
    NSString *origUrlString = [[[[[self mainFrame] dataSource] initialRequest] URL] absoluteString];
    fragmentLoc = [origUrlString rangeOfString:@"#" options:NSBackwardsSearch].location;
    if (origUrlString && fragmentLoc != NSNotFound)
        origUrlString = [origUrlString substringToIndex:fragmentLoc];
    if ([origUrlString isEqualToString:urlString] || [([origUrlString hasSuffix:@"/"] ? [origUrlString substringToIndex:[origUrlString length] - 1] : [origUrlString stringByAppendingString:@"/"]) isEqualToString:urlString])
        origUrlString = nil;
    if (icon) {
        [[BDSKWebIconDatabase sharedDatabase] setIcon:icon withData:nil fromURLString:[faviconURL absoluteString] forURLString:urlString originalURLString:origUrlString];
        if (icon != favicon)
            [self setFavicon:icon];
        return;
    }
    
    faviconFromOrigin = NO;
    NSURLRequest *request = [NSURLRequest requestWithURL:faviconURL];
    faviconDownload = [[BDSKDownloader sharedDownloader] downloadDataWithRequest:request completionHandler:^(NSData *data, NSURLResponse *response, NSError *error){
        faviconDownload = nil;
        if (error == nil && data && [urlString isEqualToString:[self mainFrameURL]]) {
            NSImage *anIcon = [[NSImage alloc] initWithData:data];
            if (anIcon) {
                [self setFavicon:anIcon];
                [[BDSKWebIconDatabase sharedDatabase] setIcon:anIcon withData:data fromURLString:[faviconURL absoluteString]
                     forURLString:urlString originalURLString:origUrlString];
            }
        }
    }];
}

- (void)clearFavicon {
    [faviconDownload cancel];
    faviconDownload = nil;
    favicon = nil;
}

- (NSImage *)mainFrameIcon {
    return favicon ?: [[BDSKWebIconDatabase sharedDatabase] iconForURLString:[self mainFrameURL]] ?: [NSImage imageNamed:@"Bookmark"];
}

#pragma mark URL Monitor

- (void)stopMonitoringURL {
    [urlTimer invalidate];
    urlTimer = nil;
}

- (void)monitorURL {
    [self stopMonitoringURL];
    __weak BDSKWebView *weakSelf = self;
    NSString *mainFrameURL = [self mainFrameURL];
    urlTimer = [NSTimer scheduledTimerWithTimeInterval:2.0 repeats:YES block:^(NSTimer *timer){
        if (weakSelf && [[weakSelf mainFrameURL] isEqualToString:mainFrameURL] == NO) {
            WebFrame *frame = [weakSelf mainFrame];
            id <WebFrameLoadDelegate> delegate = [weakSelf frameLoadDelegate];
            [delegate webView:weakSelf didStartProvisionalLoadForFrame:frame];
            [delegate webView:weakSelf didCommitLoadForFrame:frame];
            [delegate webView:weakSelf didFinishLoadForFrame:frame];
        }
    }];
}

- (void)handleDownloadsDidChange:(NSNotification *)notification {
    if ([[self mainFrameURL] isCaseInsensitiveEqual:@"bibdesk:downloads"])
        [self reload:nil];
}

#pragma mark Start/Finish Load

- (void)didStartLoadForMainFrame {
    [self stopMonitoringURL];
    [self setTitle:[NSLocalizedString(@"Loading", @"Placeholder web group label") stringByAppendingEllipsis]];
    [self clearFavicon];
    [self setFavicon:[[BDSKWebIconDatabase sharedDatabase] iconForURLString:[self mainFrameURL]]];
    [[NSNotificationCenter defaultCenter] removeObserver:self name:BDSKDownloadsDidChangeNotification object:[BDSKDownloadManager sharedManager]];
}

- (void)didFinishLoadForMainFrame {
    [self loadTitle];
    [self retrieveFavicon];
    if ([[self mainFrameURL] isCaseInsensitiveEqual:@"bibdesk:downloads"])
        [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(handleDownloadsDidChange:) name:BDSKDownloadsDidChangeNotification object:[BDSKDownloadManager sharedManager]];
}

- (void)didFailLoadForMainFrameWithError:(NSError *)error {
    faviconFromOrigin = NO;
    [self setTitle:NSLocalizedString(@"Error", @"Placeholder web group label")];
}

@end

#pragma mark -

@implementation BDSKWebDelegate

@synthesize delegate;

- (BOOL)respondsToSelector:(SEL)aSelector {
    if (aSelector == @selector(webView:setStatusText:) ||
        aSelector == @selector(webViewRunModal:) ||
        aSelector == @selector(webViewShow:) ||
        aSelector == @selector(webViewClose:) ||
        aSelector == @selector(webView:setFrame:) ||
        aSelector == @selector(webView:setStatusBarVisible:))
        return [delegate respondsToSelector:aSelector];
    else if (aSelector == @selector(webView:didReceiveTitle:forFrame:))
        return [delegate respondsToSelector:@selector(webView:setTitle:)];
    else if (aSelector == @selector(webView:mouseDidMoveOverElement:modifierFlags:))
        return [delegate respondsToSelector:@selector(webView:setStatusText:)];
    else
        return [super respondsToSelector:aSelector];
}

#pragma mark Delegate forward

- (void)webView:(WebView *)webView setTitle:(NSString *)title {
    if ([delegate respondsToSelector:@selector(webView:setTitle:)])
        [delegate webView:webView setTitle:title ?: @""];
}

#pragma mark WebFrameLoadDelegate protocol

- (void)webView:(WebView *)webView didStartProvisionalLoadForFrame:(WebFrame *)frame{
    if (frame == [webView mainFrame]) {
        if ([webView respondsToSelector:@selector(didStartLoadForMainFrame)])
            [(BDSKWebView *)webView didStartLoadForMainFrame];
        else
            [self webView:webView setTitle:[NSLocalizedString(@"Loading", @"Placeholder web group label") stringByAppendingEllipsis]];
        if ([webView respondsToSelector:@selector(URL)]) {
            [webView willChangeValueForKey:@"URL"];
            [webView didChangeValueForKey:@"URL"];
        }
    }
    [webView willChangeValueForKey:@"loading"];
    [webView didChangeValueForKey:@"loading"];
    
    if ([delegate respondsToSelector:@selector(webView:didStartLoadForFrame:)])
        [delegate webView:webView didStartLoadForFrame:frame];
}

- (void)webView:(WebView *)webView didReceiveServerRedirectForProvisionalLoadForFrame:(WebFrame *)frame {
    if (frame == [webView mainFrame] && [webView respondsToSelector:@selector(URL)]) {
        [webView willChangeValueForKey:@"URL"];
        [webView didChangeValueForKey:@"URL"];
    }
}

- (void)webView:(WebView *)webView didCommitLoadForFrame:(WebFrame *)frame {
    if (frame == [webView mainFrame] && [webView respondsToSelector:@selector(URL)]) {
        [webView willChangeValueForKey:@"URL"];
        [webView didChangeValueForKey:@"URL"];
    }
}

- (void)webView:(WebView *)webView didFinishLoadForFrame:(WebFrame *)frame{

    if (frame == [webView mainFrame]) {
        if ([webView respondsToSelector:@selector(didFinishLoadForMainFrame)])
             [(BDSKWebView *)webView didFinishLoadForMainFrame];
        else
            [self webView:webView setTitle:[webView mainFrameTitle]];
    }
    [webView willChangeValueForKey:@"loading"];
    [webView didChangeValueForKey:@"loading"];
    
    if ([delegate respondsToSelector:@selector(webView:didFinishLoadForFrame:)])
        [delegate webView:webView didFinishLoadForFrame:frame];
}

- (void)webView:(WebView *)webView didFailLoadWithError:(NSError *)error forFrame:(WebFrame *)frame {
    if (frame == [webView mainFrame]) {
        if ([webView respondsToSelector:@selector(didFailLoadForMainFrameWithError:)])
            [(BDSKWebView *)webView didFailLoadForMainFrameWithError:error];
        else
            [self webView:webView setTitle:NSLocalizedString(@"Error", @"Placeholder web group label")];
    }
    [webView willChangeValueForKey:@"loading"];
    [webView didChangeValueForKey:@"loading"];
    
    if ([delegate respondsToSelector:@selector(webView:didFailLoadForFrame:)])
        [delegate webView:webView didFailLoadForFrame:frame];
    
    if ([[error domain] isEqualToString:NSURLErrorDomain] == NO || [error code] != NSURLErrorCancelled) {
        // !!! logs are here to help diagnose problems that users are reporting
        NSLog(@"-[%@ %@]\n%@", [self class], NSStringFromSelector(_cmd), error);
        
        // "plug-in handled load" is reported as a failure with code 204
        if ([[error domain] isEqualToString:WebKitErrorDomain] == NO || [error code] != 204) {
            NSURL *url = [[([frame provisionalDataSource] ?: [frame dataSource]) request] URL];
            NSString *errorHTML = [NSString stringWithFormat:@"<html><head><title>%@</title></head><body><h1>%@</h1></body></html>", NSLocalizedString(@"Error", @"Placeholder web group label"), [error localizedDescription]];
            [frame loadAlternateHTMLString:errorHTML baseURL:url forUnreachableURL:url];
        }
    }
}

- (void)webView:(WebView *)webView didFailProvisionalLoadWithError:(NSError *)error forFrame:(WebFrame *)frame{
    [self webView:webView didFailLoadWithError:error forFrame:frame];
}

- (void)webView:(WebView *)webView didReceiveTitle:(NSString *)title forFrame:(WebFrame *)frame {
    if (frame == [webView mainFrame] || frame == nil)
        [self webView:webView setTitle:title];
}

- (void)webView:(WebView *)webView didClearWindowObject:(WebScriptObject *)windowObject forFrame:(WebFrame *)frame {
    [windowObject setValue:[BDSKDownloadManager sharedManager] forKey:@"downloads"];
}

#pragma mark WebPolicyDelegate protocol

- (void)webView:(WebView *)webView decidePolicyForNavigationAction:(NSDictionary *)actionInformation request:(NSURLRequest *)request frame:(WebFrame *)frame decisionListener:(id<WebPolicyDecisionListener>)listener {
    if ([[request valueForHTTPHeaderField:@"Content-Disposition"] hasPrefix:@"attachment"])
        [listener download];
    else
        [listener use];
}

- (void)webView:(WebView *)webView decidePolicyForMIMEType:(NSString *)type request:(NSURLRequest *)request frame:(WebFrame *)frame decisionListener:(id<WebPolicyDecisionListener>)listener {
    if ([WebView canShowMIMEType:type] && [[request valueForHTTPHeaderField:@"Content-Disposition"] hasPrefix:@"attachment"] == NO)
        [listener use];
    else
        [listener download];
}

- (void)webView:(WebView *)webView unableToImplementPolicyWithError:(NSError *)error frame:(WebFrame *)frame {
    if (([[error domain] isEqualToString:NSURLErrorDomain] == NO || [error code] != NSURLErrorCancelled) ||
        ([[error domain] isEqualToString:WebKitErrorDomain] == NO || [error code] != 204)) {
        // !!! logs are here to help diagnose problems that users are reporting
        NSLog(@"-[%@ %@]\n%@", [self class], NSStringFromSelector(_cmd), error);
        
        NSURL *url = [[[frame provisionalDataSource] request] URL];
        NSString *errorHTML = [NSString stringWithFormat:@"<html><head><title>%@</title></head><body><h1>%@</h1></body></html>", NSLocalizedString(@"Error", @"Placeholder web group label"), [error localizedDescription]];
        [frame loadAlternateHTMLString:errorHTML baseURL:url forUnreachableURL:url];
    }
}

#pragma mark WebUIDelegate protocol

- (void)webView:(WebView *)webView setStatusText:(NSString *)text {
    if ([webView window] && [delegate respondsToSelector:@selector(webView:setStatusText:)])
        [delegate webView:webView setStatusText:text];
}

- (void)webView:(WebView *)webView mouseDidMoveOverElement:(NSDictionary *)elementInformation modifierFlags:(NSUInteger)modifierFlags {
    NSURL *aLink = [elementInformation objectForKey:WebElementLinkURLKey];
    [self webView:webView setStatusText:[[aLink absoluteString] stringByRemovingPercentEncoding]];
}

- (NSArray *)webView:(WebView *)webView contextMenuItemsForElement:(NSDictionary *)element defaultMenuItems:(NSArray *)defaultMenuItems {
	NSMutableArray *menuItems = [NSMutableArray arrayWithArray:defaultMenuItems];
	NSMenuItem *item;
    
    NSUInteger i = [[menuItems valueForKey:@"tag"] indexOfObject:[NSNumber numberWithInteger:WebMenuItemTagOpenLinkInNewWindow]];
    
    if (i != NSNotFound) {
        [[menuItems objectAtIndex:i] setTitle:NSLocalizedString(@"Open Link in New Group", @"Menu item title")];
        
        item = [[NSMenuItem alloc] initWithTitle:NSLocalizedString(@"Open Link in Browser", @"Menu item title")
                                                                    action:@selector(openLinkInBrowser:)
                                                             keyEquivalent:@""];
        [item setTag:BDSKWebMenuItemTagOpenLinkInBrowser];
        [item setTarget:webView];
        [item setRepresentedObject:element];
        [menuItems insertObject:item atIndex:++i];
        
        item = [[NSMenuItem alloc] initWithTitle:[NSLocalizedString(@"Bookmark Link", @"Menu item title") stringByAppendingEllipsis]
                                   action:@selector(bookmarkLink:)
                            keyEquivalent:@""];
        [item setTag:BDSKWebMenuItemTagBookmarkLink];
        [item setTarget:webView];
        [item setRepresentedObject:element];
        [menuItems insertObject:item atIndex:++i];
        
        if ([[element objectForKey:WebElementLinkURLKey] isFileURL]) {
            item = [[NSMenuItem alloc] initWithTitle:NSLocalizedString(@"Reveal Linked File", @"Menu item title")
                                       action:@selector(revealLink:)
                                keyEquivalent:@""];
            [item setTag:BDSKWebMenuItemTagRevealLink];
            [item setTarget:webView];
            [item setRepresentedObject:element];
            [menuItems insertObject:item atIndex:++i];
        }
    }
    
    i = [[menuItems valueForKey:@"tag"] indexOfObject:[NSNumber numberWithInteger:WebMenuItemTagOpenWithDefaultApplication]];
    
    if (i != NSNotFound) {
        item = [[NSMenuItem alloc] initWithTitle:[NSLocalizedString(@"Save This Page", @"Menu item title") stringByAppendingEllipsis]
                                                                    action:@selector(saveSource:)
                                                             keyEquivalent:@""];
        [item setTag:BDSKWebMenuItemTagSavePage];
        [item setTarget:webView];
        [menuItems insertObject:item atIndex:++i];
        
        item = [[NSMenuItem alloc] initWithTitle:[NSLocalizedString(@"Bookmark This Page", @"Menu item title") stringByAppendingEllipsis]
                                                                    action:@selector(addBookmark:)
                                                             keyEquivalent:@""];
        [item setTag:BDSKWebMenuItemTagAddBookmark];
        [item setTarget:webView];
        [menuItems insertObject:item atIndex:++i];
    }
    
    i = [[menuItems valueForKey:@"tag"] indexOfObject:[NSNumber numberWithInteger:WebMenuItemTagCopyLinkToClipboard]];
    if (i == NSNotFound) {
        i = [[menuItems valueForKey:@"tag"] indexOfObject:[NSNumber numberWithInteger:WebMenuItemTagCopy]];
        if (i == NSNotFound) {
            i = [[menuItems valueForKey:@"tag"] indexOfObject:[NSNumber numberWithInteger:WebMenuItemTagCopyImageToClipboard]];
            if (i == NSNotFound)
                i = [menuItems count] > 0 ? [menuItems count] - 1 : 0;
        }
    }
    
    if ([[menuItems valueForKey:@"tag"] indexOfObject:[NSNumber numberWithInteger:BDSKWebMenuItemTagAddBookmark]] == NSNotFound) {
        if ([menuItems count] > 0)
            [menuItems insertObject:[NSMenuItem separatorItem] atIndex:++i];
        
        item = [[NSMenuItem alloc] initWithTitle:[NSLocalizedString(@"Bookmark This Page", @"Menu item title") stringByAppendingEllipsis]
                                                                    action:@selector(addBookmark:)
                                                             keyEquivalent:@""];
        [item setTag:BDSKWebMenuItemTagAddBookmark];
        [item setTarget:webView];
        [menuItems insertObject:item atIndex:++i];
    }
    
    if ([menuItems count] > 0)
        [menuItems insertObject:[NSMenuItem separatorItem] atIndex:++i];
    
    item = [[NSMenuItem alloc] initWithTitle:NSLocalizedString(@"Increase Text Size", @"Menu item title")
                                                                action:@selector(makeTextLarger:)
                                                         keyEquivalent:@""];
    [item setTag:BDSKWebMenuItemTagMakeTextLarger];
    [item setTarget:webView];
    [menuItems insertObject:item atIndex:++i];
    
    item = [[NSMenuItem alloc] initWithTitle:NSLocalizedString(@"Decrease Text Size", @"Menu item title")
                                                                action:@selector(makeTextSmaller:)
                                                         keyEquivalent:@""];
    [item setTag:BDSKWebMenuItemTagMakeTextSmaller];
    [item setTarget:webView];
    [menuItems insertObject:item atIndex:++i];
    
    if ([delegate respondsToSelector:@selector(webView:contextMenuItemsForElement:defaultMenuItems:)])
        return [delegate webView:webView contextMenuItemsForElement:element defaultMenuItems:menuItems];
    
	return menuItems;
}

- (WebView *)webView:(WebView *)webView createWebViewWithRequest:(NSURLRequest *)request {
    // due to a known WebKit bug the request is always nil https://bugs.webkit.org/show_bug.cgi?id=23432
    WebView *view = nil;
    if ([delegate respondsToSelector:@selector(webViewCreateWebView:)])
        view = [delegate webViewCreateWebView:webView];
    if (view == nil)
        view = [(BDSKNewWebWindowHandler *)[BDSKNewWebWindowHandler sharedHandler] webView];
    if (request)
        [[view mainFrame] loadRequest:request];
    return view;
}

- (WebView *)webView:(WebView *)webView createWebViewModalDialogWithRequest:(NSURLRequest *)request {
    WebView *view = [[[BDSKWebViewModalDialogController alloc] init] webView];
    if (request)
        [[view mainFrame] loadRequest:request];
    return view;
}

// this seems to be necessary in order for webView:createWebViewModalDialogWithRequest: to work
- (void)webViewRunModal:(WebView *)webView {
    if ([delegate respondsToSelector:@selector(webViewRunModal:)])
        [delegate webViewRunModal:webView];
}

- (void)webViewShow:(WebView *)webView {
    if ([delegate respondsToSelector:@selector(webViewShow:)])
        [delegate webViewShow:webView];
}

- (void)webViewClose:(WebView *)webView {
    if ([delegate respondsToSelector:@selector(webViewClose:)])
        [delegate webViewClose:webView];
}

// we don't want the default implementation to change our document window resizability
- (void)webView:(WebView *)webView setResizable:(BOOL)resizable {
    if ([delegate respondsToSelector:@selector(webView:setResizable:)])
        [delegate webView:webView setResizable:resizable];
}

// we don't want the default implementation to change our document window frame
- (void)webView:(WebView *)webView setFrame:(NSRect)frame {
    if ([delegate respondsToSelector:@selector(webView:setFrame:)])
        [delegate webView:webView setFrame:frame];
}

- (void)webView:(WebView *)webView setStatusBarVisible:(BOOL)visible {
    if ([delegate respondsToSelector:@selector(webView:setStatusBarVisible:)])
        [delegate webView:webView setStatusBarVisible:visible];
}

- (NSAlert *)javaScriptAlertPanelWithMessage:(NSString *)message initiatedByFrame:(WebFrame *)frame withConfirm:(BOOL)confirm {
    NSString *title = nil;
    NSURL *url = [[[frame dataSource] request] URL];
    NSString *scheme = [url scheme];
    NSString *host = [url host];
    if (scheme != nil && host != nil) {
        title = [NSString stringWithFormat:@"%@://%@", scheme, [host stringByRemovingPercentEncoding]];
    } else {
        title = [url absoluteString];
        NSUInteger l = [title rangeOfCharacterFromSet:[NSCharacterSet characterSetWithCharactersInString:@"/?#"]].location;
        if (l != NSNotFound)
            title = [title substringToIndex:l];
        if ([NSString isEmptyString:title])
            title = NSLocalizedString(@"JavaScript", @"Default JavaScript alert title");
        else
            title = [title stringByRemovingPercentEncoding];
    }
    NSAlert *alert = [[NSAlert alloc] init];
    [alert setMessageText:title];
    [alert setInformativeText:message];
    if (confirm) {
        [alert addButtonWithTitle:NSLocalizedString(@"OK", @"Button title")];
        [alert addButtonWithTitle:NSLocalizedString(@"Cancel", @"Button title")];
    }
    return alert;
}

- (void)webView:(WebView *)webView runJavaScriptAlertPanelWithMessage:(NSString *)message initiatedByFrame:(WebFrame *)frame {
    NSAlert *alert = [self javaScriptAlertPanelWithMessage:message initiatedByFrame:frame withConfirm:NO];
    [alert runModal];
}

- (BOOL)webView:(WebView *)webView runJavaScriptConfirmPanelWithMessage:(NSString *)message initiatedByFrame:(WebFrame *)frame {
    NSAlert *alert = [self javaScriptAlertPanelWithMessage:message initiatedByFrame:frame withConfirm:YES];
    return NSAlertFirstButtonReturn == [alert runModal];
}

- (NSString *)webView:(WebView *)webView runJavaScriptTextInputPanelWithPrompt:(NSString *)prompt defaultText:(NSString *)defaultText initiatedByFrame:(WebFrame *)frame {
    NSAlert *alert = [self javaScriptAlertPanelWithMessage:prompt initiatedByFrame:frame withConfirm:YES];
    NSTextField *textField = [[NSTextField alloc] initWithFrame:NSMakeRect(0.0, 0.0, 300.0, 21.0)];
    [textField sizeToFit];
    [textField setFrameSize:NSMakeSize(300.0, NSHeight([textField frame]))];
    if (defaultText)
        [textField setStringValue:defaultText];
    [alert setAccessoryView:textField];
    return NSAlertFirstButtonReturn == [alert runModal] ? [textField stringValue] : nil;
}

- (void)webView:(WebView *)webView runOpenPanelForFileButtonWithResultListener:(id < WebOpenPanelResultListener >)resultListener {
    NSOpenPanel *openPanel = [NSOpenPanel openPanel];
    if ([openPanel runModal] == NSModalResponseOK)
        [resultListener chooseFilename:[[openPanel URL] path]];
    else
        [resultListener cancel];
}

// This is a private WebUIDelegate method that is called by WebPDFView
- (void)webView:(WebView *)webView saveFrameView:(WebFrameView *)frameView showingPanel:(BOOL)showingPanel {
    WebDataSource *dataSource = [[frameView webFrame] dataSource];
    NSString *downloadsDir = [[[NSUserDefaults standardUserDefaults] stringForKey:BDSKDownloadsDirectoryKey] stringByExpandingTildeInPath];
    NSURL *downloadsURL = downloadsDir ? [NSURL fileURLWithPath:downloadsDir isDirectory:YES] : [[NSFileManager defaultManager] downloadFolderURL];
    NSString *filename = [[dataSource response] suggestedFilename];
    NSURL *fileURL = nil;
    if (showingPanel) {
        NSSavePanel *savePanel = [NSSavePanel savePanel];
        [savePanel setDirectoryURL:[NSURL fileURLWithPath:downloadsDir isDirectory:YES]];
        [savePanel setNameFieldStringValue:[filename lastPathComponent]];
        NSInteger returnCode = [savePanel runModal];
        if (returnCode == NSModalResponseCancel)
            return;
        fileURL = [savePanel URL];
    } else {
        fileURL = [[NSFileManager defaultManager] uniqueFileURLWithName:filename atURL:downloadsURL isDirectory:NO];
    }
    [[dataSource data] writeToURL:fileURL atomically:YES];
}

#pragma mark WebEditingDelegate protocol

// this is needed because WebView uses the document's undo manager by default, rather than the one from the window.
// I consider this a bug
- (NSUndoManager *)undoManagerForWebView:(WebView *)webView {
    if (undoManager == nil)
        undoManager = [[NSUndoManager alloc] init];
    return undoManager;
}

@end

#pragma mark -

@implementation BDSKNewWebWindowHandler

@synthesize webView;

static id sharedHandler = nil;

+ (id)sharedHandler {
    if (sharedHandler == nil)
        sharedHandler = [[self alloc] init];
    return sharedHandler;
}

- (instancetype)init {
    self = [super init];
    if (self) {
        webView = [[WebView alloc] init];
        [webView setPolicyDelegate:self];  
    }
    return self;
}

- (void)webView:(WebView *)webView decidePolicyForNavigationAction:(NSDictionary *)actionInformation request:(NSURLRequest *)request frame:(WebFrame *)frame decisionListener:(id<WebPolicyDecisionListener>)listener {
    [listener ignore];
    [[NSWorkspace sharedWorkspace] openURLWithDefaultApp:[request URL]];
}

@end
