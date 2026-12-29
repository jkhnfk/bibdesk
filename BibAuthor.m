//  BibAuthor.m

//  Created by Michael McCracken on Wed Dec 19 2001.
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

#import "BibAuthor.h"
#import "BibItem.h"
#import "BDSKStringConstants.h"
#import "BDSKBibTeXParser.h"
#import "NSCharacterSet_BDSKExtensions.h"
#import "NSString_BDSKExtensions.h"
#import "CFString_BDSKExtensions.h"
#import "BDSKConverter.h"
#import <AddressBook/AddressBook.h>

#define BDSKMatchAuthorNamesExactlyKey @"BDSKMatchAuthorNamesExactly"

@interface BibAuthor ()

- (void)setupNames;
- (void)setupAbbreviatedNames;

@end

static BibAuthor *emptyAuthorInstance = nil;
static CFCharacterSetRef separatorSet = NULL;
static CFCharacterSetRef dashSet = NULL;
static BOOL matchAuthorNamesExactly = NO;

@implementation BibAuthor

@synthesize firstName, vonPart, lastName, jrPart, originalName, name, normalizedName, fullLastName, sortableName, firstNames, publication, field;

@dynamic equivalenceHash, displayName, abbreviatedName, abbreviatedNormalizedName, unpunctuatedAbbreviatedNormalizedName, imageData, vCardRepresentation;

+ (void)initialize{
    
    BDSKINITIALIZE;
    separatorSet = CFCharacterSetCreateWithCharactersInString(CFAllocatorGetDefault(), CFSTR(" ."));
    dashSet = CFCharacterSetCreateWithCharactersInString(CFAllocatorGetDefault(), CFSTR("-"));
    emptyAuthorInstance = [[BibAuthor alloc] initWithName:@"" publication:nil forField:nil];
    matchAuthorNamesExactly = [[NSUserDefaults standardUserDefaults] boolForKey:BDSKMatchAuthorNamesExactlyKey];
}

+ (BibAuthor *)authorWithName:(NSString *)newName {
    return [[BibAuthor alloc] initWithName:newName publication:nil forField:nil];
}

+ (BibAuthor *)authorWithVCardRepresentation:(NSData *)vCard{
    ABPerson *person = [[ABPerson alloc] initWithVCardRepresentation:vCard];
    NSMutableString *name = [[NSMutableString alloc] initWithCapacity:10];
    
    if([person valueForKey:kABFirstNameProperty])
        [name appendStrings:[person valueForKey:kABFirstNameProperty], @" ",  nil];
    if([person valueForKey:kABLastNameProperty])
        [name appendString:[person valueForKey:kABLastNameProperty]];
    
    BibAuthor *author = [NSString isEmptyString:name] ? [BibAuthor emptyAuthor] : [BibAuthor authorWithName:name];
    
    return author;
}

+ (id)emptyAuthor{
    BDSKASSERT(emptyAuthorInstance != nil);
    return emptyAuthorInstance;
}

- (instancetype)initWithName:(NSString *)aName publication:(BibItem *)aPub forField:(NSString *)aField{
    self = [super init];
    if (self) {
		// set this first so we have the document for parser errors
        publication = aPub; // don't retain this, since it retains us
        
        field = aField ?: BDSKAuthorString;
        
        originalName = [aName copy];
        // this does all the name parsing
		[self setupNames];
	}
    
    return self;
}

- (id)copyWithZone:(NSZone *)zone{
    // authors are immutable
    return self;
}

- (instancetype)initWithCoder:(NSCoder *)coder{
    self = [super init];
    if (self) {
        publication = nil;
        originalName = [coder decodeObjectOfClass:[NSString class] forKey:@"name"];
        // this should take care of the rest of the ivars
        [self setupNames];
    }
    return self;
}

- (void)encodeWithCoder:(NSCoder *)coder{
    [coder encodeObject:originalName forKey:@"name"];
}

+ (BOOL)supportsSecureCoding { return YES; }

- (BOOL)isEqual:(id)other{
    if (self == other)
        return YES;
    if (NO == [other isMemberOfClass:[self class]])
		return NO;
    return [normalizedName isEqualToString:[other normalizedName]];
}

- (NSUInteger)hash{
    // isEqual: is based on normalizedName, so also hash must be based on that
    return [normalizedName hash];
}

#pragma mark Comparison

//
// Examples of the various cases we need to handle in comparing first names (for /fuzzy/ matching)
//
// Knuth, D. E.       Knuth, Donald E.
// Knuth, D.          Knuth, D. E.
// Knuth, Don E.      Knuth, Donald
// Knuth, Donald      Knuth, Donald E.
// Knuth, Donald E.   Knuth, Donald Ervin
//

static inline BOOL
__BibAuthorsHaveEqualFirstNames(CFArrayRef myFirstNames, CFArrayRef otherFirstNames)
{
    BDSKASSERT(myFirstNames);
    BDSKASSERT(otherFirstNames);
    
    CFIndex i, cnt = MIN(CFArrayGetCount(myFirstNames), CFArrayGetCount(otherFirstNames));
    CFStringRef myName;
    CFStringRef otherName;
    
    NSComparisonResult result;
    
    for(i = 0; i < cnt; i++){
        myName = CFArrayGetValueAtIndex(myFirstNames, i);
        otherName = CFArrayGetValueAtIndex(otherFirstNames, i);
        
        result = CFStringCompare(myName, otherName, kCFCompareCaseInsensitive|kCFCompareLocalized);
        
        // all it takes is one false match
        if(result != kCFCompareEqualTo)
            return NO;
    }
    
    // all prefixes of all first name strings compared the same
    return YES;
}

- (NSComparisonResult)compare:(BibAuthor *)otherAuth{
	return [normalizedName compare:[otherAuth normalizedName] options:NSCaseInsensitiveSearch];
}

- (BOOL)isEquivalentToAuthor:(BibAuthor *)otherAuth{
    // required for access to flags; could also raise an exception
    BDSKASSERT([otherAuth isKindOfClass:[self class]]);
    
    if (matchAuthorNamesExactly)
        return CFStringCompare((__bridge CFStringRef)normalizedName, (__bridge CFStringRef)[otherAuth normalizedName], kCFCompareCaseInsensitive|kCFCompareLocalized) == kCFCompareEqualTo;
    
    // check to see if last names match; if not, we can return immediately
    if(CFStringCompare((__bridge CFStringRef)fuzzyName, (__bridge CFStringRef)otherAuth->fuzzyName, kCFCompareCaseInsensitive|kCFCompareLocalized) != kCFCompareEqualTo)
        return NO;
    
    // if one of the first names is empty, no point in doing anything more sophisticated (unless we want to force the order here)
    if(firstName == nil && otherAuth->firstName == nil)
        return YES;
    else if(firstName == nil || otherAuth->firstName == nil)
        return NO;
    else
        return __BibAuthorsHaveEqualFirstNames((__bridge CFArrayRef)firstNames, (__bridge CFArrayRef)otherAuth->firstNames);
}

// fuzzy tries to match despite common omissions.
// currently can't handle spelling errors.
- (BOOL)isEquivalent:(id)other{
    if (self == other)
        return YES;
    if (NO == [other isMemberOfClass:[self class]])
        return NO;
    return [self isEquivalentToAuthor:other];
}

- (NSUInteger)equivalenceHash{
    if (equivalenceHash == 0) {
        if (matchAuthorNamesExactly)
            equivalenceHash = BDCaseInsensitiveStringHash((__bridge void *)normalizedName);
        else
            // isEquivalent: is based on fuzzyName, so also hash must be based on that
            equivalenceHash = BDCaseInsensitiveStringHash((__bridge void *)fuzzyName);
    }
    return equivalenceHash;
}

- (NSComparisonResult)sortCompare:(BibAuthor *)otherAuth{ // used for tableview sorts; omits von and jr parts
    NSComparisonResult result;
    if (self == emptyAuthorInstance) {
        if (otherAuth == emptyAuthorInstance)
            result = NSOrderedSame;
        else
            result = NSOrderedDescending;
    } else if (otherAuth == emptyAuthorInstance) {
        result = NSOrderedAscending;
    } else {
        result = [field caseInsensitiveCompare:[otherAuth field]];
        if (result == NSOrderedSame)
            result = [sortableName caseInsensitiveCompare:[otherAuth sortableName]];
    }
    return result;
}


#pragma mark String Representations

// overriden so person objects can be returned directly in e.g. tableview datasource methods
- (NSString *)description{
    return [self displayName];
}

- (NSString *)displayName{
    BDSKAuthorDisplay mask = [[NSUserDefaults standardUserDefaults] integerForKey:BDSKAuthorNameDisplayKey];

    NSString *theName = nil;

    if((mask & BDSKAuthorDisplayFirstName) == NO)
        theName = fullLastName; // and then ignore the other options
    else if(mask & BDSKAuthorDisplayLastNameFirst)
        theName = mask & BDSKAuthorDisplayAbbreviateFirstName ? [self abbreviatedNormalizedName] : normalizedName;
    else
        theName = mask & BDSKAuthorDisplayAbbreviateFirstName ? [self abbreviatedName] : name;
    return [theName stringByRemovingTeX];
}


#pragma mark Component Accessors

// Given a normalized name of "von Last, Jr, First Middle", this will return "F. M. von Last, Jr"
- (NSString *)abbreviatedName{
    if(abbreviatedName == nil)
        [self setupAbbreviatedNames];
    return abbreviatedName;
}

// Given a normalized name of "von Last, Jr, First Middle", this will return "von Last, Jr, F. M."
- (NSString *)abbreviatedNormalizedName{
    if(abbreviatedNormalizedName == nil)
        [self setupAbbreviatedNames];
    return abbreviatedNormalizedName;
}

// Given a normalized name of "von Last, Jr, First Middle", this will return "von Last FM Jr"
- (NSString *)unpunctuatedAbbreviatedNormalizedName{
    if(unpunctuatedAbbreviatedNormalizedName == nil)
        [self setupAbbreviatedNames];
    return unpunctuatedAbbreviatedNormalizedName;
}

- (NSXMLElement *)MODSXMLElementWithRole:(NSString *)role{
    NSXMLElement *element;
    NSXMLElement *node;
    
    element = [NSXMLNode elementWithName:@"name"];
    [element addAttribute:[NSXMLNode attributeWithName:@"type" stringValue:@"personal"]];
    
    if (firstName) {
        node = [NSXMLNode elementWithName:@"namePart" stringValue:firstName];
        [node addAttribute:[NSXMLNode attributeWithName:@"type" stringValue:@"given"]];
        [element addChild:node];
    }
    
    if (lastName) {
        node = [NSXMLNode elementWithName:@"namePart" stringValue:vonPart ? [NSString stringWithFormat:@"%@ %@", vonPart, lastName] : lastName];
        [node addAttribute:[NSXMLNode attributeWithName:@"type" stringValue:@"family"]];
        [element addChild:node];
    }
    
    if (jrPart) {
        node = [NSXMLNode elementWithName:@"namePart" stringValue:jrPart];
        [node addAttribute:[NSXMLNode attributeWithName:@"type" stringValue:@"termsOfAddress"]];
        [element addChild:node];
    }
    
    if (role) {
        node = [NSXMLElement elementWithName:@"role"];
        NSXMLElement *node2 = [NSXMLNode elementWithName:@"roleTerm" stringValue:role];
        [node2 addAttribute:[NSXMLNode attributeWithName:@"type" stringValue:@"text"]];
        [node2 addAttribute:[NSXMLNode attributeWithName:@"authority" stringValue:@"marcrelator"]];
        [node addChild:node2];
        [element addChild:node];
    }
    
    return element;
}

- (ABPerson *)personFromAddressBook{
    ABSearchElement *lastNameSearch = [ABPerson searchElementForProperty:kABLastNameProperty label:nil key:nil value:lastName comparison:kABEqualCaseInsensitive];
    ABSearchElement *firstNameSearch = [ABPerson searchElementForProperty:kABFirstNameProperty label:nil key:nil value:([firstNames count] ? [firstNames objectAtIndex:0] : @"") comparison:kABPrefixMatch];
    
    ABSearchElement *firstAndLastName = [ABSearchElement searchElementForConjunction:kABSearchAnd children:@[lastNameSearch, firstNameSearch]];
    
    NSArray *matches = [[ABAddressBook sharedAddressBook] recordsMatchingSearchElement:firstAndLastName];
    
    return [matches count] ? [matches objectAtIndex:0] : nil;
}

- (NSData *)imageData {
    return [[self personFromAddressBook] imageData];
}

- (NSData *)vCardRepresentation{
    ABPerson *person = [self personFromAddressBook];
    if(person == nil){    
        person = [[ABPerson alloc] init];
        [person setValue:(vonPart ? [NSString stringWithFormat:@"%@ %@", vonPart, lastName] : lastName) forProperty:kABLastNameProperty];
        [person setValue:firstName forProperty:kABFirstNameProperty];
        if (jrPart)
            [person setValue:firstName forProperty:kABSuffixProperty];
    }
    return [person vCardRepresentation];
}

#pragma mark Private

- (void)setupNames{
    
    NSParameterAssert(originalName != nil);
    // @@ this is necessary because the hash method depends on the internal state of the object (which is itself necessary since we can have multiple author instances of the same author)
    if(name != nil)
        @throw [NSException exceptionWithName:NSInternalInconsistencyException reason:[NSString stringWithFormat:@"Attempt to modify non-nil attribute of immutable object %@", self] userInfo:nil];
    
    BDSKASSERT(firstName == nil);
    BDSKASSERT(vonPart == nil);
    BDSKASSERT(lastName == nil);
    BDSKASSERT(jrPart == nil);
    
    NSDictionary *parts = [BDSKBibTeXParser nameComponents:originalName forPublication:publication field:field];
    
    firstName = [[parts objectForKey:@"first"] copy];
    vonPart = [[parts objectForKey:@"von"] copy];
    lastName = [[parts objectForKey:@"last"] copy];
    jrPart = [[parts objectForKey:@"jr"] copy];
    
// This follows the recommendations from Oren Patashnik's btxdoc.tex:
/*To summarize, BibTeX allows three possible forms for the name: 
"First von Last" 
"von Last, First" 
"von Last, Jr, First" 
You may almost always use the first form; you shouldn't if either there's a Jr part, or the Last part has multiple tokens but there's no von part. 
*/
// Note that if there is only one word/token, it is the lastName, so that's assumed to always be there.
    
    BDSKASSERT(name == nil);
    BDSKASSERT(fullLastName == nil);
    BDSKASSERT(normalizedName == nil);
    BDSKASSERT(sortableName == nil);
	
	// temporary string storage
    NSMutableString *theName = [[NSMutableString alloc] initWithCapacity:14];
    
    if(vonPart)
        [theName appendStrings:vonPart, @" ", nil];
    
    if(lastName)
        [theName appendString:lastName];
    
    if(jrPart)
        [theName appendStrings:@", ", jrPart, nil];
    
    fullLastName = [theName copy];
    
    // create the normalized name (see comment above method)
    // start with what we already have
    
    if(firstName)
        [theName appendStrings:@", ", firstName, nil];
    
    normalizedName = [theName copy];
    
    // create normal name
    
    [theName replaceCharactersInRange:NSMakeRange(0, [theName length]) withString:@""];
    
    if(firstName)
        [theName appendStrings:firstName, @" ",  nil];
    
    [theName appendString:fullLastName];
    
    name = [theName copy];

    // create the sortable name
    // "Lastname Firstname" (no comma, von, or jr), with braces removed
        
    [theName replaceCharactersInRange:NSMakeRange(0, [theName length]) withString:@""];
    
    if(lastName)
        [theName appendString:lastName];
    
    if(firstName)
        [theName appendStrings:@" ", firstName,  nil];
    
    [theName deleteCharactersInCharacterSet:[NSCharacterSet curlyBraceCharacterSet]];
    
    sortableName = [theName copy];
    
    // components of the first name used in fuzzy comparisons
    
    // @@ see note on firstLetterCharacterString() function for possible issues with this
    firstNames = firstName ? CFBridgingRelease(BDStringCreateComponentsSeparatedByCharacterSetTrimWhitespace(CFAllocatorGetDefault(), (__bridge CFStringRef)[firstName stringByDeTeXifyingString], separatorSet, FALSE)) : [[NSArray alloc] init];

    if (matchAuthorNamesExactly == NO) {
        // fuzzy comparison  name
        // don't bother with spaces for this comparison (and whitespace is already collapsed)
        
        [theName replaceCharactersInRange:NSMakeRange(0, [theName length]) withString:@""];

        if(vonPart) [theName appendString:vonPart];
        
        if(lastName) [theName appendString:lastName];
        
        fuzzyName = [theName copy];
    }
}

// Bug #1436631 indicates that "Pomies, M.-P." was displayed as "M. -. Pomies", so we'll grab the first letter character instead of substringToIndex:1.  The technically correct solution may be to use "M. Pomies" in this case, but we split the first name at "." boundaries to generate the firstNames array.
// RFE #2840696, double-names using dashes should be displayed as above, we get this either as a single name fragment Mark-Peter or two initial fragments from M.-P.
static inline void appendFirstLetterCharacters(CFAllocatorRef alloc, CFMutableStringRef string, CFMutableStringRef shortString, CFStringRef fragment, Boolean isFirst)
{
    CFIndex end = CFStringGetLength(fragment);
    CFRange searchRange = CFRangeMake(0, end);
    CFRange dashRange, letterRange;
    CFStringRef ch;
    if (false == CFStringFindCharacterFromSet(fragment, dashSet, searchRange, 0, &dashRange))
        dashRange = CFRangeMake(end, 0);
    while (searchRange.length) {
        searchRange.length = dashRange.location - searchRange.location;
        if (CFStringFindCharacterFromSet(fragment, (CFCharacterSetRef)[NSCharacterSet letterCharacterSet], searchRange, 0, &letterRange)) {
            ch = CFStringCreateWithSubstring(alloc, fragment, letterRange);
            if (searchRange.location > 0)
                CFStringAppend(string, CFSTR("-"));
            else if (isFirst == FALSE)
                CFStringAppend(string, CFSTR(" "));
            CFStringAppend(string, ch);
            CFStringAppend(string, CFSTR("."));
            CFStringAppend(shortString, ch);
            CFRelease(ch);
        }
        searchRange = CFRangeMake(dashRange.location + dashRange.length, end - dashRange.location - dashRange.length);
        if (false == CFStringFindCharacterFromSet(fragment, dashSet, searchRange, 0, &dashRange))
            dashRange = CFRangeMake(end, 0);
    }
}

- (void)setupAbbreviatedNames
{
    BDSKASSERT(abbreviatedName == nil);
    BDSKASSERT(abbreviatedNormalizedName == nil);
    BDSKASSERT(unpunctuatedAbbreviatedNormalizedName == nil);
    
    CFArrayRef theFirstNames = (__bridge CFArrayRef)firstNames;
    CFIndex idx, firstNameCount = CFArrayGetCount(theFirstNames);
    
    CFAllocatorRef alloc = CFAllocatorGetDefault();
    CFIndex nameLength = CFStringGetLength((CFStringRef)name);
    CFIndex firstNameMaxLength = 3 * firstNameCount;
    
    // use fixed-size mutable strings; allow for extra ". "
    CFMutableStringRef abbrevName = CFStringCreateMutable(alloc, nameLength + firstNameMaxLength);
    CFMutableStringRef abbrevFirstName = NULL;
    CFMutableStringRef shortAbbrevFirstName = NULL;
    
    if(firstName){
        
        // allow for ". " around each character
        abbrevFirstName = CFStringCreateMutable(alloc, firstNameMaxLength);
        shortAbbrevFirstName = CFStringCreateMutable(alloc, firstNameMaxLength);
        
        // loop through the first name parts (which includes middle names)
        CFIndex lastIdx = firstNameCount - 1;
        for(idx = 0; idx <= lastIdx; idx++){
            appendFirstLetterCharacters(alloc, abbrevFirstName, shortAbbrevFirstName, CFArrayGetValueAtIndex(theFirstNames, idx), idx == 0);
        }
    }
    
    // abbrevName is now empty; set it to the first name
    if(firstName){
        CFStringAppend(abbrevName, abbrevFirstName);
        CFStringAppend(abbrevName, CFSTR(" "));
    }
    
    CFStringAppend(abbrevName, (__bridge CFStringRef)fullLastName);
    
    abbreviatedName = [(__bridge NSString *)abbrevName copy];
    
    // now for the normalized abbreviated form; start with only the last name
    CFStringReplaceAll(abbrevName, (__bridge CFStringRef)fullLastName);
    
    if(firstName){
        CFStringAppend(abbrevName, CFSTR(", "));
        CFStringAppend(abbrevName, abbrevFirstName);
        
        // first name was non-NULL, and we're done with it
        CFRelease(abbrevFirstName);
    }
    
    abbreviatedNormalizedName = [(__bridge NSString *)abbrevName copy];
    
    // now for the unpunctuated normalized abbreviated form
    CFStringReplaceAll(abbrevName, CFSTR(""));
    
    if(vonPart){
        CFStringAppend(abbrevName, (__bridge CFStringRef)vonPart);
        CFStringAppend(abbrevName, CFSTR(" "));
    }
    
    if (lastName){
        CFStringAppend(abbrevName, (__bridge CFStringRef)lastName);
    }
    
    if(firstName){
        CFStringAppend(abbrevName, CFSTR(" "));
        CFStringAppend(abbrevName, shortAbbrevFirstName);
        
        // first name was non-NULL, and we're done with it
        CFRelease(shortAbbrevFirstName);
    }
    
    if(jrPart){
        CFStringAppend(abbrevName, CFSTR(" "));
        CFStringAppend(abbrevName, (__bridge CFStringRef)jrPart);
    }
    
    unpunctuatedAbbreviatedNormalizedName = [(__bridge NSString *)abbrevName copy];
    CFRelease(abbrevName);
}

@end

#pragma mark Specialized collections

@implementation NSArray (BibAuthorMultipleCompare)

// Added at request of a user who wants to sort in a journal-style order of author/year.  Since our table subsort is only 2 deep, this is the most reasonable place to do the comparison for an arbitrary number of authors.  
// There are some issues with BibAuthor's sortCompare:, though, which we may revisit at some point.  "K. Been and G. C. Sills" sorts before "Kenneth Been", although "K. Been" and "Kenneth Been" are the same person.  This is more obvious when you only display abbreviated author names, in which case it appears to be a bug.
- (NSComparisonResult)sortCompareToAuthorArray:(NSArray *)other {
    NSUInteger myCount = [self count], otherCount = [other count];
    
    // hack for our non-standard sort order, which looks weirder than usual in this case...
    if (myCount == 0)
        return otherCount == 0 ? NSOrderedSame : NSOrderedDescending;
    else if (otherCount == 0)
        return NSOrderedAscending;

    NSUInteger i, iMax = MIN(myCount, otherCount);    
    NSComparisonResult order = NSOrderedSame;
    
    // compare up to the maximum number of elements, but break early if not ordered same
    for (i = 0; i < iMax && NSOrderedSame == order; i++) {
        order = [[self objectAtIndex:i] sortCompare:[other objectAtIndex:i]];
    }
    
    // if weakly ordered same, item with fewer authors comes first (in ascending order)
    if (NSOrderedSame == order && myCount != otherCount)
        order = myCount > otherCount ? NSOrderedDescending : NSOrderedAscending;
    
    return order;
}

@end
