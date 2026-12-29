//
//  BDSKAsynchronousWebParser.m
//  BibDesk
//
//  Created by Christiaan on 16/02/2018.
/*
 This software is Copyright (c) 2018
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

#import "BDSKAsynchronousWebParser.h"
#import "BibItem.h"
#import "BDSKStringConstants.h"
#import "DOMNode_BDSKExtensions.h"
#import "NSURL_BDSKExtensions.h"
#import "NSString_BDSKExtensions.h"
#import "BDSKDownloader.h"


@implementation BDSKAsynchronousWebParser

- (void)cancel {
    [super cancel];
    [downloads makeObjectsPerformSelector:@selector(cancel)];
    downloads = nil;
}

- (BOOL)canFinishWithItems:(NSArray *)items success:(BOOL *)success {
    *success = [items count] > 0 || downloads != nil;
    return [self finishedStarting] && [downloads count] == 0;
}

+ (BOOL)canParseDocument:(DOMDocument *)domDocument fromURL:(NSURL *)url {
    NSString *host = [[[NSURL URLWithString:[self address]] host] lowercaseString];
    
    if ([url hasDomain:host] == NO)
        return NO;
    
    DOMNode *node = [[domDocument documentElement] singleNodeForXPath:[self citationNodeXPath]];
    
    if (node == nil)
        return NO;
    
    return nil != [self citationURLStringFromNode:node];
}

- (void)startCitationDownloads {
    
    NSString *bibtexNodePath = [[self class] citationNodeXPath];
    NSArray *bibtexNodes = [[[self domDocument] documentElement] nodesForXPath:bibtexNodePath];
    NSMutableArray *bibtexURLStrings = [NSMutableArray array];
    
    for (DOMNode *bibtexNode in bibtexNodes) {
        NSString *bibtexURLString = [[self class] citationURLStringFromNode:bibtexNode];
        if (bibtexURLString != nil && [bibtexURLStrings containsObject:bibtexURLString] == NO)
            [bibtexURLStrings addObject:bibtexURLString];
    }
    
    for (NSString *bibtexURLString in bibtexURLStrings) {
        NSURL *bibtexURL = nil;
        if ([bibtexURLString containsString:@"://"])
            bibtexURL = [NSURL URLWithString:bibtexURLString];
        else
            bibtexURL = [[NSURL URLWithString:bibtexURLString relativeToURL:[self URL]] absoluteURL];
        
        NSURLRequest *request = [NSURLRequest requestWithURL:bibtexURL cachePolicy:NSURLRequestReturnCacheDataElseLoad timeoutInterval:60.0];
        
        [self addDownloadWithRequest:request contextInfo:nil];
    }
}

+ (NSString *)citationNodeXPath { return @""; }

+ (NSString *)citationURLStringFromNode:(DOMNode *)node {
    return [node stringValueOfAttribute:@"href"];
}

- (void)downloadDidFinish:(BDSKCitationDownload *)download {
    NSArray *items = nil;
    NSError *error = [download error];
    
    if (error == nil)
        items = [self itemsFromDownload:download error:&error];
    
    if ([items count] == 0) {
        // display a fake item in the table so the user knows one of the items failed to parse, but still gets the rest of the data
        NSString *errMsg = [error localizedDescription];
        if (errMsg == nil)
            errMsg = NSLocalizedString(@"Unable to parse as BibTeX", @"Web parser error");
        NSMutableDictionary *pubFields = [NSMutableDictionary dictionaryWithObjectsAndKeys:errMsg, BDSKTitleString, nil];
        [pubFields setValue:[[download URL] absoluteString] forKey:BDSKUrlString];
        [pubFields setValue:[error localizedRecoverySuggestion] forKey:BDSKAbstractString];
        [pubFields setValue:[download string] forKey:BDSKAnnoteString];
        BibItem *errorItem = [[BibItem alloc] initWithType:BDSKMiscString citeKey:nil pubFields:pubFields];
        items = @[errorItem];
    }
    
    if ([items count] > 0)
        [[self delegate] webParser:self didFindItems:items];
    
    [downloads removeObject:download];
    
    BOOL success = YES;
    if ([self canFinishWithItems:items success:&success])
        [[self delegate] webParser:self didFinishWithSuccess:success error:nil];
}

- (NSWindow *)citationDownloadWindowForAuthenticationSheet:(BDSKCitationDownload *)download {
    return [delegate windowForSheetForObject:self];
}

- (void)addDownloadWithRequest:(NSURLRequest *)request contextInfo:(id)contextInfo {
    BDSKCitationDownload *download = [[BDSKCitationDownload alloc] initWithRequest:request delegate:self contextInfo:contextInfo];
    
    if (downloads == nil)
        downloads = [[NSMutableArray alloc] init];
    [downloads addObject:download];
    
    [download start];
}

- (NSArray *)itemsFromDownload:(BDSKCitationDownload *)download error:(NSError **)outError {
    NSString *bibtexString = [self bibTeXStringFromDownload:download];
    NSArray *bibtexItems = [self itemsFromBibTeXString:bibtexString error:outError];
    id contextInfo = [download contextInfo];
    if ([bibtexItems count] && [contextInfo isKindOfClass:[NSString class]] && [contextInfo containsString:@"://"])
         [[bibtexItems firstObject] addURLString:contextInfo];
    return bibtexItems;
}

- (NSString *)bibTeXStringFromDownload:(BDSKCitationDownload *)download {
    NSString *bibtexString = [download string];
    if ([bibtexString hasCaseInsensitivePrefix:@"<!doctype html"])
        return nil;
    return [bibtexString stringByRemovingSurroundingWhitespace];
}

@end

#pragma mark -

@interface BDSKCitationDownload () <BDSKDownloadDelegate>
@end

@implementation BDSKCitationDownload

@synthesize error, contextInfo;
@dynamic URL, data, string;

- (void)dealloc {
    [download cancel];
}

- (instancetype)initWithRequest:(NSURLRequest *)aRequest delegate:(id<BDSKCitationDownloadDelegate>)aDelegate contextInfo:(id)aContextInfo {
    self = [super init];
    if (self) {
        request = aRequest;
        delegate = aDelegate;
        contextInfo = aContextInfo;
    }
    return self;
}

- (NSURL *)URL {
    return [request URL];
}

- (NSData *)data {
    return error == nil ? [download data] : nil;
}

- (NSString *)string {
    if (error)
        return nil;
    
    NSString *string = nil;
    NSData *data = [self data];
    NSString *encodingName = [[download response] textEncodingName];
    NSStringEncoding encoding = [NSString encodingForIANACharSetName:encodingName];
    
    if (encoding != 0)
        string = [[NSString alloc] initWithData:data encoding:encoding];
    if (nil == string && encoding != NSUTF8StringEncoding)
        string = [[NSString alloc] initWithData:data encoding:NSUTF8StringEncoding];
    if (nil == string && encoding != NSISOLatin1StringEncoding)
        string = [[NSString alloc] initWithData:data encoding:NSISOLatin1StringEncoding];
    
    return string;
}

- (void)start {
    download = [[BDSKDownloader sharedDownloader] startDataDownloadWithRequest:request delegate:self];
}

- (void)download:(BDSKDownload *)aDownload didCompleteWithError:(NSError *)downloadError {
    error = downloadError;
    [delegate downloadDidFinish:self];
}

- (NSWindow *)downloadWindowForAuthenticationSheet:(BDSKDownload *)download {
    return [delegate citationDownloadWindowForAuthenticationSheet:self];
}

- (void)cancel {
    delegate = nil;
    [download cancel];
}

@end

