//
//  BibDocument_Actions.h
//  Bibdesk
//
//  Created by Christiaan Hofman on 10/14/06.
/*
 This software is Copyright (c) 2006
 Christiaan Hofman. All rights reserved.

 Redistribution and use in source and binary forms, with or without
 modification, are permitted provided that the following conditions
 are met:

 - Redistributions of source code must retain the above copyright
   notice, this list of conditions and the following disclaimer.

 - Redistributions in binary form must reproduce the above copyright
    notice, this list of conditions and the following disclaimer in
    the documentation and/or other materials provided with the
    distribution.

 - Neither the name of Christiaan Hofman nor the names of any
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

NS_ASSUME_NONNULL_BEGIN

@interface BibDocument (Actions)

#pragma mark Publication Actions

- (void)addNewPubAndEdit:(BibItem *)item;
- (void)createNewPubUsingCrossrefForItem:(BibItem *)item;
- (IBAction)createNewPubUsingCrossrefAction:(nullable id)sender;

/*!
@method newPub:
    @abstract creates a new publication (BibItem)
 @discussion This is the action method for the 'new' button. It calls [self createNewBlankPubAndEdit:YES] 
    @param sender The sending object (not used, we assume it's the 'new' button.)
*/
- (IBAction)newPub:(nullable id)sender; // new pub button pressed.

- (void)deletePublications:(NSArray<BibItem *> *)pubs;

- (IBAction)deleteSelectedPubs:(nullable id)sender;

- (void)removePublicationsFromSelectedGroups:(NSArray<BibItem *> *)pubs;

- (IBAction)removeSelectedPubs:(nullable id)sender;

/*!
    @method copyAsAction:
    @abstract copy items in a particular format, depending on the tag of the sender
    @discussion puts the format for the currently selected publications onto the general pasteboard.
    @param sender The sender.
*/
- (IBAction)copyAsAction:(nullable id)sender;

/*!
    @method editPubCmd
    @abstract an action to edit a publication has happened. 
    @discussion -
    @param sender Not Used!
*/
- (IBAction)editPubCmd:(nullable id)sender;

- (nullable BDSKEditor *)editorForPublication:(BibItem *)pub;

- (nullable BDSKEditor *)editPub:(BibItem *)pub;

- (void)editPublications:(NSArray <BibItem *>*)pubs;

/*!
    @method editAction:
    @abstract General edit action. Edits the selected publications or the selected smart group, depending on the selected tableView. 
    @discussion - 
    @param sender The sender. Not used.
*/
- (void)editAction:(nullable id)sender;

- (void)editRepresentedPub:(nullable id)sender;

/*!
    @method editPubOrOpenURLAction:
    @abstract 
    @discussion This is the tableview's doubleaction and the action of the edit pub button. It calls editPub with the tableview's selected publication.
    @param sender The sender. Not used.
*/
- (void)editPubOrOpenURLAction:(nullable id)sender;

- (IBAction)pasteAndMerge:(nullable id)sender;

/*!
    @method showPerson:
    @abstract Opens the personcontroller window
    @discussion Creates a personcontroller if one doesn't exist, and tells it to show itself. 
    @param person The BibAuthor that should be displayed.
*/
- (void)showPerson:(BibAuthor *)person;

- (IBAction)share:(nullable id)sender;
- (IBAction)emailPubCmd:(nullable id)sender;
- (IBAction)sendToLyX:(nullable id)sender;
- (IBAction)postItemToWeblog:(nullable id)sender;

- (void)printPublications:(NSArray<BibItem *> *)pubs;
- (IBAction)printSelection:(nullable id)sender;

- (void)changeColorLabel:(nullable id)sender;

- (IBAction)changeFlag:(nullable id)sender;

- (IBAction)openParentItem:(nullable id)sender;

#pragma mark URL actions

- (IBAction)trashLinkedFile:(nullable id)sender;
- (IBAction)chooseLinkedFile:(nullable id)sender;
- (IBAction)chooseLinkedURL:(nullable id)sender;

#pragma mark | Linked File and URL actions

- (IBAction)openLinkedFile:(nullable id)sender;

- (IBAction)revealLinkedFile:(nullable id)sender;

- (IBAction)openLinkedURL:(nullable id)sender;

- (IBAction)showNotesForLinkedFile:(nullable id)sender;

- (IBAction)copyNotesForLinkedFile:(nullable id)sender;

- (IBAction)previewAction:(nullable id)sender;

- (IBAction)migrateFiles:(nullable id)sender;

- (IBAction)downloadRemoteURL:(nullable id)sender;

#pragma mark View Actions

/*!
    @method selectAllPublications:
    @abstract Selects all publications
    @discussion - 
    @param sender The sender. Not used.
*/
- (IBAction)selectAllPublications:(nullable id)sender;

/*!
    @method deselectAllPublications:
    @abstract Deselects all publications
    @discussion - 
    @param sender The sender. Not used.
*/
- (IBAction)deselectAllPublications:(nullable id)sender;

- (IBAction)toggleGroups:(nullable id)sender;
- (IBAction)toggleSideBar:(nullable id)sender;

- (IBAction)toggleStatusBar:(nullable id)sender;

- (IBAction)changeMainTableFont:(nullable id)sender;
- (IBAction)changeGroupTableFont:(nullable id)sender;

- (IBAction)changePreviewDisplay:(nullable id)sender;
- (IBAction)changeSidePreviewDisplay:(nullable id)sender;

#pragma mark Showing related info windows

- (IBAction)toggleShowingCustomCitations:(nullable id)sender;

- (IBAction)showDocumentInfoWindow:(nullable id)sender;

- (IBAction)showMacrosWindow:(nullable id)sender;

#pragma mark Sharing Actions

- (IBAction)refreshSharing:(nullable id)sender;
- (IBAction)refreshSharedBrowsing:(nullable id)sender;

#pragma mark Text import sheet support

- (IBAction)importFromPasteboardAction:(nullable id)sender;
- (IBAction)importFromFileAction:(nullable id)sender;
- (IBAction)importFromWebAction:(nullable id)sender;

#pragma mark AutoFile stuff

- (IBAction)consolidateLinkedFiles:(nullable id)sender;

#pragma mark Cite Keys and Crossref support

- (void)generateCiteKeysForPublications:(NSArray<BibItem *> *)pubs;
- (IBAction)generateCiteKey:(nullable id)sender;

- (IBAction)sortForCrossrefs:(nullable id)sender;

- (void)performSortForCrossrefs;

- (void)selectCrossrefParentForItem:(BibItem *)item;
- (IBAction)selectCrossrefParentAction:(nullable id)sender;

- (IBAction)selectCrossrefs:(nullable id)sender;

- (IBAction)duplicateTitleToBooktitle:(nullable id)sender;

#pragma mark Duplicate and Incomplete searching

- (IBAction)selectPossibleDuplicates:(nullable id)sender;
- (IBAction)selectDuplicates:(nullable id)sender;
- (IBAction)selectIncompletePublications:(nullable id)sender;
- (IBAction)selectPublicationsFromAuxFile:(nullable id)sender;

@end

NS_ASSUME_NONNULL_END
