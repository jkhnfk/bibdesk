//
//  BDSKFormatParser.m
//  BibDesk
//
//  Created by Christiaan Hofman on 17/4/05.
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

#import "BDSKFormatParser.h"
#import "BDSKStringConstants.h"
#import "BibAuthor.h"
#import "BDSKConverter.h"
#import "BDSKTypeManager.h"
#import "NSString_BDSKExtensions.h"
#import "NSAttributedString_BDSKExtensions.h"
#import "NSDate_BDSKExtensions.h"
#import "NSScanner_BDSKExtensions.h"
#import "BDSKStringNode.h"
#import "BDSKLinkedFile.h"
#import "BDSKAppController.h"
#import "BDSKPublicationsArray.h"
#import "NSURL_BDSKExtensions.h"
#import "NSParagraphStyle_BDSKExtensions.h"
#import "NSColor_BDSKExtensions.h"
#import "NSFont_BDSKExtensions.h"
#import <zlib.h>


@interface BDSKFormatParser ()

+ (NSString *)parseFormat:(NSString *)format forField:(NSString *)fieldName linkedFile:(BDSKLinkedFile *)file ofItem:(id <BDSKParseableItem>)pub;

+ (NSString *)uniqueString:(NSString *)baseString
                endingWith:(NSString *)endString
          addingCharacters:(NSUInteger)number
                 fromRange:(NSRange)charRange
                    prefix:(NSString *)prefix
                    suffix:(NSString *)suffix
                      hash:(NSUInteger)hash
                 validator:(NSString *(^)(NSString *))validator;

+ (BOOL)currentString:(NSString *)suggestion
        matchesString:(NSString *)baseStr
           endingWith:(NSString *)endStr
     addingCharacters:(NSUInteger)number
            fromRange:(NSRange)charRange
               prefix:(NSString *)prefix
               suffix:(NSString *)suffix;

+ (NSString *)stringBySanitizingString:(NSString *)string forField:(NSString *)fieldName;
+ (NSString *)stringByStrictlySanitizingString:(NSString *)string forField:(NSString *)fieldName;

@end

@implementation BDSKFormatParser

static NSCharacterSet *validSpecifierChars = nil;
static NSCharacterSet *validParamSpecifierChars = nil;
static NSCharacterSet *validUniqueSpecifierChars = nil;
static NSCharacterSet *validLocalFileSpecifierChars = nil;
static NSCharacterSet *validEscapeSpecifierChars = nil;
static NSCharacterSet *validArgSpecifierChars = nil;
static NSCharacterSet *validOptArgSpecifierChars = nil;
static NSCharacterSet *validOptArg3SpecifierChars = nil;
static NSCharacterSet *validOptArg2SpecifierChars = nil;
static NSCharacterSet *validAuthorSpecifierChars = nil;
static NSCharacterSet *optArgStopChars = nil;
static NSDictionary *specAttr = nil;
static NSDictionary *paramAttr = nil;
static NSDictionary *paramTextAttr = nil;
static NSDictionary *argAttr = nil;
static NSDictionary *textAttr = nil;
static NSDictionary *errorAttr = nil;

static NSString *validCiteKey(NSString *key, id<BDSKParseableItem> pub);

static NSUInteger hashedField(id<BDSKParseableItem> pub, NSString *field, BOOL isUniversal);

static BOOL scanOptArg(NSScanner *scanner, NSString **result, BOOL *lastCharEscaped);
static BOOL scanSignedDigit(NSScanner *scanner, NSUInteger *resultDigit, BOOL *resultSign);

+ (void)initialize {
    BDSKINITIALIZE;
    
    validSpecifierChars = [NSCharacterSet characterSetWithCharactersInString:@"aApPtTmyYlLeEbkfwcsirRduUn0123456789%[]-"];
    validParamSpecifierChars = [NSCharacterSet characterSetWithCharactersInString:@"aApPtTkfwciuUn"];
    validUniqueSpecifierChars = [NSCharacterSet characterSetWithCharactersInString:@"uUn"];
    validLocalFileSpecifierChars = [NSCharacterSet characterSetWithCharactersInString:@"lLeE"];
    validEscapeSpecifierChars = [NSCharacterSet characterSetWithCharactersInString:@"0123456789%[]-"];
    validArgSpecifierChars = [NSCharacterSet characterSetWithCharactersInString:@"fwcsi"];
    validOptArgSpecifierChars = [NSCharacterSet characterSetWithCharactersInString:@"aApPTEkfwsuUn"];
    validOptArg3SpecifierChars = [NSCharacterSet characterSetWithCharactersInString:@"APws"];
    validOptArg2SpecifierChars = [NSCharacterSet characterSetWithCharactersInString:@"apkuUn"];
    validAuthorSpecifierChars = [NSCharacterSet characterSetWithCharactersInString:@"aApP"];
    optArgStopChars = [NSCharacterSet characterSetWithCharactersInString:@"%]"];
    
    NSFont *font = [NSFont systemFontOfSize:0.0];
    NSFont *boldFont = [[NSFont systemFontOfSize:0.0] demiFont];
    NSNumber *zero = [NSNumber numberWithDouble:0.0];
    specAttr = [[NSDictionary alloc] initWithObjectsAndKeys:boldFont, NSFontAttributeName, [NSColor colorWithAquaColor:[NSColor colorWithSRGBRed:0.0 green:0.0 blue:1.0 alpha:1.0] darkAquaColor:[NSColor colorWithSRGBRed:0.0 green:0.5 blue:1.0 alpha:1.0]], NSForegroundColorAttributeName, zero, NSKernAttributeName, nil];
    paramAttr = [[NSDictionary alloc] initWithObjectsAndKeys:boldFont, NSFontAttributeName, [NSColor colorWithAquaColor:[NSColor colorWithSRGBRed:0.0 green:0.5 blue:0.0 alpha:1.0] darkAquaColor:[NSColor colorWithSRGBRed:0.0 green:0.6 blue:0.0 alpha:1.0]], NSForegroundColorAttributeName, zero, NSKernAttributeName, nil];
    paramTextAttr = [[NSDictionary alloc] initWithObjectsAndKeys:boldFont, NSFontAttributeName, [NSColor colorWithSRGBRed:0.0 green:0.75 blue:0.0 alpha:1.0], NSForegroundColorAttributeName, zero, NSKernAttributeName, nil];
    argAttr = [[NSDictionary alloc] initWithObjectsAndKeys:font, NSFontAttributeName, [NSColor controlTextColor], NSForegroundColorAttributeName, zero, NSKernAttributeName, nil];
    textAttr = [[NSDictionary alloc] initWithObjectsAndKeys:boldFont, NSFontAttributeName, [NSColor controlTextColor], NSForegroundColorAttributeName, zero, NSKernAttributeName, nil];
    errorAttr = [[NSDictionary alloc] initWithObjectsAndKeys:font, NSFontAttributeName, [NSColor systemRedColor], NSForegroundColorAttributeName, zero, NSKernAttributeName, nil];
}

+ (NSString *)parseFormat:(NSString *)format forField:(NSString *)fieldName ofItem:(id <BDSKParseableItem>)pub
{
    return [self parseFormat:format forField:fieldName linkedFile:nil ofItem:pub];
}

+ (NSString *)parseFormat:(NSString *)format forLinkedFile:(BDSKLinkedFile *)file ofItem:(id <BDSKParseableItem>)pub
{
    return [self parseFormat:format forField:BDSKLocalFileString linkedFile:file ofItem:pub];
}

+ (NSString *)parseFormat:(NSString *)format forField:(NSString *)fieldName linkedFile:(BDSKLinkedFile *)file ofItem:(id <BDSKParseableItem>)pub
{
    NSMutableString *parsedStr = [NSMutableString string];
	NSString *baseParsedStr = nil;
	NSScanner *scanner = [NSScanner scannerWithString:format];
    NSUInteger uniqueNumber = 0;
	unichar specifier, uniqueSpecifier = 0;
    NSString *uniquePrefix = nil;
    NSString *uniqueSuffix = nil;
    BOOL isUniversal = NO;
	NSCharacterSet *slashCharSet = [NSCharacterSet characterSetWithCharactersInString:@"/"];
    BOOL isCiteKey = [fieldName isEqualToString:BDSKCiteKeyString];
    BOOL isLocalFile = [fieldName isGeneralLocalFileField];
    NSURL *papersFolderURL = nil;
    
    [scanner setCharactersToBeSkipped:nil];
	
	while (NO == [scanner isAtEnd]) {
        isUniversal = NO;
		// scan non-specifier parts
        NSString *string = nil;
		if ([scanner scanUpToString:@"%" intoString:&string]) {
			// if we are not sure about a valid format, we should sanitize string
			[parsedStr appendString:string];
		}
		// does nothing at the end; allows but ignores % at end
		[scanner scanString:@"%" intoString:NULL];
        // found %, so now there should be a specifier char
		if ([scanner scanCharacter:&specifier]) {
			switch (specifier) {
				case 'a':
				case 'p':
                {
					// author names, optional [separator], [etal], #names and #chars
					NSUInteger numChars = 0;
					NSUInteger i, numAuth = 0;
					NSString *authSep = @"";
					NSString *etal = @"";
                    BOOL isLast = NO;
                    BOOL wasEscaped = NO;
					if (NO == [scanner isAtEnd]) {
						// look for [separator] and [etal]
                        scanOptArg(scanner, &authSep, NULL) && scanOptArg(scanner, &etal, &wasEscaped);
                        // look for #names and #chars per name
                        if (scanSignedDigit(scanner, &numAuth, &isLast)) {
                            if (NO == [scanner scanUnsignedInteger:&numChars]) numChars = 0;
                        }
					}
					NSArray *authArray = [pub peopleArrayForField:BDSKAuthorString];
					if ([authArray count] == 0 && specifier == 'p') {
						authArray = [pub peopleArrayForField:BDSKEditorString];
					}
					if ([authArray count] == 0) {
						break;
					}
					if (numAuth == 0 || numAuth > [authArray count]) {
						numAuth = [authArray count];
                    } else if (numAuth < [authArray count] && wasEscaped == NO && [[NSCharacterSet decimalDigitCharacterSet] characterIsMember:[etal lastCharacter]]) {
                        i = (NSUInteger)[[etal substringFromIndex:[etal length] - 1] integerValue];
                        etal = [etal substringToIndex:[etal length] - 1];
                        if (i > 0 && i < numAuth)
                            numAuth = i;
                    }
					for (i = 0; i < numAuth; i++) {
						if (i > 0) {
							[parsedStr appendString:authSep];
						}
						NSString *authName = [self stringByStrictlySanitizingString:[[authArray objectAtIndex:isLast ? [authArray count] - numAuth + i : i] lastName] forField:fieldName];
						if (isLocalFile) {
							authName = [authName stringByReplacingCharactersInSet:slashCharSet withString:@"-"];
						}
						if ([authName length] > numChars && numChars > 0) {
							authName = [authName substringToIndex:numChars];
						}
						[parsedStr appendString:authName];
					}
					if (numAuth < [authArray count]) {
						[parsedStr appendString:etal];
					}
					break;
				}
                case 'A':
				case 'P':
				{
                	// author names with initials, optional [author separator], [name separator], [etal], #names
					NSUInteger i, numAuth = 0;
					NSString *authSep = @";";
					NSString *nameSep = @".";
					NSString *etal = @"";
                    BOOL isLast = NO;
                    BOOL wasEscaped = NO;
					if (NO == [scanner isAtEnd]) {
						// look for [author separator], [name separator], and [etal]
                        scanOptArg(scanner, &authSep, NULL) && scanOptArg(scanner, &nameSep, NULL) && scanOptArg(scanner, &etal, &wasEscaped);
                        // look for #names
                        scanSignedDigit(scanner, &numAuth, &isLast);
					}
					NSArray *authArray = [pub peopleArrayForField:BDSKAuthorString];
					if ([authArray count] == 0 && specifier == 'P') {
						authArray = [pub peopleArrayForField:BDSKEditorString];
					}
					if ([authArray count] == 0) {
						break;
					}
					if (numAuth == 0 || numAuth > [authArray count]) {
						numAuth = [authArray count];
                    } else if (numAuth < [authArray count] && wasEscaped == NO && [[NSCharacterSet decimalDigitCharacterSet] characterIsMember:[etal lastCharacter]]) {
                        i = (NSUInteger)[[etal substringFromIndex:[etal length] - 1] integerValue];
                        etal = [etal substringToIndex:[etal length] - 1];
                        if (i > 0 && i < numAuth)
                            numAuth = i;
                    }
					for (i = 0; i < numAuth; i++) {
						if (i > 0) {
							[parsedStr appendString:authSep];
						}
						BibAuthor *auth = [authArray objectAtIndex:isLast ? [authArray count] - numAuth + i : i];
						NSString *authName;
                        NSString *firstName = [self stringByStrictlySanitizingString:[auth firstName] forField:fieldName];
						NSString *lastName = [self stringByStrictlySanitizingString:[auth lastName] forField:fieldName];
						if ([firstName length] > 0) {
							authName = [NSString stringWithFormat:@"%@%@%C", lastName, nameSep, [firstName characterAtIndex:0]];
						} else {
							authName = lastName;
						}
						if (isLocalFile) {
							authName = [authName stringByReplacingCharactersInSet:slashCharSet withString:@"-"];
						}
						[parsedStr appendString:authName];
					}
					if (numAuth < [authArray count]) {
						[parsedStr appendString:etal];
					}
					break;
				}
                case 't':
				{
                	// title, optional #chars
                    NSUInteger numChars = 0;
                    NSString *title = [pub title];
					title = [self stringByStrictlySanitizingString:title forField:fieldName];
					if ([NSString isEmptyString:title] == NO) {
                        if (isLocalFile) {
                            title = [title stringByReplacingCharactersInSet:slashCharSet withString:@"-"];
                        }
                        if (NO == [scanner scanUnsignedInteger:&numChars]) numChars = 0;
                        if (numChars > 0 && [title length] > numChars) {
                            [parsedStr appendString:[title substringToIndex:numChars]];
                        } else {
                            [parsedStr appendString:title];
                        }
                    }
					break;
				}
                case 'T':
				{
                	// title, optional #words
                    NSUInteger i, numWords = 0;
                    NSUInteger smallWordLength = 3;
                    NSString *numString = nil;
                    NSString *title = [pub title];
                    if (scanOptArg(scanner, &numString, NULL))
                        smallWordLength = (NSUInteger)[numString integerValue];
					if (NO == [scanner scanUnsignedInteger:&numWords]) numWords = 0;
					if ([NSString isEmptyString:title] == NO) {
						NSMutableArray *words = [NSMutableArray array];
                        NSString *word;
						// split the title into words using the same methodology as addString:forCompletionEntry:
						NSRange wordSpacingRange = [title rangeOfCharacterFromSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
						if (wordSpacingRange.location != NSNotFound) {
							NSScanner *wordScanner = [NSScanner scannerWithString:title];
							
							while (NO == [wordScanner isAtEnd]) {
								if ([wordScanner scanUpToCharactersFromSet:[NSCharacterSet whitespaceAndNewlineCharacterSet] intoString:&word]){
									[words addObject:word];
								}
								[wordScanner scanCharactersFromSet:[NSCharacterSet whitespaceAndNewlineCharacterSet] intoString:NULL];
							}
						} else {
							[words addObject:title];
						}
						if (numWords == 0) numWords = [words count];
                        BOOL isFirst = YES;
						for (i = 0; i < [words count] && numWords > 0; i++) { 
                            word = [self stringByStrictlySanitizingString:[words objectAtIndex:i] forField:fieldName]; 
							if (isLocalFile) {
								word = [word stringByReplacingCharactersInSet:slashCharSet withString:@"-"];
							}
                            if (numString == nil || [word length] > smallWordLength) {
                                if (isFirst) isFirst = NO;
                                else [parsedStr appendString:[self stringByStrictlySanitizingString:@" " forField:fieldName]]; 
                                [parsedStr appendString:word]; 
                                if ([word length] > smallWordLength) --numWords;
                            }
						}
					}
					break;
				}
                case 'y':
				{
                	// year without century
                    NSString *yearString = [pub stringValueOfField:BDSKYearString];
                    if ([NSString isEmptyString:yearString] == NO) {
                        NSInteger y = [NSDate yearFromString:yearString];
                        yearString = [NSString stringWithFormat:@"%.2ld", (long)(y % 100)];
						[parsedStr appendString:yearString];
					}
					break;
				}
                case 'Y':
				{
                	// year with century
                    NSString *yearString = [pub stringValueOfField:BDSKYearString];
                    if ([NSString isEmptyString:yearString] == NO) {
                        NSInteger y = [NSDate yearFromString:yearString];
                        yearString = [NSString stringWithFormat:@"%ld", (long)y];
						[parsedStr appendString:yearString];
					}
					break;
				}
                case 'm':
				{
                	// month
                    NSString *monthString = [pub stringValueOfField:BDSKMonthString];
                    if ([NSString isEmptyString:monthString] == NO) {
                        NSInteger m = [NSDate monthFromString:monthString] ?: 1;
						monthString = [NSString stringWithFormat:@"%.2ld", m];
						[parsedStr appendString:monthString];
					}
					break;
				}
                case 'k':
				{
                	// keywords
					NSString *slash = (isLocalFile) ? @"-" : @"/";
					NSString *sep = nil;
                    // look for [slash] and [sep]
                    scanOptArg(scanner, &slash, NULL) && scanOptArg(scanner, &sep, NULL);
                    NSString *keywordsString = [pub stringValueOfField:BDSKKeywordsString];
					NSUInteger i, numWords = 0;
                    if (NO == [scanner scanUnsignedInteger:&numWords]) numWords = 0;
					if ([NSString isEmptyString:keywordsString] == NO) {
						NSArray *keywords = nil;
                        NSString *keyword;
						// split the keyword string using the same methodology as addString:forCompletionEntry:, treating ,:; as possible dividers
                        NSCharacterSet *sepCharSet = [[BDSKTypeManager sharedManager] separatorCharacterSetForField:BDSKKeywordsString];
                        if ([keywordsString rangeOfCharacterFromSet:sepCharSet].length)
                            keywords = [keywordsString componentsSeparatedByCharactersInSet:sepCharSet trimWhitespace:YES];
						else
                            keywords = @[keywordsString];
						for (i = 0; i < [keywords count] && (numWords == 0 || i < numWords); i++) {
                            keyword = [[keywords objectAtIndex:i] stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceCharacterSet]]; 
                            keyword = [self stringByStrictlySanitizingString:keyword forField:fieldName]; 
							if (NO == [slash isEqualToString:@"/"])
								keyword = [keyword stringByReplacingCharactersInSet:slashCharSet withString:slash];
							if (i > 0 && [NSString isEmptyString:keyword] == NO && [NSString isEmptyString:sep] == NO)
                                [parsedStr appendString:sep]; 
                            [parsedStr appendString:keyword]; 
						}
					}
					break;
				}
                case 'l':
				{
                	// old filename without extension
					NSString *filename = nil;
                    if (file)
						filename = [[file URL] path];
                    else if ([fieldName isLocalFileField])
						filename = [[pub localFileURLForField:fieldName] path];
					else
						filename = [[pub localFileURLForField:BDSKLocalUrlString] path];
					if (filename != nil) {
						filename = [[filename lastPathComponent] stringByDeletingPathExtension];
						filename = [self stringBySanitizingString:filename forField:fieldName]; 
						[parsedStr appendString:filename];
					}
					break;
				}
                case 'L':
				{
                	// old filename with extension
					NSString *filename = nil;
                    if (file)
						filename = [[file URL] path];
                    else if ([fieldName isLocalFileField])
						filename = [[pub localFileURLForField:fieldName] path];
					else
						filename = [[pub localFileURLForField:BDSKLocalUrlString] path];
					if (filename != nil) {
						filename = [filename lastPathComponent];
						filename = [self stringBySanitizingString:filename forField:fieldName]; 
						[parsedStr appendString:filename];
					}
					break;
				}
                case 'e':
				{
                	// old file extension
					NSString *filename = nil;
                    if (file)
						filename = [[file URL] path];
                    else if ([fieldName isLocalFileField])
						filename = [[pub localFileURLForField:fieldName] path];
					else
						filename = [[pub localFileURLForField:BDSKLocalUrlString] path];
					if (filename != nil) {
						filename = [filename pathExtension];
						if (NO == [filename isEqualToString:@""]) {
							filename = [self stringBySanitizingString:filename forField:fieldName]; 
							[parsedStr appendFormat:@".%@", filename];
						}
					}
					break;
				}
                case 'E':
				{
                	// old file extension without period
                    NSString *defaultExt = @"";
					scanOptArg(scanner, &defaultExt, NULL);
					NSString *filename = nil;
                    if (file)
						filename = [[file URL] path];
                    else if ([fieldName isLocalFileField])
						filename = [[pub localFileURLForField:fieldName] path];
					else
						filename = [[pub localFileURLForField:BDSKLocalUrlString] path];
                    filename = [filename pathExtension];
                    if ([NSString isEmptyString:filename])
                        filename = defaultExt;
                    if (NO == [filename isEqualToString:@""]) {
                        filename = [self stringBySanitizingString:filename forField:fieldName]; 
                        [parsedStr appendString:filename];
					}
					break;
				}
                case 'b':
				{
                	// document filename
					NSString *filename = [[[[pub owner] fileURL] lastPathComponent] stringByDeletingPathExtension];
					if (filename != nil) {
						filename = [self stringBySanitizingString:filename forField:fieldName]; 
						[parsedStr appendString:filename];
					}
					break;
				}
                case 'f':
				{
                	// arbitrary field
                    NSString *key = nil;
                    NSString *value = nil;
                    NSString *slash = (isLocalFile) ? @"-" : @"/";
                    NSUInteger numChars = 0;
					if ([scanner scanString:@"{" intoString:NULL] &&
						[scanner scanUpToString:@"}" intoString:&key] &&
						[scanner scanString:@"}" intoString:NULL]) {
						// look for [slash]
						scanOptArg(scanner, &slash, NULL);
                        
						if (NO == [scanner scanUnsignedInteger:&numChars]) numChars = 0;
                        if (NO == isCiteKey && [key isEqualToString:BDSKCiteKeyString]) {
                            value = [pub citeKey];
                        } else if ([fieldName isEqualToString:BDSKContainerString]) {
                            value = [pub container];
                        } else {
							value = [pub stringValueOfField:key];
						}
						if ([NSString isEmptyString:value] == NO) {
							value = [self stringByStrictlySanitizingString:value forField:fieldName];
							if (NO == [slash isEqualToString:@"/"])
								value = [value stringByReplacingCharactersInSet:slashCharSet withString:slash];
							if (numChars > 0 && [value length] > numChars) {
								[parsedStr appendString:[value substringToIndex:numChars]];
							} else {
								[parsedStr appendString:value];
							}
						}
					}
					else {
						NSLog(@"Missing {'field'} after format specifier %%f in format.");
					}
					break;
				}
                case 'w':
				{
                	// words
                    NSString *key = nil;
                    NSString *sepChars = @" ";
                    NSString *slash = (isLocalFile) ? @"-" : @"/";
                    NSString *sep = nil;
                    if ([scanner scanString:@"{" intoString:NULL] &&
						[scanner scanUpToString:@"}" intoString:&key] &&
						[scanner scanString:@"}" intoString:NULL]) {
                        // look for [sep chars], [slash], and [sep]
                        scanOptArg(scanner, &sepChars, NULL) && scanOptArg(scanner, &slash, NULL) && scanOptArg(scanner, &sep, NULL);
                        if ([NSString isEmptyString:sepChars])
                            sepChars = @" ";
                        NSString *wordsString = [pub stringValueOfField:key];
                        NSUInteger i, numWords = 0;
                        if (NO == [scanner scanUnsignedInteger:&numWords]) numWords = 0;
                        if ([NSString isEmptyString:wordsString] == NO) {
                            NSMutableArray *words = [NSMutableArray array];
                            NSString *word;
                            // split the word string using the same methodology as addString:forCompletionEntry:, treating sepChars as possible dividers
                            NSCharacterSet *sepCharSet = [NSCharacterSet characterSetWithCharactersInString:sepChars];
                            NSRange wordPunctuationRange = [wordsString rangeOfCharacterFromSet:sepCharSet];
                            if (wordPunctuationRange.location != NSNotFound) {
                                NSScanner *wordScanner = [NSScanner scannerWithString:wordsString];
                                [wordScanner setCharactersToBeSkipped:nil];
                                
                                while (NO == [wordScanner isAtEnd]) {
                                    if ([wordScanner scanUpToCharactersFromSet:sepCharSet intoString:&word])
                                        [words addObject:word];
                                    [wordScanner scanCharactersFromSet:sepCharSet intoString:nil];
                                }
                            } else {
                                [words addObject:wordsString];
                            }
                            for (i = 0; i < [words count] && (numWords == 0 || i < numWords); i++) { 
                                word = [[words objectAtIndex:i] stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceCharacterSet]]; 
                                word = [self stringByStrictlySanitizingString:word forField:fieldName]; 
                                if (NO == [slash isEqualToString:@"/"])
                                    word = [word stringByReplacingCharactersInSet:slashCharSet withString:slash];
                                if (i > 0 && [NSString isEmptyString:word] == NO && [NSString isEmptyString:sep] == NO)
                                    [parsedStr appendString:sep]; 
                                [parsedStr appendString:word]; 
                            }
                        }
					}
					else {
						NSLog(@"Missing {'field'} after format specifier %%w in format.");
					}
					break;
				}
                case 'c':
				{
                	// This handles acronym specifiers of the form %c{FieldName}
					NSString *key = nil;
                    NSString *value = nil;
                    NSUInteger smallWordLength = 3;
                    if ([scanner scanString:@"{" intoString:NULL] &&
						[scanner scanUpToString:@"}" intoString:&key] &&
						[scanner scanString:@"}" intoString:NULL]) {
						if (NO == [scanner scanUnsignedInteger:&smallWordLength]) smallWordLength = 3;
				
						value = [[pub stringValueOfField:key] acronymValueIgnoringWordLength:smallWordLength];
						value = [self stringByStrictlySanitizingString:value forField:fieldName];
						[parsedStr appendString:value];
					}
					else {
						NSLog(@"Missing {'field'} after format specifier %%c in format.");
					}
					break;
				}
                case 's':
				{
                	// arbitrary boolean or tri-value field
                    NSString *key = nil;
                    NSString *yesValue = @"";
                    NSString *noValue = @"";
                    NSString *mixedValue = @"";
                    NSUInteger numChars = 0;
                    NSInteger intValue = 0;
                    NSString *value = nil;
					if ([scanner scanString:@"{" intoString:NULL] &&
						[scanner scanUpToString:@"}" intoString:&key] &&
						[scanner scanString:@"}" intoString:NULL]) {
						// look for [yes value]m, [no value], and [mixed value]
                        scanOptArg(scanner, &yesValue, NULL) && scanOptArg(scanner, &noValue, NULL) && scanOptArg(scanner, &mixedValue, NULL);
						if (NO == [scanner scanUnsignedInteger:&numChars]) numChars = 0;
                        intValue = [pub integerValueOfField:key];
                        value = (intValue == 0 ? noValue : (intValue == 1 ? yesValue : mixedValue));
                        if (numChars > 0 && [value length] > numChars) {
                            [parsedStr appendString:[value substringToIndex:numChars]];
                        } else {
                            [parsedStr appendString:value];
                        }
					}
					else {
						NSLog(@"Missing {'field'} after format specifier %%s in format.");
					}
					break;
				}
                case 'i':
				{
                	// arbitrary document info
                    NSString *key = nil;
                    NSString *value = nil;
                    NSUInteger numChars = 0;
					if ([scanner scanString:@"{" intoString:NULL] &&
						[scanner scanUpToString:@"}" intoString:&key] &&
						[scanner scanString:@"}" intoString:NULL]) {
					
						if (NO == [scanner scanUnsignedInteger:&numChars]) numChars = 0;
                        value = [[pub owner] documentInfoForKey:key];
						if ([NSString isEmptyString:value] == NO) {
							value = [self stringByStrictlySanitizingString:value forField:fieldName];
							if (numChars > 0 && [value length] > numChars) {
								[parsedStr appendString:[value substringToIndex:numChars]];
							} else {
								[parsedStr appendString:value];
							}
						}
					}
					else {
						NSLog(@"Missing {'key'} after format specifier %%i in format.");
					}
					break;
				}
                case 'r':
				{
                	// random lowercase letters
					NSUInteger numChars = 1;
                    if (NO == [scanner scanUnsignedInteger:&numChars]) numChars = 1;
					while (numChars-- > 0) {
						[parsedStr appendFormat:@"%c",'a' + (char)(rand() % 26)];
					}
					break;
				}
                case 'R':
				{
                	// random uppercase letters
					NSUInteger numChars = 1;
					if (NO == [scanner scanUnsignedInteger:&numChars]) numChars = 1;
					while (numChars-- > 0) {
						[parsedStr appendFormat:@"%c",'A' + (char)(rand() % 26)];
					}
					break;
				}
                case 'd':
				{
                	// random digits
					NSUInteger numChars = 1;
					if (NO == [scanner scanUnsignedInteger:&numChars]) numChars = 1;
					while (numChars-- > 0) {
						[parsedStr appendFormat:@"%ld",(long)(rand() % 10)];
					}
					break;
				}
                case '0':
				case '1':
				case '2':
				case '3':
				case '4':
				case '5':
				case '6':
				case '7':
				case '8':
				case '9':
				case '%':
				case '[':
				case ']':
				case '-':
				{
                	// escaped character
					[parsedStr appendCharacter:specifier];
					break;
				}
                case 'u':
				case 'U':
				case 'n':
				{
                	// unique characters, these may only occur once
					if (uniqueSpecifier == 0) {
						uniqueSpecifier = specifier;
                        baseParsedStr = parsedStr;
                        scanOptArg(scanner, &uniquePrefix, NULL) && scanOptArg(scanner, &uniqueSuffix, NULL);
						if (NO == [scanner scanUnsignedInteger:&uniqueNumber]) uniqueNumber = 1;
                        // prefix/suffix useful only for n=0
                        // unique generator assumes them to be nil otherwise
                        // interpreted as field to hash when n>0
                        if ([uniquePrefix length] == 0)
                            uniquePrefix = nil;
                        else if (uniqueNumber > 0)
                            uniquePrefix = [uniquePrefix fieldName];
                        if ([uniqueSuffix length] == 0)
                            uniqueSuffix = nil;
                        else if (uniqueNumber > 0)
                            uniqueSuffix = [uniqueSuffix fieldName];
                        parsedStr = [NSMutableString string];
                        isUniversal = uniqueNumber == 2 && [format hasPrefix:@"%a1:%Y%u["];
					}
					else {
						NSLog(@"Specifier %%%C can only be used once in the format.", specifier);
					}
					break;
				}
                default: 
					NSLog(@"Unknown format specifier %%%C in format.", specifier);
			}
		}
	}
	
    if ((isCiteKey && [[NSUserDefaults standardUserDefaults] boolForKey:BDSKCiteKeyLowercaseKey]) ||
        (isLocalFile && [[NSUserDefaults standardUserDefaults] boolForKey:BDSKLocalFileLowercaseKey])) {
        [parsedStr setString:[parsedStr lowercaseString]];
        baseParsedStr = [baseParsedStr lowercaseString];
        if (uniqueSpecifier == 'U')
            uniqueSpecifier = 'u';
    }
	
    if (isLocalFile) {
        papersFolderURL = [self folderURLForFilingPapersFromDocumentAtURL:[[pub owner] fileURL]];
        while ([baseParsedStr hasPrefix:@"/"])
            baseParsedStr = [baseParsedStr substringFromIndex:1];
    }
    
    // make sure we don't return an empty string for cite key or local file
    if ([NSString isEmptyString:parsedStr] && [NSString isEmptyString:baseParsedStr] && uniqueSpecifier == 0) {
        uniqueSpecifier = 'n';
        baseParsedStr = @"";
    }
    
	if (uniqueSpecifier != 0) {
        NSRange charRange = NSMakeRange(0, 0);
		switch (uniqueSpecifier) {
			case 'u': charRange = NSMakeRange('a', 26); break;
			case 'U': charRange = NSMakeRange('A', 26); break;
			case 'n': charRange = NSMakeRange('0', 10); break;
		}
        
        NSURL *resolvedPapersFolderURL = nil;
        NSString *currentStr = nil;
        if (isLocalFile) {
            // we need to resolve aliases in the papers folder to be able to check for existing files
            resolvedPapersFolderURL = [papersFolderURL fileURLByResolvingAliases] ?: papersFolderURL;
            if (file)
                currentStr = [[file URL] path];
            else
                currentStr = [[pub localFileURLForField:fieldName] path];
            if ([currentStr hasPrefix:[[papersFolderURL path] stringByAppendingString:@"/"]])
                currentStr = [currentStr substringFromIndex:[[papersFolderURL path] length] + 1];
            else if (file && [currentStr hasPrefix:[[resolvedPapersFolderURL path] stringByAppendingString:@"/"]])
                currentStr = [currentStr substringFromIndex:[[resolvedPapersFolderURL path] length] + 1];
            else
                currentStr = nil;
        } else if (isCiteKey) {
            currentStr = validCiteKey([pub citeKey], pub);
        } else {
            currentStr = [pub stringValueOfField:fieldName];
        }
        
        if ([self currentString:currentStr
                  matchesString:baseParsedStr
                     endingWith:parsedStr
               addingCharacters:uniqueNumber
                      fromRange:charRange
                         prefix:uniqueNumber > 0 ? nil : uniquePrefix
                         suffix:uniqueNumber > 0 ? nil : uniqueSuffix]) {
            [parsedStr setString:currentStr];
        } else {
            NSString *(^validator)(NSString *);
            if (isCiteKey)
                validator = ^(NSString *str){ return validCiteKey(str, pub); };
            else if (isLocalFile)
                validator = ^(NSString *str){ return [NSString isEmptyString:str] || [[papersFolderURL URLByAppendingPathComponent:str isDirectory:NO] checkResourceIsReachableAndReturnError:NULL] ? nil : str; };
            else
                validator = ^(NSString *str){ return [NSString isEmptyString:str] ? nil : str; };
            
            NSUInteger hash = NSNotFound;
            if (uniqueNumber > 0 && (uniquePrefix || uniqueSuffix)) {
                hash = hashedField(pub, uniquePrefix ?: uniqueSuffix, isUniversal);
                if (hash == NSNotFound && uniquePrefix && uniqueSuffix)
                    hash = hashedField(pub, uniqueSuffix, isUniversal);
                uniquePrefix = uniqueSuffix = nil;
            }
            
            [parsedStr setString:[self uniqueString:baseParsedStr
                                         endingWith:parsedStr
                                   addingCharacters:uniqueNumber
                                          fromRange:charRange
                                             prefix:uniquePrefix
                                             suffix:uniqueSuffix
                                               hash:hash
                                          validator:validator]];
        }
	}
	
	return isLocalFile ? [[papersFolderURL URLByAppendingPathComponent:parsedStr isDirectory:NO] path] : parsedStr;
}

static inline NSString *fullString(NSString *baseStr, NSString *endStr, char *chars) {
    NSMutableString *s = [NSMutableString stringWithString:baseStr];
    [s appendFormat:@"%s", chars];
    [s appendString:endStr];
    return s;
}

// returns a 'valid' string rather than a 'unique' one
+ (NSString *)uniqueString:(NSString *)baseStr
                endingWith:(NSString *)endStr
          addingCharacters:(NSUInteger)number
                 fromRange:(NSRange)charRange
                    prefix:(NSString *)prefix
                    suffix:(NSString *)suffix
                      hash:(NSUInteger)hash
                 validator:(NSString *(^)(NSString *))validator {
    NSUInteger n;
    NSString *uniqueStr;
    char fallback[number + 1];
    memset(fallback, '\0', number + 1);
    
    if (number == 0) {
        // first try without unique characters and prefix/suffix
        if ((uniqueStr = validator([baseStr stringByAppendingString:endStr])))
            return uniqueStr;
        if (prefix) baseStr = [baseStr stringByAppendingString:prefix];
        if (suffix) endStr = [suffix stringByAppendingString:endStr];
    } else if (hash != NSNotFound) {
        // first try unique characters based on the hashed field, to get a deterministic value
        // consistent with the universal cite key of Papers 2 and 3
        for (n = number; n > 0; n--, hash /= charRange.length)
            fallback[n - 1] = charRange.location + (hash % charRange.length);
        if ((uniqueStr = validator(fullString(baseStr, endStr, fallback))))
            return uniqueStr;
    } else {
        memset(fallback, NSMaxRange(charRange) - 1, number);
    }
    
    // run along characters to find one that is unique
    n = MAX(number, 1);
    do {
        char chs[n + 1], *chars = chs;
        memset(chs, '\0', n + 1);
        
        __weak __block NSString *(^weakUniqueString)(NSUInteger);
        NSString *(^uniqueString)(NSUInteger) = ^NSString *(NSUInteger i) {
            if (i < n) {
                char c;
                for (c = charRange.location; c < (char)NSMaxRange(charRange); c++) {
                    if (number == 0 && i == 0 && c == '0') continue;
                    chars[i] = c;
                    NSString *str = weakUniqueString(i + 1);
                    if (str) return str;
                }
                return nil;
            } else {
                return validator(fullString(baseStr, endStr, chars));
            }
        };
        weakUniqueString = uniqueString;
        
        if ((uniqueStr = uniqueString(0)))
            return uniqueStr;
        n++;
    } while (number == 0);
    
    // we did not find a unique one, so just use the hash value or the final try
    return fullString(baseStr, endStr, fallback);
}

+ (BOOL)currentString:(NSString *)currentStr
        matchesString:(NSString *)baseStr
           endingWith:(NSString *)endStr
     addingCharacters:(NSUInteger)number
            fromRange:(NSRange)charRange
               prefix:(NSString *)prefix
               suffix:(NSString *)suffix {
    NSUInteger startLength = [baseStr length];
    NSUInteger endLength = [endStr length];
    NSUInteger currentLength = [currentStr length];
    
    if (currentLength == 0 || currentLength < startLength + endLength)
        return NO;
    
    currentLength -= startLength + endLength;
    
    if (number > 0 && currentLength != number)
        return NO;
    if (startLength > 0 && [currentStr hasPrefix:baseStr] == NO)
        return NO;
    if (endLength > 0 && [currentStr hasSuffix:endStr] == NO)
        return NO;
    if (number == 0 && currentLength == 0)
        return YES;
    
    NSString *currentUnique = [currentStr substringWithRange:NSMakeRange(startLength, currentLength)];
    NSUInteger prefixLength = [prefix length];
    NSUInteger suffixLength = [suffix length];
    if (prefixLength > 0) {
        if ([currentUnique hasPrefix:prefix] == NO)
            return NO;
        currentUnique = [currentUnique substringFromIndex:prefixLength];
    }
    if (suffixLength > 0) {
        if ([currentUnique hasSuffix:suffix] == NO)
            return NO;
        currentUnique = [currentUnique substringToIndex:currentLength - prefixLength - suffixLength];
    }
    
    NSUInteger i, iMax = [currentUnique length];
    for (i = 0; i < iMax; i++) {
        if (NSLocationInRange([currentUnique characterAtIndex:i], charRange) == NO)
            return NO;
    }
    return YES;
}

+ (NSString *)stringBySanitizingString:(NSString *)string forField:(NSString *)fieldName
{
	NSCharacterSet *invalidCharSet = [[BDSKTypeManager sharedManager] invalidCharactersForField:fieldName];
    NSString *newString = nil;

	if ([fieldName isEqualToString:BDSKCiteKeyString]) {
		
		if ([NSString isEmptyString:string]) {
			return @"";
		}
		newString = [string stringByDeTeXifyingString];
        newString = [string stringByReplacingComposedCharacters];
		newString = [newString stringByReplacingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]
													 withString:@"-"];
		newString = [newString stringByReplacingCharactersInSet:invalidCharSet withString:@""];
		
		return newString;
	}
	else if ([fieldName isGeneralLocalFileField]) {
		
		if ([NSString isEmptyString:string]) {
			return @"";
		}
		newString = [string stringByDeTeXifyingString];
		newString = [newString stringByReplacingCharactersInSet:invalidCharSet withString:@""];
		
		return newString;
	}
	else if ([fieldName isGeneralRemoteURLField]) {
		
		if ([NSString isEmptyString:string]) {
			return @"";
		}
		newString = [string stringByDeTeXifyingString];
        newString = [string stringByReplacingComposedCharacters];
		newString = [newString stringByReplacingCharactersInSet:invalidCharSet withString:@""];
		
		return newString;
	}
	else {
		newString = [string stringByReplacingCharactersInSet:invalidCharSet withString:@""];
		return newString;
	}
}

+ (NSString *)stringByStrictlySanitizingString:(NSString *)string forField:(NSString *)fieldName
{
    if ([NSString isEmptyString:string])
        return @"";
    
	NSCharacterSet *invalidCharSet = [[BDSKTypeManager sharedManager] strictInvalidCharactersForField:fieldName];
    NSString *newString = nil;
	NSInteger cleanOption = 0;

	if ([fieldName isEqualToString:BDSKCiteKeyString]) {
		cleanOption = [[NSUserDefaults standardUserDefaults] integerForKey:BDSKCiteKeyCleanOptionKey];
		
		newString = [string stringByDeTeXifyingString];
		if (cleanOption == 1) {
			newString = [newString stringByRemovingCurlyBraces];
		} else if (cleanOption == 2) {
			newString = [newString stringByRemovingTeX];
		}
        newString = [newString stringByReplacingComposedCharacters];
		newString = [newString stringByReplacingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]
													 withString:@"-"];
		newString = [newString lossyASCIIString];
		newString = [newString stringByReplacingCharactersInSet:invalidCharSet withString:@""];
	}
	else if ([fieldName isGeneralLocalFileField]) {
		cleanOption = [[NSUserDefaults standardUserDefaults] integerForKey:BDSKLocalFileCleanOptionKey];
		
		if (cleanOption >= 3)
			invalidCharSet = [[BDSKTypeManager sharedManager] veryStrictInvalidCharactersForField:fieldName];
		
        newString = [string stringByDeTeXifyingString];
        if (cleanOption == 1) {
            newString = [newString stringByRemovingCurlyBraces];
        } else if (cleanOption >= 2) {
            newString = [newString stringByRemovingTeX];
            if (cleanOption == 4)
                newString = [newString lossyASCIIString];
        }
        newString = [newString stringByReplacingCharactersInSet:invalidCharSet withString:@""];
	}
	else if ([fieldName isGeneralRemoteURLField]) {
        newString = [string stringByDeTeXifyingString];
        newString = [newString lossyASCIIString];
        newString = [newString stringByRemovingTeX];
        newString = [string stringByReplacingComposedCharacters];
        newString = [newString stringByReplacingCharactersInSet:invalidCharSet withString:@""];
	}
	else {
		newString = [string stringByReplacingCharactersInSet:invalidCharSet withString:@""];
	}
    return newString;
}

+ (BOOL)validateFormat:(NSString **)formatString forField:(NSString *)fieldName error:(NSString **)error
{
	return [self validateFormat:formatString attributedFormat:NULL forField:fieldName error:error];
}

#define AppendStringToFormatStrings(s, attr) \
	[sanitizedFormatString appendString:s]; \
	[attrString appendString:s attributes:attr]; \
	location = [scanner scanLocation];
#define AddKernToFormatString \
    if ([attrString length]) [attrString addAttribute:NSKernAttributeName value:[NSNumber numberWithDouble:2.0] range:NSMakeRange([attrString length] - 1, 1)]

+ (BOOL)validateFormat:(NSString **)formatString attributedFormat:(NSAttributedString **)attrFormatString forField:(NSString *)fieldName error:(NSString **)error
{
	NSCharacterSet *invalidCharSet = [[BDSKTypeManager sharedManager] invalidCharactersForField:fieldName];
	NSCharacterSet *digitCharSet = [NSCharacterSet decimalDigitCharacterSet];
	NSScanner *scanner = [NSScanner scannerWithString:*formatString];
	NSMutableString *sanitizedFormatString = [[NSMutableString alloc] init];
	NSString *string = nil;
	unichar specifier;
	BOOL foundUnique = NO;
	NSMutableAttributedString *attrString = nil;
	NSString *errorMsg = nil;
	NSUInteger location = 0;
	
	if (attrFormatString != NULL)
		attrString = [[NSMutableAttributedString alloc] init];
	
	[scanner setCharactersToBeSkipped:nil];
	
	while (NO == [scanner isAtEnd]) {
		
		// scan non-specifier parts
		if ([scanner scanUpToString:@"%" intoString:&string]) {
			string = [self stringBySanitizingString:string forField:fieldName];
            AddKernToFormatString;
			AppendStringToFormatStrings(string, textAttr);
		}
		if (NO == [scanner scanString:@"%" intoString: NULL]) { // we're at the end, so done
			break;
		}
		
		// found %, so now there should be a specifier char
		if (NO == [scanner scanCharacter:&specifier]) {
			errorMsg = NSLocalizedString(@"Empty specifier % at end of format.", @"Error description");
			break;
		}
		
		// see if it is a valid specifier
		if (NO == [validSpecifierChars characterIsMember:specifier]) {
			errorMsg = [NSString stringWithFormat:NSLocalizedString(@"Invalid specifier %%%C in format.", @"Error description"), specifier];
			break;
		}
		else if ([validEscapeSpecifierChars characterIsMember:specifier] && [invalidCharSet characterIsMember:specifier]) {
			errorMsg = [NSString stringWithFormat: NSLocalizedString(@"Invalid escape specifier %%%C in format.", @"Error description"), specifier];
			break;
		}
		else if ([validUniqueSpecifierChars characterIsMember:specifier]) {
			if (foundUnique) { // a second 'unique' specifier was found
				errorMsg = [NSString stringWithFormat: NSLocalizedString(@"Unique specifier %%%C can appear only once in format.", @"Error description"), specifier];
				break;
			}
			foundUnique = YES;
		}
		else if ([validLocalFileSpecifierChars characterIsMember:specifier] && [fieldName isGeneralLocalFileField] == NO) {
			errorMsg = [NSString stringWithFormat: NSLocalizedString(@"Specifier %%%C is only valid in format for local file.", @"Error description"), specifier];
			break;
		}
		string = [NSString stringWithFormat:@"%%%C", specifier];
        AddKernToFormatString;
		AppendStringToFormatStrings(string, specAttr);
		
		// check compulsory argument
		if ([validArgSpecifierChars characterIsMember:specifier]) {
			if ( [scanner isAtEnd] || 
				 NO == [scanner scanString:@"{" intoString: NULL] ||
				 NO == [scanner scanUpToString:@"}" intoString:&string] ||
				 NO == [scanner scanString:@"}" intoString:NULL]) {
				errorMsg = [NSString stringWithFormat: NSLocalizedString(@"Specifier %%%C must be followed by a {'field'} name.", @"Error description"), specifier];
				break;
			}
            if ([string isCaseInsensitiveEqual:BDSKCiteKeyString] || [string isCaseInsensitiveEqual:@"Cite-Key"] || [string isCaseInsensitiveEqual:@"Citekey"])
				string = BDSKCiteKeyString;
			else if ([string isCaseInsensitiveEqual:BDSKPubTypeString])
				string = BDSKPubTypeString;
            else
                string = [[self stringBySanitizingString:string forField:BDSKCiteKeyString] fieldName]; // cite-key sanitization is strict, so we use that for fieldnames
			AppendStringToFormatStrings(@"{", specAttr);
			AppendStringToFormatStrings(string, argAttr);
			AppendStringToFormatStrings(@"}", specAttr);
		}
		
		// check optional arguments
		if ([validOptArgSpecifierChars characterIsMember:specifier]) {
			if (NO == [scanner isAtEnd]) {
				NSInteger i, numOpts = ([validOptArg3SpecifierChars characterIsMember:specifier] ? 3 : [validOptArg2SpecifierChars characterIsMember:specifier] ? 2 : 1);
				for (i = 0; i < numOpts && [scanner scanString:@"[" intoString: NULL]; i++) {
                    NSMutableString *optArgString = [NSMutableString string];
                    while (YES) {
                        if ([scanner scanUpToCharactersFromSet:optArgStopChars intoString:&string]) {
                            if (specifier != 'w' || i > 0)
                                string = [self stringBySanitizingString:string forField:fieldName];
                            [optArgString appendString:string];
                        }
                        if ([scanner scanString:@"%" intoString:NULL] == NO)
                            break;
                        unichar escapeChar;
                        if ([scanner scanCharacter:&escapeChar] == NO) {
                            errorMsg = NSLocalizedString(@"Empty specifier % at end of format.", @"Error description");
                            break;
                        }
                        else if ([validEscapeSpecifierChars characterIsMember:escapeChar] == NO) {
                            errorMsg = [NSString stringWithFormat:NSLocalizedString(@"Invalid specifier %%%C in format.", @"Error description"), escapeChar];
                            break;
                        }
                        else if ([invalidCharSet characterIsMember:escapeChar]) {
                            errorMsg = [NSString stringWithFormat: NSLocalizedString(@"Invalid escape specifier %%%C in format.", @"Error description"), escapeChar];
                            break;
                        }
                        [optArgString appendFormat:@"%%%C", escapeChar];
                    }
                    if (errorMsg != nil)
                        break;
					if (NO == [scanner scanString:@"]" intoString:NULL]) {
						errorMsg = [NSString stringWithFormat: NSLocalizedString(@"Missing \"]\" after specifier %%%C.", @"Error description"), specifier];
						break;
					}
					AppendStringToFormatStrings(@"[", paramAttr);
					AppendStringToFormatStrings(optArgString, paramTextAttr);
					AppendStringToFormatStrings(@"]", paramAttr);
				}
				if (errorMsg != nil)
					break;
			}
		}
		
		// check numeric optional parameters
		if ([validParamSpecifierChars characterIsMember:specifier]) {
            if ([validAuthorSpecifierChars characterIsMember:specifier] && [scanner scanString:@"-" intoString:NULL]) {
                if ([scanner scanCharactersFromSet:digitCharSet intoString:&string]) {
                    AppendStringToFormatStrings(@"-", paramAttr);
                    AppendStringToFormatStrings(string, paramAttr);
                } else {
                    [scanner setScanLocation:[scanner scanLocation] - 1];
                }
            } else if ([scanner scanCharactersFromSet:digitCharSet intoString:&string]) {
                AppendStringToFormatStrings(string, paramAttr);
            }
		}
	}
	
    if (foundUnique == NO && [fieldName isEqualToString:BDSKLocalFileString] && errorMsg == nil)
        errorMsg = NSLocalizedString(@"Format for local file requires a unique specifier to ensure unique file names (%u, %U or %n).", @"Error description");
    
	if (errorMsg == nil) {
		// change formatString
		*formatString = [sanitizedFormatString copy];
	} else {
		// there were errors. Don't change formatString, but append the rest to the attributed format
		if (attrString != nil && location < [*formatString length]) {
			string = [*formatString substringFromIndex:location];
            AddKernToFormatString;
			AppendStringToFormatStrings(string, errorAttr);
		}
		if (error != NULL)
			*error = errorMsg;
	}
    if (attrString != nil)  {
        [attrString addAttribute:NSParagraphStyleAttributeName value:[NSParagraphStyle defaultClippingParagraphStyle] range:NSMakeRange(0, [attrString length])];
        [attrString fixAttributesInRange:NSMakeRange(0, [attrString length])];
		*attrFormatString = attrString;
    }
    
	return (errorMsg == nil);
}

+ (NSArray *)requiredFieldsForFormat:(NSString *)formatString
{
	NSMutableArray *arr = [NSMutableArray arrayWithCapacity:3];
    NSUInteger i = 0, j, l = [formatString length];
    
	while (i != NSNotFound && i < l) {
		i = NSMaxRange([formatString rangeOfString:@"%" options:0 range:NSMakeRange(i, l - i)]);
        if (i == NSNotFound || i >= l) break;
        switch ([formatString characterAtIndex:i]) {
			case 'a':
			case 'A':
				[arr addObject:BDSKAuthorString];
				break;
			case 'p':
			case 'P':
				[arr addObject:BDSKAuthorEditorString];
				break;
			case 't':
			case 'T':
				[arr addObject:BDSKTitleString];
				break;
			case 'y':
			case 'Y':
				[arr addObject:BDSKYearString];
				break;
			case 'm':
				[arr addObject:BDSKMonthString];
				break;
			case 'l':
			case 'L':
			case 'e':
			case 'E':
				[arr addObject:BDSKLocalFileString];
				break;
			case 'b':
				[arr addObject:@"Document Filename"];
				break;
            case 'k':
                [arr addObject:BDSKKeywordsString];
                break;
			case 'f':
            case 'w':
            case 'c':
                j = [formatString rangeOfString:@"}" options:0 range:NSMakeRange(i, l - i)].location;
                if (j != NSNotFound && j > i + 2)
                    [arr addObject:[formatString substringWithRange:NSMakeRange(i + 2, j - i - 2)]];
                break;
			case 'i':
                j = [formatString rangeOfString:@"}" options:0 range:NSMakeRange(i, l - i)].location;
                if (j != NSNotFound && j > i + 2)
                    [arr addObject:[@"Document: " stringByAppendingString:[formatString substringWithRange:NSMakeRange(i + 2, j - i - 2)]]];
				break;
            default:
                break;
		}
        i++;
	}
	return arr;
}

+ (NSURL *)folderURLForFilingPapersFromDocumentAtURL:(NSURL *)fileURL {
	NSString *papersFolderPath = [[NSUserDefaults standardUserDefaults] stringForKey:BDSKPapersFolderPathKey];
	if ([NSString isEmptyString:papersFolderPath])
		papersFolderPath = [[fileURL path] stringByDeletingLastPathComponent];
	if ([NSString isEmptyString:papersFolderPath])
		papersFolderPath = NSHomeDirectory();
    return [NSURL fileURLWithPath:[papersFolderPath stringByExpandingTildeInPath] isDirectory:YES];
}

static NSString *validCiteKey(NSString *key, id <BDSKParseableItem> pub) {
    if ([NSString isEmptyString:key])
        return nil;
    NSArray *items = [[[pub owner] publications] itemsForCiteKey:key];
    if ([items count] == 0)
        return key;
    if ([items count] == 1 && [items firstObject] == pub)
        return key;
    return nil;
}

static NSUInteger hashedField(id<BDSKParseableItem> pub, NSString *field, BOOL isUniversal) {
    NSString *string = nil;
    
    if ([field isEqualToString:BDSKDoiString]) {
        string = [pub stringValueOfField:BDSKDoiString];
        BOOL isURL = [string rangeOfString:@"://"].location != NSNotFound;
        NSUInteger i = [string rangeOfString:@"10."].location;
        if (i == NSNotFound)
            return NSNotFound;
        string = [string substringFromIndex:i];
        if (isURL)
            string = [string stringByRemovingPercentEncoding];
    } else {
        if ([field isEqualToString:BDSKTitleString])
            string = [pub title];
        else
            string = [pub stringValueOfField:field];
        if ([NSString isEmptyString:string])
            return NSNotFound;
        static NSCharacterSet *specialCharSet = nil;
        static NSCharacterSet *ignoredCharSet = nil;
        if (specialCharSet == nil) {
            specialCharSet = [NSCharacterSet characterSetWithCharactersInString:@"_-=/|.{}"];
            NSMutableCharacterSet *tmpSet = [NSMutableCharacterSet characterSetWithCharactersInString:@" "];
            [tmpSet addCharactersInRange:NSMakeRange('a', 26)];
            [tmpSet addCharactersInRange:NSMakeRange('A', 26)];
            [tmpSet addCharactersInRange:NSMakeRange('0', 10)];
            [tmpSet invert];
            ignoredCharSet = [tmpSet copy];
        }
        
        // normalize the title lowercasing and stripping special character and accents
        string = [string lowercaseString];
        string = [string stringByReplacingComposedCharacters];
        string = [string stringByReplacingCharactersInSet:specialCharSet withString:@" "];
        string = [string stringByDeletingCharactersInSet:ignoredCharSet];
        string = [string stringByCollapsingWhitespaceAndRemovingSurroundingWhitespace];
    }
    
    if ([NSString isEmptyString:string])
        return NSNotFound;
    
    NSData *data = [string dataUsingEncoding:NSUTF8StringEncoding];
    NSUInteger hash = crc32(0, [data bytes], [data length]);
    
    // try to reproduce Paper's universal cite key for doi or title
    if (isUniversal && ([field isEqualToString:BDSKTitleString] || [field isEqualToString:BDSKDoiString]))
        hash = (hash % 26) + 26 * ([field isEqualToString:BDSKDoiString] ? 1 + ((hash / 26) % 10) : 19 + ((hash / 26) % 4));
    
    return hash;
}

static BOOL scanOptArg(NSScanner *scanner, NSString **result, BOOL *lastCharEscaped) {
    if ([scanner scanString:@"[" intoString:NULL] == NO)
        return NO;
    
    NSMutableString *tmpString = nil;
    NSString *string = nil;
    unichar escapeChar;
    BOOL wasEscaped = NO;
    while (YES) {
        if ([scanner scanUpToCharactersFromSet:optArgStopChars intoString:&string] && tmpString != nil) {
            [tmpString appendString:string];
            wasEscaped = NO;
        }
        if ([scanner scanString:@"%" intoString:NULL] == NO || [scanner scanCharacter:&escapeChar] == NO)
            break;
        if (tmpString == nil)
            tmpString = [NSMutableString stringWithString:string ?: @""];
        [tmpString appendCharacter:escapeChar];
        wasEscaped = YES;
    }
    if (tmpString)
        string = tmpString;
    [scanner scanString:@"]" intoString:NULL];
    if (result)
        *result = string ?: @"";
    if (lastCharEscaped)
        *lastCharEscaped = wasEscaped;
    return YES;
}

static BOOL scanSignedDigit(NSScanner *scanner, NSUInteger *resultDigit, BOOL *resultSign) {
    unichar nextChar;
    BOOL isNeg = NO;
    if ([scanner peekCharacter:&nextChar]) {
        if (nextChar == '-') {
            [scanner setScanLocation:[scanner scanLocation]+1];
            if ([scanner peekCharacter:&nextChar] && [[NSCharacterSet decimalDigitCharacterSet] characterIsMember:nextChar]) {
                isNeg = YES;
            } else {
                [scanner setScanLocation:[scanner scanLocation]-1];
                nextChar = '-';
            }
        }
        if ([[NSCharacterSet decimalDigitCharacterSet] characterIsMember:nextChar]) {
            [scanner setScanLocation:[scanner scanLocation]+1];
            if (resultDigit) *resultDigit = (NSUInteger)(nextChar - '0');
            if (resultSign) *resultSign = isNeg;
            return YES;
        }
    }
    return NO;
}

@end
