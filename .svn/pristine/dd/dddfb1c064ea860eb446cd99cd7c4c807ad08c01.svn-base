//
//  BDSKPersistentSearch.m
//  Bibdesk
//
//  Created by Adam Maxwell on 03/17/06.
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

#import "BDSKPersistentSearch.h"
#import "BDSKStringConstants.h"
#import "NSFileManager_BDSKExtensions.h"

static id sharedSearch = nil;
static void *nullQueryMarker = @"Null MDQuery Marker"; /* any CFTypeRef would work here */

// this was copied verbatim from a Finder saved search for all items of kind document modified in the last week
static NSString * const recentDownloadsQuery = @"(kMDItemContentTypeTree = 'public.content') && (kMDItemFSContentChangeDate >= $time.today(-7)) && (kMDItemContentType != com.apple.mail.emlx) && (kMDItemContentType != public.vcard)";

static char BDSKPersistentSearchDefaultsObservationContext;

@implementation BDSKPersistentSearch

+ (BDSKPersistentSearch *)sharedSearch;
{
    if(sharedSearch == nil)
        sharedSearch = [[BDSKPersistentSearch alloc] init];
    return sharedSearch;
}

- (instancetype)init
{    
    if(self = [super init]) {
        queries = CFDictionaryCreateMutable(CFAllocatorGetDefault(), 0, &kCFTypeDictionaryKeyCallBacks, &kCFTypeDictionaryValueCallBacks);
        [[NSUserDefaults standardUserDefaults]
            addObserver:self
             forKeyPath:BDSKDownloadsDirectoryKey
                options:0
                context:&BDSKPersistentSearchDefaultsObservationContext];
    }
    return self;
}

- (void)dealloc
{
    @try {
        [[NSUserDefaults standardUserDefaults]
            removeObserver:self
                forKeyPath:BDSKDownloadsDirectoryKey
                   context:&BDSKPersistentSearchDefaultsObservationContext];
    }
    @catch (id e) {}
    if (queries) CFRelease(queries);
    queries = NULL;
}

- (BOOL)hasQuery:(NSString *)queryString;
{ 
    NSParameterAssert(queryString != nil);
    return CFDictionaryContainsKey(queries, (__bridge CFStringRef)queryString);
}

- (BOOL)addQuery:(NSString *)queryString scopes:(NSArray *)searchScopes;
{
    NSParameterAssert(queryString != nil);
    BOOL success = YES;
    MDQueryRef mdQuery = NULL;
    
    if (CFDictionaryGetValueIfPresent(queries, (__bridge CFStringRef)queryString, (const void **)&mdQuery)) {
        
        // already present in the dictionary, so just modify the scope
        if (CFEqual(nullQueryMarker, mdQuery) == FALSE)
            MDQuerySetSearchScope(mdQuery, (__bridge CFArrayRef)searchScopes, 0);

    } else {
    
        mdQuery = MDQueryCreate(CFAllocatorGetDefault(), (__bridge CFStringRef)queryString, NULL, NULL);
    
        // mdQuery is NULL on failure
        if(mdQuery != NULL){
            MDQuerySetSearchScope(mdQuery, (__bridge CFArrayRef)searchScopes, 0);
        
            // create and execute an asynchronous query that will watch the file system for us
            // we currently ignore notifications; callers just take what they can get from resultsForQuery:attribute:
            if(MDQueryExecute(mdQuery, kMDQueryWantsUpdates))
                CFDictionaryAddValue(queries, (const void *)queryString, mdQuery);
            else
                success = NO;
            
            CFRelease(mdQuery);
        } else {
            success = NO;
            // add the bogus query, so we don't keep trying; a user reported beachballs when creating the query with a bad spotlight cache, so we'll just log a message and leave out this functionality
            CFDictionaryAddValue(queries, (__bridge CFStringRef)queryString, nullQueryMarker);
#ifdef DEBUG
            // warning for developers, in case of using an incorrect query string
            NSAlert *alert = [[NSAlert alloc] init];
            [alert setMessageText:[NSString stringWithFormat:@"Sorry, %@, I'm afraid I can't do that", NSUserName()]];
            [alert setInformativeText:[NSString stringWithFormat:@"Either the query \"%@\" was not valid, or your Spotlight cache requires repair.", queryString]];
            [alert runModal];
#else
            // log message for users,
            NSLog(@"Unable to execute Spotlight query \"%@\" with search scopes %@", queryString, searchScopes);
#endif
        }
    }
    
    return success;
}

- (NSArray *)resultsForQuery:(NSString *)queryString attribute:(NSString *)attribute;
{
    MDQueryRef mdQuery = (MDQueryRef)CFDictionaryGetValue(queries, (__bridge CFStringRef)queryString);
    NSMutableArray *results = nil;
    
    if(mdQuery != NULL && CFEqual(nullQueryMarker, mdQuery) == FALSE){
        
        // supposed to disable updates before iterating results
        MDQueryDisableUpdates(mdQuery);
        CFIndex idx = MDQueryGetResultCount(mdQuery);
        results = [NSMutableArray arrayWithCapacity:idx];

        MDItemRef mdItem;
        CFTypeRef value;
        
        while(idx--){
            mdItem = (MDItemRef)MDQueryGetResultAtIndex(mdQuery, idx);
            value = MDItemCopyAttribute(mdItem, (__bridge CFStringRef)attribute);
            if(value){
                [results addObject:(__bridge id)value];
                CFRelease(value);
            }
        }
        MDQueryEnableUpdates(mdQuery);
    }
    
    return results;
}

+ (NSString *)recentDownloadsQuery {
    return recentDownloadsQuery;
}

- (BOOL)addRecentDownloadsQuery {
    // limit the scope to the default downloads directory and our downloads directory
    NSURL *downloadURL = [[NSFileManager defaultManager] downloadFolderURL];
    NSString *downloadsDirectory = [[[NSUserDefaults standardUserDefaults] stringForKey:BDSKDownloadsDirectoryKey] stringByExpandingTildeInPath];
    NSMutableArray *downloadURLs = [NSMutableArray arrayWithObjects:downloadURL, nil];
    if (downloadsDirectory) {
        NSURL *downloadsURL = [NSURL fileURLWithPath:downloadsDirectory isDirectory:YES];
        if ([downloadsURL isEqual:downloadURL] == NO)
            [downloadURLs addObject:downloadsURL];
    }
    if ([downloadURLs count])
        return [self addQuery:recentDownloadsQuery scopes:downloadURLs];
    else
        return NO;
}

- (void)observeValueForKeyPath:(NSString *)keyPath ofObject:(id)object change:(NSDictionary<NSKeyValueChangeKey,id> *)change context:(void *)context {
    if (context == &BDSKPersistentSearchDefaultsObservationContext) {
        if ([self hasQuery:[BDSKPersistentSearch recentDownloadsQuery]])
            [self addRecentDownloadsQuery];
    } else {
        [super observeValueForKeyPath:keyPath ofObject:object change:change context:context];
    }
}

@end
