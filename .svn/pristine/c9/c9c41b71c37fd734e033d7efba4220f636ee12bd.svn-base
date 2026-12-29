//
//  BibDocument_Groups.h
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

#import <Cocoa/Cocoa.h>
#import "BibDocument.h"
#import "BDSKGroup.h"

NS_ASSUME_NONNULL_BEGIN

@class BDSKSmartGroup, BDSKStaticGroup, BDSKCategoryGroup, BDSKExternalGroup, BDSKURLGroup, BDSKScriptGroup, BDSKWebGroup, BDSKParentGroup, BDSKCategoryParentGroup, BDSKFilterController, BDSKURLGroupSheetController, BDSKScriptGroupSheetController, BDSKGroupCellView;

@interface BibDocument (Groups)

- (BOOL)hasGroupTypeSelected:(BDSKGroupType)groupType;
- (BOOL)hasGroupTypeClickedOrSelected:(BDSKGroupType)groupType;

@property (nonatomic, readonly) NSArray<NSString *> *currentGroupFields;

@property (nonatomic, readonly) NSArray<__kindof BDSKGroup *> *selectedGroups;
@property (nonatomic, readonly) NSArray<__kindof BDSKGroup *> *clickedOrSelectedGroups;
- (BOOL)selectGroup:(__kindof BDSKGroup *)aGroup;
- (BOOL)selectGroups:(NSArray<__kindof BDSKGroup *> *)theGroups;
- (NSArray<__kindof BDSKGroup *> *)currentEquivalentGroups:(NSArray<__kindof BDSKGroup *> *)groupArray;

- (void)updateFilteringGroups;
- (BOOL)updateCategoryGroups:(BOOL)updateCategoryGroups smartGroups:(BOOL)updateSmartGroups;
- (void)displaySelectedGroups;

- (void)addPublications:(NSArray<BibItem *> *)pubs toGroup:(BDSKCategoryGroup *)group;
- (void)removePublications:(NSArray<BibItem *> *)pubs fromGroups:(NSArray<BDSKCategoryGroup *> *)groupArray;
- (void)movePublications:(NSArray<BibItem *> *)pubs toGroup:(BDSKCategoryGroup *)group fromGroupNamed:(id)groupName;

- (IBAction)toggleGroupFieldAction:(nullable id)sender;
- (IBAction)changeGroupFieldAction:(nullable id)sender;
- (IBAction)addGroupFieldAction:(nullable id)sender;
- (IBAction)removeGroupFieldAction:(nullable id)sender;
- (IBAction)removeCategoryParentAction:(nullable id)sender;

- (void)showWebGroupView;
- (void)hideWebGroupView;

- (void)showSearchGroupView;
- (void)hideSearchGroupView;

- (void)groupNameDidChange:(BDSKGroup *)group;
- (void)groupDidUpdate:(BDSKGroup *)group updatedPublications:(BOOL)updatedPubs;

- (void)handleSharedGroupsChangedNotification:(nullable NSNotification *)notification;
- (void)handleGroupTableSelectionChangedNotification:(nullable NSNotification *)notification;

- (void)willRemoveGroups:(NSArray<BDSKGroup *> *)groupsToRemove;
- (BOOL)reloadParentGroups:(nullable NSArray<BDSKParentGroup *> *)parentGroup withSelection:(NSArray<__kindof BDSKGroup *> *)selectedGroups;

- (nullable BDSKGroupCellView *)viewForGroup:(BDSKGroup *)group;
- (void)updateCountBubbleForGroup:(BDSKGroup *)group inView:(nullable BDSKGroupCellView *)view;
- (void)removeSpinnerFromView:(BDSKGroupCellView *)view;
- (BOOL)isGroupHighlighted:(BDSKGroup *)group forSelection:(NSArray<BibItem *> *)selPubs;
- (void)updateGroupHighlights;

- (IBAction)sortGroupsByGroup:(nullable id)sender;
- (IBAction)sortGroupsByCount:(nullable id)sender;

- (IBAction)addSmartGroupAction:(nullable id)sender;
- (IBAction)addStaticGroupAction:(nullable id)sender;
- (IBAction)addURLGroupAction:(nullable id)sender;
- (IBAction)addScriptGroupAction:(nullable id)sender;
- (IBAction)addWebGroupAction:(nullable id)sender;
- (IBAction)addSearchGroupAction:(nullable id)sender;
- (IBAction)newSearchGroupFromBookmark:(nullable id)sender;
- (IBAction)addSearchBookmark:(nullable id)sender;
- (void)removeGroups:(NSArray<BDSKGroup *> *)theGroups;
- (IBAction)removeSelectedGroups:(nullable id)sender;
- (void)editGroup:(BDSKGroup *)group;
- (IBAction)editGroupDoubleClickAction:(nullable id)sender;
- (IBAction)editGroupAction:(nullable id)sender;
- (IBAction)renameGroupAction:(nullable id)sender;
- (IBAction)copyGroupURLAction:(nullable id)sender;
- (IBAction)selectLibraryGroup:(nullable id)sender;
- (IBAction)changeIntersectGroupsAction:(nullable id)sender;
- (IBAction)editNewStaticGroupWithSelection:(nullable id)sender;
- (IBAction)editNewCategoryGroupWithSelection:(id)sender;

- (IBAction)mergeInExternalGroup:(nullable id)sender;
- (IBAction)mergeInExternalPublications:(nullable id)sender;
- (NSArray<BibItem *> *)mergeInPublications:(NSArray<BibItem *> *)items;
- (IBAction)refreshAllExternalGroups:(nullable id)sender;
- (IBAction)refreshSelectedGroups:(nullable id)sender;
- (IBAction)openBookmark:(nullable id)sender;
- (IBAction)addBookmark:(nullable id)sender;

- (IBAction)changeGroupName:(nullable id)sender;

@property (nonatomic, readonly) NSArray<NSSortDescriptor *> *groupSortDescriptors;

- (void)sortGroupsByKey:(nullable NSString *)key;
- (BOOL)resortParentGroup:(BDSKParentGroup *)parentGroup;
- (BOOL)resortParentGroupForCount:(BDSKParentGroup *)parentGroup;

- (IBAction)importItem:(nullable id)sender;

- (void)setImportedOfDuplicatePublications:(NSArray<BibItem *> *)pubs;
- (void)setImported:(BOOL)flag forDuplicatesOfPublications:(NSArray<BibItem *> *)pubs;

- (BOOL)openURL:(NSURL *)url;

@end

NS_ASSUME_NONNULL_END
