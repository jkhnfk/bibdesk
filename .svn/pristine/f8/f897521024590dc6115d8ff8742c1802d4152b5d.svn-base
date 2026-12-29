//
//  BDSKEntrezGroupServer.m
//  Bibdesk
//
//  Created by Christiaan Hofman on 12/28/06.
/*
 This software is Copyright (c) 2006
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

// max number of results from NCBI is 100, except on evenings and weekends
#define MAX_RESULTS 100
#define MAX_TOTAL_RESULTS 1000

/* Based on public domain sample code written by Oleg Khovayko, available at
 http://www.ncbi.nlm.nih.gov/entrez/query/static/eutils_example.pl
 
 - We limit requests to 100 in the editor interface, per NCBI's request.  
 - We also pass tool=bibdesk for their tracking purposes.  
 - We use lower case characters in the URL /except/ for WebEnv
 - See https://www.ncbi.nlm.nih.gov/books/NBK25501/ for details.
 
 */

#import "BDSKEntrezGroupServer.h"
#import "BDSKSearchGroup.h"
#import "BDSKBibTeXParser.h"
#import "BDSKStringParser.h"
#import "BDSKAppController.h"
#import <WebKit/WebKit.h>
#import "BDSKServerInfo.h"
#import "NSString_BDSKExtensions.h"
#import "NSError_BDSKExtensions.h"
#import "NSFileManager_BDSKExtensions.h"
#import "BDSKPubMedXMLParser.h"
#import "NSURL_BDSKExtensions.h"
#import "BDSKDownloader.h"

@interface BDSKEntrezGroupServer ()

@property (nonatomic, copy) NSString *searchTerm;

@property (nonatomic, copy) NSString *errorMessage;

@property(nonatomic, copy) NSString *webEnv;
@property(nonatomic, copy) NSString *queryKey;

@end

@implementation BDSKEntrezGroupServer

@synthesize searchTerm, errorMessage, webEnv, queryKey;

enum { BDSKEntrezStateIdle, BDSKEntrezStateEsearch, BDSKEntrezStateEfetch };

+ (NSString *)baseURLString { return @"https://eutils.ncbi.nlm.nih.gov/entrez/eutils"; }

+ (NSURL *)esearchURLWithDatabase:(NSString *)database searchTerm:(NSString *)searchTerm {
    NSString *esearch = [[self baseURLString] stringByAppendingFormat:@"/esearch.fcgi?db=%@&retmax=1&usehistory=y&term=%@&tool=bibdesk", database, [searchTerm stringByAddingPercentEscapesForQueryTerm]];
    return [NSURL URLWithString:esearch];
}

+ (NSURL *)efetchURLWithDatabase:(NSString *)database webEnv:(NSString *)webEnv queryKey:(NSString *)queryKey range:(NSRange)range {
    NSString *efetch = [[self baseURLString] stringByAppendingFormat:@"/efetch.fcgi?rettype=abstract&retmode=xml&retstart=%lu&retmax=%lu&db=%@&query_key=%@&WebEnv=%@&tool=bibdesk", (unsigned long)range.location, (unsigned long)range.length, database, [queryKey stringByAddingPercentEscapesForQueryTerm], webEnv];
    return [NSURL URLWithString:efetch];
}

- (instancetype)initWithGroup:(id<BDSKSearchGroup>)aGroup serverInfo:(BDSKServerInfo *)info;
{
    self = [super init];
    if (self) {
        group = aGroup;
        serverInfo = [info copy];
        searchTerm = nil;
        failedDownload = NO;
        needsReset = NO;
        availableResults = 0;
        fetchedResults = 0;
        limitResults = 0;
        requestedResults = 0;
        download = nil;
        downloadState = BDSKEntrezStateIdle;
        errorMessage = nil;
    }
    return self;
}

#pragma mark BDSKSearchGroupServer protocol

- (NSString *)type { return BDSKSearchGroupEntrez; }

- (void)reset
{
    if ([self isRetrieving])
        [self terminate];
    availableResults = 0;
    fetchedResults = 0;
}

- (void)terminate;
{
    [download cancel];
    download = nil;
    downloadState = BDSKEntrezStateIdle;
}

- (void)retrieveWithSearchTerm:(NSString *)aSearchTerm {
    if ([[NSURL URLWithString:[[self class] baseURLString]] canConnect]) {
        if ([[self searchTerm] isEqualToString:aSearchTerm] == NO || needsReset) {
            [self setSearchTerm:aSearchTerm];
            [self resetSearch];
        } else if ([self isRetrieving] == NO) {
            limitResults = MIN(availableResults, fetchedResults + MAX_TOTAL_RESULTS);
            [self fetch];
        }
    } else {
        failedDownload = YES;
        [self setErrorMessage:NSLocalizedString(@"Unable to connect to server", @"error when pubmed connection fails")];
    }
}

- (BDSKServerInfo *)serverInfo { return serverInfo; }

- (void)setServerInfo:(BDSKServerInfo *)info;
{
    if(serverInfo != info){
        serverInfo = [info copy];
        needsReset = YES;
    }
}

- (NSInteger)numberOfFetchedResults { return fetchedResults; }

- (NSInteger)numberOfAvailableResults { return availableResults; }

- (BOOL)failedDownload { return failedDownload; }

- (BOOL)isRetrieving { return BDSKEntrezStateIdle != downloadState; }

- (NSFormatter *)searchStringFormatter { return nil; }

#pragma mark Search methods

- (void)resetSearch;
{
    [self setWebEnv:nil];
    [self setQueryKey:nil];
    [self reset];
    
    if(NO == [NSString isEmptyString:[self searchTerm]]){
        // get the initial XML document with our search parameters in it
        NSURL *initialURL = [[self class] esearchURLWithDatabase:[[self serverInfo] database] searchTerm:[self searchTerm]];
        BDSKPRECONDITION(initialURL);
        
        downloadState = BDSKEntrezStateEsearch;
        [self startDownloadFromURL:initialURL];
        needsReset = NO;
    }
}

- (void)fetch;
{
    if ([self webEnv] == nil || [self queryKey] == nil || [self numberOfAvailableResults] <= [self numberOfFetchedResults]) {
        downloadState = BDSKEntrezStateIdle;
        [group addPublications:@[]];
        return;
    }
    
    NSRange returnRange = NSMakeRange([self numberOfFetchedResults], MIN([self numberOfAvailableResults] - [self numberOfFetchedResults], MAX_RESULTS));
    
    // need to escape queryKey, but the rest should be valid for a URL
    NSURL *theURL = [[self class] efetchURLWithDatabase:[[self serverInfo] database] webEnv:[self webEnv] queryKey:[self queryKey] range:returnRange];
    BDSKPOSTCONDITION(theURL);
    
    requestedResults = returnRange.length;
    
    downloadState = BDSKEntrezStateEfetch;
    [self startDownloadFromURL:theURL];
}

#pragma mark Downloading


- (void)download:(BDSKDownload *)aDownload didCompleteWithError:(NSError *)error
{
    if (error) {
        // calling -cancel may call this delegate method
        if ([[error domain] isEqualToString:NSURLErrorDomain] && [error code] == NSURLErrorCancelled)
            return;
        
        downloadState = BDSKEntrezStateIdle;
        failedDownload = YES;
        [self setErrorMessage:[error localizedDescription]];
        
        download = nil;
        
        // redraw
        [group addPublications:nil];
        return;
    }
    
    failedDownload = NO;
    NSError *presentableError;
    NSData *data = [download data];
    
    download = nil;
    
    switch (downloadState) {
        case BDSKEntrezStateEsearch:
        {
            // okay to reset state before calling -fetch
            downloadState = BDSKEntrezStateIdle;

            NSXMLDocument *document = nil;
            if (data)
                document = [[NSXMLDocument alloc] initWithData:data options:NSXMLNodeOptionsNone error:NULL];

            if (nil != document) {
                NSXMLElement *root = [document rootElement];
                
                // we need to extract WebEnv, Count, and QueryKey to construct our final URL
                [self setWebEnv:[[[root nodesForXPath:@"/eSearchResult[1]/WebEnv[1]" error:NULL] lastObject] stringValue]];
                [self setQueryKey:[[[root nodesForXPath:@"/eSearchResult[1]/QueryKey[1]" error:NULL] lastObject] stringValue]];
                NSString *countString = [[[root nodesForXPath:@"/eSearchResult[1]/Count[1]" error:NULL] lastObject] stringValue];
                
                availableResults = [countString integerValue];
                limitResults = MIN(availableResults, fetchedResults + MAX_TOTAL_RESULTS);
                
                [self fetch];
                
            } else {
                
                // no document, or zero length data from the server
                failedDownload = YES;
                [self setErrorMessage:NSLocalizedString(@"Unable to connect to server", @"error when pubmed connection fails")];
            }
            
            break;
        }
        case BDSKEntrezStateEfetch:
        {
            // specifically requested the XML type, so go straight to the correct parser
            NSArray *pubs = [BDSKPubMedXMLParser itemsFromData:data error:&presentableError];
            
            // the number of returned results is not always equal to what we requested
            // fetchedResults should track the requests to get the correct offset
            fetchedResults += requestedResults;
            
            if (nil == pubs) {
                failedDownload = YES;
                [self setErrorMessage:[presentableError localizedDescription]];
                // set before addPublications:
                downloadState = BDSKEntrezStateIdle;
                [group addPublications:nil];
            }
            else if (limitResults > [self numberOfFetchedResults]) {
                [group addPublications:pubs];
                [self fetch];
            }
            else {
                // set before addPublications:
                downloadState = BDSKEntrezStateIdle;
                [group addPublications:pubs];
            }
            break;
        }
        case BDSKEntrezStateIdle:
            break;
        default:
            [NSException raise:NSInternalInconsistencyException format:@"Unhandled case %ld", (long)downloadState];
            break;
    }
    
    // don't reset downloadState here, or we clobber the value that -fetch sets
}

- (NSWindow *)downloadWindowForAuthenticationSheet:(BDSKDownload *)download {
    return [group windowForSheetForObject:self];
}

- (void)startDownloadFromURL:(NSURL *)theURL;
{
    NSURLRequest *request = [NSURLRequest requestWithURL:theURL];
    // we use a WebDownload since it's supposed to add authentication dialog capability
    [download cancel];
    download = [[BDSKDownloader sharedDownloader] startDataDownloadWithRequest:request delegate:self];
}

+ (NSArray *)itemsForSearchTerm:(NSString *)searchTerm usingDatabase:(NSString *)database allowMultiple:(BOOL)allowMultiple
{
    NSParameterAssert(searchTerm != nil);
    
    NSArray *items = nil;
    
    if ([[NSURL URLWithString:[self baseURLString]] canConnect] == NO)
        return items;
    
    NSURL *theURL = [self esearchURLWithDatabase:database searchTerm:searchTerm];
    BDSKPRECONDITION(theURL);
    
    NSURLRequest *request = [NSURLRequest requestWithURL:theURL cachePolicy:NSURLRequestUseProtocolCachePolicy timeoutInterval:10.0];
    
    NSURLResponse *response = nil;
    NSError *error = nil;
    NSData *returnData = nil;
    
    returnData = [[BDSKDownloader sharedDownloader] downloadDataWithRequest:request returningResponse:&response error:&error];
    
    if ([returnData length]) {
        NSXMLDocument *document = [[NSXMLDocument alloc] initWithData:returnData options:NSXMLNodeOptionsNone error:&error];
        
        if (nil != document) {
            NSXMLElement *root = [document rootElement];
            
            // we need to extract WebEnv, Count, and QueryKey to construct our final URL
            NSString *webEnv = [[[root nodesForXPath:@"/eSearchResult[1]/WebEnv[1]" error:NULL] lastObject] stringValue];
            NSString *queryKey = [[[root nodesForXPath:@"/eSearchResult[1]/QueryKey[1]" error:NULL] lastObject] stringValue];
            NSInteger count = [[[[root nodesForXPath:@"/eSearchResult[1]/Count[1]" error:NULL] lastObject] objectValue] integerValue];
            
            // if we don't allow multiple items, ensure that we only have a single result; if it's ambiguous, just return nil
            if (count > 0 && (allowMultiple || count == 1)) {
                
                theURL = [self efetchURLWithDatabase:database webEnv:webEnv queryKey:queryKey range:NSMakeRange(0, MIN(count, MAX_RESULTS))];
                BDSKPOSTCONDITION(theURL);
                
                request = [NSURLRequest requestWithURL:theURL cachePolicy:NSURLRequestUseProtocolCachePolicy timeoutInterval:10.0];
                
                returnData = [[BDSKDownloader sharedDownloader] downloadDataWithRequest:request returningResponse:&response error:&error];

                if ([returnData length])
                    items = [BDSKPubMedXMLParser itemsFromData:returnData error:&error];
            }
        }
    }
    
    return items;
}

@end
