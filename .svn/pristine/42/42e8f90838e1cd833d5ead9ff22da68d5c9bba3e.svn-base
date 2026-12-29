//
//  BDSKISIGroupServer.m
//  Bibdesk
//
//  Created by Adam Maxwell on 07/10/07.
/*
 This software is Copyright (c) 2007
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

#import "BDSKISIGroupServer.h"
#import "BDSKSoapBinding.h"
#import "WOKMWSAuthenticateService.h"
#import "WokSearchService.h"
#import "WokSearchLiteService.h"
#import "BDSKLinkedFile.h"
#import "BDSKServerInfo.h"
#import "BibItem.h"
#import "BDSKMacroResolver.h"
#import "BDSKStringConstants.h"
#import "NSString_BDSKExtensions.h"
#import "NSArray_BDSKExtensions.h"
#import "NSError_BDSKExtensions.h"
#import "NSURL_BDSKExtensions.h"

#define WOS_DB_ID @"WOS"
#define EN_QUERY_LANG @"en"

#define BDSKAddISIXMLStringToAnnoteKey @"BDSKAddISIXMLStringToAnnote"
#define BDSKDisableISITitleCasingKey @"BDSKDisableISITitleCasing"
#define BDSKISISourceXMLTagPriorityKey @"BDSKISISourceXMLTagPriority"
#define BDSKISIURLFieldNameKey @"BDSKISIURLFieldName"

#define WOK_UID_FIELDNAME @"Wok-Uid"

#define MAX_RESULTS 100

static BOOL addXMLStringToAnnote = NO;
static BOOL useTitlecase = YES;
static NSArray *sourceXMLTagPriority = nil;
static NSString *ISIURLFieldName = nil;

static NSSet *WOSEditions = nil;

static NSCharacterSet *nonMonthCharSet = nil;
static NSCharacterSet *nonUpperCharSet = nil;
static NSCharacterSet *uidCharSet = nil;

static NSArray *uidsFromString(NSString *uidString);

static NSString *dateFromSearchTerm(NSString *searchTerm, BOOL begin, NSRange *rangePtr);

// should be implemented by returned searchResults classes
@interface NSObject (BDSKWOKSearchResults)
- (NSArray *)WOKRecords;
@end

// should be implemented by record classes
@interface NSObject (BDSKWOKRecord)
- (NSDictionary *)newWOKPublicationInfo;
@end

@interface BDSKISIGroupServer () <BDSKSoapBindingOperationDelegate>

@property (nonatomic, copy) NSString *searchTerm;

@property (nonatomic, copy) NSString *errorMessage;

- (void)searchWithAuthentication;
- (void)search;
- (void)closeSession;
- (BDSKSoapElement *)newRequestAndReturnError:(NSString **)errorString;

- (BibItem *)newItemFromInfo:(NSDictionary *)pubInfo;

@end

enum {
    BDSKWOKStateIdle,
    BDSKWOKStateAuthenticate,
    BDSKWOKStateSearch
};

@implementation BDSKISIGroupServer

@synthesize searchTerm, errorMessage;

+ (void)initialize
{
    BDSKINITIALIZE;
    // this is messy, but may be useful for debugging
    if ([[NSUserDefaults standardUserDefaults] boolForKey:BDSKAddISIXMLStringToAnnoteKey])
        addXMLStringToAnnote = YES;
    // try to allow for common titlecasing in Web of Science (which gives us uppercase titles)
    if ([[NSUserDefaults standardUserDefaults] boolForKey:BDSKDisableISITitleCasingKey])
        useTitlecase = NO;
    // prioritized list of XML tag names for getting the source field value
    sourceXMLTagPriority = [[NSUserDefaults standardUserDefaults] arrayForKey:BDSKISISourceXMLTagPriorityKey];

    // set the ISI URL in a specified field name
    ISIURLFieldName = [[NSUserDefaults standardUserDefaults] stringForKey:BDSKISIURLFieldNameKey];
    
    WOSEditions = [[NSSet alloc] initWithObjects:@"SCI", @"SSCI", @"AHCI", @"IC", @"ISTP", @"ISSHP", @"CCR", @"BSCI", @"BHCI", @"ESCI", nil];
    
    NSMutableCharacterSet *mutableSet = [NSMutableCharacterSet letterCharacterSet];
    [mutableSet addCharactersInString:@"-"];
    [mutableSet invert];
    nonMonthCharSet = [mutableSet copy];
    mutableSet = [NSMutableCharacterSet uppercaseLetterCharacterSet];
    [mutableSet formUnionWithCharacterSet:[NSCharacterSet nonBaseCharacterSet]];
    [mutableSet invert];
    nonUpperCharSet = [mutableSet copy];
    mutableSet = [NSMutableCharacterSet alphanumericCharacterSet];
    [mutableSet addCharactersInString:@":"];
    uidCharSet = [mutableSet copy];
}

- (instancetype)initWithGroup:(id<BDSKSearchGroup>)aGroup serverInfo:(BDSKServerInfo *)info;
{
    self = [super init];
    if (self) {
        group = aGroup;
        serverInfo = [info copy];
        availableResults = 0;
        fetchedResults = 0;
        failedDownload = NO;
        needsReset = NO;
        searchTerm = nil;
        errorMessage = nil;
        request = nil;
        operation = nil;
        sessionCookie = nil;
    }
    return self;
}

#pragma mark BDSKSearchGroupServer protocol

// these are called on the main thread

- (NSString *)type { return BDSKSearchGroupISI; }

- (void)reset
{
    if ([self isRetrieving]) {
        [operation cancel];
        operation = nil;
        state = BDSKWOKStateIdle;
    }
    availableResults = 0;
    fetchedResults = 0;
}

- (void)terminate
{
    [operation cancel];
    operation = nil;
    if (sessionCookie)
        [self closeSession];
    state = BDSKWOKStateIdle;
}

- (void)retrieveWithSearchTerm:(NSString *)aSearchTerm
{
    if ([[NSURL URLWithString:[serverInfo isLite] ? [WokSearchLiteService address] : [WokSearchService address]] canConnect]) {
        // Strip whitespace from the BDSKWOKSearch term to make WOS happy
        aSearchTerm = [aSearchTerm stringByRemovingSurroundingWhitespace];
        if ([[self searchTerm] isEqualToString:aSearchTerm] == NO || needsReset) {
            [self setSearchTerm:aSearchTerm];
            [self reset];
            request = nil;
            // do we need to reset the cookie, if needsReset is true?
            needsReset = NO;
            
            if (NO == [NSString isEmptyString:[self searchTerm]]) {
                [self searchWithAuthentication];
            }
        } else if ([self isRetrieving] == NO) {
            if (availableResults == 0 || (fetchedResults < availableResults)) {
                [self searchWithAuthentication];
            }
        }
    } else {
        failedDownload = YES;
        [self setErrorMessage:NSLocalizedString(@"Unable to connect to server", @"")];
        [group addPublications:nil];
    }
}

- (BDSKServerInfo *)serverInfo { return serverInfo; }

- (void)setServerInfo:(BDSKServerInfo *)info {
    if (serverInfo != info) {
        serverInfo = [info copy];
        needsReset = YES;
    }
}

- (NSInteger)numberOfAvailableResults { return availableResults; }

- (NSInteger)numberOfFetchedResults { return fetchedResults; }

- (BOOL)failedDownload { return failedDownload; }

- (BOOL)isRetrieving { return state != BDSKWOKStateIdle; }

- (NSFormatter *)searchStringFormatter { return nil; }

#pragma mark Search method

- (void)searchWithAuthentication {
    if (sessionCookie) {
        // if we had a session we can search
        [self search];
    } else {
        // if we did not have a session we need to start one
        state = BDSKWOKStateAuthenticate;
        
        WOKMWSAuthenticateService_authenticate *authRequest = [[WOKMWSAuthenticateService_authenticate alloc] init];
        
        [operation cancel];
        operation = [[BDSKSoapBindingOperation alloc] initWithParameters:authRequest delegate:self];
        
        NSString *user = nil;
        NSString *password = nil;
        if ([serverInfo getUsername:&user password:&password]) {
            [[operation binding] setAuthUsername:user];
            [[operation binding] setAuthPassword:password];
        }
        
        [operation start];
    }
}

- (void)search {
    state = BDSKWOKStateSearch;
    
    NSString *errorString = nil;
    
    if (request == nil)
        request = [self newRequestAndReturnError:&errorString];
    
    if (request == nil) {
        
        [self setErrorMessage:errorString];
        failedDownload = YES;
        state = BDSKWOKStateIdle;
        [group addPublications:nil];
        
    } else {
        
        NSInteger numResults = MAX_RESULTS;
        if (availableResults > 0)
            numResults = MIN(availableResults - fetchedResults, MAX_RESULTS);
        
        if (numResults == 0) {
            // noting to do, should not get here
            state = BDSKWOKStateIdle;
        } else {
            if ([serverInfo isLite]) {
                WokSearchLiteService_retrieveParameters *retrieveParameters = [[WokSearchLiteService_retrieveParameters alloc] init];
                [retrieveParameters setFirstRecord:[NSNumber numberWithInteger:fetchedResults + 1]];
                [retrieveParameters setCount:[NSNumber numberWithInteger:numResults]];
                [(WokSearchLiteServiceRequest *)request setRetrieveParameters:retrieveParameters];
            } else {
                WokSearchService_retrieveParameters *retrieveParameters = [[WokSearchService_retrieveParameters alloc] init];
                [retrieveParameters setFirstRecord:[NSNumber numberWithInteger:fetchedResults + 1]];
                [retrieveParameters setCount:[NSNumber numberWithInteger:numResults]];
                [(WokSearchServiceRequest *)request setRetrieveParameters:retrieveParameters];
            }
            
            [operation cancel];
            operation = [[BDSKSoapBindingOperation alloc] initWithParameters:request delegate:self];
            [[operation binding] addCookie:sessionCookie];
            [operation start];
        }
    }
}

- (void)closeSession {
    // close the session
    @try {
        WOKMWSAuthenticateService_closeSession *closeSessionRequest = [[WOKMWSAuthenticateService_closeSession alloc] init];
        BDSKSoapBindingOperation *closeOperation = [[BDSKSoapBindingOperation alloc] initWithParameters:closeSessionRequest delegate:nil];
        [[closeOperation binding] addCookie:sessionCookie];
        [closeOperation start];
        [closeOperation waitUntilExit];
    }
    @catch (id exception) {
        NSLog(@"Exception \"%@\" raised in object %@", exception, self);
    }
}

- (void)soapOperationCompletedWithResponse:(NSArray *)response error:(NSError *)error {
    
    // clearing the operation may make the cookies invalid
    id cookie = [[[operation binding] cookies] firstObject];
    operation = nil;
    
    id result = nil;
    NSString *errorString = nil;
    
    for (id bodyPart in response) {
        if ([bodyPart respondsToSelector:@selector(faultstring)])
            errorString = [[(BDSKSoapBinding_fault *)bodyPart faultstring] stringByDeletingCharactersInSet:[NSCharacterSet newlineCharacterSet]];
        else if ([bodyPart respondsToSelector:@selector(return_)])
            result = [bodyPart return_];
    }

    if (state == BDSKWOKStateAuthenticate) {
        sessionCookie = nil;
        
        if (result) {
            // if we reach this point the only session cookie should be the SID
            sessionCookie = cookie;
            if (needsReset) {
                // the server was changed during the authentication, wait for a new search action
                state = BDSKWOKStateIdle;
                [group addPublications:nil];
            } else {
                [self search];
            }
        } else {
            [self setErrorMessage:[NSString stringWithFormat:NSLocalizedString(@"WOS Authentication Error: %@", "WOS Authentication Error Format"), errorString]];
            failedDownload = YES;
            state = BDSKWOKStateIdle;
            [group addPublications:nil];
        }
    } else if (state == BDSKWOKStateSearch) {
        // this can be a WokSearchService_fullRecordSearchResults, WokSearchService_citedReferencesSearchResults, or WokSearchLiteService_searchResults
        NSMutableArray *pubs = nil;
        
        if (result) {
            
            pubs = [NSMutableArray array];
            for (id record in [result WOKRecords]) {
                NSDictionary *pubInfo = [record newWOKPublicationInfo];
                BibItem *pub = [self newItemFromInfo:pubInfo];
                [pubs addObject:pub];
            }
            
            // now increment this so we don't get the same set next time; BDSKSearchGroup resets it when the BDSKWOKSearch term changes
            fetchedResults += [pubs count];
            availableResults = [[result recordsFound] integerValue];
            
            failedDownload = NO;
            state = BDSKWOKStateIdle;
            [group addPublications:pubs];
            
        } else {
            
            // we already know that a connection can be made, so we likely don't have permission to read this edition or database
            if (errorString && [errorString rangeOfString:@"Server.sessionExpired"].location != NSNotFound) {
                // if the session has expired, the error message will include this server error code, so discard the cookie to allow authentication again
                sessionCookie = nil;
            }
            [self setErrorMessage:errorString ?: [error localizedDescription] ?: NSLocalizedString(@"Unable to retrieve results.  You may not have permission to use this database, or your query syntax may be incorrect.", @"Error message when connection to Web of Science fails.")];
            
            failedDownload = YES;
            state = BDSKWOKStateIdle;
            [group addPublications:nil];
        }
    }
}

- (NSWindow *)soapOperationWindowForAuthenticationSheet {
    return [group windowForSheetForObject:self];
    
}

- (BDSKSoapElement *)newRequestAndReturnError:(NSString **)errorString {
    NSString *query = [self searchTerm];
    
    static NSString *operator[5] = {@"", @"citedby:", @"citing:", @"related:", @"uid:"};
    
    enum BDSKWOKOperationType { BDSKWOKSearch, BDSKWOKCitedBy, BDSKWOKCiting, BDSKWOKRelated, BDSKWOKUid
         } operationType = BDSKWOKSearch;
    // extract special BDSKWOKSearch operators
    for (operationType = BDSKWOKUid; operationType > BDSKWOKSearch; --operationType)
        if ([query hasCaseInsensitivePrefix:operator[operationType]]) break;
    
    // extract begin: or end: dates for time span
    NSRange beginRange, endRange;
    NSString *begin = dateFromSearchTerm(query, YES, &beginRange);
    NSString *end = dateFromSearchTerm(query, NO, &endRange);
    
    if (begin || end || operationType != BDSKWOKSearch) {
        // remove the operators from the BDSKWOKSearch term
        NSMutableString *tmpString = [query mutableCopy];
        if (end) {
            [tmpString deleteCharactersInRange:endRange];
            if (begin && beginRange.location > endRange.location)
                beginRange.location -= endRange.length;
        }
        if (begin)
            [tmpString deleteCharactersInRange:beginRange];
        if (operationType != BDSKWOKSearch)
            [tmpString deleteCharactersInRange:NSMakeRange(0, [operator[operationType] length])];
        query = [tmpString stringByRemovingSurroundingWhitespace];
    }
    if (operationType == BDSKWOKSearch && [query rangeOfString:@"="].location == NSNotFound)
        query = [NSString stringWithFormat:@"TS=\"%@\"", query];
    
    NSArray *editionIDs = nil;
    
    NSString *database = [[serverInfo database] stringByCollapsingWhitespaceAndRemovingSurroundingWhitespace];
    // split the database into a database ID optionally followed by edition IDs, separated by space
    NSArray *ids = [database componentsSeparatedByString:@" "];
    database = [ids firstObject];
    // legacy, the database used to be just a WOS edition ID without the database ID
    if ([WOSEditions containsObject:database]) {
        database = WOS_DB_ID;
        editionIDs = ids;
    } else if ([ids count] > 1) {
        editionIDs = [ids subarrayWithRange:NSMakeRange(1, [ids count] - 1)];
    }
    
    if ([serverInfo isLite]) {
        
        switch (operationType) {
            case BDSKWOKSearch:
            {
                WokSearchLiteService_search *searchRequest = [[WokSearchLiteService_search alloc] init];
                WokSearchLiteService_queryParameters *queryParameters = [[WokSearchLiteService_queryParameters alloc] init];
                [queryParameters setDatabaseId:database];
                for (NSString *editionID in editionIDs) {
                    WokSearchLiteService_editionDesc *edition = [[WokSearchLiteService_editionDesc alloc] init];
                    NSRange range = [editionID rangeOfString:@"."];
                    [edition setCollection:range.location == NSNotFound ? database : [editionID substringToIndex:range.location]];
                    [edition setEdition:range.location == NSNotFound ? editionID : [editionID substringFromIndex:NSMaxRange(range)]];
                    [queryParameters addEditions:edition];
                }
                [queryParameters setUserQuery:query];
                if (begin || end) {
                    WokSearchLiteService_timeSpan *timeSpan = [[WokSearchLiteService_timeSpan alloc] init];
                    [timeSpan setBegin:begin ?: @"1800-01-01"];
                    [timeSpan setEnd:end ?: dateFromSearchTerm(@"end:--", NO, NULL)];
                    [queryParameters setTimeSpan:timeSpan];
                }
                [queryParameters setQueryLanguage:EN_QUERY_LANG];
                [searchRequest setQueryParameters:queryParameters];
                return searchRequest;
            }
            case BDSKWOKUid:
            {
                WokSearchLiteService_retrieveById *retrieveByIdRequest = [[WokSearchLiteService_retrieveById alloc] init];
                [retrieveByIdRequest setDatabaseId:database];
                for (NSString *uid in uidsFromString(query))
                    [retrieveByIdRequest addUid:uid];
                [retrieveByIdRequest setQueryLanguage:EN_QUERY_LANG];
                return retrieveByIdRequest;
            }
            case BDSKWOKCitedBy:
                *errorString = [NSString stringWithFormat:NSLocalizedString(@"The WOS Light service does not support the %@ operation.", @"WOS search error message"), @"citedby:"];
                return nil;
            case BDSKWOKCiting:
                *errorString = [NSString stringWithFormat:NSLocalizedString(@"The WOS Light service does not support the %@ operation.", @"WOS search error message"), @"citing:"];
                return nil;
            case BDSKWOKRelated:
                *errorString = [NSString stringWithFormat:NSLocalizedString(@"The WOS Light service does not support the %@ operation.", @"WOS search error message"), @"related:"];
                return nil;
        }
        
    } else {
        
        NSMutableArray *editions = [NSMutableArray array];
        for (NSString *editionID in editionIDs) {
            WokSearchService_editionDesc *edition = [[WokSearchService_editionDesc alloc] init];
            NSRange range = [editionID rangeOfString:@"."];
            [edition setCollection:range.location == NSNotFound ? database : [editionID substringToIndex:range.location]];
            [edition setEdition:range.location == NSNotFound ? editionID : [editionID substringFromIndex:NSMaxRange(range)]];
            [editions addObject:edition];
        }
        
        WokSearchService_timeSpan *timeSpan = nil;
        if (begin || end || operationType == BDSKWOKCiting) {
            timeSpan = [[WokSearchService_timeSpan alloc] init];
            [timeSpan setBegin:begin ?: @"1800-01-01"];
            [timeSpan setEnd:end ?: dateFromSearchTerm(@"end:--", NO, NULL)];
        }
        
        // Reto: Edition is not really needed. If omitted, the BDSKWOKSearch is performed in all WOS databases which yields
        // a more consistent result with the web BDSKWOKSearch.
        // Reto: We could actually BDSKWOKSearch the whole Web of Knowledge DB by choice of WOK as databaseID.
        switch (operationType) {
            case BDSKWOKSearch:
            {
                WokSearchService_search *searchRequest = [[WokSearchService_search alloc] init];
                WokSearchService_queryParameters *queryParameters = [[WokSearchService_queryParameters alloc] init];
                [queryParameters setDatabaseId:database];
                for (WokSearchService_editionDesc *edition in editions)
                    [queryParameters addEditions:edition];
                [queryParameters setUserQuery:query];
                [queryParameters setTimeSpan:timeSpan];
                [queryParameters setQueryLanguage:EN_QUERY_LANG];
                [searchRequest setQueryParameters:queryParameters];
                return searchRequest;
            }
            case BDSKWOKCitedBy:
            {
                WokSearchService_citedReferences *citedReferencesRequest = [[WokSearchService_citedReferences alloc] init];
                [citedReferencesRequest setDatabaseId:database];
                [citedReferencesRequest setUid:query];
                [citedReferencesRequest setQueryLanguage:EN_QUERY_LANG];
                return citedReferencesRequest;
            }
            case BDSKWOKCiting:
            {
                WokSearchService_citingArticles *citingArticlesRequest = [[WokSearchService_citingArticles alloc] init];
                [citingArticlesRequest setDatabaseId:database];
                [citingArticlesRequest setUid:query];
                for (WokSearchService_editionDesc *edition in editions)
                    [citingArticlesRequest addEditions:edition];
                [citingArticlesRequest setTimeSpan:timeSpan];
                [citingArticlesRequest setQueryLanguage:EN_QUERY_LANG];
                return citingArticlesRequest;
            }
            case BDSKWOKRelated:
            {
                WokSearchService_relatedRecords *relatedRecordsRequest = [[WokSearchService_relatedRecords alloc] init];
                [relatedRecordsRequest setDatabaseId:database];
                [relatedRecordsRequest setUid:query];
                for (WokSearchService_editionDesc *edition in editions)
                    [relatedRecordsRequest addEditions:edition];
                [relatedRecordsRequest setTimeSpan:timeSpan];
                [relatedRecordsRequest setQueryLanguage:EN_QUERY_LANG];
                return relatedRecordsRequest;
            }
            case BDSKWOKUid:
            {
                WokSearchService_retrieveById *retrieveByIdRequest = [[WokSearchService_retrieveById alloc] init];
                [retrieveByIdRequest setDatabaseId:database];
                for (NSString *uid in uidsFromString(query))
                    [retrieveByIdRequest addUid:uid];
                [retrieveByIdRequest setQueryLanguage:EN_QUERY_LANG];
                return retrieveByIdRequest;
            }
        }
    }
}

- (BibItem *)newItemFromInfo:(NSDictionary *)pubInfo {
    NSMutableDictionary *pubFields = [pubInfo mutableCopy];
    NSArray *urls = nil;
    
    NSString *pubType = [pubFields objectForKey:BDSKPubTypeString];
    [pubFields removeObjectForKey:BDSKPubTypeString];
    
    NSString *uid = [pubFields objectForKey:WOK_UID_FIELDNAME];
    if (uid) {
        NSString *wokURL = [@"http://ws.isiknowledge.com/cps/openurl/service?url_ver=Z39.88-2004&rft_id=info:ut/" stringByAppendingString:uid];
        // insert the WOK URL into the normal file array if shouldn't be put elsewhere
        if (ISIURLFieldName)
            [pubFields setObject:wokURL forKey:ISIURLFieldName];
        urls = [[NSArray alloc] initWithObjects:wokURL, nil];
    }
    
    BibItem *pub = [[BibItem alloc] initWithType:pubType citeKey:nil pubFields:pubFields URLStrings:urls];
    
    return pub;
}

@end

#pragma mark -

static NSArray *uidsFromString(NSString *uidString) {
    NSMutableArray *uids = [NSMutableArray array];
    NSScanner *scanner = [NSScanner scannerWithString:uidString];
    NSString *uid;
    [scanner scanUpToCharactersFromSet:uidCharSet intoString:NULL];
    while ([scanner isAtEnd] == NO) {
        if ([scanner scanCharactersFromSet:uidCharSet intoString:&uid])
            [uids addObject:uid];
        [scanner scanUpToCharactersFromSet:uidCharSet intoString:NULL];
    }
    
    return uids;
}

static NSString *dateFromSearchTerm(NSString *searchTerm, BOOL begin, NSRange *rangePtr) {
    NSString *operator = begin ? @"begin:" : @"end:";
    NSScanner *scanner = [NSScanner scannerWithString:searchTerm];
    [scanner setCharactersToBeSkipped:nil];
    [scanner scanUpToString:operator intoString:NULL];
    if ([scanner isAtEnd])
        return nil;
    
    NSUInteger i = [scanner scanLocation];
    if (i > 0 && [[NSCharacterSet letterCharacterSet] characterIsMember:[searchTerm characterAtIndex:i - 1]])
        return nil;
    
    NSInteger year = -1, month = 0, day = 0;
    NSCharacterSet *digits = [NSCharacterSet decimalDigitCharacterSet];
    NSString *s = nil;
    
    [scanner scanString:operator intoString:NULL];
    
    // the date format is Y-M-D, Y-M, or Y, components can be empty
    year = [scanner scanCharactersFromSet:digits intoString:&s] ? [s integerValue] : -1;
    if ([scanner scanString:@"-" intoString:NULL]) {
        month = [scanner scanCharactersFromSet:digits intoString:&s] ? [s integerValue] : -1;
        if ([scanner scanString:@"-" intoString:NULL])
            day = [scanner scanCharactersFromSet:digits intoString:&s] ? [s integerValue] : -1;
    }
    
    if (year == -1 || month == -1 || day == -1) {
        // year, month, and/or day was empty, implied by the current date
        NSDateComponents *today = [[[NSCalendar alloc] initWithCalendarIdentifier:NSCalendarIdentifierGregorian] components:NSCalendarUnitYear | NSCalendarUnitMonth | NSCalendarUnitDay fromDate:[NSDate date]];
        if (year == -1)
            year = [today year];
        if (month == -1)
            month = [today month];
        if (day == -1)
            day = [today day];
    }
    // allow subcentury years
    if (year < 100)
        year += 2000;
    // complete dates using first (for begin:) or last (for end:) month or day
    if (month == 0)
        month = begin ? 1 : 12;
    if (day == 0)
        day = begin ? 1 : ((((month - 1) % 7) % 2) == 0) ? 31 : (month != 2) ? 30 : ((year % 4) == 0 && ((year % 100) != 0 || (year % 400) == 0)) ? 29 : 28;
    
    if (rangePtr)
        *rangePtr = NSMakeRange(i, [scanner scanLocation] - i);
    
    return [NSString stringWithFormat:@"%.4ld-%.2ld-%.2ld", (long)year, (long)month, (long)day];
}

#pragma mark -
#pragma mark Record Parsing

// convenience to avoid creating a local variable and checking it each time
static inline void addStringToDictionaryIfNotNil(NSString *value, NSString *key, NSMutableDictionary *dict)
{
    if (value) [dict setObject:[value stringByBackslashEscapingTeXSpecials] forKey:key];
}

// convenience method to add the stringValue for the nodes from an XPath query, either the first one or all joined by a string
static void addStringForXPathToDictionary(NSXMLNode *node, NSString *XPath, NSString *join, NSString *field, NSMutableDictionary *pubFields)
{
    NSArray *nodes = [node nodesForXPath:XPath error:NULL];
    if ([nodes count]) {
        NSString *stringValue = nil;
        if (join && [nodes count] > 1)
            stringValue = [[nodes valueForKey:@"stringValue"] componentsJoinedByString:join];
        else
            stringValue = [[nodes objectAtIndex:0] stringValue];
        addStringToDictionaryIfNotNil(stringValue, field, pubFields);
    }
}

static void addDateStringToDictionary(NSString *value, NSMutableDictionary *pubFields)
{
    // There are at least 3 variants of this, so it's not always possible to get something truly useful from it.
    // "AUG", "JUN 19", "MAR-APR"	
    NSUInteger idx = [value rangeOfCharacterFromSet:nonMonthCharSet].location;
    NSString *field = BDSKDateString;
    if (value && idx > 0) {
        if (idx != NSNotFound)
            value = [value substringToIndex:idx];
        if ([value rangeOfString:@"-"].location == NSNotFound)
            value = [[BDSKMacroResolver defaultMacroResolver] valueOfMacro:value] ?: [value capitalizedString];
        else
            value = [value capitalizedString];
        field = BDSKMonthString;
    }
    addStringToDictionaryIfNotNil(value, field, pubFields);
}

static void addAuthorNamesToDictionary(NSArray *names, NSMutableDictionary *pubFields)
{
    NSMutableString *namesString = nil;
    for (NSString *name in names) {
        if (namesString == nil)
            namesString = [NSMutableString string];
        else
            [namesString appendString:@" and "];
        [namesString appendString:name];
        // e.g. "Petersen, JK" should become "Peterson, J. K."
        NSRange range = [name rangeOfString:@", "];
        if (range.location != NSNotFound) {
            range = NSMakeRange(NSMaxRange(range), [name length] - NSMaxRange(range));
            // if there are lower case letters or periods, don't mess with it
            if (range.length > 0 && [name rangeOfCharacterFromSet:nonUpperCharSet options:0 range:range].location == NSNotFound) {
                NSUInteger idx = range.location + [namesString length] - [name length];
                while (YES) {
                    idx = NSMaxRange([namesString rangeOfComposedCharacterSequenceAtIndex:idx]);
                    if (idx < [namesString length]) {
                        [namesString insertString:@". " atIndex:idx];
                        idx += 2;
                    } else {
                        [namesString appendString:@"."];
                        break;
                    }
                }
            }
        }
    }
    addStringToDictionaryIfNotNil(namesString, BDSKAuthorString, pubFields);
}

#pragma mark -

@implementation NSObject (BDSKWOKSearchResults)

- (NSArray *)WOKRecords { return nil; }

@end

@implementation WokSearchService_fullRecordSearchResults (BDSKWOKSearchResults)

- (NSArray *)WOKRecords {
    NSXMLDocument *doc = [[NSXMLDocument alloc] initWithXMLString:[self records] options:0 error:NULL];
    return [doc nodesForXPath:@"/records/REC" error:NULL];
}

@end

@implementation WokSearchService_citedReferencesSearchResults (BDSKWOKSearchResults)

- (NSArray *)WOKRecords { return [self references]; }

@end

@implementation WokSearchLiteService_searchResults (BDSKWOKSearchResults)

- (NSArray *)WOKRecords { return [self records]; }

@end

@implementation NSObject (BDSKWOKRecord)

- (NSDictionary *)newWOKPublicationInfo {
    return [[NSDictionary alloc] initWithObjectsAndKeys:BDSKArticleString, BDSKPubTypeString, nil];
}

@end

@implementation NSXMLNode (BDSKWOKRecord)

- (NSDictionary *)newWOKPublicationInfo {
    // this is now a field/value set for a particular publication self
    NSMutableDictionary *pubFields = [NSMutableDictionary new];
   
    // default value for publication type
    NSString *isiPubType = nil;
	NSString *source = nil;
    NSString *source_abbrev = nil;

	/* get some major branches of XML nodes which are used several times */
	NSXMLNode *staticChild = [[self nodesForXPath:@"./static_data" error:NULL] firstObject];
	NSXMLNode *summaryChild = [[staticChild nodesForXPath:@"./summary" error:NULL] firstObject];
	NSXMLNode *dynamicChild = [[self nodesForXPath:@"./dynamic_data" error:NULL] firstObject];
	
	/* get WOK UID */
    addStringForXPathToDictionary(self, @"./UID", nil, WOK_UID_FIELDNAME, pubFields);
    
	/* get authors */
    NSArray *authorNames = [[summaryChild nodesForXPath:@"./names/name/full_name" error:NULL] valueForKey:@"stringValue"];
    addAuthorNamesToDictionary(authorNames, pubFields);
	
	/* get title, journal name etc */
    for (NSXMLNode *aChild in [summaryChild nodesForXPath:@"./titles/title" error:NULL]) {
		NSString *typeString = [[(NSXMLElement *)aChild attributeForName:@"type"] stringValue];
        if ([typeString isEqualToString:@"item"]) {
            addStringToDictionaryIfNotNil([aChild stringValue], BDSKTitleString, pubFields);
		} else if ([typeString isEqualToString:@"abbrev_iso"]) {
            addStringToDictionaryIfNotNil([aChild stringValue], BDSKJournalString, pubFields);
        } else if ([typeString isEqualToString:@"source"]) {
            source = useTitlecase ? [[aChild stringValue] titlecaseString] : [aChild stringValue];
		} else if ([typeString isEqualToString:@"source_abbrev"]) {
            source_abbrev = [aChild stringValue];
        }
    }
    if ([pubFields objectForKey:BDSKJournalString] == nil) {
        if (source_abbrev)
            addStringToDictionaryIfNotNil(source_abbrev, BDSKJournalString, pubFields);
        else if (source)
            addStringToDictionaryIfNotNil(source, BDSKJournalString, pubFields);
    }
	
	/* get publication year, volume, issue and month */
    NSXMLNode *child = [[summaryChild nodesForXPath:@"./pub_info" error:NULL] firstObject];
	if (child != nil) {
		addStringForXPathToDictionary(child, @"./@pubyear", nil, BDSKYearString, pubFields);
		addStringForXPathToDictionary(child, @"./@vol", nil, BDSKVolumeString, pubFields);
		addStringForXPathToDictionary(child, @"./@issue", nil, BDSKNumberString, pubFields);
		
		isiPubType = [[(NSXMLElement *)child attributeForName:@"pubtype"] stringValue];
//		NSLog(@"isiPubType:\n%@", isiPubType);
        
        addDateStringToDictionary([[(NSXMLElement *)child attributeForName:@"pubmonth"] stringValue], pubFields);
        
        /* get page numbers */
        child = [[child nodesForXPath:@"./page" error:NULL] firstObject];
        if (child != nil) {
            NSString *begin = [[(NSXMLElement *)child attributeForName:@"begin"] stringValue];
            NSString *end = [[(NSXMLElement *)child attributeForName:@"end"] stringValue];
            if (NO == [NSString isEmptyString:begin]) {
                if (NO == [NSString isEmptyString:end])
                    addStringToDictionaryIfNotNil([NSString stringWithFormat:@"%@--%@", begin, end], BDSKPagesString, pubFields);
                else
                    addStringToDictionaryIfNotNil(begin, BDSKPagesString, pubFields);
            }
            //else if (NO == [[child stringValue] isEqualToString:@"-"])
            //    addStringToDictionaryIfNotNil([child stringValue], BDSKPagesString, pubFields);			
        }
	}	

	
	/* get the document / publication type */
	/* needs some more testing for conferences etc. maybe we also need to get the conference name? */
    NSString *pubType = BDSKArticleString;
	child = [[summaryChild nodesForXPath:@"./doctypes/doctype" error:NULL] firstObject]; 	
    if (child != nil) {		
		NSString *docType = [child stringValue];			
//		NSLog(@"docType:\n%@", docType);
		/*
		I've seen "Meeting Abstract" and "Article" as common types.  However, "Geomorphology" and 
		"Estuarine Coastal and Shelf Science" articles are sometimes listed as "Proceedings Paper"
		which is clearly wrong.  Likewise, any journal with "Review" in the name is listed as a 
		"Review" type, when it should probably be a journal (e.g., "Earth Science Reviews").
		*/
		if ([docType isEqualToString:@"Journal Paper"] || [docType isEqualToString:@"Review"] || [docType isEqualToString:@"Book Review"]) {
			pubType = BDSKArticleString;
		} else if ([docType isEqualToString:@"Meeting Abstract"]) {
			pubType = BDSKInproceedingsString;
		} else if ([docType isEqualToString:@"Proceedings Paper"]) {
			pubType = BDSKInproceedingsString;
            addStringToDictionaryIfNotNil(source, BDSKBooktitleString, pubFields);
		} else if ([isiPubType isEqualToString:@"Journal"]) {
            pubType = BDSKArticleString;
        } else {
            // preserve the type if it's unclear
            pubType = [[docType stringByReplacingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet] withString:@"-"] entryType];
		}
    }
    
	[pubFields setObject:pubType forKey:BDSKPubTypeString];

	/* get publisher name and address */
	child = [[summaryChild nodesForXPath:@"./publishers/publisher" error:NULL] firstObject]; 	
    if (child != nil) {		
        addStringForXPathToDictionary(child, @"./names/name/full_name", nil, BDSKPublisherString, pubFields);
        addStringForXPathToDictionary(child, @"./address_spec/full_address", nil, BDSKAddressString, pubFields);
    }
    
    /* get abstract */
    addStringForXPathToDictionary(staticChild, @"./fullrecord_metadata/abstracts/abstract/abstract_text/p", @"\n\n", BDSKAbstractString, pubFields);
    
    /* get keywords */
    NSString *keywordSeparator = [[NSUserDefaults standardUserDefaults] stringForKey:BDSKDefaultGroupFieldSeparatorKey];
    addStringForXPathToDictionary(staticChild, @"./item/keywords_plus/keyword", keywordSeparator, BDSKKeywordsString, pubFields);						
    
    /* get identifiers (DOI, ISSN, ISBN) */
    for (NSXMLNode *aChild in [dynamicChild nodesForXPath:@"./cluster_related/identifiers/identifier" error:NULL]) {
        NSString *typeString = [[(NSXMLElement *)aChild attributeForName:@"type"] stringValue];
        if ([typeString isEqualToString:@"doi"]) {
            addStringForXPathToDictionary(aChild, @"./@value", nil, BDSKDoiString, pubFields);
        } else if ([typeString isEqualToString:@"issn"]) {
            addStringForXPathToDictionary(aChild, @"./@value", nil, @"Issn", pubFields);
        } else if ([typeString isEqualToString:@"isbn"]) {
            addStringForXPathToDictionary(aChild, @"./@value", nil, @"Isbn", pubFields);
        } else if ([typeString isEqualToString:@"art_no"] && [pubFields objectForKey:BDSKNumberString] == nil) {
            NSString *artnum = [[[(NSXMLElement *)aChild attributeForName:@"value"] stringValue] stringByRemovingPrefix:@"ARTN "];
            addStringToDictionaryIfNotNil(artnum, BDSKNumberString, pubFields);
        }
    }
    
    /* get times-cited */
    addStringForXPathToDictionary(dynamicChild, @"./citation_related/tc_list/silo_tc/@local_count", nil, @"Times-Cited", pubFields);
	
    if (addXMLStringToAnnote)
        [pubFields setValue:[self XMLString] forKey:BDSKAnnoteString];
    
    return pubFields;
}

@end

@implementation WokSearchService_citedReference (BDSKWOKRecord)

- (NSDictionary *)newWOKPublicationInfo {
    NSMutableDictionary *pubFields = [NSMutableDictionary new];
    
    [pubFields setObject:BDSKArticleString forKey:BDSKPubTypeString];
    
    addStringToDictionaryIfNotNil([self uid], WOK_UID_FIELDNAME, pubFields);
    
    addAuthorNamesToDictionary([NSArray arrayWithObjects:[self citedAuthor], nil], pubFields);
    
    addStringToDictionaryIfNotNil((useTitlecase ? [[self citedWork] titlecaseString] : [self citedWork]), BDSKJournalString, pubFields);

    addStringToDictionaryIfNotNil([self citedTitle], BDSKTitleString, pubFields);
    addStringToDictionaryIfNotNil([self page], BDSKPagesString, pubFields);
    addStringToDictionaryIfNotNil([self timesCited], @"Times-Cited", pubFields);
    addStringToDictionaryIfNotNil([self volume], BDSKVolumeString, pubFields);
    addStringToDictionaryIfNotNil([self year], BDSKYearString, pubFields);
    
    return pubFields;
}

@end

@implementation WokSearchLiteService_liteRecord (BDSKWOKRecord)

- (NSDictionary *)newWOKPublicationInfo {

    NSMutableDictionary *pubFields = [NSMutableDictionary new];
    
    [pubFields setObject:BDSKArticleString forKey:BDSKPubTypeString];

    addStringToDictionaryIfNotNil([self uid], WOK_UID_FIELDNAME, pubFields);
    
    for (WokSearchLiteService_labelValuesPair *pair in [self authors]) {
        if ([[pair label] isEqualToString:@"Authors"])
            addAuthorNamesToDictionary([pair value], pubFields);
    }
    
    for (WokSearchLiteService_labelValuesPair *pair in [self title]) {
        if ([[pair label] isEqualToString:@"Title"])
            addStringToDictionaryIfNotNil([[pair value] firstObject], BDSKTitleString, pubFields);
        else if ([[pair label] isEqualToString:@"Issue"])
            addStringToDictionaryIfNotNil([[pair value] firstObject], BDSKNumberString, pubFields);
    }
    
    for (WokSearchLiteService_labelValuesPair *pair in [self source]) {
        if ([[pair label] isEqualToString:@"Pages"])
            addStringToDictionaryIfNotNil([[pair value] firstObject], BDSKPagesString, pubFields);
        else if ([[pair label] isEqualToString:@"Published.BiblioDate"])
            addDateStringToDictionary([[pair value] firstObject], pubFields);
        else if ([[pair label] isEqualToString:@"Published.BiblioYear"])
            addStringToDictionaryIfNotNil([[pair value] firstObject], BDSKYearString, pubFields);
        else if ([[pair label] isEqualToString:@"SourceTitle"])
            addStringToDictionaryIfNotNil(useTitlecase ? [[[pair value] firstObject] titlecaseString] : [[pair value] firstObject], BDSKJournalString, pubFields);
        else if ([[pair label] isEqualToString:@"Volume"])
            addStringToDictionaryIfNotNil([[pair value] firstObject], BDSKVolumeString, pubFields);
    }

    NSString *keywordSeparator = [[NSUserDefaults standardUserDefaults] stringForKey:BDSKDefaultGroupFieldSeparatorKey];
    for (WokSearchLiteService_labelValuesPair *pair in [self keywords]) {
        if ([[pair label] isEqualToString:@"Keywords"])
            addStringToDictionaryIfNotNil([[pair value] componentsJoinedByString:keywordSeparator], BDSKKeywordsString, pubFields);
    }
    
    for (WokSearchLiteService_labelValuesPair *pair in [self other]) {
        if ([[pair label] isEqualToString:@"Identifier.Doi"])
            addStringToDictionaryIfNotNil([[pair value] firstObject], BDSKDoiString, pubFields);
        else if ([[pair label] isEqualToString:@"Identifier.Issn"])
            addStringToDictionaryIfNotNil([[pair value] firstObject], @"Issn", pubFields);
        else if ([[pair label] isEqualToString:@"Identifier.Isbn"])
            addStringToDictionaryIfNotNil([[pair value] firstObject], @"Isbn", pubFields);
		else if ([[pair label] isEqualToString:@"Identifier.Article_no"] && [pubFields objectForKey:BDSKNumberString] == nil)
            addStringToDictionaryIfNotNil([[[pair value] firstObject] stringByRemovingPrefix:@"ARTN "], BDSKNumberString, pubFields);
    }
    
    return pubFields;
}

@end
