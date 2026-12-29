// BibItem.h
// Created by Michael McCracken on Tue Dec 18 2001.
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

/*!
@header BibItem.h
 @discussion This file defines the BibItem model class.
 */

#import <Cocoa/Cocoa.h>
#import "BDSKFormatParser.h"
#import "BDSKLinkedFile.h"
#import "BDSKItemDownload.h"

NS_ASSUME_NONNULL_BEGIN

extern NSString * const BDSKBibItemKeyKey;
extern NSString * const BDSKBibItemOldValueKey;
extern NSString * const BDSKBibItemNewValueKey;

extern NSString * const BDSKBibItemIdentifierURLKey;
extern NSString * const BDSKBibItemURLsKey;

extern NSString * const BDSKItemDownloadKey;

extern NSString * const BDSKBibItemURLScheme;

typedef NS_ENUM(NSInteger, BDSKCrossrefError) {
    BDSKNoCrossrefError,
    BDSKSelfCrossrefError,
    BDSKChainCrossrefError,
    BDSKIsCrossreffedCrossrefError
};

typedef NS_OPTIONS(NSUInteger, BDSKRemoveFieldsOption) {
    BDSKRemoveNoFields = 0,
    BDSKRemoveLocalFileFields = 1 << 0,
    BDSKRemoveRemoteURLFields = 1 << 1,
};

typedef NS_OPTIONS(NSUInteger, BDSKBibTeXOption) {
    BDSKBibTeXOptionTeXify = 1 << 0,
    BDSKBibTeXOptionDropLinkedURLs = 1 << 1,
    BDSKBibTeXOptionDropNonStandard = 1 << 2,
    BDSKBibTeXOptionDropInternal = BDSKBibTeXOptionDropLinkedURLs | BDSKBibTeXOptionDropNonStandard,
    BDSKBibTeXOptionRedirectRelativeFiles = 1 << 3
};

typedef NS_ENUM(NSInteger, BDSKFieldAction) {
    BDSKFieldActionIgnore = 0,
    BDSKFieldActionUnchange = 1,
    BDSKFieldActionSet = 2,
    BDSKFieldActionAppend = 3,
    BDSKFieldActionAsk = 4
};

@class BibDocument, BDSKCategoryGroup, BibAuthor, BDSKFieldCollection, BDSKTemplate, BDSKPublicationsArray, BDSKMacroResolver, BDSKMacro;
@protocol BDSKOwner;

/*!
@class BibItem
@abstract The model class for individual citations
@discussion This is the data model class that encapsulates each Bibtex entry. BibItems are created for each entry in a file, and a BibDocument keeps collections of BibItems. They are also created in response to drag-in or paste operations containing BibTeX source. Their textvalue method is used to provide the text that is written to a file on saves.

*/
@interface BibItem : NSObject <NSCopying, NSSecureCoding, BDSKParseableItem, BDSKLinkedFileDelegate, BDSKItemDownloadDelegate> {
    NSString *citeKey;
	NSString *pubType;
    NSMutableDictionary<NSString *, NSString *> *pubFields;
    NSMutableDictionary<NSString *, NSArray<BibAuthor *> *> *people;
    NSInteger month;
    NSInteger year;
	NSDate *dateAdded;
	NSDate *dateModified;
	NSMutableDictionary<NSString *, NSHashTable *> *groups;
    NSMutableDictionary<NSString *, NSURL *> *URLs;
    NSNumber * fileOrder;
    NSMutableSet<BDSKLinkedFile *> *filesToBeFiled;
	__weak id<BDSKOwner> owner;
    BDSKMacroResolver *macroResolver;
    BDSKFieldCollection *templateFields;
    NSInteger itemIndex;
    CGFloat searchScore;
    NSURL *identifierURL;
    NSMutableArray<BDSKLinkedFile *> *files;
    NSMutableArray<BDSKItemDownload *> *downloads;
    NSString *editedField;
    NSMutableString *editedValue;
    struct _biFlags {
        unsigned int hasBeenEdited:1;
        unsigned int hasEditedCiteKey:1;
        unsigned int localUrlNeedsToBeFiled:1;
        unsigned int spotlightMetadataChanged:1;
        unsigned int createdFilesArray:1;
        unsigned int imported:1;
    } biFlags;
}

@property (class, nonatomic, readonly) NSString *defaultCiteKey;
@property (class, nonatomic, readonly) NSString *placeholderCiteKey;

+ (NSData *)archivedPublications:(NSArray<BibItem *> *)array;
+ (NSArray<BibItem *> *)publicationsFromPasteboard:(NSPasteboard *)pboard macroResolver:(nullable BDSKMacroResolver *)aMacroResolver;

- (id)copyWithMacroResolver:(nullable BDSKMacroResolver *)aMacroResolver;

- (NSArray<BDSKLinkedFile *> *)files;
- (NSUInteger)countOfFiles;
- (BDSKLinkedFile *)objectInFilesAtIndex:(NSUInteger)idx;
- (void)insertObject:(BDSKLinkedFile *)aFile inFilesAtIndex:(NSUInteger)idx;
- (void)insertFiles:(NSArray<BDSKLinkedFile *> *)newFiles atIndexes:(NSIndexSet *)aSet;
- (void)removeObjectFromFilesAtIndex:(NSUInteger)idx;
- (void)removeFilesAtIndexes:(NSIndexSet *)aSet;
- (void)replaceObjectInFilesAtIndex:(NSUInteger)idx withObject:(BDSKLinkedFile *)aFile;
- (void)moveFilesAtIndexes:(NSIndexSet *)fromSet toIndexes:(NSIndexSet *)toSet;

- (BOOL)addFileForURL:(NSURL *)aURL autoFile:(BOOL)shouldAutoFile runScriptHook:(BOOL)runScriptHook;

- (void)addURLString:(NSString *)urlString;

- (BOOL)migrateFilesWithRemoveOptions:(BDSKRemoveFieldsOption)removeMask numberOfAddedFiles:(NSInteger * _Nullable)numberOfAddedFiles numberOfRemovedFields:(NSInteger * _Nullable)numberOfRemovedFields error:(NSError **)outError;

@property (nonatomic, readonly) NSArray<BDSKLinkedFile *> *localFiles;
@property (nonatomic, readonly) NSArray<BDSKLinkedFile *> *existingLocalFiles;
@property (nonatomic, readonly) NSArray<BDSKLinkedFile *> *remoteURLs;

@property (nonatomic, nullable, readonly) NSArray<BDSKItemDownload *> *downloads;
   
@property (nonatomic, readonly) NSArray<BDSKMacro *> *usedMacros;
@property (nonatomic, readonly) NSArray<BDSKMacro *> *usedLocalMacros;

- (nullable NSURL *)suggestedURLForLinkedFile:(BDSKLinkedFile *)file;
- (BOOL)canSetURLForLinkedFile:(BDSKLinkedFile *)file;
- (BOOL)autoFileLinkedFile:(BDSKLinkedFile *)file;
@property (nonatomic, nullable, readonly) NSSet<BDSKLinkedFile *> *filesToBeFiled;
- (void)addFileToBeFiled:(BDSKLinkedFile *)file;
- (void)removeFileToBeFiled:(BDSKLinkedFile *)file;

@property (nonatomic) BOOL localUrlNeedsToBeFiled;
- (BOOL)autoFileLocalUrl;
- (nullable NSURL *)suggestedURLForField:(NSString *)field;
- (BOOL)canSetURLForField:(NSString *)field;

- (void)basePathDidChange;

/*!
     @method init
     @abstract Initializes an alloc'd BibItem to a default type, empty authors array and createdDate the current date. 
     @discussion This initializer should be used for a newly added BibItem only, as it sets the created date. It calls the designated initializer. 
     @result The receiver, initialized to the default type, containing an an empty pubFields fieldsDict, empty authors authArray, and with date created and modified set to the current date.
*/
- (instancetype)init;

/*!
     @method initWithType:citeKey:pubFields:filesA:isNew:
     @abstract Initializes an alloc'd BibItem to a type and allows to set the authors. This is the designated intializer.
     @discussion This lets you set the type and the Authors array at initialization time. Call it with an empty array for authArray if you don't want to do that -<em>Don't use nil</em> The authors array is kept up but isn't used much right now. This will change. The createdDate should be nil when the BibItem is not newly added, such as in a parser. 
     @param key The cite key. Pass nil to generate the cite key.
     @param type A string representing the type of entry this item is - used to make the BibItem have the right entries in its dictionary.
     @param fieldsDict The dictionary of fields to initialize the item with.
     @param files The array of linked files and URLs to initialize the item with.
     @param fromFile Boolean determines if the item is new for the BibTeX document. Determines if the date-added should be set. Should be NO unless when reading the BibTeX source file.
     @result The receiver, initialized to type and containing authors authArray.
*/
- (instancetype)initWithType:(NSString *)type citeKey:(nullable NSString *)key pubFields:(nullable NSDictionary<NSString *, NSString *> *)fieldsDict files:(nullable NSArray<BDSKLinkedFile *> *)filesArray fromFile:(BOOL)fromFile NS_DESIGNATED_INITIALIZER;

- (instancetype)initWithType:(NSString *)type citeKey:(nullable NSString *)key pubFields:(nullable NSDictionary<NSString *, NSString *> *)fieldsDict;

- (instancetype)initWithType:(NSString *)type citeKey:(nullable NSString *)key pubFields:(nullable NSMutableDictionary<NSString *, NSString *> *)fieldsDict URLStrings:(nullable NSArray<NSString *> *)urlsArray;

- (instancetype)initWithCoder:(NSCoder *)coder NS_DESIGNATED_INITIALIZER;

/*!
    @method dealloc
    @abstract deallocates the receiver and its data objects.
*/
- (void)dealloc;

@property (nonatomic, nullable, weak) id<BDSKOwner> owner;

@property (nonatomic, nullable, strong) BDSKMacroResolver *macroResolver;

@property (nonatomic, nullable, readonly) NSUndoManager *undoManager;

// ----------------------------------------------------------------------------------------
// comparisons
// ----------------------------------------------------------------------------------------

- (BOOL)isEqualToItem:(BibItem *)aBI;
- (BOOL)isEquivalent:(id)aBI;

@property (nonatomic, readonly) NSUInteger equivalenceHash;

// accessors for fileorder
@property (nonatomic, nullable, strong) NSNumber *fileOrder;

/* Methods for handling people objects (BibAuthors) which may be any people type (Author, Editor, etc.)
*/
- (void)rebuildPeopleIfNeeded;
@property (nonatomic, readonly) NSSet<BibAuthor *> *allPeople;
- (NSArray<BibAuthor *> *)peopleArrayForField:(NSString *)field;
- (NSArray<BibAuthor *> *)peopleArrayForField:(NSString *)field inherit:(BOOL)inherit;
@property (nonatomic, readonly) NSDictionary<NSString *, NSArray<BibAuthor *> *> *people;
- (NSDictionary<NSString *, NSArray<BibAuthor *> *> *)peopleInheriting:(BOOL)inherit;

@property (nonatomic, readonly) BDSKFieldCollection *personFields;

/*!
    @method     peopleStringForDisplayFromField:
    @abstract   Returns a string of names according to the user's display prefs (using -[BibAuthor displayName]).
    @discussion (comprehensive description)
    @param      field (description)
    @result     (description)
*/
- (nullable NSString *)peopleStringForDisplayFromField:(NSString *)field;

/*!
    @method numberOfAuthors
    @abstract Calls numberOfAuthorsInheriting: with inherit set to YES. 
    @discussion (discussion)
    
*/
@property (nonatomic, readonly) NSInteger numberOfAuthors;

/*!
    @method numberOfAuthorsInheriting:
    @abstract Returns the number of authors.
	@param inherit Boolean, if set follows the Crossref to find inherited authors.
    @discussion (discussion)
    
*/
- (NSInteger)numberOfAuthorsInheriting:(BOOL)inherit;

/*!
    @method pubAuthors
    @abstract Calls pubAuthorsInheriting: with inherit set to YES. 
    @discussion (discussion)
    
*/
@property (nonatomic, readonly) NSArray<BibAuthor *> *pubAuthors;

/*!
    @method pubAuthorsInheriting:
    @abstract Returns the authors array of the publication.
	@param inherit Boolean, if set follows the Crossref to find inherited authors.
    @discussion (discussion)
    
*/
- (NSArray<BibAuthor *> *)pubAuthorsInheriting:(BOOL)inherit;

/*!
    @method authorAtIndex:
    @abstract Calls authorAtIndex:inherit: with inherit set to YES. 
	@param index The index for the author
    @discussion zero-based indexing
    
*/
- (BibAuthor *)authorAtIndex:(NSUInteger)index;

/*!
    @method authorAtIndex:inherit:
    @abstract Returns the author at index index.
	@param index The index for the author
	@param inherit Boolean, if set follows the Crossref to find inherited authors.
    @discussion zero-based indexing
    
*/
- (BibAuthor *)authorAtIndex:(NSUInteger)index inherit:(BOOL)inherit;

@property (nonatomic, nullable, readonly) BibAuthor *firstAuthor;
@property (nonatomic, nullable, readonly) BibAuthor *secondAuthor;
@property (nonatomic, nullable, readonly) BibAuthor *thirdAuthor;
@property (nonatomic, nullable, readonly) BibAuthor *lastAuthor;

/*!
    @method bibTeXAuthorString
    @abstract Calls bibTeXAuthorStringNormalized:inherit: with normalized set to NO and inherit set to YES.
    @discussion (discussion)
    
*/
@property (nonatomic, readonly) NSString *bibTeXAuthorString;

/*!
    @method bibTeXAuthorStringNormalized:
    @abstract Calls bibTeXAuthorStringNormalized:inherit: with inherit set to YES.
	@param normalized Boolean, if set uses the normalized names of the authors. 
    @discussion (discussion)
    
*/
- (NSString *)bibTeXAuthorStringNormalized:(BOOL)normalized;

/*!
    @method bibTeXAuthorStringNormalized:inherit:
    @abstract Returns the BibTeX string value for the authors. 
	@param normalized Boolean, if set uses the normalized names of the authors. 
	@param inherit Boolean, if set follows the Crossref to find inherited authors.
    @discussion (discussion)
    
*/
- (NSString *)bibTeXAuthorStringNormalized:(BOOL)normalized inherit:(BOOL)inherit;

/*!
    @method     bibTeXNameStringForField:normalized:inherit:
    @abstract   Returns a string of BibTeX names, possibly normalized and inherited, for the given field.
    @discussion (comprehensive description)
    @param      field (description)
    @param      normalized (description)
    @param      inherit (description)
    @result     (description)
*/
- (NSString *)bibTeXNameStringForField:(NSString *)field normalized:(BOOL)normalized inherit:(BOOL)inherit;

@property (nonatomic, readonly) NSArray<BibAuthor *> *pubEditors;

/*!
    @method numberOfAuthorsOrEditors
    @abstract Calls numberOfAuthorsOrEditorsInheriting: with inherit set to YES. 
    @discussion (discussion)
    
*/
@property (nonatomic, readonly) NSInteger numberOfAuthorsOrEditors;

/*!
    @method numberOfAuthorsOrEditorsInheriting:
    @abstract Returns the number of authors or editors.
	@param inherit Boolean, if set follows the Crossref to find inherited authors.
    @discussion (discussion)
    
*/
- (NSInteger)numberOfAuthorsOrEditorsInheriting:(BOOL)inherit;

/*!
    @method pubAuthorsOrEditors
    @abstract Calls pubAuthorsOrEditorsInheriting: with inherit set to YES. 
    @discussion (discussion)
    
*/
@property (nonatomic, readonly) NSArray<BibAuthor *> *pubAuthorsOrEditors;

/*!
    @method pubAuthorsOrEditorsInheriting:
    @abstract Returns the authors or editors array of the publication.
	@param inherit Boolean, if set follows the Crossref to find inherited authors.
    @discussion (discussion)
    
*/
- (NSArray<BibAuthor *> *)pubAuthorsOrEditorsInheriting:(BOOL)inherit;

/*!
    @method authorOrEditorAtIndex:
    @abstract Calls authorOrEditorAtIndex:inherit: with inherit set to YES. 
	@param index The index for the author
    @discussion zero-based indexing
    
*/
- (BibAuthor *)authorOrEditorAtIndex:(NSUInteger)index;

/*!
    @method authorOrEditorAtIndex:inherit:
    @abstract Returns the author or editor at index index.
	@param index The index for the author
	@param inherit Boolean, if set follows the Crossref to find inherited authors.
    @discussion zero-based indexing
    
*/
- (BibAuthor *)authorOrEditorAtIndex:(NSUInteger)index inherit:(BOOL)inherit;

@property (nonatomic, nullable, readonly) BibAuthor *firstAuthorOrEditor;
@property (nonatomic, nullable, readonly) BibAuthor *secondAuthorOrEditor;
@property (nonatomic, nullable, readonly) BibAuthor *thirdAuthorOrEditor;
@property (nonatomic, nullable, readonly) BibAuthor *lastAuthorOrEditor;

/*!
    @method crossrefParent
    @abstract Returns the item linked to by the Crossref field, or nil when the Crossref field is not set or the item cannot be found. 
    @discussion (discussion)
    
*/
@property (nonatomic, nullable, readonly) BibItem *crossrefParent;

/*!
    @method title
    @abstract Returns the title. This can be inherited from the Crossref parent. 
    @discussion (discussion)
    
*/
@property (nonatomic, readonly) NSString *title;

/*!
    @method displayTitle
    @abstract Returns the title used for displays and dragged file names. This can be inherited from the Crossref parent. It is never nil or an empty string.
    @discussion (discussion)
    
*/
@property (nonatomic, readonly) NSString *displayTitle;

/*!
    @method container
    @abstract Returns the title of the container item, such as the proceedings or journal. 
    @discussion (discussion)
    
*/
@property (nonatomic, readonly) NSString *container;

@property (nonatomic, readonly) NSString *sortingTitle;
@property (nonatomic, readonly) NSString *sortingContainer;
@property (nonatomic, readonly) NSString *sortingBooktitle;

/*!
    @method date
    @abstract Returns the date, formed from the Year and Month fields.
    @discussion Can be inherited.
    
*/
@property (nonatomic, nullable, readonly) NSDate *date;
@property (nonatomic, nullable, readonly) NSString *formattedDate;

@property (nonatomic, nullable, readonly) NSDate *dateAdded;
@property (nonatomic, nullable, readonly) NSDate *dateModified;

+ (void)markItemsAsNew:(NSArray<BibItem *> *)items;

/*!
	@method     pubType
	@abstract   Returns the publication type.
	@discussion -
*/
@property (nonatomic, strong) NSString *pubType;

/*!
    @method     rating
    @abstract   The value of the rating field as an integer.
    @discussion (comprehensive description)
*/
@property (nonatomic) NSUInteger rating;

@property (nonatomic, nullable, strong) NSColor *color;

/*!
    @method     setField:toRatingValue:
    @abstract   Sets an integer-type field value 0--5
    @discussion (comprehensive description)
    @param      field (description)
    @param      rating (description)
*/
- (void)setField:(NSString *)field toRatingValue:(NSInteger)rating;

/*!
    @method     ratingValueOfField:
    @abstract   Returns the rating value of a field (0--5)
    @discussion (comprehensive description)
    @param      field (description)
    @result     (description)
*/
- (NSInteger)ratingValueOfField:(NSString *)field;

/*!
    @method     boolValueOfField:
    @abstract   Returns the boolean value of a string stored in the item's pubFields dictionary
    @discussion (comprehensive description)
    @param      field (description)
    @result     (description)
*/
- (BOOL)boolValueOfField:(NSString *)field;

/*!
    @method     setField:toBoolValue:
    @abstract   Sets a boolean type field to a string of Yes or No
    @discussion (comprehensive description)
    @param      field (description)
    @param      boolValue (description)
*/
- (void)setField:(NSString *)field toBoolValue:(BOOL)boolValue;


/*!
    @method     triStateValueOfField:
    @abstract   Returns the value of a string stored in the item's pubFields dictionary as an NSControlStateValue
    @discussion (comprehensive description)
    @param      field (description)
    @result     (description)
*/
- (NSControlStateValue)triStateValueOfField:(NSString *)field;

/*!
    @method     setField:toTriStateValue:
    @abstract   Sets a checkbox (aka boolean) type field to a string of Yes or No or "-" for mixed. (or a localized variant)
    @discussion (comprehensive description)
    @param      field (description)
    @param      triStateValue - one of NS{On,Off,Mixed}State
*/

- (void)setField:(NSString *)field toTriStateValue:(NSControlStateValue)triStateValue;
    
/*!
    @method     integerValueOfField:
    @abstract   Returns the value of a string stored in the item's pubFields dictionary as an NSInteger. Only for boolean, rating or tri-state fields.
    @discussion (comprehensive description)
    @param      field (description)
    @result     (description)
*/
- (NSInteger)integerValueOfField:(NSString *)field;

/*!
    @method     stringValueOfField:
    @abstract   Calls stringValueOfField:inherit: with inherit set to NO
    @discussion (comprehensive description)
    @param      field (description)
    @result     (description)
*/
- (NSString *)stringValueOfField:(NSString *)field;

/*!
    @method     stringValueOfField:inherit:
    @abstract   Returns the proper string value of a field in the item's pubFields dictionary
    @discussion Returns boolean and rating fields as parsed strings. Note those are never inherited. Also supports Cite Key and Type. 
    @param      field (description)
    @param      inherit (description)
    @result     (description)
*/
- (NSString *)stringValueOfField:(NSString *)field inherit:(BOOL)inherit;

/*!
    @method     setField:toStringValue:
    @abstract   Sets field to the string value, using proper setting depending on the type of field. 
    @discussion (comprehensive description)
    @param      field (description)
    @param      boolValue (description)
*/
- (void)setField:(NSString *)field toStringValue:(nullable NSString *)value;

- (NSArray<BibItem *> *)citationValueOfField:(NSString *)field;

- (id)displayValueOfField:(NSString *)field;

/*!
    @method     hasBeenEdited
    @abstract   Returns YES if the BibItem has been edited (type or metadata changed) externally.
    @discussion (comprehensive description)
    @result     (description)
*/
@property (nonatomic, readonly) BOOL hasBeenEdited;

/*!
    @method suggestedCiteKey
    @abstract Returns a suggested cite key based on the receiver
    @discussion Returns a suggested cite key based on the cite key format and the receivers publication  data. 
    @result The suggested cite key string
*/
@property (nonatomic, readonly) NSString *suggestedCiteKey;

- (BOOL)isValidCiteKey:(nullable NSString *)proposedCiteKey;

@property (nonatomic, readonly) BOOL hasEmptyOrDefaultCiteKey;

@property (nonatomic, readonly) BOOL needsToAutogenerateCiteKey;
@property (nonatomic, readonly) BOOL canAutogenerateCiteKey;

/*
 @method canSetCrossref:
 @abstract Returns an integer error code indicating whether the combination of the current crossref and citekey would lead to a crossref chain
 @discussion -
 @result 0: no problem, 1: crossref to self, 2: crossref to item with crossref, 3: self is crossreffed
 */
- (BDSKCrossrefError)canSetCrossref:(nullable NSString *)aCrossref;

/*
 @method canSetCiteKey:
 @abstract Returns an integer error code indicating whether the combination of crossref and the current citekey would lead to a crossref chain
 @discussion -
 @result 0: no problem, 1: crossref to self, 2: crossref to item with crossref, 3: self is crossreffed
 */
- (BDSKCrossrefError)canSetCiteKey:(nullable NSString *)aCiteKey;

/*!
	@method     citeKey
	@abstract   returns the cite key, sets a suggested cite key if undefined.
	@discussion -
*/
@property (nonatomic, strong) NSString *citeKey;

@property (nonatomic, copy) NSDictionary<NSString *, NSString *> *pubFields;

- (void)setField: (NSString *)key toValue: (nullable NSString *)value;

/*!
    @method valueOfField:
    @abstract Calls valueOfField:inherit: with inherit set to YES. 
	@param key The field name.
    @discussion (discussion)
    
*/
- (NSString *)valueOfField: (NSString *)key;

/*!
    @method valueOfField:inherit:
    @abstract Returns the value of a field. 
	@param key The field name.
	@param inherit Boolean, if set follows the Crossref to find inherited date.
    @discussion (discussion)
    
*/
- (NSString *)valueOfField: (NSString *)key inherit: (BOOL)inherit;

@property (nonatomic, readonly) NSArray<NSString *> *allFieldNames;

@property (nonatomic, nullable, strong) NSString *editedField;
@property (nonatomic, nullable, strong) NSString *editedValue;

- (NSString *)searchStringForField:(NSString *)field;

/*!
    @method     matchesSubstring:inField:
    @abstract   Used for searching methods; handles various field types.
    @discussion (comprehensive description)
    @param      substring The string to search for, which may be a string representation of a boolean or date    @param      field The BibItem field
    @result     (description)
*/
- (BOOL)matchesSubstring:(NSString *)substring inField:(NSString *)field;

@property (nonatomic, readonly) NSDictionary<NSString *, id> *searchIndexInfo;
- (NSDictionary<NSString *, id> *)metadataCacheInfoForUpdate:(BOOL)update;
@property (nonatomic, readonly) id completionObject;
- (BOOL)matchesString:(NSString *)searchterm;

/*!
    @method bibTeXString
    @abstract  returns the bibtex source for this bib item.  Is TeXified based on default preferences for the application.    
*/
@property (nonatomic, readonly) NSString *bibTeXString;

- (NSString *)bibTeXStringWithOptions:(BDSKBibTeXOption)options;

- (NSData *)bibTeXDataWithOptions:(BDSKBibTeXOption)options relativeToPath:(nullable NSString *)basePath encoding:(NSStringEncoding)encoding error:(NSError **)outError;

@property (nonatomic, readonly) NSString *RISStringValue;
@property (nonatomic, readonly) NSString *referStringValue;

@property (nonatomic, readonly) NSXMLElement *MODSXMLValue;
@property (nonatomic, readonly) NSXMLElement *atomXMLValue;
@property (nonatomic, readonly) NSXMLElement *endNoteXMLValue;
@property (nonatomic, readonly) NSXMLElement *wordXMLValue;

@property (nonatomic, readonly) NSString *RSSStringValue;

- (NSString *)stringValueUsingTemplate:(BDSKTemplate *)template;
- (NSAttributedString *)attributedStringValueUsingTemplate:(BDSKTemplate *)template;

- (void)prepareForTemplateParsing;
- (void)cleanupAfterTemplateParsing;

@property (nonatomic, readonly) id requiredFields;
@property (nonatomic, readonly) id optionalFields;
@property (nonatomic, readonly) id defaultFields;
@property (nonatomic, readonly) id allFields;
@property (nonatomic, readonly) BDSKFieldCollection *fields;
@property (nonatomic, readonly) BDSKFieldCollection *urls;
@property (nonatomic, readonly) BDSKFieldCollection *persons;
@property (nonatomic, readonly) BDSKFieldCollection *fieldComponents;
@property (nonatomic, readonly) id authors;
@property (nonatomic, readonly) id editors;
@property (nonatomic, readonly) id authorsOrEditors;
@property (nonatomic, nullable, readonly) id keywords;
@property (nonatomic) NSInteger itemIndex;
@property (nonatomic, nullable, readonly) NSDate *currentDate;
@property (nonatomic, nullable, readonly) NSString *textSkimNotes;
@property (nonatomic, nullable, readonly) NSAttributedString *richTextSkimNotes;
@property (nonatomic, nullable, readonly) NSAttributedString *linkedText;

/*!
    @method     URLForField:
    @abstract   Returns a valid URL for the field (either a file URL or internet URL) or nil.
    @discussion Calls remote or local URL methods as appropriate to take care of percent escapes.
    @param      field (description)
    @result     (description)
*/
- (nullable NSURL *)URLForField:(NSString *)field;

/*!
    @method     remoteURL
    @abstract   Calls remoteURLForField: with the Url field.
    @discussion (comprehensive description)
    @result     (description)
*/
@property (nonatomic, nullable, readonly) NSURL *remoteURL;

/*!
    @method     remoteURLForField:
    @abstract   Returns a valid URL or nil for the given field.  Adds percent escapes as necessary, as online databases can return doi (and other?)
                string representations of URLs which are invalid according to the relevant RFC.
    @discussion (comprehensive description)
    @param      field the field name linking the local file.
    @result     (description)
*/
- (nullable NSURL *)remoteURLForField:(NSString *)field;

/*!
    @method     localUrlURL
    @abstract   Calls localFileURLForField: with the Local-Url field.
    @discussion (comprehensive description)
    @result     (description)
*/
@property (nonatomic, nullable, readonly) NSURL *localURL;

/*!
    @method     localUrlPath
    @abstract   Calls localUrlPathInheriting: with inherit set to YES. 
    @discussion -
    @result     a complete path with no tildes, or nil if an error occurred.
*/
@property (nonatomic, nullable, readonly) NSString *localUrlPath;

// NSURL equivalents of the localFilePath... methods
- (nullable NSURL *)localFileURLForField:(NSString *)field;

- (void)setField:(NSString *)field toURLValue:(nullable NSURL *)aURL;
- (void)setField:(NSString *)field toURLValue:(nullable NSURL *)aURL basePath:(nullable NSString *)basePath;

@property (nonatomic, readonly) BDSKFieldCollection *URLFields;

- (NSString *)fieldValueForFileURL:(NSURL *)aURL withFormat:(NSInteger)format;
- (NSString *)fieldValueForFileURL:(NSURL *)aURL withFormat:(NSInteger)format basePath:(nullable NSString *)basePath;

- (void)downloadURLForField:(NSString *)field options:(BDSKDownloadOption)options;
- (void)downloadLinkedFile:(BDSKLinkedFile *)linkedFile options:(BDSKDownloadOption)options;

- (BOOL)canDownloadURLForField:(NSString *)field;
- (BOOL)canDownloadLinkedFile:(BDSKLinkedFile *)linkedFile;

- (void)customFieldsDidChange:(NSNotification *)aNotification;

- (BOOL)duplicateTitleToBooktitleOverwriting:(BOOL)overwrite;

- (NSArray *)groupArrayForField:(NSString *)field;
- (NSHashTable *)groupsForField:(NSString *)field;
- (BDSKFieldAction)addToGroup:(BDSKCategoryGroup *)group handleInherited:(BDSKFieldAction)operation;
- (BDSKFieldAction)removeFromGroup:(BDSKCategoryGroup *)group handleInherited:(BDSKFieldAction)operation;
- (BDSKFieldAction)moveToGroup:(BDSKCategoryGroup *)group fromGroupNamed:(id)groupName handleInherited:(BDSKFieldAction)operation;

- (void)resetGroups;

@property (nonatomic, getter=isImported) BOOL imported;

@property (nonatomic, readonly) NSURL *identifierURL;

@property (nonatomic) CGFloat searchScore;

@property (nonatomic, nullable, readonly) NSString *skimNotesForLocalURL;

@property (nonatomic, readonly) NSURL *bdskURL;

@end


@interface BibItem (BDSKAttachmentItem)

+ (BibItem *)itemWithFileURL:(NSURL *)fileURL owner:(nullable id<BDSKOwner>)anOwner;
+ (BibItem *)itemWithURL:(NSURL *)aURL title:(nullable NSString *)aTitle owner:(nullable id<BDSKOwner>)anOwner;

+ (nullable BibItem *)itemFromPasteboard:(NSPasteboard *)pboard owner:(nullable id<BDSKOwner>)anOwner;
+ (BOOL)canReadItemFromPasteboard:(NSPasteboard *)pboard;

@end


extern const CFSetCallBacks kBDSKBibItemEqualitySetCallBacks;
extern const CFSetCallBacks kBDSKBibItemEquivalenceSetCallBacks;

NS_ASSUME_NONNULL_END
