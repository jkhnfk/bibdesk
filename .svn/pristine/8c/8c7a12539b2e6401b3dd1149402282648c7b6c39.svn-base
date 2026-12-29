//
//  BDSKWebGroup.m
//  Bibdesk
//
//  Created by Michael McCracken on 1/25/07.
/*
 This software is Copyright (c) 2007
 Michael O. McCracken. All rights reserved.

 Redistribution and use in source and binary forms, with or without
 modification, are permitted provided that the following conditions
 are met:

 - Redistributions of source code must retain the above copyright
   notice, this list of conditions and the following disclaimer.

 - Redistributions in binary form must reproduce the above copyright
    notice, this list of conditions and the following disclaimer in
    the documentation and/or other materials provided with the
    distribution.

 - Neither the name of Michael O. McCracken nor the names of any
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

#import "BDSKWebGroup.h"
#import "BibItem.h"
#import <WebKit/WebKit.h>
#import "BDSKWebParser.h"
#import "BDSKBibTeXParser.h"
#import "BDSKStringParser.h"
#import "BDSKBibDeskProtocol.h"
#import "BibDocument.h"
#import "BibDocument_UI.h"
#import "BibDocument_Groups.h"
#import "BDSKGroupsArray.h"
#import "BDSKMacroResolver.h"
#import "BDSKPublicationsArray.h"
#import "BDSKStringConstants.h"
#import "NSString_BDSKExtensions.h"
#import "NSError_BDSKExtensions.h"
#import "NSArray_BDSKExtensions.h"
#import "NSImage_BDSKExtensions.h"

#define BDSKOpenNewWindowsForWebGroupInBrowserKey @"BDSKOpenNewWindowsForWebGroupInBrowser"

#define PARSER_KEY @"parser"
#define PUBLICATIONS_KEY @"publications"
#define PARENTS_KEY @"parents"

@interface BDSKWebGroup () <BDSKWebParserDelegate>
- (void)setObject:(id)object forKey:(NSString *)key forFrame:(WebFrame *)frame;
- (BOOL)getInfo:(NSMutableDictionary **)infoPtr publications:(NSMutableArray **)pubsPtr andFrame:(WebFrame **)framePtr forParser:(BDSKWebParser *)parser;
@end

@implementation BDSKWebGroup

@synthesize label;
@dynamic URL, webView, webViewLoaded;

static NSString *BDSKWebLocalizedString = nil;

+ (void)initialize {
    BDSKINITIALIZE;
    
    BDSKWebLocalizedString = [NSLocalizedString(@"Web", @"Group name for web") copy];
	
    // register for bibdesk: protocol, so we can display a help page on start
	[NSURLProtocol registerClass:[BDSKBibDeskProtocol class]];
    [WebView setMIMETypesShownAsHTML:[[WebView MIMETypesShownAsHTML] arrayByAddingObjectsFromArray:@[@"application/x-bibtex", @"application/x-research-info-systems", @"application/x-endnote-refer"]]];
}

- (instancetype)init {
	return [self initWithName:BDSKWebLocalizedString];
}

- (void)dealloc {
    // should always be on the main thread, see BibDocument, but be sure
    BDSKENSURE_MAIN_THREAD(
        [webView stopMonitoringURL];
        [webView setHostWindow:nil];
        [webView setDelegate:nil];
        [parsers makeObjectsPerformSelector:@selector(cancel)];
    );
}

- (id)copyWithZone:(NSZone *)aZone {
	BDSKWebGroup *copy = [[[self class] alloc] init];
    NSURL *url = [self URL];
    if (url)
        [copy setURL:url];
    return copy;
}

#pragma mark BDSKGroup overrides

// note that pointer equality is used for these groups, so names can overlap

- (NSImage *)icon {
    static NSImage *icon = nil;
    if (icon == nil) {
        NSImage *image = [NSImage imageNamed:@"webGroup"];
        icon = [[NSImage alloc] initSmallBitmapWithDrawingHandler:^(NSRect rect){
            [image drawInRect:rect fromRect:NSZeroRect operation:NSCompositingOperationCopy fraction:1.0];
        }];
        [icon setAccessibilityDescription:NSLocalizedString(@"web group", @"Accessibility description")];
    }
    return icon;
}

- (BDSKGroupType)groupType { return BDSKWebGroupType; }

- (BOOL)isRetrieving { return [webView isLoading] || [parsers count] > 0; }

- (NSString *)label {
    return [label length] > 0 ? label : NSLocalizedString(@"(Empty)", @"Empty group label");
}

- (void)setDocument:(BibDocument *)newDocument{
    [super setDocument:newDocument];
    if (newDocument == nil) {
        if (webView) {
            [webView stopMonitoringURL];
            [webView setHostWindow:nil];
            [webView setDelegate:nil];
        }
        if ([parsers count])
            [parsers makeObjectsPerformSelector:@selector(cancel)];
    } else if (webView) {
        [webView setHostWindow:[[[document windowControllers] firstObject] window]];
    }
}

- (void)refresh {
    if (webView)
        [webView reload:nil];
}

#pragma mark BDSKExternalGroup overrides

// web groups don't initiate loading themselves
- (BOOL)shouldRetrievePublications { return NO; }

#pragma mark Accessors

- (BDSKWebView *)webView {
    if (webView == nil) {
        webView = [[BDSKWebView alloc] init];
        [webView setDelegate:self];
        [webView setHostWindow:[[[document windowControllers] firstObject] window]];
    }
    return webView;
}

- (BOOL)isWebViewLoaded {
    return webView != nil;
}

- (NSURL *)URL {
    return [webView URL];
}

- (void)setURL:(NSURL *)newURL {
    if (newURL)
        [[self webView] setURL:newURL];
}

#pragma mark BDSKWebViewDelegate protocol

- (void)webView:(WebView *)sender setTitle:(NSString *)title {
    [self setLabel:title];
}

- (void)webView:(WebView *)sender setStatusText:(NSString *)text {
    if ([[document selectedGroups] containsObject:self]) {
        if ([NSString isEmptyString:text])
            [document updateStatus];
        else
            [document setStatus:text];
    }
}

- (WebView *)webViewCreateWebView:(WebView *)sender {
    if ([[NSUserDefaults standardUserDefaults] boolForKey:BDSKOpenNewWindowsForWebGroupInBrowserKey] || document == nil)
        return nil;
    BDSKWebGroup *group = [[BDSKWebGroup alloc] init];
    [[document groups] addChildGroup:group];
    return [group webView];
}

- (void)webViewShow:(WebView *)sender {
    [document selectGroup:self];
}

- (void)webViewClose:(WebView *)sender {
    [document removeGroups:@[self]];
}

- (void)webView:(WebView *)sender didStartLoadForFrame:(WebFrame *)frame {
    if (frame == [sender mainFrame]) {
        // cancel and remove all parsers and publications
        [parsers makeObjectsPerformSelector:@selector(cancel)];
        parsers = nil;
        frameInfo = nil;
        [self setPublications:nil];
    } else {
        // cancel and remove parsers and publications for frame and its subframes
        NSMutableArray *framesToRemove = [NSMutableArray array];
        NSMutableArray *pubsToRemove = [NSMutableArray array];
        for (WebFrame *subframe in frameInfo) {
            NSMutableDictionary *info = [frameInfo objectForKey:subframe];
            if (subframe == frame || [[info objectForKey:PARENTS_KEY] containsObject:frame]) {
                BDSKWebParser *parser = [info objectForKey:PARSER_KEY];
                if (parser) {
                    [parser cancel];
                    [parsers removeObject:parser];
                }
                [framesToRemove addObject:subframe];
                [pubsToRemove addObjectsFromArray:[info objectForKey:PUBLICATIONS_KEY]];
            }
        }
        for (WebFrame *subframe in framesToRemove)
            [frameInfo removeObjectForKey:subframe];
        [self removePublications:[pubsToRemove count] ? pubsToRemove : nil];
    }
}

- (void)webView:(WebView *)sender didFinishLoadForFrame:(WebFrame *)frame {
	NSURL *url = [[[frame dataSource] request] URL];
    DOMDocument *domDocument = [frame DOMDocument];
    BOOL shouldMonitorURL = NO;
    BDSKWebParser *parser = nil;
    
    if (url && domDocument)
        parser = [BDSKWebParser parserForDocument:domDocument fromURL:url shouldMonitor:&shouldMonitorURL];
    
    if (parser) {
        
        if (parsers == nil)
            parsers = [[NSMutableArray alloc] init];
        [parsers addObject:parser];
        
        if (frame != [sender mainFrame])
            [self setObject:parser forKey:PARSER_KEY forFrame:frame];
        
        // the parser can finish immediately
        [parser startWithDelegate:self];
        
    } else {
        
        NSArray *newPubs = nil;
        WebDataSource *dataSource = [frame dataSource];
        NSString *MIMEType = [[dataSource mainResource] MIMEType];
        if ([MIMEType isEqualToString:@"text/plain"] || [MIMEType isEqualToString:@"application/x-bibdesk"] || [MIMEType isEqualToString:@"application/x-research-info-systems"] || [MIMEType isEqualToString:@"application/x-endnote-refer"]) {
            NSString *string = [[dataSource representation] documentSource];
            if(string == nil) {
                NSData *data = [dataSource data];
                NSString *encodingName = [dataSource textEncodingName];
                NSStringEncoding encoding = [NSString encodingForIANACharSetName:encodingName] ?: NSUTF8StringEncoding;
                if (encoding != kCFStringEncodingInvalidId)
                    string = [[NSString alloc] initWithData:data encoding:encoding];
                if (nil == string && encoding != NSUTF8StringEncoding)
                    string = [[NSString alloc] initWithData:data encoding:NSUTF8StringEncoding];
                if (nil == string && encoding != NSISOLatin1StringEncoding)
                    string = [[NSString alloc] initWithData:data encoding:NSISOLatin1StringEncoding];
            }
            BDSKStringType type = [string contentStringType];
            if (type == BDSKStringTypeBibTeX)
                newPubs = [BDSKBibTeXParser itemsFromString:string owner:self error:NULL];
            else if (type == BDSKStringTypeNoKeyBibTeX)
                newPubs = [BDSKBibTeXParser itemsFromString:[string stringWithPhoneyCiteKeys:[BibItem defaultCiteKey]] owner:self error:NULL];
            else if (type != BDSKStringTypeUnknown)
                newPubs = [BDSKStringParser itemsFromString:string ofType:type error:NULL];
        }
        
        if ([newPubs count])
            [self addPublications:newPubs];
        else
            [self notifyUpdate];
        if (frame != [sender mainFrame] && [newPubs count] > 0)
            [self setObject:[newPubs mutableCopy] forKey:PUBLICATIONS_KEY forFrame:frame];
    }
    
    if (shouldMonitorURL && frame == [sender mainFrame])
        [webView monitorURL];
}

- (void)webView:(WebView *)sender didFailLoadForFrame:(WebFrame *)frame {
    [self addPublications:nil];
}

#pragma mark BDSKWebParserDelegate

- (void)webParser:(BDSKWebParser *)parser didFindItems:(NSArray *)items  {
    [self addPublications:items];
    
    if ([items count] > 0 && frameInfo) {
        NSMutableDictionary *info = nil;
        NSMutableArray *pubs = nil;
        if ([self getInfo:&info publications:&pubs andFrame:NULL forParser:parser]) {
            if (pubs)
                [pubs addObjectsFromArray:items];
            else
                [info setObject:[items mutableCopy] forKey:PUBLICATIONS_KEY];
        }
    }
}

- (void)webParser:(BDSKWebParser *)parser didFinishWithSuccess:(BOOL)success error:(NSError *)error {
    if (success == NO)
        NSLog(@"-[%@ %@]\n%@\n%@", [self class], NSStringFromSelector(_cmd), [parser class], error);
    WebFrame *frame = nil;
    NSMutableDictionary *info = nil;
    NSMutableArray *pubs = nil;
    if ([self getInfo:&info publications:&pubs andFrame:&frame forParser:parser]) {
        if (pubs)
            [info removeObjectForKey:PARSER_KEY];
        else
            [frameInfo removeObjectForKey:frame];
    }
    [parsers removeObject:parser];
    
    // redraw, we don't need to reload, even with success
    [self notifyUpdate];
}

#pragma mark Private

- (void)setObject:(id)object forKey:(NSString *)key forFrame:(WebFrame *)frame {
    NSMutableDictionary *info = [frameInfo objectForKey:frame];
    if (info == nil) {
        if (frameInfo == nil)
            frameInfo = [[NSMapTable alloc] initWithKeyOptions:NSMapTableStrongMemory valueOptions:NSMapTableStrongMemory capacity:0];
        [frameInfo setObject:(info = [NSMutableDictionary dictionary]) forKey:frame];
    }
    
    [info setObject:object forKey:key];
    
    WebFrame *mainFrame = [[frame webView] mainFrame];
    NSMutableArray *parents = [NSMutableArray array];
    WebFrame *parentFrame = frame;
    while ((parentFrame = [parentFrame parentFrame]) != mainFrame)
        [parents addObject:parentFrame];
    if ([parents count] > 0)
        [info setObject:parents forKey:PARENTS_KEY];
}

- (BOOL)getInfo:(NSMutableDictionary **)infoPtr publications:(NSMutableArray **)pubsPtr andFrame:(WebFrame **)framePtr forParser:(BDSKWebParser *)parser {
    for (WebFrame *frame in frameInfo) {
        NSMutableDictionary *info = [frameInfo objectForKey:frame];
        if ([info objectForKey:PARSER_KEY] == parser) {
            if (framePtr) *framePtr = frame;
            if (infoPtr) *infoPtr = info;
            if (pubsPtr) *pubsPtr = [info objectForKey:PUBLICATIONS_KEY];
            return YES;
        }
    }
    return NO;
}

@end

#pragma mark -

@implementation BDSKWebSearch

- (instancetype)initWithMacroResolver:(BDSKMacroResolver *)aMacroResolver {
    self = [super init];
    if (self) {
        group = [[BDSKWebGroup alloc] init];
        macroResolver = aMacroResolver;
        completionHandler = NULL;
    }
    return self;
}

- (NSArray *)publications {
    if ([[group publications] count] == 0)
        return nil;
    NSMutableArray *pubs = [NSMutableArray array];
    for (BibItem *pub in [group publications]) {
        BibItem *copiedPub = [pub copyWithMacroResolver:macroResolver];
        [pubs addObject:copiedPub];
    }
    return pubs;
}

- (void)handleGroupUpdatedNotification:(NSNotification *)notification {
    if ([group isRetrieving] == NO && completionHandler) {
        completionHandler([self publications]);
        completionHandler = nil;
        [[NSNotificationCenter defaultCenter] removeObserver:self];
        strongSelf = nil;
    }
}

- (void)searchItemsFromURL:(NSURL *)aURL completionHandler:(void(^)(NSArray *publications))aCompletionHandler {
    
    completionHandler = [aCompletionHandler copy];
    
    strongSelf = self;
    
    [group setURL:aURL];
    
    if ([group isRetrieving])
        [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(handleGroupUpdatedNotification:) name:BDSKExternalGroupUpdatedNotification object:group];
    else
        [self handleGroupUpdatedNotification:nil];
}

+ (void)searchItemsFromURL:(NSURL *)aURL macroResolver:(BDSKMacroResolver *)macroResolver completionHandler:(void(^)(NSArray<BibItem *> *publications))completionHandler {
    BDSKWebSearch *search = [[self alloc] initWithMacroResolver:macroResolver];
    [search searchItemsFromURL:aURL completionHandler:completionHandler];
}

@end
