//
//  BDSKCondition.m
//  Bibdesk
//
//  Created by Christiaan Hofman on 17/3/05.
/*
 This software is Copyright (c) 2005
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

#import "BDSKCondition.h"
#import "BibItem.h"
#import "BibAuthor.h"
#import "NSString_BDSKExtensions.h"
#import "BDSKComplexString.h"
#import "NSDate_BDSKExtensions.h"
#import "BDSKTypeManager.h"
#import "BDSKSmartGroup.h"
#import "BDSKCondition+Scripting.h"
#import "NSColor_BDSKExtensions.h"
#import "NSArray_BDSKExtensions.h"
#import "BibDocument.h"

#define KEY_KEY @"key"
#define COMPARISON_KEY @"comparison"
#define VALUE_KEY @"value"
#define VERSION_KEY @"version"
#define KEYTYPE_KEY @"keyType"

@interface BDSKCondition ()
@property (nonatomic, strong) NSString *value;
@property (nonatomic) NSInteger comparison;
- (BOOL)item:(BibItem *)item isContainedInGroupForField:(NSString *)field;
- (void)getCachedDates;
@end

@implementation BDSKCondition

+ (NSSet *)keyPathsForValuesAffectingValueForKey:(NSString *)key {
    NSSet *keyPaths = [super keyPathsForValuesAffectingValueForKey:key];
    if ([key isEqualToString:KEYTYPE_KEY])
        keyPaths = [keyPaths setByAddingObjectsFromSet:[NSSet setWithObjects:KEY_KEY, nil]];
    return keyPaths;
}

@synthesize key, stringComparison, stringValue, attachmentComparison, countValue, dateComparison, numberValue, andNumberValue, periodValue, dateValue, toDateValue, keyType, group;
@dynamic dictionaryValue, value, comparison, defaultName;

+ (NSString *)dictionaryVersion {
    return @"1";
}

- (instancetype)init {
    self = [super init];
    if (self) {
        key = @"";
        stringValue = @"";
        keyType = BDSKConditionKeyString;
        stringComparison = BDSKContain;
        attachmentComparison = BDSKCountNotEqual;
        countValue = 0;
        dateComparison = BDSKToday;
        numberValue = 0;
        andNumberValue = 0;
        periodValue = BDSKPeriodDay;
        dateValue = nil;
        toDateValue = nil;
        authorValue = nil;
        group = nil;
        cachedStartDate = nil;
        cachedEndDate = nil;
		cacheTimer = nil;
    }
    return self;
}

- (instancetype)initWithDictionary:(NSDictionary *)dictionary {
    self = [self init];
    if (self) {
        NSString *aKey = [dictionary objectForKey:KEY_KEY];
        
        // Backwards compatibility check.  Old versions of BibDesk used BDSKAllFieldsString = NSLocalizedString(@"Any Field", @"").  Before the first localization was introduced, the definition was changed to @"AllFields", which is locale-independent and more clearly related to the constant string; unfortunately, I didn't realize the definition was being saved to disk in smart groups.  However, we use BDSKAllFieldsString consistentlyin the meaning of @"Any Field", in smart groups and searching. Rather than change the definition back again and break groups added in the meantime, we'll just check for "AllField" here (must be unlocalized) and use the new constant string.
        if ([aKey isEqualToString:@"AllFields"])
            aKey = BDSKAllFieldsString;
        
		NSString *aValue = [[dictionary objectForKey:VALUE_KEY] stringByUnescapingGroupPlistEntities];
		NSNumber *comparisonNumber = [dictionary objectForKey:COMPARISON_KEY];
		
		if (aKey != nil) 
			[self setKey:aKey];
		
		// the order is important
        if (comparisonNumber != nil) 
			[self setComparison:[comparisonNumber integerValue]];
        else
            [self setDefaultComparison];
        
        if (aValue != nil)
            [self setValue:aValue];
        else
            [self setDefaultValue];
        
        static BOOL didWarn = NO;
		
        if (([[dictionary objectForKey:VERSION_KEY] integerValue] < [[[self class] dictionaryVersion] integerValue]) &&
            keyType == BDSKConditionKeyDate && didWarn == NO) {
            NSAlert *alert = [[NSAlert alloc] init];
            [alert setMessageText:NSLocalizedString(@"Smart Groups Need Updating", @"Message in alert dialog when smart groups with obsolete date format are detected")];
            [alert setInformativeText:NSLocalizedString(@"The format for date conditions in smart groups has been changed. You should manually fix smart groups conditioning on Date-Added or Date-Modified.", @"Informative text in alert dialog")];
            [alert runModal];
            didWarn = YES;
        }
        
	}
	return self;
}

- (instancetype)initWithCoder:(NSCoder *)decoder {
    self = [super init];
    if (self) {
        key = [decoder decodeObjectOfClass:[NSString class] forKey:KEY_KEY] ?: @"";
        keyType = BDSKKeyType(key);
        stringValue = @"";
        stringComparison = BDSKContain;
        attachmentComparison = BDSKCountNotEqual;
        countValue = 0;
        dateComparison = BDSKToday;
        numberValue = 0;
        andNumberValue = 0;
        periodValue = BDSKPeriodDay;
        dateValue = nil;
        toDateValue = nil;
        authorValue = nil;
        group = nil;
        cachedStartDate = nil;
        cachedEndDate = nil;
        cacheTimer = nil;
		// the order is important
		[self setComparison:[decoder decodeIntegerForKey:COMPARISON_KEY]];
        [self setValue:[decoder decodeObjectOfClass:[NSString class] forKey:VALUE_KEY] ?: @""];
	}
	return self;
}

- (void)encodeWithCoder:(NSCoder *)coder {
	[coder encodeObject:[self key] forKey:KEY_KEY];
	[coder encodeInteger:[self comparison] forKey:COMPARISON_KEY];
	[coder encodeObject:[self value] forKey:VALUE_KEY];
}

+ (BOOL)supportsSecureCoding { return YES; }

- (void)dealloc {
	//NSLog(@"dealloc condition");
    [cacheTimer invalidate];
}

- (id)copyWithZone:(NSZone *)aZone {
    BDSKCondition *copy = [[BDSKCondition alloc] init];
    // the order is important
    [copy setKey:[self key]];
    [copy setComparison:[self comparison]];
    [copy setValue:[self value]];
    return copy;
}

- (id)mutableCopyWithZone:(NSZone *)aZone {
    BDSKMutableCondition *copy = [[BDSKMutableCondition alloc] init];
    // the order is important
    [copy setKey:[self key]];
    [copy setComparison:[self comparison]];
    [copy setValue:[self value]];
    return copy;
}

- (NSDictionary *)dictionaryValue {
	NSNumber *comparisonNumber = [NSNumber numberWithInteger:[self comparison]];
	NSString *escapedValue = [[self value] stringByEscapingGroupPlistEntities];
    NSDictionary *dict = @{KEY_KEY:key, VALUE_KEY:escapedValue, COMPARISON_KEY:comparisonNumber, VERSION_KEY:[[self class] dictionaryVersion]};
	return dict;
}

- (BOOL)isEqual:(id)other {
	if (self == other)
		return YES;
	if (NO == [other isKindOfClass:[BDSKCondition class]])
		return NO;
	return [[self key] isEqualToString:[(BDSKCondition *)other key]] &&
           [self comparison] == [(BDSKCondition *)other comparison] &&
		   [[self value] isEqualToString:[(BDSKCondition *)other value]];
}

- (NSUInteger)hash {
    return 31 * ([[self value] hash] + 31 * [self comparison]) + [[self key] hash];
}

static inline NSComparisonResult compareIntegerValues(NSInteger value1, NSInteger value2, BOOL isTriState) {
    // order negative mixed state between on and off, irrelevant when all are positive
    NSInteger diff = isTriState ? 2 * ABS(value1) + value1 - 2 * ABS(value2) - value2 : value1 - value2;
    if (diff > 0)
        return NSOrderedDescending;
    else if (diff < 0)
        return NSOrderedAscending;
    else
        return NSOrderedSame;
}

- (BOOL)isSatisfiedByItem:(BibItem *)item {
	if ([NSString isEmptyString:key]) 
		return YES; // empty condition matches anything
    switch (keyType) {
        case BDSKConditionKeyDate:
        {
            if (cachedStartDate == nil && cachedEndDate == nil && group)
                [self getCachedDates];
            
            NSDate *date = nil;
            if ([key isEqualToString:BDSKDateAddedString])
                date = [item dateAdded];
            else if ([key isEqualToString:BDSKDateModifiedString])
                date = [item dateModified];
            return (cachedStartDate == nil || (date && [date compare:cachedStartDate] != NSOrderedAscending)) &&
                    (cachedEndDate == nil || (date == nil || [date compare:cachedEndDate] == NSOrderedAscending));
        }
        case BDSKConditionKeyAttachment:
        {
            if (attachmentComparison < BDSKAttachmentContain) {
                NSInteger count = 0;
                if ([key isEqualToString:BDSKLocalFileString])
                    count = [[item localFiles] count];
                else if ([key isEqualToString:BDSKRemoteURLString])
                    count = [[item remoteURLs] count];
                
                switch (attachmentComparison) {
                    case BDSKCountEqual:
                        return count == countValue;
                    case BDSKCountNotEqual:
                        return count != countValue;
                    case BDSKCountLarger:
                        return count > countValue;
                    case BDSKCountSmaller:
                        return count < countValue;
                    default:
                        break; // other enum values are handled below, but the compiler doesn't know that
                }
            }
            
            BOOL matchReturnValue = (attachmentComparison != BDSKAttachmentNotContain);
            NSArray *itemValues = nil;
            if ([key isEqualToString:BDSKLocalFileString])
                itemValues = [[item existingLocalFiles] valueForKey:@"path"];
            else if ([key isEqualToString:BDSKRemoteURLString])
                itemValues = [[item remoteURLs] valueForKey:@"absoluteString"];
            
            if ([itemValues count]) {
                CFOptionFlags options = kCFCompareCaseInsensitive;
                if (attachmentComparison == BDSKAttachmentEndWith)
                    options |= kCFCompareBackwards | kCFCompareAnchored;
                else if (attachmentComparison == BDSKAttachmentStartWith)
                    options |= kCFCompareAnchored;
                
                for (NSString *itemValue in itemValues) {
                    if (CFStringFindWithOptions((__bridge CFStringRef)itemValue, (__bridge CFStringRef)stringValue, CFRangeMake(0, [itemValue length]), options, NULL))
                        return matchReturnValue;
                }
            }
            return NO == matchReturnValue;
        }
        default:
        {
            BDSKASSERT(stringValue != nil);
            
            if (stringComparison == BDSKGroupContain || stringComparison == BDSKGroupNotContain) {
                BOOL isContain = stringComparison == BDSKGroupContain;
                if ([key isEqualToString:BDSKAllFieldsString]) {
                    if (authorValue == nil)
                        authorValue = [BibAuthor authorWithName:stringValue];
                    NSArray *fields = [item allFieldNames];
                    if ([item crossrefParent] != nil) {
                        NSMutableArray *tmpFields = [fields mutableCopy];
                        [tmpFields addNonDuplicateObjectsFromArray:[[BDSKTypeManager sharedManager] regularFieldsForType:[item pubType]]];
                        fields = tmpFields;
                    }
                    for (NSString *field in fields) {
                        if ([field isInvalidGroupField] == NO && [self item:item isContainedInGroupForField:field])
                            return isContain;
                    }
                    return NO == isContain;
                } else {
                    return isContain == [self item:item isContainedInGroupForField:key];
                }
            }
            
            // use local values, as we may change them to support "Any Field"
            NSInteger comparison = stringComparison;
            NSString *value = stringValue;
            // unset values are considered empty strings
            NSString *itemValue = [item stringValueOfField:key] ?: @"";
            // to speed up comparisons
            itemValue = [itemValue expandedString];
            
            if (keyType > BDSKConditionKeyString) {
                if (comparison == BDSKStartWith || comparison == BDSKEndWith || comparison == BDSKContain)
                    comparison = BDSKEqual;
                else if (comparison == BDSKNotContain)
                    comparison = BDSKNotEqual;
            }
            
            if (comparison == BDSKEqual || comparison == BDSKNotEqual) {
                if ([key isEqualToString:BDSKAllFieldsString]) {
                    comparison = comparison == BDSKEqual ? BDSKContain : BDSKNotContain;
                    itemValue = [NSString stringWithFormat:@"%C%@%C", (unichar)0x1E, itemValue, (unichar)0x1E];
                    value = [NSString stringWithFormat:@"%C%@%C", (unichar)0x1E, stringValue, (unichar)0x1E];
                } else {
                    BOOL result;
                    if (keyType == BDSKConditionKeyBoolean)
                        result = [value booleanValue] == [itemValue booleanValue];
                    else if (keyType == BDSKConditionKeyTriState)
                        result = [value triStateValue] == [itemValue triStateValue];
                    else if (keyType == BDSKConditionKeyRating)
                        result = [value integerValue] == [itemValue integerValue];
                    else
                        result = [value isCaseInsensitiveEqual:itemValue];
                    return comparison == BDSKEqual ? result : result == NO;
                }
            } else if (comparison == BDSKSmaller || comparison == BDSKLarger) {
                NSComparisonResult result;
                if (keyType == BDSKConditionKeyBoolean)
                    result = compareIntegerValues([value booleanValue], [itemValue booleanValue], NO);
                else if (keyType == BDSKConditionKeyTriState)
                    result = compareIntegerValues([value triStateValue], [itemValue triStateValue], YES);
                else if (keyType == BDSKConditionKeyRating)
                    result = compareIntegerValues([value integerValue], [itemValue integerValue], NO);
                else if (keyType == BDSKConditionKeyColor)
                    result = [([NSColor colorWithFourByteString:value] ?: [NSColor clearSRGBColor]) colorCompare:([NSColor colorWithFourByteString:itemValue] ?: [NSColor clearSRGBColor])];
                else
                    result = [value localizedCaseInsensitiveNumericCompare:itemValue];
                return result == (comparison == BDSKSmaller ? NSOrderedDescending : NSOrderedAscending);
            }
            
            // minor optimization: Shark showed -[NSString rangeOfString:options:] as a bottleneck, calling through to CFStringFindWithOptions
            CFOptionFlags options = kCFCompareCaseInsensitive;
            if (comparison == BDSKEndWith || comparison == BDSKStartWith) {
                if ([key isEqualToString:BDSKAllFieldsString]) {
                    if (comparison == BDSKEndWith) {
                        itemValue = [NSString stringWithFormat:@"%@%C", itemValue, (unichar)0x1E];
                        value = [NSString stringWithFormat:@"%@%C", stringValue, (unichar)0x1E];
                    } else if (comparison == BDSKStartWith) {
                        itemValue = [NSString stringWithFormat:@"%C%@", (unichar)0x1E, itemValue];
                        value = [NSString stringWithFormat:@"%C%@", (unichar)0x1E, stringValue];
                    }
                } else {
                    options |= kCFCompareAnchored;
                    if (comparison == BDSKEndWith)
                        options |= kCFCompareBackwards;
                }
            }
            CFIndex itemLength = CFStringGetLength((__bridge CFStringRef)itemValue);
            Boolean foundString = CFStringFindWithOptions((__bridge CFStringRef)itemValue, (__bridge CFStringRef)value, CFRangeMake(0, itemLength), options, NULL);
            
            return comparison == BDSKNotContain ? foundString == FALSE : foundString;
        }
    }
}

#pragma mark Accessors

#pragma mark | generic

- (void)setKey:(NSString *)newKey {
    if (key != newKey) {
        key = newKey ?: @"";
        keyType = BDSKKeyType(key);
    }
}
                
- (NSInteger)comparison {
    switch (keyType) {
        case BDSKConditionKeyDate:
            return dateComparison;
        case BDSKConditionKeyAttachment:
            return attachmentComparison;
        default:
            return stringComparison;
    }
}

- (void)setComparison:(NSInteger)newComparison {
    switch (keyType) {
        case BDSKConditionKeyDate:
            [self setDateComparison:(BDSKDateComparison)newComparison];
            break;
        case BDSKConditionKeyAttachment:
            [self setAttachmentComparison:(BDSKAttachmentComparison)newComparison];
            break;
        default:
            [self setStringComparison:(BDSKStringComparison)newComparison];
            break;
    }
}

- (NSString *)value {
    switch (keyType) {
        case BDSKConditionKeyDate:
            switch (dateComparison) {
                case BDSKExactly:
                case BDSKInLast:
                case BDSKNotInLast:
                    return [NSString stringWithFormat:@"%ld %ld", (long)numberValue, (long)periodValue];
                case BDSKBetween:
                    return [NSString stringWithFormat:@"%ld %ld %ld", (long)numberValue, (long)andNumberValue, (long)periodValue];
                case BDSKDate:
                case BDSKAfterDate:
                case BDSKBeforeDate:
                    return [dateValue standardDescription];
                case BDSKInDateRange:
                    return [NSString stringWithFormat:@"%@ to %@", [dateValue standardDescription], [toDateValue standardDescription]];
                default:
                    return @"";
            }
        case BDSKConditionKeyAttachment:
            switch (attachmentComparison) {
                case BDSKCountEqual:
                case BDSKCountNotEqual:
                case BDSKCountLarger:
                case BDSKCountSmaller:
                    return [NSString stringWithFormat:@"%ld", (long)countValue];
                case BDSKAttachmentContain:
                case BDSKAttachmentNotContain:
                case BDSKAttachmentStartWith:
                case BDSKAttachmentEndWith:
                default:
                    return stringValue;
            }
        default:
            return stringValue;
    }
}

- (void)setValue:(NSString *)newValue {
    switch (keyType) {
        case BDSKConditionKeyDate:
        {
            NSArray *values = nil;
            [self setDefaultValue];
            switch (dateComparison) {
                case BDSKExactly:
                case BDSKInLast:
                case BDSKNotInLast:
                    values = [newValue componentsSeparatedByString:@" "];
                    BDSKASSERT([values count] == 2);
                    if ([values count] > 0) {
                        [self setNumberValue:[[values objectAtIndex:0] integerValue]];
                        if ([values count] > 1)
                            [self setPeriodValue:[[values objectAtIndex:1] integerValue]];
                    }
                    break;
                case BDSKBetween:
                    values = [newValue componentsSeparatedByString:@" "];
                    BDSKASSERT([values count] == 3);
                    if ([values count] > 0) {
                        [self setNumberValue:[[values objectAtIndex:0] integerValue]];
                        if ([values count] > 1) {
                            [self setAndNumberValue:[[values objectAtIndex:1] integerValue]];
                            if ([values count] > 2)
                                [self setPeriodValue:[[values objectAtIndex:2] integerValue]];
                        }
                    }
                    break;
                case BDSKDate:
                case BDSKAfterDate:
                case BDSKBeforeDate:
                {
                    NSDate *date = [NSDate dateWithStandardDescription:newValue];
                    if (date)
                        [self setDateValue:date];
                    break;
                }
                case BDSKInDateRange:
                    values = [newValue componentsSeparatedByString:@" to "];
                    BDSKASSERT([values count] == 2);
                    if ([values count] > 0) {
                        NSDate *date = [NSDate dateWithStandardDescription:[values objectAtIndex:0]];
                        if (date)
                            [self setDateValue:date];
                        if ([values count] > 1 && (date = [NSDate dateWithStandardDescription:[values objectAtIndex:1]]))
                            [self setToDateValue:date];
                    }
                    break;
                default:
                    break;
            }
            break;
        }
        case BDSKConditionKeyAttachment:
            [self setDefaultValue];
            switch (attachmentComparison) {
                case BDSKCountEqual:
                case BDSKCountNotEqual:
                case BDSKCountLarger:
                case BDSKCountSmaller:
                    [self setCountValue:[newValue integerValue]];
                    break;
                case BDSKAttachmentContain:
                case BDSKAttachmentNotContain:
                case BDSKAttachmentStartWith:
                case BDSKAttachmentEndWith:
                    [self setStringValue:newValue];
                    break;
                default:
                    break;
            }
            break;
        case BDSKConditionKeyBoolean:
            [self setStringValue:[NSString stringWithBool:[newValue booleanValue]]];
            break;
        case BDSKConditionKeyTriState:
            [self setStringValue:[NSString stringWithTriStateValue:[newValue triStateValue]]];
            break;
        case BDSKConditionKeyRating:
            [self setStringValue:[NSString stringWithFormat:@"%ld", [newValue integerValue]]];
            break;
        default:
            [self setStringValue:newValue];
            break;
    }
}

#pragma mark | strings

- (void)setStringValue:(NSString *)newValue {
	// we never want the value to be nil. It is set to nil sometimes by the binding mechanism
    if (stringValue != newValue) {
        stringValue = newValue ?: @"";
        authorValue = nil;
    }
}

#pragma mark Other

- (void)setDefaultComparison {
    // set some default comparison
    switch (keyType) {
        case BDSKConditionKeyDate:
            [self setDateComparison:BDSKToday];
            break;
        case BDSKConditionKeyAttachment:
            [self setAttachmentComparison:BDSKCountNotEqual];
            break;
        case BDSKConditionKeyString:
            [self setStringComparison:BDSKContain];
            break;
        default:
            [self setStringComparison:BDSKEqual];
            break;
    }
}

- (void)setDefaultValue {
    // set some default values
    switch (keyType) {
        case BDSKConditionKeyDate:
            if (dateComparison >= BDSKDate && dateComparison <= BDSKInDateRange) {
                [self setDateValue:[[NSDate date] middleOfDay]];
                if (dateComparison == BDSKInDateRange)
                    [self setToDateValue:[self dateValue]];
            }
            break;
        case BDSKConditionKeyBoolean:
        case BDSKConditionKeyTriState:
        case BDSKConditionKeyRating:
            [self setStringValue:@"0"];
            break;
        default:
            break;
    }
}

- (void)setGroup:(id<BDSKSmartGroup>)newGroup {
    group = newGroup;
    if (keyType == BDSKConditionKeyDate && group == nil) {
        [cacheTimer invalidate];
        cacheTimer = nil;
        cachedStartDate = nil;
        cachedEndDate = nil;
    }
}

- (BOOL)item:(BibItem *)item isContainedInGroupForField:(NSString *)field {
    NSHashTable *groups = [item groupsForField:field];
    if ([groups count] == 0)
        return NO;
    id value = stringValue;
    if ([field isPersonField]) {
        if (authorValue == nil)
            authorValue = [BibAuthor authorWithName:stringValue];
        value = authorValue;
    }
    return [groups containsObject:value];
}

- (NSString *)defaultName {
    switch (keyType) {
        case BDSKConditionKeyDate:
            if ([self dateComparison] < BDSKDate || [self dateComparison] == BDSKThisSession)
                return [self key];
            else if ([self dateComparison] < BDSKInDateRange)
                return [dateValue shortDateDescription];
            else
                return [NSString stringWithFormat:@"%@ - %@", [dateValue shortDateDescription], [toDateValue shortDateDescription]];
        case BDSKConditionKeyAttachment:
            if ([self attachmentComparison] < BDSKAttachmentContain)
                return [self key];
            else
                return [self value];
        default:
            return [self stringValue];
    }
}

#pragma mark Cached dates

static inline NSCalendarUnit unitForPeriod(BDSKPeriod period) {
    switch (period) {
        case BDSKPeriodDay:   return NSCalendarUnitDay;
        case BDSKPeriodWeek:  return NSCalendarUnitWeekOfYear;
        case BDSKPeriodMonth: return NSCalendarUnitMonth;
        case BDSKPeriodYear:  return NSCalendarUnitYear;
    }
}

static inline BOOL differentDates(NSDate *date1, NSDate *date2) {
    if (date1 == nil)
        return date2 != nil;
    else if (date2 == nil)
        return YES;
    else
        return [date1 compare:date2] != NSOrderedSame;
}

- (void)getCachedDates {
    NSDate *startDate = nil;
    NSDate *endDate = nil;
    NSCalendarUnit unit = 0;
    NSDate *today = [NSDate date];
    NSTimeInterval interval = 0.0;
    
    switch (dateComparison) {
        case BDSKToday:
            unit = NSCalendarUnitDay;
            [today rangeOfUnit:unit startDate:&startDate endDate:NULL byAdding:0];
            break;
        case BDSKYesterday:
            unit = NSCalendarUnitDay;
            [today rangeOfUnit:unit startDate:&startDate endDate:&endDate byAdding:-1];
            break;
        case BDSKThisWeek:
            unit = NSCalendarUnitWeekOfYear;
            [today rangeOfUnit:unit startDate:&startDate endDate:NULL byAdding:0];
            break;
        case BDSKLastWeek:
            unit = NSCalendarUnitWeekOfYear;
            [today rangeOfUnit:unit startDate:&startDate endDate:&endDate byAdding:-1];
            break;
        case BDSKExactly:
            unit = unitForPeriod(periodValue);
            [today rangeOfUnit:unit startDate:&startDate endDate:&endDate byAdding:-numberValue];
            break;
        case BDSKInLast:
            unit = unitForPeriod(periodValue);
            [today rangeOfUnit:unit startDate:&startDate endDate:NULL byAdding:1-numberValue];
            break;
        case BDSKNotInLast:
            unit = unitForPeriod(periodValue);
            [today rangeOfUnit:unit startDate:&endDate endDate:NULL byAdding:1-numberValue];
            break;
        case BDSKBetween:
            unit = unitForPeriod(periodValue);
            [today rangeOfUnit:unit startDate:&startDate endDate:NULL byAdding:-MAX(numberValue,andNumberValue)];
            [today rangeOfUnit:unit startDate:&endDate endDate:NULL byAdding:1-MIN(numberValue,andNumberValue)];
            break;
        case BDSKDate:
            [dateValue rangeOfUnit:NSCalendarUnitDay startDate:&startDate endDate:&endDate byAdding:0];
            break;
        case BDSKAfterDate:
            [dateValue rangeOfUnit:NSCalendarUnitDay startDate:NULL endDate:&startDate byAdding:0];
            break;
        case BDSKBeforeDate:
            [dateValue rangeOfUnit:NSCalendarUnitDay startDate:&endDate endDate:NULL byAdding:0];
            break;
        case BDSKInDateRange:
            [dateValue rangeOfUnit:NSCalendarUnitDay startDate:&startDate endDate:NULL byAdding:0];
            [toDateValue rangeOfUnit:NSCalendarUnitDay startDate:NULL endDate:&endDate byAdding:0];
            break;
        case BDSKThisSession:
            startDate = [[group document] openDate];
            break;
    }
    
    if (cacheTimer) {
        BOOL changed = NO;
        [cacheTimer invalidate];
        cacheTimer = nil;
        if (differentDates(cachedStartDate, startDate)) {
            cachedStartDate = startDate;
            changed = YES;
        }
        if (differentDates(cachedEndDate, endDate)) {
            cachedEndDate = endDate;
            changed = YES;
        }
        if (changed)
            [group filterDidChange];
    } else {
        cachedStartDate = startDate;
        cachedEndDate = endDate;
    }
    
    if (unit != 0) {
        // we fire 1 second past midnight after the end of the current period, because the condition changes at midnight
        [[NSCalendar currentCalendar] rangeOfUnit:unit startDate:&startDate interval:&interval forDate:today];
        startDate = [startDate dateByAddingTimeInterval:interval + 1.0];
        __weak BDSKCondition *weakSelf = self;
        cacheTimer = [[NSTimer alloc] initWithFireDate:startDate interval:0.0 repeats:NO block:^(NSTimer *timer){
            [weakSelf getCachedDates];
        }];
        [[NSRunLoop currentRunLoop] addTimer:cacheTimer forMode:NSDefaultRunLoopMode];
    }
}

@end


@implementation BDSKMutableCondition

- (void)setDefaultValue {
    // set some default values
    switch (keyType) {
        case BDSKConditionKeyDate:
            [self setNumberValue:7];
            [self setAndNumberValue:9];
            [self setPeriodValue:BDSKPeriodDay];
            [self setDateValue:[[NSDate date] middleOfDay]];
            [self setToDateValue:[self dateValue]];
            break;
        case BDSKConditionKeyBoolean:
        case BDSKConditionKeyTriState:
        case BDSKConditionKeyRating:
            [self setStringValue:@"0"];
            break;
        case BDSKConditionKeyAttachment:
            [self setCountValue:0];
        default:
            [self setStringValue:@""];
            break;
    }
}

@end


BDSKConditionKeyType BDSKKeyType(NSString *key) {
    if ([key isEqualToString:BDSKDateAddedString] || [key isEqualToString:BDSKDateModifiedString])
        return BDSKConditionKeyDate;
    else if ([key isEqualToString:BDSKLocalFileString] || [key isEqualToString:BDSKRemoteURLString])
        return BDSKConditionKeyAttachment;
    else if ([key isBooleanField])
        return BDSKConditionKeyBoolean;
    else if ([key isTriStateField])
        return BDSKConditionKeyTriState;
    else if ([key isRatingField])
        return BDSKConditionKeyRating;
    else if ([key isEqualToString:BDSKColorLabelString] || [key isEqualToString:BDSKColorString])
        return BDSKConditionKeyColor;
    else
        return BDSKConditionKeyString;
}
