//
//  NSArray_BDSKExtensions.m
//  Bibdesk
//
//  Created by Adam Maxwell on 12/21/05.
/*
 This software is Copyright (c) 2005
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

#import "NSArray_BDSKExtensions.h"
#import "NSSortDescriptor_BDSKExtensions.h"
#import "BDSKTemplateParser.h"
#import "BDSKStringConstants.h"


@implementation NSArray (BDSKExtensions)

- (id)nonEmpty {
    NSMutableArray *nonEmptyArray = [NSMutableArray array];
    for (id obj in self)
        if ([obj isNotEmpty])
            [nonEmptyArray addObject:obj];
    return nonEmptyArray;
}

- (id)secondObject;
{
    return [self count] > 1 ? [self objectAtIndex:1] : nil;
}

- (id)thirdObject;
{
    return [self count] > 2 ? [self objectAtIndex:2] : nil;
}

- (id)fourthObject;
{
    return [self count] > 3 ? [self objectAtIndex:3] : nil;
}

- (id)fifthObject;
{
    return [self count] > 4 ? [self objectAtIndex:4] : nil;
}

- (id)sixthObject;
{
    return [self count] > 5 ? [self objectAtIndex:5] : nil;
}

- (id)seventhObject;
{
    return [self count] > 6 ? [self objectAtIndex:6] : nil;
}

- (id)eighthObject;
{
    return [self count] > 7 ? [self objectAtIndex:7] : nil;
}

- (id)ninthObject;
{
    return [self count] > 8 ? [self objectAtIndex:8] : nil;
}

- (id)tenthObject;
{
    return [self count] > 9 ? [self objectAtIndex:9] : nil;
}

- (NSArray *)firstOneObjects;
{
    return [self count] > 1 ? [self subarrayWithRange:NSMakeRange(0, 1)] : self;
}

- (NSArray *)firstTwoObjects;
{
    return [self count] > 2 ? [self subarrayWithRange:NSMakeRange(0, 2)] : self;
}

- (NSArray *)firstThreeObjects;
{
    return [self count] > 3 ? [self subarrayWithRange:NSMakeRange(0, 3)] : self;
}

- (NSArray *)firstFourObjects;
{
    return [self count] > 4 ? [self subarrayWithRange:NSMakeRange(0, 4)] : self;
}

- (NSArray *)firstFiveObjects;
{
    return [self count] > 5 ? [self subarrayWithRange:NSMakeRange(0, 5)] : self;
}

- (NSArray *)firstSixObjects;
{
    return [self count] > 6 ? [self subarrayWithRange:NSMakeRange(0, 6)] : self;
}

- (NSArray *)lastOneObjects;
{
    return [self count] > 1 ? [self subarrayWithRange:NSMakeRange([self count] - 1, 1)] : self;
}

- (NSArray *)arrayDroppingFirstObject;
{
    return [self count] > 0 ? [self subarrayWithRange:NSMakeRange(1, [self count] - 1)] : self;
}

- (NSArray *)arrayDroppingLastObject;
{
    return [self count] > 0 ? [self subarrayWithRange:NSMakeRange(0, [self count] - 1)] : self;
}

- (NSArray *)arraySortedByAuthor;
{
    return [self sortedArrayUsingMergesortWithDescriptors:@[[NSSortDescriptor tableSortDescriptorForIdentifier:BDSKAuthorString ascending:YES]]];
}

- (NSArray *)arraySortedByAuthorOrEditor;
{
    return [self sortedArrayUsingMergesortWithDescriptors:@[[NSSortDescriptor tableSortDescriptorForIdentifier:BDSKAuthorEditorString ascending:YES]]];
}

- (NSArray *)arraySortedByTitle;
{
    return [self sortedArrayUsingMergesortWithDescriptors:@[[NSSortDescriptor tableSortDescriptorForIdentifier:BDSKTitleString ascending:YES]]];
}

- (NSString *)componentsJoinedByComma
{
    return [self componentsJoinedByString:@", "];
}

- (NSString *)componentsJoinedByAnd
{
    return [self componentsJoinedByString:@" and "];
}

- (NSString *)componentsJoinedByForwardSlash
{
    return [self componentsJoinedByString:@"/"];
}

- (NSString *)componentsJoinedBySemicolon
{
    return [self componentsJoinedByString:@"; "];
}

- (NSString *)componentsJoinedByDefaultJoinString
{
    return [self componentsJoinedByString:[[NSUserDefaults standardUserDefaults] stringForKey:BDSKDefaultArrayJoinStringKey]];
}

- (NSString *)componentsJoinedByCommaAndAnd
{
    return [self count] > 2 ? [[[[self subarrayWithRange:NSMakeRange(0, [self count] - 1)] componentsJoinedByComma] stringByAppendingString:@", and "] stringByAppendingString:[[self lastObject] description]] : [self componentsJoinedByString:@" and "];
}

- (NSString *)componentsJoinedByCommaAndOnlyAnd
{
    return [self count] > 2 ? [[[[self subarrayWithRange:NSMakeRange(0, [self count] - 1)] componentsJoinedByComma] stringByAppendingString:@" and "] stringByAppendingString:[[self lastObject] description]] : [self componentsJoinedByString:@" and "];
}

- (NSString *)componentsJoinedByCommaAndAmpersand
{
    return [self count] > 2 ? [[[[self subarrayWithRange:NSMakeRange(0, [self count] - 1)] componentsJoinedByComma] stringByAppendingString:@", & "] stringByAppendingString:[[self lastObject] description]] : [self componentsJoinedByString:@" & "];
}

- (NSString *)componentsJoinedByCommaAndOnlyAmpersand
{
    return [self count] > 2 ? [[[[self subarrayWithRange:NSMakeRange(0, [self count] - 1)] componentsJoinedByComma] stringByAppendingString:@" & "] stringByAppendingString:[[self lastObject] description]] : [self componentsJoinedByString:@" & "];
}

- (NSString *)componentsWithEtAlAfterOne
{
    return [self count] > 1 ? [NSString stringWithFormat:@"%@ et al.", [self objectAtIndex:0]] : [[self firstObject] description];
}

- (NSString *)componentsJoinedByAndWithSingleEtAlAfterTwo
{
    return [self count] > 2 ? [NSString stringWithFormat:@"%@ et al.", [self objectAtIndex:0]] : [self componentsJoinedByAnd];
}

- (NSString *)componentsJoinedByCommaAndAndWithSingleEtAlAfterThree
{
    return [self count] > 3 ? [NSString stringWithFormat:@"%@ et al.", [self objectAtIndex:0]] : [self componentsJoinedByCommaAndAnd];
}

- (NSString *)componentsJoinedByCommaAndOnlyAndWithSingleEtAlAfterThree
{
    return [self count] > 3 ? [NSString stringWithFormat:@"%@ et al.", [self objectAtIndex:0]] : [self componentsJoinedByCommaAndOnlyAnd];
}

- (NSString *)componentsJoinedByAndWithEtAlAfterTwo
{
    return [self count] > 2 ? [[[self firstTwoObjects] componentsJoinedByAnd] stringByAppendingString:@" et al."] : [self componentsJoinedByAnd];
}

- (NSString *)componentsJoinedByCommaAndAndWithEtAlAfterThree
{
    return [self count] > 3 ? [[[self firstThreeObjects] componentsJoinedByComma] stringByAppendingString:@", et al."] : [self componentsJoinedByCommaAndAnd];
}

- (NSString *)componentsJoinedByCommaAndOnlyAndWithEtAlAfterThree
{
    return [self count] > 3 ? [[[self firstThreeObjects] componentsJoinedByComma] stringByAppendingString:@" et al."] : [self componentsJoinedByCommaAndOnlyAnd];
}

- (NSString *)componentsJoinedByAmpersandWithSingleEtAlAfterTwo
{
    return [self count] > 2 ? [NSString stringWithFormat:@"%@ et al.", [self objectAtIndex:0]] : [self componentsJoinedByString:@" & "];
}

- (NSString *)componentsJoinedByCommaAndAmpersandWithSingleEtAlAfterFive
{
    return [self count] > 5 ? [NSString stringWithFormat:@"%@ et al.", [self objectAtIndex:0]] : [self componentsJoinedByCommaAndAmpersand];
}

- (NSString *)componentsJoinedByCommaAndAmpersandWithEtAlAfterSix
{
    return [self count] > 6 ? [[[self firstSixObjects] componentsJoinedByComma] stringByAppendingString:@", et al."] : [self componentsJoinedByCommaAndAmpersand];
}

- (NSString *)componentsJoinedByCommaWithEtAlAfterSix
{
    return [self count] > 6 ? [[[self firstSixObjects] componentsJoinedByComma] stringByAppendingString:@", et al."] : [self componentsJoinedByComma];
}

- (NSString *)prefixesJoinedWithPlusAfterThree
{
    if ([self count] == 0) {
        return @"";
    } else if ([self count] == 1) {
        static NSCharacterSet *charSet = nil;
        if (charSet == nil)
            charSet = [NSCharacterSet characterSetWithCharactersInString:@" .-"];
        NSString *string = [[self firstObject] description];
        return [string substringToIndex:MIN(MIN(3, [string length]), [string rangeOfCharacterFromSet:charSet].location)];
    } else {
        NSMutableString *string = [NSMutableString string];
        for (NSUInteger i = 0; i < MIN(3, [self count]); i++) {
            NSString *s = [[self objectAtIndex:i] description];
            if ([s length])
                [string appendString:[s substringToIndex:1]];
        }
        if ([self count] > 3)
            [string appendString:@"+"];
        return string;
    }
}

- (NSArray *)indexRanges {
    NSMutableArray *array = [NSMutableArray array];
    NSInteger start = NSIntegerMin, end = NSIntegerMin;
    
    for (id item in [self sortedArrayUsingSelector:@selector(compare:)]) {
        if ([item respondsToSelector:@selector(integerValue)] == NO) continue;
        NSInteger value = [item integerValue];
        if (value != end + 1) {
            if (start != NSIntegerMin) {
                NSArray *range = [[NSArray alloc] initWithObjects:[NSNumber numberWithInteger:start], start == end ? nil : [NSNumber numberWithInteger:end], nil];
                [array addObject:range];
            }
            start = value;
        }
        end = value;
    }
    if (start != NSIntegerMin) {
        NSArray *range = [[NSArray alloc] initWithObjects:[NSNumber numberWithInteger:start], start == end ? nil : [NSNumber numberWithInteger:end], nil];
        [array addObject:range];
    }
    
    return array;
}

- (NSArray *)indexRangeStrings {
    NSMutableArray *array = [NSMutableArray array];
    NSInteger start = NSIntegerMin, end = NSIntegerMin;
    
    for (id item in [self sortedArrayUsingSelector:@selector(compare:)]) {
        if ([item respondsToSelector:@selector(integerValue)] == NO) continue;
        NSInteger value = [item integerValue];
        if (value != end + 1) {
            if (start != NSIntegerMin) {
                NSString *string;
                if (start == end)
                    string = [[NSString alloc] initWithFormat:@"%ld", (long)start];
                else
                    string = [[NSString alloc] initWithFormat:@"%ld-%ld", (long)start, (long)end];
                [array addObject:string];
            }
            start = value;
        }
        end = value;
    }
    if (start != NSIntegerMin) {
        NSString *string;
        if (start == end)
            string = [[NSString alloc] initWithFormat:@"%ld", (long)start];
        else
            string = [[NSString alloc] initWithFormat:@"%ld-%ld", (long)start, (long)end];
        [array addObject:string];
    }
    
    return array;
}

- (NSArray *)objectsAtIndexSpecifiers:(NSArray *)indexes;
{
    NSMutableArray *array = [NSMutableArray array];
    for (NSIndexSpecifier *is in indexes)
        [array addObject:[self objectAtIndex:[is index]]];
    return array;
}
    
- (NSIndexSet *)indexesOfObjectsIdenticalTo:(NSArray *)objects;
{
    // assume objects exist at most once in self, which is how we use it
    NSMutableIndexSet *indexes = [NSMutableIndexSet indexSet];
    NSUInteger idx;
    for (id obj in objects) {
        idx = [self indexOfObjectIdenticalTo:obj];
        if(idx != NSNotFound)
            [indexes addIndex:idx];
    }
    return indexes;
}

- (id)sortedArrayUsingMergesortWithDescriptors:(NSArray *)sortDescriptors;
{
    NSMutableArray *array = [self mutableCopy];
    [array mergeSortUsingDescriptors:sortDescriptors];
    return array;
}

- (NSArray *)arrayByRemovingObject:(id)anObject {
    if ([self containsObject:anObject] == NO)
        return self;
    NSMutableArray *tmpArray = [NSMutableArray arrayWithArray:self];
    [tmpArray removeObject:anObject];
    return tmpArray;
}

@end

#pragma mark -

@implementation NSMutableArray (BDSKExtensions)

- (void)addNonDuplicateObjectsFromArray:(NSArray *)otherArray;
{
    for (id object in otherArray) {
        if([self containsObject:object] == NO)
            [self addObject:object];
    }
}

- (void)sortUsingSelector:(SEL)comparator ascending:(BOOL)ascend;
{
    [self sortUsingSelector:comparator];
    
    if(ascend)
        return;
    
    NSInteger rhIndex = ([self count] - 1);
    NSInteger lhIndex = 0;
    
    while( (rhIndex - lhIndex) > 0)
        [self exchangeObjectAtIndex:rhIndex-- withObjectAtIndex:lhIndex++];
}

#pragma mark Merge sort

// statics used to call an Obj-C method from the BSD sort comparator
static SEL __selector = NULL;
static BOOL __ascending = YES;

// structure used for mapping objects to the value which will be passed to the comparison selector
typedef struct _BDSortCacheValue {
    CFTypeRef sortValue;     // result of valueForKeyPath:
    __unsafe_unretained id object;        // object in array
} BDSortCacheValue;

static NSComparisonResult __BDCompareValuesWithSelector(id value1, id value2, SEL selector)
{
    // check to see if one of the values is nil
    if (value1 == nil)
        return value2 == nil ? NSOrderedSame : NSOrderedDescending;
    else if (value2 == nil)
        return NSOrderedAscending;
    
    // this check only applies to NSString objects
    if ([value1 isKindOfClass:[NSString class]] && [value2 isKindOfClass:[NSString class]]) {
        if ([value1 isEqualToString:@""])
            return [value2 isEqualToString:@""] ? NSOrderedSame : NSOrderedDescending;
        else if ([value2 isEqualToString:@""])
            return NSOrderedAscending;
    }
    
    // we use the IMP directly since performSelector: returns an id
    typedef NSComparisonResult (*comparatorIMP)(id, SEL, id);
    comparatorIMP comparator = (comparatorIMP)[value1 methodForSelector:selector];
    return comparator(value1, selector, value2);
}

// this function may be passed to a stdlib mergesort/qsort function
static inline int __BDCompareSortCacheValues(const void *a, const void *b)
{
    int result = __BDCompareValuesWithSelector((__bridge id)((BDSortCacheValue *)a)->sortValue, (__bridge id)((BDSortCacheValue *)b)->sortValue, __selector);
    return __ascending ? result : -result;
}

// for multiple sort descriptors; finds ranges of objects compare NSOrderedSame (concept from GNUStep's NSSortDescriptor)
static inline NSRange * __BDFindEqualRanges(BDSortCacheValue *buf, NSRange searchRange, NSRange *equalRanges, NSUInteger *numRanges)
{
    NSUInteger i = searchRange.location, j;
    NSUInteger bufLen = NSMaxRange(searchRange);
    *numRanges = 0;
    if(bufLen > 1){
        while(i < bufLen - 1){
            for(j = i + 1; j < bufLen && __BDCompareSortCacheValues(&buf[i], &buf[j]) == 0; j++);
            if(j - i > 1){
                (*numRanges)++;
                equalRanges = (NSRange *)realloc(equalRanges, (*numRanges) * sizeof(NSRange));
                equalRanges[(*numRanges) - 1].location = i;
                equalRanges[(*numRanges) - 1].length = j - i;
//                NSLog(@"equalityRange of %@", NSStringFromRange(NSMakeRange(i, j-i)));
//                NSLog(@"objects are %@ and %@", (BDSortCacheValue *)(&buf[i])->sortValue, (BDSortCacheValue *)(&buf[j-1])->sortValue);
                i = j;
            } else {
                i++;
            }
        }
    }
    return equalRanges;
}

#ifdef DEBUG

// for debugging only; prints a sort cache buffer (#ifdefed to avoid compiler warning)
static void print_buffer(BDSortCacheValue *buf, NSUInteger count, NSString *msg){
    // print the array before using the second sort descriptor...
    NSMutableArray *new = [[NSMutableArray alloc] initWithCapacity:count];
    BDSortCacheValue value;
    NSUInteger i;
    for(i = 0; i < count; i++){
        value = buf[i];
        [new addObject:value.object];
    }
    NSLog(@"%@: \n%@", msg, new);
}
#endif

// initialize the static variables
static inline void __BDSetupStaticsForDescriptor(NSSortDescriptor *sort)
{
    __selector = [sort selector];
    __ascending = [sort ascending];
}

// clear the static variables
static inline void __BDClearStatics()
{
    __selector = NULL;
    __ascending = YES;
}

- (void)mergeSortUsingDescriptors:(NSArray *)sortDescriptors;
{
    // we use a static cache, so this is not thread safe
    BDSKASSERT([NSThread isMainThread]);
    size_t count = [self count];
    size_t size = sizeof(BDSortCacheValue);
    
    BDSortCacheValue *cache = (BDSortCacheValue *)malloc(count * size);
    
    NSUInteger i, sortIdx = 0, numberOfDescriptors = [sortDescriptors count];
    
    // first "equal range" is considered to be the entire array
    NSRange *equalRanges = (NSRange *)malloc(sizeof(NSRange));
    equalRanges[0].location = 0;
    equalRanges[0].length = count;
    NSUInteger numberOfEqualRanges = 1;
    
    for(i = 0; i < count; i++){
        
        BDSortCacheValue aValue;
        
        // we add the actual object to the cache, which is basically a trivial dictionary
        // mergesort/qsort will sort the array of structures for us, so sortValue and object stay matched up
        aValue.object = [self objectAtIndex:i];
        
        // this is handled later, per-key, so just initialize it
        aValue.sortValue = NULL;
        
        // add objects to sort cache in current (unsorted) order
        cache[i] = aValue;
    }
    
    // for each sort descriptor, cache the valueForKeyPath: result, then determine the ranges of equal (ordered same) objects
    for(sortIdx = 0; sortIdx < numberOfDescriptors && NULL != equalRanges; sortIdx++){
        
        // temporary (local to this loop)
        NSUInteger rangeIdx;
        NSSortDescriptor *sort = [sortDescriptors objectAtIndex:sortIdx];
        
        // setup the statics for this descriptor, so we can use the sort functions
        __BDSetupStaticsForDescriptor(sort);
        
        NSString *keyPath = [sort key];
        
        for(rangeIdx = 0; rangeIdx < numberOfEqualRanges; rangeIdx++){
            
            // this is a range of the array that needs to be sorted
            NSRange sortRange = equalRanges[rangeIdx];
            
            // update cache for objects in equality range(s)
            // only the sortValue needs to change, as it's dependent on the key path
            NSUInteger maxRange = NSMaxRange(sortRange);
            for(i = sortRange.location; i < maxRange; i++) {
                BDSortCacheValue *aValue = (BDSortCacheValue *)&cache[i];
                if (aValue->sortValue)
                    CFRelease(aValue->sortValue);
                aValue->sortValue = CFBridgingRetain([aValue->object valueForKeyPath:keyPath]);
            }
            
            // mergesort seems faster than qsort for my casual testing with NSString/NSNumber instances
            mergesort(&cache[sortRange.location], sortRange.length, size, __BDCompareSortCacheValues);
        }
        
        // find equal ranges based on the current descriptor, if we have another sort descriptor to process
        if(sortIdx + 1 < numberOfDescriptors){            
            NSRange *newEqualRanges = NULL;
            NSUInteger newNumberOfRanges = 0;
            
            // don't check the entire array; only previously equal ranges (of course, for the second sort descriptor, this will still cover the entire array)
            for(rangeIdx = 0; rangeIdx < numberOfEqualRanges; rangeIdx++)
                newEqualRanges = __BDFindEqualRanges(cache, equalRanges[rangeIdx], newEqualRanges, &newNumberOfRanges);
            
            free(equalRanges);
            equalRanges = newEqualRanges;
            numberOfEqualRanges = newNumberOfRanges;
        }
        
        __BDClearStatics();
    }
        
    if(equalRanges) free(equalRanges);
    
    // our array of structures is now sorted correctly, so we just loop through it and create an array with the contents
    // first adding them to the end, removing the old ordered item later so they are always retained
    for(i = 0; i < count; i++){
        BDSortCacheValue aValue = cache[i];
        [self addObject:aValue.object];
        if (aValue.sortValue)
            CFRelease(aValue.sortValue);
    }
    [self removeObjectsInRange:NSMakeRange(0, count)];
    
    free(cache);
}

@end
