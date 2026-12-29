//  NSString_BDSKExtensions.m

//  Created by Michael McCracken on Sun Jul 21 2002.
/*
 This software is Copyright (c) 2002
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
 
/*
 Some methods in this category are copied from OmniFoundation 
 and are subject to the following licence:
 
 Omni Source License 2007

 OPEN PERMISSION TO USE AND REPRODUCE OMNI SOURCE CODE SOFTWARE

 Omni Source Code software is available from The Omni Group on their 
 web site at http://www.omnigroup.com/www.omnigroup.com. 

 Permission is hereby granted, free of charge, to any person obtaining 
 a copy of this software and associated documentation files (the 
 "Software"), to deal in the Software without restriction, including 
 without limitation the rights to use, copy, modify, merge, publish, 
 distribute, sublicense, and/or sell copies of the Software, and to 
 permit persons to whom the Software is furnished to do so, subject to 
 the following conditions:

 Any original copyright notices and this permission notice shall be 
 included in all copies or substantial portions of the Software.

 THE SOFTWARE IS PROVIDED "AS IS" WITHOUT WARRANTY OF ANY KIND, 
 EXPRESS OR IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF 
 MERCHANTABILITY, FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. 
 IN NO EVENT SHALL THE AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY 
 CLAIM, DAMAGES OR OTHER LIABILITY, WHETHER IN AN ACTION OF CONTRACT, 
 TORT OR OTHERWISE, ARISING FROM, OUT OF OR IN CONNECTION WITH THE 
 SOFTWARE OR THE USE OR OTHER DEALINGS IN THE SOFTWARE.
 */

#import "NSString_BDSKExtensions.h"
#import <Cocoa/Cocoa.h>
#import "NSCharacterSet_BDSKExtensions.h"
#import "CFString_BDSKExtensions.h"
#import <AGRegex/AGRegex.h>
#import "BDSKStringConstants.h"
#import "CFString_BDSKExtensions.h"
#import "NSURL_BDSKExtensions.h"
#import "NSScanner_BDSKExtensions.h"
#import "html2tex.h"
#import "NSWorkspace_BDSKExtensions.h"
#import "BDSKStringEncodingManager.h"
#import "BDSKTypeManager.h"
#import "NSFileManager_BDSKExtensions.h"
#import "NSAttributedString_BDSKExtensions.h"
#import "NSData_BDSKExtensions.h"
#import "NSString_BDSKExtensions.h"


@implementation NSString (BDSKExtensions)

// This method is copied from NSString-OFStringExtensions.m
+ (BOOL)isEmptyString:(NSString *)string {
    return string == nil || [string isEqualToString:@""];
}

// This method is copied from NSString-OFStringExtensions.m
+ (NSString *)emdashString; // '---'
{
    static NSString *string = nil;
    if (string == nil) {
        unichar ch = (unichar)0x2014;
        string = [self stringWithCharacters:&ch length:1];
    }
    return string;
}

// This method is copied from NSString-OFStringExtensions.m
+ (NSString *)endashString; // '--'
{
    static NSString *string = nil;
    if (string == nil) {
        unichar ch = (unichar)0x2013;
        string = [self stringWithCharacters:&ch length:1];
    }
    return string;
}

// This method is copied from NSString-OFStringExtensions.m
+ (NSString *)commandKeyIndicatorString;
{
    static NSString *string = nil;
    if (string == nil) {
        unichar ch = (unichar)0x2318;
        string = [self stringWithCharacters:&ch length:1];
    }
    return string;
}

// This method is copied from NSString-OFStringExtensions.m
+ (NSString *)controlKeyIndicatorString;
{
    static NSString *string = nil;
    if (string == nil) {
        unichar ch = (unichar)0x2303;
        string = [self stringWithCharacters:&ch length:1];
    }
    return string;
}

// This method is copied from NSString-OFStringExtensions.m
+ (NSString *)alternateKeyIndicatorString;
{
    static NSString *string = nil;
    if (string == nil) {
        unichar ch = (unichar)0x2325;
        string = [self stringWithCharacters:&ch length:1];
    }
    return string;
}

// This method is copied from NSString-OFStringExtensions.m
+ (NSString *)shiftKeyIndicatorString;
{
    static NSString *string = nil;
    if (string == nil) {
        unichar ch = (unichar)0x21E7;
        string = [self stringWithCharacters:&ch length:1];
    }
    return string;
}

// This method is copied from NSString-OFStringExtensions.m
+ (NSString *)hexStringForCharacter:(unichar)ch{
    NSMutableString *string = [NSMutableString stringWithCapacity:4];
    [string appendFormat:@"%X", ch];
    while([string length] < 4)
        [string insertString:@"0" atIndex:0];
    [string insertString:@"0x" atIndex:0];
    return string;
}

+ (NSString *)uniqueString {
    CFUUIDRef uuid = CFUUIDCreate(NULL);
    CFStringRef uuidStr = CFUUIDCreateString(NULL, uuid);
    CFRelease(uuid);
    return CFBridgingRelease(uuidStr);
}

+ (NSString *)stringWithBool:(BOOL)boolValue {
	return boolValue ? @"1" : @"0";
}

+ (NSString *)stringWithCiteString:(NSString *)citeString citeKeys:(NSArray *)citeKeys{
    NSUserDefaults*sud = [NSUserDefaults standardUserDefaults];
    
    if (citeString == nil)
        citeString = [sud stringForKey:BDSKCiteStringKey];
    
    NSString *startBracket = [sud stringForKey:BDSKCiteStartBracketKey];
    NSString *endBracket = [sud stringForKey:BDSKCiteEndBracketKey];
    NSInteger separateCite = [sud integerForKey:BDSKSeparateCiteKey];
    NSString *separator = separateCite == 0 ? @"," : separateCite == 1 ? endBracket : [endBracket stringByAppendingString:startBracket];
    BOOL prependTilde = [sud boolForKey:BDSKCitePrependTildeKey];
    NSMutableString *citation = [NSMutableString string];
    if (prependTilde)
        [citation appendString:@"~"];
    if ([startBracket isEqualToString:@"("] == NO) {
        [citation appendString:@"\\"];
    } else if (separateCite != 1 || [citeString isEqualToString:@"@"] == NO) {
        [citation appendString:@"#"];
    } else {
        startBracket = endBracket = @"";
        separator = prependTilde ? @"" : @" ";
    }
    [citation appendString:citeString];
    [citation appendString:startBracket];
    if (separateCite == 1)
        separator = [separator stringByAppendingString:citation];
    [citation appendString:[citeKeys componentsJoinedByString:separator]];
    [citation appendString:endBracket];
    return citation;
}

+ (NSString *)stringWithContentsOfURL:(NSURL *)fileURL guessedEncoding:(NSStringEncoding)encoding;
{
    return [[self alloc] initWithContentsOfURL:fileURL guessedEncoding:encoding];
}

+ (NSString *)stringWithFileSystemRepresentation:(const char *)cstring;
{
    NSParameterAssert(cstring != NULL);
    return CFBridgingRelease(CFStringCreateWithFileSystemRepresentation(CFAllocatorGetDefault(), cstring));
}

+ (NSString *)stringWithTriStateValue:(NSControlStateValue)triStateValue {
    switch (triStateValue) {
        case NSControlStateValueOff:
            return @"0";
        case NSControlStateValueOn:
            return @"1";
        case NSControlStateValueMixed:
        default:
            return @"-";
    }
}

+ (NSString *)unicodeNameOfCharacter:(unichar)ch;
{
    CFMutableStringRef charString = CFStringCreateMutable(CFAllocatorGetDefault(), 0);
    CFStringAppendCharacters(charString, &ch, 1);
    
    // ignore failures for now
    CFStringTransform(charString, NULL, kCFStringTransformToUnicodeName, FALSE);
    
    return CFBridgingRelease(charString);
} 

+ (NSString *)IANACharSetNameForEncoding:(NSStringEncoding)enc;
{
    CFStringEncoding cfEnc = CFStringConvertNSStringEncodingToEncoding(enc);
    NSString *encName = nil;
    if (kCFStringEncodingInvalidId != cfEnc)
        encName = (__bridge NSString *)CFStringConvertEncodingToIANACharSetName(cfEnc);
    return encName;
}

+ (NSStringEncoding)encodingForIANACharSetName:(NSString *)name
{
    NSStringEncoding nsEnc = 0;
    CFStringEncoding cfEnc = kCFStringEncodingInvalidId;
    
    if (name)
        cfEnc = CFStringConvertIANACharSetNameToEncoding((__bridge CFStringRef)name);

    if (kCFStringEncodingInvalidId != cfEnc)
        nsEnc = CFStringConvertEncodingToNSStringEncoding(cfEnc);
    
    return nsEnc;
}

static inline BOOL dataHasUnicodeByteOrderMark(NSData *data)
{
    NSUInteger len = [data length];
    size_t size = sizeof(UniChar);
    BOOL rv = NO;
    if(len >= size){
        const UniChar bigEndianBOM = 0xfeff;
        const UniChar littleEndianBOM = 0xfffe;
        
        UniChar possibleBOM = 0;
        [data getBytes:&possibleBOM length:size];
        rv = (possibleBOM == bigEndianBOM || possibleBOM == littleEndianBOM);
    }
    return rv;
}

- (NSString *)initWithContentsOfURL:(NSURL *)fileURL guessedEncoding:(NSStringEncoding)encoding;
{
    NSData *data = [[NSData alloc] initWithContentsOfURL:fileURL options:NSDataReadingMappedIfSafe error:NULL];
    
    NSString *string = nil;
    Class stringClass = [self isKindOfClass:[NSMutableString class]] ? [NSMutableString class] : [NSString class];
    
    // if we're guessing, try the reliable encodings first
    if(dataHasUnicodeByteOrderMark(data) && encoding != NSUnicodeStringEncoding)
        string = [[stringClass alloc] initWithData:data encoding:NSUnicodeStringEncoding];
    if(nil == string && encoding != NSUTF8StringEncoding)
        string = [[stringClass alloc] initWithData:data encoding:NSUTF8StringEncoding];
    
    // read com.apple.TextEncoding on Leopard, or when reading a Tiger file saved on Leopard
    if(nil == string) {
        // don't clobber the encoding parameter in case this fails...
        NSStringEncoding xattrEncoding = [[NSFileManager defaultManager] appleStringEncodingAtURL:fileURL error:NULL];
        if (xattrEncoding > 0)
            string = [[stringClass alloc] initWithData:data encoding:xattrEncoding];
    }
    
    // try the encoding passed as a parameter, if non-zero (zero encoding is never valid)
    if(nil == string && encoding > 0)
        string = [[stringClass alloc] initWithData:data encoding:encoding];
    
    // now we just try a few wild guesses
    if(nil == string && encoding != [NSString defaultCStringEncoding])
        string = [[stringClass alloc] initWithData:data encoding:[NSString defaultCStringEncoding]];
    if(nil == string && encoding != [BDSKStringEncodingManager defaultEncoding])
        string = [[stringClass alloc] initWithData:data encoding:[BDSKStringEncodingManager defaultEncoding]];
    // final fallback is Mac Roman (gapless)
    if(nil == string && encoding != NSMacOSRomanStringEncoding)
        string = [[stringClass alloc] initWithData:data encoding:NSMacOSRomanStringEncoding];
    
    self = [self init];
    self = string;
    return self;
}

#pragma mark TeX cleaning

- (NSString *)stringByConvertingDoubleHyphenToEndash{
    NSString *string = self;
    NSString *doubleHyphen = @"--";
    NSRange range = [self rangeOfString:doubleHyphen];
    NSUInteger len = [self length];
    if (range.location != NSNotFound) {
        NSMutableString *mutString = [self mutableCopy];
        do {
            if ((range.location == 0 || [mutString characterAtIndex:range.location - 1] != '-') &&
                (NSMaxRange(range) == len || [mutString characterAtIndex:NSMaxRange(range)] != '-')) {
                [mutString replaceCharactersInRange:range withString:[NSString endashString]];
                len -= range.length - 1;
                range.length = 1;
            }
            range = [mutString rangeOfString:doubleHyphen options:0 range:NSMakeRange(NSMaxRange(range), len - NSMaxRange(range))];
        } while (range.location != NSNotFound);
        string = mutString;
    }
    return string;
}

- (NSString *)stringByConvertingTripleHyphenToEmdash{
    NSString *string = self;
    NSString *tripleHyphen = @"---";
    NSRange range = [self rangeOfString:tripleHyphen];
    NSUInteger len = [self length];
    if (range.location != NSNotFound) {
        NSMutableString *mutString = [self mutableCopy];
        do {
            if ((range.location == 0 || [mutString characterAtIndex:range.location - 1] != '-') &&
                (NSMaxRange(range) == len || [mutString characterAtIndex:NSMaxRange(range)] != '-')) {
                [mutString replaceCharactersInRange:range withString:[NSString emdashString]];
                len -= range.length - 1;
                range.length = 1;
            }
            range = [mutString rangeOfString:tripleHyphen options:0 range:NSMakeRange(NSMaxRange(range), len - NSMaxRange(range))];
        } while (range.location != NSNotFound);
        string = mutString;
    }
    return string;
}

- (NSString *)stringByConvertingHyphensToDashes{
    return [[self stringByConvertingTripleHyphenToEmdash] stringByConvertingDoubleHyphenToEndash];
}

- (NSString *)stringByRemovingCurlyBraces{
    NSCharacterSet *removeSet = [NSCharacterSet curlyBraceCharacterSet];
    if ([self rangeOfCharacterFromSet:removeSet].length == 0)
        return self;
    NSMutableString *string = [self mutableCopy];
    [string deleteUnescapedCharactersInCharacterSet:removeSet];
    return string;
}

- (NSString *)stringByRemovingTeX{
    NSRange searchRange = NSMakeRange(0, [self length]);
    NSRange foundRange = [self rangeOfTeXCommandInRange:searchRange];
    
    if (foundRange.length == 0 && [self rangeOfCharacterFromSet:[NSCharacterSet curlyBraceCharacterSet]].length == 0 && [self rangeOfCharacterFromSet:[NSCharacterSet TeXSpecialsCharacterSet]].length == 0)
        return self;
    
    NSMutableString *mutableString = [self mutableCopy];
    while(foundRange.length){
        [mutableString replaceCharactersInRange:foundRange withString:@""];
        searchRange.length = NSMaxRange(searchRange) - NSMaxRange(foundRange);
        searchRange.location = foundRange.location;
        foundRange = [mutableString rangeOfTeXCommandInRange:searchRange];
    }
    [mutableString deleteUnescapedCharactersInCharacterSet:[NSCharacterSet curlyBraceCharacterSet]];
    [mutableString backslashUnescapeCharactersInSet:[NSCharacterSet curlyBraceCharacterSet]];
    [mutableString backslashUnescapeCharactersInSet:[NSCharacterSet TeXSpecialsCharacterSet]];
    return mutableString;
}

#pragma mark TeX parsing

- (NSString *)entryType;
{
    // we could save a little memory by using a case-insensitive dictionary, but this is faster (and these strings are small)
    static NSMutableDictionary *entryDictionary = nil;
    if (nil == entryDictionary)
        entryDictionary = [[NSMutableDictionary alloc] initWithCapacity:100];
    
    NSString *entryType = [entryDictionary objectForKey:self];
    if (nil == entryType) {
        entryType = [[self lowercaseString] copy];
        [entryDictionary setObject:entryType forKey:self];
    }
    return entryType;
}

- (NSString *)fieldName;
{
    // we could save a little memory by using a case-insensitive dictionary, but this is faster (and these strings are small)
    static NSMutableDictionary *fieldDictionary = nil;
    if (nil == fieldDictionary)
        fieldDictionary = [[NSMutableDictionary alloc] initWithCapacity:100];
    
    NSString *fieldName = [fieldDictionary objectForKey:self];
    if (nil == fieldName) {
        fieldName = [[self capitalizedString] copy];
        [fieldDictionary setObject:fieldName forKey:self];
    }
    return fieldName;
}

- (NSString *)localizedFieldName;
{
    // this is used for display, for now we don't do anything
    return self;
}

- (NSUInteger)indexOfRightBracketMatchingLeftBracketInRange:(NSRange)range
{
    
    CFStringInlineBuffer inlineBuffer;
    CFIndex length = CFStringGetLength((__bridge CFStringRef)self);
    CFIndex startLoc = range.location;
    CFIndex endLoc = NSMaxRange(range);
    CFIndex cnt;
    BOOL matchFound = NO;
    
    CFStringInitInlineBuffer((__bridge CFStringRef)self, &inlineBuffer, CFRangeMake(0, length));
    UniChar ch;
    NSInteger nesting = 0;
    UniChar leftBracket = CFStringGetCharacterFromInlineBuffer(&inlineBuffer, startLoc);
    UniChar rightBracket = 0;
    
    switch(leftBracket){
        case '{': rightBracket = '}'; break;
        case '(': rightBracket = ')'; break;
        case '[': rightBracket = ']'; break;
        default:
            [NSException raise:NSInternalInconsistencyException format:@"character %C at index %ld is not a bracket", leftBracket, (long)startLoc];
            break;
    }
    
    // we don't consider escaped braces yet
    for(cnt = startLoc; cnt < endLoc; cnt++){
        ch = CFStringGetCharacterFromInlineBuffer(&inlineBuffer, cnt);
        if(ch == '\\')
            cnt++;
        else if(ch == leftBracket)
            nesting++;
        else if(ch == rightBracket)
            nesting--;
        if(nesting == 0){
            //NSLog(@"match found at index %ld", (long)cnt);
            matchFound = YES;
            break;
        }
    }
    
    return matchFound ? (NSUInteger)cnt : NSNotFound;    
}

- (NSUInteger)indexOfRightBracketMatchingLeftBracketAtIndex:(NSUInteger)startLoc
{
    return [self indexOfRightBracketMatchingLeftBracketInRange:NSMakeRange(startLoc, [self length] - startLoc)];
}

- (BOOL)isStringTeXQuotingBalancedWithBraces:(BOOL)braces connected:(BOOL)connected{
	return [self isStringTeXQuotingBalancedWithBraces:braces connected:connected range:NSMakeRange(0,[self length])];
}

- (BOOL)isStringTeXQuotingBalancedWithBraces:(BOOL)braces connected:(BOOL)connected range:(NSRange)range{
	NSInteger nesting = 0;
	NSCharacterSet *delimCharSet;
	unichar rightDelim;
	
	if (braces) {
		delimCharSet = [NSCharacterSet curlyBraceCharacterSet];
		rightDelim = '}';
	} else {
		delimCharSet = [NSCharacterSet characterSetWithCharactersInString:@"\""];
		rightDelim = '"';
	}
	
	NSRange delimRange = [self rangeOfCharacterFromSet:delimCharSet options:NSLiteralSearch range:range];
	NSInteger delimLoc = delimRange.location;
	
	while (delimLoc != NSNotFound) {
		if (delimLoc == 0 || braces || [self characterAtIndex:delimLoc - 1] != '\\') {
			// we found an unescaped delimiter
			if (connected && nesting == 0) // connected quotes cannot have a nesting of 0 in the middle
				return NO;
			if ([self characterAtIndex:delimLoc] == rightDelim) {
				--nesting;
			} else {
				++nesting;
			}
			if (nesting < 0) // we should never get a negative nesting
				return NO;
		}
		// set the range to the part of the range after the last found brace
		range = NSMakeRange(delimLoc + 1, range.length - delimLoc + range.location - 1);
		// search for the next brace
		delimRange = [self rangeOfCharacterFromSet:delimCharSet options:NSLiteralSearch range:range];
		delimLoc = delimRange.location;
	}
	
	return (nesting == 0);
}

// transforms a bibtex string to have temp cite keys, using the method in openWithPhoneyKeys.
- (NSString *)stringWithPhoneyCiteKeys:(NSString *)tmpKey{
		// ^(@[[:alpha:]]+{),?$ will grab either "@type{,eol" or "@type{eol", which is what we get
		// from Bookends and EndNote, respectively.
		AGRegex *theRegex = [AGRegex regexWithPattern:@"^([ \\t]*@[[:alpha:]]+[ \\t]*{)[ \\t]*,?$" options:AGRegexCaseInsensitive];

		// should assert that the noKeysString matches theRegex
		//NSAssert([theRegex findInString:self] != nil, @"stringWithPhoneyCiteKeys called on non-matching string");

		// replace with "@type{FixMe,eol" (add the comma in, since we remove it if present)
		NSCharacterSet *newlineCharacterSet = [NSCharacterSet newlineCharacterSet];
		
		NSScanner *scanner = [NSScanner scannerWithString:self];
		NSMutableString *mutableFileString = [NSMutableString stringWithCapacity:[self length]];
		NSString *tmp = nil;
		NSInteger scanLocation = 0;
        NSString *replaceRegex = [NSString stringWithFormat:@"$1%@,", tmpKey];
        
        [scanner setCharactersToBeSkipped:nil];
		
		// we scan up to an (newline@) sequence, then to a newline; we then replace only in that line using theRegex, which is much more efficient than using AGRegex to find/replace in the entire string
		do {
			// append the previous part to the mutable string
            if ([scanner scanUpToString:@"@" intoString:&tmp])
                [mutableFileString appendString:tmp];
			
			scanLocation = [scanner scanLocation];
			if(scanLocation == 0 || [newlineCharacterSet characterIsMember:[self characterAtIndex:scanLocation - 1]]){
				// if we read something between the @ and newline, see if we can do the regex find/replace
				if([scanner scanUpToCharactersFromSet:newlineCharacterSet intoString:&tmp]){
					// this should be a noop if the pattern isn't matched
					[mutableFileString appendString:[theRegex replaceWithString:replaceRegex inString:tmp]]; // guaranteed non-nil result from AGRegex
				}
			} else
				[scanner scanCharacter:NULL];
                        
		} while([scanner isAtEnd] == NO);
		
		NSString *toReturn = [NSString stringWithString:mutableFileString];
		
		return toReturn;
}

- (NSRange)rangeOfTeXCommandInRange:(NSRange)searchRange;
{
    CFRange cfSearchRange = CFRangeMake(searchRange.location == NSNotFound ? kCFNotFound : searchRange.location, searchRange.length);
    CFRange range = BDRangeOfTeXCommand((__bridge CFStringRef)self, cfSearchRange);
    return NSMakeRange(range.location == kCFNotFound ? NSNotFound : range.location, range.length);
}

- (NSString *)stringByBackslashEscapingTeXSpecials;
{
    // We could really go crazy with this, but the main need is to escape characters that commonly appear in titles and journal names when importing from z39.50 and other non-RIS/non-BibTeX search group sources.  Those sources aren't processed by the HTML->TeX path that's used for RIS, since they generally don't have embedded HTML.
    return [self stringByBackslashEscapingCharactersInSet:[NSCharacterSet TeXSpecialsCharacterSet]];
}

- (NSString *)stringByBackslashEscapingDoubleQuotes;
{
    return [self stringByBackslashEscapingCharactersInSet:[NSCharacterSet doubleQuoteAndBackslashCharacterSet]];
}

- (NSString *)stringByBackslashEscapingCharactersInSet:(NSCharacterSet *)charSet;
{
    NSRange r = [self rangeOfCharacterFromSet:charSet options:NSLiteralSearch];
    if (r.location == NSNotFound)
        return self;
    
    NSMutableString *toReturn = [self mutableCopy];
    [toReturn backslashEscapeCharactersInSet:charSet];
    return toReturn;
}

- (NSString *)stringByConvertingHTMLToTeX;
{
    static NSCharacterSet *asciiSet = nil;
    if(asciiSet == nil)
        asciiSet = [NSCharacterSet characterSetWithRange:NSMakeRange(0, 127)];
    
    // set these up here, so we don't autorelease them every time we parse an entry
    // Some entries from Compendex have spaces in the tags, which is why we match 0-1 spaces between each character.
    static AGRegex *findSubscriptLeadingTag = nil;
    if(findSubscriptLeadingTag == nil)
        findSubscriptLeadingTag = [[AGRegex alloc] initWithPattern:@"< ?s ?u ?b ?>"];
    static AGRegex *findSubscriptOrSuperscriptTrailingTag = nil;
    if(findSubscriptOrSuperscriptTrailingTag == nil)
        findSubscriptOrSuperscriptTrailingTag = [[AGRegex alloc] initWithPattern:@"< ?/ ?s ?u ?[bp] ?>"];
    static AGRegex *findSuperscriptLeadingTag = nil;
    if(findSuperscriptLeadingTag == nil)
        findSuperscriptLeadingTag = [[AGRegex alloc] initWithPattern:@"< ?s ?u ?p ?>"];
    
    // This one might require some explanation.  An entry with TI of "Flapping flight as a bifurcation in Re<sub>&omega;</sub>"
    // was run through the html conversion to give "...Re<sub>$\omega$</sub>", then the find sub/super regex replaced the sub tags to give
    // "...Re$_$omega$$", which LaTeX barfed on.  So, we now search for <sub></sub> tags with matching dollar signs inside, and remove the inner
    // dollar signs, since we'll use the dollar signs from our subsequent regex search and replace; however, we have to
    // reject the case where there is a <sub><\sub> by matching [^<]+ (at least one character which is not <), or else it goes to the next </sub> tag
    // and deletes dollar signs that it shouldn't touch.  Yuck.
    static AGRegex *findNestedDollar = nil;
    if(findNestedDollar == nil)
        findNestedDollar = [[AGRegex alloc] initWithPattern:@"(< ?s ?u ?[bp] ?>[^<]+)(\\$)(.*)(\\$)(.*< ?/ ?s ?u ?[bp] ?>)"];
    
    // Run the value string through the HTML2LaTeX conversion, to clean up &theta; and friends.
    // NB: do this before the regex find/replace on <sub> and <sup> tags, or else your LaTeX math
    // stuff will get munged.  Unfortunately, the C code for HTML2LaTeX will destroy accented characters, so we only send it ASCII, and just keep
    // the accented characters to let BDSKConverter deal with them later.
    
    NSScanner *scanner = [[NSScanner alloc] initWithString:self];
    NSString *asciiAndHTMLChars, *nonAsciiAndHTMLChars;
    NSMutableString *fullString = [[NSMutableString alloc] initWithCapacity:[self length]];
    
    while(![scanner isAtEnd]){
        if([scanner scanCharactersFromSet:asciiSet intoString:&asciiAndHTMLChars])
            [fullString appendString:[NSString TeXStringWithHTMLString:asciiAndHTMLChars ]];
		if([scanner scanUpToCharactersFromSet:asciiSet intoString:&nonAsciiAndHTMLChars])
			[fullString appendString:nonAsciiAndHTMLChars];
    }
    
    NSString *newValue = [fullString copy];
    
    // see if we have nested math modes and try to fix them; see note earlier on findNestedDollar
    if([findNestedDollar findInString:newValue] != nil){
        NSLog(@"WARNING: found nested math mode; trying to repair...");
        newValue = [findNestedDollar replaceWithString:@"$1$3$5"
                                              inString:newValue];
    }
    
    // Do a regex find and replace to put LaTeX subscripts and superscripts in place of the HTML
    // that Compendex (and possibly others) give us.
    newValue = [findSubscriptLeadingTag replaceWithString:@"\\$_{" inString:newValue];
    newValue = [findSuperscriptLeadingTag replaceWithString:@"\\$^{" inString:newValue];
    newValue = [findSubscriptOrSuperscriptTrailingTag replaceWithString:@"}\\$" inString:newValue];
    
    return newValue;
}

+ (NSString *)TeXStringWithHTMLString:(NSString *)htmlString;
{
    const char *str = [htmlString UTF8String];
    NSInteger ln = strlen(str);
    FILE *freport = stdout;
    char *html_fn = NULL;
    BOOL in_math = NO;
    BOOL in_verb = NO;
    BOOL in_alltt = NO;
    
/* ARM:  this code was taken directly from HTML2LaTeX.  I modified it to return
 an NSString object, since working with FILE* streams led to really nasty problems
 with NSPipe needing asynchronous reads to avoid blocking.
 The NSMutableString appendFormat method was used to replace all of the calls to
 fputc, fprintf, and fputs.
 
 Frans Faase, the author of HTML2LaTeX, gave permission to include this in BibDesk under the BSD license. 
 The following copyright notice was taken verbatim from the HTML2LaTeX code:
    
HTML2LaTeX -- Converting HTML files to LaTeX
Copyright (C) 1995-2003 Frans Faase

This program is free software; you can redistribute it and/or modify
it under the terms of the GNU General Public License as published by
the Free Software Foundation; either version 2 of the License, or
(at your option) any later version.

This program is distributed in the hope that it will be useful,
but WITHOUT ANY WARRANTY; without even the implied warranty of
MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
GNU General Public License for more details.

You should have received a copy of the GNU General Public License
along with this program; if not, write to the Free Software
Foundation, Inc., 675 Mass Ave, Cambridge, MA 02139, USA.

GNU General Public License:
http://home.planet.nl/~faase009/GNU.txt
*/
     

    NSMutableString *mString = [NSMutableString stringWithCapacity:ln];
    
    BOOL option_warn = YES;
    
	for(; *str; str++)
	{   BOOL special = NO;
		NSInteger v = 0;
		char ch = '\0';
		char html_ch[10];
		html_ch[0] = '\0';

            if (*str == '&')
            {   NSInteger i = 0;
                BOOL correct = NO;
                
                if (isalpha(str[1]))
                {   for (i = 0; i < 9; i++)
					if (isalpha(str[i+1]))
						html_ch[i] = str[i+1];
					else
						break;
                    html_ch[i] = '\0';
                    for (v = 0; v < NR_CH_TABLE; v++)
                        if (   ch_table[v].html_ch != NULL
                               && !strcmp(html_ch, ch_table[v].html_ch))
                        {   special = YES;
                            correct = YES;
                            ch = ch_table[v].ch;
                            break;
                        }
                }
                    else if (str[1] == '#')
                    {   NSInteger code = 0;
                        html_ch[0] = '#';
                        for (i = 1; i < 9; i++)
                            if (isdigit(str[i+1]))
                            {   html_ch[i] = str[i+1];
                                code = code * 10 + str[i+1] - '0';
                            }
                                else
                                    break;
                        if ((code >= ' ' && code < 127) || code == 8)
                        {   correct = YES;
                            ch = code;
                        }
                        else if (code >= 160 && code <= 255)
                        {
                            correct = YES;
                            special = YES;
                            v = code - 160;
                            ch = ch_table[v].ch;
                        }
                    }
                    html_ch[i] = '\0';
                    
                    if (correct)
                    {   str += i;
                        if (str[1] == ';')
                            str++;
                    }
                    else 
                    {   if (freport != NULL && option_warn)
                        if (html_ch[0] == '\0')
                            fprintf(freport,
                                    "%s (%ld) : Replace `&' by `&amp;'.\n",
                                    html_fn, (long)ln);
                        else
                            fprintf(freport,
                                    "%s (%ld) : Unknown sequence `&%s;'.\n",
                                    html_fn, (long)ln, html_ch);
                        ch = *str;
                    }
            }
                else if (((unsigned char)*str >= ' ' && (unsigned char)*str <= HIGHASCII) || *str == '\t')
                    ch = *str;
                else if (option_warn && freport != NULL)
                    fprintf(freport,
                            "%s (%ld) : Unknown character %c (decimal)\n",
                            html_fn, (long)ln, (unsigned char)*str);
                if (mString)
                {   if (in_verb)
                {   
                    [mString appendCharacter:ch != '\0' ? ch : ' '];
                    if (   special && freport != NULL && option_warn
                           && v < NR_CH_M)
                    {   fprintf(freport, "%s (%ld) : ", html_fn, (long)ln);
                        if (html_ch[0] == '\0')
                            fprintf(freport, "character %c (decimal)", 
                                    (unsigned char) *str);
                        else
                            fprintf(freport, "sequence `&%s;'", html_ch);
                        fprintf(freport, " rendered as `%c' in verbatim\n",
                                ch != '\0' ? ch : ' ');
                    }
                }
                    else if (in_alltt)
                    {   if (special)
                    {   char *o = ch_table[v].tex_ch;
                        if (o != NULL)
                            if (*o == '$')
                                [mString appendFormat:@"\\(%s\\)", o + 1];
                            else
                                [mString appendFormat:@"%s", o];
                    }
                        else if (ch == '{' || ch == '}')
                            [mString appendFormat:@"\\%c", ch];
                        else if (ch == '\\')
                            [mString appendFormat:@"\\%c", ch];
                        else if (ch != '\0')
                            [mString appendCharacter:ch];
                    }
                    else if (special)
                    {   char *o = ch_table[v].tex_ch;
                        if (o == NULL)
                        {   if (freport != NULL && option_warn)
                        {   fprintf(freport,
                                    "%s (%ld) : no LaTeX representation for ",
                                    html_fn, (long)ln);
                            if (html_ch[0] == '\0')
                                fprintf(freport, "character %c (decimal)\n", 
                                        (unsigned char) *str);
                            else
                                fprintf(freport, "sequence `&%s;'\n", html_ch);
                        }
                        }
                        else if (*o == '$')
                            if (in_math)
                                [mString appendFormat:@"%s", o+1];
                            else
                                [mString appendFormat:@"{%s$}", o];
                        else
                            [mString appendFormat:@"%s", o];
                    }
                    else if (in_math)
                    {   if (ch == '#' || ch == '%')
                            [mString appendFormat:@"\\%c", ch];
                        else
                            [mString appendCharacter:ch];
                    }
                    else
                    {   switch(ch)
                    {   case '\0' : break;
                                        case '\t': [mString appendString:@"        "]; break;
					case '_': case '{': case '}':
					case '#': case '$': case '%':
                       [mString appendFormat:@"{\\%c}", ch]; break;
                                        case '@' : [mString appendFormat:@"{\\char64}"]; break;
					case '[' :
					case ']' : [mString appendFormat:@"{$%c$}", ch]; break;
					case '~' : [mString appendString:@"\\~{}"]; break;
                                        case '^' : [mString appendString:@"\\^{}"]; break;
					case '|' : [mString appendString:@"{$|$}"]; break;
					case '\\': [mString appendString:@"{$\\backslash$}"]; break;
					case '&' : [mString appendString:@"\\&"]; break;
                        default: [mString appendCharacter:ch]; break;
                    }
                    }
                }
	}
    return mString;
}

- (NSArray *)sourceLinesBySplittingString;
{
    // ARM:  This code came from Art Isbell to cocoa-dev on Tue Jul 10 22:13:11 2001.  Comments are his.
    //       We were using componentsSeparatedByString:@"\r", but this is not robust.  Files from ScienceDirect
    //       have \n as newlines, so this code handles those cases as well as PubMed.
    NSUInteger stringLength = [self length];
    NSUInteger startIndex;
    NSUInteger lineEndIndex = 0;
    NSUInteger contentsEndIndex;
    NSRange range;
    NSMutableArray *sourceLines = [NSMutableArray array];
    
    // There is more than one way to terminate this loop.  Beware of an
    // invalid termination test which might exist in this untested example :-)
    while (lineEndIndex < stringLength)
    {
        // Include only a single character in range.  Not sure whether
        // this will work with empty lines, but if not, try a length of 0.
        range = NSMakeRange(lineEndIndex, 1);
        [self getLineStart:&startIndex 
                          end:&lineEndIndex 
                  contentsEnd:&contentsEndIndex 
                     forRange:range];
        
        // If you want to exclude line terminators...
        [sourceLines addObject:[self substringWithRange:NSMakeRange(startIndex, contentsEndIndex - startIndex)]];
    }
    return sourceLines;
}

- (NSString *)stringByEscapingGroupPlistEntities{
    static NSCharacterSet *escapedCharsSet = nil;
    if (escapedCharsSet == nil)
        escapedCharsSet = [NSCharacterSet characterSetWithCharactersInString:@"%{}<>@"];
    if ([self rangeOfCharacterFromSet:escapedCharsSet].location == NSNotFound)
        return self;
	NSMutableString *escapedValue = [self mutableCopy];
	// escape braces as they can give problems with btparse
	[escapedValue replaceOccurrencesOfString:@"%" withString:@"%25" options:0 range:NSMakeRange(0, [escapedValue length])]; // this should come first
	[escapedValue replaceOccurrencesOfString:@"{" withString:@"%7B" options:0 range:NSMakeRange(0, [escapedValue length])];
	[escapedValue replaceOccurrencesOfString:@"}" withString:@"%7D" options:0 range:NSMakeRange(0, [escapedValue length])];
	[escapedValue replaceOccurrencesOfString:@"<" withString:@"%3C" options:0 range:NSMakeRange(0, [escapedValue length])];
	[escapedValue replaceOccurrencesOfString:@">" withString:@"%3E" options:0 range:NSMakeRange(0, [escapedValue length])];
	[escapedValue replaceOccurrencesOfString:@"@" withString:@"%40" options:0 range:NSMakeRange(0, [escapedValue length])];
	return escapedValue;
}

- (NSString *)stringByUnescapingGroupPlistEntities{
    if ([self containsString:@"%"] == NO)
        return self;
	NSMutableString *escapedValue = [self mutableCopy];
	// escape braces as they can give problems with btparse, and angles as they can give problems with the plist xml
	[escapedValue replaceOccurrencesOfString:@"%7B" withString:@"{" options:0 range:NSMakeRange(0, [escapedValue length])];
	[escapedValue replaceOccurrencesOfString:@"%7D" withString:@"}" options:0 range:NSMakeRange(0, [escapedValue length])];
	[escapedValue replaceOccurrencesOfString:@"%3C" withString:@"<" options:0 range:NSMakeRange(0, [escapedValue length])];
	[escapedValue replaceOccurrencesOfString:@"%3E" withString:@">" options:0 range:NSMakeRange(0, [escapedValue length])];
	[escapedValue replaceOccurrencesOfString:@"%25" withString:@"%" options:0 range:NSMakeRange(0, [escapedValue length])]; // this should come last
	[escapedValue replaceOccurrencesOfString:@"%40" withString:@"@" options:0 range:NSMakeRange(0, [escapedValue length])]; // this should come last
	return escapedValue;
}

- (NSString *)lossyASCIIString{
    NSData *asciiData = [self dataUsingEncoding:NSASCIIStringEncoding];
    if (asciiData == nil) {
        NSMutableString *ms = [self mutableCopy];
        // do as much transliteration as possible, then strip all combining marks; works with ideographs as well
        CFStringTransform((__bridge CFMutableStringRef)ms, NULL, kCFStringTransformToLatin, FALSE);
        CFStringTransform((__bridge CFMutableStringRef)ms, NULL, kCFStringTransformStripCombiningMarks, FALSE);
        // final step to guarantee ASCII
        asciiData = [ms dataUsingEncoding:NSASCIIStringEncoding allowLossyConversion:YES];
    }
    return asciiData ? [[NSString alloc] initWithData:asciiData encoding:NSASCIIStringEncoding] : nil;
}

#pragma mark Comparisons

- (NSComparisonResult)caseInsensitiveNumericCompare:(NSString *)aStr{
    return [self compare:aStr
                 options:NSCaseInsensitiveSearch | NSNumericSearch
                   range:NSMakeRange(0, [self length])];
}

- (NSComparisonResult)localizedCaseInsensitiveNumericCompare:(NSString *)aStr{
    return [self compare:aStr
                 options:NSCaseInsensitiveSearch | NSNumericSearch
                   range:NSMakeRange(0, [self length])
                  locale:[NSLocale currentLocale]];
}

// -[NSString compare: options:NSNumericSearch] is buggy for string literals (tested on 10.4.3), but CFStringCompare() works and returns the same comparison constants.  Neither -[NSString compare:] or CFStringCompare() correctly handle negative numbers, though.
- (NSComparisonResult)numericCompare:(NSString *)otherString{
    NSDecimalNumber *a = [[NSDecimalNumber alloc] initWithString:self];
    NSDecimalNumber *b = [[NSDecimalNumber alloc] initWithString:otherString];
    NSComparisonResult ret = [a compare:b];
    return ret;
}

- (NSString *)stringByRemovingTeXAndStopWords;
{
    CFMutableStringRef modifiedSelf = CFStringCreateMutableCopy(CFAllocatorGetDefault(), CFStringGetLength((__bridge CFStringRef)self), (__bridge CFStringRef)self);
    BDDeleteArticlesForSorting(modifiedSelf);
    BDDeleteTeXForSorting(modifiedSelf);
    return CFBridgingRelease(modifiedSelf);
}
    
- (NSComparisonResult)localizedCaseInsensitiveNonTeXNonArticleCompare:(NSString *)otherString;
{
    
    // Check before passing to CFStringCompare, as a nil argument causes a crash.  The caller has to handle nil comparisons.
    NSParameterAssert(otherString != nil);
    
    CFAllocatorRef allocator = CFAllocatorGetDefault();
    CFMutableStringRef modifiedSelf = CFStringCreateMutableCopy(allocator, CFStringGetLength((__bridge CFStringRef)self), (__bridge CFStringRef)self);
    CFMutableStringRef modifiedOther = CFStringCreateMutableCopy(allocator, CFStringGetLength((__bridge CFStringRef)otherString), (__bridge CFStringRef)otherString);
    
    BDDeleteArticlesForSorting(modifiedSelf);
    BDDeleteArticlesForSorting(modifiedOther);
    BDDeleteTeXForSorting(modifiedSelf);
    BDDeleteTeXForSorting(modifiedOther);
    
    // the mutating functions above should only create an empty string, not a nil string
    BDSKASSERT(modifiedSelf != nil);
    BDSKASSERT(modifiedOther != nil);
    
    // CFComparisonResult returns same values as NSComparisonResult
    CFComparisonResult result = CFStringCompare(modifiedSelf, modifiedOther, kCFCompareCaseInsensitive | kCFCompareLocalized);
    CFRelease(modifiedSelf);
    CFRelease(modifiedOther);
    
    return result;
}

- (NSComparisonResult)sortCompare:(NSString *)other{
    BOOL otherIsEmpty = [NSString isEmptyString:other];
	if ([self isEqualToString:@""]) {
		return (otherIsEmpty)? NSOrderedSame : NSOrderedDescending;
	} else if (otherIsEmpty) {
		return NSOrderedAscending;
	}
	return [self localizedCaseInsensitiveNumericCompare:other];
}    

- (NSComparisonResult)triStateCompare:(NSString *)other{
    // we order increasingly as 0, -1, 1
    NSInteger myValue = [self triStateValue];
    NSInteger otherValue = [other triStateValue];
    if (myValue == otherValue)
        return NSOrderedSame;
    else if (myValue == 0 || otherValue == 1)
        return NSOrderedAscending;
    else 
        return NSOrderedDescending;
}    

- (BOOL)isCaseInsensitiveEqual:(NSString *)aString {
    return [self caseInsensitiveCompare:aString] == NSOrderedSame;
}

- (BOOL)isEquivalent:(id)other {
    if (self == other)
        return YES;
    if ([other isKindOfClass:[NSString class]] == NO)
        return NO;
    return [self isCaseInsensitiveEqual:other];
}

- (NSUInteger)equivalenceHash { return BDCaseInsensitiveStringHash((__bridge CFStringRef)self); }

#pragma mark Word searching

- (NSRange)rangeOfWord:(NSString *)searchString nonWordCharacters:(NSCharacterSet *)nonWordCharacters options:(NSStringCompareOptions)mask range:(NSRange)searchRange {
    NSRange range = [self rangeOfString:searchString options:mask range:searchRange];
    if (range.location == NSNotFound)
        return range;
    if ((range.location == 0 || [nonWordCharacters characterIsMember:[self characterAtIndex:range.location]]) && (NSMaxRange(range) == [self length] || [nonWordCharacters characterIsMember:[self characterAtIndex:NSMaxRange(range)]]))
        return range;
    if ((mask & NSAnchoredSearch))
        return NSMakeRange(NSNotFound, 0);
    if ((mask & NSBackwardsSearch) == 0) {
        if (NSMaxRange(searchRange) <= NSMaxRange(range) + [searchString length])
            return NSMakeRange(NSNotFound, 0);
        searchRange = NSMakeRange(NSMaxRange(range) + 1, NSMaxRange(searchRange) - NSMaxRange(range) - 1);
    } else {
        if (range.location >= searchRange.location + [searchString length])
            return NSMakeRange(NSNotFound, 0);
        searchRange.length = range.location - 1 - searchRange.location;
    }
    return [self rangeOfWord:searchString nonWordCharacters:nonWordCharacters options:mask range:searchRange];
}

- (NSRange)rangeOfWord:(NSString *)searchString nonWordCharacters:(NSCharacterSet *)nonWordCharacters options:(NSStringCompareOptions)mask {
    return [self rangeOfWord:searchString nonWordCharacters:nonWordCharacters options:mask range:NSMakeRange(0, [self length])];
}

- (NSRange)rangeOfWord:(NSString *)searchString nonWordCharacters:(NSCharacterSet *)nonWordCharacters {
    return [self rangeOfWord:searchString nonWordCharacters:nonWordCharacters options:0 range:NSMakeRange(0, [self length])];
}

#pragma mark -

- (BOOL)booleanValue{
    // check for "oui" for backard compatibility with French localization
    if([self isEqualToString:@"1"] ||
       [self compare:@"y" options:NSCaseInsensitiveSearch] == NSOrderedSame ||
       [self compare:@"yes" options:NSCaseInsensitiveSearch] == NSOrderedSame ||
       [self compare:@"oui" options:NSCaseInsensitiveSearch] == NSOrderedSame)
        return YES;
    else
        return NO;
}

- (NSControlStateValue)triStateValue{
    // check for "non" for backard compatibility with French localization
    if([self booleanValue]){
        return NSControlStateValueOn;
    }else if([self isEqualToString:@""] ||
             [self isEqualToString:@"0"] ||
             [self compare:@"n" options:NSCaseInsensitiveSearch] == NSOrderedSame ||
             [self compare:@"no" options:NSCaseInsensitiveSearch] == NSOrderedSame ||
             [self compare:@"non" options:NSCaseInsensitiveSearch] == NSOrderedSame){
        return NSControlStateValueOff;
    }else{
        return NSControlStateValueMixed;
    }
}

- (NSString *)acronymValueIgnoringWordLength:(NSUInteger)ignoreLength{
    NSMutableString *result = [NSMutableString string];
    NSString *component;
	NSUInteger currentIgnoreLength;
    
    for (NSString *comp in [self componentsSeparatedByString:@" "]) {
		currentIgnoreLength = ignoreLength;
        component = comp;
        if(![component isEqualToString:@""]) // stringByTrimmingCharactersInSet will choke on an empty string
            component = [component stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
		if([component length] > 1 && [component characterAtIndex:[component length] - 1] == '.')
			currentIgnoreLength = 0;
		if(![component isEqualToString:@""])
            component = [component stringByTrimmingCharactersInSet:[[NSCharacterSet alphanumericCharacterSet] invertedSet]];
		if([component length] > currentIgnoreLength)
            [result appendString:[[component substringToIndex:1] uppercaseString]];
    }
    return result;
}

#pragma mark -

- (BOOL)containsWord:(NSString *)aWord{
    
    NSRange subRange = [self rangeOfString:aWord];
    
    if(subRange.location == NSNotFound)
        return NO;
    
    NSInteger wordLength = [aWord length];
    NSInteger myLength = [self length];
    
    // trivial case; we contain the word, and have the same length
    if(myLength == wordLength)
        return YES;
    
    NSInteger beforeIndex, afterIndex;
    
    beforeIndex = subRange.location - 1;
    afterIndex = NSMaxRange(subRange);
    
    UniChar beforeChar = '\0', afterChar = '\0';
    
    if(beforeIndex >= 0)
        beforeChar = [self characterAtIndex:beforeIndex];
    
    if(afterIndex < myLength)
        afterChar = [self characterAtIndex:afterIndex];
    
    static NSCharacterSet *wordTestSet = nil;
    if(wordTestSet == nil){
        NSMutableCharacterSet *set = [[NSCharacterSet punctuationCharacterSet] mutableCopy];
        [set formUnionWithCharacterSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
        wordTestSet = [set copy];
    }
    
    // if a character appears before the start of the substring match, see if it is punctuation or whitespace
    if(beforeChar && [wordTestSet characterIsMember:beforeChar] == NO)
        return NO;
    
    // now check after the substring match
    if(afterChar && [wordTestSet characterIsMember:afterChar] == NO)
        return NO;
    
    return YES;
}

- (BOOL)hasCaseInsensitivePrefix:(NSString *)prefix;
{
    NSUInteger length = [prefix length];
    if(prefix == nil || length > [self length])
        return NO;
    
    return (CFStringCompareWithOptions((__bridge CFStringRef)self,(__bridge CFStringRef)prefix, CFRangeMake(0, length), kCFCompareCaseInsensitive) == kCFCompareEqualTo ? YES : NO);
}

#pragma mark -

- (NSArray *)componentsSeparatedByCharactersInSet:(NSCharacterSet *)charSet trimWhitespace:(BOOL)trim;
{
    return CFBridgingRelease(BDStringCreateComponentsSeparatedByCharacterSetTrimWhitespace(CFAllocatorGetDefault(), (__bridge CFStringRef)self, (__bridge CFCharacterSetRef)charSet, trim));
}

- (NSArray *)componentsSeparatedByFieldSeparators;
{
    NSCharacterSet *acSet = [[BDSKTypeManager sharedManager] separatorCharacterSetForField:BDSKKeywordsString];
    if([self rangeOfCharacterFromSet:acSet].length)
        return [self componentsSeparatedByCharactersInSet:acSet trimWhitespace:YES];
    else 
        return [self componentsSeparatedByAnd];
}

- (NSArray *)componentsSeparatedByAnd;
{
    return CFBridgingRelease(BDStringCreateComponentsBySeparatingByAnd(CFAllocatorGetDefault(), (__bridge CFStringRef)self));
}

- (NSArray *)componentsSeparatedByComma;
{
    return [self componentsSeparatedByCharactersInSet:[NSCharacterSet commaCharacterSet] trimWhitespace:YES];
}

- (NSIndexSet *)indexesOfCharactersInSet:(NSCharacterSet *)charSet
{
    NSRange r = [self rangeOfCharacterFromSet:charSet options:NSLiteralSearch];
    if (r.location == NSNotFound)
        return nil;
    NSMutableIndexSet *indexes = [[NSMutableIndexSet alloc] init];
    NSUInteger length = [self length];
    do {
        [indexes addIndex:r.location];
        if (r.location + 1 < length)
            r = [self rangeOfCharacterFromSet:charSet options:NSLiteralSearch range:NSMakeRange(r.location + 1, length - r.location - 1)];
        else
            break;
    } while (r.location != NSNotFound);
    return indexes;
}

- (NSString *)stringByCollapsingCharactersInSet:(NSCharacterSet *)charSet;
{
    return CFBridgingRelease(BDStringCreateByCollapsingCharactersInSet(CFAllocatorGetDefault(), (__bridge CFStringRef)self, (__bridge CFCharacterSetRef)charSet));
}

- (NSString *)stringByCollapsingAndTrimmingCharactersInSet:(NSCharacterSet *)charSet;
{
    return CFBridgingRelease(BDStringCreateByCollapsingAndTrimmingCharactersInSet(CFAllocatorGetDefault(), (__bridge CFStringRef)self, (__bridge CFCharacterSetRef)charSet));
}

- (NSString *)stringByNormalizingSpacesAndLineBreaks;
{
    return CFBridgingRelease(BDStringCreateByNormalizingWhitespaceAndNewlines(CFAllocatorGetDefault(), (__bridge CFStringRef)self));
}

- (NSString *)stringByAppendingEllipsis{
    return [NSString stringWithFormat:NSLocalizedString(@"%@\u2026", @"Appended ellipsis character"), self];
}

- (NSString *)stringBySurroundingWithSpacesIfNotEmpty 
{ 
    return [self isEqualToString:@""] ? self : [NSString stringWithFormat:@" %@ ", self];
}

- (NSString *)stringByAppendingSpaceIfNotEmpty
{
    return [self isEqualToString:@""] ? self : [self stringByAppendingString:@" "];
}

- (NSString *)stringByAppendingDoubleSpaceIfNotEmpty
{
    return [self isEqualToString:@""] ? self : [self stringByAppendingString:@"  "];
}

- (NSString *)stringByPrependingSpaceIfNotEmpty
{
    return [self isEqualToString:@""] ? self : [NSString stringWithFormat:@" %@", self];
}

- (NSString *)stringByAppendingCommaIfNotEmpty
{
    return [self isEqualToString:@""] ? self : [self stringByAppendingString:@","];
}

- (NSString *)stringByAppendingFullStopIfNotEmpty
{
    return ([self isEqualToString:@""] || [[NSCharacterSet endPunctuationCharacterSet] characterIsMember:[self lastCharacter]]) ? self : [self stringByAppendingString:@"."];
}

- (NSString *)stringByAppendingCommaAndSpaceIfNotEmpty
{
    return [self isEqualToString:@""] ? self : [self stringByAppendingString:@", "];
}

- (NSString *)stringByAppendingFullStopAndSpaceIfNotEmpty
{
    return [self isEqualToString:@""] ? self : [self stringByAppendingString:([[NSCharacterSet endPunctuationCharacterSet] characterIsMember:[self lastCharacter]] ? @" " : @". ")];
}

- (NSString *)stringByPrependingCommaAndSpaceIfNotEmpty
{
    return [self isEqualToString:@""] ? self : [NSString stringWithFormat:@", %@", self];
}

- (NSString *)stringByPrependingFullStopAndSpaceIfNotEmpty
{
    return [self isEqualToString:@""] ? self : [NSString stringWithFormat:@". %@", self];
}

- (NSString *)quotedStringIfNotEmpty 
{ 
    return [self isEqualToString:@""] ? self : [NSString stringWithFormat:@"\"%@\"", self];
}

- (NSString *)parenthesizedStringIfNotEmpty
{
    return [self isEqualToString:@""] ? self : [NSString stringWithFormat:@"(%@)", self];
}

- (NSString *)titlecaseString;
{
    CFAllocatorRef alloc = CFGetAllocator((CFStringRef)self);
    CFMutableStringRef mutableString = CFStringCreateMutableCopy(alloc, 0, (__bridge CFStringRef)self);
    CFLocaleRef locale = CFLocaleCopyCurrent();
    CFStringCapitalize(mutableString, locale);
    CFRelease(locale);
    
    CFArrayRef comp = BDStringCreateComponentsSeparatedByCharacterSetTrimWhitespace(alloc, mutableString, CFCharacterSetGetPredefined(kCFCharacterSetWhitespace), TRUE);
    CFRelease(mutableString);
    NSMutableArray *words = nil;
    
    if (comp) {
        words = CFBridgingRelease(CFArrayCreateMutableCopy(alloc, CFArrayGetCount(comp), comp));
        CFRelease(comp);
    }
    
    const NSString *uppercaseWords[] = {
        @"A",
        @"An",
        @"The",
        @"Of",
        @"And",
    };
    
    const NSString *lowercaseWords[] = {
        @"a",
        @"an",
        @"the",
        @"of",
        @"and",
    };
    
    NSUInteger i, j, iMax = sizeof(uppercaseWords) / sizeof(NSString *);
    
    for (i = 0; i < iMax; i++) {
        
        const NSString *ucWord = uppercaseWords[i];
        const NSString *lcWord = lowercaseWords[i];
        
        // omit the first word, since it should always be capitalized
        while (NSNotFound != (j = [words indexOfObject:ucWord]) && j > 0)
            [words replaceObjectAtIndex:j withObject:lcWord];
    }
    
    NSString *toReturn = nil;
    if (words) {
        toReturn = CFBridgingRelease(CFStringCreateByCombiningStrings(alloc, (__bridge CFArrayRef)words, CFSTR(" ")));
    }
    return toReturn;
}

- (NSString *)stringByTrimmingFromLastPunctuation{
    NSRange range = [self rangeOfCharacterFromSet:[NSCharacterSet punctuationCharacterSet] options:NSBackwardsSearch];
    
    if(range.location != NSNotFound && (range.location += 1) < [self length])
        return [self substringWithRange:NSMakeRange(range.location, [self length] - range.location)];
    else
        return self;
}

- (NSString *)stringByTrimmingPrefixCharactersFromSet:(NSCharacterSet *)characterSet;
{
    NSString *string = nil;
    NSScanner *scanner = [[NSScanner alloc] initWithString:self];
    [scanner setCharactersToBeSkipped:nil];
    [scanner scanCharactersFromSet:characterSet intoString:nil];
    NSRange range = NSMakeRange(0, [scanner scanLocation]);
    
    if(range.length){
        NSMutableString *mutableCopy = [self mutableCopy];
        [mutableCopy deleteCharactersInRange:range];
        string = mutableCopy;
    }
    return string ?: self;
}

- (NSString *)stringByDeletingCharactersInSet:(NSCharacterSet *)removeSet;
{
    if ([self rangeOfCharacterFromSet:removeSet].length == 0)
        return self;
    NSMutableString *string = [self mutableCopy];
    [string deleteCharactersInCharacterSet:removeSet];
    return string;
}

- (NSString *)stringByReplacingCharactersInSet:(NSCharacterSet *)set withString:(NSString *)replaceString;
{
    if ([self rangeOfCharacterFromSet:set].length == 0)
        return self;
    NSMutableString *string = [self mutableCopy];
    [string replaceOccurrencesOfCharactersInSet:set withString:replaceString];
    return string;
}

- (NSString *)stringByReplacingComposedCharacters;
{
    NSMutableString *string = [self mutableCopy];
    [string replaceComposedCharacters];
    return string;
}

- (NSString *)stringByRemovingWhitespace {
    return [self stringByDeletingCharactersInSet:[NSCharacterSet whitespaceCharacterSet]];
}

- (NSString *)stringByRemovingReturns {
    return [self stringByDeletingCharactersInSet:[NSCharacterSet newlineCharacterSet]];
}

- (NSString *)stringByRemovingString:(NSString *)removeString {
    if ([removeString length] == 0 || [self rangeOfString:removeString].length == 0)
        return self;
    return [[self componentsSeparatedByString:removeString] componentsJoinedByString:@""];
}

// This method is copied from NSString-OFStringExtensions.m
- (NSString *)stringByRemovingPrefix:(NSString *)prefix {
    NSUInteger length = [prefix length];
    if (length && [self hasPrefix:prefix])
        return [self substringFromIndex:length];
    return self;
}

// This method is copied from NSString-OFStringExtensions.m
- (NSString *)stringByRemovingSuffix:(NSString *)suffix {
    NSUInteger length = [suffix length];
    if (length && [self hasSuffix:suffix])
        return [self substringToIndex:[self length] - length];
    return self;
}

- (NSString *)stringByRemovingSurroundingWhitespaceAndNewlines {
    return [self stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
}

- (NSString *)stringByRemovingSurroundingWhitespace {
    return [self stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceCharacterSet]];
}

- (NSString *)stringByCollapsingWhitespace {
    return [self stringByCollapsingAndTrimmingCharactersInSet:[NSCharacterSet whitespaceCharacterSet]];
}

- (NSString *)stringByCollapsingWhitespaceAndRemovingSurroundingWhitespace {
    return [self stringByCollapsingAndTrimmingCharactersInSet:[NSCharacterSet whitespaceCharacterSet]];
}

- (NSString *)stringByCollapsingWhitespaceAndNewlines {
    return [self stringByCollapsingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
}

- (NSString *)stringByCollapsingWhitespaceAndNewlinesAndRemovingSurroundingWhitespaceAndNewlines {
    return [self stringByCollapsingAndTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
}

- (NSString *)oneCharacterPrefix {
    return [self substringToIndex:MIN(1, [self length])];
}

- (NSString *)twoCharacterPrefix {
    return [self substringToIndex:MIN(2, [self length])];
}

- (NSString *)threeCharacterPrefix {
    return [self substringToIndex:MIN(3, [self length])];
}

- (NSString *)oneCharacterSuffix {
    return [self substringFromIndex:MAX(1, [self length]) - 1];
}

- (NSString *)twoCharacterSuffix {
    return [self substringFromIndex:MAX(2, [self length]) - 2];
}

- (NSString *)threeCharacterSuffix {
    return [self substringFromIndex:MAX(3, [self length]) - 3];
}

// This method is copied and modified from NSString-OFStringExtensions.m
- (NSString *)fullyEncodeAsIURI {
    static const char hexDigits[16] = {'0', '1', '2', '3', '4', '5', '6', '7', '8', '9', 'A', 'B', 'C', 'D', 'E', 'F'};
    static NSCharacterSet *unsafeCharacterSet = nil;
    if (unsafeCharacterSet == nil) {
        // unsafeCharacterSet is approximately the inverse of the set of characters that may appear in a URI according to RFC2396.  Note that it's a bit different from AcceptableCharacterSet; it has a different purpose.
        NSMutableCharacterSet *tmpSet = [NSMutableCharacterSet characterSetWithCharactersInString:@"!$%&'()*+,-./0123456789:;=?@ABCDEFGHIJKLMNOPQRSTUVWXYZ_abcdefghijklmnopqrstuvwxyz~"];
        // Note: RFC2396 requires us to escape backslashes, carets, and pipes, which we don't do because this prevents us from interoperating with some web servers which don't correctly decode their requests.  See <bug://bugs/4467>: Should we stop escaping the pipe | char in URLs? (breaks counters, lycos.de).
        [tmpSet addCharactersInString:@"\\^|"];
        [tmpSet invert];
        unsafeCharacterSet = [tmpSet copy];
    }
    
    // Omni uses the inverse check here, which seems to completely negate the use of this method
    if ([self rangeOfCharacterFromSet:unsafeCharacterSet].length == 0)
        return self;
    
    NSData *utf8Data = [self dataUsingEncoding:NSUTF8StringEncoding allowLossyConversion:NO];
    const unsigned char *source = [utf8Data bytes];
    NSUInteger sourceSize = [utf8Data length];
    NSUInteger destSize = sourceSize;
    
    if (destSize < 20)
        destSize *= 3;
    else
        destSize += ( destSize >> 1 );
    
    unsigned char *dest = malloc(destSize);
    NSUInteger i, j = 0;
    
    for (i = 0; i < sourceSize; i++) {
        unsigned char ch = source[i];
        
        // Headroom: we may insert up to three bytes into destination.
        if (j + 3 >= destSize) {
            NSInteger newSize = destSize + ( destSize >> 1 );
            dest = realloc(dest, newSize);
            destSize = newSize;
        }
        
        if ([unsafeCharacterSet characterIsMember:ch]) {
            dest[j++] = '%';
            dest[j++] = (unichar)hexDigits[((ch & 0xF0) >> 4)];
            dest[j++] = (unichar)hexDigits[(ch & 0x0F)];
        } else {
            dest[j++] = ch;
        }
    }
    
    NSString *resultString = CFBridgingRelease(CFStringCreateWithBytes(kCFAllocatorDefault, dest, j, kCFStringEncodingASCII, FALSE));
    free(dest);
    
    return resultString;
}

- (NSData *)sha1Signature {
    return [[self dataUsingEncoding:NSUTF8StringEncoding] sha1Signature];
}

// NS and CF character sets won't find these, due to the way CFString handles surrogate pairs.  The surrogate pair inlines were borrowed from CFCharacterSetPriv.h in CF-lite-476.13.
static inline bool __SKIsSurrogateHighCharacter(const UniChar character) {
    return ((character >= 0xD800UL) && (character <= 0xDBFFUL) ? true : false);
}

static inline bool __SKIsSurrogateLowCharacter(const UniChar character) {
    return ((character >= 0xDC00UL) && (character <= 0xDFFFUL) ? true : false);
}

static inline bool __SKIsSurrogateCharacter(const UniChar character) {
    return ((character >= 0xD800UL) && (character <= 0xDFFFUL) ? true : false);
}

static inline UTF32Char __SKGetLongCharacterForSurrogatePair(const UniChar surrogateHigh, const UniChar surrogateLow) {
    return ((surrogateHigh - 0xD800UL) << 10) + (surrogateLow - 0xDC00UL) + 0x0010000UL;
}

static inline bool __SKIsPrivateUseCharacter(const UTF32Char ch)
{
    return ((ch >= 0xE000UL && ch <= 0xF8FFUL) ||    /* private use area */
            (ch >= 0xF0000UL && ch <= 0xFFFFFUL) ||  /* supplementary private use A */
            (ch >= 0x100000UL && ch <= 0x10FFFFUL)); /* supplementary private use B */
}

// Remove anything in the private use planes, and/or malformed surrogate pair sequences rdar://problem/6273932
- (NSString *)stringByRemovingAliens {
    
    // make a mutable copy only if needed
    CFMutableStringRef theString = NULL;
    
    CFStringInlineBuffer inlineBuffer;
    CFIndex length = [self length];
    
    // use the current mutable string with the inline buffer, but make a new mutable copy if needed
    CFStringInitInlineBuffer((__bridge CFStringRef)self, &inlineBuffer, CFRangeMake(0, length));
    UniChar ch;
    
#define DELETE_CHARACTERS(n) do{if(NULL==theString){theString=CFStringCreateMutableCopy(NULL, length, (__bridge CFStringRef)self);};CFStringDelete(theString, CFRangeMake(delIdx, n));} while(0)
    
    // idx is current index into the inline buffer, and delIdx is current index in the mutable string
    CFIndex idx = 0, delIdx = 0;
    while(idx < length){
        ch = CFStringGetCharacterFromInlineBuffer(&inlineBuffer, idx);
        if (__SKIsPrivateUseCharacter(ch)) {
            DELETE_CHARACTERS(1);
        } else if (__SKIsSurrogateCharacter(ch)) {
            
            if ((idx + 1) < length) {
                
                UniChar highChar = ch;
                UniChar lowChar = CFStringGetCharacterFromInlineBuffer(&inlineBuffer, idx + 1);
                // if we only have half of a surrogate pair, delete the offending character
                if (__SKIsSurrogateLowCharacter(lowChar) == false || __SKIsSurrogateHighCharacter(highChar) == false) {
                    DELETE_CHARACTERS(1);
                    // only deleted a single char, so don't need to adjust idx
                } else if (__SKIsPrivateUseCharacter(__SKGetLongCharacterForSurrogatePair(highChar, lowChar))) {
                    // remove the pair; can't display private use characters
                    DELETE_CHARACTERS(2);
                    // adjust since we removed two characters...
                    idx++;
                } else {
                    // valid surrogate pair, so we'll leave it alone
                    delIdx += 2;
                    idx++;
                }
                
            } else {
                // insufficient length for this to be a valid sequence, so it's only half of a surrogate pair
                DELETE_CHARACTERS(1);
            }
            
        } else {
            // keep track of our index in the copy and the original
            delIdx++;
        }
        idx++;
    }
    
    return CFBridgingRelease(theString) ?: self;
}

#pragma mark Paths

// These methods are copied and modified from NSString-OFStringExtensions.m

+ (NSString *)pathSeparator {
    return [NSOpenStepRootDirectory() substringToIndex:1];
}

- (NSArray *)commonRootPathComponentsOfComponents:(NSArray *)fileComponents components:(NSArray **)components otherComponents:(NSArray **)otherComponents {
    NSArray *array = [self pathComponents];
    NSUInteger i, minLength = MIN([array count], [fileComponents count]);
    NSMutableArray *resultArray = [NSMutableArray arrayWithCapacity:minLength];

    for (i = 0; i < minLength; i++) {
        if ([[array objectAtIndex:i] isEqualToString:[fileComponents objectAtIndex:i]])
            [resultArray addObject:[array objectAtIndex:i]];
        else
            break;
    }
        
    if ([resultArray count] == 0)
        return nil;

    if (components)
        *components = [array subarrayWithRange:NSMakeRange(i, [array count] - i)];
    if (otherComponents)
        *otherComponents = [fileComponents subarrayWithRange:NSMakeRange(i, [fileComponents count] - i)];
    
    return resultArray;
}

+ (NSString *)commonRootPathOfFiles:(NSArray *)filenames {
    if ([filenames count] < 2)
        return [filenames firstObject];
    
    NSArray *components = nil;
    for (NSString *filename in filenames) {
        if (components)
            components = [filename commonRootPathComponentsOfComponents:components components:NULL otherComponents:NULL];
        else
            components = [filename pathComponents];
    }
    return [NSString pathWithComponents:components];
}

- (NSString *)relativePathFromPath:(NSString *)basePath {
    NSArray *commonRoot, *myUniquePart, *baseUniquePart;
    NSInteger numberOfStepsUp, i;
    NSArray *baseComponents = [[basePath stringByStandardizingPath] pathComponents];

    commonRoot = [[self stringByStandardizingPath] commonRootPathComponentsOfComponents:baseComponents components:&myUniquePart otherComponents:&baseUniquePart];
    if (commonRoot == nil || [commonRoot count] == 0)
        return self;
    
    numberOfStepsUp = [baseUniquePart count];
    if ([[baseUniquePart lastObject] isEqualToString:@""])
        numberOfStepsUp--;
    if (numberOfStepsUp == 0)
        return [NSString pathWithComponents:myUniquePart];
    
    NSMutableArray *stepsUpArray = [myUniquePart mutableCopy];
    for (i = 0; i < numberOfStepsUp; i++) {
        NSString *steppingUpPast = [baseUniquePart objectAtIndex:i];
        if ([steppingUpPast isEqualToString:@".."]) {
            if ([[stepsUpArray objectAtIndex:0] isEqualToString:@".."])
                [stepsUpArray removeObjectAtIndex:0];
            else {
                // Gack! Just give up.
                return nil;
            }
        } else
            [stepsUpArray insertObject:@".." atIndex:0];
    }

    return [[NSString pathWithComponents:stepsUpArray] stringByStandardizingPath];
}

- (NSString *)stringByNormalizingPath {
    // Split on slashes and chop out '.' and '..' correctly.
    NSArray *pathElements = [self pathComponents];
    NSUInteger i, count = [pathElements count], preserveCount;
    NSMutableArray *newPathElements = [NSMutableArray arrayWithCapacity:count];
    if (count > 0 && [[pathElements objectAtIndex:0] isEqualToString:@"/"])
        preserveCount = 1;
    else
        preserveCount = 0;
    for (i = 0; i < count; i++) {
        NSString *pathElement = [pathElements objectAtIndex:i];
        if ([pathElement isEqualToString:@".."]) {
            if (count > preserveCount)
                [newPathElements removeLastObject];
        } else if ([pathElement isEqualToString:@"."] == NO)
            [newPathElements addObject:pathElement];
    }
    return [NSString pathWithComponents:newPathElements];
}

#pragma mark HTML/XML

- (NSString *)stringByConvertingHTMLLineBreaks{
    NSMutableString *rv = [self mutableCopy];
    [rv replaceOccurrencesOfString:@"\n" 
                        withString:@"<br>"
                           options:NSCaseInsensitiveSearch
                             range:NSMakeRange(0,[self length])];
    return rv;
}

- (NSString *)stringByEscapingBasicXMLEntitiesUsingUTF8;
{
    return CFBridgingRelease(BDXMLCreateStringWithEntityReferencesInCFEncoding((__bridge CFStringRef)self, kCFStringEncodingUTF8));
}
    
#define APPEND_PREVIOUS() \
    if (ptr > begin) \
        [result appendString:[[NSString alloc] initWithCharacters:begin length:(ptr - begin)]]; \
    begin = ptr + 1;

// Stolen and modified from the OmniFoundation -htmlString.
- (NSString *)htmlStringEscapingBreak:(BOOL)escapeBreak;
{
    unichar *ptr, *begin, *end;
    NSMutableString *result;
    NSInteger length;
    
    length = [self length];
    ptr = malloc(length * sizeof(unichar));
    void *originalPtr = ptr;
    end = ptr + length;
    [self getCharacters:ptr];
    result = [NSMutableString stringWithCapacity:length];
    
    begin = ptr;
    while (ptr < end) {
        if (*ptr > 127) {
            APPEND_PREVIOUS();
            [result appendFormat:@"&#%ld;", (long)*ptr];
        } else if (*ptr == '&') {
            APPEND_PREVIOUS();
            [result appendString:@"&amp;"];
        } else if (*ptr == '\"') {
            APPEND_PREVIOUS();
            [result appendString:@"&quot;"];
        } else if (*ptr == '<') {
             APPEND_PREVIOUS();
            [result appendString:@"&lt;"];
        } else if (*ptr == '>') {
            APPEND_PREVIOUS();
            [result appendString:@"&gt;"];
        } else if (*ptr == '\n') {
            APPEND_PREVIOUS();
            if (escapeBreak == NO)
                [result appendString:@"<br/>"];
            else if (ptr + 1 != end && *(ptr + 1) == '\n') {
                [result appendString:@"&lt;p&gt;"];
                ptr++;
            } else
                [result appendString:@"&lt;br&gt;"];
        }
        ptr++;
    }
    APPEND_PREVIOUS();
    free(originalPtr);
    return result;
}

- (NSString *)htmlString {
    return [self htmlStringEscapingBreak:NO];
}

- (NSString *)xmlString {
    return [self htmlStringEscapingBreak:YES];
}

- (NSString *)csvString;
{
    unichar *ptr, *begin, *end;
    NSMutableString *result;
    NSInteger length;
    BOOL isQuoted, needsSpace;
    
    length = [self length];
    ptr = malloc(length * sizeof(unichar));
    void *originalPtr = ptr;
    end = ptr + length;
    [self getCharacters:ptr];
    result = [NSMutableString stringWithCapacity:length];
    isQuoted = length > 0 && (*ptr == ' ' || *(end-1) == ' ');
    needsSpace = NO;
    
    if(isQuoted == NO && [self rangeOfCharacterFromSet:[NSCharacterSet characterSetWithCharactersInString:@"\n\r\t\","]].length == 0) {
        free(originalPtr);
        return self;
    }
    
    begin = ptr;
    while (ptr < end) {
        switch (*ptr) {
            case '\n':
            case '\r':
                APPEND_PREVIOUS();
                if (needsSpace)
                    [result appendString:@" "];
            case ' ':
            case '\t':
                needsSpace = NO;
                break;
            case '"':
                APPEND_PREVIOUS();
                [result appendString:@"\"\""];
            case ',':
                isQuoted = YES;
            default:
                needsSpace = YES;
                break;
        }
        ptr++;
    }
    APPEND_PREVIOUS();
    if (isQuoted) {
        [result insertString:@"\"" atIndex:0];
        [result appendString:@"\""];
    }
    free(originalPtr);
    return result;
}

- (NSString *)tsvString;
{
    if([self rangeOfCharacterFromSet:[NSCharacterSet characterSetWithCharactersInString:@"\t\n\r"]].length == 0)
        return self;
    
    unichar *ptr, *begin, *end;
    NSMutableString *result;
    NSInteger length;
    BOOL needsSpace;
    
    length = [self length];
    ptr = malloc(length * sizeof(unichar));
    void *originalPtr = ptr;
    end = ptr + length;
    [self getCharacters:ptr];
    result = [NSMutableString stringWithCapacity:length];
    needsSpace = NO;
    
    begin = ptr;
    while (ptr < end) {
        switch (*ptr) {
            case '\t':
                needsSpace = YES;
            case '\n':
            case '\r':
                APPEND_PREVIOUS();
                if (needsSpace)
                    [result appendString:@" "];
            case ' ':
                needsSpace = NO;
                break;
            default:
                needsSpace = YES;
                break;
        }
        ptr++;
    }
    APPEND_PREVIOUS();
    free(originalPtr);
    return result;
}

#pragma mark -
#pragma mark Script arguments

// parses a space separated list of shell script argments
// allows quoting parts of an argument and escaped characters outside quotes, according to shell rules
- (NSArray *)shellScriptArgumentsArray {
    static NSCharacterSet *specialChars = nil;
    static NSCharacterSet *quoteChars = nil;
    
    if (specialChars == nil) {
        NSMutableCharacterSet *tmpSet = [[NSCharacterSet whitespaceAndNewlineCharacterSet] mutableCopy];
        [tmpSet addCharactersInString:@"\\\"'`"];
        specialChars = [tmpSet copy];
        quoteChars = [NSCharacterSet characterSetWithCharactersInString:@"\"'`"];
    }
    
    NSScanner *scanner = [NSScanner scannerWithString:self];
    NSString *s = nil;
    unichar ch = 0;
    NSMutableString *currArg = [scanner isAtEnd] ? nil : [NSMutableString string];
    NSMutableArray *arguments = [NSMutableArray array];
    
    [scanner setCharactersToBeSkipped:nil];
    [scanner scanCharactersFromSet:[NSCharacterSet whitespaceAndNewlineCharacterSet] intoString:NULL];
    
    while ([scanner isAtEnd] == NO) {
        if ([scanner scanUpToCharactersFromSet:specialChars intoString:&s])
            [currArg appendString:s];
        if ([scanner scanCharacter:&ch] == NO)
            break;
        if ([[NSCharacterSet whitespaceAndNewlineCharacterSet] characterIsMember:ch]) {
            // argument separator, add the last one we found and ignore more whitespaces
            [scanner scanCharactersFromSet:[NSCharacterSet whitespaceAndNewlineCharacterSet] intoString:NULL];
            if (currArg)
                [arguments addObject:currArg];
            currArg = [scanner isAtEnd] ? nil : [NSMutableString string];
        } else if (ch == '\\') {
            // escaped character
            if ([scanner scanCharacter:&ch] == NO)
                [NSException raise:NSInternalInconsistencyException format:@"Missing character"];
            if ([currArg length] == 0 && [[NSCharacterSet newlineCharacterSet] characterIsMember:ch])
                // ignore escaped newlines between arguments, as they should be considered whitespace
                [scanner scanCharactersFromSet:[NSCharacterSet newlineCharacterSet] intoString:NULL];
            else // real escaped character, just add the character, so we can ignore it if it is a special character
                [currArg appendCharacter:ch];
        } else if ([quoteChars characterIsMember:ch]) {
            // quoted part of an argument, scan up to the matching quote
            if ([scanner scanUpToCharactersFromSet:[NSCharacterSet characterSetWithRange:NSMakeRange(ch, 1)] intoString:&s])
                [currArg appendString:s];
            if ([scanner scanCharacter:NULL] == NO)
                [NSException raise:NSInternalInconsistencyException format:@"Unmatched %C", ch];
        }
    }
    if (currArg)
        [arguments addObject:currArg];
    return arguments;
}

// parses a comma separated list of AppleScript type arguments
- (NSArray *)appleScriptArgumentsArray {
    NSMutableArray *arguments = [NSMutableArray array];
    NSScanner *scanner = [NSScanner scannerWithString:self];
    unichar ch = 0;
    id object;
    
    [scanner setCharactersToBeSkipped:nil];
    
    while ([scanner isAtEnd] == NO) {
        if ([scanner scanAppleScriptValueUpToCharactersInSet:[NSCharacterSet commaCharacterSet] intoObject:&object])
            [arguments addObject:object];
        if ([scanner scanCharacter:&ch] == NO)
            break;
        if (ch != ',')
            [NSException raise:NSInternalInconsistencyException format:@"Missing ,"];
    }
    return arguments;
}

#pragma mark Some convenience keys for templates

- (NSURL *)url {
    NSURL *url = nil;
    if ([self rangeOfString:@"://"].location != NSNotFound)
        url = [NSURL URLWithStringByNormalizingPercentEscapes:self];
    else
        url = [NSURL fileURLWithPath:[self stringByExpandingTildeInPath]];
    return url;
}

- (NSAttributedString *)linkedText {
    return [[NSAttributedString alloc] initWithString:self attributeName:NSLinkAttributeName attributeValue:[self url]];
}

- (NSAttributedString *)icon {
    return [[self url] icon];
}

- (NSAttributedString *)smallIcon {
    return [[self url] smallIcon];
}

- (NSAttributedString *)linkedIcon {
    return [[self url] linkedIcon];
}

- (NSAttributedString *)linkedSmallIcon {
    return [[self url] linkedSmallIcon];
}

- (NSArray *)SkimNotes {
    return [[self url] SkimNotes];
}

- (NSString *)textSkimNotes {
    return [[self url] textSkimNotes];
}

- (NSAttributedString *)richTextSkimNotes {
    return [[self url] richTextSkimNotes];
}

- (NSString *)titleCapitalizedString {
    NSScanner *scanner = [[NSScanner alloc] initWithString:self];
    NSString *s = nil;
    NSMutableString *returnString = [NSMutableString stringWithCapacity:[self length]];
    NSInteger nesting = 0;
    unichar ch;
    NSUInteger location;
    NSRange range;
    BOOL foundFirstLetter = NO;
    
    [scanner setCharactersToBeSkipped:nil];
    
    while([scanner isAtEnd] == NO){
        if([scanner scanUpToCharactersFromSet:[NSCharacterSet curlyBraceCharacterSet] intoString:&s])
            [returnString appendString:nesting == 0 ? [s lowercaseString] : s];
        if (foundFirstLetter == NO) {
            range = [returnString rangeOfCharacterFromSet:[NSCharacterSet letterCharacterSet]];
            if (range.location != NSNotFound) {
                foundFirstLetter = YES;
                if (nesting == 0)
                    [returnString replaceCharactersInRange:range withString:[[returnString substringWithRange:range] uppercaseString]];
            }
        }
        if([scanner scanCharacter:&ch] == NO)
            break;
        [returnString appendCharacter:ch];
        location = [scanner scanLocation];
        if(location > 0 && [self characterAtIndex:location - 1] == '\\')
            continue;
        if(ch == '{')
            nesting++;
        else
            nesting--;
    }
    
    return returnString;
}

- (NSString *)firstLetter{
    return [self length] ? [self substringToIndex:1] : nil;
}

- (NSString *)stringByAddingPercentEscapesIncludingReserved{
    static NSCharacterSet *URLNonReservedAllowedCharacterSet = nil;
    if (URLNonReservedAllowedCharacterSet == nil) {
        NSMutableCharacterSet *tmpSet = [[NSCharacterSet URLPathAllowedCharacterSet] mutableCopy];
        [tmpSet removeCharactersInString:@";/?:@&=+$,"];
        URLNonReservedAllowedCharacterSet = [tmpSet copy];
    }
    return [self stringByAddingPercentEncodingWithAllowedCharacters:URLNonReservedAllowedCharacterSet];
}

- (NSString *)stringByAddingPercentEscapesForPath{
    return [self stringByAddingPercentEncodingWithAllowedCharacters:[NSCharacterSet URLPathAllowedCharacterSet]];
}

- (NSString *)stringByAddingPercentEscapesForQueryTerm{
    static NSCharacterSet *URLQueryTermAllowedCharacterSet = nil;
    if (URLQueryTermAllowedCharacterSet == nil) {
        NSMutableCharacterSet *tmpSet = [[NSCharacterSet URLQueryAllowedCharacterSet] mutableCopy];
        [tmpSet removeCharactersInString:@"?=&"];
        URLQueryTermAllowedCharacterSet = [tmpSet copy];
    }
    return [self stringByAddingPercentEncodingWithAllowedCharacters:URLQueryTermAllowedCharacterSet];
}

- (NSString *)stringByAddingMinimalPercentEscapes{
    static NSCharacterSet *URLAllAllowedCharacterSet = nil;
    if (URLAllAllowedCharacterSet == nil) {
        NSMutableCharacterSet *tmpSet = [[NSCharacterSet URLQueryAllowedCharacterSet] mutableCopy];
        [tmpSet addCharactersInString:@"#%[]"];
        URLAllAllowedCharacterSet = [tmpSet copy];
    }
    return [self stringByAddingPercentEncodingWithAllowedCharacters:URLAllAllowedCharacterSet];
}

- (NSString *)stringByAddingPercentEscapes{
    // URLQueryAllowedCharacterSet and URLFragmentAllowedCharacterSet
    // corresponds to the default set in CFURLCreateStringByAddingPercentEscapes
    return [self stringByAddingPercentEncodingWithAllowedCharacters:[NSCharacterSet URLQueryAllowedCharacterSet]];
}

- (NSString *)stringByReplacingPercentEscapes{
    return [self stringByRemovingPercentEncoding];
}

- (unichar)firstCharacter{
    return [self length] ? [self characterAtIndex:0] : '\0';
}

- (unichar)lastCharacter{
    return [self length] ? [self characterAtIndex:[self length] - 1] : '\0';
}

- (NSString *)lowercaseFirst{
    return [[[self substringToIndex:1] lowercaseString] stringByAppendingString:[self substringFromIndex:1]];
}

- (NSString *)uppercaseFirst{
    return [[[self substringToIndex:1] uppercaseString] stringByAppendingString:[self substringFromIndex:1]];
}

@end


@implementation NSMutableString (BDSKExtensions)

- (BOOL)isMutableString {
    BOOL isMutable = YES;
    @try{
        unichar ch = 'X';
        CFStringAppendCharacters((__bridge CFMutableStringRef)self, &ch, 1);
    }
    @catch(NSException *localException){
        if([[localException name] isEqual:NSInvalidArgumentException])
            isMutable = NO;
        else
            @throw;
    }
    @catch(id localException){
        @throw;
    }
    
    [self deleteCharactersInRange:NSMakeRange([self length] - 1, 1)];
    return isMutable;
}

- (void)deleteCharactersInCharacterSet:(NSCharacterSet *)characterSet {
    BDDeleteCharactersInCharacterSet((__bridge CFMutableStringRef)self, (__bridge CFCharacterSetRef)characterSet);
}

- (void)deleteUnescapedCharactersInCharacterSet:(NSCharacterSet *)characterSet {
    BDDeleteUnescapedCharactersInCharacterSet((__bridge CFMutableStringRef)self, (__bridge CFCharacterSetRef)characterSet);
}

- (void)replaceOccurrencesOfCharactersInSet:(NSCharacterSet *)set withString:(NSString *)replaceString {
    BDReplaceCharactersInCharacterSet((__bridge CFMutableStringRef)self, (__bridge CFCharacterSetRef)set, (__bridge CFStringRef)replaceString);
}

- (void)replaceComposedCharacters {
    BDReplaceComposedCharacters((__bridge CFMutableStringRef)self);
}

- (void)appendCharacter:(unichar)ch {
    CFStringAppendCharacters((__bridge CFMutableStringRef)self, &ch, 1);
}

// This method is copied from NSMutableString-OFStringExtensions.m
- (void)appendStrings:(NSString *)first, ... {
    va_list argList;
    NSString *next;
    if (first == nil)
        return;
    [self appendString:first];
    va_start(argList, first);
    while ((next = va_arg(argList, NSString *)))
        [self appendString:next];
    va_end(argList);
}

- (void)backslashEscapeCharactersInSet:(NSCharacterSet *)charSet {
    NSRange r = [self rangeOfCharacterFromSet:charSet options:NSLiteralSearch];
    while (r.length) {
        NSUInteger start;
        if (r.location == 0 || [self characterAtIndex:(r.location - 1)] != '\\') {
            // insert the backslash, then advance the search range by two characters
            [self replaceCharactersInRange:NSMakeRange(r.location, 0) withString:@"\\"];
            start = r.location + 2;
            r = [self rangeOfCharacterFromSet:charSet options:NSLiteralSearch range:NSMakeRange(start, [self length] - start)];
        } else {
            // this one was already escaped, so advance a character and repeat the search, unless that puts us over the end
            if (r.location < [self length]) {
                start = r.location + 1;
                r = [self rangeOfCharacterFromSet:charSet options:NSLiteralSearch range:NSMakeRange(start, [self length] - start)];
            } else {
                r = NSMakeRange(NSNotFound, 0);
            }
        }
    }
}

- (void)backslashUnescapeCharactersInSet:(NSCharacterSet *)charSet {
    NSRange r = [self rangeOfCharacterFromSet:charSet options:NSLiteralSearch];
    while (r.length) {
        NSUInteger start;
        if (r.location > 0 && [self characterAtIndex:(r.location - 1)] == '\\') {
            // remove the backslash
            [self replaceCharactersInRange:NSMakeRange(r.location - 1, 1) withString:@""];
            start = r.location;
            r = [self rangeOfCharacterFromSet:charSet options:NSLiteralSearch range:NSMakeRange(start, [self length] - start)];
        } else {
            // this one was not escaped, so advance a character and repeat the search, unless that puts us over the end
            if (r.location < [self length]) {
                start = r.location + 1;
                r = [self rangeOfCharacterFromSet:charSet options:NSLiteralSearch range:NSMakeRange(start, [self length] - start)];
            } else {
                r = NSMakeRange(NSNotFound, 0);
            }
        }
    }
}

- (void)deleteCharactersAtIndexes:(NSIndexSet *)indexes {
    [indexes enumerateRangesWithOptions:NSEnumerationReverse usingBlock:^(NSRange r, BOOL *stop){
        [self deleteCharactersInRange:r];
    }];
}

@end
