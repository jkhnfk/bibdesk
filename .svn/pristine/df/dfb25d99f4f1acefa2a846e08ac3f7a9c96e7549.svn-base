//  BibItem.m
//  Created by Michael McCracken on Tue Dec 18 2001.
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


#import "BibItem.h"
#import "BDSKOwnerProtocol.h"
#import "NSDate_BDSKExtensions.h"
#import "BDSKGroup.h"
#import "BDSKCategoryGroup.h"
#import "BDSKEditor.h"
#import "BDSKTypeManager.h"
#import "BibAuthor.h"
#import "BDSKStringConstants.h"
#import "NSString_BDSKExtensions.h"
#import "BDSKComplexString.h"
#import "BDSKConverter.h"
#import "BDSKFormatParser.h"
#import "BDSKBibTeXParser.h"
#import "BDSKFiler.h"
#import "BibDocument.h"
#import "BDSKAppController.h"
#import "NSFileManager_BDSKExtensions.h"
#import "NSAttributedString_BDSKExtensions.h"
#import "NSURL_BDSKExtensions.h"
#import "NSArray_BDSKExtensions.h"
#import "NSError_BDSKExtensions.h"
#import "NSImage_BDSKExtensions.h"
#import "BDSKStringNode.h"
#import "BDSKField.h"
#import "BDSKTemplate.h"
#import "BDSKTemplateParser.h"
#import "BDSKFieldCollection.h"
#import "BDSKPublicationsArray.h"
#import "NSData_BDSKExtensions.h"
#import "BDSKCompletionManager.h"
#import "BDSKMacroResolver.h"
#import "BDSKMacro.h"
#import "NSColor_BDSKExtensions.h"
#import "CFString_BDSKExtensions.h"
#import "NSCharacterSet_BDSKExtensions.h"
#import "NSWorkspace_BDSKExtensions.h"
#import <SkimNotesBase/SkimNotesBase.h>
#import <Quartz/Quartz.h>
#import <AGRegex/AGRegex.h>
#import "BDSKEntrezGroupServer.h"
#import "BDSKDOIParser.h"
#import "BDSKItemDownload.h"
#import "NSPointerFunctions_BDSKExtensions.h"

NSString * const BDSKBibItemKeyKey = @"key";
NSString * const BDSKBibItemOldValueKey = @"oldValue";
NSString * const BDSKBibItemNewValueKey = @"newValue";

NSString * const BDSKBibItemIdentifierURLKey = @"identifierURL";
NSString * const BDSKBibItemURLsKey = @"urls";

NSString * const BDSKItemDownloadKey = @"download";

NSString * const BDSKBibItemURLScheme = @"x-bdsk";

#define BDSKFieldsToWriteIfEmptyKey @"BDSKFieldsToWriteIfEmpty"

static NSSet *fieldsToWriteIfEmpty = nil;

@interface BibItem ()

@property (nonatomic, strong) NSDate *dateAdded;
@property (nonatomic, strong) NSDate *dateModified;

@end

@interface BibItem (Private)

- (void)setPubTypeString:(NSString *)newType;
- (void)setCiteKeyString:(NSString *)newCiteKey;

- (void)setModifiedDate:(NSDate *)date;

- (NSDate *)dateForField:(NSString *)field;

- (void)markNewWithDate:(NSDate *)date description:(NSString *)dateDescription;

- (void)setYearFromField;
- (void)setMonthFromField;

// updates derived info from the dictionary
- (void)updateMetadataForKey:(NSString *)key;

- (void)noteFilesChanged:(BOOL)isFile;

- (void)createFilesArray;

- (void)updateDownloadIndexes;

@end

static NSURL *createUniqueURL(void)
{return [[NSURL alloc] initWithString:[@"bdskidentifier://" stringByAppendingString:[NSString uniqueString]]];
}

static NSString *defaultCiteKey = nil;
static NSString *placeholderCiteKey = nil;

#pragma mark -

@implementation BibItem

@synthesize owner, macroResolver, downloads, fileOrder, identifierURL, dateAdded, dateModified, pubType, citeKey, pubFields, searchScore, itemIndex, editedField, editedValue;
@dynamic undoManager, localFiles, existingLocalFiles, remoteURLs, filesToBeFiled, localUrlNeedsToBeFiled, usedMacros, usedLocalMacros, equivalenceHash, allPeople, people, numberOfAuthors, pubAuthors, firstAuthor, secondAuthor, thirdAuthor, lastAuthor, bibTeXAuthorString, pubEditors, numberOfAuthorsOrEditors, pubAuthorsOrEditors, firstAuthorOrEditor, secondAuthorOrEditor, thirdAuthorOrEditor, lastAuthorOrEditor, personFields, crossrefParent, title, displayTitle, container, sortingTitle, sortingContainer, sortingBooktitle, rating, color, hasBeenEdited, suggestedCiteKey, hasEmptyOrDefaultCiteKey, needsToAutogenerateCiteKey, canAutogenerateCiteKey, allFieldNames, searchIndexInfo, completionObject, bibTeXString, RISStringValue, MODSXMLValue, atomXMLValue, endNoteXMLValue, wordXMLValue, RSSStringValue, requiredFields, optionalFields, defaultFields, allFields, fields, urls, persons, fieldComponents, authors, editors, authorsOrEditors, keywords, currentDate, textSkimNotes, richTextSkimNotes, linkedText, remoteURL, localURL, localUrlPath, URLFields, skimNotesForLocalURL, bdskURL, date, formattedDate, imported;

+ (void)initialize
{
    BDSKINITIALIZE;
    
    defaultCiteKey = @"cite-key";
    placeholderCiteKey = @"FixMe";
    
    // hidden pref as support for RFE #1690155 https://sourceforge.net/tracker/index.php?func=detail&aid=1690155&group_id=61487&atid=497426
    // partially implemented; view will represent this as inherited unless it goes through -[BibItem valueOfField:inherit:], which fields like "Key" certainly will
    NSArray *emptyFields = [[NSUserDefaults standardUserDefaults] stringArrayForKey:BDSKFieldsToWriteIfEmptyKey];
    if ([emptyFields count])
        fieldsToWriteIfEmpty = [[NSSet alloc] initWithArray:emptyFields];
    
    // make sure the unarchiver redirects are installed
    [BDSKLinkedFile class];
}

// for creating an empty item
- (instancetype)init{
    NSString *type = nil;
	return [self initWithType:type citeKey:nil pubFields:nil files:nil fromFile:NO];
}

- (instancetype)initWithType:(NSString *)type citeKey:(NSString *)key pubFields:(NSDictionary *)fieldsDict{
    return [self initWithType:type citeKey:key pubFields:fieldsDict files:nil fromFile:NO];
}

- (instancetype)initWithType:(NSString *)type citeKey:(NSString *)key pubFields:(NSMutableDictionary *)fieldsDict URLStrings:(NSArray *)urlsArray{
    NSMutableArray *filesArray = nil;
    if ([urlsArray count]) {
        NSUserDefaults *sud = [NSUserDefaults standardUserDefaults];
        BOOL addLinkedFiles = NO == [sud boolForKey:BDSKUseLocalUrlAndUrlKey];
        if (addLinkedFiles)
            filesArray = [NSMutableArray array];
        for (NSString *url in urlsArray) {
            if (addLinkedFiles)
                [filesArray addObject:[BDSKLinkedFile linkedFileWithURLString:url]];
            if ([fieldsDict objectForKey:BDSKUrlString] == nil && (addLinkedFiles == NO || [sud boolForKey:BDSKAutomaticallyConvertURLFieldsKey] == NO || [sud boolForKey:BDSKRemoveConvertedRemoteURLFieldsKey] == NO))
                [(NSMutableDictionary *)fieldsDict setObject:url forKey:BDSKUrlString];
        }
    }
    return [self initWithType:type citeKey:citeKey pubFields:fieldsDict files:filesArray fromFile:NO];
}

// this is the designated initializer.
- (instancetype)initWithType:(NSString *)type citeKey:(NSString *)key pubFields:(NSDictionary *)fieldsDict files:(NSArray *)filesArray fromFile:(BOOL)fromFile{
    self = [super init];
    if (self){
		pubFields = [[NSMutableDictionary alloc] initWithDictionary:fieldsDict];
        files = [[NSMutableArray alloc] initWithArray:filesArray];
        [files setValue:self forKey:@"delegate"];
        
        people = nil;
        
        owner = nil;
        macroResolver = nil;
        
        fileOrder = nil;
        identifierURL = createUniqueURL();
        itemIndex = 0;
        searchScore = 0.0;
        
        [self setPubTypeString: type ?: [[NSUserDefaults standardUserDefaults] stringForKey:BDSKPubTypeStringKey]];
        [self setCiteKeyString: key ?: defaultCiteKey];
        
        [self setYearFromField];
        [self setMonthFromField];
        
        if (fromFile){
            [self setDateAdded:[self dateForField:BDSKDateAddedString]];
            [self setDateModified:[self dateForField:BDSKDateModifiedString]];
        } else {
            NSDate *date = [NSDate date];
            [self markNewWithDate:date description:[date standardDescription]];
        }
        
        biFlags.hasBeenEdited = fromFile || type || key || fieldsDict || filesArray;
        biFlags.hasEditedCiteKey = fromFile && NO == [self hasEmptyOrDefaultCiteKey];
        biFlags.spotlightMetadataChanged = YES;
        biFlags.imported = NO;

        filesToBeFiled = nil;
        biFlags.localUrlNeedsToBeFiled = NO;
        
        downloads = nil;
        
        groups = [[NSMutableDictionary alloc] initWithCapacity:5];
        URLs = [[NSMutableDictionary alloc] initWithCapacity:5];

        editedField = nil;
        editedValue = nil;
        
        templateFields = nil;
    }

    return self;
}

+ (NSString *)defaultCiteKey {
    return defaultCiteKey;
}

+ (NSString *)placeholderCiteKey {
    return placeholderCiteKey;
}

// Never copy between different documents, as this messes up the macroResolver for complex string values, unfortunately we don't always control that
- (id)copyWithZone:(NSZone *)zone{
    // We set isNew to YES because this is used for duplicate, either from the menu or AppleScript, and these items are supposed to be newly added to the document so who0uld have their Date-Added field set to now
    // Note that unless someone uses Date-Added or Date-Modified as a default field, a copy is equal according to isEqualToItem:
    NSArray *filesCopy = [[NSArray alloc] initWithArray:files copyItems:YES];
    BibItem *theCopy = [[[self class] alloc] initWithType:pubType citeKey:citeKey pubFields:pubFields files:filesCopy fromFile:NO];
    [theCopy setMacroResolver:[self macroResolver]];
    return theCopy;
}

- (id)copyWithMacroResolver:(BDSKMacroResolver *)aMacroResolver {
    BibItem *theCopy;
    if (aMacroResolver == [self macroResolver]) {
        theCopy = [self copy];
    } else {
        NSMutableDictionary *fieldsToCopy = [[NSMutableDictionary alloc] init];
        [pubFields enumerateKeysAndObjectsUsingBlock:^(NSString *key, NSString *value, BOOL *stop){
            if ([value isComplex]) {
                value = [[NSString alloc] initWithNodes:[value nodes] macroResolver:aMacroResolver];
                [fieldsToCopy setObject:value forKey:key];
            } else {
                if ([key isLocalFileField] && [NSString isEmptyString:value] == NO && [value hasCaseInsensitivePrefix:@"file://"] == NO && [value isAbsolutePath] == NO && [[self owner] fileURL])
                    value = [[self localFileURLForField:key] path] ?: value;
                [fieldsToCopy setObject:value forKey:key];
            }
        }];
        NSArray *filesCopy = [[NSArray alloc] initWithArray:files copyItems:YES];
        theCopy = [[[self class] alloc] initWithType:pubType citeKey:citeKey pubFields:fieldsToCopy files:filesCopy fromFile:NO];
    }
    [theCopy setMacroResolver:aMacroResolver];
    return theCopy;
}

- (instancetype)initWithCoder:(NSCoder *)coder{
    if(self = [super init]){
        pubFields = [[NSMutableDictionary alloc] initWithDictionary:[coder decodeObjectOfClasses:[NSSet setWithObjects:[NSDictionary class], [NSString class], nil] forKey:@"pubFields"]];
        [self setCiteKeyString:[coder decodeObjectOfClass:[NSString class] forKey:@"citeKey"]];
        [self setPubTypeString:[coder decodeObjectOfClass:[NSString class] forKey:@"pubType"]];
        people = nil;
        groups = [[NSMutableDictionary alloc] initWithCapacity:5];
        URLs = [[NSMutableDictionary alloc] initWithCapacity:5];
        files = [[NSMutableArray alloc] initWithArray:[coder decodeObjectOfClasses:[NSSet setWithObjects:[NSArray class], [BDSKLinkedFile class], nil] forKey:@"files"]];
        [files setValue:self forKey:@"delegate"];
        // set by the document, which we don't archive
        owner = nil;
        // we set the macroResolver so we know the fields of this item may refer to it, so we can prevent scripting from adding this to the wrong document
        macroResolver = [coder macroResolverForComplexString];
        fileOrder = nil;
        itemIndex = 0;
        searchScore = 0.0;
        biFlags.hasBeenEdited = YES;
        biFlags.hasEditedCiteKey = NO;
        biFlags.spotlightMetadataChanged = YES;
        biFlags.imported = NO;
        filesToBeFiled = nil;
        biFlags.localUrlNeedsToBeFiled = NO;
        identifierURL = createUniqueURL();
        
        [self setYearFromField];
        [self setMonthFromField];
        
        [self setDateAdded:[self dateForField:BDSKDateAddedString]];
        [self setDateModified:[self dateForField:BDSKDateModifiedString]];
        
        downloads = nil;
        editedField = nil;
        editedValue = nil;
        templateFields = nil;
    }
	return self;
}

- (void)encodeWithCoder:(NSCoder *)coder{
    [coder encodeObject:citeKey forKey:@"citeKey"];
    [coder encodeObject:pubType forKey:@"pubType"];
    [coder encodeObject:pubFields forKey:@"pubFields"];
    [coder encodeObject:files forKey:@"files"];
}

+ (BOOL)supportsSecureCoding { return YES; }

- (void)dealloc{
    [[people allValues] setValue:nil forKey:@"publication"];
    [downloads makeObjectsPerformSelector:@selector(cancel)];
}

- (NSString *)description{
    return [NSString stringWithFormat:@"citeKey = \"%@\"\n%@", [self citeKey], [[self pubFields] description]];
}

- (BOOL)isEqualToItem:(BibItem *)aBI{ 
    if (aBI == self)
		return YES;
    
    // cite key and type should be compared case-insensitively from BibTeX's perspective
	if ([[self citeKey] isCaseInsensitiveEqual:[aBI citeKey]] == NO)
		return NO;
	if ([[self pubType] isCaseInsensitiveEqual:[aBI pubType]] == NO)
		return NO;
	
	// compare only the standard fields; are these all we should compare?
	BDSKTypeManager *btm = [BDSKTypeManager sharedManager];
	NSMutableSet *keys = [[NSMutableSet alloc] init];
	
    [keys addObjectsFromArray:[btm requiredFieldsForType:[self pubType]]];
	[keys addObjectsFromArray:[btm optionalFieldsForType:[self pubType]]];
    
    if ([keys count] == 0) {
        // this is a type we don't know, just compare all fields
        [keys addObjectsFromArray:[self allFieldNames]];
        [keys addObjectsFromArray:[aBI allFieldNames]];
        [keys removeObject:BDSKColorString];
        [keys removeObject:BDSKLocalUrlString];
    }
    
	[keys addObjectsFromArray:[btm userDefaultFields]];
    
    // @@ remove TeX?  case-sensitive?
	for (NSString *key in keys) {
		if ([[self stringValueOfField:key inherit:NO] isEqualToString:[aBI stringValueOfField:key inherit:NO]] == NO) {
            // !!! early return
			return NO;
        }
	}
	
	NSString *crossref1 = [self valueOfField:BDSKCrossrefString inherit:NO];
	NSString *crossref2 = [aBI valueOfField:BDSKCrossrefString inherit:NO];
	if ([NSString isEmptyString:crossref1])
		return [NSString isEmptyString:crossref2];
	else if ([NSString isEmptyString:crossref2])
		return NO;
	return ([crossref1 isCaseInsensitiveEqual:crossref2]);
}

- (BOOL)isEquivalent:(id)aBI{
    if (aBI == self)
		return YES;
    
    // type should be compared case-insensitively from BibTeX's perspective
	if ([[self pubType] isCaseInsensitiveEqual:[aBI pubType]] == NO)
		return NO;
	
	// compare only the standard fields; are these all we should compare?
	BDSKTypeManager *btm = [BDSKTypeManager sharedManager];
	NSMutableSet *keys = [[NSMutableSet alloc] initWithCapacity:20];
	
    [keys addObjectsFromArray:[btm requiredFieldsForType:[self pubType]]];
	[keys addObjectsFromArray:[btm optionalFieldsForType:[self pubType]]];
    
    if ([keys count] == 0) {
        // this is a type we don't know, just compare all fields
        [keys addObjectsFromArray:[self allFieldNames]];
        [keys addObjectsFromArray:[aBI allFieldNames]];
        [keys removeObject:BDSKColorString];
    }
    
    [keys removeObject:BDSKLocalUrlString];
    
    // @@ remove TeX?  case-sensitive?
	for (NSString *key in keys) {
		if ([[self stringValueOfField:key inherit:NO] isEqualToString:[aBI stringValueOfField:key inherit:NO]] == NO) {
            // !!! early return
			return NO;
        }
	}
	
	NSString *crossref1 = [self valueOfField:BDSKCrossrefString inherit:NO];
	NSString *crossref2 = [aBI valueOfField:BDSKCrossrefString inherit:NO];
	if ([NSString isEmptyString:crossref1])
		return [NSString isEmptyString:crossref2];
	else if ([NSString isEmptyString:crossref2])
		return NO;
	return ([crossref1 isCaseInsensitiveEqual:crossref2]);
}

- (NSUInteger)equivalenceHash{
    NSString *type = [self pubType] ?: @"";
    CFHashCode hash = BDCaseInsensitiveStringHash((__bridge void *)type);
    NSUInteger prime = 31;
    NSUInteger factor = 1;

    // hash only the standard fields; are these all we should compare?
    BDSKTypeManager *btm = [BDSKTypeManager sharedManager];
    NSMutableArray *keys = [[NSMutableArray alloc] initWithCapacity:20];
    [keys addObjectsFromArray:[btm requiredFieldsForType:type]];
    [keys addObjectsFromArray:[btm optionalFieldsForType:type]];
    [keys removeObject:BDSKLocalUrlString];
    for (NSString *key in keys) {
        factor *= prime;
        hash += factor * [[self stringValueOfField:key inherit:NO] ?: @"" hash];
    }
    
    return hash;
}

+ (void)markItemsAsNew:(NSArray *)items {
    NSDate *date = [NSDate date];
    NSString *dateDescription = [date standardDescription];
    for (BibItem *item in items)
        [item markNewWithDate:date description:dateDescription];
}

#pragma mark Archiving

+ (NSData *)archivedPublications:(NSArray *)array {
    NSKeyedArchiver *archiver = [[NSKeyedArchiver alloc] initRequiringSecureCoding:YES];
    
    [archiver encodeObject:array forKey:@"publications"];
    [archiver finishEncoding];
    
    return [archiver encodedData];
}

+ (NSArray *)publicationsFromPasteboard:(NSPasteboard *)pboard macroResolver:(BDSKMacroResolver *)aMacroResolver {
    NSData *data = [pboard dataForType:BDSKPasteboardTypePublications];
    BDSKKeyedUnarchiver *unarchiver = [[BDSKKeyedUnarchiver alloc] initForReadingFromData:data error:NULL];
    NSArray *pubs = nil;
    
    [unarchiver setMacroResolverForComplexString:aMacroResolver];
    
    @try { pubs = [unarchiver decodeObjectOfClasses:[NSSet setWithObjects:[NSArray class], [BibItem class], nil] forKey:@"publications"]; }
    @catch (id e) {}
    
    [unarchiver finishDecoding];
    
    return pubs;
}

#pragma mark -

// this is forwarded by the document rather than observed by ourselves,
// so we can be sure it is performed before the UI is updated
- (void)customFieldsDidChange:(NSNotification *)notification{
    BDSKFieldTypeMask change = [[[notification userInfo] objectForKey:BDSKChangedFieldTypesKey] unsignedIntegerValue];
    // group values for these field types may change, so our cached values should be discarded
    if ((change & (BDSKFieldTypeMaskInteger | BDSKFieldTypeMaskCitation | BDSKFieldTypeMaskPerson)))
        [groups removeAllObjects];
    if ((change & (BDSKFieldTypeMaskPerson))) {
        // these fields may change type, so our cached values should be discarded
        [[people allValues] setValue:nil forKey:@"publication"];
        people = nil;
    }
}

#pragma mark Document

- (void)setOwner:(id<BDSKOwner>)newOwner {
    if (newOwner == nil && [downloads count] > 0) {
        [downloads makeObjectsPerformSelector:@selector(cancel)];
        [downloads removeAllObjects];
    }
    owner = newOwner;
    if (owner) {
        // we don't reset the macroResolver when the owner is set to nil, because we use the macroResolver to know the macroResolver used for the fields, so we can prevent items from being added to another document
        [self setMacroResolver:[owner macroResolver]];
        [self createFilesArray];
    }
}

- (void)setMacroResolver:(BDSKMacroResolver *)newMacroResolver {
    if (macroResolver != newMacroResolver) {
        BDSKASSERT(macroResolver == nil);
        if (macroResolver && newMacroResolver) {
            for (NSString *field in [pubFields allKeys]) {
                NSString *value = [pubFields objectForKey:field];
                if ([value isComplex])
                    [pubFields setObject:[NSString stringWithNodes:[value nodes] macroResolver:newMacroResolver] forKey:field];
            }
        }
        macroResolver = newMacroResolver;
    }
}

- (NSUndoManager *)undoManager { // this may be nil
    return [owner undoManager];
}

#pragma mark -
#pragma mark Generic person handling code

- (void)rebuildPeopleForField:(NSString *)field{
    if (people != nil) {
        NSArray *oldPeople = [people objectForKey:field];
        // get the string representation from pubFields
        NSString *personStr = [pubFields objectForKey:field];
        // parse into an array of BibAuthor objects
        NSArray *tmpPeople = [BDSKBibTeXParser authorsFromBibtexString:personStr withPublication:self forField:field reuse:oldPeople];
        if ([tmpPeople count])
            [people setObject:tmpPeople forKey:field];
        else
            [people removeObjectForKey:field];
        // invalidate and remove old people if necessary
        [oldPeople setValue:nil forKey:@"publication"];
        // make sure the publication is set if it was reused from oldPeople
        [tmpPeople setValue:self forKey:@"publication"];
    }
}


- (void)rebuildPeopleIfNeeded{
    if (people == nil) {
        people = [[NSMutableDictionary alloc] initWithCapacity:2];
        for (NSString *personType in [[BDSKTypeManager sharedManager] personFieldsSet])
            [self rebuildPeopleForField:personType];
    }
}

// this returns a set so it's clear that the objects are unordered
- (NSSet *)allPeople{
    NSMutableSet *set = [NSMutableSet set];
    for (NSArray *array in [[self people] allValues])
        [set addObjectsFromArray:array];
    return set;
}

- (NSArray *)peopleArrayForField:(NSString *)field{
    return [self peopleArrayForField:field inherit:YES];
}

- (NSArray *)peopleArrayForField:(NSString *)field inherit:(BOOL)inherit{
    [self rebuildPeopleIfNeeded];
    
    NSArray *peopleArray = [people objectForKey:field];
    if([peopleArray count] == 0 && inherit){
        BibItem *parent = [self crossrefParent];
        peopleArray = [parent peopleArrayForField:field inherit:NO];
    }
    return (peopleArray != nil) ? peopleArray : @[];
}

- (NSDictionary *)people{
    return [self peopleInheriting:YES];
}

- (NSDictionary *)peopleInheriting:(BOOL)inherit{
    BibItem *parent;
    
    [self rebuildPeopleIfNeeded];
    
    if(inherit && (parent = [self crossrefParent])){
        NSMutableDictionary *parentCopy = [[parent peopleInheriting:NO] mutableCopy];
        [parentCopy addEntriesFromDictionary:people]; // replace keys in parent with our keys, but inherit keys we don't have
        return parentCopy;
    } else {
        NSDictionary *copy = [people copy];
        return copy;
    }
}

// returns a string similar to bibtexAuthorString, but removes the "and" separator and can optionally abbreviate first names
- (NSString *)peopleStringForDisplayFromField:(NSString *)field{
    NSArray *peopleArray = [self peopleArrayForField:field];
	if ([peopleArray count] == 0)
        return @"";
    return [[peopleArray valueForKey:@"displayName"] componentsJoinedByCommaAndAnd];
}

#pragma mark Author Handling code

- (NSInteger)numberOfAuthors{
	return [self numberOfAuthorsInheriting:YES];
}

- (NSInteger)numberOfAuthorsInheriting:(BOOL)inherit{
    return [[self pubAuthorsInheriting:inherit] count];
}

- (BibAuthor *)firstAuthor{ 
	return [self authorAtIndex:0]; 
}

- (BibAuthor *)secondAuthor{ 
	return [self authorAtIndex:1]; 
}

- (BibAuthor *)thirdAuthor{ 
	return [self authorAtIndex:2]; 
}

- (BibAuthor *)lastAuthor{
    BibAuthor *author = [[self pubAuthors] lastObject];
    return author == nil ? [BibAuthor emptyAuthor] : author;
}

- (NSArray *)pubAuthors{
	return [self pubAuthorsInheriting:YES];
}

- (NSArray *)pubAuthorsInheriting:(BOOL)inherit{
    return [self peopleArrayForField:BDSKAuthorString inherit:inherit];
}

- (NSString *)pubAuthorsForDisplay{
    return [self peopleStringForDisplayFromField:BDSKAuthorString];
}

- (BibAuthor *)authorAtIndex:(NSUInteger)idx{ 
    return [self authorAtIndex:idx inherit:YES];
}

- (BibAuthor *)authorAtIndex:(NSUInteger)idx inherit:(BOOL)inherit{ 
	NSArray *auths = [self pubAuthorsInheriting:inherit];
	if ([auths count] > idx)
        return [auths objectAtIndex:idx];
    else
        return [BibAuthor emptyAuthor];
}

- (NSString *)bibTeXAuthorString{
    return [self bibTeXAuthorStringNormalized:NO inherit:YES];
}

// used for save operations; returns names as "von Last, Jr., First" if normalized is YES
- (NSString *)bibTeXAuthorStringNormalized:(BOOL)normalized{ 
	return [self bibTeXAuthorStringNormalized:normalized inherit:YES];
}

// used for save operations; returns names as "von Last, Jr., First" if normalized is YES
- (NSString *)bibTeXAuthorStringNormalized:(BOOL)normalized inherit:(BOOL)inherit{
    return [self bibTeXNameStringForField:BDSKAuthorString normalized:normalized inherit:inherit];
}

- (NSString *)bibTeXNameStringForField:(NSString *)field normalized:(BOOL)normalized inherit:(BOOL)inherit{
	NSArray *peopleArray = [self peopleArrayForField:field inherit:inherit];
    
	if([peopleArray count] == 0)
        return @"";
    
    NSUInteger idx, count = [peopleArray count];
    BibAuthor *person;
    NSMutableString *names = [NSMutableString stringWithCapacity:10 * count];
	
    for(idx = 0; idx < count; idx++){
        person = [peopleArray objectAtIndex:idx];
        [names appendString:(normalized ? [person normalizedName] : [person name])];
        if(idx != count - 1)
            [names appendString:@" and "];
    }

	return names;
}

- (NSArray *)pubEditors{
    return [self peopleArrayForField:BDSKEditorString];
}

#pragma mark Author or Editor Handling code

- (NSInteger)numberOfAuthorsOrEditors{
	return [self numberOfAuthorsOrEditorsInheriting:YES];
}

- (NSInteger)numberOfAuthorsOrEditorsInheriting:(BOOL)inherit{
    return [[self pubAuthorsOrEditorsInheriting:inherit] count];
}

- (BibAuthor *)firstAuthorOrEditor{ 
	return [self authorOrEditorAtIndex:0]; 
}

- (BibAuthor *)secondAuthorOrEditor{ 
	return [self authorOrEditorAtIndex:1]; 
}

- (BibAuthor *)thirdAuthorOrEditor{ 
	return [self authorOrEditorAtIndex:2]; 
}

- (BibAuthor *)lastAuthorOrEditor{
    BibAuthor *author = [[self pubAuthorsOrEditors] lastObject];
    return author == nil ? [BibAuthor emptyAuthor] : author;
}

- (NSArray *)pubAuthorsOrEditors{
	return [self pubAuthorsOrEditorsInheriting:YES];
}

- (NSArray *)pubAuthorsOrEditorsInheriting:(BOOL)inherit{
    NSArray *auths = [self peopleArrayForField:BDSKAuthorString inherit:inherit];
    if ([auths count] == 0)
        auths = [self peopleArrayForField:BDSKEditorString inherit:inherit];
    return auths;
}

- (BibAuthor *)authorOrEditorAtIndex:(NSUInteger)idx{ 
    return [self authorOrEditorAtIndex:idx inherit:YES];
}

- (BibAuthor *)authorOrEditorAtIndex:(NSUInteger)idx inherit:(BOOL)inherit{ 
	NSArray *auths = [self pubAuthorsOrEditorsInheriting:inherit];
	if ([auths count] > idx)
        return [auths objectAtIndex:idx];
    else
        return [BibAuthor emptyAuthor];
}

- (BDSKFieldCollection *)personFields {
    BDSKFieldCollection *collection = [[BDSKFieldCollection alloc] initWithItem:self];
    [collection setType:BDSKPersonFieldCollection];
    return collection;
}


#pragma mark -
#pragma mark Accessors

- (BibItem *)crossrefParent{
	NSString *key = [self valueOfField:BDSKCrossrefString inherit:NO];
	
	if ([NSString isEmptyString:key])
		return nil;
	
	return [[owner publications] itemForCiteKey:key];
}

// Container is an aspect of the BibItem that depends on the type of the item
// It is used only to have one column to show all these containers.
- (NSString *)container{
	NSString *c;
    NSString *type = [self pubType];
	
	if ( [type isEqualToString:BDSKInbookString]) {
	    c = [self valueOfField:BDSKTitleString];
	} else if ( [type isEqualToString:BDSKArticleString] ) {
		c = [self valueOfField:BDSKJournalString];
	} else if ( [type isEqualToString:BDSKIncollectionString] || 
				[type isEqualToString:BDSKInproceedingsString] ||
				[type isEqualToString:BDSKConferenceString] ) {
		c = [self valueOfField:BDSKBooktitleString];
	} else if ( [type isEqualToString:BDSKCommentedString] ){
		c = [self valueOfField:BDSKVolumetitleString];
	} else if ( [type isEqualToString:BDSKBookString] ){
		c = [self valueOfField:BDSKSeriesString];
	} else {
		c = @""; //Container is empty for non-container types
	}
	// Check to see if the field for Container was empty
	// They are optional for some types
	if (c == nil) {
		c = @"";
	}
    BDSKPOSTCONDITION(c != nil);
	return [c expandedString];
}

// this is used for the lower pane
- (NSString *)title{
    NSString *title = [[self valueOfField:BDSKTitleString] expandedString] ?: @"";
	if ([[self pubType] isEqualToString:BDSKInbookString]) {
		NSString *chapter = [[self valueOfField:BDSKChapterString] expandedString];
		if (![NSString isEmptyString:chapter]) {
			title = [NSString stringWithFormat:NSLocalizedString(@"%@ (chapter %@)", @"Inbook item title format: [Title of inbook] (chapter [Chapter])"), title, chapter];
		} else {
            NSString *pages = [self valueOfField:BDSKPagesString];
            if (![NSString isEmptyString:pages]) {
                title = [NSString stringWithFormat:NSLocalizedString(@"%@ (pp %@)", @"Inbook item title format: [Title of inbook] (pp [Pages])"), title, pages];
            }
        }
	}
    BDSKPOSTCONDITION(title != nil);
	return title;
}

// used for the main tableview and other places we don't want a TeX string (window titles)
- (NSString *)displayTitle{
    // -title is always non-nil
	NSString *title = [self title];
	static NSString	*emptyTitle = nil;
	
	if ([@"" isEqualToString:title]) {
		if (emptyTitle == nil)
			emptyTitle = NSLocalizedString(@"Empty Title", @"Publication display title for empty title");
		title = emptyTitle;
	}
    BDSKPOSTCONDITION([NSString isEmptyString:title] == NO);
	return [title stringByRemovingTeX];
}

- (NSString *)sortingTitle {
    return [[self title] stringByRemovingTeXAndStopWords];
}

- (NSString *)sortingContainer {
    return [[self container] stringByRemovingTeXAndStopWords];
}

- (NSString *)sortingBooktitle {
    return [[self valueOfField:BDSKBooktitleString] stringByRemovingTeXAndStopWords];
}

- (BOOL)duplicateTitleToBooktitleOverwriting:(BOOL)overwrite{
	NSString *title = [self valueOfField:BDSKTitleString inherit:NO];
	
	if ([NSString isEmptyString:title])
		return NO;
	
	NSString *booktitle = [self valueOfField:BDSKBooktitleString inherit:NO];
	
    if (([NSString isEmptyString:booktitle] == NO && overwrite == NO) || [title isEqualToString:booktitle])
		return NO;
	
    [self setField:BDSKBooktitleString toValue:title];
    
    return YES;
}

- (NSInteger)yearInheriting:(BOOL)inherit{
    if (year == 0 && inherit)
        return [[self crossrefParent] yearInheriting:NO];
    return year;
}

- (NSInteger)monthInheriting:(BOOL)inherit{
    if (month == 0 && inherit)
        return [[self crossrefParent] monthInheriting:NO];
    return month;
}

- (NSDate *)date{
    NSInteger aYear = [self yearInheriting:YES];
    return aYear == 0 ? nil : [NSDate dateWithMonth:[self monthInheriting:YES] year:aYear];
}

- (NSString *)formattedDate{
    NSInteger aYear = [self yearInheriting:YES];
    return aYear == 0 ? nil : [NSDate formattedDateForMonth:[self monthInheriting:YES] year:aYear];
}

- (void)setPubType:(NSString *)newType withModDate:(NSDate *)date{
    NSString *oldType = [self pubType];
    NSDictionary *notifInfo = @{BDSKBibItemKeyKey:BDSKPubTypeString, BDSKBibItemNewValueKey:newType, BDSKBibItemOldValueKey:oldType};
    
    if ([oldType isEqualToString:newType]) {
		return;
    }
	
	if ([self undoManager]) {
		[[[self undoManager] prepareWithInvocationTarget:self] setPubType:oldType 
															  withModDate:[self dateModified]];
    }
	
	[self setPubTypeString:newType];
	
    [self setModifiedDate:date];
	[self updateMetadataForKey:BDSKPubTypeString];
    
    [[NSNotificationCenter defaultCenter] postNotificationName:BDSKBibItemChangedNotification
														object:self
													  userInfo:notifInfo];
}

- (void)setPubType:(NSString *)newType{
    [self setPubType:[newType entryType] withModDate:[NSDate date]];
}

- (NSUInteger)rating{
    NSArray *ratingFields = [[NSUserDefaults standardUserDefaults] stringArrayForKey:BDSKRatingFieldsKey];
    NSString *field = [ratingFields containsObject:BDSKRatingString] ? BDSKRatingString : [ratingFields firstObject];
	return field ? (NSUInteger)[self ratingValueOfField:field] : 0U;
}

- (void)setRating:(NSUInteger)rating{
    NSArray *ratingFields = [[NSUserDefaults standardUserDefaults] stringArrayForKey:BDSKRatingFieldsKey];
    NSString *field = [ratingFields containsObject:BDSKRatingString] ? BDSKRatingString : [ratingFields firstObject];
    if (field)
        [self setField:field toRatingValue:rating];
}

- (NSColor *)color {
    return [NSColor colorWithFourByteString:[self valueOfField:BDSKColorString inherit:NO]];
}

- (void)setColor:(NSColor *)aColor {
    if ([aColor isBlackOrWhiteOrTransparentForMargin:0.04])
        [self setField:BDSKColorString toValue:nil];
    else
        [self setField:BDSKColorString toValue:[aColor fourByteStringValue]];
}

- (void)setCiteKey:(NSString *)newCiteKey withModDate:(NSDate *)date{
    NSString *oldCiteKey = [self citeKey];

    if ([self undoManager]) {
		[[[self undoManager] prepareWithInvocationTarget:self] setCiteKey:oldCiteKey 
															  withModDate:[self dateModified]];
    }
	
    [self setCiteKeyString:newCiteKey];
    [self setModifiedDate:date];
    // no need to further call updateMetadataForKey:
    biFlags.hasBeenEdited = YES;
    biFlags.spotlightMetadataChanged = YES;
    biFlags.hasEditedCiteKey = NO == [self hasEmptyOrDefaultCiteKey];
    
    NSDictionary *notifInfo = @{BDSKBibItemKeyKey:BDSKCiteKeyString, BDSKBibItemNewValueKey:newCiteKey, BDSKBibItemOldValueKey:oldCiteKey};

    [[NSFileManager defaultManager] removeSpotlightCacheFileForCiteKey:oldCiteKey];
    
    [[NSNotificationCenter defaultCenter] postNotificationName:BDSKBibItemChangedNotification
														object:self
													  userInfo:notifInfo];
}

- (void)setCiteKey:(NSString *)newCiteKey{
    [self setCiteKey:newCiteKey withModDate:[NSDate date]];
}

- (NSString *)suggestedCiteKey
{
	NSString *citeKeyFormat = [[NSUserDefaults standardUserDefaults] stringForKey:BDSKCiteKeyFormatKey];
    return [BDSKFormatParser parseFormat:citeKeyFormat forField:BDSKCiteKeyString ofItem:self];
}

- (BOOL)hasEmptyOrDefaultCiteKey{
    NSString *key = [self citeKey];
    return [NSString isEmptyString:key] || [key isEqualToString:defaultCiteKey] || [key isEqualToString:placeholderCiteKey];
}

- (BOOL)needsToAutogenerateCiteKey
{
    if ([[NSUserDefaults standardUserDefaults] boolForKey:BDSKCiteKeyAutogenerateKey] == NO)
        return NO;
    else if ([[NSUserDefaults standardUserDefaults] boolForKey:BDSKCiteKeyAutogenerateExistingKey])
        return biFlags.hasEditedCiteKey == NO;
    else
        return [self hasEmptyOrDefaultCiteKey];
}

- (BOOL)canAutogenerateCiteKey
{
    // see if it needs to be set (hasEmptyOrDefaultCiteKey)
    if (NO == [self needsToAutogenerateCiteKey])
        return NO;
    
    NSArray *requiredFields = [[BDSKTypeManager sharedManager] requiredFieldsForCiteKey];
    
    // this should never happen
    if (nil == requiredFields)
		return NO;
    
    // see if we have enough fields to generate it
	for (NSString *fieldName in requiredFields) {
		if ([fieldName isEqualToString:BDSKAuthorEditorString]) {
			if ([NSString isEmptyString:[self valueOfField:BDSKAuthorString]] && 
				[NSString isEmptyString:[self valueOfField:BDSKEditorString]])
				return NO;
		} else if ([fieldName hasPrefix:@"Document: "]) {
			if ([NSString isEmptyString:[owner documentInfoForKey:[fieldName substringFromIndex:10]]])
				return NO;
		} else {
			if ([NSString isEmptyString:[self valueOfField:fieldName]]) {
				return NO;
			}
		}
	}
	return YES;
}

- (BOOL)isValidCiteKey:(NSString *)proposedCiteKey{
	if ([NSString isEmptyString:proposedCiteKey])
        return NO;
    NSArray *items = [[owner publications] itemsForCiteKey:proposedCiteKey];
    return [items count] == 0 || ([items count] == 1 && [items firstObject] == self);
}

- (BOOL)citeKeyIsCrossreffed:(NSString *)key{
    if ([NSString isEmptyString:key])
        return NO;
    
    NSArray *crossreffedItems = [[owner publications] itemsForCrossref:key];
    return [crossreffedItems count] > 0 && ([crossreffedItems count] > 1 || [crossreffedItems firstObject] != self);
}

- (BDSKCrossrefError)canSetCrossref:(NSString *)aCrossref{
    BDSKCrossrefError errorCode = BDSKNoCrossrefError;
    if ([NSString isEmptyString:aCrossref] == NO) {
        NSString *aCiteKey = [self citeKey];
        if ([aCiteKey isCaseInsensitiveEqual:aCrossref])
            errorCode = BDSKSelfCrossrefError;
        else if ([NSString isEmptyString:[[[owner publications] itemForCiteKey:aCrossref] valueOfField:BDSKCrossrefString inherit:NO]] == NO)
            errorCode = BDSKChainCrossrefError;
        else if ([self citeKeyIsCrossreffed:aCiteKey])
            errorCode = BDSKIsCrossreffedCrossrefError;
    }
    return errorCode;
}

- (BDSKCrossrefError)canSetCiteKey:(NSString *)aCiteKey{
    BDSKCrossrefError errorCode = BDSKNoCrossrefError;
    NSString *aCrossref = [self valueOfField:BDSKCrossrefString inherit:NO];
    if ([NSString isEmptyString:aCrossref] == NO) {
        if ([aCiteKey isCaseInsensitiveEqual:aCrossref])
            errorCode = BDSKSelfCrossrefError;
        else if ([self citeKeyIsCrossreffed:aCiteKey])
            errorCode = BDSKIsCrossreffedCrossrefError;
    }
    return errorCode;
}

- (NSString *)citation{
    return [NSString stringWithCiteString:nil citeKeys:@[[self citeKey]]];
}

- (BOOL)hasBeenEdited {
    return biFlags.hasBeenEdited;
}

#pragma mark Pub Fields

- (NSArray *)allFieldNames{
    return [pubFields allKeys];
}

- (void)setPubFields:(NSDictionary *)newFields withModDate:(NSDate *)date{
    NSDictionary *oldFields = [self pubFields];
	if(NO == [newFields isEqualToDictionary:oldFields]){
        [[[self undoManager] prepareWithInvocationTarget:self] setPubFields:oldFields withModDate:[self dateModified]];
		
        if ([[self owner] isDocument])
            [[BDSKCompletionManager sharedManager] removeCompletionsFromItems:@[self]];
        
        pubFields = [[NSMutableDictionary alloc] initWithDictionary:newFields];
        
        [self setModifiedDate:date];
        [pubFields setValue:[dateAdded standardDescription] forKey:BDSKDateAddedString];
        
        [self setYearFromField];
        [self setMonthFromField];
        
        // invalidate cached groups, URLs, and people; should not exist at this point
        [groups removeAllObjects];
        [[people allValues] setValue:nil forKey:@"publication"];
        people = nil;
        [URLs removeAllObjects];
        
        biFlags.hasBeenEdited = YES;
        biFlags.spotlightMetadataChanged = YES;
        
        if ([[self owner] isDocument])
            [[BDSKCompletionManager sharedManager] addCompletionsFromItems:@[self]];
        
        NSDictionary *notifInfo = @{}; // cmh: maybe not the best info, but handled correctly
		[[NSNotificationCenter defaultCenter] postNotificationName:BDSKBibItemChangedNotification
															object:self
														  userInfo:notifInfo];
    }
}

- (void)setPubFields:(NSDictionary *)newFields{
    [self setPubFields:newFields withModDate:[NSDate date]];
}

- (void)setField:(NSString *)key toValue:(NSString *)value withModDate:(NSDate *)date{
    BDSKPRECONDITION(key != nil);
    NSString *oldValue = [pubFields objectForKey:key];
    if ([oldValue isEqualAsComplexString:@""])
        oldValue = nil;
    if ([value isEqualAsComplexString:@""])
        value = nil;
    else
        value = [value copy];
    if (oldValue == nil && value == nil)
        return;
    if ([self undoManager]) {
		[[[self undoManager] prepareWithInvocationTarget:self] setField:key 
														 toValue:oldValue
													 withModDate:[self dateModified]];
	}
    if ([[self owner] isDocument] && oldValue) {
        // remove possibly erroneous value for completion
        if ([key isPersonField])
            [[BDSKCompletionManager sharedManager] removeNamesForCompletion:[self peopleArrayForField:key inherit:NO]];
        else
            [[BDSKCompletionManager sharedManager] removeString:oldValue forCompletionEntry:key];
    }
    
    [pubFields setValue:value forKey:key];
    [self setModifiedDate:date];
	[self updateMetadataForKey:key];
    
    if ([self owner]) {
        if ([[self owner] isDocument] && value) {
            // to allow autocomplete:
            if ([key isPersonField])
                [[BDSKCompletionManager sharedManager] addNamesForCompletion:[self peopleArrayForField:key inherit:NO]];
            else
                [[BDSKCompletionManager sharedManager] addString:value forCompletionEntry:key];
        }

        NSMutableDictionary *notifInfo = [NSMutableDictionary dictionaryWithObject:key forKey:BDSKBibItemKeyKey];
        [notifInfo setValue:value forKey:BDSKBibItemNewValueKey];
        [notifInfo setValue:oldValue forKey:BDSKBibItemOldValueKey];
        [[NSNotificationCenter defaultCenter] postNotificationName:BDSKBibItemChangedNotification
                                                            object:self
                                                          userInfo:notifInfo];
    }
}

- (void)setField: (NSString *)key toValue: (NSString *)value{
    [self setField:key toValue:value withModDate:[NSDate date]];
    
    if ([BDSKTitleString isEqualToString:key] &&
       [[NSUserDefaults standardUserDefaults] boolForKey:BDSKDuplicateBooktitleKey] &&
       [[[NSUserDefaults standardUserDefaults] arrayForKey:BDSKTypesForDuplicateBooktitleKey] containsObject:[self pubType]]){
        // use the crossref workaround (BibTeX bug)
        [self duplicateTitleToBooktitleOverwriting:[[NSUserDefaults standardUserDefaults] boolForKey:BDSKForceDuplicateBooktitleKey]];
    }
}

- (NSString *)valueOfField: (NSString *)key{
	return [self valueOfField:key inherit:YES];
}

- (NSString *)valueOfField: (NSString *)key inherit: (BOOL)inherit{
    NSString *value;
    if ([editedField isEqualToString:key])
        value = editedValue;
    else
        value = [pubFields objectForKey:key];
    
    BOOL isEmpty = [NSString isEmptyAsComplexString:value];
	
	if (inherit && isEmpty && [fieldsToWriteIfEmpty containsObject:key] == NO && [key isCitationField] == NO) {
		BibItem *parent = [self crossrefParent];
		value = nil;
        if (parent) {
			NSString *parentValue = [parent valueOfField:key inherit:NO];
            isEmpty = [NSString isEmptyAsComplexString:parentValue];
			if (isEmpty == NO)
				value = [parentValue inheritedString];
		}
	}
	
    // @@ empty fields: or should we return nil for empty fields?
	return isEmpty ? @"" : value;
}

#pragma mark Derived field values

- (id)valueForUndefinedKey:(NSString *)key{
    return [self stringValueOfField:key];
}

- (NSString *)stringValueOfField:(NSString *)field {
	return [self stringValueOfField:field inherit:YES];
}

- (NSString *)stringValueOfField:(NSString *)field inherit:(BOOL)inherit {
		
	if([field isRatingField]){
		return [NSString stringWithFormat:@"%ld", (long)[self ratingValueOfField:field]];
	}else if([field isBooleanField]){
		return [NSString stringWithBool:[self boolValueOfField:field]];
    }else if([field isTriStateField]){
		return [NSString stringWithTriStateValue:[self triStateValueOfField:field]];
    }else if([field isEqualToString:BDSKColorLabelString]){
        return [self valueOfField:BDSKColorString inherit:NO];
    }else if([field isNoteField] || [field isCitationField] || [field isEqualToString:BDSKCrossrefString] || [field isEqualToString:BDSKColorString]){
		return [self valueOfField:field inherit:NO];
	}else if([field isEqualToString:BDSKPubTypeString]){
		return [self pubType];
	}else if([field isEqualToString:BDSKCiteKeyString]){
		return [self citeKey];
    }else if([field isEqualToString:BDSKAllFieldsString]){
        return [self searchStringForField:BDSKAllFieldsString];
    }else if([field isEqualToString:BDSKRelevanceString]){
        return [NSString stringWithFormat:@"%f", [self searchScore]];
    }else{
		return [self valueOfField:field inherit:inherit];
    }
}

- (void)setField:(NSString *)field toStringValue:(NSString *)value{
    BDSKASSERT([field isEqualToString:BDSKAllFieldsString] == NO);
	
	if([field isBooleanField]){
		[self setField:field toBoolValue:[value booleanValue]];
    }else if([field isTriStateField]){
        [self setField:field toTriStateValue:[value triStateValue]];
	}else if([field isRatingField]){
		[self setField:field toRatingValue:[value integerValue]];
	}else if([field isEqualToString:BDSKPubTypeString]){
		[self setPubType:value];
	}else if([field isEqualToString:BDSKCiteKeyString]){
		[self setCiteKey:value];
	}else{
        if ([field isEqualToString:BDSKColorLabelString])
            field = BDSKColorString;
		[self setField:field toValue:value];
	}
}

- (NSInteger)integerValueOfField:(NSString *)field {
		
	if([field isRatingField]){
		return [self ratingValueOfField:field];
	}else if([field isBooleanField]){
		return (NSInteger)[self boolValueOfField:field];
    }else if([field isTriStateField]){
		return (NSInteger)[self triStateValueOfField:field];
	}else{
		return [NSString isEmptyString:[self valueOfField:field]] ? 0 : 1;
    }
}

- (NSInteger)ratingValueOfField:(NSString *)field{
    return [[self valueOfField:field inherit:NO] integerValue];
}

- (void)setField:(NSString *)field toRatingValue:(NSInteger)rating{
	if (rating > 5)
		rating = 5;
	[self setField:field toValue:[NSString stringWithFormat:@"%ld", (long)rating]];
}

- (BOOL)boolValueOfField:(NSString *)field{
    // stored as a string
	return [[self valueOfField:field inherit:NO] booleanValue];
}

- (void)setField:(NSString *)field toBoolValue:(BOOL)boolValue{
	[self setField:field toValue:[NSString stringWithBool:boolValue]];
}

- (NSControlStateValue)triStateValueOfField:(NSString *)field{
	return [[self valueOfField:field inherit:NO] triStateValue];
}

- (void)setField:(NSString *)field toTriStateValue:(NSControlStateValue)triStateValue{
	[self setField:field toValue:[NSString stringWithTriStateValue:triStateValue]];
}

- (NSArray *)citationValueOfField:(NSString *)field{
    static NSCharacterSet *keySepCharSet = nil;
    static NSCharacterSet *keyCharSet = nil;
    
    if (keySepCharSet == nil) {
        keySepCharSet = [NSCharacterSet characterSetWithCharactersInString:@", "];
        keyCharSet = [keySepCharSet invertedSet];
    }
    
    NSString *string = [self valueOfField:field inherit:NO];
    NSUInteger start, length = [string length];
    NSRange range = NSMakeRange(0, 0);
    NSString *keyString;
    BibItem *pub;
    NSMutableArray *pubs = [NSMutableArray array];
    
    do {
        start = NSMaxRange(range);
        range = [string rangeOfCharacterFromSet:keyCharSet options:0 range:NSMakeRange(start, length - start)];
        
        if (range.length) {
            start = range.location;
            range = [string rangeOfCharacterFromSet:keySepCharSet options:0 range:NSMakeRange(start, length - start)];
            if (range.length == 0)
                range.location = length;
            if (range.location > start) {
                range = NSMakeRange(start, range.location - start);
                keyString = [string substringWithRange:range];
                if ((pub = [[[self owner] publications] itemForCiteKey:keyString]))
                    [pubs addObject:pub];
            }
        }
    } while (range.length);
    
    return pubs;
}

- (id)displayValueOfField:(NSString *)field{
    if ([field isEqualToString:BDSKCiteKeyString]) {
        return [self citeKey];
    } else if([field isEqualToString:BDSKItemNumberString]) {
        return [self fileOrder];
    } else if([field isEqualToString: BDSKTitleString]) {
        return [self displayTitle];
    } else if([field isEqualToString: BDSKContainerString]) {
        return [self container];
    } else if([field isEqualToString: BDSKDateAddedString]) {
        return [[self dateAdded] shortDateDescription];
    } else if([field isEqualToString: BDSKDateModifiedString]) {
        return [[self dateModified]shortDateDescription];
    } else if([field isEqualToString: BDSKPubDateString]) {
        return [self formattedDate];
    } else if([field isEqualToString: BDSKFirstAuthorString]) {
        return [[self authorAtIndex:0] displayName];
    } else if([field isEqualToString: BDSKSecondAuthorString]){
        return [[self authorAtIndex:1] displayName]; 
    } else if([field isEqualToString: BDSKThirdAuthorString]){
        return [[self authorAtIndex:2] displayName];
    } else if([field isEqualToString:BDSKLastAuthorString]) {
        return [[self lastAuthor] displayName];
    } else if([field isEqualToString: BDSKFirstAuthorEditorString]) {
        return [[self authorOrEditorAtIndex:0] displayName];
    } else if([field isEqualToString: BDSKSecondAuthorEditorString]) {
        return [[self authorOrEditorAtIndex:1] displayName]; 
    } else if([field isEqualToString: BDSKThirdAuthorEditorString]) {
        return [[self authorOrEditorAtIndex:2] displayName];
    } else if([field isEqualToString:BDSKLastAuthorEditorString]) {
        return [[self lastAuthorOrEditor] displayName];
    } else if([field isPersonField]) {
        return [self peopleStringForDisplayFromField:field];
    } else if([field isEqualToString:BDSKAuthorEditorString]) {
        NSString *string = [self peopleStringForDisplayFromField:BDSKAuthorString];
        if ([NSString isEmptyString:string])
            string = [self peopleStringForDisplayFromField:BDSKEditorString];
        return string;
    } else if([field isURLField]) {
        return [self URLForField:field];
    } else if([field isRatingField]) {
        return [NSNumber numberWithInteger:[self ratingValueOfField:field]];
    } else if([field isBooleanField]) {
        return [NSNumber numberWithBool:[self boolValueOfField:field]];
    } else if([field isTriStateField]) {
        return [NSNumber numberWithInteger:[self triStateValueOfField:field]];
    } else if([field isCitationField]) {
        return [[self valueOfField:field inherit:NO] expandedString];
    } else if([field isEqualToString:BDSKPubTypeString]) {
        return [self pubType];
    } else if([field isEqualToString:BDSKCrossrefString]) {
        return nil;
    } else if([field isEqualToString:BDSKImportOrderString]) {
        return nil;
    } else if([field isEqualToString:BDSKRelevanceString]) {
        return [NSNumber numberWithDouble:[self searchScore]];
    } else if([field isEqualToString:BDSKLocalFileString]) {
        NSArray *localFiles = [self localFiles];
        NSUInteger count = [localFiles count];
        NSDictionary *cellDictionary = nil;
        if (count > 0) {
            NSString *label = 1 == count ? NSLocalizedString(@"1 item", @"") : [NSString stringWithFormat:NSLocalizedString(@"%ld items", @""), (long)count];
            BOOL hasMissingFile = NO;
            BOOL hasSkimNotes = NO;
            for (BDSKLinkedFile *file in localFiles) {
                if ([file URL] == nil)
                    hasMissingFile = YES;
                else if (hasSkimNotes == NO && [file hasSkimNotes])
                    hasSkimNotes = YES;
            }
            NSImage *image = hasSkimNotes ? (hasMissingFile ? [NSImage redAnnotatedPaperclipImage] : [NSImage annotatedPaperclipImage]) : (hasMissingFile ? [NSImage redPaperclipImage] : [NSImage paperclipImage]);
            NSString *toolTip = [[self existingLocalFiles] valueForKeyPath:@"path.stringByAbbreviatingWithTildeInPath.@componentsJoinedByComma"];
            cellDictionary = [NSDictionary dictionaryWithObjectsAndKeys:image, @"image", label, @"string", toolTip, @"toolTip", nil];
        }
        return cellDictionary;
    } else if ([field isEqualToString:BDSKRemoteURLString]) {
        NSUInteger count = [[self remoteURLs] count];
        NSDictionary *cellDictionary = nil;
        if (count > 0) {
            NSString *label = 1 == count ? NSLocalizedString(@"1 item", @"") : [NSString stringWithFormat:NSLocalizedString(@"%ld items", @""), (long)count];
            NSString *toolTip = [[self remoteURLs] valueForKeyPath:@"URL.absoluteString.@componentsJoinedByComma"];
            cellDictionary = [NSDictionary dictionaryWithObjectsAndKeys:[NSImage URLImage], @"image", label, @"string", toolTip, @"toolTip", nil];
        }
        return cellDictionary;
    } else if ([field isEqualToString:BDSKColorString] || [field isEqualToString:BDSKColorLabelString]) {
        return [self color];
    } else {
        // the tableColumn isn't something we handle in a custom way.
        return [[self valueOfField:field] expandedString];
    }
}

#pragma mark Search support

- (NSString *)searchStringForField:(NSString *)field {
    if ([field isEqualToString:BDSKAllFieldsString]) {
        NSMutableString *result = [NSMutableString string];
        
        [result appendString:[self citeKey]];
        
        BibItem *parent = [self crossrefParent];

        // if it has a parent, find all the available keys, and use valueOfField: to get either the
        // child object or parent object value. Inherit only the fields of the parent relevant for the item.
        if (parent) {
            NSMutableArray *allFields = [[[BDSKTypeManager sharedManager] regularFieldsForType:[self pubType]] mutableCopy];
            [allFields addNonDuplicateObjectsFromArray:[self allFieldNames]];
            
            for (NSString *key in allFields) {
                if ([key isPersonField]) {
                    NSArray *persons = [self peopleArrayForField:key];
                    for (BibAuthor *person in persons) {
                        if ([result isEqualToString:@""] == NO)
                            [result appendCharacter:(unichar)0x1E];
                        // just remove curly braces from names
                        [result appendString:[[person normalizedName] stringByRemovingCurlyBraces]];
                    }
                } else if ([key isIntegerField] == NO && [key isURLField] == NO) {
                    NSString *value = [self valueOfField:key inherit:([key isNoteField] == NO)];
                    if ([NSString isEmptyString:value] == NO) {
                        if ([result length])
                            [result appendCharacter:(unichar)0x1E];
                        [result appendString:value];
                    }
                }
            }
                    
        } else {
            NSDictionary *thePubFields = [self pubFields];
            NSString *value;
            
            for (NSString *key in thePubFields) {
                if ([key isIntegerField] == NO && [key isURLField] == NO) {
                    value = [thePubFields objectForKey:key];
                    if ([NSString isEmptyString:value] == NO) {
                        if ([result length])
                            [result appendCharacter:(unichar)0x1E];
                        [result appendString:value];
                    }
                }
            }
        }
        
        // ARM: I thought Search Kit was supposed to ignore some punctuation, but it matches curly braces (bug #1762014).  Since Title is the field most likely to have specific formatting commands, we'll remove all TeX from it, but the commands shouldn't affect search results anyway unless the commands split words.  For the allFieldsString, we'll just remove curly braces to save time, and pollute the index with a few commands.
        
        return [result stringByRemovingCurlyBraces];
    } else if ([field isEqualToString:BDSKPersonString]) {
        NSMutableString *names = [NSMutableString string];
        for (BibAuthor *person in [self allPeople]) {
            if ([names isEqualToString:@""] == NO)
                [names appendCharacter:(unichar)0x1E];
            // just remove curly braces from names
            [names appendString:[[person normalizedName] stringByRemovingCurlyBraces]];
        }
        return names;
    } else if ([field isEqualToString:BDSKTitleString]) {
        return [[self title] stringByRemovingTeX];
    } else if ([field isEqualToString:BDSKContainerString]) {
        return [[self container] stringByRemovingTeX];
    } else if ([field isPersonField]) {
        NSMutableString *names = [NSMutableString string];
        for (BibAuthor *person in [self peopleArrayForField:field]) {
            if ([names isEqualToString:@""] == NO)
                [names appendCharacter:(unichar)0x1E];
            // just remove curly braces from names
            [names appendString:[[person normalizedName] stringByRemovingCurlyBraces]];
        }
        return names;
    } else if ([field isSingleValuedField]) {
        return [[self valueOfField:field inherit:[field isNoteField] == NO] stringByRemovingCurlyBraces];
    } else {
        NSMutableString *result = [NSMutableString string];
        for (NSString *value in [self groupArrayForField:field]) {
            if ([result length])
                [result appendCharacter:(unichar)0x1E];
            [result appendString:value];
        }
        return result;
    }
    return nil;
}

- (NSString *)skimNotesForLocalURL{
    NSMutableString *string = [NSMutableString string];
    NSURL *fileURL;
    
    for (BDSKLinkedFile *file in [self localFiles]) {
        if ((fileURL = [file URL])) {
            NSString *notes = [fileURL textSkimNotes];
            if ([notes length] == 0)
                continue;
            if ([string length])
                [string appendString:@"\n\n"];
            [string appendString:notes];
        }
    }
    return [string length] ? string : nil;
}

/*
 NSMapInsert(mapTable, (__bridge void *)BDSKTitleString, @selector(title));
 NSMapInsert(mapTable, (__bridge void *)BDSKAuthorString, @selector(bibTeXAuthorString));
 NSMapInsert(mapTable, (__bridge void *)BDSKAllFieldsString, @selector(allFieldsString));
 NSMapInsert(mapTable, (__bridge void *)BDSKPubTypeString, @selector(pubType));
 NSMapInsert(mapTable, (__bridge void *)BDSKCiteKeyString, @selector(citeKey));
 */
- (BOOL)matchesSubstring:(NSString *)substring inField:(NSString *)field;
{
    NSString *value = nil;
    if ([field isEqualToString:BDSKTitleString])
        value = [self title];
    else if ([field isEqualToString:BDSKAuthorString])
        value = [self bibTeXAuthorString];
    else if ([field isEqualToString:BDSKAllFieldsString])
        value = [self allFieldsString];
    else if ([field isEqualToString:BDSKPubTypeString])
        value = [self pubType];
    else if ([field isEqualToString:BDSKCiteKeyString])
        value = [self citeKey];
    else if ([field isBooleanField])
        return [self boolValueOfField:field] == [substring booleanValue];
    else if([field isTriStateField])
        return [self triStateValueOfField:field] == [substring triStateValue];
    else if([field isRatingField])
        return [self ratingValueOfField:field] == [substring integerValue];
    else
        value = [self stringValueOfField:field];

    // must be a string of some kind...
    if ([NSString isEmptyString:value])
        return NO;
    
    CFMutableStringRef mutableCopy = CFStringCreateMutableCopy(CFAllocatorGetDefault(), 0, (CFStringRef)value);
    BDDeleteCharactersInCharacterSet(mutableCopy, (__bridge CFCharacterSetRef)[NSCharacterSet curlyBraceCharacterSet]);
    CFStringNormalize(mutableCopy, kCFStringNormalizationFormD);
    BDDeleteCharactersInCharacterSet(mutableCopy, CFCharacterSetGetPredefined(kCFCharacterSetNonBase));
    
    Boolean found = CFStringFindWithOptions(mutableCopy, (CFStringRef)substring, CFRangeMake(0, CFStringGetLength(mutableCopy)), kCFCompareCaseInsensitive, NULL);
    CFRelease(mutableCopy);
    
    return found;
}

- (NSDictionary *)searchIndexInfo{
    NSURL *aURL;
    
    // create an array of all local-URLs this object could have
    NSMutableArray *urls = [[NSMutableArray alloc] initWithCapacity:5];
    for (BDSKLinkedFile *file in [self localFiles]) {
        // SearchKit cannot handle alias files, so we resolve those
        if ((aURL = [[file URL] fileURLByStrictlyResolvingAliases]))
            [urls addObject:aURL];
    }
    
    NSDictionary *info = @{BDSKBibItemIdentifierURLKey:[self identifierURL], BDSKBibItemURLsKey:urls};
    return info;
}

- (NSDictionary *)metadataCacheInfoForUpdate:(BOOL)update{
    
    // if we're updating, we only return if something changed
    if (update && NO == biFlags.spotlightMetadataChanged)
        return nil;
    
    // signify that this item is now current
    biFlags.spotlightMetadataChanged = NO;
    
    NSMutableDictionary *info = [NSMutableDictionary dictionaryWithCapacity:11];
    NSString *value;
    NSArray *array;
    NSDate *date;
    NSUInteger rating;
    
    if(value = [self citeKey])
        [info setObject:value forKey:@"net_sourceforge_bibdesk_citekey"];
    
    [info setObject:@"BibDesk" forKey:(__bridge NSString *)kMDItemCreator];

    // A given item is not guaranteed to have all of these, so make sure they are non-nil
    if(value = [[self displayTitle] expandedString])
        [info setObject:value forKey:(__bridge NSString *)kMDItemTitle];
    
    // this is what shows up in search results
    [info setObject:value ?: @"Unknown" forKey:(__bridge NSString *)kMDItemDisplayName];

    [info setObject:[[self pubAuthors] valueForKey:@"normalizedName"] forKey:(NSString *)kMDItemAuthors];
    
    [info setObject:[[self pubEditors] valueForKey:@"normalizedName"] forKey:(__bridge NSString *)kMDItemEditors];

    if(value = [[self valueOfField:BDSKAbstractString] stringByRemovingTeX])
        [info setObject:value forKey:(__bridge NSString *)kMDItemDescription];
    
    if(value = [[[self container] expandedString] stringByRemovingTeX])
        [info setObject:value forKey:@"net_sourceforge_bibdesk_container"];
    
    if(value = [self pubType])
        [info setObject:value forKey:@"net_sourceforge_bibdesk_pubtype"];
    
    if(date = [self date])
        [info setObject:date forKey:@"net_sourceforge_bibdesk_publicationdate"];

    if(date = [self dateModified])
        [info setObject:date forKey:(__bridge NSString *)kMDItemContentModificationDate];

    if(date = [self dateAdded])
        [info setObject:date forKey:(__bridge NSString *)kMDItemContentCreationDate];

    // keywords is supposed to be a CFArray type, so we'll use the group splitting code
    if(array = [[self groupsForField:BDSKKeywordsString] allObjects])
        [info setObject:array forKey:(__bridge NSString *)kMDItemKeywords];

    if(rating = [self rating])
        [info setObject:[NSNumber numberWithInteger:rating] forKey:(__bridge NSString *)kMDItemStarRating];

    // properly supporting tri-state fields will need a new key of type CFNumber; it will only show up as a number in get info, though, which is not particularly useful
    if([BDSKReadString isBooleanField])
        [info setObject:(__bridge id)([self boolValueOfField:BDSKReadString] ? kCFBooleanTrue : kCFBooleanFalse) forKey:@"net_sourceforge_bibdesk_itemreadstatus"];
    else if([BDSKReadString isTriStateField])
        [info setObject:(__bridge id)([self triStateValueOfField:BDSKReadString] == NSControlStateValueOn ? kCFBooleanTrue : kCFBooleanFalse) forKey:@"net_sourceforge_bibdesk_itemreadstatus"];

    // kMDItemWhereFroms is the closest we get to a URL field, so add our standard fields if available
    NSMutableArray *mutableArray = [[NSMutableArray alloc] initWithCapacity:2];
    NSURL *url;
    if ([[NSUserDefaults standardUserDefaults] boolForKey:BDSKUseLocalUrlAndUrlKey]) {
        if ((url = [self localFileURLForField:BDSKLocalUrlString]))
            [mutableArray addObject:[url absoluteString]];
        if ((url = [self remoteURLForField:BDSKUrlString]))
            [mutableArray addObject:[url absoluteString]];
    } else {
        for (BDSKLinkedFile *file in [self localFiles]) {
            if ((url = [file URL]))
                [mutableArray addObject:[url absoluteString]];
        }
        
        for (BDSKLinkedFile *file in [self remoteURLs]) {
            if ((url = [file URL]))
                [mutableArray addObject:[url absoluteString]];
        }
    }
    
    if ([mutableArray count])
    [info setObject:mutableArray forKey:(__bridge NSString *)kMDItemWhereFroms];
    
    return info;
}

// return a KVC-compliant object; may not be a dictionary in future
- (id)completionObject{
    
    // !!! when adding more keys, update BDSKCompletionServerProtocol.h
    
    NSMutableDictionary *dict = [NSMutableDictionary dictionaryWithCapacity:4];
    [dict setObject:[self citeKey] forKey:@"citeKey"];
    // displayTitle removes TeX
    [dict setObject:[self displayTitle] forKey:@"title"];
    [dict setObject:[NSNumber numberWithInteger:[self numberOfAuthorsOrEditors]] forKey:@"numberOfNames"];
    
    // now some optional keys that may be useful, but aren't guaranteed
    id value = [[[self firstAuthorOrEditor] fullLastName] stringByRemovingTeX];
    if (value)
        [dict setObject:value forKey:@"lastName"];
    
    value = [[self firstAuthorOrEditor] sortableName];
    if (value)
        [dict setObject:value forKey:@"sortableName"];
    
    // passing this as an NSString causes a "more significant bytes than room to hold them" exception in the client
    value = [self valueOfField:BDSKYearString];
    if([NSString isEmptyString:value] == NO &&
        (value = [NSNumber numberWithInteger:[value integerValue]]))
    [dict setObject:value forKey:@"year"];
    
    return dict;
}    

- (BOOL)matchesString:(NSString *)searchterm {
    NSString *string;
    
    string = [self citeKey];
	if (string && CFStringFindWithOptions((__bridge CFStringRef)string,(__bridge CFStringRef)searchterm, CFRangeMake(0, [string length]), kCFCompareCaseInsensitive, NULL))
        return YES;
    
	for (BibAuthor *auth in [self allPeople]) {
        string = [auth lastName] ?: [auth name];
        if (string && CFStringFindWithOptions((__bridge CFStringRef)string,(__bridge CFStringRef)searchterm, CFRangeMake(0, [string length]), kCFCompareCaseInsensitive, NULL))
            return YES;
	}
    
    string = [self displayTitle];
	if (string && CFStringFindWithOptions((__bridge CFStringRef)string,(__bridge CFStringRef)searchterm, CFRangeMake(0, [string length]), kCFCompareCaseInsensitive, NULL))
        return YES;
    
    string = [self valueForKey:BDSKKeywordsString];
	if (string && CFStringFindWithOptions((__bridge CFStringRef)string,(__bridge CFStringRef)searchterm, CFRangeMake(0, [string length]), kCFCompareCaseInsensitive, NULL))
        return YES;
    
    return NO;
}

#pragma mark -
#pragma mark BibTeX strings

- (NSString *)filesAsBibTeXFragmentRelativeToPath:(NSString *)basePath
{
    // !!! inherit
    NSUInteger i, fileIndex = 1, urlIndex = 1, iMax = [files count];
    NSString *key = @"bdsk-file-1";
    
    while ([pubFields objectForKey:key])
        key = [NSString stringWithFormat:@"bdsk-file-%lu", (unsigned long)++fileIndex];
    
    key = @"bdsk-url-1";
    
    while ([pubFields objectForKey:key])
        key = [NSString stringWithFormat:@"bdsk-url-%lu", (unsigned long)++urlIndex];
    
    NSMutableString *string = nil;
    NSString *value;
    BDSKLinkedFile *file;
    if (iMax > 0) {
        string = [NSMutableString string];
        for (i = 0; i < iMax; i++) {
            file = [files objectAtIndex:i];
            if ([file isFile])
                key = [NSString stringWithFormat:@"bdsk-file-%lu", (unsigned long)fileIndex++];
            else
                key = [NSString stringWithFormat:@"bdsk-url-%lu", (unsigned long)urlIndex++];
            value = [file stringRelativeToPath:basePath];
            BDSKPRECONDITION([value rangeOfCharacterFromSet:[NSCharacterSet curlyBraceCharacterSet]].length == 0);
            [string appendFormat:@",\n\t%@ = {%@}", key, value];
        }
    }
    return string;
}

- (NSData *)bibTeXDataWithOptions:(BDSKBibTeXOption)options relativeToPath:(NSString *)basePath encoding:(NSStringEncoding)encoding error:(NSError **)outError{
	NSUserDefaults*sud = [NSUserDefaults standardUserDefaults];
    BOOL shouldNormalizeAuthors = [sud boolForKey:BDSKShouldSaveNormalizedAuthorNamesKey];
    
	NSMutableSet *knownKeys = nil;
    NSSet *urlKeys = nil;
    NSSet *fileKeys = nil;
    NSString *value;
    NSMutableData *data = [NSMutableData dataWithCapacity:200];
    NSError *error = nil;
    BOOL isOK = YES;
    BOOL shouldTeXify = (options & BDSKBibTeXOptionTeXify) != 0;
    BOOL dropLinkedURLs = (options & BDSKBibTeXOptionDropLinkedURLs) != 0;
    BOOL dropInternal = (options & BDSKBibTeXOptionDropNonStandard) != 0;
    BOOL redirectRelPaths = (options & BDSKBibTeXOptionRedirectRelativeFiles) != 0;

    BDSKTypeManager *btm = [BDSKTypeManager sharedManager];
    NSString *type = [self pubType];
    NSAssert1(type != nil, @"Tried to use a nil pubtype in %@.", [self citeKey]);
    
    NSMutableArray *keys = [[self allFieldNames] mutableCopy];
    
    // add fields to be written regardless; this is a seldom-used hack for some crossref problems
    // @@ added here for sorting; the original code required the user to also add this in the default fields list, but I'm not sure if that's a distinction worth preserving since it's only a hidden pref
    if ([fieldsToWriteIfEmpty count]) {
        for (NSString *field in fieldsToWriteIfEmpty) {
            if ([keys containsObject:field] == NO)
                [keys addObject:field];
        }
    }
    
	[keys sortUsingSelector:@selector(caseInsensitiveNumericCompare:)];
    
	if ([sud boolForKey:BDSKSaveAnnoteAndAbstractAtEndOfItemKey]) {
		NSMutableArray *noteKeys = [[[btm noteFieldsSet] allObjects] mutableCopy];
        [noteKeys sortUsingSelector:@selector(caseInsensitiveNumericCompare:)];
        // make sure these fields are at the end, as they can be long and cause BibTeX to run out of memory
        [keys removeObjectsInArray:noteKeys]; 
		[keys addObjectsFromArray:noteKeys];
	}
    
	if (dropInternal) {
        knownKeys = [[NSMutableSet alloc] initWithCapacity:14];
		[knownKeys addObjectsFromArray:[btm requiredFieldsForType:type]];
		[knownKeys addObjectsFromArray:[btm optionalFieldsForType:type]];
		[knownKeys addObject:BDSKCrossrefString];
	}        
    
    // Sets are used directly instead of the NSString category methods because +[BDSKTypeManager sharedManager] uses @synchronized, which kills performance in a loop.
    if(shouldTeXify)
        urlKeys = [btm allURLFieldsSet];
    if(redirectRelPaths)
        fileKeys = [btm localFileFieldsSet];
    NSSet *personFields = [btm personFieldsSet];
    
    // citekey is the only thing that could fail here, and that's not likely if we read it in originally
    NSString *typeAndCiteKey = [NSString stringWithFormat:@"@%@{%@", type, [self citeKey]]; 
    isOK = [data appendDataFromString:typeAndCiteKey encoding:encoding error:&error];
    
    if(isOK == NO) {
        error = [error errorWithLocalizedRecoverySuggestion:[NSString stringWithFormat:NSLocalizedString(@"Unable to convert cite key of item with cite key \"%@\".", @"string encoding error context"), [self citeKey]]];
    }
    
    NSData *lineSeparator = [[@",\n\t" dataUsingEncoding:encoding] dataByRemovingBOMForEncoding:encoding];
    NSData *fieldValueSeparator = [[@" = " dataUsingEncoding:encoding] dataByRemovingBOMForEncoding:encoding];
    NSUInteger numFields = 0;
    
    for (NSString *field in keys) {
        
        if (isOK == NO) break;
        
        if (NO == dropInternal || [knownKeys containsObject:field]) {
            numFields++;
            
            value = [pubFields objectForKey:field];
            
            // only use the normalized author name if it's not complex
            if(shouldNormalizeAuthors && [personFields containsObject:field] && NO == [value isComplex])
                value = [self bibTeXNameStringForField:field normalized:YES inherit:NO];
            
            // TeXifying URLs leads to serious problems
            if(shouldTeXify && NO == [urlKeys containsObject:field])
                value = [value stringByTeXifyingString];
            
            if(redirectRelPaths && [fileKeys containsObject:field] && [value hasCaseInsensitivePrefix:@"file://"] == NO && [value isAbsolutePath] == NO && [[self URLForField:field] checkResourceIsReachableAndReturnError:NULL])
                value = [[[self URLForField:field] path] relativePathFromPath:basePath] ?: value;
            
            // We used to keep empty strings in fields as markers for the editor; now they're generally nil
            BOOL isEmpty = [NSString isEmptyAsComplexString:value];
            
            if(NO == isEmpty || [fieldsToWriteIfEmpty containsObject:field]) {
                
                // If this is an empty field and we'll save it, our NSData method will crash on a nil value so use @"".
                if (isEmpty)
                    value = @"";
                
                [data appendData:lineSeparator];
                isOK = [data appendDataFromString:[field lowercaseString] encoding:encoding error:&error];
                [data appendData:fieldValueSeparator];
                
                if(isOK)
                    isOK = [data appendDataFromString:[value stringAsBibTeXString] encoding:encoding error:&error];
                
                if(isOK == NO) {
                    error = [error errorWithLocalizedRecoverySuggestion:[NSString stringWithFormat:NSLocalizedString(@"Unable to convert field \"%@\" of item with cite key \"%@\".", @"string encoding error context"), [field localizedFieldName], [self citeKey]]];
                }
            }
        }
    }
    
    // serialize BDSKLinkedFiles; make sure to add these at the end to avoid problems with BibTeX's buffers
    if(isOK && NO == dropLinkedURLs) {
        value = [self filesAsBibTeXFragmentRelativeToPath:basePath];
        // assumes encoding is ascii-compatible, but btparse does as well
        if (value) [data appendDataFromString:value encoding:encoding error:&error];
        numFields += [[self files] count];
    }
    if(isOK)
        isOK = [data appendDataFromString:@"}" encoding:encoding error:&error];
    
    // btparse apparently runs out of memory and crashes with 98+ fields
    if (isOK && numFields >= 98) {
        error = [NSError localErrorWithCode:kBDSKDocumentSaveError localizedDescription:NSLocalizedString(@"Too many fields", @"Error description") localizedRecoverySuggestion:[NSString stringWithFormat:NSLocalizedString(@"Too many fields for item with cite key \"%@\".", @"Error informative text"), [self citeKey]]];
    }
    
    if(isOK == NO && outError)
        *outError = error;
    
    return isOK ? data : nil;
}

- (NSString *)bibTeXStringWithOptions:(BDSKBibTeXOption)options{
    NSData *data = [self bibTeXDataWithOptions:options relativeToPath:nil encoding:NSUTF8StringEncoding error:NULL];
    NSString *btString = nil;
    if (nil != data)
        btString = [[NSString alloc] initWithData:data encoding:NSUTF8StringEncoding];
    return btString;
}

- (NSString *)bibTeXString{
    NSInteger options = 0;
    if ([[NSUserDefaults standardUserDefaults] boolForKey:BDSKShouldTeXifyWhenSavingAndCopyingKey])
        options |= BDSKBibTeXOptionTeXify;
	return [self bibTeXStringWithOptions:options];
}

#pragma mark Other text representations

- (NSString *)RISStringValue{
    NSString *v;
    BDSKTypeManager *btm = [BDSKTypeManager sharedManager];
    NSString *type = [self pubType];
    NSMutableString *s = [[NSMutableString alloc] init];
    NSMutableArray *keys = [[NSMutableArray alloc] init];
    [keys addObjectsFromArray:[btm requiredFieldsForType:type]];
    [keys addObjectsFromArray:[btm optionalFieldsForType:type]];
    [keys addNonDuplicateObjectsFromArray:[self allFieldNames]];
    [keys removeObject:BDSKDateAddedString];
    [keys removeObject:BDSKDateModifiedString];
    [keys removeObject:BDSKLocalUrlString];
    [keys sortUsingSelector:@selector(caseInsensitiveNumericCompare:)];
    
    // get the type, which may exist in pubFields if this was originally an RIS import; we must have only _one_ TY field,
    // since they mark the beginning of each entry
    NSString *risType = [self valueOfField:@"Ty" inherit:NO];
    if ([NSString isEmptyString:risType] == NO)
        [keys removeObject:@"Ty"];
    else
        risType = [btm RISTypeForBibTeXType:type];
    
    // enumerate the remaining keys
	NSString *tag;
	
    [s appendFormat:@"TY  - %@\n", risType];
    
    for (NSString *k in keys) {
		tag = [btm RISTagForBibTeXFieldName:k forBibTeXType:type];
        // ignore fields that have no RIS tag, we should not contruct invalid or wrong RIS
        if (tag == nil) continue;
        
        v = [self valueOfField:k];
        
        if ([NSString isEmptyString:v]) continue;
        
        if ([k isEqualToString:BDSKAuthorString] || [k isEqualToString:BDSKEditorString]) {
            v = [[[self peopleArrayForField:k] valueForKey:@"normalizedName"] componentsJoinedByString:[NSString stringWithFormat:@"\n%@  - ", tag]];
        } else if ([k isEqualToString:BDSKKeywordsString]){
			NSMutableArray *arr = [NSMutableArray arrayWithCapacity:1];
            NSCharacterSet *sepCharSet = [btm separatorCharacterSetForField:BDSKKeywordsString];
			if ([v rangeOfCharacterFromSet:sepCharSet].location != NSNotFound) {
				NSScanner *wordScanner = [NSScanner scannerWithString:v];
				[wordScanner setCharactersToBeSkipped:nil];
				
				while ([wordScanner isAtEnd] == NO) {
					if ([wordScanner scanUpToCharactersFromSet:sepCharSet intoString:&v])
						[arr addObject:v];
					[wordScanner scanCharactersFromSet:sepCharSet intoString:nil];
				}
				v = [arr componentsJoinedByString:[NSString stringWithFormat:@"\n%@  - ", tag]];
			}
        } else if ([k isEqualToString:BDSKPagesString]) {
            NSRange r = [v rangeOfString:@" -- "];
            if (r.length == 0)
                r = [v rangeOfString:@"-"];
            if (r.length)
                v = [NSString stringWithFormat:@"%@\nEP  - %@", [v substringWithRange:NSMakeRange(0, r.location)], [v substringFromIndex:NSMaxRange(r)]];
        }
        
		if ([NSString isEmptyString:s] == NO) {
			[s appendString:tag];
			[s appendString:@"  - "];
            [s appendString:[v stringByRemovingTeX]]; // this won't help with math, but removing $^_ is probably not a good idea
			[s appendString:@"\n"];
		}
    }
    [s appendString:@"ER  - \n"];
    return s;
}

- (NSString *)referStringValue {
    BDSKTypeManager *btm = [BDSKTypeManager sharedManager];
    BOOL useURLField = [[NSUserDefaults standardUserDefaults] boolForKey:BDSKUseLocalUrlAndUrlKey];
    NSString *type = [self pubType];
    NSMutableString *s = [[NSMutableString alloc] init];
    NSMutableArray *keys = [[NSMutableArray alloc] init];
    [keys addObjectsFromArray:[btm requiredFieldsForType:type]];
    [keys addObjectsFromArray:[btm optionalFieldsForType:type]];
    [keys addNonDuplicateObjectsFromArray:[self allFieldNames]];
    [keys removeObject:BDSKDateAddedString];
    [keys removeObject:BDSKDateModifiedString];
    [keys removeObject:BDSKLocalUrlString];
    [keys sortUsingSelector:@selector(caseInsensitiveNumericCompare:)];
    
    NSString *referType = [btm referTypeForBibTeXType:type];
    
    [s appendFormat:@"%%0 %@\n", referType];
    
    // enumerate the remaining keys
    NSString *tag;
    NSString *v;
    
    for (NSString *k in keys) {
        tag = [btm referTagForBibTeXFieldName:k];
        // ignore fields that have no refer tag, we should not contruct invalid or wrong refer
        if (tag == nil) continue;
        
        v = [self valueOfField:k];
        
        if ([NSString isEmptyString:v]) continue;
        
        if ([k isPersonField]) {
            v = [[[self peopleArrayForField:k] valueForKey:@"normalizedName"] componentsJoinedByString:[NSString stringWithFormat:@"\n%%%@ ", tag]];
        } else if ([k isEqualToString:BDSKKeywordsString]) {
            v = [[self groupArrayForField:k]componentsJoinedByString:[NSString stringWithFormat:@"\n%%%@ ", tag]];
        } else if ([k isEqualToString:BDSKPagesString]) {
            NSRange r = [v rangeOfString:@" -- "];
            if (r.length == 0)
                r = [v rangeOfString:@"-"];
            if (r.length)
                v = [NSString stringWithFormat:@"%@-%@", [v substringWithRange:NSMakeRange(0, r.location)], [v substringFromIndex:NSMaxRange(r)]];
        } else if ([k isEqualToString:BDSKYearString]) {
            v = [self formattedDate];
        } else if (([k isEqualToString:BDSKDateString] && year != 0) ||
                   ([k isEqualToString:BDSKUrlString] && useURLField)) {
            continue;
        }
        
        [s appendFormat:@"%%%@ %@\n", tag, [v stringByRemovingTeX]];
    }
    
    if (useURLField == NO) {
        v = [[[self remoteURLs] valueForKeyPath:@"URL.absoluteString"] componentsJoinedByString:@"\n%%U "];
        [s appendFormat:@"%%U %@\n", v];
    }
    
    return s;
}

#define AddXMLNodeForField(e, t, f) value = [self valueOfField:f]; if ([NSString isEmptyString:value] == NO) [e addChild:[NSXMLNode elementWithName:t stringValue:[value stringByRemovingCurlyBraces]]]

- (NSXMLElement *)MODSXMLValue {
    NSXMLElement *element = [NSXMLNode elementWithName:@"mods"];
    
    NSDictionary *genreForTypeDict = [[BDSKTypeManager sharedManager] MODSGenresForBibTeXType:[self pubType]];
    NSString *value;
    
    NSXMLElement *node = [NSXMLNode elementWithName:@"titleInfo"];
    AddXMLNodeForField(node, @"title", BDSKTitleString);
    [element addChild:node];
    // note: may in the future want to output subtitles.
    
    for (BibAuthor *author in [self pubAuthors])
        [element addChild:[author MODSXMLElementWithRole:BDSKAuthorString]];
    
    // NOTE: this isn't always text. what are the special case pubtypes?
    [element addChild:[NSXMLNode elementWithName:@"typeOfResource" stringValue:@"text"]];
    
    for (NSString *genre in [genreForTypeDict objectForKey:@"self"])
        [element addChild:[NSXMLNode elementWithName:@"genre" stringValue:genre]];
    
    // HOST INFO
    NSArray *genresForHost = [genreForTypeDict objectForKey:@"host"];
    if(genresForHost){
        node = [NSXMLNode elementWithName:@"relatedItem"];
        [node addAttribute:[NSXMLNode attributeWithName:@"type" stringValue:@"host"]];
        
        NSString *hostTitle = nil;
        NSString *type = [self pubType];
        
        if ([type isEqualToString:BDSKInproceedingsString] || [type isEqualToString:BDSKIncollectionString])
            hostTitle = [self valueOfField:BDSKBooktitleString];
        else if ([type isEqualToString:BDSKArticleString])
            hostTitle = [self valueOfField:BDSKJournalString];
    
        NSXMLElement *node2 = [NSXMLNode elementWithName:@"titleInfo"];
        AddXMLNodeForField(node2, @"title", hostTitle);
        [node addChild:node2];
        [element addChild:node];
    }
    
    node = [NSXMLNode elementWithName:@"identifier" stringValue:[self citeKey]];
    [node addAttribute:[NSXMLNode attributeWithName:@"type" stringValue:@"citekey"]];
    [element addChild:node];
    
    return element;
}

- (NSString *)MODSString {
    return [[self MODSXMLValue] XMLString];
}

- (NSXMLElement *)atomXMLValue {
    NSXMLElement *element = [NSXMLNode elementWithName:@"entry"];
    
    [element addChild:[NSXMLNode elementWithName:@"title" stringValue:[self displayTitle]]];
    [element addChild:[NSXMLNode elementWithName:@"description" stringValue:[self valueOfField:BDSKRssDescriptionString] ?: @""]];
    
    NSXMLElement *content = [NSXMLNode elementWithName:@"content"];
    [content addAttribute:[NSXMLNode attributeWithName:@"type" stringValue:@"application/xml+mods"]];
    [content addChild:[self MODSXMLValue]];
    [element addChild:content];
    
    return element;
}

- (NSXMLElement *)endNoteXMLValue {
    NSXMLElement *element = [NSXMLNode elementWithName:@"record"];
    NSXMLElement *node;
    NSXMLElement *node2;
    NSString *value;
    
    NSString *fileName = [[[self owner] fileURL] path];
    
    NSInteger refTypeID;
    NSString *entryType = [self pubType];
    NSString *publisherField = BDSKPublisherString;
    NSString *organizationField = @"Organization";
    NSString *authorField = BDSKAuthorString;
    NSString *editorField = BDSKEditorString;
    NSString *isbnField = @"Isbn";
    NSString *booktitleField = BDSKBooktitleString;
    NSString *dateField = BDSKMonthString;
    
    // EndNote officially does not allow returns between tags
    
    if([entryType isEqualToString:BDSKMiscString]){
        refTypeID = 13; // generic
        publisherField = @"Howpublished";
        if([self numberOfAuthors] == 0 && [NSString isEmptyString:[self valueOfField:@"Cartographer"]] == NO){
            refTypeID = 20; // map
            authorField = @"Cartographer";
        }
    }else if([entryType isEqualToString:BDSKInbookString] || [entryType isEqualToString:BDSKIncollectionString]){
        refTypeID = 5; // book section
    }else if([entryType isEqualToString:BDSKInproceedingsString]){
        refTypeID = 47; // conference paper
    }else if([entryType isEqualToString:BDSKProceedingsString] || [entryType isEqualToString:BDSKConferenceString]){
        refTypeID = 10; // conference proceedings
        authorField = BDSKEditorString;
        editorField = @"";
        booktitleField = BDSKJournalString; // to support "Edited Article" (Unused 3)
        if ([NSString isEmptyString:[self valueOfField:@"Isbn"]])
            isbnField = @"Issn";
    }else if([entryType isEqualToString:BDSKManualString]){
        refTypeID = 9; // computer program
        publisherField = @"Organization";
        organizationField = @"";
    }else if([entryType isEqualToString:BDSKTechreportString]){
        refTypeID = 27; // report
        publisherField = BDSKInstitutionString;
        if([self numberOfAuthors] == 0 && [self numberOfAuthorsOrEditors]){
            refTypeID = 41; // edited report
            authorField = BDSKEditorString;
            editorField = @"";
        }
    }else if([entryType isEqualToString:BDSKMastersThesisString] || [entryType isEqualToString:BDSKPhDThesisString]){
        refTypeID = 32; // thesis
        publisherField = BDSKSchoolString;
    }else if([entryType isEqualToString:BDSKUnpublishedString]){
        refTypeID = 34;
    }else if([entryType isEqualToString:BDSKArticleString]){
        refTypeID = 17; // journal article
        isbnField = @"Issn";
        booktitleField = BDSKJournalString;
        if([NSString isEmptyString:[self valueOfField:BDSKJournalString]] && [NSString isEmptyString:[self valueOfField:@"Newspaper"]] == NO){
            refTypeID = 23; // newspaper article
            booktitleField = @"Newspaper";
        }
    }else if([entryType isEqualToString:BDSKBookString]){
        refTypeID = 6; // book
        booktitleField = BDSKSeriesString;
        if([self numberOfAuthors] == 0 && [self numberOfAuthorsOrEditors]){
            refTypeID = 28; // edited book
            authorField = BDSKEditorString;
            editorField = @"";
        }
    }else if([entryType isEqualToString:BDSKBookletString]){
        refTypeID = 13;
        publisherField = @"Howpublished";
    }else if([entryType isEqualToString:@"electronic"]){
        refTypeID = 43; // electronic article
        dateField = @"Urldate";
        isbnField = @"Issn";
        if ([NSString isEmptyString:[self valueOfField:BDSKBooktitleString]])
            booktitleField = BDSKJournalString;
    }else if([entryType isEqualToString:@"webpage"]){
        refTypeID = 12; // web page
        dateField = @"Lastchecked";
    }else{
        refTypeID = 13;
    }
    
    // begin writing record
    
    // see bug # 1594134; some EndNote versions seem to require the source-app tag
    if(fileName) {
        node = [NSXMLNode elementWithName:@"database" stringValue:[fileName lastPathComponent]];
        [node addAttribute:[NSXMLNode attributeWithName:@"name" stringValue:[fileName lastPathComponent]]];
        [node addAttribute:[NSXMLNode attributeWithName:@"path" stringValue:fileName]];
        [element addChild:node];
    }
    node = [NSXMLNode elementWithName:@"source-app" stringValue:@"BibDesk"];
    [node addAttribute:[NSXMLNode attributeWithName:@"name" stringValue:@"BibDesk"]];
    [node addAttribute:[NSXMLNode attributeWithName:@"verison" stringValue:[[[NSBundle mainBundle] infoDictionary] objectForKey:@"CFBundleShortVersionString"]]];
    [element addChild:node];

    // record number; or should we use itemIndex?
    
    node = [NSXMLNode elementWithName:@"rec-number" stringValue:[[self fileOrder] stringValue]];
    [element addChild:node];
    
    // ref-type
    node = [NSXMLNode elementWithName:@"ref-type" stringValue:[NSString stringWithFormat:@"%ld", (long)refTypeID]];
    [element addChild:node];

    // contributors
    
    node = [NSXMLNode elementWithName:@"contributors"];

    node2 = [NSXMLNode elementWithName:@"authors"];
    if ([authorField isPersonField]) {
        for (BibAuthor *author in [self peopleArrayForField:authorField]) {
            value = [author normalizedName];
            if ([value length] && [value characterAtIndex:0] == '{' && [value characterAtIndex:[value length] - 1] == '}')
                value = [[value substringWithRange:NSMakeRange(1, [value length] - 2)] stringByAppendingString:@","];
            [node2 addChild:[NSXMLNode elementWithName:@"author" stringValue:[value stringByRemovingCurlyBraces]]];
        }
    } else {
        AddXMLNodeForField(node2, @"author", authorField);
    }
    [node addChild:node2];
    
    node2 = [NSXMLNode elementWithName:@"secondary-authors"];
    if ([editorField isPersonField]) {
        for (BibAuthor *author in [self peopleArrayForField:editorField]) {
            value = [author normalizedName];
            if ([value length] && [value characterAtIndex:0] == '{' && [value characterAtIndex:[value length] - 1] == '}')
                value = [[value substringWithRange:NSMakeRange(1, [value length] - 2)] stringByAppendingString:@","];
            [node2 addChild:[NSXMLNode elementWithName:@"author" stringValue:[value stringByRemovingCurlyBraces]]];
        }
    } else {
        AddXMLNodeForField(node2, @"author", editorField);
    }
    [node addChild:node2];
    
    node2 = [NSXMLNode elementWithName:@"subsidiary-authors"];
    if ([organizationField isPersonField]) {
        for (BibAuthor *author in [self peopleArrayForField:organizationField]) {
            value = [author normalizedName];
            if ([value length] && [value characterAtIndex:0] == '{' && [value characterAtIndex:[value length] - 1] == '}')
                value = [[value substringWithRange:NSMakeRange(1, [value length] - 2)] stringByAppendingString:@","];
            [node2 addChild:[NSXMLNode elementWithName:@"author" stringValue:[value stringByRemovingCurlyBraces]]];
        }
    } else {
        AddXMLNodeForField(node2, @"author", organizationField);
    }
    [node addChild:node2];
    
    [element addChild:node];

    // titles
    
    node = [NSXMLNode elementWithName:@"titles"];
    AddXMLNodeForField(node, @"title", BDSKTitleString);
    AddXMLNodeForField(node, @"secondary-title", booktitleField);
    AddXMLNodeForField(node, @"tertiary-title", BDSKSeriesString);
    [element addChild:node];
    
    // publication info
    
    AddXMLNodeForField(element, @"volume", BDSKVolumeString);
    AddXMLNodeForField(element, @"number", BDSKNumberString);
    AddXMLNodeForField(element, @"num-vols", @"Num-Vols");
    AddXMLNodeForField(element, @"edition", @"Edition");
    AddXMLNodeForField(element, @"pages", BDSKPagesString);
    AddXMLNodeForField(element, @"section", BDSKChapterString);
    AddXMLNodeForField(element, @"pub-location", BDSKAddressString);
    AddXMLNodeForField(element, @"publisher", publisherField);
    AddXMLNodeForField(element, @"isbn", isbnField);
    AddXMLNodeForField(element, @"work-type", BDSKTypeString);
    AddXMLNodeForField(element, @"accession-num", @"Accession-Num");
    AddXMLNodeForField(element, @"call-num", @"Call-Num");
    AddXMLNodeForField(element, @"label", @"Label");
    AddXMLNodeForField(element, @"caption", @"Caption");
    
    // dates
    
    node = [NSXMLNode elementWithName:@"dates"];
    AddXMLNodeForField(node, @"year", BDSKYearString);
    node2 = [NSXMLNode elementWithName:@"dates"];
    AddXMLNodeForField(node2, @"date", dateField);
    [node addChild:node2];
    [element addChild:node];
    
    // meta-data
    
    [element addChild:[NSXMLNode elementWithName:@"label" stringValue:[self citeKey]]];
    
    node = [NSXMLNode elementWithName:@"keywords"];
    AddXMLNodeForField(node, @"keyword", BDSKKeywordsString);
    [element addChild:node];

    node = [NSXMLNode elementWithName:@"urls"];
    
    node2 = [NSXMLNode elementWithName:@"pdf-urls"];
    for (BDSKLinkedFile *file in [self localFiles]) {
        if ((value = [[file URL] absoluteString]))
            [node2 addChild:[NSXMLNode elementWithName:@"url" stringValue:value]];
    }
    [node addChild:node2];
    
    node2 = [NSXMLNode elementWithName:@"related-urls"];
    for (BDSKLinkedFile *file in [self remoteURLs]) {
        if ((value = [[file URL] absoluteString]))
            [node2 addChild:[NSXMLNode elementWithName:@"url" stringValue:value]];
    }
    [node addChild:node2];
    
    [element addChild:node];

    AddXMLNodeForField(element, @"electronic-resource-num", BDSKDoiString);
    AddXMLNodeForField(element, @"pmid",@"Pmid");
    
    AddXMLNodeForField(element, @"abstract", BDSKAbstractString);
    AddXMLNodeForField(element, @"research-notes", BDSKAnnoteString);
    AddXMLNodeForField(element, @"notes", @"Note");
    
    // custom
    
    if ([NSString isEmptyString:[self valueOfField:@"Custom3"]])
        [element addChild:[NSXMLNode elementWithName:@"custom3" stringValue:entryType]];
    if ([NSString isEmptyString:[self valueOfField:@"Custom4"]])
        AddXMLNodeForField(element, @"custom4", BDSKCrossrefString);
    AddXMLNodeForField(element, @"custom1", @"Custom1");
    AddXMLNodeForField(element, @"custom2", @"Custom2");
    AddXMLNodeForField(element, @"custom3", @"Custom3");
    AddXMLNodeForField(element, @"custom4", @"Custom4");
    AddXMLNodeForField(element, @"custom5", @"Custom5");
    AddXMLNodeForField(element, @"custom6", @"Custom6");
    AddXMLNodeForField(element, @"custom7", @"Custom7");
    AddXMLNodeForField(element, @"custom8", @"Custom8");
    
    static NSDateFormatter *formatter = nil;
    if (formatter == nil) {
        formatter = [[NSDateFormatter alloc] init];
        [formatter setFormatterBehavior:NSDateFormatterBehavior10_4];
        [formatter setLocale:[NSLocale localeWithLocaleIdentifier:@"en_US_POSIX"]];
        [formatter setCalendar:[NSCalendar calendarWithIdentifier:NSCalendarIdentifierGregorian]];
        [formatter setDateFormat:@"dd/MM/yyyy"];
    }
    NSDate *date;
    if ((date = [self dateAdded]))
        [element addChild:[NSXMLNode elementWithName:@"added-date" stringValue:[formatter stringFromDate:date]]];
    if ((date = [self dateModified]))
        [element addChild:[NSXMLNode elementWithName:@"modified-date" stringValue:[formatter stringFromDate:date]]];
    
    return element;
}

- (NSString *)endNoteString {
    return [[self endNoteXMLValue] XMLString];
}

- (NSString *)RSSStringValue{
    // first look if we have an item template for RSS
    NSString *templateStyle = [BDSKTemplate defaultStyleNameForFileType:@"rss"];
    if (templateStyle) {
        BDSKTemplate *template = [BDSKTemplate templateForStyle:templateStyle];
        NSString *string = [self stringValueUsingTemplate:template];
        if (string)
            return string;
    }
    
    // no item template found, so do some custom  stuff
    NSXMLElement *element = [NSXMLNode elementWithName:@"item"];
    NSURL *url = [self remoteURLForField:BDSKUrlString] ?: [[[self remoteURLs] firstObject] URL];
    [element addChild:[NSXMLNode elementWithName:@"title" stringValue:[self displayTitle]]];
    [element addChild:[NSXMLNode elementWithName:@"description" stringValue:[self valueOfField:BDSKRssDescriptionString] ?: @""]];
    if (url)
        [element addChild:[NSXMLNode elementWithName:@"link" stringValue:[url absoluteString]]];
    return [element XMLString];
}

static NSXMLElement *authorNodeForAuthors(NSArray *authors, NSString *name) {
    NSXMLElement *authorsNode = nil;
    if ([authors count] > 0) {
        authorsNode = [NSXMLNode elementWithName:@"b:Author"];
        NSXMLElement *authorNode = [NSXMLNode elementWithName:name];
        NSXMLElement *namesNode = [NSXMLNode elementWithName:@"b:NameList"];
        for (BibAuthor *author in authors) {
            NSXMLElement *personNode = [NSXMLNode elementWithName:@"b:Person"];
            if ([NSString isEmptyString:[author firstName]] == NO)
                [personNode addChild:[NSXMLNode elementWithName:@"b:First" stringValue:[[author firstName] stringByRemovingCurlyBraces]]];
            if ([NSString isEmptyString:[author fullLastName]] == NO)
                [personNode addChild:[NSXMLNode elementWithName:@"b:Last" stringValue:[[author fullLastName] stringByRemovingCurlyBraces]]];
            [namesNode addChild:personNode];
        }
        [authorNode addChild:namesNode];
        [authorsNode addChild:authorNode];
    }
    return authorsNode;
}

- (NSXMLElement *)wordXMLValue {
    NSXMLElement *element = [NSXMLNode elementWithName:@"b:Source"];
    NSXMLElement *node;
    NSString *value;
    
    [element addChild:[NSXMLNode elementWithName:@"b:Tag" stringValue:[self citeKey]]];
    
    NSString *type = @"Misc";
    NSString *thesisType = nil;
    NSString *titleName = @"b:Title";
    NSString *bookTitleName = @"b:BookTitle";
    if ([[self pubType] isEqualToString:BDSKArticleString]) {
        type = @"JournalArticle";
    } else if ([[self pubType] isEqualToString:BDSKBookString]) {
        type = @"Book";
    } else if ([[self pubType] isEqualToString:BDSKInbookString] || [[self pubType] isEqualToString:BDSKBookletString]) {
        type = @"BookSection";
    } else if ([[self pubType] isEqualToString:BDSKIncollectionString]) {
        type = @"ArticleInAPeriodical";
        bookTitleName = @"b:PeriodicalTitle";
    } else if ([[self pubType] isEqualToString:BDSKConferenceString] || [[self pubType] isEqualToString:BDSKProceedingsString] || [[self pubType] isEqualToString:BDSKInproceedingsString]) {
        type = @"ConferenceProceedings";
    } else if ([[self pubType] isEqualToString:BDSKPhDThesisString]) {
        type = @"Report";
        thesisType = @"phd";
    } else if ([[self pubType] isEqualToString:BDSKMastersThesisString]) {
        type = @"Report";
        thesisType = @"masters";
    } else if ([[self pubType] isEqualToString:BDSKTechreportString]) {
        type = @"Report";
        thesisType = @"technical";
    } else if ([[self pubType] isEqualToString:BDSKUnpublishedString]) {
        type = @"Report";
        thesisType = BDSKUnpublishedString;
    } else if ([[self pubType] isEqualToString:@"patent"]) {
        type = @"Patent";
    } else if ([[self pubType] isEqualToString:@"webpage"] || [[self pubType] isEqualToString:@"url"]) {
        type = @"InternetSite";
        titleName = @"b:InternetSiteTitle";
    } else if ([[self pubType] isEqualToString:BDSKMiscString]) {
        type = @"Misc";
        titleName = @"b:PublicationTitle";
    } else {
        titleName = @"b:PublicationTitle";
    }
    [element addChild:[NSXMLNode elementWithName:@"b:SourceType" stringValue:type]];
    
    [element addChild:[NSXMLNode elementWithName:@"b:LCID" stringValue:@"0"]];
    
    if ((value = [self valueOfField:@"Guid"]))
        [element addChild:[NSXMLNode elementWithName:@"b:Guid" stringValue:value]];
    
    if ((node = authorNodeForAuthors([self pubAuthors], @"b:Author")))
        [element addChild:node];
    if ((node = authorNodeForAuthors([self pubEditors], @"b:Editor")))
        [element addChild:node];
    if ((node = authorNodeForAuthors([self peopleArrayForField:@"Translator"], @"b:Translator")))
        [element addChild:node];
    if ((node = authorNodeForAuthors([self peopleArrayForField:@"Producer"], @"b:ProducerName")))
        [element addChild:node];
    
    AddXMLNodeForField(element, titleName, BDSKTitleString);
    AddXMLNodeForField(element, @"b:ShortTitle", @"Shorttitle");
    AddXMLNodeForField(element, @"b:Year", BDSKYearString);
    AddXMLNodeForField(element, @"b:Month", BDSKMonthString);
    AddXMLNodeForField(element, @"b:JournalName", BDSKJournalString);
    AddXMLNodeForField(element, @"b:Volume", BDSKVolumeString);
    AddXMLNodeForField(element, @"b:Issue", BDSKNumberString);
    AddXMLNodeForField(element, @"b:Pages", BDSKPagesString);
    AddXMLNodeForField(element, @"b:Chapter", BDSKChapterString);
    AddXMLNodeForField(element, @"b:Publisher", BDSKPublisherString);
    AddXMLNodeForField(element, @"b:ConferenceName", @"Organization");
    AddXMLNodeForField(element, @"b:City", BDSKAddressString);
    AddXMLNodeForField(element, bookTitleName, BDSKBooktitleString);
    AddXMLNodeForField(element, @"b:Institution", BDSKInstitutionString);
    if ([type isEqualToString:@"Report"] && thesisType)
        [element addChild:[NSXMLNode elementWithName:@"b:ThesisType" stringValue:thesisType]];
    AddXMLNodeForField(element, @"b:StandardNumber", BDSKDoiString);
    AddXMLNodeForField(element, @"b:Comments", BDSKAnnoteString);
    
    NSURL *url = [self remoteURLForField:BDSKUrlString] ?: [[[self remoteURLs] firstObject] URL];
    if (url)
        [element addChild:[NSXMLNode elementWithName:@"b:URL" stringValue:[url absoluteString]]];
    
    return element;
}

- (NSString *)stringValueUsingTemplate:(BDSKTemplate *)template{
    NSParameterAssert(nil != template);
    NSString *string = nil;
    [self prepareForTemplateParsing];
    string = [BDSKTemplateParser stringByParsingTemplateString:[template stringForType:[self pubType]] usingObject:self];
    [self cleanupAfterTemplateParsing];
    return string;
}

- (NSAttributedString *)attributedStringValueUsingTemplate:(BDSKTemplate *)template{
    NSParameterAssert(nil != template);
    NSAttributedString *string = nil;
    [self prepareForTemplateParsing];
    string = [BDSKTemplateParser attributedStringByParsingTemplateAttributedString:[template attributedStringForType:[self pubType]] usingObject:self];
    [self cleanupAfterTemplateParsing];
    return string;
}

// This is used for searching (Search Kit or substring search from Services) and smart group condition matching based on BDSKAllFieldsString
- (NSString *)allFieldsString{
    NSMutableString *result = [NSMutableString string];
    
    [result appendString:[self citeKey]];
    
    BibItem *parent = [self crossrefParent];

    // if it has a parent, find all the available keys, and use valueOfField: to get either the
    // child object or parent object value. Inherit only the fields of the parent relevant for the item.
    if (parent) {
        NSMutableArray *allFields = [[[BDSKTypeManager sharedManager] regularFieldsForType:[self pubType]] mutableCopy];
        [allFields addNonDuplicateObjectsFromArray:[self allFieldNames]];
        
        for (NSString *key in allFields) {
            if ([key isIntegerField] == NO && [key isURLField] == NO) {
                NSString *value = [self valueOfField:key inherit:([key isNoteField] == NO)];
                if ([NSString isEmptyString:value] == NO) {
                    if ([result length])
                        [result appendCharacter:(unichar)0x1E];
                    [result appendString:value];
                }
            }
        }
                
    } else {
        NSDictionary *thePubFields = [self pubFields];
        NSString *value;
        
        for (NSString *key in thePubFields) {
            if ([key isIntegerField] == NO && [key isURLField] == NO) {
                value = [thePubFields objectForKey:key];
                if ([NSString isEmptyString:value] == NO) {
                    if ([result length])
                        [result appendCharacter:(unichar)0x1E];
                    [result appendString:value];
                }
            }
        }
    }       
    
    return result;
}

#pragma mark Templating

- (void)prepareForTemplateParsing{
    templateFields = nil;
}

- (void)cleanupAfterTemplateParsing{
    templateFields = nil;
}

- (id)requiredFields{
    return [[self fields] fieldsWithNames:[[BDSKTypeManager sharedManager] requiredFieldsForType:[self pubType]]];
}

- (id)optionalFields{
    return [[self fields] fieldsWithNames:[[BDSKTypeManager sharedManager] optionalFieldsForType:[self pubType]]];
}

- (id)defaultFields{
    return [[self fields] fieldsWithNames:[[BDSKTypeManager sharedManager] userDefaultFields]];
}

- (id)allFields{
    NSMutableArray *allFields = [NSMutableArray array];
    NSString *type = [self pubType];
    [allFields addObjectsFromArray:[[BDSKTypeManager sharedManager] regularFieldsForType:type]];
    [allFields addNonDuplicateObjectsFromArray:[[self allFieldNames] sortedArrayUsingSelector:@selector(caseInsensitiveNumericCompare:)]];
    return [[self fields] fieldsWithNames:allFields];
}

- (BDSKFieldCollection *)fieldsOfType:(BDSKFieldCollectionType)aType {
    if (templateFields == nil)
        templateFields = [[BDSKFieldCollection alloc] initWithItem:self];
    [templateFields setType:aType];
    return templateFields;
}

- (BDSKFieldCollection *)fields{
    return [self fieldsOfType:BDSKStringFieldCollection];
}

- (BDSKFieldCollection *)urls{
    return [self fieldsOfType:BDSKURLFieldCollection];
}

- (BDSKFieldCollection *)persons{
    return [self fieldsOfType:BDSKPersonFieldCollection];
}

- (BDSKFieldCollection *)fieldComponents{
    return [self fieldsOfType:BDSKGroupFieldCollection];
}

- (id)authors{
    return [[self persons] valueForKey:BDSKAuthorString];
}

- (id)editors{
    return [[self persons] valueForKey:BDSKEditorString];
}

- (id)authorsOrEditors{
    return [[self persons] valueForKey:[self numberOfAuthors] ? BDSKAuthorString : BDSKEditorString];
}

- (NSArray *)keywords{
    return [[self fieldComponents] valueForKey:BDSKKeywordsString];
}

- (NSDate *)currentDate{ return [NSDate date]; }

- (NSString *)textSkimNotes {
    NSMutableString *string = [NSMutableString string];
    NSURL *url;
    NSString *notes;
    
    for (BDSKLinkedFile *file in [self localFiles]) {
        if ((url = [file URL])) {
            notes = [url textSkimNotes];
            if ([notes length]) {
                if ([string length])
                    [string appendString:@"\n\n"];
                [string appendString:notes];
            }
                
        }
    }
    return string;
}

- (NSAttributedString *)richTextSkimNotes {
    NSMutableAttributedString *attrString = [[NSMutableAttributedString alloc] initWithString:@""];
    NSURL *url;
    NSAttributedString *notes;
    NSAttributedString *seperatorString = [[NSMutableAttributedString alloc] initWithString:@"\n\n"];
    
    for (BDSKLinkedFile *file in [self localFiles]) {
        if ((url = [file URL])) {
            notes = [url richTextSkimNotes];
            if ([notes length]) {
                if ([attrString length])
                    [attrString appendAttributedString:seperatorString];
                [attrString appendAttributedString:notes];
            }
        }
    }
    return attrString;
}

- (NSArray *)localFiles {
    NSMutableArray *localFiles = [NSMutableArray array];
    for (BDSKLinkedFile *file in files) {
        if ([file isFile])
            [localFiles addObject:file];
    }
    return localFiles;
}

- (NSArray *)existingLocalFiles {
    NSMutableArray *localFiles = [NSMutableArray array];
    for (BDSKLinkedFile *file in files) {
        if ([file isFile] && [file URL] != nil)
            [localFiles addObject:file];
    }
    return localFiles;
}

- (NSArray *)remoteURLs {
    NSMutableArray *remoteURLs = [NSMutableArray array];
    for (BDSKLinkedFile *file in files) {
        if ([file isFile] == NO)
            [remoteURLs addObject:file];
    }
    return remoteURLs;
}

- (NSArray *)usedMacros {
    NSMutableSet *macros = [NSMutableSet set];
    for (NSString *value in [pubFields objectEnumerator]) {
        if ([value isComplex] == NO) continue;
        for (BDSKStringNode *node in [value nodes]) {
            if ([node type] != BDSKStringNodeMacro) continue;
            BDSKMacroResolver *resolver = [[self macroResolver] valueOfMacro:[node value]] ? [self macroResolver] : [BDSKMacroResolver defaultMacroResolver];
            BDSKMacro *macro = [[BDSKMacro alloc] initWithName:[node value] macroResolver:resolver];
            [macros addObject:macro];
        }
    }
    return [macros allObjects];
}

- (NSArray *)usedLocalMacros {
    NSMutableSet *macros = [NSMutableSet set];
    for (NSString *value in [pubFields objectEnumerator]) {
        if ([value isComplex] == NO) continue;
        for (BDSKStringNode *node in [value nodes]) {
            if ([node type] != BDSKStringNodeMacro || [[self macroResolver] valueOfMacro:[node value]] == nil) continue;
            BDSKMacro *macro = [[BDSKMacro alloc] initWithName:[node value] macroResolver:[self macroResolver]];
            [macros addObject:macro];
        }
    }
    return [macros allObjects];
}

- (NSAttributedString *)linkedText {
    return [[NSAttributedString alloc] initWithString:[self citeKey] attributeName:NSLinkAttributeName attributeValue:[self bdskURL]];
}

#pragma mark -
#pragma mark URL handling

- (void)basePathDidChange {
    [URLs removeAllObjects];
    [files makeObjectsPerformSelector:@selector(updateWithPath:) withObject:nil];
}

- (NSString *)basePathForLinkedFile:(BDSKLinkedFile *)file {
    return [owner basePath];
}

- (void)linkedFileURLChanged:(BDSKLinkedFile *)file {
    [self noteFilesChanged:YES];
}

// for main tableview sort descriptor
- (NSNumber *)countOfLocalFilesAsNumber { return [NSNumber numberWithInteger:[[self localFiles] count]]; }
- (NSNumber *)countOfRemoteURLsAsNumber { return [NSNumber numberWithInteger:[[self remoteURLs] count]]; }

- (NSArray *)files { return files; }

- (NSUInteger)countOfFiles { return [files count]; }

- (BDSKLinkedFile *)objectInFilesAtIndex:(NSUInteger)idx
{
    return [files objectAtIndex:idx];
}

- (void)insertObject:(BDSKLinkedFile *)aFile inFilesAtIndex:(NSUInteger)idx
{
    [self insertFiles:@[aFile] atIndexes:[NSIndexSet indexSetWithIndex:idx]];
}

- (void)insertFiles:(NSArray *)newFiles atIndexes:(NSIndexSet *)aSet
{
    [[[self undoManager] prepareWithInvocationTarget:self] removeFilesAtIndexes:aSet];
    
    BOOL hasFile = [[newFiles valueForKeyPath:@"@max.file"] boolValue];
    
    [files insertObjects:newFiles atIndexes:aSet];
    [newFiles setValue:self forKey:@"delegate"];
    if (hasFile && [owner fileURL])
        [newFiles makeObjectsPerformSelector:@selector(updateWithPath:) withObject:nil];
    
    [self noteFilesChanged:hasFile];
    [self updateDownloadIndexes];
}

- (void)removeObjectFromFilesAtIndex:(NSUInteger)idx
{
    [self removeFilesAtIndexes:[NSIndexSet indexSetWithIndex:idx]];
}

- (void)removeFilesAtIndexes:(NSIndexSet *)aSet
{
    NSArray *oldFiles = [files objectsAtIndexes:aSet];
    BOOL isFile = NO;
    
    [[[self undoManager] prepareWithInvocationTarget:self] insertFiles:oldFiles atIndexes:aSet];
    
    for (BDSKLinkedFile *file in oldFiles) {
        [self removeFileToBeFiled:file];
        isFile |= [file isFile];
    }
    
    for (BDSKItemDownload *download in [downloads copy]) {
        if ([oldFiles containsObject:[download linkedFile]]) {
            [download cancel];
            NSDictionary *userInfo = @{BDSKItemDownloadKey:download};
            [[NSNotificationCenter defaultCenter] postNotificationName:BDSKItemDownloadFinishedNotification object:self userInfo:userInfo];
            [downloads removeObject:download];
        }
    }
    
    [oldFiles setValue:nil forKey:@"delegate"];
    [files removeObjectsAtIndexes:aSet];
    
    [self noteFilesChanged:isFile];
    [self updateDownloadIndexes];
}

- (void)replaceObjectInFilesAtIndex:(NSUInteger)idx withObject:(BDSKLinkedFile *)aFile
{
    BDSKLinkedFile *oldFile = [files objectAtIndex:idx];
    BOOL isFile = [oldFile isFile] || [aFile isFile];
    
    [[[self undoManager] prepareWithInvocationTarget:self] replaceObjectInFilesAtIndex:idx withObject:oldFile];
    
    [self removeFileToBeFiled:oldFile];
    
    for (BDSKItemDownload *download in downloads) {
        if ([download linkedFile] == oldFile) {
            [download cancel];
            NSDictionary *userInfo = @{BDSKItemDownloadKey:download};
            [[NSNotificationCenter defaultCenter] postNotificationName:BDSKItemDownloadFinishedNotification object:self userInfo:userInfo];
            [downloads removeObject:download];
            break;
        }
    }
    
    [oldFile setDelegate:nil];
    [files replaceObjectAtIndex:idx withObject:aFile];
    [aFile setDelegate:self];
    if ([aFile isFile] && [owner fileURL])
        [aFile updateWithPath:nil];
    
    [self noteFilesChanged:isFile];
    [self updateDownloadIndexes];
}

- (void)moveFilesAtIndexes:(NSIndexSet *)fromSet toIndexes:(NSIndexSet *)toSet
{
    if ([toSet isEqualToIndexSet:fromSet])
        return;
    
    [[[self undoManager] prepareWithInvocationTarget:self] moveFilesAtIndexes:toSet toIndexes:fromSet];
    
    NSArray *toMove = [[files objectsAtIndexes:fromSet] copy];
    [self willChange:NSKeyValueChangeRemoval valuesAtIndexes:fromSet forKey:@"files"];
    [files removeObjectsAtIndexes:fromSet];
    [self didChange:NSKeyValueChangeRemoval valuesAtIndexes:fromSet forKey:@"files"];
    [self willChange:NSKeyValueChangeInsertion valuesAtIndexes:toSet forKey:@"files"];
    [files insertObjects:toMove atIndexes:toSet];
    [self didChange:NSKeyValueChangeInsertion valuesAtIndexes:toSet forKey:@"files"];
    
    // no need to update file search index, we keep the same files
    [self noteFilesChanged:NO];
    [self updateDownloadIndexes];
}

- (BOOL)addFileForURL:(NSURL *)aURL autoFile:(BOOL)shouldAutoFile runScriptHook:(BOOL)runScriptHook {
    BDSKLinkedFile *aFile = [BDSKLinkedFile linkedFileWithURL:aURL delegate:self];
    if (aFile == nil)
        return NO;
    NSUInteger idx = [files count];
    if ([aFile isFile]) {
        NSArray *localFiles = [self localFiles];
        if ([localFiles count])
            idx = 1 + [files indexOfObject:[localFiles lastObject]];
    }
    [self insertObject:aFile inFilesAtIndex:idx];
    if (runScriptHook && [[self owner] isDocument])
        [(BibDocument *)[self owner] userAddedURL:aURL forPublication:self];
    if (shouldAutoFile && [aFile isFile])
        [self autoFileLinkedFile:aFile];
    return YES;
}

- (void)addURLString:(NSString *)urlString {
    NSUserDefaults *sud = [NSUserDefaults standardUserDefaults];
    BOOL addLinkedFiles = NO == [sud boolForKey:BDSKUseLocalUrlAndUrlKey];
    if (addLinkedFiles)
        [self insertObject:[BDSKLinkedFile linkedFileWithURLString:urlString] inFilesAtIndex:[files count]];
    if ([NSString isEmptyAsComplexString:[self valueOfField:BDSKUrlString inherit:NO]] && (addLinkedFiles == NO || [sud boolForKey:BDSKAutomaticallyConvertURLFieldsKey] == NO || [sud boolForKey:BDSKRemoveConvertedRemoteURLFieldsKey] == NO))
        [self setField:BDSKUrlString toValue:urlString];
}

- (NSURL *)URLForField:(NSString *)field{
    return ([field isLocalFileField] ? [self localFileURLForField:field] : [self remoteURLForField:field]);
}

- (NSURL *)remoteURLForField:(NSString *)field{
    
    NSURL *remoteURL = [URLs objectForKey:field];
    
    if (remoteURL == nil) {
        
        NSString *value = [self valueOfField:field inherit:NO];
        
        // early return to avoid using an NSRange struct from nil
        if(nil == value)
            return nil;
        
        NSURL *baseURL = nil;
        
        // resolve DOI fields against a base URL if necessary, so they can be opened directly by NSWorkspace
        if([field isEqualToString:BDSKDoiString]) {
            if ([value rangeOfString:@"://"].length == 0){
                NSString *url = [self valueOfField:BDSKUrlString inherit:NO];
                AGRegex *DOIRegex = [AGRegex regexWithPattern:@"^https?://(dx\\.)?doi\\.org/"];
                AGRegexMatch *match = url ? [DOIRegex findInString:url] : nil;
                if (match == nil) {
                    for (BDSKLinkedFile *file in [self files])
                        if ([file isFile] == NO && (match = [DOIRegex findInString:[[file URL] absoluteString]]))
                            break;
                }
                // DOI manual says this is a safe URL to resolve with for the foreseeable future
                baseURL = [NSURL URLWithString:[match groupAtIndex:0] ?: @"https://doi.org/"];
                // remove any text prefix, which is not required for a valid DOI, but may be present; DOI starts with "10"
                // http://www.doi.org/handbook_2000/enumeration.html#2.2
                NSRange range = [value rangeOfString:@"10."];
                if(range.location != NSNotFound)
                    value = [value substringFromIndex:range.location];
                // DOIs can contain % and # characters, which should be escaped in a valid URL
                // @@ URL escape path
                value = [value stringByAddingPercentEscapes];
            }
        } else if([field isEqualToString:BDSKCiteseerUrlString] && [value rangeOfString:@"://"].length == 0){
            // JabRef and CiteSeer use Citeseerurl for CiteSeer links
            // cache this base URL; it's a hidden pref, so you have to quit/relaunch to set it anyway
            baseURL = [NSURL URLWithString:[[NSUserDefaults standardUserDefaults] stringForKey:BDSKCiteseerHostKey]];
        } else if([value hasPrefix:@"\\url{"] && [value hasSuffix:@"}"]){
            // URLs are often enclosed in a \url tex command in bibtex
            value = [value substringWithRange:NSMakeRange(5, [value length] - 6)];
        } else if([value hasPrefix:@"\\href{"]){
            // may also take the form \href{http://arXiv.org/abs/hep-th/0304033}{arXiv:hep-th/0304033}
            NSUInteger loc = [value indexOfRightBracketMatchingLeftBracketAtIndex:5];
            if (NSNotFound != loc)
                value = [value substringWithRange:NSMakeRange(6, loc - 6)];
        }
        
        remoteURL = [[NSURL URLWithStringByNormalizingPercentEscapes:value baseURL:baseURL] absoluteURL];
        
        if (remoteURL)
            [URLs setObject:remoteURL forKey:field];
    }
    
    return remoteURL;
}

- (NSURL *)localFileURLForField:(NSString *)field{
    
    NSURL *localURL = [URLs objectForKey:field];
    
    if (localURL == nil) {
        
        NSString *localURLFieldValue = [self valueOfField:field inherit:NO];
        
        if ([NSString isEmptyString:localURLFieldValue]) return nil;
        
        if([localURLFieldValue hasCaseInsensitivePrefix:@"file://"]){
            // it's already a file: url and we can just build it
            localURL = [NSURL URLWithString:localURLFieldValue];
            if ([localURL isFileReferenceURL])
                localURL = [localURL filePathURL];
            
        }else{
            // the local-url isn't already a file URL, so we'll turn it into one
            
            // check to see if it's a relative path
            if([localURLFieldValue isAbsolutePath] == NO){
                NSString *basePath = [owner basePath] ?: NSHomeDirectory();
                // It's a relative path from the containing document's path
                localURLFieldValue = [basePath stringByAppendingPathComponent:localURLFieldValue];
            }

            localURL = [NSURL fileURLWithPath:[localURLFieldValue stringByStandardizingPath] isDirectory:NO];
        }
        
        
        // resolve aliases in the containing dir, as most NSFileManager methods do not follow them, and NSWorkspace can't open aliases
        // we don't resolve the last path component if it's an alias, as this is used in auto file, which should move the alias rather than the target file
        // if the path to the file does not exist resolvedParentURL is nil, so we return the unresolved path
        NSString *lastPathComponent = [localURL lastPathComponent];
        if ([NSString isEmptyString:lastPathComponent] == NO) {
            NSURL *resolvedParentURL = [[localURL URLByDeletingLastPathComponent] fileURLByStrictlyResolvingAliases];
            if (resolvedParentURL)
                localURL = [resolvedParentURL URLByAppendingPathComponent:lastPathComponent isDirectory:NO];
        }
        
        if (localURL)
            [URLs setObject:localURL forKey:field];
    }
    
    return localURL;
}

// Legacy redirect, deprecated, but could still be called from templates

- (NSURL *)remoteURL{
    if ([[NSUserDefaults standardUserDefaults] boolForKey:BDSKUseLocalUrlAndUrlKey])
        return [self remoteURLForField:BDSKUrlString];
    else
        return [[[self remoteURLs] firstObject] URL];
}

- (NSURL *)localURL{
    if ([[NSUserDefaults standardUserDefaults] boolForKey:BDSKUseLocalUrlAndUrlKey])
        return [self localFileURLForField:BDSKLocalUrlString];
    else
        return [[[self localFiles] firstObject] URL];
}

- (NSString *)localUrlPath{
	return [[self localURL] path];
}

- (NSString *)fieldValueForFileURL:(NSURL *)aURL withFormat:(NSInteger)format basePath:(NSString *)basePath {
    switch (format) {
        case 0:
            return [([aURL isFileReferenceURL] ? [aURL filePathURL] : aURL) absoluteString];
        case 1:
            return [aURL path];
        case 2:
            return [[aURL path] stringByAbbreviatingWithTildeInPath];
        case 3:
        {
            if (basePath == nil)
                basePath = [owner basePath];
            return basePath ? [[aURL path] relativePathFromPath:basePath] : [aURL path];
        }
        default:
            return [aURL path];
    }
}

- (NSString *)fieldValueForFileURL:(NSURL *)aURL withFormat:(NSInteger)format {
    return [self fieldValueForFileURL:aURL withFormat:format basePath:nil];
}

- (void)setField:(NSString *)field toURLValue:(NSURL *)aURL basePath:(NSString *)basePath {
    NSString *value = nil;
    if ([field isLocalFileField])
        value = [self fieldValueForFileURL:aURL withFormat:[[NSUserDefaults standardUserDefaults] integerForKey:BDSKLocalFileOptionKey] basePath:basePath];
    else
        value = [aURL absoluteString];
    [self setField:field toValue:value];
}

- (void)setField:(NSString *)field toURLValue:(NSURL *)aURL {
    [self setField:field toURLValue:aURL basePath:nil];
}

- (BDSKFieldCollection *)URLFields {
    BDSKFieldCollection *collection = [[BDSKFieldCollection alloc] initWithItem:self];
    [collection setType:BDSKURLTypeFieldCollection];
    return collection;
}

#pragma mark File conversion

- (NSInteger)addLinkedFilesForField:(NSString *)field messages:(NSMutableArray *)messages removeField:(BOOL)removeField numberOfRemovedFields:(NSInteger *)numberOfRemovedFields {
    // this function is called for all local & remote URL fields, whether or not they have a value
    NSUInteger numberOfAddedFiles = 0;
    NSURL *urlValue = [self URLForField:field];
    if (urlValue) {
        // see if this file was converted previously to avoid duplication
        NSArray *currentURLs = [self valueForKeyPath:@"files.URL.absoluteString.lowercaseString"];
        NSString *urlString = [urlValue absoluteString];
        BOOL converted = NO;
        for (BDSKLinkedFile *file in files) {
            if ([urlValue isFileURL] == [file isFile] && [[[file URL] absoluteString] isCaseInsensitiveEqual:urlString]) {
                converted = YES;
                break;
            }
        }
        if (converted == NO) {
            BDSKLinkedFile *file = [[BDSKLinkedFile alloc] initWithURL:urlValue delegate:self];
            NSURL *fileURL = [file URL];
            if (fileURL == nil) {
                // @@ this error message is lame
                NSDictionary *message = [[NSDictionary alloc] initWithObjectsAndKeys:urlValue, @"URL", NSLocalizedString(@"File or URL not found", @""), @"error", nil];
                [messages addObject:message];
            } else if ([currentURLs containsObject:fileURL] == NO) {
                // checked again for containment, as fileURL may not be exactly the same as urlValue, e.g. an extra slash at the end for a folder
                [files addObject:file];
                converted = YES;
                numberOfAddedFiles++;
            }
        }
        
        // clear the old URL field if the file was converted (now or previously)
        if (removeField && converted) {
            [self setField:field toValue:nil];
            (*numberOfRemovedFields)++;
        }
    } else {
        NSString *stringValue = [self valueOfField:field inherit:NO];
        if (NO == [NSString isEmptyString:stringValue]) {
            NSDictionary *message = [[NSDictionary alloc] initWithObjectsAndKeys:[NSString stringWithFormat:NSLocalizedString(@"URL \"%@\" is invalid", @""), stringValue], @"error", nil];
            [messages addObject:message];
        }
    }
    return numberOfAddedFiles;
}

- (BOOL)migrateFilesWithRemoveOptions:(BDSKRemoveFieldsOption)removeMask numberOfAddedFiles:(NSInteger *)numberOfAddedFiles numberOfRemovedFields:(NSInteger *)numberOfRemovedFields error:(NSError **)outError
{
    NSInteger addedLocalFiles = 0;
    NSMutableArray *messages = [NSMutableArray new];
    NSUserDefaults *sud = [NSUserDefaults standardUserDefaults];
    BOOL removeField = (removeMask & BDSKRemoveLocalFileFields) != 0;
    NSInteger addedFiles = 0;
    NSInteger removedFields = 0;
    for (NSString *field in [sud stringArrayForKey:BDSKLocalFileFieldsKey]) {
        addedFiles += [self addLinkedFilesForField:field messages:messages removeField:removeField numberOfRemovedFields:&removedFields];
    }
    addedLocalFiles = addedFiles;
    
    removeField = (removeMask & BDSKRemoveRemoteURLFields) != 0;
    for (NSString *field in [sud stringArrayForKey:BDSKRemoteURLFieldsKey]) {
        addedFiles += [self addLinkedFilesForField:field messages:messages removeField:removeField numberOfRemovedFields:&removedFields];
    }
    
    NSUInteger failureCount = [messages count];

    if (failureCount > 0 && outError) {
        NSMutableDictionary *userInfo = [NSMutableDictionary dictionary];
        [userInfo setValue:NSLocalizedString(@"Unable to migrate files completely", @"") forKey:NSLocalizedDescriptionKey];
        [userInfo setValue:messages forKey:@"messages"];
        *outError = [NSError localErrorWithCode:kBDSKFileNotFound userInfo:userInfo];
    }
    
    // Cause the file content search index (if any) to update, since we bypassed the normal insert mechanism where this is typically handled.  The date-modified will only be set if fields are removed, since the applier function calls setField:toValue:.
    // @@ Calling migrateFilesWithRemoveOptions:numberOfAddedFiles:numberOfRemovedFields:error: from -createFiles will also cause date-modified to be set.
    if (addedFiles > 0)
        [self noteFilesChanged:addedLocalFiles > 0];
    
    if (numberOfAddedFiles)
        *numberOfAddedFiles = addedFiles;
    if (numberOfRemovedFields)
        *numberOfRemovedFields = removedFields;
    
    return 0 == failureCount;
}

#pragma mark AutoFile support

- (NSURL *)suggestedURLForLinkedFile:(BDSKLinkedFile *)file
{
    NSString *localFileFormat = [[NSUserDefaults standardUserDefaults] stringForKey:BDSKLocalFileFormatKey];
    NSString *path = [BDSKFormatParser parseFormat:localFileFormat forLinkedFile:file ofItem:self];
    return [NSURL fileURLWithPath:path isDirectory:NO];
}

- (BOOL)canSetURLForLinkedFile:(BDSKLinkedFile *)file
{
    NSArray *requiredFields = [[BDSKTypeManager sharedManager] requiredFieldsForLocalFile];
	
	if (nil == requiredFields || 
        ([NSString isEmptyString:[[NSUserDefaults standardUserDefaults] stringForKey:BDSKPapersFolderPathKey]] && 
		[NSString isEmptyString:[owner basePath]]))
		return NO;
	
	for (NSString *fieldName in requiredFields) {
		if ([fieldName isEqualToString:BDSKCiteKeyString]) {
            if([self hasEmptyOrDefaultCiteKey])
				return NO;
		} else if ([fieldName isEqualToString:BDSKLocalFileString]) {
            if ([file URL] == nil)
                return NO;
		} else if ([fieldName isEqualToString:@"Document Filename"]) {
			if ([NSString isEmptyString:[[owner fileURL] path]])
				return NO;
		} else if ([fieldName hasPrefix:@"Document: "]) {
			if ([NSString isEmptyString:[owner documentInfoForKey:[fieldName substringFromIndex:10]]])
				return NO;
		} else if ([fieldName isEqualToString:BDSKAuthorEditorString]) {
			if ([NSString isEmptyString:[self valueOfField:BDSKAuthorString]] && 
				[NSString isEmptyString:[self valueOfField:BDSKEditorString]])
				return NO;
		} else if ([fieldName isEqualToString:BDSKPubTypeString] == NO) {
			if ([NSString isEmptyString:[self valueOfField:fieldName]]) 
				return NO;
		}
	}
	return YES;
}

- (NSSet *)filesToBeFiled { 
	return filesToBeFiled; 
}

- (void)addFileToBeFiled:(BDSKLinkedFile *)file {
    if (filesToBeFiled == nil)
        filesToBeFiled = [[NSMutableSet alloc] init];
    [filesToBeFiled addObject:file];
    
    [[NSNotificationCenter defaultCenter] postNotificationName:BDSKNeedsToBeFiledChangedNotification object:self];
}

- (void)removeFileToBeFiled:(BDSKLinkedFile *)file {
    [filesToBeFiled removeObject:file];
    
    [[NSNotificationCenter defaultCenter] postNotificationName:BDSKNeedsToBeFiledChangedNotification object:self];
}

- (BOOL)autoFileLinkedFile:(BDSKLinkedFile *)file
{
    // we can't autofile if it's disabled or there is nothing to file
	if ([[NSUserDefaults standardUserDefaults] boolForKey:BDSKFilePapersAutomaticallyKey] == NO || [[NSUserDefaults standardUserDefaults] boolForKey:BDSKUseLocalUrlAndUrlKey] || [file URL] == nil)
		return NO;
	
	if ([self canSetURLForLinkedFile:file]) {
        BDSKASSERT([owner isDocument]);
        if ([owner isDocument]) {
            [[BDSKFiler sharedFiler] autoFileLinkedFiles:@[file]
                                            fromDocument:(BibDocument *)owner
                                                   check:NO
                                              actionName:nil];
            return YES;
		} else {
            [self addFileToBeFiled:file];
        }
	} else {
		[self addFileToBeFiled:file];
	}
	return NO;
}

- (NSURL *)suggestedURLForField:(NSString *)field
{
    NSString *localFileFormat = [[NSUserDefaults standardUserDefaults] stringForKey:BDSKLocalFileFormatKey];
    NSString *path = [BDSKFormatParser parseFormat:localFileFormat forField:field ofItem:self];
    return [NSURL fileURLWithPath:path isDirectory:NO];
}

- (BOOL)canSetURLForField:(NSString *)field
{
    NSArray *requiredFields = [[BDSKTypeManager sharedManager] requiredFieldsForLocalFile];
    
    if (nil == requiredFields ||
        ([NSString isEmptyString:[[NSUserDefaults standardUserDefaults] stringForKey:BDSKPapersFolderPathKey]] &&
         [NSString isEmptyString:[owner basePath]]))
        return NO;
    
    for (NSString *fieldName in requiredFields) {
        if ([fieldName isEqualToString:BDSKCiteKeyString]) {
            if([self hasEmptyOrDefaultCiteKey])
                return NO;
        } else if ([fieldName isEqualToString:BDSKLocalFileString]) {
            if ([self localFileURLForField:field] == nil)
                return NO;
        } else if ([fieldName isEqualToString:@"Document Filename"]) {
            if ([NSString isEmptyString:[[owner fileURL] path]])
                return NO;
        } else if ([fieldName hasPrefix:@"Document: "]) {
            if ([NSString isEmptyString:[owner documentInfoForKey:[fieldName substringFromIndex:10]]])
                return NO;
        } else if ([fieldName isEqualToString:BDSKAuthorEditorString]) {
            if ([NSString isEmptyString:[self valueOfField:BDSKAuthorString]] &&
                [NSString isEmptyString:[self valueOfField:BDSKEditorString]])
                return NO;
        } else if ([fieldName isEqualToString:BDSKPubTypeString] == NO) {
            if ([NSString isEmptyString:[self valueOfField:fieldName]])
                return NO;
        }
    }
    return YES;
}

- (BOOL)localUrlNeedsToBeFiled {
    return biFlags.localUrlNeedsToBeFiled;
}

- (void)setLocalUrlNeedsToBeFiled:(BOOL)flag {
    if (flag != biFlags.localUrlNeedsToBeFiled) {
        biFlags.localUrlNeedsToBeFiled = flag;
        [[NSNotificationCenter defaultCenter] postNotificationName:BDSKNeedsToBeFiledChangedNotification object:self];
    }
}

- (BOOL)autoFileLocalUrl {
    // we can't autofile if it's disabled or there is nothing to file
    if ([[NSUserDefaults standardUserDefaults] boolForKey:BDSKFilePapersAutomaticallyKey] == NO || [[NSUserDefaults standardUserDefaults] boolForKey:BDSKUseLocalUrlAndUrlKey] == NO || [self localFileURLForField:BDSKLocalUrlString] == nil)
        return NO;
    
    if ([self canSetURLForField:BDSKLocalUrlString]) {
        if ([owner isDocument]) {
            [[BDSKFiler sharedFiler] autoFileItems:@[self] forField:BDSKLocalUrlString fromDocument:(BibDocument *)owner check:NO actionName:nil];
            return YES;
        } else {
            [self setLocalUrlNeedsToBeFiled:YES];
        }
    } else {
        [self setLocalUrlNeedsToBeFiled:YES];
    }
    return NO;
}

#pragma mark Download

- (void)itemDownloadDidStart:(BDSKItemDownload *)download {
    NSDictionary *userInfo = @{BDSKItemDownloadKey:download};
    NSString *name = BDSKItemDownloadUpdatedNotification;
    if (([download options] & BDSKDownloadCheckType)) {
        NSSet *types = [NSSet setWithArray:[[NSUserDefaults standardUserDefaults] stringArrayForKey:BDSKURLTypesToDownloadKey]];
        NSString *MIMEType = [[download response] MIMEType];
        if (MIMEType) {
            CFStringRef theUTI = UTTypeCreatePreferredIdentifierForTag((__bridge CFStringRef)MIMEType, kUTTagClassMIMEType, NULL);
            if (theUTI) {
                NSSet *extensions = [NSSet setWithArray:[CFBridgingRelease(UTTypeCopyAllTagsWithClass(theUTI, kUTTagClassFilenameExtension)) valueForKey:@"lowercaseString"]];
                CFRelease(theUTI);
                if ([extensions count] && [types intersectsSet:extensions] == NO) {
                    [download cancel];
                    [downloads removeObject:download];
                    name = BDSKItemDownloadFinishedNotification;
                }
            }
        }
    }
    [[NSNotificationCenter defaultCenter] postNotificationName:name object:self userInfo:userInfo];
}

- (void)itemDownloadDidUpdate:(BDSKItemDownload *)download {
    NSDictionary *userInfo = @{BDSKItemDownloadKey:download};
    [[NSNotificationCenter defaultCenter] postNotificationName:BDSKItemDownloadUpdatedNotification object:self userInfo:userInfo];
}

- (void)itemDownloadDidFinish:(BDSKItemDownload *)download {
    NSUInteger idx = [download index];
    BOOL replace = 0 != ([download options] & BDSKDownloadReplace);
    NSURL *fileURL = [download fileURL];
    NSDictionary *userInfo = @{BDSKItemDownloadKey:download};
    // download is retained by userInfo
    [downloads removeObject:download];
    [[NSNotificationCenter defaultCenter] postNotificationName:BDSKItemDownloadFinishedNotification object:self userInfo:userInfo];
    if (fileURL) {
        NSArray *whereFroms = @[[[download URL] absoluteString]];
        [[SKNExtendedAttributeManager sharedNoSplitManager] setExtendedAttributeNamed:@"com.apple.metadata:kMDItemWhereFroms" toPropertyListValue:whereFroms atPath:[fileURL path] options:SKNXattrNoCompress error:NULL];
        BOOL useLocalUrl = [[NSUserDefaults standardUserDefaults] boolForKey:BDSKUseLocalUrlAndUrlKey];
        BOOL autoFile = [[NSUserDefaults standardUserDefaults] boolForKey:BDSKFilePapersAutomaticallyKey];
        if (idx != NSNotFound) {
            BDSKLinkedFile *file = [[BDSKLinkedFile alloc] initWithURL:fileURL delegate:self];
            if (file) {
                NSUInteger realIdx = [files indexOfObject:[download linkedFile]];
                if (replace && realIdx != NSNotFound)
                    [self replaceObjectInFilesAtIndex:realIdx withObject:file];
                else
                    [self insertObject:file inFilesAtIndex:realIdx == NSNotFound ? idx : realIdx];
                if ([owner isDocument]) {
                    if (replace && realIdx != NSNotFound)
                        [(BibDocument *)[self owner] userRemovedURL:[download URL] forPublication:self];
                    [(BibDocument *)[self owner] userAddedURL:fileURL forPublication:self];
                }
                if (useLocalUrl == NO &&autoFile)
                    [self autoFileLinkedFile:file];
            }
        } else {
            NSString *oldValue = [self valueOfField:BDSKLocalUrlString inherit:NO] ?: @"";
            [self setField:BDSKLocalUrlString toURLValue:fileURL];
            if ([owner isDocument])
                [(BibDocument *)[self owner] userChangedField:BDSKLocalUrlString ofPublication:self from:oldValue to:[self valueOfField:BDSKLocalUrlString inherit:NO]];
            if (useLocalUrl && autoFile)
                [self autoFileLocalUrl];
        }
    }
}

- (NSWindow *)itemDownloadWindowForSheet:(BDSKItemDownload *)download {
    return [[self owner] windowForSheetForObject:self];
}

- (void)downloadURLForField:(NSString *)field options:(BDSKDownloadOption)options {
    NSURL *url = [self remoteURLForField:field];
    if (url && [[downloads valueForKey:@"URL"] containsObject:url] == NO) {
        BDSKItemDownload *download = [[BDSKItemDownload alloc] initWithURL:url options:options];
        if (downloads == nil)
            downloads = [[NSMutableArray alloc] init];
        [downloads addObject:download];
        [download start];
    }
}

- (void)downloadLinkedFile:(BDSKLinkedFile *)linkedFile options:(BDSKDownloadOption)options {
    NSUInteger idx = [files indexOfObject:linkedFile];
    if ([linkedFile isFile] == NO && idx != NSNotFound && [[downloads valueForKey:@"URL"] containsObject:[linkedFile URL]] == NO) {
        BDSKItemDownload *download = [[BDSKItemDownload alloc] initWithLinkedFile:linkedFile atIndex:idx options:options];
        if (downloads == nil)
            downloads = [[NSMutableArray alloc] init];
        [downloads addObject:download];
        [download setDelegate:self];
        [download start];
    }
}

- (BOOL)canDownloadLinkedFile:(BDSKLinkedFile *)linkedFile {
    if ([linkedFile isFile] || [[self owner] isDocument] == NO)
        return NO;
    if ([[downloads valueForKey:@"URL"] containsObject:[linkedFile URL]])
        return NO;
    return YES;
}

- (BOOL)canDownloadURLForField:(NSString *)field {
    if ([[self owner] isDocument] == NO || [field isRemoteURLField] == NO)
        return NO;
    NSURL *url = [self remoteURLForField:field];
    if (url == nil || [[downloads valueForKey:@"URL"] containsObject:url])
        return NO;
    return YES;
}

#pragma mark -
#pragma mark Groups

- (NSArray *)groupArrayForField:(NSString *)field{
    NSString *value = [[self stringValueOfField:field] expandedString];
    if([NSString isEmptyString:value]){
        return @[];
    }else if([field isSingleValuedGroupField]){
        // titles and journals should be added as a whole
        return @[value];
    }else if([field isPersonField]){
        return [[self peopleArrayForField:field] valueForKey:@"originalName"];
    }else{
        NSCharacterSet *acSet = [[BDSKTypeManager sharedManager] separatorCharacterSetForField:field];
        if([value rangeOfCharacterFromSet:acSet].length)
            return [value componentsSeparatedByCharactersInSet:acSet trimWhitespace:YES];
        else
            return [value componentsSeparatedByAnd];
    }
}

- (NSHashTable *)groupsForField:(NSString *)field{
    if ([field isEqualToString:BDSKColorLabelString])
        field = BDSKColorString;
    
	// first see if we had it cached
	NSHashTable *hashTable = [groups objectForKey:field];
    if (hashTable == nil) {
        // otherwise build it if we have a value
        hashTable = [[NSHashTable alloc] initWithPointerFunctions:[NSPointerFunctions equivalencePointerFunctions] capacity:0];
        NSArray *objects = [field isPersonField] ? [self peopleArrayForField:field] : [self groupArrayForField:field];
        
        for (id object in objects)
            [hashTable addObject:object];
        
        [groups setObject:hashTable forKey:field];
    }
    
    return hashTable;
}

- (BDSKFieldAction)addToGroup:(BDSKCategoryGroup *)group handleInherited:(BDSKFieldAction)operation{
	BDSKASSERT([owner isDocument]);
    
    // don't add it twice; this is typed as id because it may be a BibAuthor or NSString, so be careful
	id groupName = [group name];
	NSString *field = [group key];
    if ([field isEqualToString:BDSKColorLabelString])
        field = BDSKColorString;
	BDSKASSERT(field != nil);
    if(([group isEmpty] ? [[self groupsForField:field] count] == 0 : [[self groupsForField:field] containsObject:groupName]))
        return BDSKFieldActionUnchange;
	
	// otherwise build it if we have a value
    NSString *oldString = [self stringValueOfField:field];
    BOOL isInherited = [oldString isInherited];
    oldString = [oldString expandedString];
	
    if(isInherited && (operation ==  BDSKFieldActionAsk || operation == BDSKFieldActionIgnore)){
        return operation;
	}
    
    if([field isSingleValuedGroupField] || [NSString isEmptyString:oldString] || [group isEmpty])
        operation = BDSKFieldActionSet;
    else if(isInherited == NO)
        operation = BDSKFieldActionAppend;
	
	// at this point operation is either Set or Append
	
    // groupName may be an author object, so convert it to a string
    // if the groupName is an empty object (author or string), use the empty string as description since stringValue would be "Empty field"
    NSString *groupDescription = [[group name] isKindOfClass:[BibAuthor class]] ? [[group name] originalName] : [group name];
	NSMutableString *string = [[NSMutableString alloc] initWithCapacity:[groupDescription length] + [oldString length] + 1];

    // we set the type and journal field, add to other fields if needed
	if(operation == BDSKFieldActionAppend){
        [string appendString:oldString];
        
		// Use default separator string, unless this is an author/editor field
        if([field isPersonField])
            [string appendString:@" and "];
        else if ([field isCitationField])
            [string appendString:@", "];
        else
            [string appendString:[[NSUserDefaults standardUserDefaults] stringForKey:BDSKDefaultGroupFieldSeparatorKey]];
    }
    
    [string appendString:groupDescription];
    [self setField:field toStringValue:string];
	
	return operation;
}

- (BDSKFieldAction)removeFromGroup:(BDSKCategoryGroup *)group handleInherited:(BDSKFieldAction)operation{
	BDSKASSERT([owner isDocument]);
	id groupName = [group name];
	NSString *field = [group key];
    if ([field isEqualToString:BDSKColorLabelString])
        field = BDSKColorString;
	BDSKASSERT(field != nil && [field isEqualToString:BDSKPubTypeString] == NO);
	NSHashTable *groupNames = [self groupsForField:field];
    if([groupNames containsObject:groupName] == NO)
        return BDSKFieldActionUnchange;
	
	// otherwise build it if we have a value
    NSString *oldString = [self stringValueOfField:field];
    BOOL isInherited = [oldString isInherited];
    oldString = [oldString expandedString];
    
    if(isInherited && (operation == BDSKFieldActionAsk || operation == BDSKFieldActionIgnore)){
        return operation;
	}
	
	if([field isSingleValuedGroupField] || [NSString isEmptyString:oldString] || [groupNames count] < 2)
		operation = BDSKFieldActionSet;
	else
		operation = BDSKFieldActionAppend; // Append really means Remove here
	
	// at this point operation is either Set or Append
	
	NSUserDefaults*sud = [NSUserDefaults standardUserDefaults];
	// first handle some special cases where we can simply set the value
	if ([[sud stringArrayForKey:BDSKBooleanFieldsKey] containsObject:field]) {
		// we flip the boolean, effectively removing it from the group
		[self setField:field toBoolValue:![groupName booleanValue]];
		return BDSKFieldActionSet;
	} else if ([[sud stringArrayForKey:BDSKRatingFieldsKey] containsObject:field]) {
		// this operation doesn't really make sense for ratings, but we need to do something
		[self setField:field toRatingValue:([groupName integerValue] == 0) ? 1 : 0];
		return BDSKFieldActionSet;
	} else if ([[sud stringArrayForKey:BDSKTriStateFieldsKey] containsObject:field]) {
		// this operation also doesn't make much sense for tri-state fields
        // so we do something that seems OK:
        NSControlStateValue newVal = NSControlStateValueOff;
        NSControlStateValue oldVal = [groupName triStateValue];
        switch(oldVal){
            case NSControlStateValueOff:
                newVal = NSControlStateValueOn;
                break;
            case NSControlStateValueOn:
            case NSControlStateValueMixed:
                newVal = NSControlStateValueOff;
        }
		[self setField:field toTriStateValue:newVal];
		return BDSKFieldActionSet;
	} else if (operation == BDSKFieldActionSet) {
		// we should have a single value to remove, so we can simply clear the field
		[self setField:field toStringValue:@""];
		return BDSKFieldActionSet;
	}
	
	// handle authors separately
    if ([field isPersonField]) {
		BDSKASSERT([groupName isKindOfClass:[BibAuthor class]]);
		NSMutableString *string = [[NSMutableString alloc] initWithCapacity:[oldString length] - [[groupName lastName] length] - 5];
		BOOL first = YES;
		for (BibAuthor *auth in [self peopleArrayForField:field]) {
			if ([auth isEquivalent:groupName] == NO) {
				if(first) 
                    first = NO;
				else 
                    [string appendString:@" and "];
				[string appendString:[auth originalName]];
			}
		}
		[self setField:field toValue:string];
		return operation;
    }
	
	// otherwise we have a multivalued string, we should parse to get the order and delimiters right
    NSCharacterSet *delimiterCharSet = [[BDSKTypeManager sharedManager] separatorCharacterSetForField:field];
    NSCharacterSet *nonDelimiterCharSet = [delimiterCharSet invertedSet];
    NSCharacterSet *nonWhitespaceCharSet = [NSCharacterSet nonWhitespaceCharacterSet];
    NSCharacterSet *whitespaceAndNewlineCharacterSet = [NSCharacterSet whitespaceAndNewlineCharacterSet];
	
	BOOL useDelimiters = NO;
	if ([oldString rangeOfCharacterFromSet:delimiterCharSet].length)
		useDelimiters = YES;
    
	NSScanner *scanner = [[NSScanner alloc] initWithString:oldString];
	NSString *token;
	NSMutableString *string = [[NSMutableString alloc] initWithCapacity:[oldString length] - [(NSString *)groupName length] - 1];
	BOOL addedToken = NO;
	NSString *lastDelimiter = @"";
	NSInteger startLocation, endLocation;
    BOOL foundToken;
	
    [scanner setCharactersToBeSkipped:nil];
    
    [scanner scanUpToCharactersFromSet:nonWhitespaceCharSet intoString:NULL];

	do {
		addedToken = NO;
		if(useDelimiters)
			foundToken = [scanner scanUpToCharactersFromSet:delimiterCharSet intoString:&token];
		else
			foundToken = [scanner scanUpToString:@" and " intoString:&token];
		if(foundToken){
			token = [token stringByTrimmingCharactersInSet:whitespaceAndNewlineCharacterSet];
			if([NSString isEmptyString:token] == NO && [token isCaseInsensitiveEqual:groupName] == NO){
				[string appendString:lastDelimiter];
				[string appendString:token];
				addedToken = YES;
			}
		}
		// skip the delimiter or " and ", and any whitespace following it
		startLocation = [scanner scanLocation];
		if(useDelimiters)
            [scanner scanUpToCharactersFromSet:nonDelimiterCharSet intoString:NULL];
		else if([scanner isAtEnd] == NO)
			[scanner setScanLocation:[scanner scanLocation] + 5];
        [scanner scanUpToCharactersFromSet:nonWhitespaceCharSet intoString:NULL];
		endLocation = [scanner scanLocation];
		if(addedToken)
			lastDelimiter = [oldString substringWithRange:NSMakeRange(startLocation, endLocation - startLocation)];
		
	} while([scanner isAtEnd] == NO);
	
	[self setField:field toValue:string];
    
	return operation;
}

- (BDSKFieldAction)moveToGroup:(BDSKCategoryGroup *)group fromGroupNamed:(id)groupName handleInherited:(BDSKFieldAction)operation{
	BDSKASSERT([owner isDocument]);
    id newGroupName = [group name];
	NSString *field = [group key];
	BDSKASSERT(field != nil);
    if ([field isEqualToString:BDSKColorLabelString])
        field = BDSKColorString;
	NSHashTable *groupNames = [self groupsForField:field];
    if([groupNames containsObject:groupName] == NO)
        return BDSKFieldActionUnchange;
	
	// otherwise build it if we have a value
    NSString *oldString = [self stringValueOfField:field];
    BOOL isInherited = [oldString isInherited];
    oldString = [oldString expandedString];
    
    if(isInherited && (operation == BDSKFieldActionAsk || operation == BDSKFieldActionIgnore)){
        return operation;
	}
	
	if([field isSingleValuedGroupField] || [NSString isEmptyString:oldString] || [groupNames count] < 2)
		operation = BDSKFieldActionSet;
	else
		operation = BDSKFieldActionAppend; // Append really means Replace here
	
	// at this point operation is either Set or Append
	
	NSUserDefaults*sud = [NSUserDefaults standardUserDefaults];
	// first handle some special cases where we can simply set the value
	if ([[sud stringArrayForKey:BDSKBooleanFieldsKey] containsObject:field]) {
		// we flip the boolean, effectively removing it from the group
		[self setField:field toBoolValue:[newGroupName booleanValue]];
		return BDSKFieldActionSet;
	} else if ([[sud stringArrayForKey:BDSKRatingFieldsKey] containsObject:field]) {
		// this operation doesn't really make sense for ratings, but we need to do something
		[self setField:field toRatingValue:[newGroupName integerValue]];
		return BDSKFieldActionSet;
	} else if (operation == BDSKFieldActionSet) {
		// we should have a single value to remove, so we can simply clear the field
        if ([field isPersonField])
            [self setField:field toStringValue:[newGroupName originalName]];
        else
            [self setField:field toStringValue:newGroupName];
		return BDSKFieldActionSet;
	}
	
	// handle authors separately
    if([field isPersonField]){
		BDSKASSERT([groupName isKindOfClass:[BibAuthor class]] && [newGroupName isKindOfClass:[BibAuthor class]]);
        NSMutableArray *authors = [[NSMutableArray alloc] init];
        for (BibAuthor *auth in [self peopleArrayForField:field]) {
            if ([auth isEquivalent:groupName] == NO)
                [authors addObject:auth];
            else if ([NSString isEmptyString:[groupName originalName]] == NO)
                [authors addObject:newGroupName];
        }
        [self setField:field toValue:[[authors valueForKey:@"originalName"] componentsJoinedByString:@" and "]];
		return operation;
    }
	
	// otherwise we have a multivalued string, we should parse to get the order and delimiters right
    NSCharacterSet *delimiterCharSet = [[BDSKTypeManager sharedManager] separatorCharacterSetForField:field];
    NSCharacterSet *nonDelimiterCharSet = [delimiterCharSet invertedSet];
    NSCharacterSet *nonWhitespaceCharSet = [NSCharacterSet nonWhitespaceCharacterSet];
    NSCharacterSet *whitespaceAndNewlineCharacterSet = [NSCharacterSet whitespaceAndNewlineCharacterSet];

	BOOL useDelimiters = NO;
	if([oldString rangeOfCharacterFromSet:delimiterCharSet].length)
		useDelimiters = YES;
	
	NSScanner *scanner = [[NSScanner alloc] initWithString:oldString];
	NSString *token;
	NSMutableString *string = [[NSMutableString alloc] initWithCapacity:[oldString length] - [(NSString *)groupName length] - 1];
	BOOL addedToken = NO;
	NSString *lastDelimiter = @"";
	NSInteger startLocation, endLocation;
    BOOL foundToken;
	
    [scanner setCharactersToBeSkipped:nil];
	
    [scanner scanUpToCharactersFromSet:nonWhitespaceCharSet intoString:NULL];

	do {
		addedToken = NO;
		if(useDelimiters)
			foundToken = [scanner scanUpToCharactersFromSet:delimiterCharSet intoString:&token];
		else
			foundToken = [scanner scanUpToString:@" and " intoString:&token];
		if(foundToken){
			token = [token stringByTrimmingCharactersInSet:whitespaceAndNewlineCharacterSet];
			if([NSString isEmptyString:token] == NO){
                if([token isCaseInsensitiveEqual:groupName] == NO) {
                    [string appendString:lastDelimiter];
                    [string appendString:token];
                    addedToken = YES;
                } else if ([NSString isEmptyString:newGroupName] == NO) {
                    [string appendString:lastDelimiter];
                    [string appendString:newGroupName];
                    addedToken = YES;
                }
			}
		}
		// skip the delimiter or " and ", and any whitespace following it
		startLocation = [scanner scanLocation];
		if(useDelimiters)
            [scanner scanUpToCharactersFromSet:nonDelimiterCharSet intoString:NULL];
		else if([scanner isAtEnd] == NO)
			[scanner setScanLocation:[scanner scanLocation] + 5];
        [scanner scanUpToCharactersFromSet:nonWhitespaceCharSet intoString:NULL];
		endLocation = [scanner scanLocation];
		if(addedToken)
			lastDelimiter = [oldString substringWithRange:NSMakeRange(startLocation, endLocation - startLocation)];
		
	} while([scanner isAtEnd] == NO);
	
	[self setField:field toValue:string];
    
	return operation;
}

- (void)resetGroups{
	[groups removeAllObjects];
}

- (NSURL *)bdskURL {
    return [NSURL URLWithString:[NSString stringWithFormat:@"%@://%@", BDSKBibItemURLScheme, [[self citeKey] stringByAddingPercentEscapesForPath]]];
}

- (BOOL)isImported {
    return biFlags.imported;
}

- (void)setImported:(BOOL)newImported {
    biFlags.imported = newImported;
}

@end

#pragma mark -

@implementation BibItem (BDSKAttachmentItem)

+ (BibItem *)itemWithPDFMetadataFromURL:(NSURL *)fileURL
{
    NSParameterAssert(fileURL != nil);

    BibItem *item = nil;
    NSDictionary *metadata = nil;
    PDFDocument *document = nil;
    
    if ((fileURL = [fileURL fileURLByStrictlyResolvingAliases])) {
        if ((document = [[PDFDocument alloc] initWithURL:fileURL])) {
            metadata = [document documentAttributes];
            if ([metadata count]){
                item = [[self alloc] init];
                
                NSString *value = nil;
                
                // setting to nil can remove some fields (e.g. keywords), so check first
                value = [metadata valueForKey:PDFDocumentAuthorAttribute];
                if(value)
                    [item setField:BDSKAuthorString toValue:value];
                
                value = [metadata valueForKey:PDFDocumentTitleAttribute];
                if(value)
                    [item setField:BDSKTitleString toValue:value];
                
                // @@ this seems to be set by the filesystem, not as metadata?
                value = [[metadata valueForKey:PDFDocumentCreationDateAttribute] shortDateDescription];
                if(value)
                    [item setField:BDSKDateString toValue:value];
                
                value = [[metadata valueForKey:PDFDocumentKeywordsAttribute] componentsJoinedByString:[[NSUserDefaults standardUserDefaults] stringForKey:BDSKDefaultGroupFieldSeparatorKey]];
                if(value)
                    [item setField:BDSKKeywordsString toValue:value];
            }
        }
    }
    return item;
}

static inline NSArray *extractAllDOIsFromString(NSString *string) {
    NSMutableArray *dois = [NSMutableArray array];
    // here is another exampled of a doi regex = 10\.[0-9]+\/[a-z0-9\.\-\+\/\(\)]+;
    AGRegex *doiRegex = [AGRegex regexWithPattern:@"doi[:\\s/]{1,2}(10\\.[0-9]{4,}(?:\\.[0-9]+)*)[\\s/]{1,3}(\\S+)"
                                          options:AGRegexMultiline|AGRegexCaseInsensitive];
    for (AGRegexMatch *match in [doiRegex findEnumeratorInString:string]) {
        if ([match groupAtIndex:1] != nil && [match groupAtIndex:2] != nil)
            [dois addObject:[NSString stringWithFormat:@"%@/%@", [match groupAtIndex:1], [match groupAtIndex:2]]];
    }
    return dois;
}

static inline NSString *stringByExtractingPIIFromString(NSString *string) {
    // nb this method will NOT attempt to 'denormalise' normalised PIIs
    
    NSString *pii=nil;
    // next Elsevier PII
    // Some useful info at: http://www.weizmann.ac.il/home/comartin/doi.html
    // It has the form Sxxxx-xxxx(yy)zzzzz-c,
    // where xxxx-xxxx is the 8-digit ISSN (International Systematic Serial Number) of the journal,
    // yy are the last two digits of the year,
    // zzzzz is an article number within that year of the journal,
    // and c is a checksum digit
    // sometimes it is also normalised by removing all non alpha characters
    // (and this is how it is stored in PubMed)
    
    //S0092867402007006 or S0092-8674(02)00700-6
    // NB occasionally the checksum is X and once I have seen: 0092-8674(93)90422-M
    // ie terminal M and missing S
    // Unfortunately Elsevier switched from submitting the standard form to PubMed
    // to the normalised form.
    
    // I have relaxed the regex to allow a missing S in the full form BUT not the normalised form
    
    AGRegex *PIIRegex = [AGRegex regexWithPattern:@"S{0,1}[0-9]{4}-[0-9]{3}[0-9X][(][0-9]{2}[)][0-9]{5}-[0-9MX]"
                                          options:AGRegexMultiline|AGRegexCaseInsensitive];
    AGRegexMatch *match = [PIIRegex findInString:string];
    if([match groupAtIndex:0]!=nil)
        pii = [NSString stringWithString:[match groupAtIndex:0]];
    if(pii==nil){
        // try normalised form
        AGRegex *PIIRegex2 = [AGRegex regexWithPattern:@"S[0-9]{7}[0-9X][0-9]{7}[0-9MX]"
                                               options:AGRegexCaseInsensitive];
        match = [PIIRegex2 findInString:string];
        if([match groupAtIndex:0]!=nil)
            pii = [NSString stringWithString:[match groupAtIndex:0]];
    }
    return pii;
}

static inline NSString *stringByExtractingNPGRJFromString(NSString *string) {
    // kMDItemTitle = "npgrj_nmeth_1241 821..827"
    // kMDItemTitle = "NPGRJ_NMETH_989 73..79"
    if ([string length] <= 6 || [string hasCaseInsensitivePrefix:@"npgrj_"] == NO)
        return nil;
    NSUInteger end = [string rangeOfString:@" "].location;
    if (end == NSNotFound)
        end = [string length];
    return [string substringWithRange:NSMakeRange(6, end - 6)];
}

+ (BibItem *)itemFromAnyBibliographicIDsInString:(NSString *)string owner:(id<BDSKOwner>)anOwner;
{
    BibItem *bi = nil;
    NSString *bibID;
    NSString *pubmedSearch = nil;
    
    // first try Elsevier PII
    if ((bibID = stringByExtractingPIIFromString(string))) {
        // nb we need to search for both forms and the standard one must be quoted
        pubmedSearch = [NSString stringWithFormat:@"\"%@\" [AID] OR %@ [AID]", bibID, [bibID stringByDeletingCharactersInSet:[NSCharacterSet characterSetWithCharactersInString:@"()-"]]];
        
    } else if ((bibID = [extractAllDOIsFromString(string) firstObject])) {
        // next try DOI
        bi = [[BDSKDOIParser itemsFromString:bibID owner:anOwner error:NULL] firstObject];
        if (bi == nil)
            pubmedSearch = [NSString stringWithFormat:@"%@ [AID]", bibID];
    } else if ((bibID = stringByExtractingNPGRJFromString(string))) {
        // next try looking for any nature publishing group form
        pubmedSearch = [NSString stringWithFormat:@"%@ [AID] OR %@ [AID]", bibID, [bibID stringByRemovingString:@"_"]];
    }
    if (pubmedSearch)
        bi = [[BDSKEntrezGroupServer itemsForSearchTerm:pubmedSearch usingDatabase:@"pubmed" allowMultiple:NO] firstObject];
    
    return bi;
}

+ (BibItem *)itemByParsingPDFAtURL:(NSURL *)pdfURL owner:(id<BDSKOwner>)anOwner;
{
    BibItem *bi=nil;
    NSString *name = [[pdfURL lastPathComponent] stringByDeletingPathExtension];
    
    // see if we can find any bibliographic info in the filename
    bi = [self itemFromAnyBibliographicIDsInString:name owner:anOwner];
    
    if (bi == nil) {
        PDFDocument *pdfDoc = [[PDFDocument alloc] initWithURL:pdfURL];
        if (pdfDoc) {
            // See if we can find any bibliographic info in the pdf title attribute
            if ((name = [[pdfDoc documentAttributes] valueForKey:PDFDocumentTitleAttribute]))
                bi = [self itemFromAnyBibliographicIDsInString:name owner:anOwner];
            
            if (bi == nil) {
                // ... else directly parse text of first two pages for doi
                NSUInteger i;
                for (i = 0; bi == nil && i < MIN(2, [pdfDoc pageCount]); i++) {
                    
                    NSString *pageText = [[pdfDoc pageAtIndex:i] string];
                    // If we've got nothing to parse, try the next page
                    if ([pageText length]>4) {
                        // Clean up any high unicode characters which can flummox the regex
                        NSArray *dois = extractAllDOIsFromString([pageText stringByRemovingAliens]);
                        if ([dois count]) {
                            NSMutableString *pubmedSearch = [NSMutableString string];
                            for (NSString *doi in dois) {
                                bi = [[BDSKDOIParser itemsFromString:doi owner:anOwner error:NULL] firstObject];
                                if (bi) break;
                                if ([pubmedSearch length])
                                    [pubmedSearch appendString:@" OR "];
                                [pubmedSearch appendFormat:@"\"%@\" [AID]", doi];
                            }
                            if (bi == nil)
                                bi = [[BDSKEntrezGroupServer itemsForSearchTerm:pubmedSearch usingDatabase:@"pubmed" allowMultiple:NO] firstObject];
                        }
                    }
                }
            }
        }
    }
    
    return bi;
}

+ (BibItem *)itemWithFileURL:(NSURL *)fileURL owner:(id<BDSKOwner>)anOwner {
    NSError *error = nil;
    BibItem *newBI = nil;
    
    fileURL = [fileURL URLByStandardizingPath];
    
    // most reliable metadata should be our private EA
    if([[NSUserDefaults standardUserDefaults] boolForKey:BDSKReadExtendedAttributesKey]){
        NSData *btData = [[SKNExtendedAttributeManager sharedNoSplitManager] extendedAttributeNamed:BDSK_BUNDLE_IDENTIFIER @".bibtexstring" atPath:[fileURL path] traverseLink:NO error:&error];
        if(btData){
            NSString *btString = [[NSString alloc] initWithData:btData encoding:NSUTF8StringEncoding];
            NSArray *items = [BDSKBibTeXParser itemsFromString:btString owner:anOwner error:&error];
            newBI = error ? nil : [items firstObject];
        }
    }
    
    // GJ try parsing pdf to extract info that is then used to get a PubMed record
    if(newBI == nil && [[[NSWorkspace sharedWorkspace] typeOfFile:[[[fileURL URLByStandardizingPath] URLByResolvingSymlinksInPath] path] error:NULL] isEqualToUTI:NSPasteboardTypePDF]){
        if([[NSUserDefaults standardUserDefaults] boolForKey:BDSKShouldParsePDFToGeneratePubMedSearchTermKey])
            newBI = [self itemByParsingPDFAtURL:fileURL owner:anOwner];			
        // fall back on the least reliable metadata source (hidden pref)
        if(newBI == nil && [[NSUserDefaults standardUserDefaults] boolForKey:BDSKShouldUsePDFMetadataKey])
            newBI = [self itemWithPDFMetadataFromURL:fileURL];
    }
    
    if(newBI == nil)
        newBI = [[self alloc] init];
    
    if ([[NSUserDefaults standardUserDefaults] boolForKey:BDSKUseLocalUrlAndUrlKey])
        [newBI setField:BDSKLocalUrlString toURLValue:fileURL basePath:[anOwner basePath]];
    else
        [newBI addFileForURL:fileURL autoFile:NO runScriptHook:NO];
	
	return newBI;
}

+ (BibItem *)itemWithURL:(NSURL *)aURL title:(NSString *)aTitle owner:(id<BDSKOwner>)anOwner {
    BibItem *item = nil;
    
    // first try to see if this a DOI URL
    NSString *host = [[aURL host] lowercaseString];
    if ([host isEqualToString:@"dx.doi.org"] || [host isEqualToString:@"doi.org"]) {
        item = [[BDSKDOIParser itemsFromString:[aURL absoluteString] owner:anOwner error:NULL] firstObject];
        if ([[NSUserDefaults standardUserDefaults] boolForKey:BDSKUseLocalUrlAndUrlKey])
            [item setField:BDSKLocalUrlString toURLValue:aURL basePath:[anOwner basePath]];
        else
            [item addFileForURL:aURL autoFile:NO runScriptHook:NO];
        if (aTitle && [NSString isEmptyString:[item valueOfField:BDSKTitleString]])
            [item setField:BDSKTitleString toValue:aTitle];
    }
    
    // by default create a webpage item
    if (item == nil) {
        NSMutableDictionary *pubFields = [NSMutableDictionary dictionaryWithObjectsAndKeys:[[NSDate date] dateDescription], @"Lastchecked", [aURL absoluteString], BDSKUrlString, aTitle, BDSKTitleString, nil];
        NSArray *files = nil;
        if ([[NSUserDefaults standardUserDefaults] boolForKey:BDSKUseLocalUrlAndUrlKey] == NO)
            files = @[[BDSKLinkedFile linkedFileWithURL:aURL delegate:nil]];
        item = [[self alloc] initWithType:@"webpage" citeKey:nil pubFields:pubFields files:files fromFile:NO];
    }
    
    return item;
}

+ (BibItem *)itemFromPasteboard:(NSPasteboard *)pboard owner:(id<BDSKOwner>)anOwner {
    NSArray *pubs = nil;
    
    if ([pboard availableTypeFromArray:@[BDSKPasteboardTypePublications]]) {
        // we can't just unarchive, as this gives complex strings with the wrong macroResolver
        pubs = [BibItem publicationsFromPasteboard:pboard macroResolver:[anOwner macroResolver]];
    } else {
        NSArray *strings = [pboard readObjectsForClasses:@[[NSString class]] options:@{}];
        if ([strings count] > 0) {
            NSString *pbString = [strings objectAtIndex:0];
            NSError *error = nil;
            // this returns nil when there was a parser error and the user didn't decide to proceed anyway
            pubs = [BDSKStringParser itemsFromString:pbString ofType:[pbString contentStringType] owner:anOwner error:&error];
            // we ignore warnings for parsing with temporary keys, but we want to ignore the cite key in that case
            if ([error isLocalErrorWithCode:kBDSKBibTeXParserFailed]) {
                // should we accept partially parsed bibtex?
                pubs = nil;
            }
        }
    }
    
    return [pubs firstObject];
}

+ (BOOL)canReadItemFromPasteboard:(NSPasteboard *)pboard {
    if ([pboard canReadItemWithDataConformingToTypes:@[BDSKPasteboardTypePublications]])
        return YES;
    
    NSArray *strings = [pboard readObjectsForClasses:@[[NSString class]] options:@{}];
        // sniff the string to see if it's a format we can parse
    if ([strings count] > 0 && [[strings objectAtIndex:0] contentStringType] != BDSKStringTypeUnknown)
        return YES;
    
    return NO;
}

@end

#pragma mark -

@implementation BibItem (Private)

- (void)setPubTypeString:(NSString *)newType{
    newType = [newType entryType];
    BDSKASSERT(![NSString isEmptyString:newType]);
	if(newType != pubType){
		pubType = newType;
	}
}

- (void)setCiteKeyString:(NSString *)newCiteKey{
    // parser doesn't allow empty cite keys
    BDSKPRECONDITION([NSString isEmptyString:newCiteKey] == NO);
    if(newCiteKey != citeKey){
        if ([[self owner] isDocument] && [self hasEmptyOrDefaultCiteKey] == NO)
                [[BDSKCompletionManager sharedManager] removeString:citeKey forCompletionEntry:BDSKCrossrefString];
        citeKey = [newCiteKey copy];
        if ([[self owner] isDocument] && [self hasEmptyOrDefaultCiteKey] == NO)
                [[BDSKCompletionManager sharedManager] addString:newCiteKey forCompletionEntry:BDSKCrossrefString];
    }
}

- (void)setModifiedDate:(NSDate *)date {
    [self setDateModified:date];
    if (date)
        [pubFields setObject:[date standardDescription] forKey:BDSKDateModifiedString];
    else
        [pubFields removeObjectForKey:BDSKDateModifiedString];
}

- (NSDate *)dateForField:(NSString *)field {
    NSString *dateValue = [pubFields objectForKey:field];
    NSDate *theDate = nil;
    if ([NSString isEmptyString:dateValue] == NO) {
        NSString *fixedDateValue = nil;
        theDate = [NSDate dateWithStandardDescription:dateValue fixed:&fixedDateValue];
        if (theDate && fixedDateValue)
            [pubFields setObject:fixedDateValue forKey:field];
    }
    return theDate;
}

- (void)markNewWithDate:(NSDate *)date description:(NSString *)dateDescription {
    [pubFields setObject:dateDescription forKey:BDSKDateAddedString];
    [pubFields setObject:dateDescription forKey:BDSKDateModifiedString];
    [self setDateAdded:date];
    [self setDateModified:date];
}

- (void)setYearFromField {
    year = [NSDate yearFromString:[pubFields objectForKey:BDSKYearString]];
}

- (void)setMonthFromField {
    month = [NSDate monthFromString:[pubFields objectForKey:BDSKMonthString]];
}

- (void)updateMetadataForKey:(NSString *)key{
	biFlags.hasBeenEdited = YES;
    biFlags.spotlightMetadataChanged = YES;
    
    // invalidate the cached groups; they are rebuilt when needed
    if ([BDSKCrossrefString isEqualToString:key]) {
        [groups removeAllObjects];
    } else {
        [groups removeObjectForKey:key];
        // invalidate people or cached URLs when needed
        if ([key isPersonField]) {
            [self rebuildPeopleForField:key];
        } else if ([key isURLField]) {
            [URLs removeObjectForKey:key];
            if ([BDSKLocalUrlString isEqualToString:key])
                [self setLocalUrlNeedsToBeFiled:NO];
        } else if ([BDSKYearString isEqualToString:key]) {
            [self setYearFromField];
        } else if ([BDSKMonthString isEqualToString:key]) {
            [self setMonthFromField];
        }
    }
}

- (void)noteFilesChanged:(BOOL)isFile {
    // no need to further call updateMetadataForKey:
    biFlags.hasBeenEdited = YES;
    biFlags.spotlightMetadataChanged = YES;
    // make sure the UI is notified that the linked file has changed, as this is often called after setField:toValue:
    if ([self owner]) {
        NSDictionary *notifInfo = @{BDSKBibItemKeyKey:(isFile ? BDSKLocalFileString : BDSKRemoteURLString)};
        [[NSNotificationCenter defaultCenter] postNotificationName:BDSKBibItemChangedNotification
                                                            object:self
                                                          userInfo:notifInfo];
    }
}

- (void)createFilesArray
{
    if (biFlags.createdFilesArray)
        return;
    
    NSMutableArray *keysToRemove = [NSMutableArray new];
    NSMutableArray *unresolvedFiles = nil;
    NSMutableArray *unresolvedURLs = nil;
    
    NSUInteger i = 0;
    
    while (YES) {
        // next key in the sequence; increment i first, so it's guaranteed correct
        NSString *key = [NSString stringWithFormat:@"Bdsk-File-%lu", (unsigned long)++i];
        NSString *value = [pubFields objectForKey:key];
        if (value == nil)
            break;
        
        BDSKLinkedFile *aFile = [[BDSKLinkedFile alloc] initWithBase64String:value delegate:self];
        if (aFile) {
            [files addObject:aFile];
        }
        else {
            if (unresolvedFiles == nil)
                unresolvedFiles = [NSMutableArray new];
            [unresolvedFiles addObject:value];
            NSLog(@"*** error *** -[BDSKLinkedFile initWithBase64String:delegate:] failed (%@ of %@)", key, [self citeKey]);
        }
        [keysToRemove addObject:key];
    }
    
    // reset i so we can get all of the remote URL types
    i = 0;
    
    while (YES) {
        // next key in the sequence; increment i first, so it's guaranteed correct
        NSString *key = [NSString stringWithFormat:@"Bdsk-Url-%lu", (unsigned long)++i];
        NSString *value = [pubFields objectForKey:key];
        if (value == nil)
            break;

        BDSKLinkedFile *aURL = [[BDSKLinkedFile alloc] initWithURLString:value];
        if (aURL) {
            [files addObject:aURL];
        }
        else {
            if (unresolvedURLs == nil)
                unresolvedURLs = [NSMutableArray new];
            [unresolvedURLs addObject:value];
            NSLog(@"*** error *** -[BDSKLinkedFile initWithURLString:] failed (%@ of %@)", key, [self citeKey]);
        }
        [keysToRemove addObject:key];
    }
    
    if ([owner fileURL])
        [files makeObjectsPerformSelector:@selector(updateWithPath:) withObject:nil];
    
    // remove from pubFields to avoid duplication when saving
    [pubFields removeObjectsForKeys:keysToRemove];
    
    // add unresolved URLs back in, and make sure the remaining keys are contiguous
    if (unresolvedFiles)
        [unresolvedFiles enumerateObjectsUsingBlock:^(NSString *value, NSUInteger idx, BOOL *stop){
            [pubFields setObject:value forKey:[NSString stringWithFormat:@"Bdsk-File-%lu", (unsigned long)(idx + 1)]];
        }];
    if (unresolvedURLs)
        [unresolvedURLs enumerateObjectsUsingBlock:^(NSString *value, NSUInteger idx, BOOL *stop){
            [pubFields setObject:value forKey:[NSString stringWithFormat:@"Bdsk-Url-%lu", (unsigned long)(idx + 1)]];
        }];
    
    biFlags.createdFilesArray = YES;
    
    NSUserDefaults *sud = [NSUserDefaults standardUserDefaults];
    
    if (0 == [files count] && [sud boolForKey:BDSKUseLocalUrlAndUrlKey] == NO && [sud boolForKey:BDSKAutomaticallyConvertURLFieldsKey] && [[self owner] isDocument]) {
        NSInteger added = 0;
        BDSKRemoveFieldsOption removeMask = BDSKRemoveNoFields;
        if ([sud boolForKey:BDSKRemoveConvertedLocalFileFieldsKey])
            removeMask |= BDSKRemoveLocalFileFields;
        if ([sud boolForKey:BDSKRemoveConvertedRemoteURLFieldsKey])
            removeMask |= BDSKRemoveRemoteURLFields;
        [self migrateFilesWithRemoveOptions:removeMask numberOfAddedFiles:&added numberOfRemovedFields:NULL error:NULL];
        // Don't post this unless the owner is a document.  At present, if we open a URL group using a local file on disk that has valid URLs, this method will be called and it will end up with BDSKLinkedFile instances.  If we then click the "Import" button in the document, no warning is displayed because we don't call migrateFilesAndRemove:... again.
        if (added > 0)
            [(BibDocument *)[self owner] publicationDidAutoConvertFiles];
    }
}

- (void)updateDownloadIndexes {
    for (BDSKItemDownload *download in downloads) {
        NSUInteger idx = [download index];
        if (idx == NSNotFound) continue;
        BDSKLinkedFile *linkedFile = [download linkedFile];
        NSUInteger realIdx = [files indexOfObject:linkedFile];
        if (realIdx != NSNotFound && realIdx != idx) {
            [download setIndex:realIdx];
            NSDictionary *userInfo = @{BDSKItemDownloadKey:download};
            [[NSNotificationCenter defaultCenter] postNotificationName:BDSKItemDownloadUpdatedNotification object:self userInfo:userInfo];
        }
    }
}

@end
