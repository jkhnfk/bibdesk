//
//  BDSKTypeManager.m
//  BibDesk
//
//  Created by Michael McCracken on Thu Nov 28 2002.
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

#import "BDSKTypeManager.h"
#import "NSString_BDSKExtensions.h"
#import "NSFileManager_BDSKExtensions.h"
#import "NSCharacterSet_BDSKExtensions.h"
#import "BDSKStringConstants.h"
#import "NSArray_BDSKExtensions.h"

// The filename and keys used in the plist
#define TYPE_INFO_FILENAME                    @"TypeInfo"
#define FIELDS_FOR_TYPES_KEY                  @"FieldsForTypes"
#define REQUIRED_KEY                          @"required"
#define OPTIONAL_KEY                          @"optional"
#define TYPES_FOR_FILE_TYPE_KEY               @"TypesForFileType"
#define STANDARD_TYPES_FOR_FILE_TYPE_KEY      @"StandardTypesForFileType"
#define BIBTEX_FIELDS_FOR_PUBMED_TAGS_KEY     @"BibTeXFieldNamesForPubMedTags"
#define BIBTEX_TYPES_FOR_PUBMED_TYPES_KEY     @"BibTeXTypesForPubMedTypes"
#define BIBTEX_FIELDS_FOR_RIS_TAGS_KEY        @"BibTeXFieldNamesForRISTags"
#define RIS_TAGS_FOR_BIBTEX_FIELDS_KEY        @"RISTagsForBibTeXFieldNames"
#define BIBTEX_TYPES_FOR_RIS_TYPES_KEY        @"BibTeXTypesForRISTypes"
#define RIS_TYPES_FOR_BIBTEX_TYPES_KEY        @"RISTypesForBibTeXTypes"
#define BIBTEX_FIELDS_FOR_MARC_TAGS_KEY       @"BibTeXFieldNamesForMARCTags"
#define BIBTEX_FIELDS_FOR_UNIMARC_TAGS_KEY    @"BibTeXFieldNamesForUNIMARCTags"
#define BIBTEX_FIELDS_FOR_JSTOR_TAGS_KEY      @"BibTeXFieldNamesForJSTORTags"
#define FIELD_DESCRIPTIONS_FOR_JSTOR_TAGS_KEY @"FieldDescriptionsForJSTORTags"
#define BIBTEX_FIELDS_FOR_WOS_TAGS_KEY        @"BibTeXFieldNamesForWebOfScienceTags"
#define FIELD_DESCRIPTIONS_FOR_WOS_TAGS_KEY   @"FieldDescriptionsForWebOfScienceTags"
#define BIBTEX_TYPES_FOR_WOS_TYPES_KEY        @"BibTeXTypesForWebOfScienceTypes"
#define MODS_GENRES_FOR_BIBTEX_TYPES_KEY      @"MODSGenresForBibTeXType"
#define BIBTEX_TYPES_FOR_DC_TYPES_KEY         @"BibTeXTypesForDublinCoreTypes"
#define BIBTEX_FIELDS_FOR_DC_TERMS_KEY        @"BibTeXFieldNamesForDublinCoreTerms"
#define BIBTEX_FIELDS_FOR_REFER_TAGS_KEY      @"BibTeXFieldNamesForReferTags"
#define REFER_TAGS_FOR_BIBTEX_FIELDS_KEY      @"ReferTagsForBibTeXFieldNames"
#define BIBTEX_TYPES_FOR_REFER_TYPES_KEY      @"BibTeXTypesForReferTypes"
#define REFER_TYPES_FOR_BIBTEX_TYPES_KEY      @"ReferTypesForBibTeXTypes"
#define BIBTEX_TYPES_FOR_HCITE_TYPES_KEY      @"BibTeXTypesForHCiteTypes"

NSString * const BDSKChangedFieldTypesKey = @"BDSKChangedFieldTypes";

@interface BDSKTypeManager ()
- (void)reloadFieldSets;
@end

#pragma mark -

@implementation BDSKTypeManager

@synthesize types, defaultFieldsForTypes, defaultTypes, localFileFieldsSet, remoteURLFieldsSet, allURLFieldsSet, noteFieldsSet, numericFieldsSet, titleFieldsSet, containerFieldsSet, personFieldsSet, booleanFieldsSet, triStateFieldsSet, ratingFieldsSet, integerFieldsSet, citationFieldsSet, invalidGroupFieldsSet, singleValuedGroupFieldsSet, allFieldsSet, requiredFieldsForCiteKey, requiredFieldsForLocalFile, invalidFieldNameCharacterSet=invalidCiteKeyCharSet, fragileCiteKeyCharacterSet=fragileCiteKeyCharSet;
@dynamic userDefaultFields;

static BDSKTypeManager *sharedManager = nil;

+ (BDSKTypeManager *)sharedManager{
    // this class is not thread safe
    BDSKASSERT([NSThread isMainThread]);
    if (sharedManager == nil)
        sharedManager = [[self alloc] init];
    return sharedManager;
}

static NSURL *BDSKUserTypeInfoURL() {
    return [[[[NSFileManager defaultManager] applicationSupportDirectoryURL] URLByAppendingPathComponent:TYPE_INFO_FILENAME isDirectory:NO] URLByAppendingPathExtension:@"plist"];
}

- (instancetype)init{
    BDSKPRECONDITION(sharedManager == nil);
    self = [super init];
    if (self) {
        
        NSDictionary *typeInfoDict = [NSDictionary dictionaryWithContentsOfURL:[[NSBundle mainBundle] URLForResource:TYPE_INFO_FILENAME withExtension:@"plist"] error:NULL];
        NSDictionary *userTypeInfoDict = [NSDictionary dictionaryWithContentsOfURL:BDSKUserTypeInfoURL() error:NULL] ?: typeInfoDict;
        
        fieldsForTypesDict = [[userTypeInfoDict objectForKey:FIELDS_FOR_TYPES_KEY] copy];
        regularFieldsForTypes = [[NSMutableDictionary alloc] init];
        types = [[[userTypeInfoDict objectForKey:TYPES_FOR_FILE_TYPE_KEY] objectForKey:BDSKBibtexString] copy];
        defaultFieldsForTypes = [[typeInfoDict objectForKey:FIELDS_FOR_TYPES_KEY] copy];
        defaultTypes = [[[typeInfoDict objectForKey:TYPES_FOR_FILE_TYPE_KEY] objectForKey:BDSKBibtexString] copy];
        standardTypes = [[NSSet alloc] initWithArray:[[typeInfoDict objectForKey:STANDARD_TYPES_FOR_FILE_TYPE_KEY] objectForKey:BDSKBibtexString]];
        
        fieldNameForPubMedTagDict = [[typeInfoDict objectForKey:BIBTEX_FIELDS_FOR_PUBMED_TAGS_KEY] copy];
        bibTeXTypeForPubMedTypeDict = [[typeInfoDict objectForKey:BIBTEX_TYPES_FOR_PUBMED_TYPES_KEY] copy];
        fieldNameForRISTagDict = [[typeInfoDict objectForKey:BIBTEX_FIELDS_FOR_RIS_TAGS_KEY] copy];
        RISTagForFieldNameDict = [[typeInfoDict objectForKey:RIS_TAGS_FOR_BIBTEX_FIELDS_KEY] copy];
        bibTeXTypeForRISTypeDict = [[typeInfoDict objectForKey:BIBTEX_TYPES_FOR_RIS_TYPES_KEY] copy];
        RISTypeForBibTeXTypeDict = [[typeInfoDict objectForKey:RIS_TYPES_FOR_BIBTEX_TYPES_KEY] copy];
        fieldNamesForMARCTagDict = [[typeInfoDict objectForKey:BIBTEX_FIELDS_FOR_MARC_TAGS_KEY] copy];
        fieldNamesForUNIMARCTagDict = [[typeInfoDict objectForKey:BIBTEX_FIELDS_FOR_UNIMARC_TAGS_KEY] copy];
        MODSGenresForBibTeXTypeDict = [[typeInfoDict objectForKey:MODS_GENRES_FOR_BIBTEX_TYPES_KEY] copy];
        fieldNameForJSTORTagDict = [[typeInfoDict objectForKey:BIBTEX_FIELDS_FOR_JSTOR_TAGS_KEY] copy];
        fieldDescriptionForJSTORTagDict = [[typeInfoDict objectForKey:FIELD_DESCRIPTIONS_FOR_JSTOR_TAGS_KEY] copy];
        fieldNameForWebOfScienceTagDict = [[typeInfoDict objectForKey:BIBTEX_FIELDS_FOR_WOS_TAGS_KEY] copy];
        fieldDescriptionForWebOfScienceTagDict = [[typeInfoDict objectForKey:FIELD_DESCRIPTIONS_FOR_WOS_TAGS_KEY] copy];
        bibTeXTypeForWebOfScienceTypeDict = [[typeInfoDict objectForKey:BIBTEX_TYPES_FOR_WOS_TYPES_KEY] copy];
        bibTeXTypeForDublinCoreTypeDict = [[typeInfoDict objectForKey:BIBTEX_TYPES_FOR_DC_TYPES_KEY] copy];        
        fieldNameForDublinCoreTermDict = [[typeInfoDict objectForKey:BIBTEX_FIELDS_FOR_DC_TERMS_KEY] copy];
        fieldNameForReferTagDict = [[typeInfoDict objectForKey:BIBTEX_FIELDS_FOR_REFER_TAGS_KEY] copy];
        referTagForFieldNameDict = [[typeInfoDict objectForKey:REFER_TAGS_FOR_BIBTEX_FIELDS_KEY] copy];
        bibTeXTypeForReferTypeDict = [[typeInfoDict objectForKey:BIBTEX_TYPES_FOR_REFER_TYPES_KEY] copy];
        referTypeForBibTeXTypeDict = [[typeInfoDict objectForKey:REFER_TYPES_FOR_BIBTEX_TYPES_KEY] copy];
        bibTeXTypeForHCiteTypeDict = [[typeInfoDict objectForKey:BIBTEX_TYPES_FOR_HCITE_TYPES_KEY] copy];
        
        noteFieldsSet = [[NSSet alloc] initWithObjects:BDSKAnnoteString, BDSKAbstractString, BDSKRssDescriptionString, nil];
        numericFieldsSet = [[NSSet alloc] initWithObjects:BDSKYearString, BDSKVolumeString, BDSKNumberString, BDSKPagesString, nil];
        titleFieldsSet = [[NSSet alloc] initWithObjects:BDSKTitleString, BDSKChapterString, BDSKPagesString, BDSKPubTypeString, nil];
        containerFieldsSet = [[NSSet alloc] initWithObjects:BDSKTitleString, BDSKBooktitleString, BDSKJournalString, BDSKVolumeString, BDSKSeriesString, BDSKPubTypeString, nil];
        
        [self reloadFieldSets];
        
        NSMutableCharacterSet *tmpSet;
        // this set is used for warning the user on manual entry of a citekey; allows ASCII characters and some math symbols
        // arm: up through 1.3.12 we allowed non-ASCII characters in here, but btparse chokes on them and so does BibTeX.  TLC 2nd ed. says that cite keys are TeX commands, and subject to the same restrictions as such [a-zA-Z0-9], but this is generally relaxed in the case of BibTeX to include some punctuation.
        tmpSet = [NSMutableCharacterSet characterSetWithRange:NSMakeRange(32, 126 - 32)];
        [tmpSet removeCharactersInString:@" '\"@,\\#}{~%()="];
        [tmpSet invert];
        invalidCiteKeyCharSet = [tmpSet copy];
        
        fragileCiteKeyCharSet = [NSCharacterSet characterSetWithCharactersInString:@"&$^"];
        
        tmpSet = [NSMutableCharacterSet characterSetWithRange:NSMakeRange( (NSUInteger)'a', 26)];
        [tmpSet addCharactersInRange:NSMakeRange( (NSUInteger)'A', 26)];
        [tmpSet addCharactersInRange:NSMakeRange( (NSUInteger)'-', 15)];  //  -./0123456789:;
        
        // this is used for generated cite keys, very strict!
        strictInvalidCiteKeyCharSet = [[tmpSet invertedSet] copy];  // don't release this

        // this set is used for warning the user on manual entry of a local-url; allows non-ASCII characters and some math symbols
        invalidLocalUrlCharSet = [NSCharacterSet characterSetWithCharactersInString:@":"];
        
        // this is used for generated local urls
        strictInvalidLocalUrlCharSet = [invalidLocalUrlCharSet copy];  // don't release this
        
        tmpSet = [NSMutableCharacterSet characterSetWithRange:NSMakeRange(1,31)];
        [tmpSet addCharactersInString:@"?<>\\:*|\""];
        
        // this is used for generated local urls, stricted for use of windoze-compatible file names
        veryStrictInvalidLocalUrlCharSet = [tmpSet copy];
        
        // see the URI specifications for the valid characters
        NSMutableCharacterSet *validSet = [NSMutableCharacterSet characterSetWithRange:NSMakeRange( (NSUInteger)'a', 26)];
        [validSet addCharactersInRange:NSMakeRange( (NSUInteger)'A', 26)];
        [validSet addCharactersInRange:NSMakeRange( (NSUInteger)'0', 10)];
        [validSet addCharactersInString:@"-._~:/?#[]@!$&'()*+,;="];
        
        // this set is used for warning the user on manual entry of a remote url
        invalidRemoteUrlCharSet = [[validSet invertedSet] copy];
        
        // this is used for generated remote urls
        strictInvalidRemoteUrlCharSet = invalidRemoteUrlCharSet;  // don't release this
        
        invalidGeneralCharSet = [[NSCharacterSet alloc] init];
        
        strictInvalidGeneralCharSet = [[NSCharacterSet alloc] init];
        
        separatorCharSet = [NSCharacterSet characterSetWithCharactersInString:[[NSUserDefaults standardUserDefaults] stringForKey:BDSKGroupFieldSeparatorCharactersKey]];
    }
	return self;
}

- (void)reloadAllFieldNames {
    NSMutableSet *allFields = [NSMutableSet setWithCapacity:30];
    
    for (NSString *type in [self types]) {
        [allFields addObjectsFromArray:[[fieldsForTypesDict objectForKey:type] objectForKey:REQUIRED_KEY]];
        [allFields addObjectsFromArray:[[fieldsForTypesDict objectForKey:type] objectForKey:OPTIONAL_KEY]];
    }
    
    [allFields addObjectsFromArray:[[NSUserDefaults standardUserDefaults] stringArrayForKey:BDSKDefaultFieldsKey]];
    [allFields unionSet:allURLFieldsSet];
    [allFields unionSet:booleanFieldsSet];
    [allFields unionSet:ratingFieldsSet];
    [allFields unionSet:triStateFieldsSet];
    [allFields unionSet:citationFieldsSet];
    [allFields unionSet:personFieldsSet];
    
    allFieldsSet = [allFields copy];

}

- (void)reloadFieldSets {
    NSUserDefaults *sud = [NSUserDefaults standardUserDefaults];
    
    localFileFieldsSet = [NSSet setWithArray:[sud stringArrayForKey:BDSKLocalFileFieldsKey]];
    remoteURLFieldsSet = [NSSet setWithArray:[sud stringArrayForKey:BDSKRemoteURLFieldsKey]];
    ratingFieldsSet = [NSSet setWithArray:[sud stringArrayForKey:BDSKRatingFieldsKey]];
    triStateFieldsSet = [NSSet setWithArray:[sud stringArrayForKey:BDSKTriStateFieldsKey]];
    booleanFieldsSet = [NSSet setWithArray:[sud stringArrayForKey:BDSKBooleanFieldsKey]];
    citationFieldsSet = [NSSet setWithArray:[sud stringArrayForKey:BDSKCitationFieldsKey]];
    personFieldsSet = [NSSet setWithArray:[sud stringArrayForKey:BDSKPersonFieldsKey]];
    
    NSMutableSet *tmpSet = [NSMutableSet setWithSet:localFileFieldsSet];
    [tmpSet unionSet:remoteURLFieldsSet];
    allURLFieldsSet = [tmpSet copy];
    
    tmpSet = [NSMutableSet setWithSet:ratingFieldsSet];
    [tmpSet unionSet:triStateFieldsSet];
    [tmpSet unionSet:booleanFieldsSet];
    integerFieldsSet = [tmpSet copy];
    
    tmpSet = [NSMutableSet setWithObjects:
		BDSKDateModifiedString, BDSKDateAddedString, BDSKDateString, 
		BDSKTitleString, BDSKContainerString, BDSKChapterString, 
		BDSKVolumeString, BDSKNumberString, BDSKPagesString, BDSKItemNumberString,
		BDSKAbstractString, BDSKAnnoteString, BDSKRssDescriptionString, nil];
	[tmpSet unionSet:allURLFieldsSet];
    invalidGroupFieldsSet = [tmpSet copy];
    
    tmpSet = [NSMutableSet setWithObjects:BDSKPubTypeString, BDSKTypeString, BDSKCrossrefString, BDSKJournalString, BDSKBooktitleString, BDSKVolumetitleString, BDSKSeriesString, BDSKYearString, BDSKMonthString, BDSKPublisherString, BDSKAddressString, BDSKInstitutionString, BDSKSchoolString, BDSKOrganizationString, BDSKLocationString, BDSKColorString, nil];
	[tmpSet unionSet:integerFieldsSet];
    singleValuedGroupFieldsSet = [tmpSet copy];
    
    [self reloadAllFieldNames];
}

- (void)updateUserTypes:(NSArray *)newTypes andFields:(NSDictionary *)newFieldsForTypes {
    BDSKPRECONDITION(newFieldsForTypes != nil);
    BDSKPRECONDITION(newTypes != nil);
    
    NSDictionary *dict = @{FIELDS_FOR_TYPES_KEY:newFieldsForTypes, TYPES_FOR_FILE_TYPE_KEY:@{BDSKBibtexString:newTypes}};
    
    NSError *error = nil;
    NSPropertyListFormat format = NSPropertyListXMLFormat_v1_0;
    NSData *data = [NSPropertyListSerialization dataWithPropertyList:dict
                                                              format:format
                                                             options:0
                                                               error:&error];
    if (error) {
        NSLog(@"Error writing: %@", error);
    } else {
        [data writeToURL:BDSKUserTypeInfoURL() atomically:YES];
        
        fieldsForTypesDict = [newFieldsForTypes copy];
        types = [newTypes copy];
        [self reloadAllFieldNames];
        [regularFieldsForTypes removeAllObjects];
        
        [[NSNotificationCenter defaultCenter] postNotificationName:BDSKBibTypeInfoChangedNotification object:self];
    }
}

- (void)updateCustomFields:(BDSKFieldTypeMask)changedTypes {
    [self reloadFieldSets];
    if ((changedTypes & BDSKFieldTypeMaskDefault))
        [regularFieldsForTypes removeAllObjects];
    [[NSNotificationCenter defaultCenter] postNotificationName:BDSKCustomFieldsChangedNotification object:self userInfo:@{BDSKChangedFieldTypesKey: [NSNumber numberWithUnsignedInteger:changedTypes]}];
}

#pragma mark Getters

// BibTeX

- (NSArray *)requiredFieldsForType:(NSString *)type{
	return [[fieldsForTypesDict objectForKey:type] objectForKey:REQUIRED_KEY] ?: @[];
}

- (NSArray *)optionalFieldsForType:(NSString *)type{
	return [[fieldsForTypesDict objectForKey:type] objectForKey:OPTIONAL_KEY] ?: @[];
}

- (NSArray *)userDefaultFields{
    return [[NSUserDefaults standardUserDefaults] stringArrayForKey:BDSKDefaultFieldsKey];
}

- (NSArray *)regularFieldsForType:(NSString *)type{
    NSArray *array = [regularFieldsForTypes objectForKey:type];
    if (array == nil) {
        NSMutableArray *tmpArray = [NSMutableArray array];
        [tmpArray addObjectsFromArray:[self requiredFieldsForType:type]];
        [tmpArray addObjectsFromArray:[self optionalFieldsForType:type]];
        [tmpArray addNonDuplicateObjectsFromArray:[self userDefaultFields]];
        array = [tmpArray copy];
        [regularFieldsForTypes setObject:array forKey:type];
    }
    return array;
}

- (BOOL)isStandardType:(NSString *)type{
    return [standardTypes containsObject:type];
}

// Field types and sets

- (NSArray *)allFieldNamesIncluding:(NSArray *)include excluding:(NSArray *)exclude{
    NSMutableArray *fieldNames = [[[self allFieldsSet] allObjects] mutableCopy];
    if ([include count])
        [fieldNames addObjectsFromArray:include];
    if([exclude count])
        [fieldNames removeObjectsInArray:exclude];
    [fieldNames sortUsingSelector:@selector(caseInsensitiveNumericCompare:)];
    return fieldNames;
}

// PubMed

- (NSString *)fieldNameForPubMedTag:(NSString *)tag{
    return [fieldNameForPubMedTagDict objectForKey:tag];
}

- (NSString *)bibTeXTypeForPubMedType:(NSString *)type{
    return [bibTeXTypeForPubMedTypeDict objectForKey:type];
}

// RIS

- (NSString *)fieldNameForRISTag:(NSString *)tag forBibTeXType:(NSString *)type {
    NSString *fieldName = [[fieldNameForRISTagDict objectForKey:type] objectForKey:tag];
    if (fieldName == nil && [type isEqualToString:BDSKMiscString] == NO)
        fieldName = [[fieldNameForRISTagDict objectForKey:BDSKMiscString] objectForKey:tag];
    return fieldName;
}

- (NSString *)bibTeXTypeForRISType:(NSString *)type{
    return [bibTeXTypeForRISTypeDict objectForKey:type];
}

- (NSString *)RISTagForBibTeXFieldName:(NSString *)name forBibTeXType:(NSString *)type {
    NSString *tag = [[RISTagForFieldNameDict objectForKey:type] objectForKey:name];
    if (tag == nil && [type isEqualToString:BDSKMiscString] == NO)
        tag = [[RISTagForFieldNameDict objectForKey:BDSKMiscString] objectForKey:name];
    if (tag == nil && [name length] == 2)
        tag = [name uppercaseString]; // this is probably a saved RIS tag for which no bibtex tag could be constructed
    return tag;
}

- (NSString *)RISTypeForBibTeXType:(NSString *)type{
    return [RISTypeForBibTeXTypeDict objectForKey:type] ?: @"GEN";
}

// Refer

- (NSString *)fieldNameForReferTag:(NSString *)tag {
    NSString *name = [fieldNameForReferTagDict objectForKey:tag];
    if (nil == name) {
        if ([tag isEqualToString:@"0"] == NO)
            NSLog(@"Unknown Refer tag %@.  Please report this.", tag);
        // numeric tags don't work with BibTeX; we could have fieldName check this, but it's specific to Refer at this point
        if ([tag length] && [[NSCharacterSet decimalDigitCharacterSet] characterIsMember:[tag characterAtIndex:0]])
            name = [@"Refer" stringByAppendingString:tag];
        else
            name = [tag fieldName];
    }
    return name;
}

- (NSString *)bibTeXTypeForReferType:(NSString *)type {
    return [bibTeXTypeForReferTypeDict objectForKey:type] ?: BDSKMiscString;
}

- (NSString *)referTagForBibTeXFieldName:(NSString *)name {
    NSString *tag = [referTagForFieldNameDict objectForKey:name];
    return tag;
}

- (NSString *)referTypeForBibTeXType:(NSString *)type{
    return [referTypeForBibTeXTypeDict objectForKey:type] ?: @"Generic";
}

// MARC

- (NSString *)fieldNameForMARCTag:(NSString *)tag subTag:(NSString *)subTag{
    return [[fieldNamesForMARCTagDict objectForKey:tag] objectForKey:subTag];
}

- (NSString *)fieldNameForUNIMARCTag:(NSString *)tag subTag:(NSString *)subTag{
    return [[fieldNamesForUNIMARCTagDict objectForKey:tag] objectForKey:subTag];
}

// JSTOR

- (NSString *)fieldNameForJSTORTag:(NSString *)tag{
    NSString *name = [fieldNameForJSTORTagDict objectForKey:tag];
	if(name == nil){
		name = [fieldDescriptionForJSTORTagDict objectForKey:tag];
		name = [[name stringByReplacingOccurrencesOfString:@" " withString:@"-"] fieldName];
	}
	return name;
}

- (NSString *)fieldNameForJSTORDescription:(NSString *)name{
    NSArray *tags = [fieldDescriptionForJSTORTagDict allKeysForObject:name];
    if([tags count])
		return [fieldNameForJSTORTagDict objectForKey:[tags objectAtIndex:0]];
	return [[name stringByReplacingOccurrencesOfString:@" " withString:@"-"] fieldName];
}

// Web of Science

- (NSString *)bibTeXTypeForWebOfScienceType:(NSString *)type{
    return [bibTeXTypeForWebOfScienceTypeDict objectForKey:type];
}

- (NSString *)fieldNameForWebOfScienceTag:(NSString *)tag{
    NSString *name = [fieldNameForWebOfScienceTagDict objectForKey:tag];
	if(name == nil){
		name = [fieldDescriptionForWebOfScienceTagDict objectForKey:tag];
		name = [[name stringByReplacingOccurrencesOfString:@" " withString:@"-"] fieldName];
        if(name == nil)
            name = tag; // guard against a nil return; it turns out that not all WOS tags are documented
	}
    BDSKPOSTCONDITION(name);
    return name;
}

- (NSString *)fieldNameForWebOfScienceDescription:(NSString *)name{
    NSArray *tags = [fieldDescriptionForWebOfScienceTagDict allKeysForObject:name];
    if([tags count])
        return [fieldNameForWebOfScienceTagDict objectForKey:[tags objectAtIndex:0]];
    return [[name stringByReplacingOccurrencesOfString:@" " withString:@"-"] fieldName];
}    

// Dublin Core

- (NSString *)fieldNameForDublinCoreTerm:(NSString *)term{
    return [fieldNameForDublinCoreTermDict objectForKey:term];
}

- (NSString *)bibTeXTypeForDublinCoreType:(NSString *)type{
    return [bibTeXTypeForDublinCoreTypeDict objectForKey:type];
}

// HCite

- (NSString *)bibTeXTypeForHCiteType:(NSString *)type {
    // first try to find 'type' in the list of regular types:
    
    if([[self types] containsObject:type])
        return type;
    
    // then try to find 'type' in the custom dict:, and if it's not there, give up and return "misc".
    return [bibTeXTypeForHCiteTypeDict objectForKey:type] ?: BDSKMiscString;
}

// MODS

- (NSDictionary *)MODSGenresForBibTeXType:(NSString *)type{
    return [MODSGenresForBibTeXTypeDict objectForKey:type];
}

// Character sets for format parsing and group splitting

- (NSCharacterSet *)invalidCharactersForField:(NSString *)fieldName {
    NSCharacterSet *characterSet = nil;
	if ([fieldName isEqualToString:BDSKCiteKeyString])
		characterSet = invalidCiteKeyCharSet;
	else if ([localFileFieldsSet containsObject:fieldName] || [fieldName isEqualToString:BDSKLocalFileString])
		characterSet = invalidLocalUrlCharSet;
	else if ([remoteURLFieldsSet containsObject:fieldName] || [fieldName isEqualToString:BDSKRemoteURLString])
		characterSet = invalidRemoteUrlCharSet;
	else
        characterSet = invalidGeneralCharSet;
	return characterSet;
}

- (NSCharacterSet *)strictInvalidCharactersForField:(NSString *)fieldName{
    NSCharacterSet *characterSet = nil;
	if ([fieldName isEqualToString:BDSKCiteKeyString])
		characterSet = strictInvalidCiteKeyCharSet;
	else if ([localFileFieldsSet containsObject:fieldName] || [fieldName isEqualToString:BDSKLocalFileString])
		characterSet = strictInvalidLocalUrlCharSet;
	else if ([remoteURLFieldsSet containsObject:fieldName] || [fieldName isEqualToString:BDSKRemoteURLString])
		characterSet = strictInvalidRemoteUrlCharSet;
	else
        characterSet = strictInvalidGeneralCharSet;
	return characterSet;
}

- (NSCharacterSet *)veryStrictInvalidCharactersForField:(NSString *)fieldName{
    NSCharacterSet *characterSet = nil;
	if ([localFileFieldsSet containsObject:fieldName] || [fieldName isEqualToString:BDSKLocalFileString])
		characterSet = veryStrictInvalidLocalUrlCharSet;
	else
        characterSet = [self strictInvalidCharactersForField:fieldName];
	return characterSet;
}

- (NSCharacterSet *)separatorCharacterSetForField:(NSString *)fieldName{
	return [fieldName isCitationField] ? [NSCharacterSet commaCharacterSet] : separatorCharSet;
}

@end

#pragma mark -

@implementation NSString (BDSKTypeExtensions)

- (BOOL)isBooleanField { return [[[BDSKTypeManager sharedManager] booleanFieldsSet] containsObject:self]; }
- (BOOL)isTriStateField { return [[[BDSKTypeManager sharedManager] triStateFieldsSet] containsObject:self]; }
- (BOOL)isRatingField { return [[[BDSKTypeManager sharedManager] ratingFieldsSet] containsObject:self]; }
- (BOOL)isIntegerField { return [[[BDSKTypeManager sharedManager] integerFieldsSet] containsObject:self]; }
- (BOOL)isLocalFileField { return [[[BDSKTypeManager sharedManager] localFileFieldsSet] containsObject:self]; }
- (BOOL)isRemoteURLField { return [[[BDSKTypeManager sharedManager] remoteURLFieldsSet] containsObject:self]; }
- (BOOL)isURLField { return [[[BDSKTypeManager sharedManager] allURLFieldsSet] containsObject:self]; }
- (BOOL)isGeneralLocalFileField { return [self isLocalFileField] || [self isEqualToString:BDSKLocalFileString]; }
- (BOOL)isGeneralRemoteURLField { return [self isRemoteURLField] || [self isEqualToString:BDSKRemoteURLString]; }
- (BOOL)isGeneralURLField { return [self isURLField] || [self isEqualToString:BDSKLocalFileString] || [self isEqualToString:BDSKRemoteURLString]; }
- (BOOL)isCitationField { return [[[BDSKTypeManager sharedManager] citationFieldsSet] containsObject:self]; }
- (BOOL)isPersonField { return [[[BDSKTypeManager sharedManager] personFieldsSet] containsObject:self]; }
- (BOOL)isNoteField { return [[[BDSKTypeManager sharedManager] noteFieldsSet] containsObject:self]; }
- (BOOL)isNumericField { return [[[BDSKTypeManager sharedManager] numericFieldsSet] containsObject:self]; }
- (BOOL)isTitleField { return [[[BDSKTypeManager sharedManager] titleFieldsSet] containsObject:self]; }
- (BOOL)isContainerField { return [[[BDSKTypeManager sharedManager] containerFieldsSet] containsObject:self]; }
- (BOOL)isSingleValuedGroupField { return [[[BDSKTypeManager sharedManager] singleValuedGroupFieldsSet] containsObject:self]; }
- (BOOL)isSingleValuedField { return [self isSingleValuedGroupField] || [self isInvalidGroupField]; }
- (BOOL)isInvalidGroupField { return [[[BDSKTypeManager sharedManager] invalidGroupFieldsSet] containsObject:self]; }

@end
