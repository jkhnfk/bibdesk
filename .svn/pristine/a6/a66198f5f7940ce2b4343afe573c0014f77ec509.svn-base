//
//  BibDocument_Search.m
//  Bibdesk
//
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

#import "BibDocument_Search.h"
#import "BibDocument.h"
#import "BibDocument_UI.h"
#import "BibDocument_Actions.h"
#import "BDSKTypeManager.h"
#import <AGRegex/AGRegex.h>
#import "BibItem.h"
#import "NSString_BDSKExtensions.h"
#import "CFString_BDSKExtensions.h"
#import "BDSKStringConstants.h"
#import "BDSKFieldSheetController.h"
#import "BDSKGroupOutlineView.h"
#import "NSTableView_BDSKExtensions.h"
#import "BDSKPublicationsArray.h"
#import "BDSKZoomablePDFView.h"
#import "BDSKPreviewer.h"
#import "BibDocument_Groups.h"
#import "BibDocument_DataSource.h"
#import "BibDocument_Toolbar.h"
#import "BDSKMainTableView.h"
#import "BDSKFindController.h"
#import "BDSKNotesSearchIndex.h"
#import "NSArray_BDSKExtensions.h"
#import "BDSKGroup.h"
#import "BDSKSharedGroup.h"
#import "BDSKOwnerProtocol.h"
#import "NSView_BDSKExtensions.h"
#import "BDSKEdgeView.h"
#import "BDSKButtonBar.h"
#import "NSColor_BDSKExtensions.h"
#import "NSWindowController_BDSKExtensions.h"

static NSString *titleForSearchField(NSString *field) {
    if ([field isEqualToString:BDSKAllFieldsString])
        return NSLocalizedString(@"Any Field", @"Search button");
    else if ([field isEqualToString:BDSKTitleString])
        return NSLocalizedString(@"Title", @"Search button");
    else if ([field isEqualToString:BDSKPersonString])
        return NSLocalizedString(@"Person", @"Search button");
    else if ([field isEqualToString:BDSKSkimNotesString])
        return NSLocalizedString(@"Skim Notes", @"Search button");
    else if ([field isEqualToString:BDSKFileContentSearchString])
        return NSLocalizedString(@"Files", @"Search button");
    else
        return field;
}

@implementation BibDocument (Search)

- (IBAction)changeSearchType:(id)sender{
    [[NSUserDefaults standardUserDefaults] setInteger:[sender tag] forKey:BDSKSearchMenuTagKey];
    [self search:nil];
}

- (void)showFileContentSearch
{
    if(fileSearchController == nil) {
        fileSearchController = [[BDSKFileContentSearchController alloc] initForOwner:self];
        [fileSearchController setDelegate:self];
        NSData *sortDescriptorData = [self objectForStickySetupKey:BDSKFileContentSearchSortDescriptorKey];
        if(sortDescriptorData)
            [fileSearchController setSortDescriptorData:sortDescriptorData];
        [[[fileSearchController tableView] menu] setDelegate:self];
        [[fileSearchController tableView] setDoubleAction:@selector(openLinkedFile:)];
        [[fileSearchController tableView] setTarget:self];
    }
    
    [fileSearchController filterUsingURLs:[groupedPublications valueForKey:@"identifierURL"]];
    
    BDSKControlView controls = BDSKControlViewFileSearch;
    if ([fileSearchController shouldShowControlView])
        controls |= BDSKControlViewFileIndex;
    [self addControlView:controls];
    
    [[fileSearchController tableView] setDelegate:self];
}

- (void)removeFileContentSearch
{
    [fileSearchController finish];
    
    [[fileSearchController tableView] setDelegate:nil];
    
    [self removeControlView:BDSKControlViewFileSearch | BDSKControlViewFileIndex];
}

static inline NSString *BDSKSearchKitExpressionWithString(NSString *searchFieldString)
{
    // surround with wildcards for substring search; should we check for any operators?
    if ([[NSUserDefaults standardUserDefaults] integerForKey:BDSKSearchMenuTagKey] == 0)
        searchFieldString = [NSString stringWithFormat:@"*%@*", searchFieldString];
    return searchFieldString;
}

- (void)updateSearch:(id)sender {
    NSString *field = [searchButtonBar selectedIdentifier];
    if (searchButtonBar && nil == field) {
        BDSKASSERT_NOT_REACHED("the search button controller should always have a selected field");
        [searchButtonBar setSelectedIdentifier:BDSKAllFieldsString];
        field = BDSKAllFieldsString;
    }
    
    NSString *searchString = [searchField stringValue];
    BOOL notifyTableSelectionChange = NO;
    
    if ([field isEqualToString:BDSKFileContentSearchString]) {
        
        // searchString should not be empty, otherwise search: would reset field in removeSearchButtonView
        
        if ([self displaysControlView:BDSKControlViewFileSearch] == NO) {
            [self showFileContentSearch];
            notifyTableSelectionChange = YES;
        }
        
        // let the fieldSearchController do the search
        [fileSearchController searchForString:BDSKSearchKitExpressionWithString(searchString)];
        
    } else {
        
        NSArray *pubsToSelect = nil;
        if ([self displaysControlView:BDSKControlViewFileSearch]) {
            // change of search button, remove file search and restore its selection
            pubsToSelect = [[self publications] itemsForIdentifierURLs:[fileSearchController selectedIdentifierURLs]];
            [self removeFileContentSearch];
            notifyTableSelectionChange = YES;
        } else {
            pubsToSelect = [self selectedPublications];
        }
        
        if ([NSString isEmptyString:searchString]) {
            
            [shownPublications setArray:groupedPublications];
            [tableView deselectAll:nil];
            [self sortPubsByKey:nil];
            [self updateStatus];
            
            if ([pubsToSelect count]) {
                [self selectPublications:pubsToSelect];
                notifyTableSelectionChange = NO;
            } else {
                notifyTableSelectionChange = YES;
            }
            
        } else {
            
            SKIndexRef skIndex = NULL;
            
            // we need the correct search index
            if ([field isEqualToString:BDSKSkimNotesString])
                skIndex = [notesSearchIndex index];
            else if ([self hasGroupTypeSelected:BDSKExternalGroupType])
                skIndex = [(BDSKPublicationsArray *)[[[self selectedGroups] firstObject] publications] indexForField:field];
            else
                skIndex = [publications indexForField:field];
            
            if (skIndex) {
                if (documentSearch == nil)
                    documentSearch = [[BDSKDocumentSearch alloc] initWithDelegate:self];
                [documentSearch searchForString:BDSKSearchKitExpressionWithString(searchString) index:skIndex selectedPublications:pubsToSelect scrollPositionAsPercentage:[tableView scrollPositionAsPercentage]];
                CFRelease(skIndex);
            } else {
                // the index can be nil when the external group has no publications
                [shownPublications removeAllObjects];
                [tableView reloadData];
                [self updateStatus];
                notifyTableSelectionChange = YES;
            }
        }
         
    }
    
    // make sure the previews and fileview are updated when we don't select or change tables
    if (notifyTableSelectionChange)
        [self handleTableSelectionChangedNotification:nil];
}

- (void)addSearchField:(id)sender {
    NSArray *searchFields = [[NSUserDefaults standardUserDefaults] stringArrayForKey:BDSKQuickSearchFieldsKey];
    BDSKTypeManager *btm = [BDSKTypeManager sharedManager];
    NSMutableArray *included = [NSMutableArray arrayWithObject:BDSKContainerString];
    NSMutableArray *excluded = [NSMutableArray arrayWithArray:searchFields];
    [excluded addObjectsFromArray:[[btm integerFieldsSet] allObjects]];
    [excluded addObjectsFromArray:[[btm allURLFieldsSet] allObjects]];
    [excluded addObject:BDSKTitleString];
    if ([searchFields containsObject:BDSKTitleString] == NO)
        [included addObject:titleForSearchField(BDSKTitleString)];
    if ([searchFields containsObject:BDSKPersonString] == NO)
        [included addObject:titleForSearchField(BDSKPersonString)];
    if ([[NSUserDefaults standardUserDefaults] boolForKey:BDSKUseLocalUrlAndUrlKey] == NO && [self hasGroupTypeSelected:BDSKExternalGroupType] == NO) {
        if ([searchFields containsObject:BDSKSkimNotesString] == NO)
            [included addObject:titleForSearchField(BDSKSkimNotesString)];
        if ([searchFields containsObject:BDSKFileContentSearchString] == NO)
            [included addObject:titleForSearchField(BDSKFileContentSearchString)];
    }
    NSArray *fields = [btm allFieldNamesIncluding:included excluding:excluded];
    BDSKFieldSheetController *addFieldController = [BDSKFieldSheetController fieldSheetControllerWithChoosableFields:fields label:NSLocalizedString(@"Search field to add:", @"Label for adding search field")];
    [addFieldController beginSheetModalForWindow:documentWindow completionHandler:^(NSModalResponse result){
        NSString *fieldToAdd = [addFieldController chosenField];
        if (result == NSModalResponseCancel || [NSString isEmptyString:fieldToAdd] || [excluded containsObject:fieldToAdd])
            return;
        for (NSString *field in @[BDSKTitleString, BDSKPersonString, BDSKSkimNotesString, BDSKFileContentSearchString]) {
            if ([fieldToAdd isEqualToString:titleForSearchField(field)]) {
                if ([included containsObject:fieldToAdd] == NO)
                    return;
                fieldToAdd = field;
                break;
            }
        }
        if ([searchFields containsObject:fieldToAdd])
            return;
        NSMutableArray *newSearchFields = [searchFields mutableCopy];
        NSInteger i = [searchFields count];
        if ([fieldToAdd isEqualToString:BDSKFileContentSearchString] == NO) {
            while (i > 1 && [[NSSet setWithObjects:BDSKFileContentSearchString, BDSKSkimNotesString, nil] containsObject:[searchFields objectAtIndex:i - 1]])
                i--;
        }
        [newSearchFields insertObject:fieldToAdd atIndex:i];
        [[NSUserDefaults standardUserDefaults] setObject:newSearchFields forKey:BDSKQuickSearchFieldsKey];
    }];
}

- (void)removeSearchField:(id)sender {
    NSArray *searchFields = [[NSUserDefaults standardUserDefaults] stringArrayForKey:BDSKQuickSearchFieldsKey];
    NSMutableArray *fields = [[[searchButtonBar buttons] valueForKey:@"title"] mutableCopy];
    [fields removeObject:titleForSearchField(BDSKAllFieldsString)];
    [fields removeObject:titleForSearchField(BDSKFileContentSearchString)];
    if ([fields count] == 0)
        return;
    BDSKFieldSheetController *removeFieldController = [BDSKFieldSheetController fieldSheetControllerWithSelectableFields:fields label:NSLocalizedString(@"Search field to remove:", @"Label for removing search field")];
    [removeFieldController beginSheetModalForWindow:documentWindow completionHandler:^(NSModalResponse result){
        NSString *fieldToRemove = [removeFieldController selectedField];
        if (result == NSModalResponseOK) {
            for (NSButton *button in [searchButtonBar buttons]) {
                if ([[button title] isEqualToString:fieldToRemove]) {
                    fieldToRemove = [button identifier];
                    break;
                }
            }
            NSMutableArray *newSearchFields = [searchFields mutableCopy];
            [newSearchFields removeObject:fieldToRemove];
            [[NSUserDefaults standardUserDefaults] setObject:newSearchFields forKey:BDSKQuickSearchFieldsKey];
        }
    }];
}

- (void)makeSearchButtonView {
    searchButtonEdgeView = [[BDSKEdgeView alloc] initWithFrame:NSMakeRect(0.0, 0.0, 0.0, 29.0)];
    [searchButtonEdgeView setEdges:BDSKRectEdgesMinY];
    [searchButtonEdgeView setTranslatesAutoresizingMaskIntoConstraints:NO];
    [[[searchButtonEdgeView heightAnchor] constraintEqualToConstant:29.0] setActive:YES];
    if ([searchButtonEdgeView backgroundColors])
        [searchButtonEdgeView setBackgroundColors:@[[NSColor colorWithCalibratedWhite:0.82 alpha:1.0], [NSColor colorWithCalibratedWhite:0.914 alpha:1.0]]];
    
    searchButtonBar = [[BDSKButtonBar alloc] initWithFrame:[searchButtonEdgeView contentRect]];
    [searchButtonEdgeView setContentView:searchButtonBar];
    
    for (NSString *field in [[NSUserDefaults standardUserDefaults] stringArrayForKey:BDSKQuickSearchFieldsKey]) {
        if ([field isEqualToString:BDSKFileContentSearchString] == NO && [field isEqualToString:BDSKSkimNotesString] == NO)
            [searchButtonBar addButtonWithIdentifier:field title:titleForSearchField(field)];
    }
    
    [searchButtonBar setTarget:self];
    [searchButtonBar setAction:@selector(updateSearch:)];
    
    NSButton *button = [searchButtonBar addButton];
    [button setTarget:self];
    [button setAction:@selector(addSearchField:)];
    [button setToolTip:NSLocalizedString(@"Add a search field", @"Tool tip message")];
    button = [searchButtonBar removeButton];
    [button setTarget:self];
    [button setAction:@selector(removeSearchField:)];
    [button setToolTip:NSLocalizedString(@"Remove a search field", @"Tool tip message")];
}

- (BOOL)_addFileSearchItems {
    if ([self hasGroupTypeSelected:BDSKExternalGroupType] ||
        [[NSUserDefaults standardUserDefaults] boolForKey:BDSKUseLocalUrlAndUrlKey])
        return NO;
    NSArray *searchFields = [[NSUserDefaults standardUserDefaults] stringArrayForKey:BDSKQuickSearchFieldsKey];
    // these reuse hidden buttons when available, and don't do anything when already added
    if ([searchFields containsObject:BDSKSkimNotesString])
        [searchButtonBar addButtonWithIdentifier:BDSKSkimNotesString title:titleForSearchField(BDSKSkimNotesString)];
    if ([searchFields containsObject:BDSKFileContentSearchString])
        [searchButtonBar addButtonWithIdentifier:BDSKFileContentSearchString title:titleForSearchField(BDSKFileContentSearchString)];
    return YES;
}

- (void)addFileSearchItems {
    if ([self _addFileSearchItems])
        [searchButtonBar tile];
}

- (void)_removeFileSearchItems {
    // these keep the button instances for reuse
    [searchButtonBar removeButtonWithIdentifier:BDSKFileContentSearchString reuse:YES];
    [searchButtonBar removeButtonWithIdentifier:BDSKSkimNotesString reuse:YES];
}

- (void)removeFileSearchItems {
    if ([BDSKFileContentSearchString isEqualToString:[searchButtonBar selectedIdentifier]] ||
        [BDSKSkimNotesString isEqualToString:[searchButtonBar selectedIdentifier]])
        [searchButtonBar setSelectedIdentifier:BDSKAllFieldsString];
    [self _removeFileSearchItems];
    [searchButtonBar tile];
}

- (void)showSearchButtonView {
    if ([self displaysControlView:BDSKControlViewSearch] == NO) {
        if (nil == searchButtonBar)
            [self makeSearchButtonView];
        
        if (NO == [self _addFileSearchItems])
            [self _removeFileSearchItems];
        
        NSArray *buttons = [searchButtonBar buttons];
        BOOL canRemove = [buttons count] > 2 || ([buttons count] == 2 && [[[buttons lastObject] identifier] isEqualToString:BDSKFileContentSearchString] == NO);
        [searchButtonBar setHasRemoveButton:canRemove];
        
        [self addControlView:BDSKControlViewSearch];
        
        if ([tableView tableColumnWithIdentifier:BDSKRelevanceString] == nil)
            [tableView addTableColumnWithIdentifier:BDSKRelevanceString];
        
        if ([[searchButtonBar selectedIdentifier] isEqualToString:BDSKAllFieldsString] == NO)
            [searchButtonBar setSelectedIdentifier:BDSKAllFieldsString];
    }
}

- (void)hideSearchButtonView {
    if ([self displaysControlView:BDSKControlViewSearch]) {
        [tableView removeTableColumnWithIdentifier:BDSKRelevanceString];
        
        [self removeControlView:BDSKControlViewSearch];
        
        [searchButtonBar setSelectedIdentifier:BDSKAllFieldsString];
        
        if ([tmpSortKey isEqualToString:BDSKRelevanceString])
            [self sortPubsByKey:[self displaysControlView:BDSKControlViewSearchGroup | BDSKControlViewWebGroup] ? BDSKImportOrderString : sortKey];
    }
}

- (IBAction)search:(id)sender {
    if ([[searchField stringValue] isEqualToString:@""])
        [self hideSearchButtonView];
    else 
        [self showSearchButtonView];    
    // update existing search
    [self updateSearch:nil];
}

- (void)searchFieldsChanged {
    if (searchButtonBar) {
        NSArray *searchFields = [[NSUserDefaults standardUserDefaults] stringArrayForKey:BDSKQuickSearchFieldsKey];
        NSString *selectedSearchButton = [searchButtonBar selectedIdentifier];
        NSSet *specialFields = [NSSet setWithObjects:BDSKAllFieldsString, BDSKFileContentSearchString, BDSKSkimNotesString, nil];
        
        [self _removeFileSearchItems];
        
        for (NSString *field in [[searchButtonBar buttons] valueForKey:@"identifier"]) {
            if ([specialFields containsObject:field] == NO)
                [searchButtonBar removeButtonWithIdentifier:field reuse:[searchFields containsObject:field]];
        }
        for (NSString *field in searchFields) {
            if ([specialFields containsObject:field] == NO)
                [searchButtonBar addButtonWithIdentifier:field title:titleForSearchField(field)];
        }
        
        if ([self displaysControlView:BDSKControlViewSearch]) {
            [self _addFileSearchItems];
            
            NSArray *buttons = [searchButtonBar buttons];
            BOOL canRemove = [buttons count] > 2 || ([buttons count] == 2 && [[[buttons lastObject] identifier] isEqualToString:BDSKFileContentSearchString] == NO);
            [searchButtonBar setHasRemoveButton:canRemove];
            
            [searchButtonBar tile];
            
            [searchButtonBar setSelectedIdentifier:selectedSearchButton];
            if ([searchButtonBar selectedIdentifier] == nil) {
                [searchButtonBar setSelectedIdentifier:BDSKAllFieldsString];
                [self updateSearch:searchButtonBar];
            }
        } else {
            [searchButtonBar setSelectedIdentifier:BDSKAllFieldsString];
        }
    }
}

- (void)addOrRemoveNotesSearchIndex {
    NSUserDefaults *sud = [NSUserDefaults standardUserDefaults];
    BOOL wantsNotesSearchIndex = [sud boolForKey:BDSKUseLocalUrlAndUrlKey] == NO && [[sud stringArrayForKey:BDSKQuickSearchFieldsKey] containsObject:BDSKSkimNotesString];
    if (wantsNotesSearchIndex && notesSearchIndex == nil) {
        notesSearchIndex = [[BDSKNotesSearchIndex alloc] initForOwner:self];
        [notesSearchIndex setDelegate:self];
    } else if (wantsNotesSearchIndex == NO && notesSearchIndex) {
        [notesSearchIndex terminate];
        notesSearchIndex = nil;
    }
}

#pragma mark BDSKDocumentSearchDelegate

- (void)searchDidStart:(BDSKDocumentSearch *)aSearch;
{
    [shownPublications removeAllObjects];
    [tableView deselectAll:nil];
    [self sortPubsByKey:nil];
    [self updateStatus];    
}

- (void)searchDidStop:(BDSKDocumentSearch *)aSearch;
{
    // maintain scroll position, select next item if the user didn't select something else during the search
    if ([self numberOfSelectedPubs] == 0) {
        
        // rowToSelectAfterDelete == -1 for non-delete operations
        if(rowToSelectAfterDelete >= [tableView numberOfRows])
            rowToSelectAfterDelete = [tableView numberOfRows] - 1;
        if(rowToSelectAfterDelete != -1) {
            [tableView selectRowIndexes:[NSIndexSet indexSetWithIndex:rowToSelectAfterDelete] byExtendingSelection:NO];
            [tableView setScrollPositionAsPercentage:scrollLocationAfterDelete];
        } else {
            // no prior selection
            [tableView setScrollPositionAsPercentage:[documentSearch previousScrollPositionAsPercentage]];
        }
    }
    
    rowToSelectAfterDelete = -1;
    scrollLocationAfterDelete = NSZeroPoint;
    
    [self updateStatus];
}

- (void)search:(BDSKDocumentSearch *)aSearch foundIdentifiers:(NSSet *)identifierURLs normalizedScores:(NSDictionary *)scores;
{
    id<BDSKOwner> owner = [self hasGroupTypeSelected:BDSKExternalGroupType] ? [[self selectedGroups] firstObject] : self;    
    BDSKPublicationsArray *pubArray = [owner publications];    
    
    // we searched all publications, but we only want to keep the subset that's shown (if a group is selected)
    NSMutableSet *foundURLSet = [identifierURLs mutableCopy];
    NSMutableSet *identifierURLsToKeep = [NSMutableSet setWithArray:[groupedPublications valueForKey:@"identifierURL"]];
    [foundURLSet intersectSet:identifierURLsToKeep];
    
    [shownPublications addObjectsFromArray:[pubArray itemsForIdentifierURLs:[foundURLSet allObjects]]];
    
    for (BibItem *aPub in [self shownPublications])
        [aPub setSearchScore:[[scores objectForKey:[aPub identifierURL]] doubleValue]];
    
    [self sortPubsByKey:nil];
    [self selectPublications:[documentSearch previouslySelectedPublications]];    
    [self updateStatus];
}

#pragma mark BDSKNotesSearchIndexDelegate

- (void)notesSearchIndexDidUpdate:(BDSKNotesSearchIndex *)searchIndex {
    if ([self displaysControlView:BDSKControlViewSearch] && [[searchButtonBar selectedIdentifier] isEqualToString:BDSKSkimNotesString]) {
        SKIndexRef skIndex = [notesSearchIndex index];
        [documentSearch searchForString:BDSKSearchKitExpressionWithString([searchField stringValue]) index:skIndex selectedPublications:[self selectedPublications] scrollPositionAsPercentage:[tableView scrollPositionAsPercentage]];
        CFRelease(skIndex);
    }
}

#pragma mark BDSKFileContentSearchControllerDelegate

- (NSString *)fileContentSearch:(BDSKFileContentSearchController *)fileContentSearch titleForIdentifierURL:(NSURL *)identifierURL {
    return [[[self publications] itemForIdentifierURL:identifierURL] displayTitle];
}

- (void)fileContentSearchDidUpdate:(BDSKFileContentSearchController *)fileContentSearch {
    if ([self displaysControlView:BDSKControlViewFileSearch])
        [self updateStatus];
}

- (void)fileContentSearch:(BDSKFileContentSearchController *)fileContentSearch didUpdateStatus:(BOOL)shouldShowControlView {
    if ([self displaysControlView:BDSKControlViewFileSearch]) {
        // these do nothing when the controlview does not need to be added/removed
        if (shouldShowControlView)
            [self addControlView:BDSKControlViewFileIndex];
        else
            [self removeControlView:BDSKControlViewFileIndex];

    }
}

@end
