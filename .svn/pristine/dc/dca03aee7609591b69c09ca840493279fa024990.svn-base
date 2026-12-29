//
//  BibDocument_Menus.m
//  BibDesk
//
//  Created by Sven-S. Porst on Fri Jul 30 2004.
/*
 This software is Copyright (c) 2004
 Sven-S. Porst. All rights reserved.

 Redistribution and use in source and binary forms, with or without
 modification, are permitted provided that the following conditions
 are met:

 - Redistributions of source code must retain the above copyright
   notice, this list of conditions and the following disclaimer.

 - Redistributions in binary form must reproduce the above copyright
    notice, this list of conditions and the following disclaimer in
    the documentation and/or other materials provided with the
    distribution.

 - Neither the name of Sven-S. Porst nor the names of any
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

#import "BibDocument_Menus.h"
#import "BDSKGroup.h"
#import "BDSKWebGroup.h"
#import "BibDocument_Groups.h"
#import "BibDocument_UI.h"
#import "BDSKMainTableView.h"
#import "BDSKGroupOutlineView.h"
#import "BibItem.h"
#import "BDSKTypeManager.h"
#import "BDSKTemplate.h"
#import "BDSKStringConstants.h"
#import "NSString_BDSKExtensions.h"
#import "NSFileManager_BDSKExtensions.h"
#import "BibDocument_Actions.h"
#import "BibDocument_Search.h"
#import "BDSKGroupsArray.h"
#import "BDSKCustomCiteDrawerController.h"
#import "BDSKPreviewer.h"
#import "BDSKStatusBar.h"
#import "BDSKDocumentPreviewController.h"
#import <objc/runtime.h>

@implementation BibDocument (Menus)

- (BOOL) validateCutMenuItem:(NSMenuItem*) menuItem {
    if ([documentWindow isKeyWindow] == NO)
        return NO;
	id firstResponder = [documentWindow firstResponder];
	if (firstResponder != tableView ||
        [self displaysFileSearch] != NSControlStateValueOff ||
		[self numberOfSelectedPubs] == 0 ||
        [self hasGroupTypeSelected:BDSKExternalGroupType]) {
		// no selection or selection includes shared groups
		return NO;
	}
	else {
		// multiple selection
		return YES;
	}
}	

- (BOOL) validateCopyMenuItem:(NSMenuItem*) menuItem {
    if ([documentWindow isKeyWindow] == NO)
        return NO;
	id firstResponder = [documentWindow firstResponder];
	if (firstResponder != tableView ||
        [self displaysFileSearch] != NSControlStateValueOff ||
		[self numberOfSelectedPubs] == 0) {
		// no selection
		return NO;
	}
	else {
		// multiple selection
		return YES;
	}
}	

static BOOL isInMainMenu(NSMenu *menu) {
    if (menu == nil)
        return NO;
    if (menu == [NSApp mainMenu])
        return YES;
    return isInMainMenu([menu supermenu]);
}

- (BOOL) validateCopyAsActionMenuItem:(NSMenuItem*) menuItem {
    if (isInMainMenu([menuItem menu]) && [documentWindow isKeyWindow] == NO)
        return NO;
    BOOL usesTeX = [[NSUserDefaults standardUserDefaults] boolForKey:BDSKUsesTeXKey];
	BDSKDragCopyType copyType = [menuItem tag];
    
    if (usesTeX == NO && (copyType == BDSKDragCopyPDF || copyType == BDSKDragCopyRTF || copyType == BDSKDragCopyLaTeX || copyType == BDSKDragCopyLTB))
        return NO;
    else
        return [self numberOfClickedOrSelectedPubs] > 0;
}

- (BOOL)validateDuplicateMenuItem:(NSMenuItem *)menuItem{
    if ([documentWindow isKeyWindow] == NO)
        return NO;
	if ([documentWindow firstResponder] != tableView ||
        [self displaysFileSearch] != NSControlStateValueOff ||
		[self numberOfSelectedPubs] == 0 ||
        [self hasGroupTypeSelected:BDSKExternalGroupType])
		return NO;
	return YES;
}

- (BOOL) validateEditPubCmdMenuItem:(NSMenuItem*) menuItem {
    return [self numberOfClickedOrSelectedPubs] > 0;
}

- (BOOL) validatePasteAndMergeMenuItem:(NSMenuItem*) menuItem {
    if ([self displaysFileSearch] == NSControlStateValueMixed || [self singleSelectedPublication] == nil)
        return NO;
    return [BibItem canReadItemFromPasteboard:[NSPasteboard generalPasteboard]];
}

- (BOOL) validateDeleteSelectedPubsMenuItem:(NSMenuItem*) menuItem {
    return ([self numberOfClickedOrSelectedPubs] > 0 && [self hasGroupTypeSelected:BDSKExternalGroupType] == NO);
}	
		
- (BOOL) validateRemoveSelectedPubsMenuItem:(NSMenuItem*) menuItem {
    if ([self numberOfClickedOrSelectedPubs] == 0 || [self hasGroupTypeSelected:BDSKExternalGroupType])
        return NO;
    if([self hasGroupTypeSelected:BDSKLibraryGroupType]) {
        [menuItem setTitle:NSLocalizedString(@"Delete", @"Menu item title")];
        return [self validateDeleteSelectedPubsMenuItem:menuItem];
    }
    [menuItem setTitle:NSLocalizedString(@"Remove", @"Menu item title")];
    if ([self hasGroupTypeSelected:BDSKStaticGroupType])
        return YES;
    // don't remove from single valued group field, as that will clear the field, which is most probably a mistake. See bug # 1435344
    if (NSNotFound != [[self selectedGroups] indexOfObjectPassingTest:^BOOL(id obj, NSUInteger idx, BOOL *stop){ return [obj allowsRemoval]; }])
        return YES;
    return NO;
}	

- (BOOL)validateSendToLyXMenuItem:(NSMenuItem*) menuItem {
    if ([self numberOfClickedOrSelectedPubs] == 0)
        return NO;
    
    if ([[NSFileManager defaultManager] latestLyXPipeURL])
        return YES;
        
    return NO;
}

- (BOOL) validateOpenLinkedFileMenuItem:(NSMenuItem*) menuItem {
    if ([[menuItem representedObject] count] > 0)
        return YES;
    else if ([[NSUserDefaults standardUserDefaults] boolForKey:BDSKUseLocalUrlAndUrlKey])
        return [[self selectedURLsForField:BDSKLocalUrlString] count] > 0;
    else
        return [[self clickedOrSelectedFileURLs] count] > 0;
}	

- (BOOL) validateRevealLinkedFileMenuItem:(NSMenuItem*) menuItem {
    if ([[menuItem representedObject] count] > 0)
        return YES;
    else if ([[NSUserDefaults standardUserDefaults] boolForKey:BDSKUseLocalUrlAndUrlKey])
        return [[self selectedURLsForField:BDSKLocalUrlString] count] > 0;
    else
        return [[self clickedOrSelectedFileURLs] count] > 0;
}

- (BOOL) validateOpenLinkedURLMenuItem:(NSMenuItem*) menuItem {
    if ([[menuItem representedObject] count] > 0)
        return YES;
    else if ([[NSUserDefaults standardUserDefaults] boolForKey:BDSKUseLocalUrlAndUrlKey])
        return [[self selectedURLsForField:BDSKUrlString] count] > 0;
    else
        return [[self clickedOrSelectedRemoteURLs] count] > 0;
}

- (BOOL) validateShowNotesForLinkedFileMenuItem:(NSMenuItem*) menuItem {
    if ([[menuItem representedObject] count] > 0)
        return YES;
    else if ([[NSUserDefaults standardUserDefaults] boolForKey:BDSKUseLocalUrlAndUrlKey])
        return [[self selectedURLsForField:BDSKLocalUrlString] count] > 0;
    else
        return [[self clickedOrSelectedFileURLs] count] > 0;
}

- (BOOL) validateCopyNotesForLinkedFileMenuItem:(NSMenuItem*) menuItem {
    if ([[menuItem representedObject] count] > 0)
        return YES;
    else if ([[NSUserDefaults standardUserDefaults] boolForKey:BDSKUseLocalUrlAndUrlKey])
        return [[self selectedURLsForField:BDSKLocalUrlString] count] > 0;
    else
        return [[self clickedOrSelectedFileURLs] count] > 0;
}	

- (BOOL) validatePreviewActionMenuItem:(NSMenuItem*) menuItem {
    if ([[menuItem representedObject] count] > 0)
        return YES;
    else if ([[NSUserDefaults standardUserDefaults] boolForKey:BDSKUseLocalUrlAndUrlKey])
        return [[self selectedURLsForField:BDSKLocalUrlString] count] > 0 || [[self selectedURLsForField:BDSKUrlString] count] > 0;
    else
        return ([[self selectedFileURLs] count] > 0 || [[self selectedRemoteURLs] count] > 0);
}	

- (BOOL) validateDownloadRemoteURLMenuItem:(NSMenuItem*) menuItem {
    BibItem *pub = [self singleSelectedPublication];
    if (pub) {
        if ([[NSUserDefaults standardUserDefaults] boolForKey:BDSKUseLocalUrlAndUrlKey]) {
            return [pub canDownloadURLForField:BDSKUrlString];
        } else {
            for (BDSKLinkedFile *file in [pub remoteURLs]) {
                if ([pub canDownloadLinkedFile:file])
                    return YES;
            }
        }
    }
    return NO;
}

- (BOOL) validateDuplicateTitleToBooktitleMenuItem:(NSMenuItem*) menuItem {
	return ([self numberOfSelectedPubs] > 0 && [self displaysFileSearch] != NSControlStateValueMixed && [self hasGroupTypeSelected:BDSKExternalGroupType] == NO);
}

- (BOOL) validateGenerateCiteKeyMenuItem:(NSMenuItem*) menuItem {
	return ([self numberOfSelectedPubs] > 0 && [self displaysFileSearch] != NSControlStateValueMixed && [self hasGroupTypeSelected:BDSKExternalGroupType] == NO);
}	

- (BOOL) validateConsolidateLinkedFilesMenuItem:(NSMenuItem*) menuItem {
	return ([self numberOfSelectedPubs] > 0 && [self displaysFileSearch] != NSControlStateValueMixed && [self hasGroupTypeSelected:BDSKExternalGroupType] == NO);
}	

- (BOOL) validateToggleShowingCustomCitationsMenuItem:(NSMenuItem*) menuItem {
    if (customCiteController == nil || [[[mainSplitViewController splitViewItems] lastObject] isCollapsed])
        [menuItem setTitle:NSLocalizedString(@"Show Custom Citations", @"Menu item title")];
    else
        [menuItem setTitle:NSLocalizedString(@"Hide Custom Citations", @"Menu item title")];
	return YES;
}

- (BOOL) validateToggleGroupsMenuItem:(NSMenuItem*) menuItem {
	if ([[[splitViewController splitViewItems] firstObject] isCollapsed])
		[menuItem setTitle:NSLocalizedString(@"Show Groups", @"Menu item title")];
	else
		[menuItem setTitle:NSLocalizedString(@"Hide Groups", @"Menu item title")];
	return YES;
}

- (BOOL) validateToggleSideBarMenuItem:(NSMenuItem*) menuItem {
    if ([[[splitViewController splitViewItems] lastObject] isCollapsed])
		[menuItem setTitle:NSLocalizedString(@"Show Sidebar", @"Menu item title")];
	else
		[menuItem setTitle:NSLocalizedString(@"Hide Sidebar", @"Menu item title")];
	return YES;
}

- (BOOL) validateToggleStatusBarMenuItem:(NSMenuItem*) menuItem {
    [menuItem setTitle:[statusBar isVisible] ? NSLocalizedString(@"Hide Status Bar", @"Menu item title") : NSLocalizedString(@"Show Status Bar", @"Menu item title")];
	return YES;
}

- (BOOL) validateImportFromPasteboardActionMenuItem:(NSMenuItem*) menuItem {
    [menuItem setTitle:[NSLocalizedString(@"New Publications from Clipboard", @"Menu item title") stringByAppendingEllipsis]];
	return YES;
}

- (BOOL) validateImportFromFileActionMenuItem:(NSMenuItem*) menuItem {
	[menuItem setTitle:[NSLocalizedString(@"New Publications from File", @"Menu item title") stringByAppendingEllipsis]];
	return YES;
}

- (BOOL) validateImportFromWebActionMenuItem:(NSMenuItem*) menuItem {
	[menuItem setTitle:[NSLocalizedString(@"New Publications from Web", @"Menu item title") stringByAppendingEllipsis]];
	return YES;
}

- (BOOL)validateSortForCrossrefsMenuItem:(NSMenuItem *)menuItem{
    return ([self hasGroupTypeSelected:BDSKExternalGroupType] == NO);
}

- (BOOL)validateSelectCrossrefParentActionMenuItem:(NSMenuItem *)menuItem{
    if([self displaysFileSearch] == NSControlStateValueOff && [self numberOfClickedOrSelectedPubs] == 1){
        BibItem *selectedBI = [[self clickedOrSelectedPublications] objectAtIndex:0];
        if(![NSString isEmptyString:[selectedBI valueOfField:BDSKCrossrefString inherit:NO]])
            return YES;
    }
	return NO;
}

- (BOOL)validateSelectCrossrefsMenuItem:(NSMenuItem *)menuItem{
    if([self displaysFileSearch] == NSControlStateValueOff && [self numberOfClickedOrSelectedPubs] > 0)
        return YES;
	return NO;
}

- (BOOL)validateCreateNewPubUsingCrossrefMenuItem:(NSMenuItem *)menuItem{
    if([self numberOfClickedOrSelectedPubs] == 1 && [self hasGroupTypeSelected:BDSKExternalGroupType] == NO){
        BibItem *selectedBI = [[self clickedOrSelectedPublications] objectAtIndex:0];
        
        // only valid if the selected pub (parent-to-be) doesn't have a crossref field
        if([NSString isEmptyString:[selectedBI valueOfField:BDSKCrossrefString inherit:NO]])
            return YES;
    }
	return NO;
}

- (BOOL) validateSortGroupsByGroupMenuItem:(NSMenuItem *)menuItem{
	if([sortGroupsKey isEqualToString:BDSKDocumentCountKey]){
        [menuItem setState:NSControlStateValueOff];
        [menuItem setImage:nil];
    }else{
		[menuItem setState:NSControlStateValueOn];
        [menuItem setImage:[NSImage imageNamed:docFlags.sortGroupsDescending ? @"NSDescendingSortIndicator" : @"NSAscendingSortIndicator"]];
	}
	return YES;
} 

- (BOOL) validateSortGroupsByCountMenuItem:(NSMenuItem *)menuItem{
	if([sortGroupsKey isEqualToString:BDSKDocumentCountKey]){
		[menuItem setState:NSControlStateValueOn];
        [menuItem setImage:[NSImage imageNamed:docFlags.sortGroupsDescending ? @"NSDescendingSortIndicator" : @"NSAscendingSortIndicator"]];
	}else{
		[menuItem setState:NSControlStateValueOff];
        [menuItem setImage:nil];
	}
	return YES;
} 

- (BOOL) validateToggleGroupFieldActionMenuItem:(NSMenuItem *)menuItem{
	if([[self currentGroupFields] containsObject:[menuItem representedObject]])
		[menuItem setState:NSControlStateValueOn];
	else
		[menuItem setState:NSControlStateValueOff];
	return YES;
} 

- (BOOL) validateRemoveSelectedGroupsMenuItem:(NSMenuItem *)menuItem{
    return [self hasGroupTypeClickedOrSelected:BDSKRemovableGroupType];
} 

- (BOOL) validateRenameGroupActionMenuItem:(NSMenuItem *)menuItem{
	NSInteger row = [groupOutlineView clickedRow];
    if (row == -1 && [groupOutlineView numberOfSelectedRows] == 1)
        row = [groupOutlineView selectedRow];
	if (row > 0) {
		// single group selection
		return [[groupOutlineView itemAtRow:row] isNameEditable];
	} else {
		// multiple selection or no group selected
		return NO;
	}
} 

- (BOOL) validateCopyGroupURLActionMenuItem:(NSMenuItem *)menuItem{
	if ([self hasGroupTypeClickedOrSelected:BDSKURLGroupType | BDSKScriptGroupType | BDSKSearchGroupType | BDSKWebGroupType]) {
		return YES;
	} else {
		return NO;
	}
} 

- (BOOL) validateRemoveGroupFieldActionMenuItem:(NSMenuItem *)menuItem{
    // don't allow the removal of the last item
    return ([[menuItem menu] numberOfItems] > 4);
}

- (BOOL) validateEditGroupActionMenuItem:(NSMenuItem *)menuItem{
    if ([documentWindow isKeyWindow] == NO)
        return NO;
	NSInteger row = [groupOutlineView clickedRow];
    if (row == -1 && [groupOutlineView numberOfSelectedRows] == 1)
        row = [groupOutlineView selectedRow];
	if (row > 0) {
		// single group selection
        return [[groupOutlineView itemAtRow:row] isEditable];
	} else {
		// multiple selection or no smart group selected
		return NO;
	}
} 

- (BOOL) validateEditActionMenuItem:(NSMenuItem *)menuItem{
    if ([documentWindow isKeyWindow] == NO) {
        return NO;
	} else if ([documentWindow firstResponder] == groupOutlineView) {
		return [self validateEditGroupActionMenuItem:menuItem];
    } else {
		return [self validateEditPubCmdMenuItem:menuItem];
	}
} 

- (BOOL) validateDeleteMenuItem:(NSMenuItem*) menuItem {
    if ([documentWindow isKeyWindow] == NO)
        return NO;
    id firstResponder = [documentWindow firstResponder];
	if (firstResponder == tableView || firstResponder == [fileSearchController tableView]) {
		return [self validateRemoveSelectedPubsMenuItem:menuItem];
	} else if (firstResponder == groupOutlineView) {
		return [self validateRemoveSelectedGroupsMenuItem:menuItem];
	} else {
		return NO;
	}
}

- (BOOL)validateSelectAllPublicationsMenuItem:(NSMenuItem *)menuItem{
    return ([documentWindow isKeyWindow]);
}

- (BOOL)validateDeselectAllPublicationsMenuItem:(NSMenuItem *)menuItem{
    return ([documentWindow isKeyWindow]);
}

- (BOOL)validateSelectLibraryGroupMenuItem:(NSMenuItem *)menuItem{
    return ([documentWindow isKeyWindow]);
}

- (BOOL) validateSelectDuplicatesMenuItem:(NSMenuItem *)menuItem{
    return YES;
}

- (BOOL) validateSelectPossibleDuplicatesMenuItem:(NSMenuItem *)menuItem{
    [menuItem setTitle:[NSString stringWithFormat:NSLocalizedString(@"Select Duplicates by %@", @"Menu item title"), [sortKey localizedFieldName]]];
    return ([self hasGroupTypeSelected:BDSKExternalGroupType] == NO);
}

- (BOOL) validateSelectIncompletePublicationsMenuItem:(NSMenuItem *)menuItem{
    return ([self hasGroupTypeSelected:BDSKExternalGroupType] == NO);
}

- (BOOL)validateEditNewStaticGroupWithSelectionMenuItem:(NSMenuItem *)menuItem {
    [menuItem setTitle:[self hasGroupTypeSelected:BDSKExternalGroupType] ? NSLocalizedString(@"New Static Group With Merged Selection", @"Menu item title") : NSLocalizedString(@"New Static Group With Selection", @"Menu item title")];
    return ([self numberOfSelectedPubs] > 0 && [self displaysFileSearch] != NSControlStateValueMixed);
}

- (BOOL)validateEditNewCategoryGroupWithSelectionMenuItem:(NSMenuItem *)menuItem {
    [menuItem setTitle:[self hasGroupTypeSelected:BDSKExternalGroupType] ? NSLocalizedString(@"New Field Group With Merged Selection", @"Menu item title") : NSLocalizedString(@"New Field Group With Selection", @"Menu item title")];
    return ([self numberOfSelectedPubs] > 0 && [self displaysFileSearch] != NSControlStateValueMixed && [[self currentGroupFields] count] > 0);
}

- (BOOL)validateAddSearchBookmarkMenuItem:(NSMenuItem *)menuItem {
    return [self hasGroupTypeSelected:BDSKSearchGroupType];
}

- (BOOL)validateRevertDocumentToSavedMenuItem:(NSMenuItem *)menuItem {
    return [self isDocumentEdited] && [self fileURL] != nil;
}

- (BOOL)validateChangePreviewDisplayMenuItem:(NSMenuItem *)menuItem {
    BDSKPreviewDisplay tag = [menuItem tag];
    BDSKPreviewDisplay previewDisplay = [bottomPreviewController previewDisplay];
    NSControlStateValue state = NSControlStateValueOff;
    NSString *style = [menuItem representedObject];
    if (tag == previewDisplay && tag != BDSKPreviewDisplayText) {
        state = NSControlStateValueOn;
    } else if (tag == BDSKPreviewDisplayText && [style isEqualToString:[bottomPreviewController previewDisplayTemplate]]) {
        if (tag == previewDisplay || [[menuItem menu] supermenu] == nil)
            state = NSControlStateValueOn;
    }
    [menuItem setState:state];
    return tag != BDSKPreviewDisplayTeX || [[NSUserDefaults standardUserDefaults] boolForKey:BDSKUsesTeXKey];
}

- (BOOL)validateChangeSidePreviewDisplayMenuItem:(NSMenuItem *)menuItem {
    BDSKPreviewDisplay tag = [menuItem tag];
    BDSKPreviewDisplay previewDisplay = [sidePreviewController previewDisplay];
    NSControlStateValue state = NSControlStateValueOff;
    NSString *style = [menuItem representedObject];
    if (tag == previewDisplay && tag != BDSKPreviewDisplayText) {
        state = NSControlStateValueOn;
    } else if (tag == BDSKPreviewDisplayText && [style isEqualToString:[sidePreviewController previewDisplayTemplate]]) {
        if (tag == previewDisplay || [[menuItem menu] supermenu] == nil)
            state = NSControlStateValueOn;
    }
    [menuItem setState:state];
    return tag != BDSKPreviewDisplayTeX || [[NSUserDefaults standardUserDefaults] boolForKey:BDSKUsesTeXKey];
}

- (BOOL)validateChangeIntersectGroupsActionMenuItem:(NSMenuItem *)menuItem {
    [menuItem setState: ((BOOL)[menuItem tag] == docFlags.intersectGroups) ? NSControlStateValueOn : NSControlStateValueOff];
    return YES;
}

- (BOOL)validateMergeInExternalGroupMenuItem:(NSMenuItem *)menuItem {
    if ([self hasGroupTypeClickedOrSelected:BDSKSharedGroupType]) {
        [menuItem setTitle:NSLocalizedString(@"Merge In Shared Group", @"Menu item title")];
        return YES;
    } else if ([self hasGroupTypeClickedOrSelected:BDSKURLGroupType]) {
        [menuItem setTitle:NSLocalizedString(@"Merge In External File Group", @"Menu item title")];
        return YES;
    } else if ([self hasGroupTypeClickedOrSelected:BDSKScriptGroupType]) {
        [menuItem setTitle:NSLocalizedString(@"Merge In Script Group", @"Menu item title")];
        return YES;
    } else if ([self hasGroupTypeClickedOrSelected:BDSKSearchGroupType]) {
        [menuItem setTitle:NSLocalizedString(@"Merge In Search Group", @"Menu item title")];
        return YES;
    } else if ([self hasGroupTypeClickedOrSelected:BDSKWebGroupType]) {
        [menuItem setTitle:NSLocalizedString(@"Merge In Web Group", @"Menu item title")];
        return YES;
    } else {
        [menuItem setTitle:NSLocalizedString(@"Merge In External Group", @"Menu item title")];
        return NO;
    }
}

- (BOOL)validateMergeInExternalPublicationsMenuItem:(NSMenuItem *)menuItem {
    if ([self hasGroupTypeSelected:BDSKSharedGroupType]) {
        [menuItem setTitle:NSLocalizedString(@"Merge In Shared Publications", @"Menu item title")];
        return [self numberOfClickedOrSelectedPubs] > 0;
    } else {
        [menuItem setTitle:NSLocalizedString(@"Merge In External Publications", @"Menu item title")];
        return [self hasGroupTypeSelected:BDSKExternalGroupType] && [self numberOfClickedOrSelectedPubs] > 0;
    }
}

- (BOOL)validateRefreshSharingMenuItem:(NSMenuItem *)menuItem {
    return [[NSUserDefaults standardUserDefaults] boolForKey:BDSKShouldShareFilesKey];
}

- (BOOL)validateRefreshSharedBrowsingMenuItem:(NSMenuItem *)menuItem {
    return [[NSUserDefaults standardUserDefaults] boolForKey:BDSKShouldLookForSharedFilesKey];
}

- (BOOL)validateRefreshSelectedGroupsMenuItem:(NSMenuItem *)menuItem {
    if([self hasGroupTypeClickedOrSelected:BDSKSharedGroupType]){
        [menuItem setTitle:NSLocalizedString(@"Refresh Shared Group", @"Menu item title")];
        return YES;
    }else if([self hasGroupTypeClickedOrSelected:BDSKURLGroupType]){
        [menuItem setTitle:NSLocalizedString(@"Refresh External File Group", @"Menu item title")];
        return YES;
    }else if([self hasGroupTypeClickedOrSelected:BDSKScriptGroupType]){
        [menuItem setTitle:NSLocalizedString(@"Refresh Script Group", @"Menu item title")];
        return YES;
    }else if([self hasGroupTypeClickedOrSelected:BDSKSearchGroupType]){
        [menuItem setTitle:NSLocalizedString(@"Refresh Search Group", @"Menu item title")];
        return YES;
    }else if([self hasGroupTypeClickedOrSelected:BDSKWebGroupType]){
        [menuItem setTitle:NSLocalizedString(@"Refresh Web Group", @"Menu item title")];
        return [[[self clickedOrSelectedGroups] lastObject] isWebViewLoaded];
    } else {
        [menuItem setTitle:NSLocalizedString(@"Refresh External Group", @"Menu item title")];
        return NO;
    }
}

- (BOOL)validateRefreshAllExternalGroupsMenuItem:(NSMenuItem *)menuItem {
    return [[groups URLGroups] count] > 0 ||
           [[groups scriptGroups] count] > 0 ||
           [[NSUserDefaults standardUserDefaults] boolForKey:BDSKShouldShareFilesKey];
}

- (BOOL)validateChangeSearchTypeMenuItem:(NSMenuItem *)menuItem {
    if ([[NSUserDefaults standardUserDefaults] integerForKey:BDSKSearchMenuTagKey] == [menuItem tag])
        [menuItem setState:NSControlStateValueOn];
    else
        [menuItem setState:NSControlStateValueOff];
    return YES;
}

- (BOOL)validateOpenBookmarkMenuItem:(NSMenuItem *)menuItem {
    return YES;
}

- (BOOL)validateAddBookmarkMenuItem:(NSMenuItem *)menuItem {
    return [self hasGroupTypeSelected:BDSKWebGroupType];
}

- (BOOL)validateEmailPubCmdMenuItem:(NSMenuItem *)menuItem {
    return ([self numberOfClickedOrSelectedPubs] != 0);
}

- (BOOL)validatePerformFindPanelActionMenuItem:(NSMenuItem *)menuItem {
    return [menuItem tag] == NSFindPanelActionShowFindPanel;
}

- (BOOL)validateChangeMainTableFontMenuItem:(NSMenuItem *)menuItem {
    return [self displaysFileSearch] != NSControlStateValueMixed;
}

- (BOOL)validateChangeGroupTableFontMenuItem:(NSMenuItem *)menuItem {
    return [groupOutlineView isHiddenOrHasHiddenAncestor] == NO;
}

static SEL validateMenuItemSelector(SEL sel) {
    static NSMapTable *table = NULL;
    if (sel == NULL)
        return NULL;
    // selectors are unique global "constants" so don't need to be retained and can be compared using pointer equivalence
    if (table == NULL)
        table = [[NSMapTable alloc] initWithKeyOptions:NSPointerFunctionsOpaqueMemory | NSPointerFunctionsOpaquePersonality valueOptions:NSPointerFunctionsOpaqueMemory | NSPointerFunctionsOpaquePersonality capacity:0];
    SEL validateSel = NSMapGet(table, sel);
    if (validateSel == NULL) {
        const char *name = sel_getName(sel);
        int length = strlen(name);
        char buffer[17 + length];
        strcpy(buffer, "validate");
        buffer[8] = toupper(name[0]);
        strcpy(buffer + 9, name + 1);
        strcpy(buffer + 7 + length, "MenuItem:");
        buffer[length + 16] = '\0';
        validateSel = sel_getUid(buffer);
        NSMapInsert(table, sel, validateSel);
    }
    return validateSel;
}

// This methods looks for a method named -validate<Action>MenuItem: formed from the capitalized menuItem action

- (BOOL)validateMenuItem:(NSMenuItem*)menuItem {
    SEL validateSelector = validateMenuItemSelector([menuItem action]);
    if ([self respondsToSelector:validateSelector])
        return ((BOOL(*)(id, SEL, id))[self methodForSelector:validateSelector])(self, validateSelector, menuItem);
    else
        return [super validateMenuItem:menuItem];
}

@end
