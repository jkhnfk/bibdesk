//
//  BDSKFindController.h
//  Bibdesk
//
//  Created by Adam Maxwell on 06/21/05.
//
/*
 This software is Copyright (c) 2005
 Adam Maxwell. All rights reserved.
 
 Redistribution and use in source and binary forms, with or without
 modification, are permitted provided that the following conditions
 are met:
 
 - Redistributions of source code must retain the above copyright
 notice, this list of conditions and the following disclaimer.
 
 - Redistributions in binary form must reproduce the above copyright
 notice, this list of conditions and the following disclaimer in
 the documentation and/or other materials provided with the
 distribution.
 
 - Neither the name of Adam Maxwell nor the names of any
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

#import <Cocoa/Cocoa.h>
#import "BDSKStatusBar.h"

NS_ASSUME_NONNULL_BEGIN

typedef NS_ENUM(NSInteger, BDSKSearchType) {
    BDSKSearchTextual = 0,
    BDSKSearchRegex = 1
};

typedef NS_ENUM(NSInteger, BDSKSearchScope) {
    BDSKSearchContains = 0,
    BDSKSearchStartsWith = 1,
    BDSKSearchWholeField = 2,
    BDSKSearchEndsWith = 3,
};

typedef NS_ENUM(NSInteger, BDSKSearchOperation) {
    BDSKOperationFindAndReplace = 0,
    BDSKOperationOverwrite = 1,
    BDSKOperationPrepend = 2,
    BDSKOperationAppend = 3,
};

@class BibDocument, BibItem;

@interface BDSKFindController : NSWindowController <NSTouchBarDelegate> {    
    // outlets
    NSComboBox *fieldToSearchComboBox;
    NSPopUpButton *searchTypePopUpButton;
    NSPopUpButton *searchScopePopUpButton;
    NSButton *ignoreCaseCheckbox;
    NSButton *shownScopeRadioButton;
    NSButton *selectedScopeRadioButton;
    NSComboBox *findComboBox;
    NSComboBox *replaceComboBox;
    NSButton *findAsMacroCheckbox;
    NSButton *replaceAsMacroCheckbox;
    NSButton *nextButton;
    NSButton *previousButton;
    NSButton *replaceAndFindButton;
    NSButton *replaceButton;
    NSButton *replaceAllButton;
    NSView *controlsView;
    NSButton *shouldSetWhenEmptyCheckbox;
    NSBox *findOptionsBox;
    BDSKStatusBar *statusBar;
    NSObjectController *objectController;
	
	NSTextView *findFieldEditor;
	NSMutableArray<NSString *> *findHistory;
	NSMutableArray<NSString *> *replaceHistory;
	NSString *findString;
	NSString *replaceString;
	BDSKSearchType searchType;
	BDSKSearchScope searchScope;
	BOOL ignoreCase;
	BOOL wrapAround;
	BOOL searchSelection;
	BOOL findAsMacro;
	BOOL replaceAsMacro;
	BOOL shouldSetWhenEmpty;
    BDSKSearchOperation operation;
	NSString *replaceLabel;
	NSString *replaceAllTooltip;
}

/*!
    @method     sharedFindController
    @abstract   Returns the shared instance of the find controller.  This object operates on the current
                document from the NSDocumentController.
    @discussion (comprehensive description)
    @result     (description)
*/
@property (class, nonatomic, readonly) BDSKFindController *sharedFindController;

@property (nonatomic, nullable, strong) IBOutlet NSComboBox *fieldToSearchComboBox;
@property (nonatomic, nullable, strong) IBOutlet NSPopUpButton *searchTypePopUpButton;
@property (nonatomic, nullable, strong) IBOutlet NSPopUpButton *searchScopePopUpButton;
@property (nonatomic, nullable, strong) IBOutlet NSButton *ignoreCaseCheckbox;
@property (nonatomic, nullable, strong) IBOutlet NSButton *shownScopeRadioButton;
@property (nonatomic, nullable, strong) IBOutlet NSButton *selectedScopeRadioButton;
@property (nonatomic, nullable, strong) IBOutlet NSComboBox *findComboBox;
@property (nonatomic, nullable, strong) IBOutlet NSComboBox *replaceComboBox;
@property (nonatomic, nullable, strong) IBOutlet NSButton *findAsMacroCheckbox;
@property (nonatomic, nullable, strong) IBOutlet NSButton *replaceAsMacroCheckbox;
@property (nonatomic, nullable, strong) IBOutlet NSButton *nextButton;
@property (nonatomic, nullable, strong) IBOutlet NSButton *previousButton;
@property (nonatomic, nullable, strong) IBOutlet NSButton *replaceAndFindButton;
@property (nonatomic, nullable, strong) IBOutlet NSButton *replaceButton;
@property (nonatomic, nullable, strong) IBOutlet NSButton *replaceAllButton;
@property (nonatomic, nullable, strong) IBOutlet NSView *controlsView;
@property (nonatomic, nullable, strong) IBOutlet NSButton *shouldSetWhenEmptyCheckbox;
@property (nonatomic, nullable, strong) IBOutlet NSBox *findOptionsBox;
@property (nonatomic, nullable, strong) IBOutlet BDSKStatusBar *statusBar;
@property (nonatomic, nullable, strong) IBOutlet NSObjectController *objectController;

    /*!
    @method     updateUI
    @abstract   Call this after changing a UI element (button, field, etc); it performs some validation.
    @discussion (comprehensive description)
*/
- (void)updateUI;

/*!
    @method     regexIsValid:
    @abstract   Check to make sure the regular expression is valid.  AGRegex returns nil if the
                regex is not valid.
    @discussion (comprehensive description)
    @param      value (description)
    @result     (description)
*/
- (BOOL)regexIsValid:(NSString *)value;

/*!
    @method     stringIsValidAsComplexString:errorMessage:
    @abstract   Wrapper around exception handling to check for problems parsing the complex strings as
                BibTeX strings.  Returns an error message by reference if the string was not valid.
    @discussion (comprehensive description)
    @param      btstring BibTeX macro string
    @param      errString (description)
    @result     (description)
*/
- (BOOL)stringIsValidAsComplexString:(NSString *)btstring errorMessage:(NSString * _Nullable * _Nullable)errString;

- (IBAction)openHelp:(nullable id)sender;

@property (nonatomic) BDSKSearchOperation operation;
@property (nonatomic, strong) NSString *field;
@property (nonatomic, strong) NSString *findString;
@property (nonatomic, strong) NSString *replaceString;
@property (nonatomic) BDSKSearchType searchType;
@property (nonatomic) BDSKSearchScope searchScope;
@property (nonatomic) BOOL ignoreCase;
@property (nonatomic) BOOL wrapAround;
@property (nonatomic) BOOL searchSelection;
@property (nonatomic) BOOL findAsMacro;
@property (nonatomic) BOOL replaceAsMacro;
@property (nonatomic) BOOL shouldSetWhenEmpty;
@property (nonatomic, strong) NSString *replaceAllTooltip;
@property (nonatomic, strong) NSString *replaceLabel;

- (BOOL)validateField:(id _Nullable * _Nonnull)value error:(NSError **)error;
- (BOOL)validateFindString:(id _Nullable * _Nonnull)value error:(NSError **)error;
- (BOOL)validateReplaceString:(id _Nullable * _Nonnull)value error:(NSError **)error;
- (BOOL)validateSearchType:(id _Nullable * _Nonnull)value error:(NSError **)error;
- (BOOL)validateSearchScope:(id _Nullable * _Nonnull)value error:(NSError **)error;
- (BOOL)validateIgnoreCase:(id _Nullable * _Nonnull)value error:(NSError **)error;
- (BOOL)validateSearchSelection:(id _Nullable * _Nonnull)value error:(NSError **)error;
- (BOOL)validateFindAsMacro:(id _Nullable * _Nonnull)value error:(NSError **)error;
- (BOOL)validateReplaceAsMacro:(id _Nullable * _Nonnull)value error:(NSError **)error;
- (BOOL)validateOperation:(id _Nullable * _Nonnull)value error:(NSError **)error;

- (NSArray<NSString *> *)findHistory;
- (NSUInteger)countOfFindHistory;
- (NSString *)objectInFindHistoryAtIndex:(NSUInteger)index;
- (void)insertObject:(NSString *)obj inFindHistoryAtIndex:(NSUInteger)index;
- (void)removeObjectFromFindHistoryAtIndex:(NSUInteger)index;

- (NSArray<NSString *> *)replaceHistory;
- (NSUInteger)countOfReplaceHistory;
- (NSString *)objectInReplaceHistoryAtIndex:(NSUInteger)index;
- (void)insertObject:(NSString *)obj inReplaceHistoryAtIndex:(NSUInteger)index;
- (void)removeObjectFromReplaceHistoryAtIndex:(NSUInteger)index;

- (IBAction)toggleStatusBar:(nullable id)sender;

// general find panel action, the actual action depends on the sender's tag
- (IBAction)performFindPanelAction:(nullable id)sender;

- (void)setFindFromSelection;

/*!
    @method     replace
    @abstract   Replaces in the selected item if there is a selection.
    @discussion (comprehensive description)
*/
- (void)replace;

/*!
    @method     findAndHighlightWithReplace:next:
    @abstract   Replaces in the selected item if there is a selection and replace is YES, then highlights the next match.
                Search wraps around by default.
    @discussion (comprehensive description)
    @param      replace (description)
    @param      next (description)
*/
- (void)findAndHighlightWithReplace:(BOOL)replace next:(BOOL)next;

/*!
    @method     replaceAllInSelection:
    @abstract   Replaces in all items. Uses the selected items if selected is YES, otherwise uses the current selection.
                Search wraps around by default.
    @discussion (comprehensive description)
    @param      selection (description)
*/
- (void)replaceAllInSelection:(BOOL)selection;

/*!
    @method     currentFoundItemsInDocument:
    @abstract   Returns an array of BibItems representing the current search results for the given document.
    @discussion (comprehensive description)
    @param      theDocument (description)
    @result     (description)
*/
- (nullable NSArray<BibItem *> *)currentFoundItemsInDocument:(BibDocument *)theDocument;

/*!
    @method     findAndReplaceInItems:ofDocument:
    @abstract   Does a find-and-replace on all the items in arrayOfPubs for the given document
    @discussion (comprehensive description)
    @param      arrayOfPubs Array of BibItems
    @param      theDocument The document containing the publications
    @result     The number of replacements made
*/
- (NSUInteger)findAndReplaceInItems:(NSArray<BibItem *> *)arrayOfPubs ofDocument:(BibDocument *)theDocument;

@end

NS_ASSUME_NONNULL_END
