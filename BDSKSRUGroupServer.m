//
//  BDSKSRUGroupServer.m
//  BibDesk
//
//  Created by Christiaan Hofmanon 25/04/2025.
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

#import "BDSKSRUGroupServer.h"
#import "BDSKServerInfo.h"
#import "BDSKStringParser.h"
#import "BibItem.h"
#import "NSString_BDSKExtensions.h"
#import "NSURL_BDSKExtensions.h"
#import "BDSKStringConstants.h"

#define MAX_RESULTS 100

#define MAX_URL_LENGTH 4096

#define MARCXML_STRING  @"MARC XML"
#define DCXML_STRING    @"DC XML"
#define MODS_STRING     @"MODS"

#define MARCXML_SYNTAX  @"marcxml"
#define DC_SYNTAX       @"dc"
#define MODS_SYNTAX     @"mods"

enum { BDSKSRUStateIdle, BDSKSRUStateSearch, BDSKSRUStateRetrieve };

@interface BDSKSRUGroupServer ()

@property (nonatomic, copy) NSString *searchTerm;

@property (nonatomic, copy) NSString *errorMessage;

- (void)resetSearch;
- (void)fetch;

@end

#pragma mark -

@implementation BDSKSRUGroupServer

@synthesize searchTerm, errorMessage;

+ (BOOL)accessInstanceVariablesDirectly { return NO; }

- (instancetype)initWithGroup:(id<BDSKSearchGroup>)aGroup serverInfo:(BDSKServerInfo *)info {
    self = [super init];
    if (self) {
        group = aGroup;
        serverInfo = [info copy];
        searchTerm = nil;
        failedDownload = NO;
        needsReset = NO;
        availableResults = 0;
        fetchedResults = 0;
        requestedResults = 0;
        download = nil;
        downloadState = BDSKSRUStateIdle;
        errorMessage = nil;
    }
    return self;
}

+ (NSArray *)supportedRecordSyntaxes { return @[MARCXML_STRING, DCXML_STRING, MODS_STRING]; }

+ (NSString *)normalizedRecordSyntax:(NSString *)syntax {
    if ([syntax isCaseInsensitiveEqual:MARCXML_STRING] || [syntax isCaseInsensitiveEqual:MARCXML_SYNTAX] || [syntax isCaseInsensitiveEqual:@"MARC"])
        return MARCXML_SYNTAX;
    else if ([syntax isCaseInsensitiveEqual:DCXML_STRING] || [syntax isCaseInsensitiveEqual:DC_SYNTAX] || [syntax isCaseInsensitiveEqual:@"DCXML"])
        return DC_SYNTAX;
    else if ([syntax isCaseInsensitiveEqual:MODS_STRING])
        return MODS_SYNTAX;
    else
        return nil;
}

#pragma mark URL requests

static inline NSString *escapeHost(NSString *string) {
    return [string stringByAddingPercentEncodingWithAllowedCharacters:[NSCharacterSet URLHostAllowedCharacterSet]];
}

- (NSURL *)serverURL {
    NSString *host = [[[self serverInfo] host] stringByAddingPercentEncodingWithAllowedCharacters:[NSCharacterSet URLHostAllowedCharacterSet]];
    NSInteger port = [[[self serverInfo] port] integerValue];
    NSString *database = [[[self serverInfo] database] stringByAddingPercentEncodingWithAllowedCharacters:[NSCharacterSet URLPathAllowedCharacterSet]];
    NSURLComponents *components = [[NSURLComponents alloc] init];
    [components setScheme:[[self serverInfo] isSecure] ? @"https" : @"http"];
    [components setPercentEncodedHost:escapeHost(host)];
    if (port > 0)
        [components setPort:[NSNumber numberWithInteger:port]];
    [components setPercentEncodedPath:[@"/" stringByAppendingString:database]];
    return [components URL];
}

static NSString *escapeQueryTerm(NSString *string) {
    return [string stringByAddingPercentEscapesForQueryTerm];
}

- (NSString *)searchQueryWithRange:(NSRange)range {
    NSMutableArray *query = [NSMutableArray array];
    NSString *version = [[[self serverInfo] options] objectForKey:@"version"] ?: @"1.2";
    NSString *syntax = [[self class] normalizedRecordSyntax:[[[self serverInfo] options] objectForKey:@"recordSyntax"]];
    [query addObject:[@"version=" stringByAppendingString:version]];
    [query addObject:@"operation=searchRetrieve"];
    [query addObject:[@"query=" stringByAppendingString:escapeQueryTerm([self searchTerm])]];
    if (syntax)
        [query addObject:[@"recordSchema=" stringByAppendingString:syntax]];
    if (range.length > 0) {
        [query addObject:[NSString stringWithFormat:@"startRecord=%lu", 1 + range.location]];
        [query addObject:[NSString stringWithFormat:@"maximumRecords=%lu", range.length]];
    }
    return [query componentsJoinedByString:@"&"];
}

- (void)startDownloadForRange:(NSRange)range {
    if (needsReset) {
        NSString *user = nil;
        NSString *password = nil;
        if ([[self serverInfo] getUsername:&user password:&password])
            authorization = [@"Basic " stringByAppendingString:[[[NSString stringWithFormat:@"%@:%@", user, password] dataUsingEncoding:NSUTF8StringEncoding] base64EncodedStringWithOptions:0]];
        else
            authorization = nil;
    }
    
    NSMutableURLRequest *request = nil;
    NSString *query = [self searchQueryWithRange:range];
    NSURL *url = [self serverURL];
    NSString *urlString = [url absoluteString];
    if ([urlString length] + [query length] < MAX_URL_LENGTH) {
        url = [NSURL URLWithString:[NSString stringWithFormat:@"%@?%@", urlString, query]];
        request = [NSMutableURLRequest requestWithURL:url];
    } else {
        request = [NSMutableURLRequest requestWithURL:url];
        [request setHTTPMethod:@"POST"];
        [request setValue:@"application/x-www-form-urlencoded; charset=utf-8" forHTTPHeaderField:@"Content-type"];
        [request setHTTPBody:[query dataUsingEncoding:NSUTF8StringEncoding]];
    }
    if (authorization)
        [request setValue:authorization forHTTPHeaderField:@"Authorization"];
    
    [download cancel];
    download = [[BDSKDownloader sharedDownloader] startDataDownloadWithRequest:request delegate:self];
}

#pragma mark BDSKSearchGroupServer protocol

- (NSString *)type { return BDSKSearchGroupSRU; }

- (void)reset {
    if ([self isRetrieving])
        [self terminate];
    availableResults = 0;
    fetchedResults = 0;
}

- (void)terminate {
    [download cancel];
    download = nil;
    downloadState = BDSKSRUStateIdle;
}

- (void)retrieveWithSearchTerm:(NSString *)aSearchTerm {
    if ([[self serverURL] canConnect]) {
        if ([[self searchTerm] isEqualToString:aSearchTerm] == NO || needsReset) {
            [self setSearchTerm:aSearchTerm];
            [self resetSearch];
        } else if ([self isRetrieving] == NO) {
            [self fetch];
        }
    } else {
        failedDownload = YES;
        [self setErrorMessage:NSLocalizedString(@"Unable to connect to server", @"")];
    }
}

- (BDSKServerInfo *)serverInfo { return serverInfo; }

- (void)setServerInfo:(BDSKServerInfo *)info {
    if(serverInfo != info){
        serverInfo = [info copy];
        needsReset = YES;
    }
}

- (NSInteger)numberOfFetchedResults { return fetchedResults; }

- (NSInteger)numberOfAvailableResults { return availableResults; }

- (BOOL)failedDownload { return failedDownload; }

- (BOOL)isRetrieving { return BDSKSRUStateIdle != downloadState; }

- (NSFormatter *)searchStringFormatter { return nil; }

#pragma mark Search methods

- (void)resetSearch {
    [self reset];
    
    if (NO == [NSString isEmptyString:[self searchTerm]]) {
        downloadState = BDSKSRUStateSearch;
        [self startDownloadForRange:NSMakeRange(0, 0)];
        needsReset = NO;
    }
}

- (BDSKStringType)stringTypeForRecordString:(NSString *)string {
    NSString *recordSyntax = [[self class] normalizedRecordSyntax:[serverInfo recordSyntax]];
    BDSKStringType stringType = BDSKStringTypeUnknown;
    if(recordSyntax == nil || [recordSyntax isEqualToString:MARCXML_SYNTAX]) {
        stringType = BDSKStringTypeMARC;
        if ([BDSKStringParser canParseString:string ofType:stringType] == NO)
            stringType = BDSKStringTypeDublinCore;
    } else if([recordSyntax isEqualToString:DC_SYNTAX]) {
        stringType = BDSKStringTypeDublinCore;
        if ([BDSKStringParser canParseString:string ofType:stringType] == NO)
            stringType = BDSKStringTypeMARC;
    } else if([recordSyntax isEqualToString:MODS_SYNTAX]) {
        stringType = BDSKStringTypeMODS;
    }
    if (NO == [BDSKStringParser canParseString:string ofType:stringType])
        stringType = [string contentStringType];
    return stringType;
}

- (void)fetch {
    requestedResults = MIN([self numberOfAvailableResults] - [self numberOfFetchedResults], MAX_RESULTS);
    
    if (requestedResults == 0) {
        downloadState = BDSKSRUStateIdle;
        [group addPublications:@[]];
        return;
    }
    
    downloadState = BDSKSRUStateRetrieve;
    [self startDownloadForRange:NSMakeRange([self numberOfFetchedResults], requestedResults)];
}

#pragma mark Downloading

- (void)download:(BDSKDownload *)aDownload didCompleteWithError:(NSError *)error {
    if (error) {
        // calling -cancel may call this delegate method
        if ([[error domain] isEqualToString:NSURLErrorDomain] && [error code] == NSURLErrorCancelled)
            return;
        
        downloadState = BDSKSRUStateIdle;
        failedDownload = YES;
        [self setErrorMessage:[error localizedDescription]];
        
        download = nil;
        
        // redraw
        [group addPublications:nil];
        return;
    }
    
    failedDownload = NO;
    NSData *data = [download data];
    
    download = nil;
    
    switch (downloadState) {
        case BDSKSRUStateSearch:
        {
            // okay to reset state before calling -fetch
            downloadState = BDSKSRUStateIdle;
            
            // parse the result opf the search
            NSXMLDocument *document = nil;
            if (data)
                document = [[NSXMLDocument alloc] initWithData:data options:NSXMLNodeOptionsNone error:NULL];
            
            if (nil != document) {
                NSXMLElement *root = [document rootElement];
                
                NSString *countString = [[[root nodesForXPath:@"/*:searchRetrieveResponse[1]/*:numberOfRecords[1]" error:NULL] firstObject] stringValue];
                
                availableResults = [countString integerValue];
                
                [self fetch];
                
            } else {
                
                // no document, or zero length data from the server
                failedDownload = YES;
                [self setErrorMessage:NSLocalizedString(@"Unable to connect to server", @"")];
                
            }
            
            break;
        }
        case BDSKSRUStateRetrieve:
        {
            // the number of returned results is not always equal to what we requested
            // fetchedResults should track the requests to get the correct offset
            fetchedResults += requestedResults;
            
            // parse the result opf the search
            NSXMLDocument *document = nil;
            if (data)
                document = [[NSXMLDocument alloc] initWithData:data options:NSXMLNodeOptionsNone error:NULL];
            
            if (nil != document) {
                NSXMLElement *root = [document rootElement];
                
                NSArray *records = [root nodesForXPath:@"/*:searchRetrieveResponse[1]/*:records[1]/*:record/*:recordData[1]/*[1]" error:NULL];
                
                NSMutableArray *pubs = [NSMutableArray array];
                BDSKStringType stringType = BDSKStringTypeUnknown;
                
                for (NSXMLNode *node in records) {
                    NSString *record = [node XMLString];
                    if (stringType == BDSKStringTypeUnknown)
                        stringType = [self stringTypeForRecordString:record];
                    BibItem *pub = [[BDSKStringParser itemsFromString:record ofType:stringType error:NULL] firstObject];
                    if (pub == nil)
                        pub = [[BibItem alloc] initWithType:BDSKMiscString citeKey:nil pubFields:@{BDSKAnnoteString:record}];
                    [pubs addObject:pub];
                }
                
                // set before addPublications:
                downloadState = BDSKSRUStateIdle;
                [group addPublications:pubs];
            } else {
                failedDownload = YES;
                [self setErrorMessage:NSLocalizedString(@"Could not retrieve results", @"")];
                // set before addPublications:
                downloadState = BDSKSRUStateIdle;
                [group addPublications:nil];
            }
            
            break;
        }
        case BDSKSRUStateIdle:
            break;
        default:
            [NSException raise:NSInternalInconsistencyException format:@"Unhandled case %ld", (long)downloadState];
            break;
    }
}

- (NSWindow *)downloadWindowForAuthenticationSheet:(BDSKDownload *)download {
    return [group windowForSheetForObject:self];
}

@end
