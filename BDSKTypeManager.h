//
//  BDSKTypeManager.h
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

#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

typedef NS_OPTIONS(NSUInteger, BDSKFieldTypeMask) {
    BDSKFieldTypeMaskURL = 1 << 0,
    BDSKFieldTypeMaskInteger = 1 << 1,
    BDSKFieldTypeMaskCitation = 1 << 2,
    BDSKFieldTypeMaskPerson = 1 << 3,
    BDSKFieldTypeMaskDefault = 1 << 4
};

extern NSString * const BDSKChangedFieldTypesKey;

@interface BDSKTypeManager : NSObject {
	NSDictionary<NSString *, NSDictionary<NSString *, NSArray<NSString *> *> *> *fieldsForTypesDict;
	NSArray<NSString *> *types;
	NSDictionary<NSString *, NSString *> *fieldNameForPubMedTagDict;
	NSDictionary<NSString *, NSString *> *pubMedTagForFieldNameDict;
	NSDictionary<NSString *, NSString *> *bibTeXTypeForPubMedTypeDict;
	NSDictionary<NSString *, NSDictionary<NSString *, NSString *> *> *fieldNameForRISTagDict;
	NSDictionary<NSString *, NSDictionary<NSString *, NSString *> *> *RISTagForFieldNameDict;
    NSDictionary<NSString *, NSString *> *bibTeXTypeForRISTypeDict;
    NSDictionary<NSString *, NSString *> *RISTypeForBibTeXTypeDict;
	NSDictionary<NSString *, NSDictionary<NSString *, NSString *> *> *fieldNamesForMARCTagDict;
	NSDictionary<NSString *, NSDictionary<NSString *, NSString *> *> *fieldNamesForUNIMARCTagDict;
	NSDictionary<NSString *, NSString *> *fieldNameForJSTORTagDict;
	NSDictionary<NSString *, NSString *> *fieldDescriptionForJSTORTagDict;
    NSDictionary<NSString *, NSString *> *fieldNameForWebOfScienceTagDict;
    NSDictionary<NSString *, NSString *> *fieldDescriptionForWebOfScienceTagDict;
    NSDictionary<NSString *, NSString *> *bibTeXTypeForWebOfScienceTypeDict;
    NSDictionary<NSString *, NSString *> *bibTeXTypeForDublinCoreTypeDict;
    NSDictionary<NSString *, NSString *> *fieldNameForDublinCoreTermDict;
    NSDictionary<NSString *, NSString *> *fieldNameForReferTagDict;
    NSDictionary<NSString *, NSString *> *referTagForFieldNameDict;
    NSDictionary<NSString *, NSString *> *bibTeXTypeForReferTypeDict;
    NSDictionary<NSString *, NSString *> *referTypeForBibTeXTypeDict;
    NSDictionary<NSString *, NSString *> *bibTeXTypeForHCiteTypeDict;
	NSDictionary<NSString *, NSDictionary<NSString *, NSArray<NSString *> *> *> *MODSGenresForBibTeXTypeDict;
    NSDictionary<NSString *, NSDictionary<NSString *, NSArray<NSString *> *> *> *defaultFieldsForTypes;
    NSMutableDictionary<NSString *, NSArray<NSString *> *> *regularFieldsForTypes;
	NSArray<NSString *> *defaultTypes;
	NSSet<NSString *> *standardTypes;
	NSSet<NSString *> *allFieldsSet;
    
	NSCharacterSet *invalidCiteKeyCharSet;
	NSCharacterSet *fragileCiteKeyCharSet;
	NSCharacterSet *strictInvalidCiteKeyCharSet;
	NSCharacterSet *invalidLocalUrlCharSet;
	NSCharacterSet *strictInvalidLocalUrlCharSet;
	NSCharacterSet *veryStrictInvalidLocalUrlCharSet;
	NSCharacterSet *invalidRemoteUrlCharSet;
	NSCharacterSet *strictInvalidRemoteUrlCharSet;
	NSCharacterSet *invalidGeneralCharSet;
	NSCharacterSet *strictInvalidGeneralCharSet;
	NSCharacterSet *separatorCharSet;
    
    NSSet<NSString *> *localFileFieldsSet;
    NSSet<NSString *> *remoteURLFieldsSet;
    NSSet<NSString *> *allURLFieldsSet;
    NSSet<NSString *> *ratingFieldsSet;
    NSSet<NSString *> *triStateFieldsSet;
    NSSet<NSString *> *booleanFieldsSet;
    NSSet<NSString *> *integerFieldsSet;
    NSSet<NSString *> *citationFieldsSet;
    NSSet<NSString *> *personFieldsSet;
    NSSet<NSString *> *noteFieldsSet;
    NSSet<NSString *> *numericFieldsSet;
    NSSet<NSString *> *titleFieldsSet;
    NSSet<NSString *> *containerFieldsSet;
    NSSet<NSString *> *singleValuedGroupFieldsSet;
    NSSet<NSString *> *invalidGroupFieldsSet;
    
    NSArray<NSString *> *requiredFieldsForCiteKey;
    NSArray<NSString *> *requiredFieldsForLocalFile;
}

@property (class, nonatomic, readonly) BDSKTypeManager *sharedManager;

// Updating
- (void)updateUserTypes:(NSArray<NSString *> *)newTypes andFields:(NSDictionary<NSString *, NSDictionary<NSString *, NSArray<NSString *> *> *> *)newFieldsForTypes;
- (void)updateCustomFields:(BDSKFieldTypeMask)changedTypes;

// BibTeX
- (NSArray<NSString *> *)requiredFieldsForType:(NSString *)type;
- (NSArray<NSString *> *)optionalFieldsForType:(NSString *)type;
@property (nonatomic, readonly) NSArray<NSString *> *userDefaultFields;
- (NSArray<NSString *> *)regularFieldsForType:(NSString *)type;

@property (nonatomic, readonly) NSArray<NSString *> *types;
@property (nonatomic, readonly) NSDictionary<NSString *, NSDictionary<NSString *, NSArray<NSString *> *> *> *defaultFieldsForTypes;
@property (nonatomic, readonly) NSArray<NSString *> *defaultTypes;

- (BOOL)isStandardType:(NSString *)type;

// Field types sets
@property (nonatomic, readonly) NSSet<NSString *> *localFileFieldsSet;
@property (nonatomic, readonly) NSSet<NSString *> *remoteURLFieldsSet;
@property (nonatomic, readonly) NSSet<NSString *> *allURLFieldsSet;
@property (nonatomic, readonly) NSSet<NSString *> *noteFieldsSet;
@property (nonatomic, readonly) NSSet<NSString *> *personFieldsSet;
@property (nonatomic, readonly) NSSet<NSString *> *booleanFieldsSet;
@property (nonatomic, readonly) NSSet<NSString *> *triStateFieldsSet;
@property (nonatomic, readonly) NSSet<NSString *> *ratingFieldsSet;
@property (nonatomic, readonly) NSSet<NSString *> *integerFieldsSet;
@property (nonatomic, readonly) NSSet<NSString *> *citationFieldsSet;
@property (nonatomic, readonly) NSSet<NSString *> *numericFieldsSet;
@property (nonatomic, readonly) NSSet<NSString *> *titleFieldsSet;
@property (nonatomic, readonly) NSSet<NSString *> *containerFieldsSet;
@property (nonatomic, readonly) NSSet<NSString *> *invalidGroupFieldsSet;
@property (nonatomic, readonly) NSSet<NSString *> *singleValuedGroupFieldsSet;
@property (nonatomic, readonly) NSSet<NSString *> *allFieldsSet;

- (NSArray<NSString *> *)allFieldNamesIncluding:(nullable NSArray<NSString *> *)include excluding:(nullable NSArray<NSString *> *)exclude;

// PubMed
- (nullable NSString *)fieldNameForPubMedTag:(NSString *)tag;
- (nullable NSString *)bibTeXTypeForPubMedType:(NSString *)type;

// RIS
- (nullable NSString *)fieldNameForRISTag:(NSString *)tag forBibTeXType:(NSString *)type;
- (nullable NSString *)bibTeXTypeForRISType:(NSString *)type;
- (nullable NSString *)RISTagForBibTeXFieldName:(NSString *)name forBibTeXType:(NSString *)type;
- (NSString *)RISTypeForBibTeXType:(NSString *)type;

// Refer
- (NSString *)fieldNameForReferTag:(NSString *)tag;
- (NSString *)bibTeXTypeForReferType:(NSString *)type;
- (nullable NSString *)referTagForBibTeXFieldName:(NSString *)name;
- (NSString *)referTypeForBibTeXType:(NSString *)type;

// MARC
- (nullable NSString *)fieldNameForMARCTag:(NSString *)tag subTag:(NSString *)subTag;
- (nullable NSString *)fieldNameForUNIMARCTag:(NSString *)tag subTag:(NSString *)subTag;

// JSTOR
- (nullable NSString *)fieldNameForJSTORTag:(NSString *)tag;
- (nullable NSString *)fieldNameForJSTORDescription:(NSString *)name;

// Web of Science
- (NSString *)bibTeXTypeForWebOfScienceType:(NSString *)type;
- (nullable NSString *)fieldNameForWebOfScienceTag:(NSString *)tag;
- (nullable NSString *)fieldNameForWebOfScienceDescription:(NSString *)name;

// Dublin Core
- (nullable NSString *)fieldNameForDublinCoreTerm:(NSString *)term;
- (nullable NSString *)bibTeXTypeForDublinCoreType:(NSString *)type;

// HCite
- (NSString *)bibTeXTypeForHCiteType:(NSString *)type;

// MODS
- (nullable NSDictionary<NSString *, NSArray<NSString *> *> *)MODSGenresForBibTeXType:(NSString *)type;

// Character sets for format parsing and group splitting
- (NSCharacterSet *)invalidCharactersForField:(NSString *)fieldName;
- (NSCharacterSet *)strictInvalidCharactersForField:(NSString *)fieldName;
- (NSCharacterSet *)veryStrictInvalidCharactersForField:(NSString *)fieldName;
@property (nonatomic, readonly) NSCharacterSet *invalidFieldNameCharacterSet;
@property (nonatomic, readonly) NSCharacterSet *fragileCiteKeyCharacterSet;
- (NSCharacterSet *)separatorCharacterSetForField:(NSString *)fieldName;

// Fields for autogeneration formats
@property (nonatomic, copy) NSArray<NSString *> *requiredFieldsForCiteKey;
@property (nonatomic, copy) NSArray<NSString *> *requiredFieldsForLocalFile;

@end

#pragma mark -

@interface NSString (BDSKTypeExtensions)
@property (nonatomic, readonly) BOOL isBooleanField;
@property (nonatomic, readonly) BOOL isTriStateField;
@property (nonatomic, readonly) BOOL isRatingField;
@property (nonatomic, readonly) BOOL isIntegerField;
@property (nonatomic, readonly) BOOL isLocalFileField;
@property (nonatomic, readonly) BOOL isRemoteURLField;
@property (nonatomic, readonly) BOOL isURLField;
// the next 3 also match BDSKLinkedFileString and/or BDSKRemoteURLString
@property (nonatomic, readonly) BOOL isGeneralLocalFileField;
@property (nonatomic, readonly) BOOL isGeneralRemoteURLField;
@property (nonatomic, readonly) BOOL isGeneralURLField;
@property (nonatomic, readonly) BOOL isPersonField;
@property (nonatomic, readonly) BOOL isCitationField;
@property (nonatomic, readonly) BOOL isNoteField;
@property (nonatomic, readonly) BOOL isNumericField;
@property (nonatomic, readonly) BOOL isTitleField;
@property (nonatomic, readonly) BOOL isContainerField;
// isSingleValuedField checks invalid group fields and single valued group fields; single valuedGroupFields doesn't include the invalid ones, which are single valued as well
@property (nonatomic, readonly) BOOL isSingleValuedField;
@property (nonatomic, readonly) BOOL isInvalidGroupField;
@property (nonatomic, readonly) BOOL isSingleValuedGroupField;
@end

NS_ASSUME_NONNULL_END
