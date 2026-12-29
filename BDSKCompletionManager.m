//
//  BDSKCompletionManager.m
//  Bibdesk
//
//  Created by Christiaan Hofman on 5/17/08.
/*
 This software is Copyright (c) 2008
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

#import "BDSKCompletionManager.h"
#import "BDSKStringConstants.h"
#import "BDSKTypeManager.h"
#import "NSString_BDSKExtensions.h"
#import "BDSKComplexString.h"
#import "BibAuthor.h"
#import "BibItem.h"

#define BDSKAdditionalFieldsToCompleteKey @"BDSKAdditionalFieldsToComplete"

@implementation BDSKCompletionManager

static id sharedManager = nil;

static NSSet *completedFields = nil;

+ (void)initialize {
    BDSKINITIALIZE;
    
    completedFields = [[NSSet alloc] initWithObjects:BDSKBooktitleString, BDSKJournalString, BDSKSeriesString, BDSKInstitutionString, BDSKPublisherString, BDSKSchoolString, BDSKOrganizationString, BDSKAddressString, BDSKKeywordsString, BDSKLocationString, BDSKCrossrefString, nil];
    NSArray *extraFields = [[NSUserDefaults standardUserDefaults] stringArrayForKey:BDSKAdditionalFieldsToCompleteKey];
    if ([extraFields count])
        completedFields = [completedFields setByAddingObjectsFromArray:extraFields];
}

+ (BDSKCompletionManager *)sharedManager {
    if (sharedManager == nil)
        sharedManager = [[self alloc] init];
    return sharedManager;
}

- (instancetype)init {
    BDSKPRECONDITION(sharedManager == nil);
    if(self = [super init]) {
        autoCompletionDict = [[NSMutableDictionary alloc] init];
        lastNamesDict = [[NSMutableDictionary alloc] init];
    }
    return self;
}

- (NSMutableSet *)setForCompletionEntry:(NSString *)entry {
	NSMutableSet *set = [autoCompletionDict objectForKey:entry];
    if (set == nil) {
        set = [[NSCountedSet alloc] init];
        [autoCompletionDict setObject:set forKey:entry];
    }
    return set;
}

- (void)addString:(NSString *)string forCompletionEntry:(NSString *)entry {
    
    if ([entry isEqualToString:BDSKTitleString])
        entry = BDSKBooktitleString;
    else if ([completedFields containsObject:entry] == NO)
		return;
	
    NSMutableSet *completionSet = [self setForCompletionEntry:entry];
    
    // more efficient for the splitting and checking functions
    // also adding complex strings can lead to a crash after the containing document closes
    string = [string expandedString];

    if ([entry isSingleValuedField]) { // add the whole string 
        [completionSet addObject:[string stringByCollapsingAndTrimmingCharactersInSet:[NSCharacterSet whitespaceCharacterSet]]];
    } else {
        NSCharacterSet *acSet = [[BDSKTypeManager sharedManager] separatorCharacterSetForField:entry];
        if ([string rangeOfCharacterFromSet:acSet].location != NSNotFound)
            [completionSet addObjectsFromArray:[string componentsSeparatedByCharactersInSet:acSet trimWhitespace:YES]];
        else if ([entry isEqualToString:BDSKKeywordsString])
            // if it wasn't punctuated, try this; Elsevier uses "and" as a separator, and it's annoying to have the whole string autocomplete on you
            [completionSet addObjectsFromArray:[[string componentsSeparatedByString:@" and "] valueForKey:@"stringByCollapsingWhitespaceAndRemovingSurroundingWhitespace"]];
        else
            [completionSet addObject:[string stringByCollapsingAndTrimmingCharactersInSet:[NSCharacterSet whitespaceCharacterSet]]];
    }
}

- (void)removeString:(NSString *)string forCompletionEntry:(NSString *)entry {
    
    if ([entry isEqualToString:BDSKTitleString])
        entry = BDSKBooktitleString;
    else if ([completedFields containsObject:entry] == NO)
        return;
    
    NSMutableSet *completionSet = [autoCompletionDict objectForKey:entry];
    
    // more efficient for the splitting and checking functions
    // also adding complex strings can lead to a crash after the containing document closes
    string = [string expandedString];
    
    if ([entry isSingleValuedField]) { // remove the whole string
        [completionSet removeObject:[string stringByCollapsingAndTrimmingCharactersInSet:[NSCharacterSet whitespaceCharacterSet]]];
    } else {
        NSCharacterSet *acSet = [[BDSKTypeManager sharedManager] separatorCharacterSetForField:entry];
        if ([string rangeOfCharacterFromSet:acSet].location != NSNotFound) {
            for (NSString *s in [string componentsSeparatedByCharactersInSet:acSet trimWhitespace:YES])
                [completionSet removeObject:s];
        } else if ([entry isEqualToString:BDSKKeywordsString]) {
            // if it wasn't punctuated, try this; Elsevier uses "and" as a separator, and it's annoying to have the whole string autocomplete on you
            for (NSString *s in [[string componentsSeparatedByString:@" and "] valueForKey:@"stringByCollapsingWhitespaceAndRemovingSurroundingWhitespace"])
                [completionSet removeObject:s];
        } else {
            [completionSet removeObject:[string stringByCollapsingAndTrimmingCharactersInSet:[NSCharacterSet whitespaceCharacterSet]]];
        }
    }
}

- (void)addNamesForCompletion:(NSArray *)authors {
    NSMutableSet *nameSet = [self setForCompletionEntry:BDSKAuthorString];
    for (BibAuthor *author in authors) {
        NSString *name = [author originalName];
        if ([name isComplex])
            name = [NSString stringWithString:name];
        [nameSet addObject:name];
        NSString *lastName = [[author lastName] stringByRemovingCurlyBraces];
        if (lastName && [[name stringByRemovingCurlyBraces] hasCaseInsensitivePrefix:lastName] == NO)
            [lastNamesDict setObject:lastName forKey:name];
    }
}

- (void)removeNamesForCompletion:(NSArray *)authors {
    NSMutableSet *nameSet = [autoCompletionDict objectForKey:BDSKAuthorString];
    for (BibAuthor *author in authors) {
        NSString *name = [author originalName];
        if ([name isComplex])
            name = [NSString stringWithString:name];
        [nameSet removeObject:name];
    }
}

- (void)addCompletionsFromItems:(NSArray *)items {
    NSMutableArray *authors = [[NSMutableArray alloc] init];
    for (BibItem *item in items) {
        [[item pubFields] enumerateKeysAndObjectsUsingBlock:^(NSString *entry, NSString *string, BOOL *stop){
                if ([NSString isEmptyString:string]) return;
                if ([entry isPersonField])
                    [authors addObjectsFromArray:[item peopleArrayForField:entry inherit:NO]];
                else
                    [self addString:string forCompletionEntry:entry];
        }];
        if ([item hasEmptyOrDefaultCiteKey] == NO)
            [self addString:[item citeKey] forCompletionEntry:BDSKCrossrefString];
    }
    if ([authors count])
        [self addNamesForCompletion:authors];
}

- (void)removeCompletionsFromItems:(NSArray *)items {
    NSMutableArray *authors = [[NSMutableArray alloc] init];
    for (BibItem *item in items) {
        [[item pubFields] enumerateKeysAndObjectsUsingBlock:^(NSString *entry, NSString *string, BOOL *stop){
            if ([NSString isEmptyString:string]) return;
            if ([entry isPersonField])
                [authors addObjectsFromArray:[item peopleArrayForField:entry inherit:NO]];
            else
                [self removeString:string forCompletionEntry:entry];
        }];
        if ([item hasEmptyOrDefaultCiteKey] == NO)
            [self removeString:[item citeKey] forCompletionEntry:BDSKCrossrefString];
    }
    if ([authors count])
        [self removeNamesForCompletion:authors];
}

- (NSRange)entry:(NSString *)entry rangeForUserCompletion:(NSRange)charRange ofString:(NSString *)fullString {
    if ([completedFields containsObject:entry] == NO && [entry isPersonField] == NO  && [entry isCitationField] == NO)
        return charRange;
    
    NSCharacterSet *wsCharSet = [NSCharacterSet whitespaceCharacterSet];
    NSCharacterSet *acSet = [[BDSKTypeManager sharedManager] separatorCharacterSetForField:entry];

	// find a string to match, be consistent with addString:forCompletionEntry:
	NSRange searchRange = NSMakeRange(0, charRange.location);
	// find the first separator preceding the current word being entered
    NSRange punctuationRange = [fullString rangeOfCharacterFromSet:acSet
														   options:NSBackwardsSearch
															 range:searchRange];
    NSRange andRange = [fullString rangeOfString:@" and "
										 options:NSBackwardsSearch | NSLiteralSearch
										   range:searchRange];
	NSUInteger matchStart = 0;
	// now find the beginning of the match, reflecting addString:forCompletionEntry:. We might be more sophisticated, like in groups
    if ([entry isPersonField]) {
		// these are delimited by "and"
		if (andRange.location != NSNotFound)
			matchStart = NSMaxRange(andRange);
    } else if([entry isSingleValuedField]){
		// these are added as the whole string. Shouldn't there be more?
	} else if (punctuationRange.location != NSNotFound) {
		// should we delimited by these punctuations by default?
		matchStart = NSMaxRange(punctuationRange);
	} else if ([entry isEqualToString:BDSKKeywordsString] && andRange.location != NSNotFound) {
		// keywords can be delimited also by "and"
		matchStart = NSMaxRange(andRange);
    }
	// ignore leading spaces
	while (matchStart < charRange.location && [wsCharSet characterIsMember:[fullString characterAtIndex:matchStart]])
		matchStart++;
	return NSMakeRange(matchStart, NSMaxRange(charRange) - matchStart);
}

- (NSArray *)entry:(NSString *)entry completions:(NSArray *)words forPartialWordRange:(NSRange)charRange ofString:(NSString *)fullString indexOfSelectedItem:(NSInteger *)idx {
    // all persons are keyed to author
	if ([entry isPersonField])
		entry = BDSKAuthorString;
	else if ([entry isCitationField])
		entry = BDSKCrossrefString;
    else if ([entry isEqualToString:BDSKTitleString] && [completedFields containsObject:entry])
        entry = BDSKBooktitleString;
    
    NSSet *strings = [autoCompletionDict objectForKey:entry];
    
    if ([strings count] == 0)
        return @[];
    
	NSString *matchString = [[fullString substringWithRange:charRange] stringByRemovingCurlyBraces];
    
    // in case this is only a brace, return an empty array to avoid returning every value in the file
    if ([matchString isEqualToString:@""])
        return @[];
    
    NSMutableArray *completions = [NSMutableArray array];
    BOOL isAuthor = [entry isEqualToString:BDSKAuthorString];
    NSString *matched = nil;

    for (NSString *string in strings) {
        NSString *cleanString = [string stringByRemovingCurlyBraces];
        if ([cleanString hasCaseInsensitivePrefix:matchString] ||
            (isAuthor && [[lastNamesDict objectForKey:string] hasCaseInsensitivePrefix:matchString])) {
            if (matched == nil && [cleanString length] == [matchString length])
                matched = string;
            [completions addObject:string];
        }
    }
    
    [completions sortUsingSelector:@selector(localizedCaseInsensitiveCompare:)];
    
    if (matched && idx)
        *idx = [completions indexOfObject:matched];
    
    return completions;
}

- (NSRange)rangeForUserCompletion:(NSRange)charRange forBibTeXString:(NSString *)fullString {
    static NSCharacterSet *punctuationCharSet = nil;
	if (punctuationCharSet == nil) {
		NSMutableCharacterSet *tmpSet = [[NSCharacterSet whitespaceAndNewlineCharacterSet] mutableCopy];
		[tmpSet addCharactersInString:@"#"];
		punctuationCharSet = [tmpSet copy];
	}
	// we extend, as we use a different set of punctuation characters as Apple does
	NSUInteger prefixLength = 0;
	while (charRange.location > prefixLength && ![punctuationCharSet characterIsMember:[fullString characterAtIndex:charRange.location - prefixLength - 1]]) 
		prefixLength++;
	if (prefixLength > 0) {
		charRange.location -= prefixLength;
		charRange.length += prefixLength;
	}
	return charRange;
}

- (NSArray *)possibleMatches:(NSMapTable *)definitions forBibTeXString:(NSString *)fullString partialWordRange:(NSRange)charRange indexOfBestMatch:(NSInteger *)idx{
    NSString *partialString = [fullString substringWithRange:charRange];
    NSMutableArray *matches = [NSMutableArray array];
    NSMutableArray *subMatches = [NSMutableArray array];
    
    // Search the definitions case-insensitively; we match on key or value, but only return keys.
    for (NSString *key in definitions) {
        NSRange range = [key rangeOfString:partialString options:NSCaseInsensitiveSearch];
        if (range.location != NSNotFound) {
            if (range.location == 0)
                [matches addObject:key];
            else
                [subMatches addObject:key];
        } else if ([[definitions objectForKey:key] hasCaseInsensitivePrefix:partialString]) {
            [subMatches addObject:key];
        }
    }
    [matches sortUsingSelector:@selector(caseInsensitiveCompare:)];
    [subMatches sortUsingSelector:@selector(caseInsensitiveCompare:)];
    
    if (idx && [[matches firstObject] length] == [partialString length])
        *idx = 0;
    
    [matches addObjectsFromArray:subMatches];
    
    // we show the expansion in the list, this is removed by possibleMatch: when actually inserting
    NSMutableArray *displayMatches = [NSMutableArray array];
    for (NSString *key in matches)
        [displayMatches addObject:[NSString stringWithFormat:@"%@ [%@]", key, [definitions objectForKey:key]]];
    
    return displayMatches;
}

- (NSString *)possibleMatch:(NSString *)match {
    NSRange range = [match rangeOfString:@" ["];
    if (range.location != NSNotFound)
        match = [match substringToIndex:range.location];
    return match;
}

@end
