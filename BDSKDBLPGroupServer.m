//
//  BDSKDBLPGroupServer.m
//  Bibdesk
//
//  Created by Adam Maxwell on 4/2/08.
/*
 This software is Copyright (c) 2008
 Adam Maxwell. All rights reserved.
 
 Redistribution and use in source and binary forms, with or without
 modification, are permitted provided that the following conditions
 are met:
 
 - Redistributions of source code must retain the above copyright
 notice, this list of conditions and the following disclaimer.
 
 - Redistributions in binary form must reproduce the above copyright
 notice, this list of conditions and the following disclaimer in
 the documentation and/or other materials provided with the
 distribution.
 
 - Neither the name of Adam Maxwell nor the names of any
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
#import "BDSKDBLPGroupServer.h"
#import "BDSKServerInfo.h"
#import "BibItem.h"
#import "BDSKBibTeXParser.h"
#import "BDSKStringConstants.h"
#import "NSArray_BDSKExtensions.h"
#import "NSString_BDSKExtensions.h"
#import "NSURL_BDSKExtensions.h"

#define SERVER_URL_STRING @"https://dblp.org"

#define MAX_RESULTS 100
#define MAX_AUTHORS 10
#define GUESSED_RESULTS 1

#define AUTHORS_DATABASE @"Authors"

@interface BDSKDBLPGroupServer ()

@property (nonatomic, copy) NSString *searchTerm;

@property (nonatomic, copy) NSString *errorMessage;

- (void)search;
- (void)fetch;

- (NSDictionary *)urlsFromXMLDocument:(NSXMLDocument *)xmlDoc;
- (NSArray *)currentFetchedPublications;

@end

enum {
    BDSKDBLPStateIdle,
    BDSKDBLPStateIdleAfterSearch,
    BDSKDBLPStateSearch,
    BDSKDBLPStateFetch
};

@implementation BDSKDBLPGroupServer

@synthesize searchTerm, errorMessage;

+ (NSURLRequest *)requestWithDatabase:(NSString *)database format:(NSString *)format number:(NSInteger)number offset:(NSInteger)offset searchTerm:(NSString *)searchTerm {
    NSString *URLString = [NSString stringWithFormat:SERVER_URL_STRING @"/search/%@/api?h=%ld&f=%ld&format=%@&q=%@", database, (long)number, (long)offset, format, searchTerm];
    return [NSURLRequest requestWithURL:[NSURL URLWithString:URLString]];
}

- (instancetype)initWithGroup:(id<BDSKSearchGroup>)aGroup serverInfo:(BDSKServerInfo *)info;
{
    self = [super init];
    if (self) {
        group = aGroup;
        serverInfo = [info copy];
        availableResults = 0;
        fetchedResults = 0;
        numberOfAuthors = 0;
        failedDownload = NO;
        needsReset = NO;
        searchTerm = nil;
        errorMessage = nil;
        downloads = [[NSMutableArray alloc] init];
        authors = [[NSMutableArray alloc] init];
        bibtexFetches = [[NSMutableArray alloc] init];
        xmlFetches = [[NSMutableArray alloc] init];
    }
    return self;
}

#pragma mark BDSKSearchGroupServer protocol

// these are called on the main thread

- (NSString *)type { return BDSKSearchGroupDBLP; }

- (void)reset
{
    if ([self isRetrieving]) {
        [downloads makeObjectsPerformSelector:@selector(cancel)];
        [downloads removeAllObjects];
        state = BDSKDBLPStateIdle;
    }
    availableResults = 0;
    fetchedResults = 0;
    numberOfAuthors = 0;
    [authors removeAllObjects];
    [bibtexFetches removeAllObjects];
    [xmlFetches removeAllObjects];
}

- (void)terminate
{
    [downloads makeObjectsPerformSelector:@selector(cancel)];
    [downloads removeAllObjects];
    state = BDSKDBLPStateIdle;
}

- (void)retrieveWithSearchTerm:(NSString *)aSearchTerm
{
    if ([[NSURL URLWithString:SERVER_URL_STRING] canConnect]) {
        failedDownload = NO;
        if ([[self searchTerm] isEqualToString:aSearchTerm] == NO || needsReset) {
            [self setSearchTerm:aSearchTerm];
            [self reset];
            needsReset = NO;
            
            if (NO == [NSString isEmptyString:[self searchTerm]]) {
                [self search];
            }
        } else if ([self isRetrieving] == NO) {
            if (availableResults == 0 || (fetchedResults < availableResults)) {
                if (state == BDSKDBLPStateIdle)
                    [self search];
                else
                    [self fetch];
            }
        }
    } else {
        failedDownload = YES;
        [self setErrorMessage:NSLocalizedString(@"Unable to connect to server", @"")];
        [group addPublications:nil];
    }
}

- (void)setServerInfo:(BDSKServerInfo *)info;
{
    if (serverInfo != info) {
        serverInfo = [info copy];
        needsReset = YES;
    }
}

- (BDSKServerInfo *)serverInfo;
{
    return serverInfo;
}

- (NSInteger)numberOfAvailableResults { return availableResults; }

- (NSInteger)numberOfFetchedResults { return fetchedResults; }

- (BOOL)failedDownload { return failedDownload; }

- (BOOL)isRetrieving { return state == BDSKDBLPStateSearch || state == BDSKDBLPStateFetch; }

- (NSFormatter *)searchStringFormatter { return nil; }

#pragma mark Search and fetch method

// we should not escape + and $, as these have special meaning in the DBLP search query
static NSString *percentEscapedSearchTerm(NSString *string) {
    static NSCharacterSet *URLSearchTermAllowedCharacterSet = nil;
    if (URLSearchTermAllowedCharacterSet == nil) {
        NSMutableCharacterSet *tmpSet = [[NSCharacterSet URLQueryAllowedCharacterSet] mutableCopy];
        [tmpSet removeCharactersInString:@"?:=&"];
        URLSearchTermAllowedCharacterSet = [tmpSet copy];
    }
    return [string stringByAddingPercentEncodingWithAllowedCharacters:URLSearchTermAllowedCharacterSet];
}

- (void)search {
    state = BDSKDBLPStateSearch;
    
    NSURLRequest *request = nil;
    
    if ([[serverInfo database] isCaseInsensitiveEqual:AUTHORS_DATABASE]) {
        NSInteger numAuthors = MAX_RESULTS;
        if (numberOfAuthors > 0)
            numAuthors = MIN(numberOfAuthors - [authors count], MAX_RESULTS);
        request = [[self class] requestWithDatabase:@"author" format:@"xml" number:numAuthors offset:[authors count] searchTerm:percentEscapedSearchTerm(searchTerm)];
    } else {
        request = [[self class] requestWithDatabase:@"publ" format:@"xml" number:0 offset:0 searchTerm:percentEscapedSearchTerm(searchTerm)];
    }
    
    BDSKDownload *download = [[BDSKDownloader sharedDownloader] startDataDownloadWithRequest:request delegate:self];
    [downloads addObject:download];
    
}

- (void)fetch {
    state = BDSKDBLPStateFetch;
    
    // format=xml includes URLs and DOI, but misses some bibtex fields, and we need to interpret it
    
    if ([[serverInfo database] isCaseInsensitiveEqual:AUTHORS_DATABASE]) {
        NSInteger numAuthors = MIN((NSInteger)[authors count] - numberOfAuthors, MAX_AUTHORS);
        if (numAuthors > 0) {
            NSInteger i;
            for (i = 0; i < numAuthors; i++) {
                NSString *escapedSearchTerm = [authors objectAtIndex:numberOfAuthors + i];
                escapedSearchTerm = [NSString stringWithFormat:@"author:%@:", [escapedSearchTerm stringByReplacingCharactersInSet:[NSCharacterSet whitespaceCharacterSet] withString:@"_"]];
                escapedSearchTerm = percentEscapedSearchTerm(escapedSearchTerm);
                // or when author is a URL use [author stringByAppendingString:@".bib"]
                NSURLRequest *request = [[self class] requestWithDatabase:@"publ" format:@"bib" number:1000 offset:0 searchTerm:escapedSearchTerm];
                
                BDSKDownload *download = [[BDSKDownloader sharedDownloader] startDataDownloadWithRequest:request delegate:self];
                [downloads addObject:download];
                [bibtexFetches addObject:download];
                
                request = [[self class] requestWithDatabase:@"publ" format:@"xml" number:1000 offset:0 searchTerm:escapedSearchTerm];
                
                download = [[BDSKDownloader sharedDownloader] startDataDownloadWithRequest:request delegate:self];
                [downloads addObject:download];
                [xmlFetches addObject:download];
            }
        } else {
            state = BDSKDBLPStateIdleAfterSearch;
        }
    } else {
        NSInteger numResults = MIN(availableResults - fetchedResults, MAX_RESULTS);
        if (numResults > 0) {
            NSString *escapedSearchTerm = percentEscapedSearchTerm(searchTerm);
            NSURLRequest *request = [[self class] requestWithDatabase:@"publ" format:@"bib" number:numResults offset:fetchedResults searchTerm:escapedSearchTerm];

            BDSKDownload *download = [[BDSKDownloader sharedDownloader] startDataDownloadWithRequest:request delegate:self];
            [downloads addObject:download];
            [bibtexFetches addObject:download];
            
            request = [[self class] requestWithDatabase:@"publ" format:@"xml" number:numResults offset:fetchedResults searchTerm:escapedSearchTerm];
            
            download = [[BDSKDownloader sharedDownloader] startDataDownloadWithRequest:request delegate:self];
            [downloads addObject:download];
            [xmlFetches addObject:download];
        } else {
            state = BDSKDBLPStateIdleAfterSearch;
        }
    }
}

#pragma mark  BDSKDownloadDelegate

- (void)download:(BDSKDownload *)download didCompleteWithError:(NSError *)error {
    if (error) {
        if ([[error domain] isEqualToString:NSURLErrorDomain] && [error code] == NSURLErrorCancelled)
            return;
        [downloads makeObjectsPerformSelector:@selector(cancel)];
        [downloads removeAllObjects];
        [bibtexFetches removeAllObjects];
        [xmlFetches removeAllObjects];
        [self setErrorMessage:[error localizedDescription]];
        failedDownload = YES;
        state = state = BDSKDBLPStateSearch ? BDSKDBLPStateIdle : BDSKDBLPStateIdleAfterSearch;
        [group addPublications:nil];
        return;
    }
    
    BDSKDownload *oldDownload = download;
    [downloads removeObject:oldDownload];
    
    NSData *data = [oldDownload data];
    NSURLResponse *response = [oldDownload response];
    
    if ([response respondsToSelector:@selector(statusCode)] && [(NSHTTPURLResponse *)response statusCode] == 429) {
        [downloads makeObjectsPerformSelector:@selector(cancel)];
        [downloads removeAllObjects];
        [bibtexFetches removeAllObjects];
        [xmlFetches removeAllObjects];
        [self setErrorMessage:NSLocalizedString(@"Please wait a minute to find more results.", @"server blocked us out error message")];
        failedDownload = YES;
        state = state = BDSKDBLPStateSearch ? BDSKDBLPStateIdle : BDSKDBLPStateIdleAfterSearch;
        [group addPublications:nil];
    } else if (needsReset) {
        // the server was changed during the authentication, wait for a new search action
        state = BDSKDBLPStateIdle;
        [group addPublications:nil];
    } else if (state == BDSKDBLPStateSearch) {
        NSXMLDocument *xmlDoc = [[NSXMLDocument alloc] initWithData:data options:NSXMLDocumentTidyXML error:NULL];
        NSString *total = [[[xmlDoc nodesForXPath:@"/result/hits/@total" error:NULL] firstObject] stringValue];
        
        if ([[serverInfo database] isCaseInsensitiveEqual:AUTHORS_DATABASE]) {
            // or get the URL from /result/hits/hit/info/url
            NSArray *auths = [[xmlDoc nodesForXPath:@"/result/hits/hit/info/author" error:NULL] valueForKey:@"stringValue"];
            [authors addObjectsFromArray:auths];
            numberOfAuthors = [total integerValue];
            // we don't know how many pubs there will be, just count authors, we'll correct later
            availableResults = GUESSED_RESULTS * numberOfAuthors;
            if (numberOfAuthors > (NSInteger)[authors count]) {
                [self search];
            } else {
                numberOfAuthors = 0;
                [self fetch];
            }
        } else {
            availableResults = [total integerValue];
            [self fetch];
        }
        
    } else if (state == BDSKDBLPStateFetch) {
        
        BOOL isBibTeX = NO;
        NSArray *pubs = nil;
        NSUInteger i = [bibtexFetches indexOfObject:oldDownload];
        
        if (i != NSNotFound) {
            isBibTeX = YES;
            NSString *encodingName = [response textEncodingName];
            NSStringEncoding nsEncoding = [NSString encodingForIANACharSetName:encodingName] ?: NSUTF8StringEncoding;
            NSString *btString = [[NSString alloc] initWithData:data encoding:nsEncoding];
            pubs = [BDSKBibTeXParser itemsFromString:btString owner:group error:NULL];
            [bibtexFetches replaceObjectAtIndex:i withObject:pubs];
        } else {
            i = [xmlFetches indexOfObject:oldDownload];
            if (i != NSNotFound) {
                NSXMLDocument *xmlDoc = [[NSXMLDocument alloc] initWithData:data options:NSXMLDocumentTidyXML error:NULL];
                NSDictionary *urlsForKeys = [self urlsFromXMLDocument:xmlDoc];
                [xmlFetches replaceObjectAtIndex:i withObject:urlsForKeys];
            }
        }
        
        if ([downloads count] == 0) {
            pubs = [self currentFetchedPublications];
            
            if ([[serverInfo database] isCaseInsensitiveEqual:AUTHORS_DATABASE]) {
                // correct the available count, the actual pubs minus the number of authors
                availableResults += [pubs count] - GUESSED_RESULTS * [bibtexFetches count];
                numberOfAuthors += [bibtexFetches count];
            }
            [bibtexFetches removeAllObjects];
            [xmlFetches removeAllObjects];
            fetchedResults += [pubs count];
            failedDownload = NO;
            state = BDSKDBLPStateIdleAfterSearch;
            [group addPublications:pubs];
        }
    }
}

- (NSWindow *)downloadWindowForAuthenticationSheet:(BDSKDownload *)download {
    return [group windowForSheetForObject:self];
}

static inline NSString *stringForXPath(NSXMLNode *node, NSString *XPath) {
    return  [[[[node nodesForXPath:XPath error:NULL] firstObject] stringValue]   stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
}

- (NSDictionary *)urlsFromXMLDocument:(NSXMLDocument *)xmlDoc {
    NSArray *xmlNodes = [xmlDoc nodesForXPath:@"/result/hits/hit/info" error:NULL];
    NSMutableDictionary *urlsForKeys = [NSMutableDictionary dictionary];
    for (NSXMLNode *node in xmlNodes) {
        NSString *key = stringForXPath(node, @"./key");
        if (key) {
            NSMutableDictionary *urls = [[NSMutableDictionary alloc] init];
            NSString *url;
            if ((url = stringForXPath(node, @"./doi")))
                [urls setObject:url forKey:@"doi"];
            if ((url = stringForXPath(node, @"./url")))
                [urls setObject:url forKey:@"url"];
            if ((url = stringForXPath(node, @"./ee")))
                [urls setObject:url forKey:@"ee"];
            [urlsForKeys setObject:urls forKey:[@"DBLP:" stringByAppendingString:key]];
        }
    }
    return urlsForKeys;
}

- (NSArray *)currentFetchedPublications {
    NSMutableArray *allPubs = [NSMutableArray array];
    NSUInteger i, iMax = [bibtexFetches count];
    
    for (i = 0; i < iMax; i++) {
        NSArray *pubs = [bibtexFetches objectAtIndex:i];
        if ([pubs isKindOfClass:[NSArray class]]) {
            NSDictionary *urlsForKeys = i < [xmlFetches count] ? [xmlFetches objectAtIndex:i] : nil;
            if ([urlsForKeys isKindOfClass:[NSDictionary class]] == NO)
                urlsForKeys = nil;
            for (BibItem *pub in pubs) {
                NSDictionary *urls = [urlsForKeys objectForKey:[pub citeKey]];
                if (urls) {
                    NSString *url;
                    if ((url = [urls objectForKey:@"doi"]) && [NSString isEmptyString:[pub valueOfField:BDSKDoiString inherit:NO]])
                        [pub setField:BDSKDoiString toValue:url];
                    if ((url = [urls objectForKey:@"url"]))
                        [pub addURLString:url];
                    if ((url = [urls objectForKey:@"ee"]))
                        [pub addURLString:url];
                }
                [allPubs addObject:pub];
            }
        }
    }
    
    return allPubs;
}

@end
