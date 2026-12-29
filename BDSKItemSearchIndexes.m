//
//  BDSKItemSearchIndexes.m
//  Bibdesk
//
//  Created by Adam Maxwell on 04/06/07.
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

#import "BDSKItemSearchIndexes.h"
#import "BibAuthor.h"
#import "BibItem.h"
#import "BDSKStringConstants.h"

static CFStringRef searchIndexCopyDescription(const void *value)
{
    CFStringRef cfDesc = CFCopyDescription(value);
    CFStringRef desc = CFBridgingRetain([[NSString alloc] initWithFormat:@"%@: type %ld, %ld documents", cfDesc, (long)SKIndexGetIndexType((SKIndexRef)value), (long)SKIndexGetDocumentCount((SKIndexRef)value)]);
    CFRelease(cfDesc);
    return desc;
}

@implementation BDSKItemSearchIndexes

- (instancetype)init {
    self = [super init];
    if (self) {
        
        // Note: SKIndexClose() is supposed to dispose of indexes, which was the original reason for using these custom callbacks.  However, it leaks on both Tiger and Leopard unless you're using GC on Leopard.  For non-GC apps, we need to use CFRelease() on Leopard, according to the response to my bug report on the leaks.  This is still not documented, though.
        CFDictionaryValueCallBacks dcb = kCFTypeDictionaryValueCallBacks;
        dcb.copyDescription = searchIndexCopyDescription;
        searchIndexes = CFDictionaryCreateMutable(NULL, 0, &kCFCopyStringDictionaryKeyCallBacks, &dcb);        
        
        // pointer equality set
        CFSetCallBacks scb = kCFTypeSetCallBacks;
        scb.copyDescription = searchIndexCopyDescription;
        scb.equal = NULL;
        scb.hash = NULL;
        indexesToFlush = CFSetCreateMutable(NULL, 0, &scb);
        
        // file content and Skim notes are also indexed, but they handled by a separate object (BDSKFileSearchIndex, BDSKNotesSearchIndex), since it's threaded
        indexedFields = [[NSMutableSet alloc] init];
        
        [self resetIndexedFieldsWithPublications:nil];
    }
    return self;
}

- (void)dealloc {
    if (searchIndexes) CFRelease(searchIndexes);
    searchIndexes = NULL;
    if (indexesToFlush) CFRelease(indexesToFlush);
    indexesToFlush = NULL;
}

static void addIndexToSet(const void *key, const void *value, void *context) {
    CFSetAddValue((CFMutableSetRef)context, (SKIndexRef)value);
}

// Index flushing is fairly expensive, especially with thousands of pubs added; here we just mark all indexes as dirty (which is negligible) and flush each index when requested.
- (void)scheduleIndexFlush {
    CFSetRemoveAllValues(indexesToFlush);
    CFDictionaryApplyFunction(searchIndexes, addIndexToSet, indexesToFlush);    
}

- (void)addPublications:(NSArray *)pubs forFields:(NSSet *)fields {
    for (BibItem *pub in pubs) {
        SKDocumentRef doc = SKDocumentCreateWithURL((__bridge CFURLRef)[pub identifierURL]);
        if (doc) {
            
            for (NSString *field in fields) {
                NSString *searchText = [pub searchStringForField:field];
                SKIndexRef skIndex = (SKIndexRef)CFDictionaryGetValue(searchIndexes, (__bridge void *)field);
                if (searchText && skIndex)
                    SKIndexAddDocumentWithText(skIndex, doc, (__bridge CFStringRef)searchText, TRUE);
            }
            
            CFRelease(doc);
        }
        
    }
}

- (void)addPublications:(NSArray *)pubs {
    [self addPublications:pubs forFields:indexedFields];
    [self scheduleIndexFlush];
}

static void removeFromIndex(const void *key, const void *value, void *context) {
    SKDocumentRef doc = (SKDocumentRef)context;
    SKIndexRemoveDocument((SKIndexRef)value, doc);
}

- (void)removePublications:(NSArray *)pubs {
    for (BibItem *pub in pubs) {
        SKDocumentRef doc = SKDocumentCreateWithURL((__bridge CFURLRef)[pub identifierURL]);
        if (doc) {
            CFDictionaryApplyFunction(searchIndexes, removeFromIndex, (void *)doc);
            CFRelease(doc);
        }
    }
    [self scheduleIndexFlush];
}

- (void)reset {
    CFDictionaryRemoveAllValues(searchIndexes);
    CFSetRemoveAllValues(indexesToFlush);
    
    CFMutableDataRef indexData;
    SKIndexRef skIndex;
    
    // Search Kit defaults to indexing the first 2000 terms.  This is almost never what we want for BibItem searching, so set it to be unlimited (zero, of course).
    NSDictionary *options = @{(__bridge id)kSKMaximumTerms:@0, (__bridge id)kSKProximityIndexing:@1};
    for (NSString *fieldName in indexedFields) {
        indexData = CFDataCreateMutable(NULL, 0);
        skIndex = SKIndexCreateWithMutableData(indexData, (__bridge CFStringRef)fieldName, kSKIndexInverted, (__bridge CFDictionaryRef)options);
        CFDictionaryAddValue(searchIndexes, (__bridge CFStringRef)fieldName, skIndex);
        CFRelease(indexData);
        CFRelease(skIndex);
    }
    [self scheduleIndexFlush];
}

- (void)resetIndexedFieldsWithPublications:(NSArray *)pubs {
    NSMutableSet *addedFields = [[NSMutableSet alloc] initWithArray:[[NSUserDefaults standardUserDefaults] stringArrayForKey:BDSKQuickSearchFieldsKey]];
    [addedFields removeObject:BDSKSkimNotesString];
    [addedFields removeObject:BDSKFileContentSearchString];
    NSMutableSet *removedFields = [indexedFields mutableCopy];
    [removedFields minusSet:addedFields];
    [addedFields minusSet:indexedFields];
    
    if ([removedFields count]) {
        [indexedFields minusSet:removedFields];
        
        for (NSString *field in removedFields) {
            SKIndexRef anIndex = (SKIndexRef)CFDictionaryGetValue(searchIndexes, (__bridge CFStringRef)field);
            if (anIndex == NULL) continue;
            CFSetRemoveValue(indexesToFlush, anIndex);
            CFDictionaryRemoveValue(searchIndexes, (__bridge CFStringRef)field);
        }
    }
    
    if ([addedFields count]) {
        [indexedFields unionSet:addedFields];
        
        NSDictionary *options = @{(__bridge id)kSKMaximumTerms:@0, (__bridge id)kSKProximityIndexing:@1};
        CFMutableDataRef indexData;
        SKIndexRef skIndex;
        for (NSString *field in addedFields) {
            if (CFDictionaryContainsKey(searchIndexes, (__bridge CFStringRef)field)) continue;
            indexData = CFDataCreateMutable(NULL, 0);
            skIndex = SKIndexCreateWithMutableData(indexData, (__bridge CFStringRef)field, kSKIndexInverted, (__bridge CFDictionaryRef)options);
            CFDictionaryAddValue(searchIndexes, (__bridge CFStringRef)field, skIndex);
            CFSetAddValue(indexesToFlush, skIndex);
            CFRelease(skIndex);
            CFRelease(indexData);
        }
        
        [self addPublications:pubs forFields:addedFields];
    }
}

- (SKIndexRef)indexForField:(NSString *)field {
    NSParameterAssert(nil != field);
    SKIndexRef anIndex = (SKIndexRef)CFDictionaryGetValue(searchIndexes, (__bridge CFStringRef)field);
    if (anIndex)
        CFRetain(anIndex);
    if (CFSetContainsValue(indexesToFlush, anIndex)) {
        SKIndexFlush(anIndex);
        CFSetRemoveValue(indexesToFlush, anIndex);
    }
    return anIndex;
}

@end
