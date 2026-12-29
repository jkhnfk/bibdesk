//  BDSKConverter.m
//  Created by Michael McCracken on Thu Mar 07 2002.
/*
 This software is Copyright (c) 2001
 Michael O. McCracken. All rights reserved.

 Redistribution and use in source and binary forms, with or without
 modification, are permitted provided that the following conditions
 are met:

 - Redistributions of source code must retain the above copyright
   notice, this list of conditions and the following disclaimer.

 - Redistributions in binary form must reproduce the above copyright
    notice, this list of conditions and the following disclaimer in
    the documentation and/or other materials provided with the
    distribution.

 - Neither the name of Michael O. McCracken nor the names of any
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

#import "BDSKConverter.h"
#import "NSString_BDSKExtensions.h"
#import "BDSKAppController.h"
#import "NSFileManager_BDSKExtensions.h"
#import "NSError_BDSKExtensions.h"

@interface BDSKConverter ()
@property (nonatomic, copy) NSCharacterSet *finalCharacterSet;
@property (nonatomic, copy) NSCharacterSet *accentCharacterSet;
@property (nonatomic, copy) NSDictionary *texifyConversions;
@property (nonatomic, copy) NSDictionary *detexifyConversions;
@property (nonatomic, copy) NSDictionary *texifyAccents;
@property (nonatomic, copy) NSDictionary *detexifyAccents;
@property (nonatomic, copy) NSCharacterSet *baseCharacterSetForTeX;
@end

@implementation BDSKConverter

@synthesize finalCharacterSet, accentCharacterSet, detexifyConversions, texifyConversions, texifyAccents, detexifyAccents, baseCharacterSetForTeX;

static BDSKConverter *sharedConverter = nil;

+ (BDSKConverter *)sharedConverter{
    if (sharedConverter == nil)
        sharedConverter = [[self alloc] init];
    return sharedConverter;
}

- (instancetype)init{
    BDSKPRECONDITION(sharedConverter == nil);
    self = [super init];
    if (self) {
        [self loadDict];
    }
    return self;
}

- (void)loadDict{
    
    NSDictionary *wholeDict = [NSDictionary dictionaryWithContentsOfURL:[[NSBundle mainBundle] URLForResource:CHARACTER_CONVERSION_FILENAME withExtension:nil] error:NULL];
	NSDictionary *userWholeDict = nil;
    // look for the user file
    NSFileManager *fm = [NSFileManager defaultManager];
    NSURL *charConvURL = [[fm applicationSupportDirectoryURL] URLByAppendingPathComponent:CHARACTER_CONVERSION_FILENAME isDirectory:NO];
	
	if ([charConvURL checkResourceIsReachableAndReturnError:NULL]) {
		userWholeDict = [NSDictionary dictionaryWithContentsOfURL:charConvURL error:NULL];
    }
    
    // set up the dictionaries
    NSMutableDictionary *tmpDetexifyDict = [NSMutableDictionary dictionary];
    [tmpDetexifyDict addEntriesFromDictionary:[wholeDict objectForKey:TEX_TO_ROMAN_KEY]];
    
    NSMutableDictionary *tmpTexifyDict = [NSMutableDictionary dictionary];
    [tmpTexifyDict addEntriesFromDictionary:[wholeDict objectForKey:ROMAN_TO_TEX_KEY]];
    [tmpTexifyDict addEntriesFromDictionary:[wholeDict objectForKey:ONE_WAY_CONVERSION_KEY]];
    
	if (userWholeDict) {
        // if there is an override of a default conversion we need to remove also the inverse
        [[userWholeDict objectForKey:ROMAN_TO_TEX_KEY] enumerateKeysAndObjectsUsingBlock:^(NSString *roman, NSString *tex, BOOL *stop){
            NSString *tmpKey;
            if ((tmpKey = [tmpDetexifyDict objectForKey:tex]))
                [tmpTexifyDict removeObjectForKey:tmpKey];
            if ((tmpKey = [tmpTexifyDict objectForKey:tex]))
                [tmpDetexifyDict removeObjectForKey:tmpKey];
        }];
        for (NSString *roman in [userWholeDict objectForKey:ONE_WAY_CONVERSION_KEY]) {
            NSString *tex = [tmpTexifyDict objectForKey:roman];
            if (tex)
                [tmpDetexifyDict removeObjectForKey:tex];
        }
		[tmpTexifyDict addEntriesFromDictionary:[userWholeDict objectForKey:ROMAN_TO_TEX_KEY]];
		[tmpTexifyDict addEntriesFromDictionary:[userWholeDict objectForKey:ONE_WAY_CONVERSION_KEY]];
		[tmpDetexifyDict addEntriesFromDictionary:[userWholeDict objectForKey:TEX_TO_ROMAN_KEY]];
    }

    [self setTexifyConversions:tmpTexifyDict];
    [self setDetexifyConversions:tmpDetexifyDict];
	
	// create a characterset from the characters we know how to convert
    NSMutableCharacterSet *workingSet;
	
    workingSet = [NSMutableCharacterSet characterSetWithRange:NSMakeRange(0x80, 0x1d0)]; //this should get all the characters in Latin-1 Supplement, Latin Extended-A, and Latin Extended-B
    [workingSet addCharactersInRange:NSMakeRange(0x1e00, 0x100)]; //this should get all the characters in Latin Extended Additional.
    [workingSet formIntersectionWithCharacterSet:[NSCharacterSet decomposableCharacterSet]];
    for (NSString *string in [tmpTexifyDict allKeys])
        [workingSet addCharactersInString:string];
	
    [self setFinalCharacterSet:workingSet];
            
	// build a character set of [a-z][A-Z] representing the base character set that we can decompose and recompose as TeX
    NSRange ucRange = NSMakeRange('A', 26);
    NSRange lcRange = NSMakeRange('a', 26);
    workingSet = [NSMutableCharacterSet characterSetWithRange:ucRange];
    [workingSet addCharactersInRange:lcRange];
    [self setBaseCharacterSetForTeX:workingSet];
	
    [self setTexifyAccents:[wholeDict objectForKey:ROMAN_TO_TEX_ACCENTS_KEY]];
    [self setAccentCharacterSet:[NSCharacterSet characterSetWithCharactersInString:[[texifyAccents allKeys] componentsJoinedByString:@""]]];
    [self setDetexifyAccents:[wholeDict objectForKey:TEX_TO_ROMAN_ACCENTS_KEY]];
}

static BOOL convertComposedCharacterToTeX(NSMutableString *charString, NSCharacterSet *baseCharacterSetForTeX, NSCharacterSet *accentCharSet, NSDictionary *texifyAccents)
{
    // decompose to canonical form
    CFStringNormalize((__bridge CFMutableStringRef)charString, kCFStringNormalizationFormD);
    NSUInteger decomposedLength = [charString length];
    
    // first check if we can convert this, we should have a base character + an accent we know
    if (decomposedLength == 0 || [baseCharacterSetForTeX characterIsMember:[charString characterAtIndex:0]] == NO)
        return NO;
    // no-op; this case will likely never happen
    else if (decomposedLength == 1)
        return YES;
    // @@ we could allow decomposedLength > 2, it doesn't break TeX (though it gives funny results)
    else if (decomposedLength > 2 || [accentCharSet characterIsMember:[charString characterAtIndex:1]] == NO)
        return NO;
    
    // isolate accent
    NSString *accentChar = [charString substringWithRange:NSMakeRange(1, 1)];
    NSString *accent = [texifyAccents objectForKey:accentChar];
    
    // isolate character
    NSString *character = [charString substringWithRange:NSMakeRange(0, 1)];
    
    // handle i and j (others as well?)
    if (([character isEqualToString:@"i"] || [character isEqualToString:@"j"]) &&
        ![accent isEqualToString:@"c "] && ![accent isEqualToString:@"d "] && ![accent isEqualToString:@"b "] && ![accent isEqualToString:@"k "]) {
        character = [@"\\" stringByAppendingString:character];
    }
    
    // [accent length] == 2 in some cases, and the 'character' may or may not have \\ prepended, so we'll just replace the entire string rather than trying to catch all of those cases by recomputing lengths
    [charString replaceCharactersInRange:NSMakeRange(0, decomposedLength) withString:@"{\\"];
    [charString appendString:accent];
    [charString appendString:character];
    [charString appendString:@"}"];
    
    return YES;
}

- (NSString *)copyStringByTeXifyingString:(NSString *)s{
    
    if([NSString isEmptyString:s]){
        return s;
    }
	
    // we expect to find composed accented characters, as this is also what we use in the CharacterConversion plist
    NSMutableString *precomposedString = [s mutableCopy];
    CFStringNormalize((__bridge CFMutableStringRef)precomposedString, kCFStringNormalizationFormC);
    
    NSMutableString *tmpConv = nil;
    NSMutableString *convertedSoFar = nil;

    CFIndex offset = 0;
    NSString *TEXString = nil;
    
    UniChar ch;
    CFIndex idx, numberOfCharacters = CFStringGetLength((__bridge CFStringRef)precomposedString);
    NSRange r;
    CFStringInlineBuffer inlineBuffer;
    CFStringInitInlineBuffer((__bridge CFStringRef)precomposedString, &inlineBuffer, CFRangeMake(0, numberOfCharacters));
    
    for (idx = 0; (idx < numberOfCharacters); idx++) {
        
        ch = CFStringGetCharacterFromInlineBuffer(&inlineBuffer, idx);
        
        if ([finalCharacterSet characterIsMember:ch]){
            
            r = [precomposedString rangeOfComposedCharacterSequenceAtIndex:idx];
            
            if (r.length > 1) {
                // composed character could not be precomposed, we cannot handle this so leave it as is
                idx += r.length - 1;
                
            } else {
                tmpConv = [[NSMutableString alloc] initWithCharactersNoCopy:&ch length:1 freeWhenDone:NO];
        
                // try the dictionary first
                if((TEXString = [texifyConversions objectForKey:tmpConv])){
                    if (convertedSoFar == nil)
                        convertedSoFar = [precomposedString mutableCopy];
                    [convertedSoFar replaceCharactersInRange:NSMakeRange((idx + offset), 1) withString:TEXString];
                    // we're adding length-1 characters, so we have to make sure we insert at the right point in the future.
                    offset += [TEXString length] - 1;
                    
                // fall back to Unicode decomposition/conversion of the mutable string
                } else if(convertComposedCharacterToTeX(tmpConv, baseCharacterSetForTeX, accentCharacterSet, texifyAccents)){
                    if (convertedSoFar == nil)
                        convertedSoFar = [precomposedString mutableCopy];
                    [convertedSoFar replaceCharactersInRange:NSMakeRange((idx + offset), 1) withString:tmpConv];
                    // we're adding length-1 characters, so we have to make sure we insert at the right point in the future.
                    offset += [tmpConv length] - 1;
                    
                }
            }
            
        }
    }
    
    return convertedSoFar ?: s;
}

// takes a sequence such as "{\'i}" or "{\v S}" (no quotes) and converts to appropriate composed characters
// returns nil if unable to convert
static BOOL convertTeXStringToComposedCharacter(NSMutableString *texString, NSDictionary *detexifyAccents)
{
    // check this before creating a scanner
    if (nil == texString)
        return NO;
    
    NSString *texAccent = nil;
    NSString *accent = nil;
    CFIndex idx = 0, length = [texString length];
    
    CFStringInlineBuffer inlineBuffer;
    CFStringInitInlineBuffer((__bridge CFStringRef)texString, &inlineBuffer, CFRangeMake(0, length));
    
    // check for {\ prefix
    if (CFStringGetCharacterFromInlineBuffer(&inlineBuffer, idx++) != '{' ||
        CFStringGetCharacterFromInlineBuffer(&inlineBuffer, idx++) != '\\')
        return NO;
    
    UniChar ch, accentCh = CFStringGetCharacterFromInlineBuffer(&inlineBuffer, idx++);
    
    // convert the TeX form of the accent to a string and see if we can convert it
    texAccent = [[NSString alloc] initWithCharactersNoCopy:&accentCh length:1 freeWhenDone:NO];
    accent = [detexifyAccents objectForKey:texAccent];
    
    if (nil == accent)
        return NO;
    
    // get the character immediately following the accent
    ch = CFStringGetCharacterFromInlineBuffer(&inlineBuffer, idx);
    
    if ([[NSCharacterSet letterCharacterSet] characterIsMember:accentCh] && ch != ' ' && ch != '\\')
        return NO; // error: if accentCh was a letter (e.g. {\v S}), it must be followed by a space
    else if (ch == ' ')
        idx++;      // TeX accepts {\' i} or {\'i}, but space shouldn't be included in the letter token
    
    CFIndex letterStart = idx;
    NSString *character = nil;
    
    for (idx = letterStart; idx < length; idx++) {
        
        ch = CFStringGetCharacterFromInlineBuffer(&inlineBuffer, idx);

        // scan up to the closing brace, since we don't know the character substring length beforehand
        if (ch == '}') {

            character = [texString substringWithRange:NSMakeRange(letterStart, idx - letterStart)];
            
            // special cases for old style i, j
            if (([character isEqualToString:@"\\i"] || [character isEqualToString:@"\\j"]) &&
                ![accent isEqualToString:@"c"] && ![accent isEqualToString:@"d"] && ![accent isEqualToString:@"b"] && ![accent isEqualToString:@"k"]) {
                character = [character substringFromIndex:1];
            }
            
            if ([character length] == 1) {
                CFMutableStringRef mutableCharacter = CFStringCreateMutableCopy(kCFAllocatorDefault, 0, (__bridge CFStringRef)character);
                CFStringAppend(mutableCharacter, (__bridge CFStringRef)accent);
                CFStringNormalize(mutableCharacter, kCFStringNormalizationFormC);
                
                if (CFStringGetLength(mutableCharacter) == 1) {
                    [texString setString:(__bridge NSString *)mutableCharacter];
                } else {
                    // if it can't be composed to a single character, we won't be able to convert it back
                    CFRelease(mutableCharacter);
                    return NO;
                }
                
                // should be at idx = length anyway
                CFRelease(mutableCharacter);
                return YES;
            } else {
                
                // incorrect length of the character
                return NO;
            }
        }
    }
    
    return NO;
}

- (NSString *)copyStringByDeTeXifyingString:(NSString *)s{
    
    if([NSString isEmptyString:s]){
        return s;
    }
	
    NSUInteger start, length = [s length];
    NSRange range = [s rangeOfString:@"{\\" options:0 range:NSMakeRange(0, length)];
    
    if (range.length == 0){
        return s;
    }
    
    NSMutableString *tmpConv = nil;
    NSString *TEXString = nil;
    NSRange closingRange, replaceRange;
    NSMutableString *convertedSoFar = [s mutableCopy];
    BOOL converted = NO;
    
    while (range.length > 0) {
        
        start = NSMaxRange(range);
        closingRange = [convertedSoFar rangeOfString:@"}" options:0 range:NSMakeRange(start, length - start)];
        
        if (closingRange.length) {
            
            replaceRange = NSMakeRange(range.location, closingRange.location - range.location + 1);
            CFStringRef tmpString = CFStringCreateWithSubstring(NULL, (__bridge CFStringRef)convertedSoFar, CFRangeMake(replaceRange.location, replaceRange.length));
            tmpConv = [(__bridge NSString *)tmpString mutableCopy];
            CFRelease(tmpString);
            
            // see if the dictionary has a conversion, or try Unicode composition
            if(TEXString = [detexifyConversions objectForKey:tmpConv]){
                [convertedSoFar replaceCharactersInRange:replaceRange withString:TEXString];
                converted = YES;
            }else if(convertTeXStringToComposedCharacter(tmpConv, detexifyAccents)) {
                [convertedSoFar replaceCharactersInRange:replaceRange withString:tmpConv];
                converted = YES;
            }
            
            // advance the starting search range by a single character, so if replacement failed we don't start at {\ again
            // this is inside the if() since if there were no closing braces, there's no point in repeating the search
            length = [convertedSoFar length];
            range = [convertedSoFar rangeOfString:@"{\\" options:0 range:NSMakeRange(replaceRange.location + 1, length - replaceRange.location - 1)];
        } else {
            NSLog(@"missing brace in string %@", convertedSoFar);
            range = NSMakeRange(NSNotFound, 0);
        }
    }
    BDSKPOSTCONDITION(nil != convertedSoFar);
    if (converted) {
        return convertedSoFar;
    } else {
        return s;
    }
}

@end

@implementation NSString (BDSKConverter)

- (NSString *)stringByTeXifyingString {
    return [[BDSKConverter sharedConverter] copyStringByTeXifyingString:self];
}

- (NSString *)stringByDeTeXifyingString {
    return [[BDSKConverter sharedConverter] copyStringByDeTeXifyingString:self];
}

@end
