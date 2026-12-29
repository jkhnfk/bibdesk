//  NSString_BDSKExtensions.h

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

#import <Foundation/Foundation.h>
#import <CoreFoundation/CoreFoundation.h>

NS_ASSUME_NONNULL_BEGIN

@interface NSString (BDSKExtensions)

+ (BOOL)isEmptyString:(nullable NSString *)string;

@property (class, nonatomic, readonly) NSString *emdashString; // '---'
@property (class, nonatomic, readonly) NSString *endashString; // '--'
@property (class, nonatomic, readonly) NSString *commandKeyIndicatorString;
@property (class, nonatomic, readonly) NSString *controlKeyIndicatorString;
@property (class, nonatomic, readonly) NSString *alternateKeyIndicatorString;
@property (class, nonatomic, readonly) NSString *shiftKeyIndicatorString;

@property (class, nonatomic, readonly) NSString *uniqueString;

/*!
    @method     hexStringForCharacter:
    @abstract   Returns the hex value of a unichar (useful for lookups in the character palette)
    @discussion (comprehensive description)
    @param      ch (description)
    @result     (description)
*/
+ (NSString *)hexStringForCharacter:(unichar)ch;

/*!
 @method     stringWithBool:
 @abstract   Returns a localized string describing the boolean value. 
 @discussion (comprehensive description)
 @param      boolValue The value of the boolean.
 @result     (description)
 */
+ (NSString *)stringWithBool:(BOOL)boolValue;

/*!
    @method     stringWithFileSystemRepresentation:
    @abstract   More convenient than using NSFileManager, and thread safe.  Calls CFStringCreateWithFileSystemRepresentation.
    @discussion Returns nil if the encoding was incorrect.
    @param      cString NULL-terminated C string
    @result     (description)
*/
+ (nullable NSString *)stringWithFileSystemRepresentation:(const char *)cString;

/*!
@method     stringWithTriStateValue:
 @abstract   Returns a localized string describing the value as one of {NO, YES, -}
 @discussion (comprehensive description)
 @param      triStateValue The value of the checkBox.
 @result     (description)
 */
+ (NSString *)stringWithTriStateValue:(NSControlStateValue)triStateValue;

+ (NSString *)stringWithCiteString:(nullable NSString *)citeString citeKeys:(NSArray<NSString *> *)citeKeys;

/*!
    @method     stringWithContentsOfFile:guessedEncoding:
    @abstract   Tries to load a file with the specified encoding, it will employ some heuristics to guess the encoding if the specified encoding fails or is set to 0.
    @discussion (comprehensive description)
    @param      path (description)
    @param      encoding (description)
    @result     (description)
*/
+ (nullable NSString *)stringWithContentsOfURL:(NSURL *)fileURL guessedEncoding:(NSStringEncoding)encoding;

    /*!
    @method     unicodeNameOfCharacter:
     @abstract   Returns the unicode name of a character via CFStringTransform.
     @discussion (comprehensive description)
     @param      ch (description)
     @result     (description)
     */
+ (NSString *)unicodeNameOfCharacter:(unichar)ch;

/*!
    @method     IANACharSetNameForEncoding:
    @abstract   See http://www.iana.org/assignments/character-sets.  Returns nil if conversion failed.
    @discussion (comprehensive description)
    @param      enc (description)
    @result     (description)
*/
+ (NSString *)IANACharSetNameForEncoding:(NSStringEncoding)enc;

/*!
    @method     encodingForIANACharSetName:
    @abstract   Name is in the list at http://www.iana.org/assignments/character-sets.  Returns 0 if conversion failed.
    @discussion (comprehensive description)
    @param      name
*/
+ (NSStringEncoding)encodingForIANACharSetName:(NSString *)name;
    
/*!
    @method     initWithContentsOfURL:guessedEncoding:
    @abstract   Tries to load a file with the specified encoding, it will employ some heuristics to guess the encoding if the specified encoding fails or is set to 0.
    @discussion (comprehensive description)
    @param      path (description)
    @param      encoding (description)
    @result     (description)
*/
- (nullable NSString *)initWithContentsOfURL:(NSURL *)fileURL guessedEncoding:(NSStringEncoding)encoding;

#pragma mark TeX cleaning

/*!
    @method     stringByConvertingDoubleHyphenToEndash
    @abstract   Converts "--" to en dash.  See http://en.wikipedia.org/wiki/Dash for info on dashes.
    @discussion (comprehensive description)
    @result     (description)
*/
@property (nonatomic, readonly) NSString *stringByConvertingDoubleHyphenToEndash;

/*!
    @method     stringByConvertingTripleHyphenToEmdash
    @abstract   Converts "---" to em dash.  See http://en.wikipedia.org/wiki/Dash for info on dashes.
    @discussion (comprehensive description)
    @result     (description)
*/
@property (nonatomic, readonly) NSString *stringByConvertingTripleHyphenToEmdash;

/*!
    @method     stringByConvertingHyphensToDashes
    @abstract   Converts "---" to em dash and "--" to en dash.  See http://en.wikipedia.org/wiki/Dash for info on dashes.
    @discussion (comprehensive description)
    @result     (description)
*/
@property (nonatomic, readonly) NSString *stringByConvertingHyphensToDashes;

    /*!
    @method     stringByRemovingCurlyBraces
     @abstract   Removes curly braces from a string
     @discussion Used for searching; removes curly braces from search results, so that a search for "Kynch theory" works even if the title has "{K}ynch theory"
     @result     (description)
     */
@property (nonatomic, readonly) NSString *stringByRemovingCurlyBraces;

/*!
 @method     stringByRemovingTeX
 @abstract   Removes TeX commands and curly braces from the receiver.
 @discussion May return a different instance.  A TeX command is considered to match a regex of the form "\\[a-z].+\{", with the AGRegexLazy option.
 @result     (description)
 */
@property (nonatomic, readonly) NSString *stringByRemovingTeX;

@property (nonatomic, readonly) NSString *stringByRemovingTeXAndStopWords;

#pragma mark TeX parsing

/*!
    @method     entryType
    @abstract   Wrapper around lowercaseString for BibTeX types, caching values.  Note that lowercasing is an implementation detail, and this allows us to change at any time.
    @discussion (comprehensive description)
    @result     (description)
*/
@property (nonatomic, readonly) NSString *entryType;

/*!
    @method     fieldName
    @abstract   Wrapper around capitalizedString that caches them for use as BibTeX fields.  Note that capitalizing is an implementation detail, and this allows us to change at any time.
    @discussion (comprehensive description)
    @result     (description)
*/
@property (nonatomic, readonly) NSString *fieldName;
    
/*!
    @method     localizedFieldName
    @abstract   Returns the localized field name used for display.
    @discussion (comprehensive description)
    @result     (description)
*/
@property (nonatomic, readonly) NSString *localizedFieldName;

/*!
@method     indexOfRightBracketMatchingLeftBracketInRange:
@abstract   Counts brackets from left-to-right, in order to find a match for a left bracket.
 @discussion Raises an exception if the character at <tt>startLoc</tt> is not a bracket, and escaped brackets are not (yet?) considered.
An inline buffer is used for speed in accessing each character.
@param      range The range to search for matching brackets, the first character should be the left bracket.
@result     The index of the matching bracket character.
*/
- (NSUInteger)indexOfRightBracketMatchingLeftBracketInRange:(NSRange)range;

- (NSUInteger)indexOfRightBracketMatchingLeftBracketAtIndex:(NSUInteger)startLoc;

    /*!
    @method     isStringTeXQuotingBalancedWithBraces:connected:
    @abstract   Invoces isStringTeXQuotingBalancedWithBraces:connected:range: with the full range of the receiver. 
    @discussion (discussion)
    @result     (description)
*/
- (BOOL)isStringTeXQuotingBalancedWithBraces:(BOOL)braces connected:(BOOL)connected;

/*!
    @method     isStringTeXQuotingBalancedWithBraces:connected:range:
    @abstract   Checks if the receiver has balanced braces or doublequotes in range. 
    @discussion Used in parsing a bibtex string to see if a substring has balanced quotes. Ignores TeX-escaped delimiters, and checks for correct order of delimiters. 
    @param      braces Boolean, determines whether to use braces (or double-quotes) for quoting. 
    @param      connected Boolean, determines whether curly braces have to quote a connected range. 
    @param      range The range of the receiver in which to check for balanced braces.
    @result     Boolean
*/
- (BOOL)isStringTeXQuotingBalancedWithBraces:(BOOL)braces connected:(BOOL)connected range:(NSRange)range;

/*!
@method     rangeOfTeXCommandInRange:
@abstract   Returns the range of a TeX command, considered simplistically as <tt>\command</tt> followed by a space or curly brace.
@discussion (comprehensive description)
@param      searchRange (description)
@result     (description)
*/
- (NSRange)rangeOfTeXCommandInRange:(NSRange)searchRange;

/*!
@method     stringWithPhoneyCiteKeys:
@abstract   Adds temporary cite keys to the string, which should be a BibTeX string without citekeys.  uses code from openWithPhoneyKeys
@discussion (comprehensive description)
@param      tmpKey (description)
@result     Returns an altered NSString
*/
- (NSString *)stringWithPhoneyCiteKeys:(NSString *)tmpKey;

/*!
    @method     stringByBackslashEscapingTeXSpecials
    @abstract   Adds backslash escapes (if needed) for a few characters.
    @discussion Mainly to escape characters that commonly appear in titles or journal names when importing from z39.50 and other non-RIS/non-BibTeX search group sources, since those aren't processed by the HTML->TeX path that's used for RIS.
    @result     The escaped string.
*/
@property (nonatomic, readonly) NSString *stringByBackslashEscapingTeXSpecials;
@property (nonatomic, readonly) NSString *stringByBackslashEscapingDoubleQuotes;
- (NSString *)stringByBackslashEscapingCharactersInSet:(NSCharacterSet *)charSet;

@property (nonatomic, readonly) NSString *stringByConvertingHTMLToTeX;
+ (NSString *)TeXStringWithHTMLString:(NSString *)htmlString;

@property (nonatomic, readonly) NSArray<NSString *> *sourceLinesBySplittingString;

@property (nonatomic, readonly) NSString *stringByEscapingGroupPlistEntities;
@property (nonatomic, readonly) NSString *stringByUnescapingGroupPlistEntities;

@property (nonatomic, nullable, readonly) NSString *lossyASCIIString;

#pragma mark Comparisons

/*!
@method     caseInsensitiveNumericCompare:
@abstract   Returns a case insensitve, numeric comparison.
@discussion (comprehensive description)
@param      aStr (description)
@result     (description)
*/
- (NSComparisonResult)caseInsensitiveNumericCompare:(NSString *)aStr;

/*!
@method     localizedCaseInsensitiveNumericCompare:
@abstract   Returns a case insensitve, numeric comparison in the user's default locale.
@discussion (comprehensive description)
@param      aStr (description)
@result     (description)
*/
- (NSComparisonResult)localizedCaseInsensitiveNumericCompare:(NSString *)aStr;

/*!
@method     localizedCaseInsensitiveNonTeXCompare:
@abstract   (brief description)
@discussion (comprehensive description)
@param      otherString (description)
@result     (description)
*/
- (NSComparisonResult)localizedCaseInsensitiveNonTeXNonArticleCompare:(NSString *)otherString;

/*!
@method     numericCompare:
@abstract   Compares strings as numbers, using NSNumericSearch
@discussion (comprehensive description)
@param      otherString (description)
@result     (description)
*/
- (NSComparisonResult)numericCompare:(NSString *)otherString;

/*!
    @method     sortCompare:
    @abstract   For sorting collections containing empty strings, which are handled in reverse order from compare:
    @discussion (comprehensive description)
    @param      other (description)
    @result     (description)
*/
- (NSComparisonResult)sortCompare:(NSString *)other;

/*!
    @method     triStateCompare:
    @abstract   For sorting triState string values
    @discussion (comprehensive description)
    @param      other (description)
    @result     (description)
*/
- (NSComparisonResult)triStateCompare:(NSString *)other;

- (BOOL)isCaseInsensitiveEqual:(NSString *)aString;

- (BOOL)isEquivalent:(id)other;
@property (nonatomic, readonly) NSUInteger equivalenceHash;

#pragma mark -

- (NSRange)rangeOfWord:(NSString *)searchString nonWordCharacters:(NSCharacterSet *)nonWordCharacters options:(NSStringCompareOptions)mask range:(NSRange)searchRange;
- (NSRange)rangeOfWord:(NSString *)searchString nonWordCharacters:(NSCharacterSet *)nonWordCharacters options:(NSStringCompareOptions)mask;
- (NSRange)rangeOfWord:(NSString *)searchString nonWordCharacters:(NSCharacterSet *)nonWordCharacters;

#pragma mark -

/*!
@method     booleanValue
@abstract   Compares with Yes, y, or 1 using case insensitive search to return YES.
@discussion (comprehensive description)
@result     (description)
*/
@property (nonatomic, readonly) BOOL booleanValue;

/*!
     @method     triStateValue
     @abstract   Translates from string value to an NSControlStateValue
     @discussion For compatibility with booleanValue, we accept {Yes,y,1} = checked and {No,n,0,""} = unchecked. Anything else is treated as indeterminate, or "mixed".
     @result     (description)
 */
@property (nonatomic, readonly) NSControlStateValue triStateValue;

- (NSString *)acronymValueIgnoringWordLength:(NSUInteger)ignoreLength;

#pragma mark -

/*!
    @method     componentsSeparatedByCharactersInSet:trimWhitespace:
    @abstract   Returns an array composed by splitting the string at any of the characters in charSet, optionally trimming whitespace from each component.
    @discussion (comprehensive description)
    @param      charSet (description)
    @param      trim (description)
    @result     (description)
*/
- (NSArray<NSString *> *)componentsSeparatedByCharactersInSet:(NSCharacterSet *)charSet trimWhitespace:(BOOL)trim;

/*!
    @method     componentsSeparatedByStringCaseInsensitive:
    @abstract   Same as componentsSeparatedByString:, but uses case-insensitive comparison
    @discussion (comprehensive description)
    @param      separator (description)
    @result     (description)
*/

@property (nonatomic, readonly) NSArray<NSString *> *componentsSeparatedByAnd;
@property (nonatomic, readonly) NSArray<NSString *> *componentsSeparatedByComma;

@property (nonatomic, readonly) NSArray<NSString *> *componentsSeparatedByFieldSeparators;

- (NSIndexSet *)indexesOfCharactersInSet:(NSCharacterSet *)charSet;

/*!
@method     containsWord:
@abstract   Determine whether a string contains the argument aWord; if it contains aWord as a substring, it then tests to see if it is bounded by null, punctuation, or whitespace.
@discussion (comprehensive description)
@param      aWord (description)
@result     (description)
*/
- (BOOL)containsWord:(NSString *)aWord;

- (NSString *)stringByCollapsingCharactersInSet:(NSCharacterSet *)charSet;
- (NSString *)stringByCollapsingAndTrimmingCharactersInSet:(NSCharacterSet *)charSet;

- (BOOL)hasCaseInsensitivePrefix:(NSString *)prefix;

/*!
    @method     stringByNormalizingSpacesAndLineBreaks
    @abstract   Converts all whitespace characters to a single space, and all newline characters to a \n
    @discussion (comprehensive description)
    @result     (description)
*/
@property (nonatomic, readonly) NSString *stringByNormalizingSpacesAndLineBreaks;

/*!
@method     stringByTrimmingFromLastPunctuation
@abstract   Returns the portion of a string following the last punctuation character.
@discussion (comprehensive description)
@result     (description)
*/
@property (nonatomic, readonly) NSString *stringByTrimmingFromLastPunctuation;

/*!
    @method     stringByTrimmingPrefixCharactersFromSet:
    @abstract   Trims leading characters in characterSet from the string.
    @discussion (comprehensive description)
    @param      characterSet (description)
    @result     (description)
*/
- (NSString *)stringByTrimmingPrefixCharactersFromSet:(NSCharacterSet *)characterSet;

@property (nonatomic, readonly) NSString *stringByAppendingEllipsis;

/*!
    @method     titlecaseString
    @abstract   Converts string to -capitalizedString, then selectively transforms certain words to lowercase.
    @discussion Words are whitespace-delimited, similar to -capitalizedString, but not necessarily identical.
    @result     (description)
*/
@property (nonatomic, readonly) NSString *titlecaseString;

- (NSString *)stringByDeletingCharactersInSet:(NSCharacterSet *)removeSet;
- (NSString *)stringByReplacingCharactersInSet:(NSCharacterSet *)set withString:(NSString *)replaceString;

@property (nonatomic, readonly) NSString *stringByReplacingComposedCharacters;

@property (nonatomic, readonly) NSString *stringByRemovingWhitespace;
@property (nonatomic, readonly) NSString *stringByRemovingReturns;

- (NSString *)stringByRemovingString:(NSString *)removeString;

- (NSString *)stringByRemovingPrefix:(NSString *)prefix;
- (NSString *)stringByRemovingSuffix:(NSString *)suffix;

@property (nonatomic, readonly) NSString *stringByRemovingSurroundingWhitespace;
@property (nonatomic, readonly) NSString *stringByCollapsingWhitespace;
@property (nonatomic, readonly) NSString *stringByCollapsingWhitespaceAndRemovingSurroundingWhitespace;
@property (nonatomic, readonly) NSString *stringByRemovingSurroundingWhitespaceAndNewlines;
@property (nonatomic, readonly) NSString *stringByCollapsingWhitespaceAndNewlines;
@property (nonatomic, readonly) NSString *stringByCollapsingWhitespaceAndNewlinesAndRemovingSurroundingWhitespaceAndNewlines;

@property (nonatomic, readonly) NSString *oneCharacterPrefix;
@property (nonatomic, readonly) NSString *twoCharacterPrefix;
@property (nonatomic, readonly) NSString *threeCharacterPrefix;
@property (nonatomic, readonly) NSString *oneCharacterSuffix;
@property (nonatomic, readonly) NSString *twoCharacterSuffix;
@property (nonatomic, readonly) NSString *threeCharacterSuffix;

@property (nonatomic, readonly) NSString *fullyEncodeAsIURI;

@property (nonatomic, nullable, readonly) NSData *sha1Signature;

@property (nonatomic, readonly) NSString *stringByRemovingAliens;

@property (class, nonatomic, readonly) NSString *pathSeparator;
+ (NSString *)commonRootPathOfFiles:(NSArray<NSString *> *)filenames;
- (NSString *)relativePathFromPath:(NSString *)basePath;
@property (nonatomic, readonly) NSString *stringByNormalizingPath;

#pragma mark HTML/XML

@property (nonatomic, readonly) NSString *stringByConvertingHTMLLineBreaks;
@property (nonatomic, readonly) NSString *stringByEscapingBasicXMLEntitiesUsingUTF8;
@property (nonatomic, readonly) NSString *htmlString;
@property (nonatomic, readonly) NSString *xmlString;

@property (nonatomic, readonly) NSString *csvString;
@property (nonatomic, readonly) NSString *tsvString;

#pragma mark Script arguments

@property (nonatomic, readonly) NSArray<NSString *> *shellScriptArgumentsArray;
@property (nonatomic, readonly) NSArray *appleScriptArgumentsArray;

#pragma mark Some convenience keys for templates

@property (nonatomic, readonly) NSURL *url;
@property (nonatomic, readonly) NSAttributedString *linkedText;
@property (nonatomic, readonly) NSAttributedString *icon;
@property (nonatomic, readonly) NSAttributedString *smallIcon;
@property (nonatomic, readonly) NSAttributedString *linkedIcon;
@property (nonatomic, readonly) NSAttributedString *linkedSmallIcon;
@property (nonatomic, nullable, readonly) NSArray<NSDictionary<NSString *, id> *> *SkimNotes;
@property (nonatomic, nullable, readonly) NSString *textSkimNotes;
@property (nonatomic, nullable, readonly) NSAttributedString *richTextSkimNotes;

@property (nonatomic, readonly) NSString *titleCapitalizedString;

@property (nonatomic, readonly) NSString *firstLetter;

@property (nonatomic, readonly) NSString *stringByAddingPercentEscapesIncludingReserved;
@property (nonatomic, readonly) NSString *stringByAddingPercentEscapesForPath;
@property (nonatomic, readonly) NSString *stringByAddingPercentEscapesForQueryTerm;
@property (nonatomic, readonly) NSString *stringByAddingMinimalPercentEscapes;
@property (nonatomic, readonly) NSString *stringByAddingPercentEscapes;
@property (nonatomic, readonly) NSString *stringByReplacingPercentEscapes;

@property (nonatomic, readonly) unichar firstCharacter;
@property (nonatomic, readonly) unichar lastCharacter;
@property (nonatomic, readonly) NSString *lowercaseFirst;
@property (nonatomic, readonly) NSString *uppercaseFirst;

@end

@interface NSMutableString (BDSKExtensions)

- (BOOL)isMutableString;
- (void)deleteCharactersInCharacterSet:(NSCharacterSet *)characterSet;
- (void)deleteUnescapedCharactersInCharacterSet:(NSCharacterSet *)characterSet;
- (void)replaceOccurrencesOfCharactersInSet:(NSCharacterSet *)set withString:(NSString *)replaceString;
- (void)replaceComposedCharacters;
- (void)appendCharacter:(unichar)ch;
- (void)appendStrings:(nullable NSString *)first, ...;
- (void)backslashEscapeCharactersInSet:(NSCharacterSet *)charSet;
- (void)backslashUnescapeCharactersInSet:(NSCharacterSet *)charSet;
- (void)deleteCharactersAtIndexes:(NSIndexSet *)indexes;

@end

NS_ASSUME_NONNULL_END
