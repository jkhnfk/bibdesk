//
//  BDSKFindController.m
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

#import "BDSKFindController.h"
#import "BDSKTypeManager.h"
#import "BibDocument.h"
#import "BDSKComplexString.h"
#import "BibDocument+Scripting.h"
#import "BibDocument_Search.h"
#import "BibDocument_Groups.h"
#import <AGRegex/AGRegex.h>
#import "BibItem.h"
#import "BDSKFiler.h"
#import "BDSKFindFieldEditor.h"
#import "BDSKLinkedFile.h"
#import "NSString_BDSKExtensions.h"
#import "NSArray_BDSKExtensions.h"
#import "BDSKFieldNameFormatter.h"
#import "NSImage_BDSKExtensions.h"

#define MAX_HISTORY_COUNT	10

#define BDSKFindPanelFrameAutosaveName @"BDSKFindPanel"

#define BDSKFindErrorDomain @"BDSKFindErrorDomain"

#define BDSKTouchBarItemIdentifierReplaceAll @"edu.ucsd.mmccrack.bibdesk.touchbar-item.replaceAll"
#define BDSKTouchBarItemIdentifierReplace @"edu.ucsd.mmccrack.bibdesk.touchbar-item.replace"
#define BDSKTouchBarItemIdentifierReplaceAndFind @"edu.ucsd.mmccrack.bibdesk.touchbar-item.replaceAndFind"
#define BDSKTouchBarItemIdentifierPrevious @"edu.ucsd.mmccrack.bibdesk.touchbar-item.previous"
#define BDSKTouchBarItemIdentifierNext @"edu.ucsd.mmccrack.bibdesk.touchbar-item.next"

static BDSKFindController *sharedFC = nil;

@implementation BDSKFindController

@synthesize fieldToSearchComboBox, searchTypePopUpButton, searchScopePopUpButton, ignoreCaseCheckbox, shownScopeRadioButton, selectedScopeRadioButton, findComboBox, replaceComboBox, findAsMacroCheckbox, replaceAsMacroCheckbox, nextButton, previousButton, replaceAndFindButton, replaceButton, replaceAllButton, controlsView, shouldSetWhenEmptyCheckbox, findOptionsBox, statusBar, objectController, operation, findString, searchType, searchScope, ignoreCase, wrapAround, searchSelection, findAsMacro, replaceAsMacro, shouldSetWhenEmpty, replaceAllTooltip, replaceLabel;
@dynamic field, replaceString;

+ (BDSKFindController *)sharedFindController{
    if(sharedFC == nil)
        sharedFC = [[BDSKFindController alloc] init];
    return sharedFC;
}

- (instancetype)initWithWindow:(NSWindow *)window {
    BDSKPRECONDITION(sharedFC == nil);
    self = [super initWithWindow:nil];
    if (self) {
		NSPasteboard *pboard = [NSPasteboard pasteboardWithName:NSPasteboardNameFind];
        NSArray *strings = [pboard readObjectsForClasses:@[[NSString class]] options:@{}];
        
		findFieldEditor = nil;
		
		findHistory = [[NSMutableArray alloc] initWithCapacity:MAX_HISTORY_COUNT == NSNotFound ? 10 : MAX_HISTORY_COUNT];
		replaceHistory = [[NSMutableArray alloc] initWithCapacity:MAX_HISTORY_COUNT == NSNotFound ? 10 : MAX_HISTORY_COUNT];
        
		findString = [([strings count] == 0 ? @"" : [strings objectAtIndex:0]) copy];
        replaceString = @"";
        searchType = BDSKSearchTextual;
        searchScope = BDSKSearchContains;
        ignoreCase = YES;
        wrapAround = YES;
        searchSelection = YES;
        findAsMacro = NO;
        replaceAsMacro = NO;
		shouldSetWhenEmpty = NO;
        operation = BDSKOperationFindAndReplace;
		
		replaceAllTooltip = NSLocalizedString(@"Replace all matches.", @"Tool tip message");
    }
    return self;
}

- (NSString *)windowNibName {
    return @"BDSKFindPanel";
}

- (void)windowDidLoad{
    [self setWindowFrameAutosaveName:BDSKFindPanelFrameAutosaveName];
    
    BDSKTypeManager *btm = [BDSKTypeManager sharedManager];
    NSMutableArray *extraFields = [NSMutableArray arrayWithObjects:BDSKCiteKeyString, BDSKPubTypeString, BDSKRemoteURLString, nil];
    [extraFields addObjectsFromArray:[[btm noteFieldsSet] allObjects]];
	NSArray *fields = [btm allFieldNamesIncluding:extraFields excluding:nil];
    [fieldToSearchComboBox removeAllItems];
	[fieldToSearchComboBox addItemsWithObjectValues:fields];

    // make sure we enter valid field names
    BDSKFieldNameFormatter *formatter = [[BDSKFieldNameFormatter alloc] init];
    [formatter setKnownFieldNames:fields];
    [fieldToSearchComboBox setFormatter:formatter];
	
    if (NO == [[NSUserDefaults standardUserDefaults] boolForKey:BDSKShowFindStatusBarKey])
		[statusBar toggleBelowView:controlsView animate:NO];
    
	// this fixes a bug with initialization of the menuItem states when using bindings
	NSInteger numItems = [searchTypePopUpButton numberOfItems];
	NSInteger i;
	for (i = 0; i < numItems; i++) 
		if ([searchTypePopUpButton indexOfSelectedItem] != i)
			[[searchTypePopUpButton itemAtIndex:i] setState:NSControlStateValueOff];
	numItems = [searchScopePopUpButton numberOfItems];
	for (i = 0; i < numItems; i++) 
		if ([searchScopePopUpButton indexOfSelectedItem] != i)
			[[searchScopePopUpButton itemAtIndex:i] setState:NSControlStateValueOff];
	
    [self updateUI];
}

- (void)updateUI{
	if(NO == [self findAsMacro] && [self replaceAsMacro] && BDSKOperationFindAndReplace == [self operation]){
        [searchScopePopUpButton setEnabled:NO];
		[statusBar setStringValue:NSLocalizedString(@"With these settings, only full strings will be replaced", @"Status message")];
	}else{
        [searchScopePopUpButton setEnabled:BDSKOperationFindAndReplace == [self operation]];
		[statusBar setStringValue:@""];
    }
    
    BOOL isRemoteURL = [[self field] isEqualToString:BDSKRemoteURLString];
    [findAsMacroCheckbox setEnabled:NO == isRemoteURL];
    [replaceAsMacroCheckbox setEnabled:NO == isRemoteURL];
    
	if (BDSKOperationOverwrite == [self operation]) {
		[self setReplaceLabel:NSLocalizedString(@"Value to set:", @"Label message")];
        if ([self searchSelection])
			[self setReplaceAllTooltip:NSLocalizedString(@"Overwrite or add the field in all selected publications.", @"Tool tip message")];
		else
			[self setReplaceAllTooltip:NSLocalizedString(@"Overwrite or add the field in all publications.", @"Tool tip message")];
	} else if (BDSKOperationPrepend == [self operation]) {
		[self setReplaceLabel:NSLocalizedString(@"Prefix to add:", @"Label message")];
		if ([self searchSelection])
			[self setReplaceAllTooltip:NSLocalizedString(@"Add a suffix to the field in all selected publications.", @"Tool tip message")];
		else
			[self setReplaceAllTooltip:NSLocalizedString(@"Add a suffix to the field in all publications.", @"Tool tip message")];
	} else if (BDSKOperationAppend == [self operation]) {
		[self setReplaceLabel:NSLocalizedString(@"Suffix to add:", @"Label message")];
		if ([self searchSelection])
			[self setReplaceAllTooltip:NSLocalizedString(@"Add a prefix to the field in all selected publications.", @"Tool tip message")];
		else
			[self setReplaceAllTooltip:NSLocalizedString(@"Add a prefix to the field in all publications.", @"Tool tip message")];
	} else {
		[self setReplaceLabel:NSLocalizedString(@"Replace with:", @"Label message")];
		if ([self searchSelection])
			[self setReplaceAllTooltip:NSLocalizedString(@"Replace all matches in all selected publications.", @"Tool tip message")];
		else
			[self setReplaceAllTooltip:NSLocalizedString(@"Replace all matches in all publications.", @"Tool tip message")];
	}
}

- (void)windowDidBecomeKey:(NSNotification *)aNotification{
	[self updateUI];
}

- (BOOL)commitEditing {
    id firstResponder = [[self window] firstResponder];
    NSTextView *editor = nil;
    NSRange selection = {0, 0};
    if ([firstResponder isKindOfClass:[NSTextView class]]) {
        editor = firstResponder;
        selection = [editor selectedRange];
        if ([editor isFieldEditor])
            firstResponder = [firstResponder delegate];
    }
    if ([objectController commitEditing]) {
        if (editor && [[self window] firstResponder] != editor && 
            [[self window] makeFirstResponder:firstResponder] && 
            [[editor string] length] >= NSMaxRange(selection))
            [editor setSelectedRange:selection];
        return YES;
    } else {
        return NO;
    }
}

#pragma mark Accessors

- (void)setOperation:(BDSKSearchOperation)newOperation {
    if (operation != newOperation) {
        operation = newOperation;
		if (BDSKOperationFindAndReplace != operation) {
			[self setSearchSelection:YES];
			[self setFindString:@""];
            [self setShouldSetWhenEmpty:BDSKOperationOverwrite == operation];
        }
		[self updateUI];
    }
}

- (NSString *)field {
    return [[NSUserDefaults standardUserDefaults] stringForKey:BDSKFindControllerLastFindAndReplaceFieldKey];
}

- (void)setField:(NSString *)newField {
    [[NSUserDefaults standardUserDefaults] setObject:newField forKey:BDSKFindControllerLastFindAndReplaceFieldKey];
    if ([newField isEqualToString:BDSKRemoteURLString]) {
        [self setFindAsMacro:NO];
        [self setReplaceAsMacro:NO];
    }
    [self updateUI];
}

- (NSString *)findString {
    return findString ?: @"";
}

- (void)setFindString:(NSString *)newFindString {
    if (findString != newFindString) {
        findString = [newFindString copy];
        
        if ([NSString isEmptyString:newFindString])
            return;
        
		[self insertObject:newFindString inFindHistoryAtIndex:0];
		
		NSPasteboard *pboard = [NSPasteboard pasteboardWithName:NSPasteboardNameFind];
		[pboard clearContents];
		[pboard writeObjects:@[findString]];
    }
}

- (NSString *)replaceString {
    return replaceString ?: @"";
}

- (void)setReplaceString:(NSString *)newReplaceString {
    if (replaceString != newReplaceString) {
        replaceString = [newReplaceString copy];
		[self insertObject:newReplaceString inReplaceHistoryAtIndex:0];
    }
}

- (void)setSearchSelection:(BOOL)newSearchSelection {
    if (searchSelection != newSearchSelection) {
        searchSelection = newSearchSelection;
		[self updateUI];
    }
}

- (void)setFindAsMacro:(BOOL)newFindAsMacro {
    if (findAsMacro != newFindAsMacro) {
        findAsMacro = newFindAsMacro;
		[self updateUI];
    }
}

- (void)setReplaceAsMacro:(BOOL)newReplaceAsMacro {
    if (replaceAsMacro != newReplaceAsMacro) {
        replaceAsMacro = newReplaceAsMacro;
		[self updateUI];
    }
}

#pragma mark Array accessors

- (NSArray *)findHistory {
    return findHistory;
}

- (NSUInteger)countOfFindHistory {
    return [findHistory count];
}

- (NSString *)objectInFindHistoryAtIndex:(NSUInteger)idx {
    return [findHistory objectAtIndex:idx];
}

- (void)insertObject:(NSString *)obj inFindHistoryAtIndex:(NSUInteger)idx {
    if ([NSString isEmptyString:obj] || [findHistory containsObject:obj])
		return;
	[findHistory insertObject:obj atIndex:idx];
	NSInteger count = [findHistory count];
	if (count > MAX_HISTORY_COUNT)
		[findHistory removeObjectAtIndex:count - 1];
}

- (void)removeObjectFromFindHistoryAtIndex:(NSUInteger)idx {
    [findHistory removeObjectAtIndex:idx];
}

- (NSArray *)replaceHistory {
    return replaceHistory;
}

- (NSUInteger)countOfReplaceHistory {
    return [replaceHistory count];
}

- (NSString *)objectInReplaceHistoryAtIndex:(NSUInteger)idx {
    return [replaceHistory objectAtIndex:idx];
}

- (void)insertObject:(NSString *)obj inReplaceHistoryAtIndex:(NSUInteger)idx {
    if ([NSString isEmptyString:obj] || [replaceHistory containsObject:obj])
		return;
	[replaceHistory insertObject:obj atIndex:idx];
	NSInteger count = [findHistory count];
	if (count > MAX_HISTORY_COUNT)
		[replaceHistory removeObjectAtIndex:count - 1];
}

- (void)removeObjectFromReplaceHistoryAtIndex:(NSUInteger)idx {
    [replaceHistory removeObjectAtIndex:idx];
}

#pragma mark Validation

- (BOOL)validateField:(id *)value error:(NSError **)error {
    // this should have be handled by the formatter
	return YES;
}

- (BOOL)validateFindString:(id *)value error:(NSError **)error {
	if ([self searchType] == BDSKSearchRegex) { // check the regex
		if ([self regexIsValid:*value] == NO) {
            if(error != nil){
                NSString *description = NSLocalizedString(@"Invalid Regular Expression.", @"Error description");
                NSString *reason = NSLocalizedString(@"The regular expression you entered is not valid.", @"Error reason");
                NSDictionary *userInfo = @{NSLocalizedDescriptionKey:description, NSLocalizedFailureReasonErrorKey:reason};
                *error = [NSError errorWithDomain:BDSKFindErrorDomain code:1 userInfo:userInfo];
            }
			return NO;
		}
	} else if([self findAsMacro]) { // check the "find" complex string
		NSString *reason = nil;
		if ([self stringIsValidAsComplexString:*value errorMessage:&reason] == NO) {
            if(error != nil){
                NSString *description = NSLocalizedString(@"Invalid BibTeX Macro.", @"Error description");
                NSDictionary *userInfo = @{NSLocalizedDescriptionKey:description, NSLocalizedFailureReasonErrorKey:reason};
                *error = [NSError errorWithDomain:BDSKFindErrorDomain code:1 userInfo:userInfo];
            }
			return NO;
		}
	}  
    return YES;
}

- (BOOL)validateReplaceString:(id *)value error:(NSError **)error {
	NSString *reason = nil;
	if ([self searchType] == BDSKSearchTextual && [self replaceAsMacro] &&
		[self stringIsValidAsComplexString:*value errorMessage:&reason] == NO) {
        if(error != nil){
            NSString *description = NSLocalizedString(@"Invalid BibTeX Macro.", @"Error description");
            NSDictionary *userInfo = @{NSLocalizedDescriptionKey:description, NSLocalizedFailureReasonErrorKey:reason};
            *error = [NSError errorWithDomain:BDSKFindErrorDomain code:1 userInfo:userInfo];
        }
		return NO;
	}
    return YES;
}

- (BOOL)validateSearchType:(id *)value error:(NSError **)error {
    if ([*value integerValue] == BDSKSearchRegex &&
		[self regexIsValid:[self findString]] == NO) {
        if(error != nil){
            NSString *description = NSLocalizedString(@"Invalid Regular Expression.", @"Error description");
            NSString *reason = [NSString stringWithFormat:NSLocalizedString(@"The entry \"%@\" is not a valid regular expression.", @"Error reason"), [self findString]];
            NSDictionary *userInfo = @{NSLocalizedDescriptionKey:description, NSLocalizedFailureReasonErrorKey:reason};
            *error = [NSError errorWithDomain:BDSKFindErrorDomain code:1 userInfo:userInfo];
        }
		[findComboBox selectText:self];
		return NO;
    }
    return YES;
}

- (BOOL)validateSearchScope:(id *)value error:(NSError **)error {
    return YES;
}

- (BOOL)validateIgnoreCase:(id *)value error:(NSError **)error {
    return YES;
}

- (BOOL)validateSearchSelection:(id *)value error:(NSError **)error {
    return YES;
}

- (BOOL)validateFindAsMacro:(id *)value error:(NSError **)error {
	NSString *reason = nil;
    if ([*value boolValue] && [self searchType] == BDSKSearchTextual &&
	    [self stringIsValidAsComplexString:[self findString] errorMessage:&reason] == NO) {
        if(error != nil){
            NSString *description = NSLocalizedString(@"Invalid BibTeX Macro", @"Error description");
            NSDictionary *userInfo = @{NSLocalizedDescriptionKey:description,  NSLocalizedFailureReasonErrorKey:reason};
            *error = [NSError errorWithDomain:BDSKFindErrorDomain code:1 userInfo:userInfo];
        }
		[findComboBox selectText:self];
		return NO;
    }
    return YES;
}

- (BOOL)validateReplaceAsMacro:(id *)value error:(NSError **)error {
	NSString *reason = nil;
    if([*value boolValue] && [self searchType] == BDSKSearchTextual &&
	   [self stringIsValidAsComplexString:[self replaceString] errorMessage:&reason] == NO){
        if(error != nil){
            NSString *description = NSLocalizedString(@"Invalid BibTeX Macro", @"Error description");
            NSDictionary *userInfo = @{NSLocalizedDescriptionKey:description, NSLocalizedFailureReasonErrorKey:reason};
            *error = [NSError errorWithDomain:BDSKFindErrorDomain code:1 userInfo:userInfo];
        }
		[replaceComboBox selectText:self];
		return NO;
    }
    return YES;
}

- (BOOL)validateOperation:(id *)value error:(NSError **)error {
	return YES;
}

- (BOOL)regexIsValid:(NSString *)value{
    AGRegex *testRegex = [AGRegex regexWithPattern:value];
    if(testRegex == nil)
        return NO;
    
    return YES;
}

- (BOOL)stringIsValidAsComplexString:(NSString *)btstring errorMessage:(NSString **)errString{
    volatile NSString *compStr;
    NSError *error = nil;
    
    compStr = [NSString stringWithBibTeXString:btstring macroResolver:nil error:&error];
    if (compStr == nil) {
        *errString = [error localizedDescription];
        if(*errString == nil)
            *errString = @"Complex string is invalid for unknown reason"; // shouldn't happen
        return NO;
    }
    return YES;
}

- (BOOL)validateMenuItem:(NSMenuItem *)menuItem{
    if ([menuItem action] == @selector(toggleStatusBar:)) {
		if ([statusBar isVisible]) {
			[menuItem setTitle:NSLocalizedString(@"Hide Status Bar", @"Menu item title")];
		} else {
			[menuItem setTitle:NSLocalizedString(@"Show Status Bar", @"Menu item title")];
		}
		return YES;
    } else if ([menuItem action] == @selector(performFindPanelAction:)) {
		switch ([menuItem tag]) {
			case NSFindPanelActionShowFindPanel:
			case NSFindPanelActionNext:
			case NSFindPanelActionPrevious:
			case NSFindPanelActionReplaceAll:
			case NSFindPanelActionReplace:
			case NSFindPanelActionReplaceAndFind:
			case NSFindPanelActionSetFindString:
				return YES;
			default:
				return NO;
		}
	}
	return YES;
}

#pragma mark Action methods

- (IBAction)openHelp:(id)sender{
    NSString *helpBookName = [[NSBundle mainBundle] objectForInfoDictionaryKey: @"CFBundleHelpBookName"];
	[[NSHelpManager sharedHelpManager] openHelpAnchor:@"FindAndReplace" inBook:helpBookName];
}

- (IBAction)toggleStatusBar:(id)sender{
    [statusBar toggleBelowView:controlsView animate:YES];
    [[NSUserDefaults standardUserDefaults] setBool:[statusBar isVisible] forKey:BDSKShowFindStatusBarKey];
}

#pragma mark Find and Replace Action methods

- (IBAction)performFindPanelAction:(id)sender{
	switch ([sender tag]) {
		case NSFindPanelActionShowFindPanel:
			[[self window] makeKeyAndOrderFront:sender];
			break;
		case NSFindPanelActionNext:
			[self findAndHighlightWithReplace:NO next:YES];
			break;
		case NSFindPanelActionPrevious:
			[self findAndHighlightWithReplace:NO next:NO];
			break;
		case NSFindPanelActionReplaceAll:
			[self replaceAllInSelection:NO];
			break;
		case NSFindPanelActionReplace:
			[self replace];
			break;
		case NSFindPanelActionReplaceAndFind:
			[self findAndHighlightWithReplace:YES next:YES];
			break;
		case NSFindPanelActionSetFindString:
			[self setFindFromSelection];
			// nothing to support here, as we have no selection
			break;
		case NSFindPanelActionReplaceAllInSelection:
			[self replaceAllInSelection:YES];
			break;
	}
}

#pragma mark Find and Replace implementation

- (void)setFindFromSelection{
    BibDocument *theDocument = [[NSDocumentController sharedDocumentController] currentDocument];
    if(!theDocument){
        NSBeep();
		return;
	}
	NSString *selString = [theDocument selectedStringForFind];
	if ([NSString isEmptyString:selString]){
        NSBeep();
		return;
	}
	[self setFindString:selString];
}

- (void)replace{
	[statusBar setStringValue:@""];
    
    BibDocument *theDocument = [[NSDocumentController sharedDocumentController] currentDocument];
    if(!theDocument){
        NSBeep();
		[statusBar setStringValue:NSLocalizedString(@"No document selected", @"Status message")];
        return;
	}else if([theDocument hasGroupTypeSelected:BDSKExternalGroupType]){
        NSBeep();
		[statusBar setStringValue:NSLocalizedString(@"Cannot replace in external items", @"Status message")];
        return;
	}
    
    BibItem *selItem = [[theDocument selectedPublications] firstObject];
    
    if(selItem == nil){
        NSBeep();
		[statusBar setStringValue:NSLocalizedString(@"Nothing selected", @"Status message")];
        return;
    }

    [self findAndReplaceInItems:@[selItem] ofDocument:theDocument];
    // make sure we only highlight this item
    [theDocument selectPublication:selItem];
}

- (void)findAndHighlightWithReplace:(BOOL)replace next:(BOOL)next{
	[statusBar setStringValue:@""];
    
    BibDocument *theDocument = [[NSDocumentController sharedDocumentController] currentDocument];
    if(!theDocument){
        NSBeep();
		[statusBar setStringValue:NSLocalizedString(@"No document selected", @"Status message")];
        return;
	}else if(replace && ([theDocument hasGroupTypeSelected:BDSKExternalGroupType])){
        NSBeep();
		[statusBar setStringValue:NSLocalizedString(@"Cannot replace in external items", @"Status message")];
        return;
    }else if([self commitEditing] == NO){
        NSBeep();
		[statusBar setStringValue:NSLocalizedString(@"There were invalid values", @"Status message")];
        return;
    }
   
    // this can change between clicks of the Find button, so we can't cache it
    NSArray *currItems = [self currentFoundItemsInDocument:theDocument];
    //NSLog(@"currItems has %@", currItems);
    if(currItems == nil){
        NSBeep();
		[statusBar setStringValue:NSLocalizedString(@"Nothing found", @"Status message")];
        return;
    }

    BibItem *selItem = [[theDocument selectedPublications] firstObject];
    NSUInteger indexOfSelectedItem;
    if(selItem == nil){ // no selection, so select the first one
        indexOfSelectedItem = 0;
    } else {        
        // see if the selected pub is one of the current found items, or just some random item
        indexOfSelectedItem = [[theDocument shownPublications] indexOfObjectIdenticalTo:selItem];
        
        // if we're doing a replace & find, we need to replace in this item before we change the selection
        if(replace){
            [self findAndReplaceInItems:@[selItem] ofDocument:theDocument];
		}
        
        // see if current search results have an item identical to the selected one
        indexOfSelectedItem = [currItems indexOfObjectIdenticalTo:selItem];
        if(indexOfSelectedItem != NSNotFound){ // we've already selected an item from the search results...so select the next one
            if(next){
				if(++indexOfSelectedItem == [currItems count])
					indexOfSelectedItem = wrapAround ? 0 : NSNotFound; // wrap around
			}else{
				if(indexOfSelectedItem-- == 0)
					indexOfSelectedItem = wrapAround ? [currItems count] - 1 : NSNotFound; // wrap around
			}
        } else {
            // the selected pub was some item we don't care about, so select item 0
            indexOfSelectedItem = 0;
        }
    }
    
    if(indexOfSelectedItem != NSNotFound) {
        [theDocument selectPublication:[currItems objectAtIndex:indexOfSelectedItem]];
    } else {
        NSBeep();
		[statusBar setStringValue:NSLocalizedString(@"Nothing found", @"Status message")];
    }
}

- (void)replaceAllInSelection:(BOOL)selection{
	if (selection)
		[self setSearchSelection:YES];
	[statusBar setStringValue:@""];
	
    BibDocument *theDocument = [[NSDocumentController sharedDocumentController] currentDocument];
    if(!theDocument){
        NSBeep();
		[statusBar setStringValue:NSLocalizedString(@"No document selected", @"Status message")];
        return;
	}else if([theDocument hasGroupTypeSelected:BDSKExternalGroupType]){
        NSBeep();
		[statusBar setStringValue:NSLocalizedString(@"Cannot replace in external items", @"Status message")];
        return;
    }else if([self commitEditing] == NO){
        NSBeep();
		[statusBar setStringValue:NSLocalizedString(@"There were invalid values", @"Status message")];
        return;
	}
	
    [statusBar setProgressIndicatorStyle:BDSKProgressIndicatorStyleIndeterminate];

    NSArray *publications;
    NSArray *shownPublications = [theDocument shownPublications];
    
    if([self searchSelection]){
        // if we're only doing a find/replace in the selected publications
        publications = [theDocument selectedPublications];
    } else {
        // we're doing a find/replace in all the document pubs
        publications = shownPublications; // we're not changing it; the cast just shuts gcc up
    }
    
	[self findAndReplaceInItems:publications ofDocument:theDocument];
	
    [statusBar setProgressIndicatorStyle:BDSKProgressIndicatorStyleNone];
}

- (AGRegex *)currentRegex{
	// current regex including string and/or node boundaries and case sensitivity
	
	if(!findAsMacro && replaceAsMacro)
		searchScope = BDSKSearchWholeField; // we can only reliably replace a complete string by a macro
    
	NSString *regexFormat = nil;
	
	// set string and/or node boundaries in the regex
	switch(searchScope){
		case BDSKSearchContains:
			regexFormat = (findAsMacro) ? @"(?:?<=^|\\s#\\s)%@(?:?=$|\\s#\\s)" : @"%@";
			break;
		case BDSKSearchStartsWith:
			regexFormat = (findAsMacro) ? @"(?:?<=^)%@(?:?=$|\\s#\\s)" : @"(?:?<=^)%@";
			break;
		case BDSKSearchWholeField:
			regexFormat = @"(?:?<=^)%@(?:?=$)";
			break;
		case BDSKSearchEndsWith:
			regexFormat = (findAsMacro) ? @"(?:?<=^|\\s#\\s)%@(?:?=$)" : @"%@(?:?=$)";
			break;
	}
	
	return [AGRegex regexWithPattern:[NSString stringWithFormat:regexFormat, findString] 
							 options:(ignoreCase ? AGRegexCaseInsensitive : 0)];
}

- (NSArray *)currentStringFoundItemsInDocument:(BibDocument *)theDocument{
	// found items using BDSKComplexString methods
    NSString *findStr = [self findString];
	// get the current search option settings
    NSString *field = [self field];
    NSUInteger searchOpts = (ignoreCase ? NSCaseInsensitiveSearch : 0);
	
	if (searchScope == BDSKSearchEndsWith)
        searchOpts |= NSBackwardsSearch | NSAnchoredSearch;
	else if (searchScope == BDSKSearchStartsWith)
        searchOpts |= NSAnchoredSearch;
	
	if (findAsMacro)
		findStr = [NSString stringWithBibTeXString:findStr macroResolver:[theDocument macroResolver] error:NULL];
	
	// loop through the pubs to replace
    NSMutableArray *arrayOfItems = [NSMutableArray array];
    NSString *origStr;
    
    // use all shown pubs; not just selection, since our caller is going to change the selection
    
    for (BibItem *bibItem in [theDocument shownPublications]) {
        if ([field isEqualToString:BDSKRemoteURLString]) {
            
            for (BDSKLinkedFile *file in [bibItem remoteURLs]) {
                origStr = [[file URL] absoluteString];
                
                if (searchScope == BDSKSearchWholeField) {
                    if ([findStr compare:origStr options:searchOpts] == NSOrderedSame) {
                        [arrayOfItems addObject:bibItem];
                        break;
                    }
                } else {
                    if ([origStr hasSubstring:findStr options:searchOpts]) {
                        [arrayOfItems addObject:bibItem];
                        break;
                    }
                }
            }
            
        } else {
            
            origStr = [bibItem stringValueOfField:field inherit:NO];
            
            if (origStr == nil || findAsMacro != [origStr isComplex])
                continue; // we don't want to add a field or set it to nil, or find expanded values of a complex string, or interpret an ordinary string as a macro
            
            if (searchScope == BDSKSearchWholeField) {
                if ([findStr compareAsComplexString:origStr options:searchOpts] == NSOrderedSame)
                    [arrayOfItems addObject:bibItem];
            } else {
                if ([origStr hasSubstring:findStr options:searchOpts])
                    [arrayOfItems addObject:bibItem];
            }
            
        }
    }
    return ([arrayOfItems count] ? arrayOfItems : nil);
}

- (NSArray *)currentRegexFoundItemsInDocument:(BibDocument *)theDocument{
	// found items using AGRegex
	// get some search settings
    NSString *field = [self field];
    AGRegex *theRegex = [self currentRegex];
	
	// loop through the pubs to replace
    NSMutableArray *arrayOfItems = [NSMutableArray array];
    NSString *origStr;
    
    // use all shown pubs; not just selection, since our caller is going to change the selection
    
    for (BibItem *bibItem in [theDocument shownPublications]) {
        if ([field isEqualToString:BDSKRemoteURLString]) {
            
            for (BDSKLinkedFile *file in [bibItem remoteURLs]) {
                origStr = [[file URL] absoluteString];
                if([theRegex findInString:origStr]){
                    [arrayOfItems addObject:bibItem];
                    break;
                }
            }
            
        } else {
            
            origStr = [bibItem stringValueOfField:field inherit:NO];
            
            if(origStr == nil || findAsMacro != [origStr isComplex])
                continue; // we don't want to add a field or set it to nil, or find expanded values of a complex string, or interpret an ordinary string as a macro
            
            if(findAsMacro)
                origStr = [origStr stringAsBibTeXString];
            if([theRegex findInString:origStr]){
                [arrayOfItems addObject:bibItem];
            }
            
        }
    }
    return ([arrayOfItems count] ? arrayOfItems : nil);
}

- (NSArray *)currentFoundItemsInDocument:(BibDocument *)theDocument{
	if([self searchType] == BDSKSearchTextual)
		return [self currentStringFoundItemsInDocument:theDocument];
	else if([self regexIsValid:[self findString]])
		return [self currentRegexFoundItemsInDocument:theDocument];
	return nil;
}

- (NSUInteger)stringFindAndReplaceInItems:(NSArray *)arrayOfPubs ofDocument:(BibDocument *)theDocument{
	// find and replace using BDSKComplexString methods
    // first we setup all the search settings
    NSString *findStr = [self findString];
    NSString *replStr = [self replaceString];
	// get the current search option settings
    NSString *field = [self field];
    NSUInteger searchOpts = (ignoreCase ? NSCaseInsensitiveSearch : 0);
	
	if(!findAsMacro && replaceAsMacro)
		searchScope = BDSKSearchWholeField; // we can only reliably replace a complete string by a macro
	
	switch(searchScope){
		case BDSKSearchEndsWith:
			searchOpts = searchOpts | NSBackwardsSearch;
		case BDSKSearchStartsWith:
			searchOpts = searchOpts | NSAnchoredSearch;
        default:
            break;
	}
	
	if(findAsMacro)
		findStr = [NSString stringWithBibTeXString:findStr macroResolver:[theDocument macroResolver] error:NULL];
	if(replaceAsMacro)
		replStr = [NSString stringWithBibTeXString:replStr macroResolver:[theDocument macroResolver] error:NULL];
		
	// loop through the pubs to replace
    NSString *origStr;
    NSString *newStr;
	NSUInteger numRepl = 0;
	NSUInteger number = 0;
	
    for (BibItem *bibItem in arrayOfPubs) {
        // don't touch external items
        if ([bibItem owner] != theDocument) 
            continue;
        
        if ([field isEqualToString:BDSKRemoteURLString]) {
            
            BDSKLinkedFile *replFile;
            NSUInteger idx;
            
            for (BDSKLinkedFile *file in [bibItem remoteURLs]) {
                idx = [[bibItem files] indexOfObjectIdenticalTo:file];
                if (idx == NSNotFound) continue;
                origStr = [[file URL] absoluteString];
                newStr = nil;
                if(searchScope == BDSKSearchWholeField){
                    if([findStr compare:origStr options:searchOpts] == NSOrderedSame)
                        newStr = replStr;
                }else{
                    newStr = [origStr stringByReplacingOccurrencesOfString:findStr withString:replStr options:searchOpts replacements:&numRepl];
                    if(numRepl == 0)
                        newStr = nil;
                }
                if (newStr && (replFile = [[BDSKLinkedFile alloc] initWithURLString:newStr])) {
                    [bibItem replaceObjectInFilesAtIndex:idx withObject:replFile];
                    number++;
                }
            }
            
        } else {
            
            origStr = [bibItem stringValueOfField:field inherit:NO];
            
            if(origStr == nil || findAsMacro != [origStr isComplex])
                continue; // we don't want to add a field or set it to nil, or replace expanded values of a complex string, or interpret an ordinary string as a macro
            
            if(searchScope == BDSKSearchWholeField){
                if([findStr compareAsComplexString:origStr options:searchOpts] == NSOrderedSame){
                    [bibItem setField:field toStringValue:replStr];
                    number++;
                }
            }else{
                newStr = [origStr stringByReplacingOccurrencesOfString:findStr withString:replStr options:searchOpts replacements:&numRepl];
                if(numRepl > 0){
                    [bibItem setField:field toStringValue:newStr];
                    number++;
                }
            }
            
        }
    }

	return number;
}

- (NSUInteger)regexFindAndReplaceInItems:(NSArray *)arrayOfPubs ofDocument:(BibDocument *)theDocument{
	// find and replace using AGRegex
    // first we setup all the search settings
    NSString *replStr = [self replaceString];
	// get some search settings
    NSString *field = [self field];
    AGRegex *theRegex = [self currentRegex];
	
	if(findAsMacro && !replaceAsMacro)
		replStr = [replStr stringAsBibTeXString];
	
	// loop through the pubs to replace
    NSString *origStr;
	NSString *complexStr;
	NSUInteger number = 0;
	
    for (BibItem *bibItem in arrayOfPubs) {
        // don't touch external items
        if ([bibItem owner] != theDocument) 
            continue;
        
        if ([field isEqualToString:BDSKRemoteURLString]) {
            
            BDSKLinkedFile *replFile;
            NSUInteger idx;
            
            for (BDSKLinkedFile *file in [bibItem remoteURLs]) {
                idx = [[bibItem files] indexOfObjectIdenticalTo:file];
                if (idx == NSNotFound) continue;
                origStr = [[file URL] absoluteString];
                if([theRegex findInString:origStr]){
                    origStr = [theRegex replaceWithString:replStr inString:origStr];
                    if ((replFile = [[BDSKLinkedFile alloc] initWithURLString:origStr])) {
                        [bibItem replaceObjectInFilesAtIndex:idx withObject:replFile];
                        number++;
                    }
                }
            }
            
        } else {
            
            origStr = [bibItem stringValueOfField:field inherit:NO];
            
            if(origStr == nil || findAsMacro != [origStr isComplex])
                continue; // we don't want to add a field or set it to nil, or replace expanded values of a complex string, or interpret an ordinary string as a macro
            
            if(findAsMacro)
                origStr = [origStr stringAsBibTeXString];
            if([theRegex findInString:origStr]){
                origStr = [theRegex replaceWithString:replStr inString:origStr];
                if(replaceAsMacro || findAsMacro){
                    if ((complexStr = [NSString stringWithBibTeXString:origStr macroResolver:[theDocument macroResolver] error:NULL])) {
                        [bibItem setField:field toStringValue:complexStr];
                        number++;
                    }
                } else {
                    [bibItem setField:field toStringValue:origStr];
                    number++;
                }            
            }
            
        }
    }
	
	return number;
}

- (NSUInteger)overwriteInItems:(NSArray *)arrayOfPubs ofDocument:(BibDocument *)theDocument{
	// overwrite using BDSKComplexString methods
    // first we setup all the search settings
    NSString *replStr = [self replaceString];
	// get the current search option settings
    NSString *field = [self field];
	
	if(replaceAsMacro)
		replStr = [NSString stringWithBibTeXString:replStr macroResolver:[theDocument macroResolver] error:NULL];
		
	// loop through the pubs to replace
    NSString *origStr;
	NSUInteger number = 0;

    for (BibItem *bibItem in arrayOfPubs) {
        // don't touch external items
        if ([bibItem owner] != theDocument) 
            continue;
        
        if ([field isEqualToString:BDSKRemoteURLString]) {
            
            NSArray *remoteURLs = [bibItem remoteURLs];
            if([remoteURLs count] == 0 && shouldSetWhenEmpty == NO) continue;
            
            BDSKLinkedFile *replFile = [[BDSKLinkedFile alloc] initWithURLString:replStr];
            
            if (replFile) {
                NSMutableArray *files = [bibItem mutableArrayValueForKey:@"files"];
                if([remoteURLs count])
                    [files removeObjectsInArray:remoteURLs];
                [files addObject:replFile];
                number++;
            }
            
        } else {
            
            origStr = [bibItem stringValueOfField:field inherit:NO];
            if([NSString isEmptyAsComplexString:origStr]){
                if(shouldSetWhenEmpty == NO) continue;
                origStr = @"";
            }
            
            if([replStr compareAsComplexString:origStr] != NSOrderedSame){
                [bibItem setField:field toStringValue:replStr];
                number++;
            }
            
        }
    }
	
	return number;
}

- (NSUInteger)prependInItems:(NSArray *)arrayOfPubs ofDocument:(BibDocument *)theDocument{
	// prepend using BDSKComplexString methods
    // first we setup all the search settings
    NSString *replStr = [self replaceString];
	// get the current search option settings
    NSString *field = [self field];
	
    if([NSString isEmptyAsComplexString:replStr])
        return 0;
    
	if(replaceAsMacro)
		replStr = [NSString stringWithBibTeXString:replStr macroResolver:[theDocument macroResolver] error:NULL];
		
	// loop through the pubs to replace
    NSString *origStr;
	NSUInteger number = 0;

    for (BibItem *bibItem in arrayOfPubs) {
        // don't touch external items
        if ([bibItem owner] != theDocument) 
            continue;
        
        if ([field isEqualToString:BDSKRemoteURLString]) {
            
            BDSKLinkedFile *replFile;
            NSUInteger idx;
            
            for (BDSKLinkedFile *file in [bibItem remoteURLs]) {
                idx = [[bibItem files] indexOfObjectIdenticalTo:file];
                if (idx == NSNotFound) continue;
                origStr = [[file URL] absoluteString];
                if ((replFile = [[BDSKLinkedFile alloc] initWithURLString:[replStr stringByAppendingString:origStr]])) {
                    [bibItem replaceObjectInFilesAtIndex:idx withObject:replFile];
                    number++;
                }
            }
            
        } else {
                
            origStr = [bibItem stringValueOfField:field inherit:NO];
            if([NSString isEmptyAsComplexString:origStr]){
                if(shouldSetWhenEmpty == NO) continue;
                origStr = @"";
            }
            
            [bibItem setField:field toStringValue:[replStr complexStringByAppendingString:origStr]];
            number++;
            
        }
    }
	
	return number;
}

- (NSUInteger)appendInItems:(NSArray *)arrayOfPubs ofDocument:(BibDocument *)theDocument{
	// prepend using BDSKComplexString methods
    // first we setup all the search settings
    NSString *replStr = [self replaceString];
	// get the current search option settings
    NSString *field = [self field];
	
    if([NSString isEmptyAsComplexString:replStr])
        return 0;
    
	if(replaceAsMacro)
		replStr = [NSString stringWithBibTeXString:replStr macroResolver:[theDocument macroResolver] error:NULL];
		
	// loop through the pubs to replace
    NSString *origStr;
	NSUInteger number = 0;

    for (BibItem *bibItem in arrayOfPubs) {
        // don't touch external items
        if ([bibItem owner] != theDocument) 
            continue;
        
        if ([field isEqualToString:BDSKRemoteURLString]) {
            
            BDSKLinkedFile *replFile;
            NSUInteger idx;
            
            for (BDSKLinkedFile *file in [bibItem remoteURLs]) {
                idx = [[bibItem files] indexOfObjectIdenticalTo:file];
                if (idx == NSNotFound) continue;
                origStr = [[file URL] absoluteString];
                if ((replFile = [[BDSKLinkedFile alloc] initWithURLString:[origStr stringByAppendingString:replStr]])) {
                    [bibItem replaceObjectInFilesAtIndex:idx withObject:replFile];
                    number++;
                }
            }
            
        } else {
                
            origStr = [bibItem stringValueOfField:field inherit:NO];
            if([NSString isEmptyAsComplexString:origStr]){
                if(shouldSetWhenEmpty == NO) continue;
                origStr = @"";
            }
            
            [bibItem setField:field toStringValue:[origStr complexStringByAppendingString:replStr]];
            number++;
            
        }
    }
	
	return number;
}

- (NSUInteger)findAndReplaceInItems:(NSArray *)arrayOfPubs ofDocument:(BibDocument *)theDocument{
	NSUInteger number;
    
	if(BDSKOperationOverwrite == [self operation])
		number = [self overwriteInItems:arrayOfPubs ofDocument:theDocument];
	else if(BDSKOperationPrepend == [self operation])
		number = [self prependInItems:arrayOfPubs ofDocument:theDocument];
	else if(BDSKOperationAppend == [self operation])
		number = [self appendInItems:arrayOfPubs ofDocument:theDocument];
	else if([self searchType] == BDSKSearchTextual)
		number = [self stringFindAndReplaceInItems:arrayOfPubs ofDocument:theDocument];
	else if([self regexIsValid:[self findString]])
		number = [self regexFindAndReplaceInItems:arrayOfPubs ofDocument:theDocument];
	else
		number = 0;
	
	NSString *fieldString = (number == 1)? NSLocalizedString(@"field",@"field") : NSLocalizedString(@"fields",@"fields");
	[statusBar setStringValue:[NSString stringWithFormat:NSLocalizedString(@"Replaced in %lu %@",@"Status message: Replaced in [number] field(s)"), (unsigned long)number, fieldString]];
	
	return number;
}

- (id)windowWillReturnFieldEditor:(NSWindow *)sender toObject:(id)anObject {
	if (findFieldEditor == nil) {
		findFieldEditor = [[BDSKFindFieldEditor alloc] init];
        [findFieldEditor setFieldEditor:YES];
	}
	return findFieldEditor;
}

#pragma mark Touch Bar

- (NSTouchBar *)makeTouchBar {
    NSTouchBar *touchBar = [[NSTouchBar alloc] init];
    [touchBar setDelegate:self];
    [touchBar setDefaultItemIdentifiers:@[BDSKTouchBarItemIdentifierReplaceAll, BDSKTouchBarItemIdentifierReplace, BDSKTouchBarItemIdentifierReplaceAndFind, BDSKTouchBarItemIdentifierPrevious, BDSKTouchBarItemIdentifierNext]];
    return touchBar;
}

- (NSTouchBarItem *)touchBar:(NSTouchBar *)aTouchBar makeItemForIdentifier:(NSString *)identifier {
    NSCustomTouchBarItem *item = nil;
   if ([identifier isEqualToString:BDSKTouchBarItemIdentifierReplaceAll]) {
       NSButton *button = [NSButton buttonWithImage:[NSImage imageNamed:BDSKImageNameTouchBarReplaceAllTemplate] target:self action:@selector(performFindPanelAction:)];
        [button setTag:NSFindPanelActionReplaceAll];
        item = [[NSCustomTouchBarItem alloc] initWithIdentifier:identifier];
        [item setView:button];
    } else if ([identifier isEqualToString:BDSKTouchBarItemIdentifierReplace]) {
        NSButton *button = [NSButton buttonWithImage:[NSImage imageNamed:BDSKImageNameTouchBarReplaceTemplate] target:self action:@selector(performFindPanelAction:)];
        [button setTag:NSFindPanelActionReplace];
        item = [[NSCustomTouchBarItem alloc] initWithIdentifier:identifier];
        [item setView:button];
    } else if ([identifier isEqualToString:BDSKTouchBarItemIdentifierReplaceAndFind]) {
        NSButton *button = [NSButton buttonWithImage:[NSImage imageNamed:BDSKImageNameTouchBarReplaceAndFindTemplate] target:self action:@selector(performFindPanelAction:)];
        [button setTag:NSFindPanelActionReplaceAndFind];
        item = [[NSCustomTouchBarItem alloc] initWithIdentifier:identifier];
        [item setView:button];
    } else if ([identifier isEqualToString:BDSKTouchBarItemIdentifierPrevious]) {
        NSButton *button = [NSButton buttonWithImage:[NSImage imageNamed:NSImageNameTouchBarGoBackTemplate] target:self action:@selector(performFindPanelAction:)];
        [button setTag:NSFindPanelActionPrevious];
        item = [[NSCustomTouchBarItem alloc] initWithIdentifier:identifier];
        [item setView:button];
    } else if ([identifier isEqualToString:BDSKTouchBarItemIdentifierNext]) {
        NSButton *button = [NSButton buttonWithImage:[NSImage imageNamed:NSImageNameTouchBarGoForwardTemplate] target:self action:@selector(performFindPanelAction:)];
        [button setTag:NSFindPanelActionNext];
        item = [[NSCustomTouchBarItem alloc] initWithIdentifier:identifier];
        [item setView:button];
    }
    return item;
}

@end
