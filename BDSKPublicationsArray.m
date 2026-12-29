//
//  BDSKPublicationsArray.m
//  Bibdesk
//
//  Created by Christiaan Hofman on 10/25/06.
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

#import "BDSKPublicationsArray.h"
#import "BibItem.h"
#import "BibAuthor.h"
#import "NSString_BDSKExtensions.h"
#import "BDSKItemSearchIndexes.h"
#import "BDSKStringConstants.h"
#import "NSPointerFunctions_BDSKExtensions.h"

static char BDSKPublicationArrayDefaultsObservationContext;


@interface BDSKPublicationsArray ()
- (instancetype)initTemporaryWithArray:(NSArray *)anArray itemsForCiteKey:(NSMapTable *)citeKeyMapTable itemsForCrossrefs:(NSMapTable *)crossrefMapTable NS_DESIGNATED_INITIALIZER;
- (void)addItem:(BibItem *)item forCiteKey:(NSString *)key;
- (void)removeItem:(BibItem *)item forCiteKey:(NSString *)key;
- (void)addItem:(BibItem *)item forCrossref:(NSString *)key;
- (void)removeItem:(BibItem *)item forCrossref:(NSString *)key;
- (void)addItem:(BibItem *)item;
- (void)addItems:(NSArray *)items;
- (void)removeItem:(BibItem *)item;
- (void)removeItems:(NSArray *)items;
- (void)updateFileOrderFromIndex:(NSUInteger)idx;
@end


@implementation BDSKPublicationsArray

#pragma mark Init, dealloc overrides

- (instancetype)init;
{
    return [self initWithArray:nil];
}

// don't use, just implement to avoid compiler warning
- (instancetype)initWithCapacity:(NSUInteger)numItems;
{
    return [self initWithArray:nil];
}

// don't use, just implement to avoid compiler warning
- (instancetype)initWithCoder:(NSCoder *)aDecoder;
{
    return [self initWithArray:nil];
}

// custom initializers should be explicitly defined in concrete subclasses to be supported, we should not rely on inheritance
- (instancetype)initWithArray:(NSArray *)anArray;
{
    self = [super init];
    if (self) {
        publications = [[NSMutableArray alloc] initWithArray:anArray];
        itemsForIdentifierURLs = [[NSMutableDictionary alloc] init];
        NSPointerFunctions *keyPointerFunctions = [NSPointerFunctions caseInsensitiveStringPointerFunctions];
        NSPointerFunctions *valuePointerFunctions = [NSPointerFunctions strongObjectPointerFunctions];
        itemsForCiteKeys = [[NSMapTable alloc] initWithKeyPointerFunctions:keyPointerFunctions valuePointerFunctions:valuePointerFunctions capacity:0];
        itemsForCrossrefs = anArray ? nil : [[NSMapTable alloc] initWithKeyPointerFunctions:keyPointerFunctions valuePointerFunctions:valuePointerFunctions capacity:0];
        searchIndexes = [[BDSKItemSearchIndexes alloc] init];
        if ([anArray count]) {
            [self addItems:publications];
            [self updateFileOrderFromIndex:0];
        }
        [[NSUserDefaults standardUserDefaults]
            addObserver:self
             forKeyPath:BDSKQuickSearchFieldsKey
                options:0
                context:&BDSKPublicationArrayDefaultsObservationContext];
    }
    return self;
}

- (instancetype)initTemporaryWithArray:(NSArray *)anArray itemsForCiteKey:(NSMapTable *)citeKeyMapTable itemsForCrossrefs:(NSMapTable *)crossrefMapTable
{
    self = [super init];
    if (self) {
        publications = [[NSMutableArray alloc] initWithArray:anArray];
        itemsForIdentifierURLs = nil;
        itemsForCiteKeys = [[NSMapTable alloc] initWithKeyPointerFunctions:[citeKeyMapTable keyPointerFunctions] valuePointerFunctions:[citeKeyMapTable valuePointerFunctions] capacity:0];
        itemsForCrossrefs = crossrefMapTable ? [[NSMapTable alloc] initWithKeyPointerFunctions:[crossrefMapTable keyPointerFunctions] valuePointerFunctions:[crossrefMapTable valuePointerFunctions] capacity:0] : nil;
        searchIndexes = nil;
        for (NSString *key in citeKeyMapTable)
            [itemsForCiteKeys setObject:[[citeKeyMapTable objectForKey:key] mutableCopy] forKey:key];
        for (NSString *key in crossrefMapTable)
            [itemsForCrossrefs setObject:[[crossrefMapTable objectForKey:key] mutableCopy] forKey:key];
    }
    return self;
}

- (void)dealloc{
    if (searchIndexes) {
        @try {
            [[NSUserDefaults standardUserDefaults]
                removeObserver:self
                    forKeyPath:BDSKQuickSearchFieldsKey
                       context:&BDSKPublicationArrayDefaultsObservationContext];
        }
        @catch (id e) {}
    }
}

- (id)copyWithZone:(NSZone *)aZone {
    return [publications copy];
}

- (id)mutableCopyWithZone:(NSZone *)aZone {
    return [publications mutableCopy];
}

- (BDSKPublicationsArray *)copyTemporary {
    return [[BDSKPublicationsArray alloc] initTemporaryWithArray:publications itemsForCiteKey:itemsForCiteKeys itemsForCrossrefs:itemsForCrossrefs];
}

#pragma mark NSMutableArray primitive methods

- (NSUInteger)count;
{
    return [publications count];
}

- (id)objectAtIndex:(NSUInteger)idx;
{
    return [publications objectAtIndex:idx];
}

- (void)addObject:(id)anObject;
{
    [publications addObject:anObject];
    [self addItem:anObject];
    [self updateFileOrderFromIndex:[publications count] - 1];
}

- (void)insertObject:(id)anObject atIndex:(NSUInteger)idx;
{
    [publications insertObject:anObject atIndex:idx];
    [self addItem:anObject];
    [self updateFileOrderFromIndex:idx];
}

- (void)removeLastObject;
{
    if([publications count]){
        [self removeItem:[publications lastObject]];
        [publications removeLastObject];
    }
}

- (void)removeObjectAtIndex:(NSUInteger)idx;
{
    [self removeItem:[publications objectAtIndex:idx]];
    [publications removeObjectAtIndex:idx];
    [self updateFileOrderFromIndex:idx];
}

- (void)replaceObjectAtIndex:(NSUInteger)idx withObject:(id)anObject;
{
    BibItem *oldObject = [publications objectAtIndex:idx];
    [anObject setFileOrder:[oldObject fileOrder]];
    [self removeItem:oldObject];
    [publications replaceObjectAtIndex:idx withObject:anObject];
    [self addItem:anObject];
}

#pragma mark Convenience overrides

- (NSUInteger)countByEnumeratingWithState:(NSFastEnumerationState *)state objects:(id __unsafe_unretained *)stackbuf count:(NSUInteger)len {
    return [publications countByEnumeratingWithState:state objects:stackbuf count:len];
}

- (void)getObjects:(id __unsafe_unretained *)aBuffer range:(NSRange)aRange;
{
    [publications getObjects:aBuffer range:aRange];
}

- (void)removeAllObjects{
    if ([publications count] == 0) return;
    [itemsForCiteKeys removeAllObjects];
    [itemsForCrossrefs removeAllObjects];
    [publications removeAllObjects];
    [itemsForIdentifierURLs removeAllObjects];
    [searchIndexes reset];
}

- (void)addObjectsFromArray:(NSArray *)otherArray{
    NSUInteger idx = [publications count];
    [publications addObjectsFromArray:otherArray];
    [self addItems:otherArray];
    [self updateFileOrderFromIndex:idx];
}

- (void)insertObjects:(NSArray *)objects atIndexes:(NSIndexSet *)indexes{
    [publications insertObjects:objects atIndexes:indexes];
    [self addItems:objects];
    [self updateFileOrderFromIndex:[indexes firstIndex]];
}

- (void)removeObjectsAtIndexes:(NSIndexSet *)indexes{
    [self removeItems:[publications objectsAtIndexes:indexes]];
    [publications removeObjectsAtIndexes:indexes];
    [self updateFileOrderFromIndex:[indexes firstIndex]];
}

- (void)setArray:(NSArray *)otherArray{
    [self removeAllObjects];
    [self addObjectsFromArray:otherArray];
}

- (void)setReorderedArray:(NSArray *)otherArray{
    // otherArray should contain the same items, so only need to change the array and the fileOrder
    [publications setArray:otherArray];
    [self updateFileOrderFromIndex:0];
}

#pragma mark Items for cite keys

- (void)changeCiteKey:(NSString *)oldKey forItem:(BibItem *)anItem;
{
    [self removeItem:anItem forCiteKey:oldKey];
    [self addItem:anItem forCiteKey:[anItem citeKey]];
}

- (BibItem *)itemForCiteKey:(NSString *)key;
{
	if ([NSString isEmptyString:key]) 
		return nil;
    // may have duplicate items for the same key, so just return the first one
    return [[itemsForCiteKeys objectForKey:key] firstObject];
}

- (NSArray *)itemsForCiteKey:(NSString *)key;
{
    if ([NSString isEmptyString:key] == NO)
		return [itemsForCiteKeys objectForKey:key];
    return nil;
}

#pragma mark Items for crossrefs

- (void)changeCrossref:(NSString *)oldKey forItem:(BibItem *)anItem {
    if ([NSString isEmptyString:oldKey] == NO)
        [self removeItem:anItem forCrossref:oldKey];
    NSString *newKey = [anItem valueOfField:BDSKCrossrefString inherit:NO];
    if ([NSString isEmptyString:newKey] == NO)
        [self addItem:anItem forCrossref:newKey];
}

- (NSArray *)itemsForCrossref:(NSString *)key {
    if ([NSString isEmptyString:key] == NO)
        return [itemsForCrossrefs objectForKey:key];
    return nil;
}

#pragma mark Identifiers for Search and AppleScript

- (BibItem *)itemForIdentifierURL:(NSURL *)aURL;
{
    return [itemsForIdentifierURLs objectForKey:aURL];   
}

- (NSArray *)itemsForIdentifierURLs:(NSArray *)anArray;
{
    NSMutableArray *array = [NSMutableArray array];
    BibItem *pub;
    for (NSURL *idURL in anArray) {
        if ((pub = [itemsForIdentifierURLs objectForKey:idURL]))
            [array addObject:pub];
    }
    return array;
}

#pragma mark Search indexes

- (SKIndexRef)indexForField:(NSString *)field {
    return [searchIndexes indexForField:field];
}

- (void)reindexPublications:(NSArray *)items {
    [searchIndexes addPublications:items];
}

- (void)observeValueForKeyPath:(NSString *)keyPath ofObject:(id)object change:(NSDictionary *)change context:(void *)context {
    if (context == &BDSKPublicationArrayDefaultsObservationContext)
        [searchIndexes resetIndexedFieldsWithPublications:publications];
    else
        [super observeValueForKeyPath:keyPath ofObject:object change:change context:context];
}

#pragma mark Private

- (void)addItem:(BibItem *)item forCiteKey:(NSString *)key{
    NSMutableArray *array = [itemsForCiteKeys objectForKey:key];
    if (array) {
        [array addObject:item];
    } else {
        array = [[NSMutableArray alloc] initWithObjects:item, nil];
        [itemsForCiteKeys setObject:array forKey:key];
    }
}

- (void)removeItem:(BibItem *)item forCiteKey:(NSString *)key{
    NSMutableArray *array = [itemsForCiteKeys objectForKey:key];
    if (array) {
        [array removeObject:item];
        if ([array count] == 0)
            [itemsForCiteKeys removeObjectForKey:key];
    }
}

- (void)addItem:(BibItem *)item forCrossref:(NSString *)key{
    if ([NSString isEmptyString:key] == NO) {
        NSMutableArray *array = [itemsForCrossrefs objectForKey:key];
        if (array) {
            [array addObject:item];
        } else {
            array = [[NSMutableArray alloc] initWithObjects:item, nil];
            [itemsForCrossrefs setObject:array forKey:key];
        }
    }
}

- (void)removeItem:(BibItem *)item forCrossref:(NSString *)key{
    if ([NSString isEmptyString:key] == NO) {
        NSMutableArray *array = [itemsForCrossrefs objectForKey:key];
        if (array) {
            [array removeObject:item];
            if ([array count] == 0)
                [itemsForCrossrefs removeObjectForKey:key];
        }
    }
}

- (void)addItem:(BibItem *)item{
    [self addItem:item forCiteKey:[item citeKey]];
    [self addItem:item forCrossref:[item valueOfField:BDSKCrossrefString inherit:NO]];
    [itemsForIdentifierURLs setObject:item forKey:[item identifierURL]];
    [searchIndexes addPublications:@[item]];
}

- (void)addItems:(NSArray *)items{
    for (BibItem *item in items) {
        [self addItem:item forCiteKey:[item citeKey]];
        [self addItem:item forCrossref:[item valueOfField:BDSKCrossrefString inherit:NO]];
        [itemsForIdentifierURLs setObject:item forKey:[item identifierURL]];
    }
    [searchIndexes addPublications:items];
}

- (void)removeItem:(BibItem *)item{
    [self removeItem:item forCiteKey:[item citeKey]];
    [self removeItem:item forCrossref:[item valueOfField:BDSKCrossrefString inherit:NO]];
    [itemsForIdentifierURLs removeObjectForKey:[item identifierURL]];
    [searchIndexes removePublications:@[item]];
}

- (void)removeItems:(NSArray *)items{
    for (BibItem *item in items) {
        [self removeItem:item forCiteKey:[item citeKey]];
        [self removeItem:item forCrossref:[item valueOfField:BDSKCrossrefString inherit:NO]];
        [itemsForIdentifierURLs removeObjectForKey:[item identifierURL]];
    }
    [searchIndexes removePublications:items];
}

- (void)updateFileOrderFromIndex:(NSUInteger)idx{
    NSUInteger i, count = [publications count];
    NSInteger fileOrder;
    CFAllocatorRef alloc = CFAllocatorGetDefault();
    for(i = idx, fileOrder = idx + 1; i < count; i++, fileOrder++) {
        CFNumberRef n = CFNumberCreate(alloc, kCFNumberNSIntegerType, &fileOrder);
        [[publications objectAtIndex:i] setFileOrder:(__bridge NSNumber *)n];
        CFRelease(n);
    }
}

@end
