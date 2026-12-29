//
//  BDSKZoomGroupServer.m
//  Bibdesk
//
//  Created by Adam Maxwell on 12/26/06.
/*
 This software is Copyright (c) 2006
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

#import "BDSKZoomGroupServer.h"
#import "BDSKSearchGroup.h"
#import "BDSKStringParser.h"
#import "BDSKServerInfo.h"
#import "BibItem.h"
#import "BDSKStringConstants.h"
#import "NSString_BDSKExtensions.h"
#import "CFString_BDSKExtensions.h"
#import <SystemConfiguration/SystemConfiguration.h>
#import "BDSKReadWriteLock.h"

#define MAX_RESULTS 100

#define USMARC_STRING   @"US MARC"
#define UNIMARC_STRING  @"UNIMARC"
#define OPAC_STRING     @"OPAC"
#define MARCXML_STRING  @"MARC XML"
#define DCXML_STRING    @"DC XML"
#define MODS_STRING     @"MODS"

@interface BDSKZoomGroupServer ()

@property (nonatomic, copy) NSString *errorMessage;

- (void)downloadWithSearchTerm:(NSString *)searchTerm;
- (void)terminateConnection;

@end

@implementation BDSKZoomGroupServer

@dynamic errorMessage;

+ (void)initialize
{
    BDSKINITIALIZE;
    [ZOOMRecord setFallbackEncoding:NSISOLatin1StringEncoding];
}

+ (BOOL)accessInstanceVariablesDirectly { return NO; }

+ (NSArray *)supportedRecordSyntaxes {
    return @[USMARC_STRING, UNIMARC_STRING, OPAC_STRING, MARCXML_STRING, DCXML_STRING, MODS_STRING];
}

+ (ZOOMSyntaxType)zoomRecordSyntaxForRecordSyntaxString:(NSString *)syntax{
    if ([syntax isCaseInsensitiveEqual:USMARC_STRING] || [syntax isCaseInsensitiveEqual:@"USMARC"])
        return USMARC;
    else if ([syntax isCaseInsensitiveEqual:UNIMARC_STRING])
        return UNIMARC;
    else if ([syntax isCaseInsensitiveEqual:OPAC_STRING])
        return OPAC;
    else if ([syntax isCaseInsensitiveEqual:MARCXML_STRING] || [syntax isCaseInsensitiveEqual:@"MARCXML"] || [syntax isCaseInsensitiveEqual:DCXML_STRING] || [syntax isCaseInsensitiveEqual:@"DCXML"] || [syntax isCaseInsensitiveEqual:@"DC"] || [syntax isCaseInsensitiveEqual:MODS_STRING])
        return XML;
    else
        return UNKNOWN;
}

- (instancetype)initWithGroup:(id<BDSKSearchGroup>)aGroup serverInfo:(BDSKServerInfo *)info;
{    
    self = [super init];
    if (self) {
        group = aGroup;
        serverInfo = [info copy];
        flags.failedDownload = NO;
        flags.isRetrieving = NO;
        flags.needsReset = YES;
        availableResults = 0;
        fetchedResults = 0;
        errorMessage = nil;
        infoLock = [[BDSKReadWriteLock alloc] init];
        [self start];
    }
    return self;
}

#pragma mark BDSKSearchGroupServer protocol

// these are called on the main thread

- (NSString *)type { return BDSKSearchGroupZoom; }

- (void)reset
{
    if ([self isRetrieving]) {
        [self performSelectorOnLocalThread:@selector(terminateConnection) withObject:nil];
        atomic_store(&flags.isRetrieving, NO);
    }
    atomic_store(&availableResults, 0);
    atomic_store(&fetchedResults, 0);
}

- (void)terminate
{
    [self stop];
    atomic_store(&flags.isRetrieving, NO);
}

- (void)retrieveWithSearchTerm:(NSString *)aSearchTerm
{
    atomic_store(&flags.failedDownload, NO);
    
    atomic_store(&flags.isRetrieving, YES);
    [self performSelectorOnLocalThread:@selector(downloadWithSearchTerm:) withObject:aSearchTerm];
}

- (void)setServerInfo:(BDSKServerInfo *)info;
{
    [infoLock lockForWriting];
    if (serverInfo != info) {
        serverInfo = [info copy];
    }
    [infoLock unlock];
    atomic_store(&flags.needsReset, YES);
}

- (BDSKServerInfo *)serverInfo;
{
    [infoLock lockForReading];
    BDSKServerInfo *info = serverInfo;
    [infoLock unlock];
    return info;
}

- (NSInteger)numberOfAvailableResults;
{
    return atomic_load(&availableResults);
}

- (NSInteger)numberOfFetchedResults;
{
    return atomic_load(&fetchedResults);
}

- (BOOL)failedDownload { return YES == atomic_load(&flags.failedDownload); }

- (BOOL)isRetrieving { return YES == atomic_load(&flags.isRetrieving); }

- (NSString *)errorMessage {
    NSString *msg;
    @synchronized(self) {
        msg = [errorMessage copy];
    }
    return msg;
}

- (void)setErrorMessage:(NSString *)newErrorMessage {
    @synchronized(self) {
        if (errorMessage != newErrorMessage) {
            errorMessage = [newErrorMessage copy];
        }
    }
}

- (NSFormatter *)searchStringFormatter { return [[ZOOMCCLQueryFormatter alloc] initWithConfigString:[[self serverInfo] queryConfig]]; }

#pragma mark Main thread 

- (BDSKStringType)stringTypeForRecordString:(NSString *)string
{
    NSString *recordSyntax = [serverInfo recordSyntax];
    BDSKStringType stringType = BDSKStringTypeUnknown;
    if([recordSyntax isCaseInsensitiveEqual:USMARC_STRING] || [recordSyntax isCaseInsensitiveEqual:@"USMARC"] || [recordSyntax isCaseInsensitiveEqual:UNIMARC_STRING] || [recordSyntax isCaseInsensitiveEqual:OPAC_STRING]) {
        stringType = BDSKStringTypeMARC;
    } else if([recordSyntax isCaseInsensitiveEqual:MARCXML_STRING] || [recordSyntax isCaseInsensitiveEqual:@"MARCXML"]) {
        stringType = BDSKStringTypeMARC;
        if ([BDSKStringParser canParseString:string ofType:stringType] == NO)
            stringType = BDSKStringTypeDublinCore;
    } else if([recordSyntax isCaseInsensitiveEqual:DCXML_STRING] || [recordSyntax isCaseInsensitiveEqual:@"DCXML"] || [recordSyntax isCaseInsensitiveEqual:@"DC"]) {
        stringType = BDSKStringTypeDublinCore;
        if ([BDSKStringParser canParseString:string ofType:stringType] == NO)
            stringType = BDSKStringTypeMARC;
    } else if([recordSyntax isCaseInsensitiveEqual:MODS_STRING]) {
        stringType = BDSKStringTypeMODS;
    }
    if (NO == [BDSKStringParser canParseString:string ofType:stringType])
        stringType = [string contentStringType];
    return stringType;
}

- (void)addPublicationsFromResults:(NSArray *)results;
{
    BDSKASSERT([NSThread isMainThread]);
    
    NSMutableArray *pubs = nil;
    if (results) {
        pubs = [NSMutableArray array];
        for (NSDictionary *result in results) {
            NSString *record = [result objectForKey:@"rawString"];
            BDSKStringType stringType = [self stringTypeForRecordString:record];
            BibItem *anItem = [[BDSKStringParser itemsFromString:record ofType:stringType error:NULL] lastObject];
            if (anItem == nil) {
                record = [result objectForKey:@"renderedString"];
                anItem = [[BibItem alloc] initWithType:BDSKBookString
                                               citeKey:nil
                                             pubFields:[NSDictionary dictionaryWithObjectsAndKeys:record, BDSKAnnoteString, nil]];
            }
            [pubs addObject:anItem];
        }
    }
    
    // set this flag before adding pubs, or the client will think we're still retrieving (and spinners don't stop)
    atomic_store(&flags.isRetrieving, NO);

    // this will create the array if it doesn't exist
    [group addPublications:pubs];
}

#pragma mark Server thread 

- (void)resetConnectionWithInfo:(BDSKServerInfo *)info;
{
    BDSKASSERT([info host] != nil);
    
    connection = nil;
    if ([info host] != nil) {
        connection = [[ZOOMConnection alloc] initWithHost:[info host] port:[[info port] integerValue] database:[info database]];
        NSString *user = nil;
        NSString *password = nil;
        if ([serverInfo getUsername:&user password:&password]) {
            [connection setPassword:password];
            [connection setUsername:user];
        }
        ZOOMSyntaxType syntax = [[self class] zoomRecordSyntaxForRecordSyntaxString:[info recordSyntax]];
        if(syntax != UNKNOWN)
            [connection setPreferredRecordSyntax:syntax];    

        [connection setResultEncodingToIANACharSetName:[info resultEncoding]];
        
        NSSet *specialKeys = [NSSet setWithObjects:@"password", @"username", @"recordSyntax", @"resultEncoding", @"removeDiacritics", @"queryConfig", nil];
        
        [[info options] enumerateKeysAndObjectsUsingBlock:^(NSString *key, NSString *value, BOOL *stop){
            if ([specialKeys containsObject:key] == NO)
                [connection setOption:value forKey:key];
        }];
        
        atomic_store(&flags.needsReset, NO);
    }
    
    atomic_store(&availableResults, 0);
    atomic_store(&fetchedResults, 0);
} 

- (void)terminateConnection;
{
    connection = nil;
    atomic_store(&flags.needsReset, YES);
    atomic_store(&flags.isRetrieving, NO);
} 

- (void)downloadWithSearchTerm:(NSString *)searchTerm;
{
    NSMutableArray *results = nil;
    
    if (NO == [NSString isEmptyString:searchTerm]){
        
        BDSKServerInfo *info = [self serverInfo];
        
        // only reset the connection when we're actually going to use it, since a mixed host/database/port won't work
        if (atomic_load(&flags.needsReset) || connection == nil)
            [self resetConnectionWithInfo:info];
        
        if ([info removeDiacritics]) {
            NSMutableString *mutableCopy = [searchTerm mutableCopy];
            CFStringNormalize((__bridge CFMutableStringRef)mutableCopy, kCFStringNormalizationFormD);
            BDDeleteCharactersInCharacterSet((__bridge CFMutableStringRef)mutableCopy, CFCharacterSetGetPredefined(kCFCharacterSetNonBase));
            searchTerm = mutableCopy;
        }
        
        BOOL isOPAC = [[info recordSyntax] isCaseInsensitiveEqual:OPAC_STRING];
        
        // the resultSet is cached for each searchTerm, so we have no overhead calling it for retrieving more results
        ZOOMQuery *query = [ZOOMQuery queryWithCCLString:searchTerm config:[info queryConfig]];
        
        ZOOMResultSet *resultSet = query ? [connection resultsForQuery:query] : nil;
        
        if (nil == resultSet) {
            atomic_store(&flags.failedDownload, YES);
            [self setErrorMessage:NSLocalizedString(@"Could not retrieve results", @"")];
        }
        
        NSInteger newAvailableResults = [resultSet countOfRecords];
        atomic_store(&availableResults, newAvailableResults);
        
        NSInteger numResults = MIN([self numberOfAvailableResults] - [self numberOfFetchedResults], MAX_RESULTS);
        //NSAssert(numResults >= 0, @"number of results to get must be non-negative");
        
        if(numResults > 0){
            NSArray *records = [resultSet recordsInRange:NSMakeRange([self numberOfFetchedResults], numResults)];
            
            atomic_fetch_add(&fetchedResults, numResults);
            
            results = [NSMutableArray array];
            for (id result in records) {
                NSString *rawString = isOPAC ? [result opacString] : [result rawString];
                NSString *renderedString = [result renderedString];
                NSDictionary *resultDict = [[NSDictionary alloc] initWithObjectsAndKeys:rawString, @"rawString", renderedString, @"renderedString", nil];
                [results addObject:resultDict];
            }
        }
        
    } else if (atomic_load(&flags.needsReset)) {
        connection = nil;
    }
    
    dispatch_sync(dispatch_get_main_queue(), ^{
        [self addPublicationsFromResults:results];
    });
}

- (void)didFinish{
    [self terminateConnection];
}

@end
