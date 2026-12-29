//
//  BibDocument_Groups.m
//  Bibdesk
//
/*
 This software is Copyright (c) 2005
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

#import "BibDocument_Groups.h"
#import "BDSKGroupsArray.h"
#import "BDSKOwnerProtocol.h"
#import "BibDocument_Actions.h"
#import "BDSKStringConstants.h"
#import "NSString_BDSKExtensions.h"
#import "NSImage_BDSKExtensions.h"
#import "BDSKFilterController.h"
#import "BDSKGroupOutlineView.h"
#import "BibDocument_Search.h"
#import "BibDocument_UI.h"
#import "BibDocument_DataSource.h"
#import "BDSKGroup.h"
#import "BDSKSharedGroup.h"
#import "BDSKLibraryGroup.h"
#import "BDSKURLGroup.h"
#import "BDSKScriptGroup.h"
#import "BDSKSmartGroup.h"
#import "BDSKStaticGroup.h"
#import "BDSKCategoryGroup.h"
#import "BDSKWebGroup.h"
#import "BDSKParentGroup.h"
#import "BDSKFieldSheetController.h"
#import "BibItem.h"
#import "BibAuthor.h"
#import "BDSKAppController.h"
#import "BDSKTypeManager.h"
#import "BDSKSharingBrowser.h"
#import "NSArray_BDSKExtensions.h"
#import "NSWindowController_BDSKExtensions.h"
#import "BDSKPublicationsArray.h"
#import "BDSKURLGroupSheetController.h"
#import "BDSKScriptGroupSheetController.h"
#import "BDSKEditor.h"
#import "BDSKPersonController.h"
#import "BDSKSearchGroup.h"
#import "BDSKMainTableView.h"
#import "BDSKWebGroupViewController.h"
#import "BDSKSearchGroupSheetController.h"
#import "BDSKSearchGroupViewController.h"
#import "BDSKServerInfo.h"
#import "BDSKSearchBookmarkController.h"
#import "BDSKSearchBookmark.h"
#import "BDSKSharingClient.h"
#import "NSColor_BDSKExtensions.h"
#import "NSView_BDSKExtensions.h"
#import "BDSKFileContentSearchController.h"
#import "NSEvent_BDSKExtensions.h"
#import "BDSKButtonBar.h"
#import "NSMenu_BDSKExtensions.h"
#import "BDSKBookmarkSheetController.h"
#import "BDSKBookmarkController.h"
#import "NSPasteboard_BDSKExtensions.h"
#import "NSTableView_BDSKExtensions.h"
#import "NSWorkspace_BDSKExtensions.h"
#import "NSObject_BDSKExtensions.h"
#import "BDSKGroupCellView.h"
#import "BDSKGroupRowView.h"
#import "BDSKControlTableCellView.h"
#import "NSPointerFunctions_BDSKExtensions.h"
#import "CFString_BDSKExtensions.h"
#import "BDSKBookmark.h"
#import "BDSKSearchBookmark.h"
#import "BDSKComplexString.h"

static CFHashCode BDSKEquivalenceHash(const void *value);
static Boolean BDSKEquivalent(const void *value1, const void *value2);

@implementation BibDocument (Groups)

#pragma mark Selected group types

- (BOOL)hasGroupType:(BDSKGroupType)groupType atRowIndexes:(NSIndexSet *)rowIndexes {
    if ((groupType & (BDSKExternalGroupType | BDSKLibraryGroupType)) == groupType)
        return [rowIndexes count] == 1 && ([[groupOutlineView itemAtRow:[rowIndexes firstIndex]] groupType] & groupType) != 0;
    return NSNotFound != [[groupOutlineView itemsAtRowIndexes:rowIndexes] indexOfObjectPassingTest:^(id obj, NSUInteger idx, BOOL *stop){
        return (BOOL)(([obj groupType] & groupType) != 0);
    }];
}

- (BOOL)hasGroupTypeSelected:(BDSKGroupType)groupType {
    return [self hasGroupType:groupType atRowIndexes:[groupOutlineView selectedRowIndexes]];
}

- (BOOL)hasGroupTypeClickedOrSelected:(BDSKGroupType)groupType {
    return [self hasGroupType:groupType atRowIndexes:[groupOutlineView clickedOrSelectedRowIndexes]];
}

/* 
The groupedPublications array is a subset of the publications array, developed by searching the publications array; shownPublications is now a subset of the groupedPublications array, and searches in the searchfield will search only within groupedPublications (which may include all publications).
*/

- (NSArray *)selectedGroups {
    return [groupOutlineView selectedItems];
}

- (NSArray *)clickedOrSelectedGroups {
    return [groupOutlineView itemsAtRowIndexes:[groupOutlineView clickedOrSelectedRowIndexes]];
}

- (BOOL)selectGroups:(NSArray *)theGroups{
    // expand the parents, or rowForItem: will return -1
    for (id parent in [NSSet setWithArray:[theGroups valueForKey:@"parent"]])
        [groupOutlineView expandItem:parent];
    
    NSMutableIndexSet *indexes = [NSMutableIndexSet indexSet];
    for (id group in theGroups) {
        NSInteger r = [groupOutlineView rowForItem:group];
        if (r != -1) [indexes addIndex:r];
    }
    
    if([indexes count] == 0) {
        // was deselectAll:nil, but that selects the group item...
        [indexes addIndex:1];
        [groupOutlineView selectRowIndexes:indexes byExtendingSelection:NO];
        return NO;
    } else {
        [groupOutlineView selectRowIndexes:indexes byExtendingSelection:NO];
        return YES;
    }
}

- (BOOL)selectGroup:(BDSKGroup *)aGroup{
    return [self selectGroups:@[aGroup]];
}

- (NSArray *)currentEquivalentGroups:(NSArray *)groupArray {
    NSHashTable *currentGroups = [[NSHashTable alloc] initWithPointerFunctions:[NSPointerFunctions equivalencePointerFunctions] capacity:0];
    for (BDSKParentGroup *parent in groups) {
        if (([parent groupType] & (BDSKSmartParentGroupType | BDSKStaticParentGroupType | BDSKCategoryParentGroupType))) {
            for (BDSKGroup *group in [parent children])
                [currentGroups addObject:group];
        }
    }
    NSMutableArray *currentGroupArray = [NSMutableArray array];
    for (BDSKGroup *group in groupArray) {
        BDSKGroup *currentGroup = [currentGroups member:group];
        if (currentGroup)
            [currentGroupArray addObject:currentGroup];
    }
    return currentGroupArray;
}

#pragma mark Search group view

- (void)showSearchGroupView {
    if (nil == searchGroupViewController) {
        searchGroupViewController = [[BDSKSearchGroupViewController alloc] init];
        [searchGroupViewController view];
    }
    [self addControlView:BDSKControlViewSearchGroup];
    
    BDSKSearchGroup *group = [[self selectedGroups] firstObject];
    BDSKASSERT([group groupType] == BDSKSearchGroupType);
    [searchGroupViewController setGroup:group];
}

- (void)hideSearchGroupView
{
    [self removeControlView:BDSKControlViewSearchGroup];
    [searchGroupViewController setGroup:nil];
}


#pragma mark Web Group 

- (void)showWebGroupView {
    if (webGroupViewController == nil) {
        webGroupViewController = [[BDSKWebGroupViewController alloc] init];
        [webGroupViewController view];
    }
    [self addControlView:BDSKControlViewWebGroup];

    BDSKWebGroup *group = [[self selectedGroups] firstObject];
    BDSKASSERT([group groupType] == BDSKWebGroupType);
    
    // load our start page when this was not used before, this must be done before calling [group webView]
    if ([group isWebViewLoaded] == NO)
        [group setURL:[NSURL URLWithString:@"bibdesk:webgroup"]];
    
    BDSKWebView *webView = [group webView];
    BDSKWebView *oldWebView = [webGroupViewController webView];
    
    [webGroupViewController setWebView:webView];
    
    if ([webView window] == nil) {
        NSSplitView *splitView = [centerSplitViewController splitView];
        NSRect frame = [splitView bounds];
        CGFloat height = fmax(1.0, NSHeight(frame) - 2.0 * [splitView dividerThickness]);
        BOOL shouldSetFirstResponder = NO;
        if ([oldWebView window]) {
            id firstResponder = [documentWindow firstResponder];
            if ([firstResponder respondsToSelector:@selector(isDescendantOf:)] && [firstResponder isDescendantOf:oldWebView])
                shouldSetFirstResponder = YES;
            lastWebViewFraction = NSHeight([oldWebView frame]) / height;
            [centerSplitViewController removeSplitViewItem:[[centerSplitViewController splitViewItems] firstObject]];
        }
        if (lastWebViewFraction <= 0.0)
            lastWebViewFraction = 0.4;
        frame.size.height = height / fmax(1.0, 1.0 / lastWebViewFraction - 1.0);
        [webView setFrame:frame];
        NSViewController *viewController = [[NSViewController alloc] init];
        [viewController setView:webView];
        NSSplitViewItem *item = [NSSplitViewItem splitViewItemWithViewController:viewController];
        [centerSplitViewController insertSplitViewItem:item atIndex:0];
        [splitView setPosition:round(lastWebViewFraction * height) ofDividerAtIndex:0];
        if (shouldSetFirstResponder)
            [documentWindow makeFirstResponder:webView];
    }
}

- (void)hideWebGroupView{
    NSView *webView = [webGroupViewController webView];
    if ([webView window]) {
        NSView *webGroupView = [webGroupViewController view];
        id firstResponder = [documentWindow firstResponder];
        if ([firstResponder respondsToSelector:@selector(isDescendantOf:)] && [firstResponder isDescendantOf:webGroupView])
            [documentWindow makeFirstResponder:tableView];
        NSSplitView *splitView = [centerSplitViewController splitView];
        lastWebViewFraction = NSHeight([webView frame]) / fmax(1.0, NSHeight([splitView frame]) - 2 * [splitView dividerThickness]);
        [centerSplitViewController removeSplitViewItem:[[centerSplitViewController splitViewItems] firstObject]];
    }
    
    [self removeControlView:BDSKControlViewWebGroup];
    [webGroupViewController setWebView:nil];
}

#pragma mark Notification handlers

- (void)handleGroupTableSelectionChangedNotification:(NSNotification *)notification{
    // called with notification == nil from reloadParentGroupsreloadParentGroups:withSelection:
    
    NSString *newSortKey = nil;
    
    if ([self hasGroupTypeSelected:BDSKExternalGroupType]) {
        if ([self displaysControlView:BDSKControlViewSearch])
            // file content and skim notes search are not compatible with external groups
            [self removeFileSearchItems];
        
        BOOL wasSearch = [self displaysControlView:BDSKControlViewSearchGroup];
        BOOL wasWeb = [self displaysControlView:BDSKControlViewWebGroup];
        BOOL isSearch = [self hasGroupTypeSelected:BDSKSearchGroupType];
        BOOL isWeb = [self hasGroupTypeSelected:BDSKWebGroupType];
        
        if (isSearch == NO && wasSearch)
            [self hideSearchGroupView];            
        else if (isWeb == NO && wasWeb)
            [self hideWebGroupView];
        else if ((isSearch || isWeb) && wasSearch == NO && wasWeb == NO)
            newSortKey = BDSKImportOrderString;
        if (isWeb)
            [self showWebGroupView];
        else if (isSearch)
            [self showSearchGroupView];
        
        [tableView addTableColumnWithIdentifier:BDSKImportOrderString];
        
    } else {
        if ([self displaysControlView:BDSKControlViewSearch])
            [self addFileSearchItems];
        
        [tableView removeTableColumnWithIdentifier:BDSKImportOrderString];
        if ([tmpSortKey isEqualToString:BDSKImportOrderString])
            newSortKey = sortKey;
        if ([self displaysControlView:BDSKControlViewSearchGroup])
            [self hideSearchGroupView];
        else if ([self displaysControlView:BDSKControlViewWebGroup])
            [self hideWebGroupView];
    }
    // Mail and iTunes clear search when changing groups; users don't like this, though.  Xcode doesn't clear its search field, so at least there's some precedent for the opposite side.
    [self displaySelectedGroups];
    if (newSortKey)
        [self sortPubsByKey:newSortKey];
    // could force selection of row 0 in the main table here, so we always display a preview, but that flashes the group table highlights annoyingly and may cause other selection problems
}

- (void)handleSharedGroupsChangedNotification:(NSNotification *)notification{
    NSMutableSet *clients = [[[BDSKSharingBrowser sharedBrowser] sharingClients] mutableCopy];
    NSMutableArray *sharedGroups = [[NSMutableArray alloc] init];
    NSMutableArray *groupsToRemove = [[NSMutableArray alloc] init];
    NSArray *selectedGroups = [self selectedGroups];

    // get the groups to keep
    for (BDSKSharedGroup *group in [groups sharedGroups]) {
        BDSKSharingClient *client = [group client];
        if ([clients containsObject:client]) {
            [sharedGroups addObject:group];
            [clients removeObject:client];
        } else {
            [groupsToRemove addObject:group];
        }
    }
    // add groups for remaining clients
    for (BDSKSharingClient *client in clients) {
        BDSKSharedGroup *group = [(BDSKSharedGroup *)[BDSKSharedGroup alloc] initWithClient:client];
        [sharedGroups addObject:group];
        // unlike other external groups, shared groups can have initial publications
        if ([[group publications] count])
            [self setImportedOfDuplicatePublications:[group publications]];
    }
    
    if ([groupsToRemove count])
        [[NSNotificationCenter defaultCenter] postNotificationName:BDSKWillRemoveExternalGroupsNotification
                                                            object:self userInfo:@{BDSKDocumentGroupsKey:groupsToRemove}];
    
    [[groups externalParent] setSharedGroups:sharedGroups];
    [self reloadParentGroups:@[[groups externalParent]] withSelection:selectedGroups];
}

#pragma mark Group updating

- (void)groupNameDidChange:(BDSKGroup *)group {
    BDSKParentGroup *parent = [group parent];
    if ([groupOutlineView isItemExpanded:parent] && NO == [self resortParentGroup:parent])
        [[[self viewForGroup:group] nameField] setObjectValue:[group name]];
}

// force the smart groups to refilter their items and if needed redisplay the group content and count
// if this becomes slow, we could make filters thread safe and update them in the background
- (void)updateSmartGroups {
    // !!! early return if not expanded in outline view
    if ([groupOutlineView isItemExpanded:[groups smartParent]] &&
        NO == [self resortParentGroupForCount:[groups smartParent]]) {
        if (NO == [[NSUserDefaults standardUserDefaults] boolForKey:BDSKHideGroupCountKey]) {
            for (BDSKGroup *group in [groups smartGroups])
                [self updateCountBubbleForGroup:group inView:nil];
        }
        if ([self hasGroupTypeSelected:BDSKSmartGroupType]) {
            // fix for bug #1362191: after changing a checkbox that removed an item from a smart group, the table scrolled to the top
            NSPoint scrollPoint = [tableView scrollPositionAsPercentage];
            [self displaySelectedGroups];
            [tableView setScrollPositionAsPercentage:scrollPoint];
        }
    }
}

- (void)groupDidUpdate:(BDSKGroup *)group updatedPublications:(BOOL)updatedPubs {
    if ([groupOutlineView isItemExpanded:[group parent]]) {
        BDSKGroupType groupType = [group groupType];
        if (groupType == BDSKSmartGroupType) {
            // typically conditions and conjunction are changed together, so coalesce updates
            [self performSelectorOnce:@selector(updateSmartGroups) withObject:nil afterDelay:0.0];
        } else if ((groupType & (BDSKLastImportGroupType | BDSKWebGroupType)) || NO == updatedPubs || NO == [self resortParentGroupForCount:[group parent]]) {
            if ((groupType & BDSKExternalGroupType) || NO == [[NSUserDefaults standardUserDefaults] boolForKey:BDSKHideGroupCountKey])
                [self updateCountBubbleForGroup:group inView:nil];
            if ([[self selectedGroups] containsObject:group]) {
                if (updatedPubs)
                    [self displaySelectedGroups];
                else
                    [self updateStatus];
            }
        }
    }
}

#pragma mark UI updating

- (void)willRemoveGroups:(NSArray *)groupsToRemove {
    // abort editing groups that will be removed
    id responder = [documentWindow firstResponder];
    if ([responder isKindOfClass:[NSText class]] && [[responder delegate] isKindOfClass:[NSTextField class]]) {
        NSInteger row = [groupOutlineView rowForView:responder];
        if (row != -1 && [groupsToRemove containsObject:[groupOutlineView itemAtRow:row]])
            [(NSTextField *)[(NSText *)responder delegate] abortEditing];
    }
}

// reload (a section of) the outlineview and preserve the selection
- (BOOL)reloadParentGroups:(NSArray<BDSKParentGroup *> *)parentGroups withSelection:(NSArray *)selectedGroups {
    if ([parentGroups count] == 1 && [groupOutlineView isItemExpanded:[parentGroups firstObject]] == NO)
        return NO;
    
    // this is a hack to keep us from getting selection change notifications while sorting (which updates the TeX and attributed text previews)
    // this is a hack to avoid a loop in as reloadItem:reloadChildren: calls outlineViewItemDidExpand:
    docFlags.ignoreGroupUIChange = YES;
    
    NSPoint scrollPoint = [tableView scrollPositionAsPercentage];
    
    if (parentGroups == nil) {
        [groupOutlineView reloadData];
    } else {
        for (BDSKParentGroup *parent in parentGroups)
            [groupOutlineView reloadItem:parent reloadChildren:YES];
    }
    
    // select the current groups, if still around. Otherwise select Library
    BOOL didSelect = [self selectGroups:selectedGroups];
    NSArray *currentSelectedGroups = [self selectedGroups];
    BOOL didReload = YES;
    
    if ([currentSelectedGroups isEqualToArray:selectedGroups] == NO)
        // notification will be ignored, we may unselect a web or search group
        [self handleGroupTableSelectionChangedNotification:nil];
    else if (parentGroups == nil || [[NSSet setWithArray:parentGroups] intersectsSet:[NSSet setWithArray:[currentSelectedGroups valueForKey:@"parent"]]])
        // the selection may not have changed, so we won't get this from the notification
        [self displaySelectedGroups];
    else
        didReload = NO;
    
    // The search: in displaySelectedGroups will change the main table's scroll location, which isn't necessarily what we want (say when clicking the add button for a search group pub).  If we selected the same groups as previously, we should scroll to the old location instead of centering.
    if (didSelect)
        [tableView setScrollPositionAsPercentage:scrollPoint];
    
    // reset
    docFlags.ignoreGroupUIChange = NO;
    
    return didReload;
}

// this method uses counted sets to compute the number of publications per group; each group object is just a name
// and a count, and a group knows how to compare itself with other groups for sorting/equality, but doesn't know
// which pubs are associated with it
- (void)rebuildCategoryGroups:(BDSKCategoryParentGroup *)parent {
    NSArray *oldChildren = [parent categoryGroups];
    // make sure we stop editing any of the groups to rebuild
    if ([oldChildren count])
        [self willRemoveGroups:oldChildren];
    
    NSString *groupField = [parent key];
    BOOL isPersonField = [groupField isPersonField];
    
    // No NSHashTable variant of NSCountedSet exists, so we use CFMutableBag
    CFBagCallBacks bagCallBacks = kCFTypeBagCallBacks;
    bagCallBacks.equal = BDSKEquivalent;
    bagCallBacks.hash = BDSKEquivalenceHash;
    NSHashTable *hashTable = [[NSHashTable alloc] initWithPointerFunctions:[NSPointerFunctions equivalencePointerFunctions] capacity:0];
    CFMutableBagRef bag = CFBagCreateMutable(kCFAllocatorDefault, 0, &bagCallBacks);
    
    NSMutableDictionary *oldGroups = nil;
    BDSKCategoryGroup *oldEmptyGroup = nil;
    BDSKCategoryGroup *group = [oldChildren firstObject];
    
    if ([groupField isEqualToString:[group key]] && isPersonField == [[group name] isKindOfClass:[BibAuthor class]]) {
        oldGroups = [[NSMutableDictionary alloc] init];
        for (BDSKCategoryGroup *aGroup in oldChildren) {
            // don't reuse groups with invalidated authors
            if ([aGroup isEmpty])
                oldEmptyGroup = aGroup;
            else if (isPersonField == NO || [[(BibAuthor *)[aGroup name] publication] owner] != nil)
                [oldGroups setObject:aGroup forKey:[aGroup name]];
        }
    }
    
    NSInteger emptyCount = 0;
    
    NSHashTable *tmpSet = nil;
    for (BibItem *pub in publications) {
        tmpSet = [pub groupsForField:groupField];
        if([tmpSet count]) {
            for (id object in tmpSet) {
                [hashTable addObject:object];
                CFBagAddValue(bag, (__bridge void *)object);
            }
        } else {
            emptyCount++;
        }
    }
    
    NSMutableArray *mutableGroups = [[NSMutableArray alloc] initWithCapacity:[hashTable count] + (emptyCount ? 1 : 0)];
    
    // add the "empty" group at index 0; this is a group of pubs whose value is empty for this field, so they
    // will not be contained in any of the other groups for the currently selected group field (hence multiple selection is desirable)
    if (emptyCount > 0) {
        group = oldEmptyGroup ?: [[BDSKEmptyGroup alloc] initWithName:(isPersonField ? [BibAuthor emptyAuthor] : @"") key:groupField];
        [group setCount:emptyCount];
        [mutableGroups addObject:group];
    }
    
    // now add the group names that we found from our BibItems, using a generic folder icon
    for (id groupName in hashTable) {
        group = [oldGroups objectForKey:groupName] ?: [[BDSKCategoryGroup alloc] initWithName:groupName key:groupField];
        [group setCount:CFBagGetCountOfValue(bag, (__bridge void *)groupName)];
        [mutableGroups addObject:group];
    }
    
    [parent setCategoryGroups:mutableGroups];
    CFRelease(bag);
}

- (void)updateFilteringGroups {
    // update the count for the first item, not sure if it should be done here
    [[groups libraryGroup] setCount:[publications count]];
    
    NSArray *selectedGroups = [self selectedGroups];
    BOOL hasStaleGroups = (([selectedGroups count] > 1 || ([[selectedGroups firstObject] groupType] & (BDSKExternalGroupType | BDSKLibraryGroupType)) == 0) && [[selectedGroups firstObject] document] == nil);
    
    // update the count for the smart groups when we're not loading a new set and they're displayed
    [[groups smartGroups] setValue:@-1 forKey:@"count"];
    if ([groupOutlineView isItemExpanded:[groups smartParent]] && [sortGroupsKey isEqualToString:BDSKDocumentCountKey])
        [[groups smartParent] resort];
    
    for (BDSKCategoryParentGroup *parent in [groups categoryParents])
        [self rebuildCategoryGroups:parent];
    
    if (hasStaleGroups)
        selectedGroups = [self currentEquivalentGroups:selectedGroups];
    
    [self reloadParentGroups:nil withSelection:selectedGroups];
}

- (BOOL)updateCategoryGroups:(BOOL)updateCategoryGroups smartGroups:(BOOL)updateSmartGroups {
    NSMutableArray *parentsToReload = [NSMutableArray array];
    NSArray *selectedGroups = [self selectedGroups];
    BOOL isSelected = NO;
    
    if (updateSmartGroups) {
        [[groups smartGroups] setValue:@-1 forKey:@"count"];
        isSelected = [self hasGroupTypeSelected:BDSKSmartGroupType];
        if ([groupOutlineView isItemExpanded:[groups smartParent]]) {
            if ([sortGroupsKey isEqualToString:BDSKDocumentCountKey]) {
                [[groups smartParent] resort];
                [parentsToReload addObject:[groups smartParent]];
            } else if (NO == [[NSUserDefaults standardUserDefaults] boolForKey:BDSKHideGroupCountKey]) {
                for (BDSKGroup *group in [groups smartGroups])
                    [self updateCountBubbleForGroup:group inView:nil];
            }
        }
    }
    
    if (updateCategoryGroups) {
        isSelected = isSelected || [self hasGroupTypeSelected:BDSKCategoryGroupType];
        for (BDSKCategoryParentGroup *parent in [groups categoryParents]) {
            [self rebuildCategoryGroups:parent];
            if ([groupOutlineView isItemExpanded:parent])
                [parentsToReload addObject:parent];
        }
    }
    
    BOOL didReload = NO;
    if ([parentsToReload count])
        didReload = [self reloadParentGroups:parentsToReload withSelection:selectedGroups];
    if (didReload == NO && isSelected) {
        // fix for bug #1362191: after changing a checkbox that removed an item from a smart group, the table scrolled to the top
        NSPoint scrollPoint = [tableView scrollPositionAsPercentage];
        [self displaySelectedGroups];
        [tableView setScrollPositionAsPercentage:scrollPoint];
        didReload = YES;
    }
    return didReload;
}

- (void)displaySelectedGroups{
    NSArray *selectedGroups = [self selectedGroups];
    NSArray *array;
    
    // optimize for single selections
    if ([selectedGroups count] == 1) {
        BDSKGroup *group = [selectedGroups lastObject];
        array = [group publications];
        // don't do this first immediately, as this may trigger a reload while we're reloading
        if (0 != ([group groupType] & BDSKExternalGroupType))
            [(BDSKExternalGroup *)group wantsPublicationsImmediately:NO];
    } else {
        // multiple selections are never shared groups, so they are contained in the publications
        NSMutableArray *filteredArray = [NSMutableArray arrayWithCapacity:[publications count]];
        
        // to take union, we add the items contained in any selected group
        // to intersect, we add the items not not contained in any selected group
        
        for (BibItem *pub in publications) {
            BOOL isContained = docFlags.intersectGroups;
            for (BDSKGroup *group in selectedGroups) {
                if ([group containsItem:pub] == !docFlags.intersectGroups) {
                    isContained = !docFlags.intersectGroups;
                    break;
                }
            }
            if (isContained)
                [filteredArray addObject:pub];
        }
        
        array = filteredArray;
    }
    
    [groupedPublications setArray:array];
    
    if ([self displaysControlView:BDSKControlViewFileSearch])
        [fileSearchController filterUsingURLs:[groupedPublications valueForKey:@"identifierURL"]];
    
    [self search:nil];
}

- (BDSKGroupCellView *)viewForGroup:(BDSKGroup *)group {
    if (0 != ([group groupType] & BDSKParentGroupType))
        return nil;
    NSInteger row = [groupOutlineView rowForItem:group];
    if (row == -1)
        return nil;
    return [groupOutlineView viewAtColumn:0 row:row makeIfNecessary:NO];
}

- (void)addSpinnerToView:(BDSKGroupCellView *)view {
    NSProgressIndicator *spinner = [groupSpinners firstObject];
    if (spinner) {
        [groupSpinners removeObjectAtIndex:0];
    } else {
        spinner = [[NSProgressIndicator alloc] init];
        [spinner setControlSize:NSControlSizeSmall];
        [spinner setStyle:NSProgressIndicatorSpinningStyle];
        [spinner setDisplayedWhenStopped:NO];
        [spinner sizeToFit];
        [spinner setUsesThreadedAnimation:YES];
        [spinner setTranslatesAutoresizingMaskIntoConstraints:NO];
        [spinner setContentCompressionResistancePriority:NSLayoutPriorityRequired forOrientation:NSLayoutConstraintOrientationHorizontal];
    }
    [view addSubview:spinner];
    [view setProgressIndicator:spinner];
    [NSLayoutConstraint activateConstraints:@[
        [[spinner leadingAnchor] constraintEqualToAnchor:[[view nameField] trailingAnchor] constant:2.0],
        [[view trailingAnchor] constraintEqualToAnchor:[spinner trailingAnchor] constant:2.0],
        [[spinner centerYAnchor] constraintEqualToAnchor:[view centerYAnchor]]]];
    [spinner startAnimation:nil];
}

- (void)removeSpinnerFromView:(BDSKGroupCellView *)view {
    NSProgressIndicator *spinner = [view progressIndicator];
    if (spinner) {
        [view setProgressIndicator:nil];
        [spinner stopAnimation:nil];
        if (groupSpinners == nil)
            groupSpinners = [[NSMutableArray alloc] init];
        [groupSpinners addObject:spinner];
        [spinner removeFromSuperview];
    }
}

- (void)updateCountBubbleForGroup:(BDSKGroup *)group inView:(BDSKGroupCellView *)view {
    if (view == nil)
        view = [self viewForGroup:group];
    if (view == nil)
        return;
    NSImageView *bubbleView = [view bubbleView];
    if ([group isRetrieving] == NO) {
        if ([view progressIndicator])
            [self removeSpinnerFromView:view];
        NSInteger count = [group failedDownload] ? -1 : [[NSUserDefaults standardUserDefaults] boolForKey:BDSKHideGroupCountKey] ? 0 : [group count];
        [bubbleView setImage:count == 0 ? nil : [groupOutlineView makeBubbleImageWithCount:count]];
    } else if ([view progressIndicator] == nil) {
        [bubbleView setImage:nil];
        [self addSpinnerToView:view];
    }
    [bubbleView setToolTip:[group errorMessage]];
}

- (BOOL)isGroupHighlighted:(BDSKGroup *)group forSelection:(NSArray *)selPubs {
    if ([selPubs count] == 0)
        return NO;
    for (BibItem *pub in selPubs) {
        if ([group containsItem:pub] != docFlags.intersectGroups)
            return NO == docFlags.intersectGroups;
    }
    return docFlags.intersectGroups;
}

- (void)updateGroupHighlights {
    BOOL hasHighlights = [[NSUserDefaults standardUserDefaults] boolForKey:BDSKHideGroupHighlightsKey] == NO &&
        [self numberOfSelectedPubs] > 0 &&
        [self hasGroupTypeSelected:BDSKExternalGroupType] == NO;
    NSArray *selectedPubs = hasHighlights ? [self selectedPublications] : nil;
    [groupOutlineView enumerateAvailableRowViewsUsingBlock:^(NSTableRowView *rowView, NSInteger row){
        BDSKGroup *group = [groupOutlineView itemAtRow:row];
        if (0 == ([group groupType] & (BDSKParentGroupType | BDSKExternalGroupType)) && [rowView respondsToSelector:@selector(setHighlighted:)]) {
            [(BDSKGroupRowView *)rowView setHighlighted:hasHighlights && [self isGroupHighlighted:group forSelection:selectedPubs]];
        }
    }];
}

#pragma mark Group fields

- (NSArray *)currentGroupFields{
    return [[groups categoryParents] valueForKey:@"key"];
}

- (void)addCurrentGroupField:(NSString *)newField {
    if ([[self currentGroupFields] containsObject:newField] == NO) {
        NSArray *selectedGroups = [self selectedGroups];
        BDSKCategoryParentGroup *group = [[BDSKCategoryParentGroup alloc] initWithKey:newField];
        [self rebuildCategoryGroups:group];
        [groups addCategoryParent:group];
        [self reloadParentGroups:nil withSelection:selectedGroups];
        // this is to set the sort descriptors and sorts the children
        [groupOutlineView expandItem:group];
        [[NSUserDefaults standardUserDefaults] setObject:[self currentGroupFields] forKey:BDSKCurrentGroupFieldsKey];
    }
}

- (void)removeCurrentGroupField:(NSString *)oldField {
    NSArray *selectedGroups = [self selectedGroups];
    for (BDSKCategoryParentGroup *group in [groups categoryParents]) {
        if ([[group key] isEqualToString:oldField]) {
            [self willRemoveGroups:[group children]];
            [groups removeCategoryParent:group];
            [self reloadParentGroups:nil withSelection:selectedGroups];
            [[NSUserDefaults standardUserDefaults] setObject:[self currentGroupFields] forKey:BDSKCurrentGroupFieldsKey];
            break;
        }
    }
}

- (void)setCurrentGroupField:(NSString *)newField forGroup:(BDSKCategoryParentGroup *)group {
    NSArray *selectedGroups = [self selectedGroups];
    if ([[self currentGroupFields] containsObject:newField] == NO) {
        [group setKey:newField];
        [self rebuildCategoryGroups:group];
        [self reloadParentGroups:@[group] withSelection:selectedGroups];
        [[NSUserDefaults standardUserDefaults] setObject:[self currentGroupFields] forKey:BDSKCurrentGroupFieldsKey];
    }
}

#pragma mark Actions

- (IBAction)sortGroupsByGroup:(id)sender{
	[self sortGroupsByKey:BDSKDocumentNameKey];
}

- (IBAction)sortGroupsByCount:(id)sender{
	[self sortGroupsByKey:BDSKDocumentCountKey];
}

- (IBAction)toggleGroupFieldAction:(id)sender{
    NSString *field = [sender representedObject];
    
    if ([[self currentGroupFields] containsObject:field])
        [self removeCurrentGroupField:field];
    else
        [self addCurrentGroupField:field];
}

- (IBAction)changeGroupFieldAction:(id)sender{
    NSString *field = [sender representedObject];
    
    id group = [[self clickedOrSelectedGroups] lastObject];
    if ([group groupType] == BDSKCategoryParentGroupType)
        [self setCurrentGroupField:field forGroup:group];
}

// for adding/removing groups, we use the searchfield sheets

- (IBAction)addGroupFieldAction:(id)sender{
	BDSKTypeManager *typeMan = [BDSKTypeManager sharedManager];
	NSArray *groupFields = [[NSUserDefaults standardUserDefaults] stringArrayForKey:BDSKGroupFieldsKey];
    NSArray *colNames = [typeMan allFieldNamesIncluding:@[BDSKPubTypeString, BDSKCrossrefString, BDSKColorLabelString]
                                              excluding:[[[typeMan invalidGroupFieldsSet] allObjects] arrayByAddingObjectsFromArray:groupFields]];
    
    id group = [[self clickedOrSelectedGroups] lastObject];
    if ([group groupType] != BDSKCategoryParentGroupType)
        group = nil;
    
    BDSKFieldSheetController *addFieldController = [BDSKFieldSheetController fieldSheetControllerWithChoosableFields:colNames
                                                                             label:NSLocalizedString(@"Name of group field:", @"Label for adding group field")];
	[addFieldController beginSheetModalForWindow:documentWindow completionHandler:^(NSModalResponse result){
        NSString *newGroupField = [addFieldController chosenField];
        if(result == NSModalResponseCancel || newGroupField == nil)
            return; // the user canceled
        
        if([newGroupField isInvalidGroupField] || [newGroupField isEqualToString:@""]){
            [[addFieldController window] orderOut:nil];
            NSAlert *alert = [[NSAlert alloc] init];
            [alert setMessageText:NSLocalizedString(@"Invalid Field", @"Message in alert dialog when choosing an invalid group field")];
            [alert setInformativeText:[NSString stringWithFormat:NSLocalizedString(@"The field \"%@\" can not be used for groups.", @"Informative text in alert dialog"), [newGroupField localizedFieldName]]];
            [alert beginSheetModalForWindow:documentWindow completionHandler:NULL];
            return;
        }
        
        NSMutableArray *array = [groupFields mutableCopy];
        if ([array indexOfObject:newGroupField] == NSNotFound)
            [array addObject:newGroupField];
        [[NSUserDefaults standardUserDefaults] setObject:array forKey:BDSKGroupFieldsKey];	
        if (group)
            [self setCurrentGroupField:newGroupField forGroup:group];
        else
            [self addCurrentGroupField:newGroupField];
    }];
}

- (IBAction)removeGroupFieldAction:(id)sender{
	NSArray *groupFields = [[NSUserDefaults standardUserDefaults] stringArrayForKey:BDSKGroupFieldsKey];
    BDSKFieldSheetController *removeFieldController = [BDSKFieldSheetController fieldSheetControllerWithSelectableFields:groupFields
                                                                                label:NSLocalizedString(@"Group field to remove:", @"Label for removing group field")];
	[removeFieldController beginSheetModalForWindow:documentWindow completionHandler:^(NSModalResponse result){
        NSString *oldGroupField = [removeFieldController selectedField];
        if(result == NSModalResponseCancel || [NSString isEmptyString:oldGroupField])
            return;
        
        NSMutableArray *array = [groupFields mutableCopy];
        [array removeObject:oldGroupField];
        [[NSUserDefaults standardUserDefaults] setObject:array forKey:BDSKGroupFieldsKey];
        
        if([[self currentGroupFields] containsObject:oldGroupField])
            [self removeCurrentGroupField:oldGroupField];
    }];
}    

- (IBAction)removeCategoryParentAction:(id)sender {
    BDSKCategoryParentGroup *group = [[self clickedOrSelectedGroups] lastObject];
    if ([group groupType] == BDSKCategoryParentGroupType)
        [self removeCurrentGroupField:[group key]];
}

- (void)editGroupWithoutWarning:(BDSKGroup *)group {
    if ([groupOutlineView isItemExpanded:[group parent]] == NO)
        [groupOutlineView expandItem:[group parent]];
    NSInteger i = [groupOutlineView rowForItem:group];
    BDSKASSERT(i != -1);
    
    if(i != -1){
        [groupOutlineView selectRowIndexes:[NSIndexSet indexSetWithIndex:i] byExtendingSelection:NO];
        [groupOutlineView scrollRowToVisible:i];
        
        // don't show the warning sheet, since presumably the user wants to change the group name
        [groupOutlineView editColumn:0 row:i withEvent:nil select:YES];
    }
}

- (IBAction)addSmartGroupAction:(id)sender {
	BDSKFilterController *filterController = [[BDSKFilterController alloc] init];
    [filterController beginSheetModalForWindow:documentWindow completionHandler:^(NSModalResponse result){
        if(result == NSModalResponseOK){
            BDSKFilter *filter = [[BDSKFilter alloc] initWithConditions:[filterController conditions] conjunction:[filterController conjunction]];
            BDSKSmartGroup *group = [[BDSKSmartGroup alloc] initWithFilter:filter];
            [groups addChildGroup:group];
            [self editGroupWithoutWarning:group];
            [[self undoManager] setActionName:NSLocalizedString(@"Add Smart Group", @"Undo action name")];
            // updating of the tables is done when finishing the edit of the name
        }
	}];
}

- (IBAction)addStaticGroupAction:(id)sender {
    BDSKStaticGroup *group = [[BDSKStaticGroup alloc] init];
    [groups addChildGroup:group];
    [self editGroupWithoutWarning:group];
    [[self undoManager] setActionName:NSLocalizedString(@"Add Static Group", @"Undo action name")];
    // updating of the tables is done when finishing the edit of the name
}

- (IBAction)addWebGroupAction:(id)sender {
    BDSKWebGroup *group = [[BDSKWebGroup alloc] init];
    [groups addChildGroup:group];
    [groupOutlineView expandItem:[group parent]];
    NSInteger row = [groupOutlineView rowForItem:group];
    if (row != -1)
        [groupOutlineView selectRowIndexes:[NSIndexSet indexSetWithIndex:row] byExtendingSelection:NO];
}

- (IBAction)addSearchGroupAction:(id)sender {
    BDSKSearchGroupSheetController *sheetController = [[BDSKSearchGroupSheetController alloc] init];
    [sheetController beginSheetModalForWindow:documentWindow completionHandler:^(NSModalResponse result){
        if(result == NSModalResponseOK){
            BDSKSearchGroup *group = [[BDSKSearchGroup alloc] initWithServerInfo:[sheetController serverInfo] searchTerm:nil];
            [groups addChildGroup:group];
            [groupOutlineView expandItem:[group parent]];
            NSInteger row = [groupOutlineView rowForItem:group];
            if (row != -1)
                [groupOutlineView selectRowIndexes:[NSIndexSet indexSetWithIndex:row] byExtendingSelection:NO];
        }
    }];
}

- (IBAction)newSearchGroupFromBookmark:(id)sender {
    NSDictionary *dict = [[sender representedObject] info];
    BDSKSearchGroup *group = [[BDSKSearchGroup alloc] initWithDictionary:dict];
    if (group) {
        [groups addChildGroup:(id)group];
        [groupOutlineView expandItem:[group parent]];
        NSInteger row = [groupOutlineView rowForItem:group];
        if (row != -1)
            [groupOutlineView selectRowIndexes:[NSIndexSet indexSetWithIndex:row] byExtendingSelection:NO];
    } else
        NSBeep();
}

- (void)addMenuItemsForBookmarks:(NSArray *)bookmarksArray level:(NSInteger)level toMenu:(NSMenu *)menu {
    for (BDSKSearchBookmark *bm in bookmarksArray) {
        if ([bm bookmarkType] == BDSKSearchBookmarkTypeFolder) {
            NSString *label = [bm label];
            NSMenuItem *item = [menu addItemWithTitle:label ?: @"" action:NULL keyEquivalent:@""];
            [item setImageAndSize:[bm icon]];
            [item setIndentationLevel:level];
            [item setRepresentedObject:bm];
            [self addMenuItemsForBookmarks:[bm children] level:level+1 toMenu:menu];
        }
    }
}

- (IBAction)addSearchBookmark:(id)sender {
    if ([self hasGroupTypeSelected:BDSKSearchGroupType] == NO) {
        NSBeep();
        return;
    }
    
    BDSKSearchGroup *group = (BDSKSearchGroup *)[[self selectedGroups] lastObject];
    BDSKBookmarkSheetController *bookmarkSheetController = [[BDSKBookmarkSheetController alloc] init];
	NSPopUpButton *folderPopUp = [bookmarkSheetController folderPopUpButton];
    [bookmarkSheetController setStringValue:[[group searchTerm] length] > 0 ? [NSString stringWithFormat:@"%@: %@", [group name], [group searchTerm]] : [group name]];
    [folderPopUp removeAllItems];
    BDSKSearchBookmark *bookmark = [[BDSKSearchBookmarkController sharedBookmarkController] bookmarkRoot];
    [self addMenuItemsForBookmarks:@[bookmark] level:0 toMenu:[folderPopUp menu]];
    [folderPopUp selectItemAtIndex:0];
    
    [bookmarkSheetController beginSheetModalForWindow:[self windowForSheet] completionHandler:^(NSModalResponse result){
        if (result == NSModalResponseOK) {
            BDSKSearchBookmark *newBookmark = [[BDSKSearchBookmark alloc] initWithInfo:[group dictionaryValue] label:[bookmarkSheetController stringValue]];
            if (newBookmark) {
                BDSKSearchBookmark *folder = [bookmarkSheetController selectedFolder] ?: [[BDSKSearchBookmarkController sharedBookmarkController] bookmarkRoot];
                [[BDSKSearchBookmarkController sharedBookmarkController] insertBookmark:bookmark atIndex:[folder countOfChildren] ofBookmark:folder animate:YES];
            }
        }
    }];
}

- (IBAction)addURLGroupAction:(id)sender {
    BDSKURLGroupSheetController *sheetController = [[BDSKURLGroupSheetController alloc] init];
    [sheetController beginSheetModalForWindow:documentWindow completionHandler:^(NSModalResponse result){
        if(result == NSModalResponseOK){
            BDSKURLGroup *group = [[BDSKURLGroup alloc] initWithURL:[sheetController URL]];
            [groups addChildGroup:group];
            [group wantsPublicationsImmediately:YES];
            [self editGroupWithoutWarning:group];
            [[self undoManager] setActionName:NSLocalizedString(@"Add External File Group", @"Undo action name")];
            // updating of the tables is done when finishing the edit of the name
        }
    }];
}

- (IBAction)addScriptGroupAction:(id)sender {
    BDSKScriptGroupSheetController *sheetController = [[BDSKScriptGroupSheetController alloc] init];
    [sheetController beginSheetModalForWindow:documentWindow completionHandler:^(NSModalResponse result){
        if(result == NSModalResponseOK){
            BDSKScriptGroup *group = [[BDSKScriptGroup alloc] initWithScriptPath:[sheetController path] scriptArguments:[sheetController arguments]];
            [groups addChildGroup:group];
            [group wantsPublicationsImmediately:YES];
            [self editGroupWithoutWarning:group];
            [[self undoManager] setActionName:NSLocalizedString(@"Add Script Group", @"Undo action name")];
            // updating of the tables is done when finishing the edit of the name
        }
    }];
}

- (void)removeGroups:(NSArray *)theGroups {
    BOOL didRemove = NO;
	
	for (BDSKGroup *group in theGroups) {
        if (([group groupType] & BDSKRemovableGroupType) != 0) {
            [groups removeChildGroup:group];
            if (([group groupType] & BDSKTempRemovableGroupType) == 0)
                didRemove = YES;
        }
	}
	if (didRemove)
		[[self undoManager] setActionName:NSLocalizedString(@"Remove Groups", @"Undo action name")];
}

- (IBAction)removeSelectedGroups:(id)sender {
    [self removeGroups:[self clickedOrSelectedGroups]];
}

- (void)editGroup:(BDSKGroup *)group {
    
    if ([group isEditable] == NO) {
		NSBeep();
        return;
    }
    
	if ([group groupType] == BDSKSmartGroupType) {
		BDSKFilter *filter = [(BDSKSmartGroup *)group filter];
		BDSKFilterController *filterController = [[BDSKFilterController alloc] initWithFilter:filter];
        [filterController beginSheetModalForWindow:documentWindow completionHandler:^(NSModalResponse result){
            if (result == NSModalResponseOK) {
                [filter setConditions:[filterController conditions]];
                [filter setConjunction:[filterController conjunction]];
                [[self undoManager] setActionName:NSLocalizedString(@"Edit Smart Group", @"Undo action name")];
            }
        }];
	} else if ([group groupType] == BDSKCategoryGroupType) {
        // this must be a person field
        BDSKASSERT([[group name] isKindOfClass:[BibAuthor class]]);
        if ([(BDSKCategoryGroup *)group isEmpty] == NO)
            [self showPerson:(BibAuthor *)[group name]];
	} else if ([group groupType] == BDSKURLGroupType) {
        BDSKURLGroup *urlGroup = (BDSKURLGroup *)group;
        BDSKURLGroupSheetController *sheetController = [(BDSKURLGroupSheetController *)[BDSKURLGroupSheetController alloc] initWithURL:[urlGroup URL]];
        [sheetController beginSheetModalForWindow:documentWindow completionHandler:^(NSModalResponse result){
            if (result == NSModalResponseOK) {
                [urlGroup setURL:[sheetController URL]];
                [[self undoManager] setActionName:NSLocalizedString(@"Edit External File Group", @"Undo action name")];
            }
        }];
	} else if ([group groupType] == BDSKScriptGroupType) {
        BDSKScriptGroup *scriptGroup = (BDSKScriptGroup *)group;
        BDSKScriptGroupSheetController *sheetController = [(BDSKScriptGroupSheetController *)[BDSKScriptGroupSheetController alloc] initWithPath:[scriptGroup scriptPath] arguments:[scriptGroup scriptArguments]];
        [sheetController beginSheetModalForWindow:documentWindow completionHandler:^(NSModalResponse result){
            if (result == NSModalResponseOK) {
                NSString *path = [sheetController path];
                [scriptGroup setScriptPath:path];
                [scriptGroup setScriptArguments:[sheetController arguments]];
                [scriptGroup setScriptType:[[NSWorkspace sharedWorkspace] isAppleScriptFileAtPath:path] ? BDSKAppleScriptType: BDSKShellScriptType];
                [[self undoManager] setActionName:NSLocalizedString(@"Edit Script Group", @"Undo action name")];
            }
        }];
	} else if ([group groupType] == BDSKSearchGroupType) {
        BDSKSearchGroup *searchGroup = (BDSKSearchGroup *)group;
        BDSKSearchGroupSheetController *sheetController = [(BDSKSearchGroupSheetController *)[BDSKSearchGroupSheetController alloc] initWithServerInfo:[searchGroup serverInfo]];
        [sheetController beginSheetModalForWindow:documentWindow completionHandler:^(NSModalResponse result){
            if (result == NSModalResponseOK) {
                [searchGroup setServerInfo:[sheetController serverInfo]];
            }
        }];
	}
}

- (IBAction)editGroupDoubleClickAction:(id)sender {
    NSInteger row = [groupOutlineView rowForView:sender];
    if (row != -1)
        [self editGroup:[groupOutlineView itemAtRow:row]];
}

- (IBAction)editGroupAction:(id)sender {
    NSArray *selectedGroups = [self clickedOrSelectedGroups];
    if ([selectedGroups count] != 1) {
        NSBeep();
        return;
    }
    [self editGroup:[selectedGroups lastObject]];
}

- (IBAction)renameGroupAction:(id)sender {
	NSInteger row = [groupOutlineView clickedOrSelectedRow];
	if (row == -1) {
		NSBeep();
		return;
	} 
    
    id item = [groupOutlineView itemAtRow:row];
    if ([item isNameEditable] == NO) {
        NSBeep();
        return;
    }
    if ([groupOutlineView isRowSelected:row] == NO || [groupOutlineView numberOfSelectedRows] > 1)
        [groupOutlineView selectRowIndexes:[NSIndexSet indexSetWithIndex:row] byExtendingSelection:NO];
    [groupOutlineView editColumn:0 row:row withEvent:nil select:YES];
}

- (IBAction)copyGroupURLAction:(id)sender {
	id group = [[self clickedOrSelectedGroups] lastObject];
    NSURL *url = nil;
    NSString *title = nil;
    
	if (0 == ([group groupType] & BDSKExternalGroupType)) {
		NSBeep();
		return;
	} 
    if ([group groupType] == BDSKSearchGroupType) {
        url = [[(BDSKSearchGroup *)group serverInfo] URLValue];
        title = [[(BDSKSearchGroup *)group serverInfo] name];
    } else if ([group groupType] == BDSKURLGroupType) {
        url = [(BDSKURLGroup *)group URL];
    } else if ([group groupType] == BDSKScriptGroupType && [(BDSKScriptGroup *)group scriptPath]) {
        url = [NSURL fileURLWithPath:[(BDSKScriptGroup *)group scriptPath] isDirectory:NO];
    } else if ([group groupType] == BDSKWebGroupType) {
        url = [(BDSKWebGroup *)group URL];
        title = [group label];
    }
    if (url == nil) {
		NSBeep();
		return;
	} 
    if (title == nil)
        title = [url isFileURL] ? [url lastPathComponent] : [url absoluteString];
	
    NSPasteboard *pboard = [NSPasteboard generalPasteboard];
    [pboard clearContents];
    [pboard writeURLs:@[url] names:@[title]];
}

- (IBAction)selectLibraryGroup:(id)sender {
	[groupOutlineView deselectAll:sender];
}

- (IBAction)changeIntersectGroupsAction:(id)sender {
    BOOL flag = (BOOL)[sender tag];
    if (docFlags.intersectGroups != flag) {
        docFlags.intersectGroups = flag;
        [[NSUserDefaults standardUserDefaults] setBool:flag forKey:BDSKIntersectGroupsKey];
        if ([groupOutlineView numberOfSelectedRows] > 1)
            [[NSNotificationCenter defaultCenter] postNotificationName:BDSKGroupTableSelectionChangedNotification object:self];
    }
}

- (IBAction)editNewStaticGroupWithSelection:(id)sender{
    if ([self displaysFileSearch] == NSControlStateValueMixed) {
        NSBeep();
        return;
    }
    
    NSArray *names = [[groups staticGroups] valueForKeyPath:@"@distinctUnionOfObjects.name"];
    NSArray *pubs = [self selectedPublications];
    NSString *baseName = NSLocalizedString(@"Untitled", @"");
    NSString *name = baseName;
    BDSKStaticGroup *group;
    NSUInteger i = 1;
    while([names containsObject:name]){
        name = [NSString stringWithFormat:@"%@%lu", baseName, (unsigned long)i++];
    }
    
    // first merge in shared groups
    if ([self hasGroupTypeSelected:BDSKExternalGroupType])
        pubs = [self mergeInPublications:pubs];
    
    group = [[BDSKStaticGroup alloc] initWithName:name publications:pubs];
    
    [groups addChildGroup:group];
    [groupOutlineView deselectAll:nil];
    
    dispatch_async(dispatch_get_main_queue(), ^{
        [self editGroupWithoutWarning:group];
    });
}

- (void)editNewCategoryGroupWithSelectionForGroupField:(NSString *)groupField {
    NSUInteger idx = [[self currentGroupFields] indexOfObject:groupField];
    BDSKASSERT(idx != NSNotFound);
    if (idx == NSNotFound)
        return;
    BDSKCategoryParentGroup *parent = [[groups categoryParents] objectAtIndex:idx];
    NSArray *categoryGroups = [parent categoryGroups];
    BOOL isAuthor = [groupField isPersonField];
    NSArray *names = [categoryGroups valueForKeyPath:isAuthor ? @"@distinctUnionOfObjects.name.lastName" : @"@distinctUnionOfObjects.name"];
    NSArray *pubs = [self selectedPublications];
    NSString *baseName = NSLocalizedString(@"Untitled", @"");
    id name = baseName;
    BDSKCategoryGroup *group;
    NSUInteger i = 1;
    
    while ([names containsObject:name])
        name = [NSString stringWithFormat:@"%@%lu", baseName, (unsigned long)i++];
    if (isAuthor)
        name = [BibAuthor authorWithName:name];
    group = [[BDSKCategoryGroup alloc] initWithName:name key:groupField];
    
    // first merge in shared groups
    if ([self hasGroupTypeSelected:BDSKExternalGroupType])
        pubs = [self mergeInPublications:pubs];
    
    NSArray *selectedGroups = [self selectedGroups];
    
    [self addPublications:pubs toGroup:group];
    [groupOutlineView deselectAll:nil];
    
    [self rebuildCategoryGroups:parent];
    
    [self reloadParentGroups:@[parent] withSelection:selectedGroups];
    // should we reload when this return NO?
    
    dispatch_async(dispatch_get_main_queue(), ^{
        NSUInteger realIdx = [[parent categoryGroups] indexOfObject:group];
        if (realIdx != NSNotFound)
            [self editGroupWithoutWarning:[[parent categoryGroups] objectAtIndex:realIdx]];
    });
}

- (IBAction)editNewCategoryGroupWithSelection:(id)sender{
    if ([self displaysFileSearch] == NSControlStateValueMixed) {
        NSBeep();
        return;
    }
    
    NSArray *currentGroupFields = [self currentGroupFields];
    if ([currentGroupFields count] == 0) {
        NSBeep();
    } else if ([currentGroupFields count] == 1) {
        [self editNewCategoryGroupWithSelectionForGroupField:[currentGroupFields lastObject]];
    } else {
        BDSKFieldSheetController *chooseFieldController = [BDSKFieldSheetController fieldSheetControllerWithSelectableFields:currentGroupFields
                                                                                    label:NSLocalizedString(@"Group field:", @"Label for choosing group field")];
        [chooseFieldController setDefaultButtonTitle:NSLocalizedString(@"Choose", @"Button title")];
        [chooseFieldController beginSheetModalForWindow:documentWindow completionHandler:^(NSModalResponse result){
            NSString *groupField = [chooseFieldController selectedField];
            if(result == NSModalResponseCancel || [NSString isEmptyString:groupField])
                return;
            
            [self editNewCategoryGroupWithSelectionForGroupField:groupField];
        }];
    }
}

- (IBAction)mergeInExternalGroup:(id)sender{
    // we should have a single external group selected
    id group = [[self clickedOrSelectedGroups] lastObject];
    if (0 == ([group groupType] & BDSKExternalGroupType)) {
        NSBeep();
        return;
    }
    [group wantsPublicationsImmediately:YES];
    [self mergeInPublications:[group publications]];
}

- (IBAction)mergeInExternalPublications:(id)sender{
    if ([self hasGroupTypeSelected:BDSKExternalGroupType] == NO || [self numberOfClickedOrSelectedPubs] == 0) {
        NSBeep();
        return;
    }
    [self mergeInPublications:[self clickedOrSelectedPublications]];
}

- (IBAction)refreshAllExternalGroups:(id)sender{
    [self refreshSharedBrowsing:sender];
    [[groups URLGroups] makeObjectsPerformSelector:@selector(refresh)];
    [[groups scriptGroups] makeObjectsPerformSelector:@selector(refresh)];
    [[groups searchGroups] makeObjectsPerformSelector:@selector(refresh)];
    [[groups webGroups] makeObjectsPerformSelector:@selector(refresh)];
}

- (IBAction)refreshSelectedGroups:(id)sender{
    id group = [[self clickedOrSelectedGroups] firstObject];
    if (([group groupType] & BDSKExternalGroupType) != 0) {
        [group refresh];
    } else NSBeep();
}

- (IBAction)openBookmark:(id)sender{
    NSURL *url = [sender representedObject];
    if ([url isKindOfClass:[BDSKBookmark class]])
        url = [(BDSKBookmark *)url URL];
    if ([self openURL:url] == NO)
        NSBeep();
}

- (IBAction)addBookmark:(id)sender {
    if ([self hasGroupTypeSelected:BDSKWebGroupType])
        [[(BDSKWebGroup *)[[self selectedGroups] lastObject] webView] addBookmark:sender];
    else
        NSBeep();
}

- (IBAction)changeGroupName:(id)sender {
    NSInteger row = [groupOutlineView rowForView:sender];
    if (row == -1)
        return;
    BDSKGroup *group = [groupOutlineView itemAtRow:row];
    id newName = [sender objectValue];
    if ([group groupType] == BDSKCategoryGroupType) {
        id oldName = [group name];
        BOOL isAuthor = [[(BDSKCategoryGroup *)group key] isPersonField];
        if ((isAuthor != [oldName isKindOfClass:[BibAuthor class]] || isAuthor != [newName isKindOfClass:[BibAuthor class]]) ||
            (isAuthor ? [[oldName originalName] isEqualToString:[newName originalName]] : [[group name] isEqualToString:newName])) {
            [sender setObjectValue:oldName];
            return;
        }
        NSArray *pubs = [groupedPublications copy];
        // change the name of the group first, so we can preserve the selection; we need the old group name to move though
        [(BDSKCategoryGroup *)group setName:newName];
        [self movePublications:pubs toGroup:(BDSKCategoryGroup *)group fromGroupNamed:oldName];
    } else if ([group isNameEditable] && NO == [[group name] isEqualToString:newName]) {
        [(id<BDSKMutableGroup>)group setName:newName];
        [[self undoManager] setActionName:NSLocalizedString(@"Rename Group", @"Undo action name")];
    }
}

#pragma mark Add or remove items

- (NSArray *)mergeInPublications:(NSArray *)items{
    // first construct a set of current items to compare based on BibItem equality callbacks
    NSHashTable *currentPubs = [[NSHashTable alloc] initWithPointerFunctions:[NSPointerFunctions equivalencePointerFunctions] capacity:[publications count]];
    for (BibItem *pub in publications)
        [currentPubs addObject:pub];
    
    NSMutableArray *newPubs = [NSMutableArray arrayWithCapacity:[items count]];
    
    for (BibItem *pub in items) {
        if ([currentPubs containsObject:pub] == NO) {
            // get complex strings with the correct macroResolver
            BibItem *copiedPub = [pub copyWithMacroResolver:[self macroResolver]];
            if ([copiedPub hasEmptyOrDefaultCiteKey] == NO && [publications itemForCiteKey:[copiedPub citeKey]] != nil)
                [copiedPub setCiteKey:[BibItem defaultCiteKey]];
            [newPubs addObject:copiedPub];
        }
    }
    
    if ([newPubs count] == 0)
        return @[];
    
    [self importPublications:newPubs options:BDSKImportSelectLibrary | BDSKImportNoEdit];
	
	[[self undoManager] setActionName:NSLocalizedString(@"Merge External Publications", @"Undo action name")];
    
    return newPubs;
}

- (void)addPublications:(NSArray *)pubs toGroup:(BDSKCategoryGroup *)group{
    NSMutableArray *changedPubs = [NSMutableArray arrayWithCapacity:[pubs count]];
    NSMutableArray *oldValues = [NSMutableArray arrayWithCapacity:[pubs count]];
    NSMutableArray *newValues = [NSMutableArray arrayWithCapacity:[pubs count]];
    NSString *field = [group key];
    NSInteger count = 0;
    BDSKFieldAction handleInherited = BDSKFieldActionAsk;
    if ([field isEqualToString:BDSKColorLabelString])
        field = BDSKColorString;

    for (BibItem *pub in pubs) {
        BDSKASSERT([pub isKindOfClass:[BibItem class]]);        
        
        NSString *oldValue = nil;
        if(field && [field isEqualToString:BDSKPubTypeString] == NO)
            oldValue = [pub stringValueOfField:field];
        if ([oldValue isInherited]) {
            if (handleInherited == BDSKFieldActionIgnore || [pubs containsObject:[pub crossrefParent]] || [[pub groupsForField:field] containsObject:[group name]]) {
                // inherited values may be updated in the parent
                continue;
            } else if (handleInherited == BDSKFieldActionAsk) {
                NSAlert *alert = [[NSAlert alloc] init];
                [alert setMessageText:NSLocalizedString(@"Inherited Value", @"Message in alert dialog when trying to edit inherited value")];
                [alert setInformativeText:NSLocalizedString(@"One or more items have a value that was inherited from an item linked to by the Crossref field. This operation would break the inheritance for this value. What do you want me to do with inherited values?", @"Informative text in alert dialog")];
                [[alert addButtonWithTitle:NSLocalizedString(@"Don't Change", @"Button title")] setTag:BDSKFieldActionIgnore];
                if (field && [field isSingleValuedGroupField] == NO)
                    [[alert addButtonWithTitle:NSLocalizedString(@"Append", @"Button title")] setTag:BDSKFieldActionAppend];
                [[alert addButtonWithTitle:NSLocalizedString(@"Set", @"Button title")] setTag:BDSKFieldActionSet];
                handleInherited = [alert runModal];
                if (handleInherited == BDSKFieldActionIgnore)
                    continue;
            }
        }
        
        BDSKFieldAction rv = [pub addToGroup:group handleInherited:handleInherited];
		
		if (rv == BDSKFieldActionSet || rv == BDSKFieldActionAppend) {
            count++;
            if (field && [field isEqualToString:BDSKPubTypeString] == NO) {
                [changedPubs addObject:pub];
                [oldValues addObject:oldValue ?: @""];
                [newValues addObject:[pub stringValueOfField:field]];
            }
		}
    }
	
	if(count > 0){
        [[self undoManager] setActionName:NSLocalizedString(@"Add To Group", @"Undo action name")];
        if([changedPubs count])
            [self userChangedField:field ofPublications:changedPubs from:oldValues to:newValues];
    }
}

- (void)removePublications:(NSArray *)pubs fromGroups:(NSArray *)groupArray{
	NSInteger count = 0;
	BDSKFieldAction handleInherited = BDSKFieldActionAsk;
	NSString *groupName = nil;
    
    for (BDSKCategoryGroup *group in groupArray){
        if (([group groupType] & BDSKCategoryGroupType) == 0 || [group allowsRemoval] == NO)
            continue;
        
		if (groupName == nil)
			groupName = [NSString stringWithFormat:NSLocalizedString(@"group %@", @"Partial status message"), [group name]];
		else
			groupName = NSLocalizedString(@"selected groups", @"Partial status message");
		
        NSMutableArray *changedPubs = [NSMutableArray arrayWithCapacity:[pubs count]];
        NSMutableArray *oldValues = [NSMutableArray arrayWithCapacity:[pubs count]];
        NSMutableArray *newValues = [NSMutableArray arrayWithCapacity:[pubs count]];
        NSString *field = [group key];
        NSInteger tmpCount = 0;
        if ([field isEqualToString:BDSKColorLabelString])
            field = BDSKColorString;
        
		for (BibItem *pub in pubs) {
			BDSKASSERT([pub isKindOfClass:[BibItem class]]);        
			
            NSString *oldValue = nil;
            if(field)
                oldValue = [pub stringValueOfField:field];
            if ([oldValue isInherited]) {
                if (handleInherited == BDSKFieldActionIgnore || [pubs containsObject:[pub crossrefParent]] || [[pub groupsForField:field] containsObject:[group name]] == NO) {
                    // inherited values may be updated in the parent
                    continue;
                } else if (handleInherited == BDSKFieldActionAsk) {
                    NSAlert *alert = [[NSAlert alloc] init];
                    [alert setMessageText:NSLocalizedString(@"Inherited Value", @"Message in alert dialog when trying to edit inherited value")];
                    [alert setInformativeText:NSLocalizedString(@"One or more items have a value that was inherited from an item linked to by the Crossref field. This operation would break the inheritance for this value. What do you want me to do with inherited values?", @"Informative text in alert dialog")];
                    [[alert addButtonWithTitle:NSLocalizedString(@"Don't Change", @"Button title")] setTag:BDSKFieldActionIgnore];
                    [[alert addButtonWithTitle:NSLocalizedString(@"Remove", @"Button title")] setTag:BDSKFieldActionAppend];
                    handleInherited = [alert runModal];
                    if (handleInherited == BDSKFieldActionIgnore)
                        continue;
                }
            }
            
            BDSKFieldAction rv = [pub removeFromGroup:group handleInherited:handleInherited];
			
			if (rv == BDSKFieldActionSet || rv == BDSKFieldActionAppend) {
				tmpCount++;
                if (field && [field isEqualToString:BDSKPubTypeString] == NO) {
                    [changedPubs addObject:pub];
                    [oldValues addObject:oldValue ?: @""];
                    [newValues addObject:[pub stringValueOfField:field]];
                }
			}
		}
        
        count = MAX(count, tmpCount);
        if ([changedPubs count])
            [self userChangedField:field ofPublications:changedPubs from:oldValues to:newValues];
	}
	
	if (count > 0) {
		[[self undoManager] setActionName:NSLocalizedString(@"Remove from Group", @"Undo action name")];
		NSString * pubSingularPlural;
		if (count == 1)
			pubSingularPlural = NSLocalizedString(@"publication", @"publication, in status message");
		else
			pubSingularPlural = NSLocalizedString(@"publications", @"publications, in status message");
        NSString *status = [NSString stringWithFormat:NSLocalizedString(@"Removed %ld %@ from %@", @"Status message: Removed [number] publications(s) from selected group(s)"), (long)count, pubSingularPlural, groupName];
        [self performSelector:@selector(setStatus:) withObject:status afterDelay:0.01];
	}
}

- (void)movePublications:(NSArray *)pubs toGroup:(BDSKCategoryGroup *)group fromGroupNamed:(id)groupName{
	NSInteger count = 0;
	BDSKFieldAction handleInherited = BDSKFieldActionAsk;
    NSMutableArray *changedPubs = [NSMutableArray arrayWithCapacity:[pubs count]];
    NSMutableArray *oldValues = [NSMutableArray arrayWithCapacity:[pubs count]];
    NSMutableArray *newValues = [NSMutableArray arrayWithCapacity:[pubs count]];
    NSString *field = [group key];
    if ([field isEqualToString:BDSKColorLabelString])
        field = BDSKColorString;
    
	for (BibItem *pub in pubs){
		BDSKASSERT([pub isKindOfClass:[BibItem class]]);        
		
        NSString *oldValue = nil;
        if (field && [field isEqualToString:BDSKPubTypeString] == NO)
            oldValue = [pub stringValueOfField:field];
        if ([oldValue isInherited]) {
            if (handleInherited == BDSKFieldActionIgnore || [pubs containsObject:[pub crossrefParent]] || [[pub groupsForField:field] containsObject:groupName] == NO) {
                // inherited values may be updated in the parent
                continue;
            } else if (handleInherited == BDSKFieldActionAsk) {
                NSAlert *alert = [[NSAlert alloc] init];
                [alert setMessageText:NSLocalizedString(@"Inherited Value", @"Message in alert dialog when trying to edit inherited value")];
                [alert setInformativeText:NSLocalizedString(@"One or more items have a value that was inherited from an item linked to by the Crossref field. This operation would break the inheritance for this value. What do you want me to do with inherited values?", @"Informative text in alert dialog")];
                [[alert addButtonWithTitle:NSLocalizedString(@"Don't Change", @"Button title")] setTag:BDSKFieldActionIgnore];
                [[alert addButtonWithTitle:NSLocalizedString(@"Remove", @"Button title")] setTag:BDSKFieldActionAppend];
                handleInherited = [alert runModal];
                if (handleInherited == BDSKFieldActionIgnore)
                    continue;
            }
        }
        
        BDSKFieldAction rv = [pub moveToGroup:group fromGroupNamed:groupName handleInherited:handleInherited];
        
        if (rv == BDSKFieldActionSet || rv == BDSKFieldActionAppend) {
			count++;
            if (field && [field isEqualToString:BDSKPubTypeString] == NO) {
                [changedPubs addObject:pub];
                [oldValues addObject:oldValue ?: @""];
                [newValues addObject:[pub stringValueOfField:field]];
            }
        }
	}
	
	if (count > 0) {
        [[self undoManager] setActionName:NSLocalizedString(@"Rename Group", @"Undo action name")];
        if ([changedPubs count])
            [self userChangedField:field ofPublications:changedPubs from:oldValues to:newValues];
    }
}

#pragma mark Sorting

- (NSArray *)groupSortDescriptors {
    NSArray *sortDescriptors = nil;
    
    if([sortGroupsKey isEqualToString:BDSKDocumentCountKey]){
        NSSortDescriptor *countSort = [[NSSortDescriptor alloc] initWithKey:@"count" ascending:!docFlags.sortGroupsDescending selector:@selector(compare:)];
        NSSortDescriptor *nameSort = [[NSSortDescriptor alloc] initWithKey:@"name" ascending:YES selector:@selector(sortCompare:)];
        sortDescriptors = @[countSort, nameSort];
    } else {
        NSSortDescriptor *nameSort = [[NSSortDescriptor alloc] initWithKey:@"name" ascending:!docFlags.sortGroupsDescending selector:@selector(sortCompare:)];
        sortDescriptors = @[nameSort];
    }

    return sortDescriptors;
}

- (void)sortGroupsByKey:(NSString *)key{
    // nil key indicates resort
    if (key) {
        if ([key isEqualToString:sortGroupsKey]) {
            // clicked the sort arrow in the table header, change sort order
            docFlags.sortGroupsDescending = !docFlags.sortGroupsDescending;
        } else {
            // change key
            // save new sorting selector, and re-sort the array.
            docFlags.sortGroupsDescending = [key isEqualToString:BDSKDocumentCountKey]; // more appropriate for default count sort
            sortGroupsKey = key;
        }
        [[NSUserDefaults standardUserDefaults] setObject:sortGroupsKey forKey:BDSKSortGroupsKey];
        [[NSUserDefaults standardUserDefaults] setBool:docFlags.sortGroupsDescending forKey:BDSKSortGroupsDescendingKey];    
    }
    
    NSArray *selectedGroups = [self selectedGroups];
    NSArray *sortDescriptors = [self groupSortDescriptors];
    for (BDSKParentGroup *parent in groups) {
        if ([groupOutlineView isItemExpanded:parent])
            [parent sortUsingDescriptors:sortDescriptors];
    }
    [self reloadParentGroups:nil withSelection:selectedGroups];
}

static inline BOOL identicalArrays(NSArray *array1, NSArray *array2) {
    NSUInteger i, iMax = [array1 count];
    if (iMax != [array2 count])
        return NO;
    for (i = 0; i < iMax; i++) {
        if ([array1 objectAtIndex:i] != [array2 objectAtIndex:i])
            return NO;
    }
    return YES;
}

// this should only be called when the item is expanded
- (BOOL)resortParentGroup:(BDSKParentGroup *)parentGroup {
    NSArray *selectedGroups = [self selectedGroups];
    NSArray *children = [[parentGroup children] copy];
    [parentGroup resort];
    BOOL unchanged = identicalArrays(children, [parentGroup children]);
    if (unchanged == NO)
        [self reloadParentGroups:@[parentGroup] withSelection:selectedGroups];
    return unchanged == NO;
}

- (BOOL)resortParentGroupForCount:(BDSKParentGroup *)parentGroup {
    if ([sortGroupsKey isEqualToString:BDSKDocumentCountKey] == NO)
        return NO;
    NSPoint scrollPoint = [groupOutlineView scrollPositionAsPercentage];
    BOOL didReload = [self resortParentGroup:[groups staticParent]];
    if (didReload)
        [groupOutlineView setScrollPositionAsPercentage:scrollPoint];
    return didReload;
}

#pragma mark Importing

- (void)setImportedOfDuplicatePublications:(NSArray *)pubs {
    NSHashTable *pubSet = [[NSHashTable alloc] initWithPointerFunctions:[NSPointerFunctions equivalencePointerFunctions] capacity:[publications count]];
    for (BibItem *pub in publications)
        [pubSet addObject:pub];
    for (BibItem *pub in pubs) {
        if ([pubSet containsObject:pub])
            [pub setImported:YES];
    }
}

- (void)setImported:(BOOL)flag forDuplicatesOfPublications:(NSArray *)pubs {
    NSHashTable *pubSet = [[NSHashTable alloc] initWithPointerFunctions:[NSPointerFunctions equivalencePointerFunctions] capacity:[pubs count]];
    for (BibItem *pub in pubs)
        [pubSet addObject:pub];
    
    for (BDSKExternalGroup *group in [[groups externalParent] children]) {
        // don't trigger a load or update of external groups every time you add/remove a pub
        for (BibItem *pub in [group publications]) {
            if ([pubSet containsObject:pub])
                [pub setImported:flag];
        }
    }
	
    if ([self hasGroupTypeSelected:BDSKExternalGroupType]) {
        NSUInteger col = [[tableView tableColumnIdentifiers] indexOfObject:BDSKImportOrderString];
        if (col != NSNotFound) {
            [[self shownPublications] enumerateObjectsUsingBlock:^(BibItem *pub, NSUInteger row, BOOL *stop) {
                if ([pubSet containsObject:pub]) {
                    NSTableCellView *view = [tableView viewAtColumn:col row:row makeIfNecessary:NO];
                    if (view)
                        [self updateView:view forField:BDSKImportOrderString ofItem:pub];
                }
            }];
        }
    }
}

- (IBAction)importItem:(id)sender {
    NSInteger row = [tableView rowForView:sender];
    if (row == -1) {
        NSBeep();
        return;
    }
    
    BibItem *pub = [[shownPublications objectAtIndex:row] copyWithMacroResolver:[self macroResolver]];
    if ([pub hasEmptyOrDefaultCiteKey] == NO && [publications itemForCiteKey:[pub citeKey]] != nil)
        [pub setCiteKey:[BibItem defaultCiteKey]];
    // also import a possible crossref parent if that wasn't already present
    BibItem *parent = [pub crossrefParent];
    if ([parent isImported])
        parent = nil;
    else
        parent = [parent copyWithMacroResolver:[self macroResolver]];

    NSArray *newPubs = [NSArray arrayWithObjects:pub, parent, nil];
    
    [self importPublications:newPubs options:BDSKImportAggregate | BDSKImportNoEdit];
    
	[[self undoManager] setActionName:NSLocalizedString(@"Import Publication", @"Undo action name")];
}

#pragma mark Opening a URL

- (BOOL)openURL:(NSURL *)url {
    BDSKWebGroup *group = nil;
    if ([self hasGroupTypeSelected:BDSKWebGroupType]) {
        group = [[self selectedGroups] lastObject];
        [group setURL:url];
    } else {
        for (group in [groups webGroups])
            if ([group isWebViewLoaded] == NO) break;
        if (group == nil) {
            group = [[BDSKWebGroup alloc] init];
            [groups addChildGroup:group];
        }
        [group setURL:url];
        [self selectGroup:group];
    }
    return group != nil;
}

@end

static CFHashCode BDSKEquivalenceHash(const void *value)
{
    return [(__bridge id)value equivalenceHash];
}

static Boolean BDSKEquivalent(const void *value1, const void *value2)
{
    return [(__bridge id)value1 isEquivalent:(__bridge id)value2];
}
