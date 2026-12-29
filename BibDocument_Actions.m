//
//  BibDocument_Actions.m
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

#import "BibDocument_Actions.h"
#import "BibDocument_DataSource.h"
#import "BibDocument_UI.h"
#import "BibDocument_Groups.h"
#import "BibDocument_Search.h"
#import "BDSKDocumentPreviewController.h"
#import "BDSKStringConstants.h"
#import "BibItem.h"
#import "BibAuthor.h"
#import "BDSKGroup.h"
#import "BDSKCategoryGroup.h"
#import "BDSKStaticGroup.h"
#import "BDSKPublicationsArray.h"
#import "BDSKGroupsArray.h"

#import "BDSKEditor.h"
#import "BDSKPersonController.h"
#import "BDSKDocumentInfoWindowController.h"
#import "BDSKMacroWindowController.h"
#import "BDSKNotesWindowController.h"

#import "NSString_BDSKExtensions.h"
#import "NSURL_BDSKExtensions.h"
#import "NSArray_BDSKExtensions.h"
#import "NSWorkspace_BDSKExtensions.h"
#import "NSFileManager_BDSKExtensions.h"
#import "NSTableView_BDSKExtensions.h"
#import "NSView_BDSKExtensions.h"
#import "NSWindowController_BDSKExtensions.h"
#import "NSEvent_BDSKExtensions.h"
#import "NSAttributedString_BDSKExtensions.h"
#import "NSPrintOperation_BDSKExtensions.h"
#import "NSError_BDSKExtensions.h"

#import "BDSKTypeManager.h"
#import "BDSKScriptHook.h"
#import "BDSKFiler.h"
#import "BDSKTextImportController.h"
#import "BDSKStatusBar.h"
#import "BDSKSharingServer.h"
#import "BDSKSharingBrowser.h"
#import "BDSKTemplate.h"
#import "BDSKTemplateObjectProxy.h"
#import "BDSKMainTableView.h"
#import "BDSKGroupOutlineView.h"
#import "BDSKStringParser.h"
#import "BDSKZoomablePDFView.h"
#import "BDSKCustomCiteDrawerController.h"
#import "BDSKOwnerProtocol.h"
#import "BDSKPreviewer.h"
#import "BDSKFileMigrationController.h"
#import <sys/stat.h>
#import <FileView/FileView.h>
#import "BDSKMacro.h"
#import "BDSKURLSheetController.h"
#import "BDSKLinkedFile.h"
#import "BDSKColorLabelWell.h"
#import "BDSKMergeController.h"
#import "BDSKFindController.h"
#import "NSPointerFunctions_BDSKExtensions.h"
#import "NSAnimationContext_BDSKExtensions.h"

#define BDSKLyXPipePathKey @"BDSKLyXPipePath"

@implementation BibDocument (Actions)

#pragma mark -
#pragma mark Publication actions

- (void)addNewPubAndEdit:(BibItem *)newBI{
    // add the publication; addToGroup:handleInherited: depends on the pub having a document
    [self addPublication:newBI];

	[[self undoManager] setActionName:NSLocalizedString(@"Add Publication", @"Undo action name")];
	
    BDSKFieldAction op, handleInherited = BDSKFieldActionAsk;
    NSMutableSet *changedFields = [NSMutableSet set];
    NSMutableSet *ignoredSingleValuedFields = [NSMutableSet set];
    NSString *groupField = nil;
	BOOL isSingleValued;
    
    for (BDSKGroup *group in [self selectedGroups]) {
		if ([group groupType] == BDSKCategoryGroupType){
            groupField = [(BDSKCategoryGroup *)group key];
            isSingleValued = [groupField isSingleValuedGroupField] || [groupField isEqualToString:BDSKPubTypeString];
            if (isSingleValued && [changedFields containsObject:groupField]) {
                [ignoredSingleValuedFields addObject:groupField];
                continue;
            }
            // we don't overwrite inherited single valued fields, they already have the field set through inheritance
			op = [newBI addToGroup:(BDSKCategoryGroup *)group handleInherited:isSingleValued ? BDSKFieldActionIgnore : handleInherited];
            if (op == BDSKFieldActionAsk) {
                NSAlert *alert = [[NSAlert alloc] init];
                [alert setMessageText:NSLocalizedString(@"Inherited Value", @"Message in alert dialog when trying to edit inherited value")];
                [alert setInformativeText:NSLocalizedString(@"The new item has a group value that was inherited from an item linked to by the Crossref field. This operation would break the inheritance for this value. What do you want me to do with inherited values?", @"Informative text in alert dialog")];
                [[alert addButtonWithTitle:NSLocalizedString(@"Don't Change", @"Button title")] setTag:BDSKFieldActionIgnore];
                [[alert addButtonWithTitle:NSLocalizedString(@"Append", @"Button title")] setTag:BDSKFieldActionAppend];
                // "Set" would end up choosing an arbitrary one
                handleInherited = [alert runModal];
                if (handleInherited != BDSKFieldActionIgnore) {
                    [newBI addToGroup:(BDSKCategoryGroup *)group handleInherited:handleInherited];
                    [changedFields addObject:groupField];
                }
            } else if (op == BDSKFieldActionSet || op == BDSKFieldActionAppend) {
                [changedFields addObject:groupField];
            } else if (isSingleValued && op == BDSKFieldActionIgnore) {
                [ignoredSingleValuedFields addObject:groupField];
            }
        } else if ([group groupType] == BDSKStaticGroupType) {
            [(BDSKStaticGroup *)group addPublication:newBI];
        }
    }
	
	if ([ignoredSingleValuedFields count] > 0) {
        NSString *quotedFields = [[[ignoredSingleValuedFields allObjects] valueForKey:@"quotedStringIfNotEmpty"] componentsJoinedByString:@", "];
        NSAlert *alert = [[NSAlert alloc] init];
        [alert setMessageText:NSLocalizedString(@"Cannot Add to All Groups", @"Message in alert dialog when trying to add to multiple single-valued field groups")];
        [alert setInformativeText:[NSString stringWithFormat:NSLocalizedString(@"The new item can only be added to one of the selected %@ groups", @"Informative text in alert dialog"), quotedFields]];
        [alert beginSheetModalForWindow:documentWindow completionHandler:NULL];
    }
    
    [self selectPublication:newBI];
    [self editPub:newBI];
}

- (void)createNewPubUsingCrossrefForItem:(BibItem *)item{
    BibItem *newBI = [[BibItem alloc] init];
	NSString *parentType = [item pubType];
    
	[newBI setField:BDSKCrossrefString toValue:[item citeKey]];
	if ([parentType isEqualToString:BDSKProceedingsString]) {
		[newBI setPubType:BDSKInproceedingsString];
	} else if ([parentType isEqualToString:BDSKBookString] || 
			   [parentType isEqualToString:BDSKBookletString] || 
			   [parentType isEqualToString:BDSKTechreportString] || 
			   [parentType isEqualToString:BDSKManualString]) {
		if (![[[NSUserDefaults standardUserDefaults] stringForKey:BDSKPubTypeStringKey] isEqualToString:BDSKInbookString]) 
			[newBI setPubType:BDSKIncollectionString];
	}
    [self addNewPubAndEdit:newBI];
}

- (IBAction)createNewPubUsingCrossrefAction:(id)sender{
    BibItem *selectedBI = [[self clickedOrSelectedPublications] lastObject];
    [self createNewPubUsingCrossrefForItem:selectedBI];
}

- (IBAction)newPub:(id)sender{
    if ([NSEvent standardModifierFlags] & NSEventModifierFlagOption) {
        [self createNewPubUsingCrossrefAction:sender];
    } else {
        BibItem *newBI = [[BibItem alloc] init];
        [self addNewPubAndEdit:newBI];
    }
}

- (void)doRemovePublicationsFromSelectedGroups:(NSArray *)pubs {
    NSMutableArray *staticGroups = [NSMutableArray array];
    NSMutableArray *categoryGroups = [NSMutableArray array];
    for (id group in [self selectedGroups]) {
        if ([group groupType] == BDSKStaticGroupType)
            [staticGroups addObject:group];
        else if ([group groupType] == BDSKCategoryGroupType && [group allowsRemoval])
            [categoryGroups addObject:group];
    }
    if ([staticGroups count]) {
        [staticGroups makeObjectsPerformSelector:@selector(removePublicationsInArray:) withObject:pubs];
        [[self undoManager] setActionName:NSLocalizedString(@"Remove From Group", @"Undo action name")];
    }
    if ([categoryGroups count]) {
        [self removePublications:pubs fromGroups:categoryGroups];
    }
}

// this method is called for the main table; it's a wrapper for delete or remove from group
- (void)removePublicationsFromSelectedGroups:(NSArray *)pubs{
	NSArray *selectedGroups = [self selectedGroups];
	
	if ([self hasGroupTypeSelected:BDSKLibraryGroupType]) {
		[self deletePublications:pubs];
	} else {
		BOOL canRemove = NO;
        if ([self hasGroupTypeSelected:BDSKStaticGroupType])
            canRemove = YES;
        else if (NSNotFound != [selectedGroups indexOfObjectPassingTest:^BOOL(id obj, NSUInteger idx, BOOL *stop){ return [obj groupType] == BDSKCategoryGroupType && [obj allowsRemoval]; }])
            canRemove = YES;
		if (canRemove == NO) {
			NSBeep();
		}
        // the items may not belong to the groups that you're trying to remove them from, but we'll warn as if they were
        else if ([[NSUserDefaults standardUserDefaults] boolForKey:BDSKWarnOnRemovalFromGroupKey]) {
            NSString *groupName = ([selectedGroups count] > 1 ? NSLocalizedString(@"multiple groups", @"multiple groups") : [NSString stringWithFormat:NSLocalizedString(@"group \"%@\"", @"group \"Name\""), [[selectedGroups firstObject] displayName]]);
            NSAlert *alert = [[NSAlert alloc] init];
            [alert setMessageText:NSLocalizedString(@"Warning", @"Message in alert dialog")];
            [alert setInformativeText:[NSString stringWithFormat:NSLocalizedString(@"You are about to remove %ld %@ from %@.  Do you want to proceed?", @"Informative text in alert dialog: You are about to remove [number] item(s) from [group \"Name\"]."), (long)[self numberOfSelectedPubs], ([self numberOfSelectedPubs] > 1 ? NSLocalizedString(@"items", @"") : NSLocalizedString(@"item", @"")), groupName]];
            [alert addButtonWithTitle:NSLocalizedString(@"Yes", @"Button title")];
            [alert addButtonWithTitle:NSLocalizedString(@"No", @"Button title")];
            [alert setShowsSuppressionButton:YES];
            // use didDismissSelector because the action may pop up its own sheet
            [alert beginSheetModalForWindow:documentWindow completionHandler:^(NSModalResponse returnCode){
                if ([[alert suppressionButton]state] == NSControlStateValueOn)
                    [[NSUserDefaults standardUserDefaults] setBool:NO forKey:BDSKWarnOnRemovalFromGroupKey];
                if (returnCode == NSAlertFirstButtonReturn)
                    [self doRemovePublicationsFromSelectedGroups:pubs];
            }];
        } else {
            [self doRemovePublicationsFromSelectedGroups:pubs];
        }
	}
}

- (IBAction)removeSelectedPubs:(id)sender{
	[self removePublicationsFromSelectedGroups:[self clickedOrSelectedPublications]];
}

- (void)doDeletePublications:(NSArray *)pubs {
    [self runScriptHookWithName:BDSKScriptHookNameWillDeletePublications forPublications:pubs completionHandler:^(BOOL cancelled){
        
        if (cancelled) {
            NSBeep();
            return;
        }
        
        // deletion changes the scroll position
        NSTableView *tv = [self displaysControlView:BDSKControlViewFileSearch] ? [fileSearchController tableView] : tableView;
        NSInteger numPubs = [pubs count];
        
        // This is preserved as an ivar; since removePublications: triggers an async search as a UI update, restoring the selection/scroll position here will no longer work if a search is active.  Storing a row is safe since sort order should be stable.
        rowToSelectAfterDelete = [[tv selectedRowIndexes] lastIndex];
        scrollLocationAfterDelete = [tv scrollPositionAsPercentage];
        [self removePublications:pubs];
        
        if([NSString isEmptyString:[self searchString]]) {
            if(rowToSelectAfterDelete >= [tv numberOfRows])
                rowToSelectAfterDelete = [tv numberOfRows] - 1;
            if(rowToSelectAfterDelete != -1)
                [tv selectRowIndexes:[NSIndexSet indexSetWithIndex:rowToSelectAfterDelete] byExtendingSelection:NO];
            rowToSelectAfterDelete = -1;
            [tv setScrollPositionAsPercentage:scrollLocationAfterDelete];
            scrollLocationAfterDelete = NSZeroPoint;
        }
        
        NSString * pubSingularPlural;
        if (numPubs == 1) {
            pubSingularPlural = NSLocalizedString(@"publication", @"publication, in status message");
        } else {
            pubSingularPlural = NSLocalizedString(@"publications", @"publications, in status message");
        }
        
        [[self undoManager] setActionName:[NSString stringWithFormat:NSLocalizedString(@"Delete %@", @"Undo action name: Delete Publication(s)"),pubSingularPlural]];
    }];
}

- (void)deletePublications:(NSArray *)pubs {
	NSInteger numPubs = [pubs count];
    if (numPubs == 0 || [self hasGroupTypeSelected:BDSKExternalGroupType]) {
        return;
    }
	
	if ([[NSUserDefaults standardUserDefaults] boolForKey:BDSKWarnOnDeleteKey]) {
        NSString *info;
        if (numPubs > 1)
            info = [NSString stringWithFormat:NSLocalizedString(@"You are about to delete %ld publications. Do you want to proceed?", @"Informative text in alert dialog"), (long)numPubs];
        else
            info = NSLocalizedString(@"You are about to delete a publication. Do you want to proceed?", @"Informative text in alert dialog");
        NSAlert *alert = [[NSAlert alloc] init];
        [alert setMessageText:NSLocalizedString(@"Warning", @"Message in alert dialog")];
        [alert setInformativeText:info];
        [alert addButtonWithTitle:NSLocalizedString(@"OK", @"Button title")];
        [alert addButtonWithTitle:NSLocalizedString(@"Cancel", @"Button title")];
		[alert setShowsSuppressionButton:YES];
        // use didDismissSelector because the action may pop up its own sheet
        [alert beginSheetModalForWindow:documentWindow completionHandler:^(NSModalResponse returnCode){
            if ([[alert suppressionButton] state] == NSControlStateValueOn)
                [[NSUserDefaults standardUserDefaults] setBool:NO forKey:BDSKWarnOnDeleteKey];
            if (returnCode == NSAlertFirstButtonReturn)
                [self doDeletePublications:pubs];
        }];
	} else {
        [self doDeletePublications:pubs];
    }
}

- (IBAction)deleteSelectedPubs:(id)sender{
    [self deletePublications:[self clickedOrSelectedPublications]];
}

// -delete:,  -alternateDelete:, -copy:, -cut:, -alternateCut:, -paste:, and -duplicate are defined in BDSKTableView and BDSKMainTableView using dataSource methods

- (IBAction)copyAsAction:(id)sender{
	BDSKDragCopyType copyType = [sender tag];
    NSPasteboard *pboard = [NSPasteboard generalPasteboard];
	[self writePublications:[self clickedOrSelectedPublications] forDragCopyType:copyType toPasteboard:pboard];
}

- (BDSKEditor *)editorForPublication:(BibItem *)pub{
    BDSKEditor *editor = nil;
	
	for (NSWindowController *wc in [self windowControllers]) {
		if([wc isKindOfClass:[BDSKEditor class]] && [[(BDSKEditor*)wc publication] isEqual:pub]){
			editor = (BDSKEditor*)wc;
			break;
		}
	}
    return editor;
}

- (nullable BDSKEditor *)editPub:(BibItem *)pub{
    BDSKEditor *editor = [self editorForPublication:pub];
    if(editor == nil){
        editor = [[BDSKEditor alloc] initWithPublication:pub];
        [self addWindowController:editor];
    }
    [editor showWindow:nil];
    return editor;
}

- (void)editPublications:(NSArray *)pubs{
    NSInteger n = [pubs count];
    if (n > 6) {
        // Do we really want a gazillion of editor windows?
        NSAlert *alert = [[NSAlert alloc] init];
        [alert setMessageText:NSLocalizedString(@"Edit publications", @"Message in alert dialog when trying to open a lot of publication editors")];
        [alert setInformativeText:[NSString stringWithFormat:NSLocalizedString(@"BibDesk is about to open %ld editor windows.  Is this really what you want?" , @"Informative text in alert dialog"), (long)n]];
        [alert addButtonWithTitle:NSLocalizedString(@"No", @"Button title")];
        [alert addButtonWithTitle:NSLocalizedString(@"Yes", @"Button title")];
        [alert beginSheetModalForWindow:documentWindow completionHandler:^(NSModalResponse returnCode){
            if (returnCode == NSAlertSecondButtonReturn) {
                for (BibItem *pub in pubs)
                    [self editPub:pub];
            }
        }];
    } else {
        for (BibItem *pub in pubs)
            [self editPub:pub];
    }
}

- (IBAction)editPubCmd:(id)sender{
    NSArray *pubs = [self clickedOrSelectedPublications];
    [self editPublications:pubs];
}

- (void)editAction:(id)sender {
	if ([documentWindow firstResponder] == groupOutlineView)
		[self editGroupAction:sender];
    else
		[self editPubCmd:sender];
}

- (void)editRepresentedPub:(id)sender {
    BibItem *pub = [sender representedObject];
    [self editPublications:@[pub]];
}

- (void)editPubOrOpenURLAction:(id)sender{
    NSInteger row = [tableView clickedRow];
    
    if (row == -1) {
        [self editPubCmd:sender];
        return;
    }
    
    BibItem *pub = [[self shownPublications] objectAtIndex:row];
    NSInteger column = [tableView clickedColumn];
    NSString *colID = column != -1 ? [[[tableView tableColumns] objectAtIndex:column] identifier] : nil;
    
    if([colID isLocalFileField]) {
        NSURL *fileURL = [pub localFileURLForField:colID];
        if (fileURL)
            [self openLinkedFiles:@[fileURL]];
    } else if([colID isRemoteURLField]) {
        NSURL *theURL = [pub remoteURLForField:colID];
        if (theURL)
            [self openLinkedFiles:@[theURL]];
    } else if([colID isEqualToString:BDSKLocalFileString]) {
        NSArray *fileURLs = [[pub localFiles] valueForKey:@"URL"];
        if ([fileURLs count])
            [self openLinkedFiles:fileURLs];
    } else if([colID isEqualToString:BDSKRemoteURLString]) {
        NSArray *theURLs = [[pub remoteURLs] valueForKey:@"URL"];
        if ([theURLs count])
            [self openLinkedURLs:theURLs];
    } else if([colID isEqualToString:BDSKColorString] || [colID isEqualToString:BDSKColorLabelString]) {
        NSColor *color = [pub color];
        if (color) {
            [BDSKColorLabelWell setUpdatingColorPanel:YES];
            [[NSColorPanel sharedColorPanel] setColor:color];
            [BDSKColorLabelWell setUpdatingColorPanel:NO];
        }
        [[NSColorPanel sharedColorPanel] makeKeyAndOrderFront:nil];
    } else if([colID isCitationField]) {
        NSArray *linkedPubs = [pub citationValueOfField:colID];
        if ([linkedPubs count])
            [self editPublications:linkedPubs];
        else
            [self editPubCmd:sender];
    } else if ([self hasGroupTypeSelected:BDSKExternalGroupType]) {
        if ([pub isImported]) {
            BibItem *existingPub = nil;
            for (BibItem *candidate in publications) {
                if ([candidate isEquivalent:pub]) {
                    existingPub = candidate;
                    break;
                }
            }
            if (existingPub)
                [self editPublications:@[existingPub]];
            else
                [self editPubCmd:sender];
        } else {
            BibItem *importedPub = [pub copyWithMacroResolver:[self macroResolver]];
            if ([importedPub hasEmptyOrDefaultCiteKey] == NO && [publications itemForCiteKey:[importedPub citeKey]] != nil)
                [importedPub setCiteKey:[BibItem defaultCiteKey]];
            BibItem *parent = [pub crossrefParent];
            if ([parent isImported])
                parent = nil;
            else
                parent = [parent copyWithMacroResolver:[self macroResolver]];
            NSArray *newPubs = [NSArray arrayWithObjects:importedPub, parent, nil];
            [self importPublications:newPubs options:BDSKImportAggregate | BDSKImportNoEdit];
            [[self undoManager] setActionName:NSLocalizedString(@"Import Publication", @"Undo action name")];
            [self editPublications:@[importedPub]];
        }
    } else {
        [self editPubCmd:sender];
    }
}

- (IBAction)pasteAndMerge:(id)sender {
    
    BibItem *pub = [self singleSelectedPublication];
    
    if (pub == nil || [self displaysFileSearch] == NSControlStateValueMixed) {
        NSBeep();
        return;
    }
    
    BibItem *mergePub = [BibItem itemFromPasteboard:[NSPasteboard generalPasteboard] owner:self];
    
    if (mergePub == nil) {
        NSBeep();
        return;
    }
    
    [BDSKMergeController mergePublication:mergePub withPublication:pub fromDocument:self window:documentWindow completionHandler:NULL];
}

- (void)showPerson:(BibAuthor *)person{
    BDSKASSERT(person != nil && [person isKindOfClass:[BibAuthor class]]);
    BDSKPersonController *pc = nil;
	
	for (NSWindowController *wc in [self windowControllers]) {
		if([wc isKindOfClass:[BDSKPersonController class]] && [[(BDSKPersonController *)wc person] isEquivalent:person] && [(BDSKPersonController *)wc personOwner] == [[person publication] owner]){
			pc = (BDSKPersonController *)wc;
			break;
		}
	}
    
    if(pc == nil){
        pc = [[BDSKPersonController alloc] initWithPerson:person];
        [self addWindowController:pc];
    }
    [pc showWindow:nil];
}

- (IBAction)share:(id)sender{
    NSArray *pubs = [self clickedOrSelectedPublications];
    NSMutableArray *items = [pubs mutableCopy];
    
    NSURL *url = nil;
    NSMutableString *body = [NSMutableString string];
    NSMutableArray *files = [NSMutableArray array];
    
    NSString *templateName = [[NSUserDefaults standardUserDefaults] stringForKey:BDSKEmailTemplateKey];
    BDSKTemplate *template = nil;
    
    if ([NSString isEmptyString:templateName] == NO)
        template = [BDSKTemplate templateForStyle:templateName];
    
    for (BDSKLinkedFile *file in [pubs valueForKeyPath:@"@unionOfArrays.localFiles"]) {
        if ((url = [file URL]))
            [files addObject:url];
    }
    
    if (template != nil) {
        if (([template templateFormat] & BDSKTemplateFormatRichText))
            [body setString:[[BDSKTemplateObjectProxy attributedStringByParsingTemplate:template withObject:self publications:items documentAttributes:NULL] string]];
        else
            [body setString:[BDSKTemplateObjectProxy stringByParsingTemplate:template withObject:self publications:items]];
    } else {
        NSArray *usedMacros = [pubs valueForKeyPath:@"@distinctUnionOfArrays.usedMacros"];
        if ([usedMacros count]) {
            for (BDSKMacro *macro in usedMacros) {
                if ([macro value])
                    [body appendFormat:@"@string{%@ = %@}\n", [macro name], [macro bibTeXString]];
            }
            [body appendString:@"\n\n"];
        }
        for (BibItem *pub in items) {
            // use the detexified version without internal fields, since TeXification introduces things that
            // AppleScript can't deal with (emailTo:... may end up using AS)
            [body appendString:[pub bibTeXStringWithOptions:BDSKBibTeXOptionDropInternal]];
            [body appendString:@"\n\n"];
        }
    }
    
    // escapes ampersands, backslashes, and double quotes
    [body backslashEscapeCharactersInSet:[NSCharacterSet characterSetWithCharactersInString:@"&\""]];
    [body backslashEscapeCharactersInSet:[NSCharacterSet characterSetWithCharactersInString:@"\\"]];
    
    NSSharingService *service = [sender representedObject];
    items = [NSMutableArray arrayWithArray:files];
    [items insertObject:body atIndex:0];
    [service setSubject:@"BibDesk references"];
    [service performWithItems:items];
}

- (IBAction)emailPubCmd:(id)sender{
    NSArray *pubs = [self clickedOrSelectedPublications];
    NSMutableArray *items = [pubs mutableCopy];
    
    NSString *path = nil;
    NSMutableString *body = [NSMutableString string];
    NSMutableArray *files = [NSMutableArray array];
    
    NSString *templateName = [[NSUserDefaults standardUserDefaults] stringForKey:BDSKEmailTemplateKey];
    BDSKTemplate *template = nil;
    
    if ([NSString isEmptyString:templateName] == NO)
        template = [BDSKTemplate templateForStyle:templateName];
    
    for (BDSKLinkedFile *file in [pubs valueForKeyPath:@"@unionOfArrays.localFiles"]) {
        if ((path = [[file URL] path]))
            [files addObject:path];
    }
    
    if (template != nil) {
        if ([template templateFormat] & BDSKTemplateFormatRichText)
            [body setString:[[BDSKTemplateObjectProxy attributedStringByParsingTemplate:template withObject:self publications:items documentAttributes:NULL] string]];
        else
            [body setString:[BDSKTemplateObjectProxy stringByParsingTemplate:template withObject:self publications:items]];
    } else {
        NSArray *usedMacros = [pubs valueForKeyPath:@"@distinctUnionOfArrays.usedMacros"];
        if ([usedMacros count]) {
            for (BDSKMacro *macro in usedMacros) {
                if ([macro value])
                    [body appendFormat:@"@string{%@ = %@}\n", [macro name], [macro bibTeXString]];
            }
            [body appendString:@"\n\n"];
        }
        for (BibItem *pub in items) {
            // use the detexified version without internal fields, since TeXification introduces things that 
            // AppleScript can't deal with (emailTo:... may end up using AS)
            [body appendString:[pub bibTeXStringWithOptions:BDSKBibTeXOptionDropInternal]];
            [body appendString:@"\n\n"];
        }
    }
    
    // escapes ampersands, backslashes, and double quotes
    [body backslashEscapeCharactersInSet:[NSCharacterSet characterSetWithCharactersInString:@"&\""]];
    [body backslashEscapeCharactersInSet:[NSCharacterSet characterSetWithCharactersInString:@"\\"]];

    [[NSWorkspace sharedWorkspace] emailTo:nil subject:@"BibDesk references" body:body attachments:files];
}

- (IBAction)sendToLyX:(id)sender {
    if ([self numberOfClickedOrSelectedPubs] == 0)
        return;
    
    NSString *lyxPipePath = [[NSUserDefaults standardUserDefaults] stringForKey:BDSKLyXPipePathKey];
    NSFileManager *fm = [NSFileManager defaultManager];
    NSInteger fd = 0;
    
    if (lyxPipePath && [[lyxPipePath pathExtension] length] == 0)
        lyxPipePath = [lyxPipePath stringByAppendingPathExtension:@"in"];
    if (lyxPipePath == nil || [fm fileExistsAtPath:lyxPipePath] == NO)
        lyxPipePath = [[fm latestLyXPipeURL] path];
    
    if (lyxPipePath == nil) {
        NSAlert *alert = [[NSAlert alloc] init];
        [alert setMessageText:NSLocalizedString(@"Unable to Find LyX Pipe", @"Message in alert dialog when LyX pipe cannot be found")];
        [alert setInformativeText:NSLocalizedString(@"BibDesk was unable to find the LyX pipe." , @"Informative text in alert dialog")];
        [alert beginSheetModalForWindow:documentWindow completionHandler:NULL];
        
    }
    // open non-blocking, so we don't hang if the pipe goes away
    else if (-1 != (fd = open([lyxPipePath fileSystemRepresentation], O_WRONLY | O_NONBLOCK))) {
        
        // check to see if the file is a named pipe; if not, show an error and close the file
        struct stat sb;
        if (fstat(fd, &sb) != 0 || (sb.st_mode & S_IFMT) != S_IFIFO) {
            NSAlert *alert = [[NSAlert alloc] init];
            [alert setMessageText:NSLocalizedString(@"Invalid LyX Pipe", @"Alert dialog title")];
            [alert setInformativeText:[NSString stringWithFormat:NSLocalizedString(@"The file at \"%@\" does not look like a LyX pipe.  You should quit LyX and possibly remove the file manually if this error persists.", @"Alert dialog text, single string format specifier"), lyxPipePath]];
            [alert beginSheetModalForWindow:[self windowForSheet] completionHandler:NULL];
        }
        else {
            NSArray *citeKeys = [[self clickedOrSelectedPublications] valueForKey:@"citeKey"];
            NSMutableString *cites = [NSMutableString stringWithString:@"LYXCMD:BibDesk:citation-insert:"];
            [cites appendString:[citeKeys componentsJoinedByString:@","]];
            // pipe uses line buffering, so append a newline
            [cites appendString:@"\n"];
            
            // presumably the LyX document uses the same encoding as the .bib file, but citekeys should be 7 bit ASCII anyway
            NSData *data = [cites dataUsingEncoding:[self documentStringEncoding]];
            
            sig_t sig = signal(SIGPIPE, SIG_IGN);
            ssize_t len = write(fd, [data bytes], (ssize_t)[data length]);
            if (len != (ssize_t)[data length])
                NSLog(@"Failed to write all data to LyX pipe \"%@\" (%zd of %zd bytes written)", lyxPipePath, len, (ssize_t)[data length]);
            signal(SIGPIPE, sig);
            
            // Now read the reply message from the server's output pipe; no stat() check on this, since it's not critical.
            lyxPipePath = [[lyxPipePath stringByDeletingPathExtension] stringByAppendingPathExtension:@"out"];
            NSInteger reader = open([lyxPipePath fileSystemRepresentation], O_RDONLY | O_NONBLOCK);
            
            if (-1 != reader) {
                
                NSMutableData *replyData = [NSMutableData data];
                char buf[1024];
                ssize_t readLength;
                sig = signal(SIGPIPE, SIG_IGN);
                
                // We passed O_NONBLOCK to open(), so block on the runloop with a short timeout in order to simulate a blocking read() on the pipe with a timeout.  Read() will only take this long in case of an error, in which case we'll probably get nothing out of the pipe anyway.
                NSTimeInterval stopTime = [NSDate timeIntervalSinceReferenceDate] + 1.0;
                
                do {
                    readLength = read(reader, buf, sizeof(buf));
                    if (readLength > 0) [replyData appendBytes:buf length:readLength];
                    [[NSRunLoop currentRunLoop] runMode:NSDefaultRunLoopMode beforeDate:[NSDate dateWithTimeIntervalSinceNow:0.1]];
                } while (readLength > 0 || (readLength == -1 && EAGAIN == errno && [NSDate timeIntervalSinceReferenceDate] <= stopTime));
                signal(SIGPIPE, sig);
                
                if ([replyData length]) {
                    
                    // documented to return ASCII, so UTF-8 is okay (includes a trailing newline)
                    NSString *reply = [[NSString alloc] initWithData:replyData encoding:NSUTF8StringEncoding];
                    reply = [reply stringByTrimmingCharactersInSet:[NSCharacterSet newlineCharacterSet]];
                    
                    // reply uses ERROR or INFO and whatever name and command we passed in
                    if ([reply hasPrefix:@"ERROR:BibDesk:citation-insert:"]) {
                        reply = [reply stringByRemovingPrefix:@"ERROR:BibDesk:citation-insert:"];
                        NSAlert *alert = [[NSAlert alloc] init];
                        [alert setMessageText:NSLocalizedString(@"LyX Error", @"Alert dialog title")];
                        [alert setInformativeText:[NSString stringWithFormat:NSLocalizedString(@"LyX replied with the following error message:  \"%@\"", @"Alert dialog text, single string format specifier"), reply]];
                        [alert beginSheetModalForWindow:[self windowForSheet] completionHandler:NULL];
                    }
                }
                
                close(reader);
                
            } else {
                NSLog(@"Failed to open() LyX pipe \"%@\" for reading (%s)", lyxPipePath, strerror(errno));
            }            
        }
        
        close(fd);
        
    } else if (-1 == fd) {
        // local copy of errno since Foundation calls can overwrite it...
        int err = errno;
        // not clear why this happens, but a user reported it and the fix was removing the fifo manually in Terminal
        NSAlert *alert = [[NSAlert alloc] init];
        [alert setMessageText:NSLocalizedString(@"Invalid LyX Pipe", @"Alert dialog title")];
        [alert setInformativeText:[NSString stringWithFormat:NSLocalizedString(@"Unable to open the LyX pipe at \"%@\" for writing.  You should quit LyX and possibly remove the pipe manually if this error persists.  The underlying system error code was %d (%s).", @"Alert dialog text"), lyxPipePath, err, strerror(err)]];
        [alert beginSheetModalForWindow:[self windowForSheet] completionHandler:NULL];
    }
}

- (IBAction)postItemToWeblog:(id)sender{

	[NSException raise:BDSKUnimplementedException
				format:@"postItemToWeblog is unimplemented."];
	
	NSString *appPath = [[NSWorkspace sharedWorkspace] fullPathForApplication:@"Blapp"]; // pref
	NSLog(@"%@",appPath);
#if 0	
	AppleEvent *theAE;
	OSERR err = AECreateAppleEvent (NNWEditDataItemAppleEventClass,
									NNWEditDataItemAppleEventID,
									'MMcC', // Blapp
									kAutoGenerateReturnID,
									kAnyTransactionID,
									&theAE);


	
	
	OSErr AESend (
				  const AppleEvent * theAppleEvent,
				  AppleEvent * reply,
				  AESendMode sendMode,
				  AESendPriority sendPriority,
				  SInt32 timeOutInTicks,
				  AEIdleUPP idleProc,
				  AEFilterUPP filterProc
				  );
#endif
}

- (void)changeColor:(id)sender {
    if ([self hasGroupTypeSelected:BDSKExternalGroupType] == NO && [self displaysFileSearch] == NSControlStateValueOff && [[self selectedPublications] count] && [BDSKColorLabelWell isUpdatingColorPanel] == NO) {
        [BDSKColorLabelWell setUpdatingColorPanel:YES];
        [[self selectedPublications] setValue:[sender color] forKey:@"color"];
        [BDSKColorLabelWell setUpdatingColorPanel:NO];
        [[self undoManager] setActionName:NSLocalizedString(@"Change Color", @"Undo action name")];
    }
}

- (void)changeColorLabel:(id)sender {
    if ([self hasGroupTypeSelected:BDSKExternalGroupType] == NO && [self displaysFileSearch] == NSControlStateValueOff) {
        NSColor *color = [sender color];
        if (color == nil) {
            [self selectPublications:[self clickedOrSelectedPublications]];
        } else if ([[self clickedOrSelectedPublications] count] > 0 && [BDSKColorLabelWell isUpdatingColorPanel] == NO) {
            [BDSKColorLabelWell setUpdatingColorPanel:YES];
            [[self clickedOrSelectedPublications] setValue:[sender color] forKey:@"color"];
            [BDSKColorLabelWell setUpdatingColorPanel:NO];
            [[self undoManager] setActionName:NSLocalizedString(@"Change Color", @"Undo action name")];
        }
    }
}

- (void)printPublications:(NSArray *)pubs {
    NSString *string = [self bibTeXStringDroppingInternal:NO forPublications:pubs];
    NSAttributedString *attrString = [[NSAttributedString alloc] initWithString:string attributeName:NSFontAttributeName attributeValue:[NSFont userFontOfSize:0.0]];
    NSPrintOperation *printOp = [NSPrintOperation printOperationWithAttributedString:attrString printInfo:[self printInfo] settings:nil];
    [printOp runOperationModalForWindow:documentWindow delegate:nil didRunSelector:NULL contextInfo:NULL];
}

- (IBAction)printSelection:(id)sender {
    NSArray *pubs = [self numberOfSelectedPubs] == 0 ? groupedPublications : [self selectedPublications];
    [self printPublications:pubs];
}

- (IBAction)changeFlag:(id)sender {
    NSInteger row = [tableView rowForView:sender];
    NSInteger column = [tableView columnForView:sender];
    if (row == -1 || column == -1)
        return;

    BibItem *pub = [shownPublications objectAtIndex:row];
    NSString *tcID = [[[tableView tableColumns] objectAtIndex:column] identifier];
    if ([tcID isRatingField]) {
        NSInteger oldRating = [pub ratingValueOfField:tcID];
        NSInteger newRating = [sender integerValue];
        if (newRating != oldRating) {
            [pub setField:tcID toRatingValue:newRating];
            [[pub undoManager] setActionName:NSLocalizedString(@"Change Rating", @"Undo action name")];
            [self userChangedField:tcID ofPublication:pub from:[NSString stringWithFormat:@"%ld", (long)oldRating] to:[NSString stringWithFormat:@"%ld", (long)newRating]];
        }
    } else if ([tcID isBooleanField]) {
        BOOL oldStatus = [pub boolValueOfField:tcID];
        BOOL newStatus = [sender state] == NSControlStateValueOn;
        if (newStatus != oldStatus) {
            [pub setField:tcID toBoolValue:newStatus];
            [[pub undoManager] setActionName:NSLocalizedString(@"Change Check Box", @"Undo action name")];
            [self userChangedField:tcID ofPublication:pub from:[NSString stringWithBool:oldStatus] to:[NSString stringWithBool:newStatus]];
        }
    } else if ([tcID isTriStateField]) {
        NSControlStateValue oldStatus = [pub triStateValueOfField:tcID];
        NSControlStateValue newStatus = [sender state];
        if (newStatus != oldStatus) {
            [pub setField:tcID toTriStateValue:newStatus];
            [[pub undoManager] setActionName:NSLocalizedString(@"Change Check Box", @"Undo action name")];
            [self userChangedField:tcID ofPublication:pub from:[NSString stringWithTriStateValue:oldStatus] to:[NSString stringWithTriStateValue:newStatus]];
        }
    }
}

- (IBAction)openParentItem:(id)sender {
    NSInteger row = [tableView rowForView:sender];
    if (row == -1)
        return;
    BibItem *parent = [[shownPublications objectAtIndex:row] crossrefParent];
    if (parent)
        [self editPub:parent];
}

#pragma mark | Linked File actions

- (void)openLinkedFiles:(NSArray *)urls {
    if (urls == nil)
        urls = [self clickedOrSelectedFileURLs];
    // See bug #1344720; don't search if this is a known field (Title, Author, etc.).  This feature can be annoying because Preview.app zooms in on the search result in this case, in spite of your zoom settings (bug report filed with Apple).
    NSString *searchString = [self displaysControlView:BDSKControlViewFileSearch] ? [searchField stringValue] : @"";
    [[NSWorkspace sharedWorkspace] openURLs:urls withSearchString:searchString];
}

- (IBAction)openLinkedFile:(id)sender{
    NSArray *fileURLs = [sender representedObject];
    
    if (fileURLs == nil) {
        if ([[NSUserDefaults standardUserDefaults] boolForKey:BDSKUseLocalUrlAndUrlKey])
            fileURLs = [self clickedOrSelectedURLsForField:BDSKLocalUrlString];
        else
            fileURLs = [self clickedOrSelectedFileURLs];
    }
    
    NSInteger n = [fileURLs count];
    
    if (n > 6) {
        // Do we really want a gazillion of files open?
        NSAlert *alert = [[NSAlert alloc] init];
        [alert setMessageText:NSLocalizedString(@"Open Linked Files", @"Message in alert dialog when opening a lot of linked files")];
        [alert setInformativeText:[NSString stringWithFormat:NSLocalizedString(@"BibDesk is about to open %ld linked files. Do you want to proceed?" , @"Informative text in alert dialog"), (long)n]];
        [alert addButtonWithTitle:NSLocalizedString(@"No", @"Button title")];
        [alert addButtonWithTitle:NSLocalizedString(@"Open", @"Button title")];
        [alert beginSheetModalForWindow:documentWindow completionHandler:^(NSModalResponse returnCode){
            if (returnCode == NSAlertSecondButtonReturn)
                [self openLinkedFiles:fileURLs];
        }];
    } else {
        [self openLinkedFiles:fileURLs];
    }
}

- (void)revealLinkedFiles:(NSArray *)urls {
    if (urls == nil)
        urls = [self clickedOrSelectedFileURLs];
    if ([urls count])
        [[NSWorkspace sharedWorkspace] activateFileViewerSelectingURLs:urls];
}

- (IBAction)revealLinkedFile:(id)sender{
    NSArray *fileURLs = [sender representedObject];
    
    if (fileURLs == nil) {
        if ([[NSUserDefaults standardUserDefaults] boolForKey:BDSKUseLocalUrlAndUrlKey])
            fileURLs = [self clickedOrSelectedURLsForField:BDSKLocalUrlString];
        else
            fileURLs = [self clickedOrSelectedFileURLs];
    }
    
    NSInteger n = [fileURLs count];
    
    if (n > 6) {
        // Do we really want a gazillion of Finder windows?
        NSAlert *alert = [[NSAlert alloc] init];
        [alert setMessageText:NSLocalizedString(@"Reveal Linked Files", @"Message in alert dialog when trying to reveal a lot of linked files")];
        [alert setInformativeText:[NSString stringWithFormat:NSLocalizedString(@"BibDesk is about to reveal %ld linked files. Do you want to proceed?" , @"Informative text in alert dialog"), (long)n]];
        [alert addButtonWithTitle:NSLocalizedString(@"No", @"Button title")];
        [alert addButtonWithTitle:NSLocalizedString(@"Reveal", @"Button title")];
        [alert beginSheetModalForWindow:documentWindow completionHandler:^(NSModalResponse returnCode){
            if (returnCode == NSAlertSecondButtonReturn)
                [self revealLinkedFiles:fileURLs];
        }];
    } else {
        [self revealLinkedFiles:fileURLs];
    }
}

- (void)openLinkedURLs:(NSArray *)urls {
    if (urls == nil)
        urls = [self clickedOrSelectedRemoteURLs];
    for (NSURL *remoteURL in urls) {
        if ([remoteURL isEqual:[NSNull null]] == NO) {
            [[NSWorkspace sharedWorkspace] openURLWithDefaultApp:remoteURL];
        }
    }
}

- (IBAction)openLinkedURL:(id)sender{
    NSArray *URLs = [sender representedObject];
    
    if (URLs == nil) {
        if ([[NSUserDefaults standardUserDefaults] boolForKey:BDSKUseLocalUrlAndUrlKey])
            URLs = [self clickedOrSelectedURLsForField:BDSKUrlString];
        else
            URLs = [self clickedOrSelectedRemoteURLs];
    }
    
    NSInteger n = [URLs count];
    
    if (n > 6) {
        // Do we really want a gazillion of browser windows?
        NSAlert *alert = [[NSAlert alloc] init];
        [alert setMessageText:NSLocalizedString(@"Open Remote URL", @"Message in alert dialog when trying to open a lot of remote URLs")];
        [alert setInformativeText:[NSString stringWithFormat:NSLocalizedString(@"BibDesk is about to open %ld URLs. Do you want to proceed?" , @"Informative text in alert dialog"), (long)n]];
        [alert addButtonWithTitle:NSLocalizedString(@"No", @"Button title")];
        [alert addButtonWithTitle:NSLocalizedString(@"Open", @"Button title")];
        [alert beginSheetModalForWindow:documentWindow completionHandler:^(NSModalResponse returnCode){
            if(returnCode == NSAlertSecondButtonReturn)
                [self openLinkedURLs:URLs];
        }];
    } else {
        [self openLinkedURLs:URLs];
    }
}

- (void)showNotesForLinkedFiles:(NSArray *)urls {
    if (urls == nil)
        urls = [self clickedOrSelectedFileURLs];
    
    for (NSURL *fileURL in urls) {
        if ([fileURL isEqual:[NSNull null]] == NO) {
            BDSKNotesWindowController *notesController = [[BDSKNotesWindowController alloc] initWithURL:fileURL];
            [self addWindowController:notesController];
            [notesController showWindow:self];
        }
    }
}

- (IBAction)showNotesForLinkedFile:(id)sender{
    NSArray *fileURLs = [sender representedObject];
    
    if (fileURLs == nil) {
        if ([[NSUserDefaults standardUserDefaults] boolForKey:BDSKUseLocalUrlAndUrlKey])
            fileURLs = [self clickedOrSelectedURLsForField:BDSKLocalUrlString];
        else
            fileURLs = [self clickedOrSelectedFileURLs];
    }
    
    NSInteger n = [fileURLs count];

    if (n > 6) {
        // Do we really want a gazillion of files open?
        NSAlert *alert = [[NSAlert alloc] init];
        [alert setMessageText:NSLocalizedString(@"Show Skim Notes For Linked Files", @"Message in alert dialog when showing notes for a lot of linked files")];
        [alert setInformativeText:[NSString stringWithFormat:NSLocalizedString(@"BibDesk is about to open windows for notes for %ld linked files. Do you want to proceed?" , @"Informative text in alert dialog"), (long)n]];
        [alert addButtonWithTitle:NSLocalizedString(@"No", @"Button title")];
        [alert addButtonWithTitle:NSLocalizedString(@"Open", @"Button title")];
        [alert beginSheetModalForWindow:documentWindow completionHandler:^(NSModalResponse returnCode){
            if (returnCode == NSAlertSecondButtonReturn)
                [self showNotesForLinkedFiles:fileURLs];
        }];
    } else {
        [self showNotesForLinkedFiles:fileURLs];
    }
}

- (IBAction)copyNotesForLinkedFile:(id)sender{
    NSArray *fileURLs = [sender representedObject];
    
    if (fileURLs == nil) {
        if ([[NSUserDefaults standardUserDefaults] boolForKey:BDSKUseLocalUrlAndUrlKey])
            fileURLs = [self clickedOrSelectedURLsForField:BDSKLocalUrlString];
        else
            fileURLs = [self clickedOrSelectedFileURLs];
    }
    
    NSMutableString *notes = [NSMutableString string];
    NSString *string;
    
    for (NSURL *fileURL in fileURLs) {
        if ([fileURL isEqual:[NSNull null]] == NO) {
            string = [fileURL textSkimNotes];
            if ([NSString isEmptyString:string] == NO) {
                if ([notes length])
                    [notes appendString:@"\n\n"];
                [notes appendString:string];
            }
        }
    }
    
    if ([notes isEqualToString:@""] == NO) {
        NSPasteboard *pboard = [NSPasteboard generalPasteboard];
        [pboard clearContents];
        [pboard writeObjects:@[notes]];
    } else {
        NSBeep();
    }
}

- (IBAction)previewAction:(id)sender {
    if (docFlags.controllingQLPreviewPanel && [sender representedObject] == nil)
        [self stopPreviewing];
    else
        [self previewURLs:[sender representedObject]];
}

- (IBAction)trashLinkedFile:(id)sender {
    BibItem *publication = [self singleSelectedPublication];
    if (publication == nil || docFlags.showingURLFields) {
        NSBeep();
        return;
    }
    
    NSUInteger anIndex = NSNotFound;
    NSNumber *indexNumber = [sender representedObject];
    if (indexNumber) {
        anIndex = [indexNumber unsignedIntegerValue];
        [self publication:publication deleteURLsAtIndexes:[NSIndexSet indexSetWithIndex:anIndex] moveToTrash:BDSKMoveToTrashYes];
    }
}

- (IBAction)chooseLinkedFile:(id)sender {
    BibItem *publication = [self singleSelectedPublication];
    if (publication == nil || docFlags.showingURLFields) {
        NSBeep();
        return;
    }
    
    NSUInteger anIndex = NSNotFound;
    NSNumber *indexNumber = [sender representedObject];
    NSURL *url = nil;
    if (indexNumber) {
        anIndex = [indexNumber unsignedIntegerValue];
        url = [[[self shownFiles] objectAtIndex:anIndex] URL];
    }
    NSOpenPanel *oPanel = [NSOpenPanel openPanel];
    [oPanel setAllowsMultipleSelection:NO];
    [oPanel setResolvesAliases:NO];
    [oPanel setCanChooseDirectories:YES];
    [oPanel setPrompt:NSLocalizedString(@"Choose", @"Prompt for Choose panel")];
    if (url) {
        [oPanel setDirectoryURL:[url URLByDeletingLastPathComponent]];
        [oPanel setNameFieldStringValue:[url lastPathComponent]];
    }
    
    if ([[NSUserDefaults standardUserDefaults] boolForKey:BDSKFilePapersAutomaticallyKey]) {
        NSButton *disableAutoFileButton = [[NSButton alloc] init];
        [disableAutoFileButton setBezelStyle:NSBezelStyleRounded];
        [disableAutoFileButton setButtonType:NSButtonTypeSwitch];
        [disableAutoFileButton setTitle:NSLocalizedString(@"Disable Auto File", @"Choose local file button title")];
        [disableAutoFileButton sizeToFit];
        [oPanel setAccessoryView:disableAutoFileButton];
	}
    
    [oPanel beginSheetModalForWindow:documentWindow completionHandler:^(NSModalResponse result){
        if (result == NSModalResponseOK) {
            NSURL *aURL = [[oPanel URLs] objectAtIndex:0];
            BOOL shouldAutoFile = [(NSButton *)[oPanel accessoryView] state] == NSControlStateValueOff && [[NSUserDefaults standardUserDefaults] boolForKey:BDSKFilePapersAutomaticallyKey];
            if (anIndex != NSNotFound) {
                BDSKLinkedFile *aFile = [BDSKLinkedFile linkedFileWithURL:aURL delegate:publication];
                if (aFile == nil)
                    return;
                NSURL *oldURL = [[publication objectInFilesAtIndex:anIndex] URL];
                [publication replaceObjectInFilesAtIndex:anIndex withObject:aFile];
                [[self undoManager] setActionName:NSLocalizedString(@"Edit Publication", @"Undo action name")];
                if (oldURL)
                    [self userRemovedURL:oldURL forPublication:publication];
                [self userAddedURL:aURL forPublication:publication];
                if (shouldAutoFile)
                    [publication autoFileLinkedFile:aFile];
            } else {
                [[self undoManager] setActionName:NSLocalizedString(@"Edit Publication", @"Undo action name")];
                [publication addFileForURL:aURL autoFile:shouldAutoFile runScriptHook:YES];
            }
        }        
    }];
}

- (IBAction)chooseLinkedURL:(id)sender{
    if ([self displaysFileSearch] != NSControlStateValueOff || [self hasGroupTypeSelected:BDSKExternalGroupType] || [[self selectedPublications] count] != 1) {
        NSBeep();
        return;
    }
    
    NSUInteger anIndex = NSNotFound;
    NSNumber *indexNumber = [sender representedObject];
    NSString *urlString = @"https://";
    if (indexNumber) {
        anIndex = [indexNumber unsignedIntegerValue];
        urlString = [[[[self shownFiles] objectAtIndex:anIndex] URL] absoluteString];
    }
    
    BDSKURLSheetController *urlController = [[BDSKURLSheetController alloc] init];
    
    [urlController setUrlString:urlString];
    [urlController beginSheetModalForWindow:documentWindow completionHandler:^(NSModalResponse result){
        if (result == NSModalResponseOK) {
            BibItem *publication = [self singleSelectedPublication];
            if (publication == nil) {
                NSBeep();
                return;
            }
            
            NSURL *aURL = [urlController URL];
            if (aURL == nil)
                return;
            if (anIndex != NSNotFound) {
                BDSKLinkedFile *aFile = [BDSKLinkedFile linkedFileWithURL:aURL delegate:publication];
                if (aFile == nil)
                    return;
                NSURL *oldURL = [[publication objectInFilesAtIndex:anIndex] URL];
                [publication replaceObjectInFilesAtIndex:anIndex withObject:aFile];
                if (oldURL)
                    [self userRemovedURL:oldURL forPublication:publication];
                [self userAddedURL:aURL forPublication:publication];
                if ([aFile isFile])
                    [publication autoFileLinkedFile:aFile];
            } else {
                [publication addFileForURL:aURL autoFile:NO runScriptHook:YES];
            }
            [[self undoManager] setActionName:NSLocalizedString(@"Edit Publication", @"Undo action name")];
        }        
    }];
}

- (IBAction)migrateFiles:(id)sender {
    if (nil == migrationController) {
        migrationController = [[BDSKFileMigrationController alloc] init];
    }
    if ([[self windowControllers] containsObject:migrationController] == NO) {
        [self addWindowController:migrationController];
    }
    [migrationController showWindow:self];
}

- (IBAction)downloadRemoteURL:(id)sender{
    BibItem *pub = [self singleSelectedPublication];
    if (pub == nil) {
        NSBeep();
        return;
    }
    if ([[NSUserDefaults standardUserDefaults] boolForKey:BDSKUseLocalUrlAndUrlKey] == NO) {
        for (BDSKLinkedFile *file in [pub remoteURLs]) {
            if ([pub canDownloadLinkedFile:file])
                [pub downloadLinkedFile:file options:BDSKDownloadDefault];
        }
    } else if ([pub canDownloadURLForField:BDSKUrlString]) {
        if ([NSString isEmptyString:[pub valueOfField:BDSKLocalUrlString inherit:NO]]) {
            [pub downloadURLForField:BDSKUrlString options:BDSKDownloadDefault];
        } else {
            NSAlert *alert = [[NSAlert alloc] init];
            [alert setMessageText:NSLocalizedString(@"Local-Url is set", @"Message in alert dialog")];
            [alert setInformativeText:NSLocalizedString(@"Downloading will overwrite the current value of the Local-Url field. Do you want to proceed?", @"Informative text in alert dialog")];
            [alert addButtonWithTitle:NSLocalizedString(@"Download", @"Button title")];
            [alert addButtonWithTitle:NSLocalizedString(@"Cancel", @"Button title")];
            [alert beginSheetModalForWindow:[self windowForSheet] completionHandler:^(NSModalResponse returnCode){
                if (returnCode == NSAlertFirstButtonReturn)
                    [pub downloadURLForField:BDSKUrlString options:BDSKDownloadDefault];
            }];
        }
    }
}

#pragma mark URL actions

- (BOOL)textView:(NSTextView *)aTextView clickedOnLink:(id)aLink atIndex:(NSUInteger)charIndex
{
    if ([aLink respondsToSelector:@selector(isFileURL)] && [aLink isFileURL]) {
        [self openLinkedFiles:@[aLink]];
        return YES;
    } else if ([aLink isKindOfClass:[NSString class]]) {
        BibItem *pub = [[self publications] itemForCiteKey:aLink];
        if (pub == nil)
            return NO;
        [self editPub:pub];
        return YES;
    }
    // let the next responder handle it if it was a non-file URL
    return NO;
}

#pragma mark View Actions

- (IBAction)selectAllPublications:(id)sender {
    if ([self displaysControlView:BDSKControlViewFileSearch])
        [[fileSearchController tableView] selectAll:sender];
    else
        [tableView selectAll:sender];
}

- (IBAction)deselectAllPublications:(id)sender {
	[tableView deselectAll:sender];
}

- (IBAction)toggleGroups:(id)sender {
    NSSplitViewItem *item = [[splitViewController splitViewItems] firstObject];
    NSTimeInterval duration = [NSAnimationContext defaultAnimationTimeInterval];
    
    if (duration > 0.0) {
        [NSAnimationContext runAnimationGroup:^(NSAnimationContext *context){
            [context setDuration:duration];
            [[item animator] setCollapsed:[item isCollapsed] == NO];
        }];
    } else {
        [item setCollapsed:[item isCollapsed] == NO];
    }
}

- (IBAction)toggleSideBar:(id)sender {
    NSSplitViewItem *item = [[splitViewController splitViewItems] lastObject];
    NSTimeInterval duration = [NSAnimationContext defaultAnimationTimeInterval];
    
    if (duration > 0.0) {
        [NSAnimationContext runAnimationGroup:^(NSAnimationContext *context){
            [context setDuration:duration];
            [[item animator] setCollapsed:[item isCollapsed] == NO];
        }];
    } else {
        [item setCollapsed:[item isCollapsed] == NO];
    }
}

- (IBAction)toggleStatusBar:(id)sender{
	[[NSUserDefaults standardUserDefaults] setBool:[statusBar isVisible] == NO forKey:BDSKShowStatusBarKey];
    [statusBar toggleBelowView:[splitViewController view] animate:sender != nil];
}

- (IBAction)changeMainTableFont:(id)sender{
    NSControlStateValue displaysFileSearch = [self displaysFileSearch];
    if (displaysFileSearch == NSControlStateValueMixed)
        return;
    // the following will make sure the font for the main tableview is selected
    NSTableView *tv = displaysFileSearch ? [fileSearchController tableView] : tableView;
    id firstResponder = [documentWindow firstResponder];
    if (firstResponder != tv)
        [documentWindow makeFirstResponder:tv];
    if ([documentWindow isMainWindow] == NO)
        [documentWindow makeKeyAndOrderFront:nil];
    [[NSFontManager sharedFontManager] orderFrontFontPanel:nil];
}

- (IBAction)changeGroupTableFont:(id)sender{
    if ([groupOutlineView isHiddenOrHasHiddenAncestor])
        return;
    // the following will make sure the font for the group outlineview is selected
    id firstResponder = [documentWindow firstResponder];
    if (firstResponder != groupOutlineView)
        [documentWindow makeFirstResponder:groupOutlineView];
    if ([documentWindow isMainWindow] == NO)
        [documentWindow makeKeyAndOrderFront:nil];
    [[NSFontManager sharedFontManager] orderFrontFontPanel:nil];
}

- (IBAction)changePreviewDisplay:(id)sender{
    BDSKPreviewDisplay previewDisplay = [sender respondsToSelector:@selector(selectedSegment)] ? [[sender cell] tagForSegment:[sender selectedSegment]] : [sender tag];
    NSString *style = [sender respondsToSelector:@selector(representedObject)] ? [sender representedObject] : nil;
    BOOL changed = ([bottomPreviewController previewDisplay] != previewDisplay || (style && NO == [style isEqualToString:[bottomPreviewController previewDisplayTemplate]]));
    
    [bottomPreviewController setPreviewDisplay:previewDisplay];
    if (style)
        [bottomPreviewController setPreviewDisplayTemplate:style];
    if (changed) {
        [bottomPreviewController updatePreview];
        if ([sender isEqual:bottomPreviewButton] == NO)
            [bottomPreviewButton selectSegmentWithTag:previewDisplay];
        [[NSUserDefaults standardUserDefaults] setInteger:previewDisplay forKey:BDSKBottomPreviewDisplayKey];
        if (style)
            [[NSUserDefaults standardUserDefaults] setObject:style forKey:BDSKBottomPreviewDisplayTemplateKey];
    }
}

- (IBAction)changeSidePreviewDisplay:(id)sender{
    BDSKPreviewDisplay previewDisplay = [sender respondsToSelector:@selector(selectedSegment)] ? [[sender cell] tagForSegment:[sender selectedSegment]] : [sender tag];
    NSString *style = [sender respondsToSelector:@selector(representedObject)] ? [sender representedObject] : nil;
    BOOL changed = ([sidePreviewController previewDisplay] != previewDisplay || (style && NO == [style isEqualToString:[sidePreviewController previewDisplayTemplate]]));
    
    [sidePreviewController setPreviewDisplay:previewDisplay];
    if (style)
        [sidePreviewController setPreviewDisplayTemplate:style];
    if (changed) {
        [sidePreviewController updatePreview];
        if ([sender isEqual:sidePreviewButton] == NO)
            [sidePreviewButton selectSegmentWithTag:previewDisplay];
        [[NSUserDefaults standardUserDefaults] setInteger:previewDisplay forKey:BDSKSidePreviewDisplayKey];
        if (style)
            [[NSUserDefaults standardUserDefaults] setObject:style forKey:BDSKSidePreviewDisplayTemplateKey];
    }
}

#pragma mark Showing related info windows

- (IBAction)toggleShowingCustomCitations:(id)sender{
    if (customCiteController == nil) {
        customCiteController = [[BDSKCustomCiteDrawerController alloc] initForDocument:self];
        NSView *view = [customCiteController view];
        NSRect rect = [view frame];
        rect.size.width = MAX(60.0, [customCiteController contentWidth]);
        [view setFrame:rect];
        
        NSSplitViewItem *item = [NSSplitViewItem splitViewItemWithViewController:customCiteController];
        [item setCanCollapse:YES];
        [item setCollapsed:YES];
        [item setMinimumThickness:50.0];
        [mainSplitViewController addSplitViewItem:item];
        
        NSTimeInterval duration = [NSAnimationContext defaultAnimationTimeInterval];
        
        if (duration > 0.0) {
            [NSAnimationContext runAnimationGroup:^(NSAnimationContext *context){
                [context setDuration:duration];
                [[item animator] setCollapsed:[item isCollapsed] == NO];
            }];
        } else {
            [item setCollapsed:[item isCollapsed] == NO];
        }
    } else {
        NSSplitViewItem *item = [[mainSplitViewController splitViewItems] lastObject];
        NSTimeInterval duration = [NSAnimationContext defaultAnimationTimeInterval];
        
        if (duration > 0.0) {
            [NSAnimationContext runAnimationGroup:^(NSAnimationContext *context){
                [context setDuration:duration];
                [[item animator] setCollapsed:[item isCollapsed] == NO];
            }];
        } else {
            [item setCollapsed:[item isCollapsed] == NO];
        }
    }
}

- (IBAction)showDocumentInfoWindow:(id)sender{
    BDSKDocumentInfoWindowController *infoController = [[BDSKDocumentInfoWindowController alloc] init];
    [infoController setInfo:[self documentInfo]];
    [infoController beginSheetModalForWindow:documentWindow completionHandler:^(NSModalResponse result){
        if (result == NSModalResponseOK) {
            NSMapTable *info = [infoController info];
            if ([info isEqual:[self documentInfo]] == NO) {
                [self setDocumentInfo:info];
                [[self undoManager] setActionName:NSLocalizedString(@"Change Document Info", @"Undo action name")];
            }
        }
    }];
}

- (IBAction)showMacrosWindow:(id)sender{
    BDSKMacroResolver *resolver = [self hasGroupTypeSelected:BDSKExternalGroupType] ? [[[self selectedGroups] lastObject] macroResolver] : [self macroResolver];
    BDSKMacroWindowController *controller = nil;
    for (NSWindowController *wc in [self windowControllers]) {
        if ([wc isKindOfClass:[BDSKMacroWindowController class]] && [(BDSKMacroWindowController*)wc macroResolver] == resolver) {
            controller = (BDSKMacroWindowController *)wc;
            break;
        }
    }
    if (controller == nil) {
        controller = [[BDSKMacroWindowController alloc] initWithMacroResolver:resolver];
        [self addWindowController:controller];
    }
    [controller showWindow:self];
}

#pragma mark Sharing Actions

- (IBAction)refreshSharing:(id)sender{
    [[BDSKSharingServer sharedServer] restartSharingIfNeeded];
}

- (IBAction)refreshSharedBrowsing:(id)sender{
    [[BDSKSharingBrowser sharedBrowser] restartSharedBrowsingIfNeeded];
}

#pragma mark Text import sheet support

- (IBAction)importFromPasteboardAction:(id)sender{
    
    NSPasteboard *pboard = [NSPasteboard generalPasteboard];
    BOOL isKnownFormat = [pboard canReadItemWithDataConformingToTypes:@[BDSKPasteboardTypePublications]];
    
    if (isKnownFormat == NO) {
        NSArray *strings = [pboard readObjectsForClasses:@[[NSString class]] options:@{}];
        if ([strings count] > 0)
			// sniff the string to see if we should add it directly
			isKnownFormat = ([[strings objectAtIndex:0] contentStringType] != BDSKStringTypeUnknown);
    }
    
    if (isKnownFormat) {		
        NSArray *newPubs = [self importPublicationsFromPasteboard:pboard options:BDSKImportSelectLibrary | BDSKImportNonVerbose];
        if ([newPubs count] > 0)
            return; // it worked, so we're done here
    }
    
    BDSKTextImportController *tic = [(BDSKTextImportController *)[BDSKTextImportController alloc] initForOwner:self];
    [tic beginSheetForURL:nil modalForWindow:documentWindow completionHandler:^(NSModalResponse result){
        NSArray *addedPubs = [tic addedPublications];
        if ([addedPubs count] > 0)
            [self importPublications:addedPubs options:BDSKImportSelectLibrary | BDSKImportNoEdit];
    }];
}

- (IBAction)importFromFileAction:(id)sender{
	NSOpenPanel *oPanel = [NSOpenPanel openPanel];
	[oPanel setAllowsMultipleSelection:NO];
	[oPanel setCanChooseDirectories:NO];

	[oPanel beginSheetModalForWindow:documentWindow completionHandler:^(NSModalResponse result){
        if (result == NSModalResponseOK) {
            NSURL *fileURL = [oPanel URL];
            // first try to parse the file
            NSError *error = nil;
            NSArray *newPubs = [self extractPublicationsFromFileURL:fileURL verbose:NO error:&error];
            if ([newPubs count]) {
                BDSKImportOptions options = BDSKImportSelectLibrary;
                if ([error isLocalErrorWithCode:kBDSKHadMissingCiteKeys])
                    options |= BDSKImportWithTemporaryCiteKey;
                [self importPublications:newPubs options:options];
                // succeeded to parse the file, we return immediately
            } else {
                [oPanel orderOut:nil];
                
                BDSKTextImportController *tic = [(BDSKTextImportController *)[BDSKTextImportController alloc] initForOwner:self];
                [tic beginSheetForURL:fileURL modalForWindow:documentWindow  completionHandler:^(NSModalResponse result2){
                    NSArray *addedPubs = [tic addedPublications];
                    if ([addedPubs count] > 0)
                        [self importPublications:addedPubs options:BDSKImportSelectLibrary | BDSKImportNoEdit];
                }];
            }
        }
    }];
}

- (IBAction)importFromWebAction:(id)sender{
    BDSKURLSheetController *urlSheetController = [[BDSKURLSheetController alloc] init];
    
	[urlSheetController beginSheetModalForWindow:documentWindow completionHandler:^(NSModalResponse result){
        if (result == NSModalResponseOK) {
            [[urlSheetController window] orderOut:nil];
            
            NSURL *url = [urlSheetController URL];
            if (url == nil) {
                NSBeep();
                return;
            }
            
            BDSKTextImportController *tic = [(BDSKTextImportController *)[BDSKTextImportController alloc] initForOwner:self];
            [tic beginSheetForURL:url modalForWindow:documentWindow completionHandler:^(NSModalResponse result2){
                NSArray *addedPubs = [tic addedPublications];
                if ([addedPubs count] > 0)
                    [self importPublications:addedPubs options:BDSKImportSelectLibrary | BDSKImportNoEdit];
            }];
        }
    }];
}

#pragma mark Commit edits

- (BOOL)commitPendingEdits {
    for (id editor in [self windowControllers]) {
        // not all window controllers are editors...
        if ([editor respondsToSelector:@selector(commitEditing)] && [editor commitEditing] == NO)
            return NO;
    }
    return YES;
}

#pragma mark AutoFile

- (IBAction)consolidateLinkedFiles:(id)sender{
    if ([self displaysFileSearch] == NSControlStateValueMixed || [self hasGroupTypeSelected:BDSKExternalGroupType]) {
        NSBeep();
        return;
    }
    BOOL fileLocalUrl = [[NSUserDefaults standardUserDefaults] boolForKey:BDSKUseLocalUrlAndUrlKey];
    NSString *messageText = NSLocalizedString(@"AutoFile Linked Files", @"Message in alert dialog when consolidating files");
    NSString *informativeText = NSLocalizedString(@"This will put all files linked to the selected items in your Papers Folder, according to the format string. Do you want me to generate a new location for all linked files, or only for those for which all the bibliographical information used in the generated file name has been set?", @"Informative text in alert dialog");
    if (fileLocalUrl) {
        messageText = NSLocalizedString(@"AutoFile Local-Url", @"Message in alert dialog when consolidating files");
        informativeText = NSLocalizedString(@"This will put all Local-Urls in the selected items in your Papers Folder, according to the format string. Do you want me to generate a new location for all Local-Urls, or only for those for which all the bibliographical information used in the generated file name has been set?", @"Informative text in alert dialog");
    }
    NSAlert *alert = [[NSAlert alloc] init];
    [alert setMessageText:messageText];
    [alert setInformativeText:informativeText];
    [alert addButtonWithTitle:NSLocalizedString(@"Move Complete Only", @"Button title")];
    [alert addButtonWithTitle:NSLocalizedString(@"Move All", @"Button title")];
    [alert addButtonWithTitle:NSLocalizedString(@"Cancel", @"Button title")];
	NSInteger rv = [alert runModal];
    
    if (rv != NSAlertThirdButtonReturn) {
        // first we make sure all edits are committed
        if ([self commitPendingEdits]) {
            NSArray *selectedFiles = [[self selectedPublications] valueForKeyPath:@"@unionOfArrays.localFiles"];
            [[BDSKFiler sharedFiler] autoFileLinkedFiles:selectedFiles fromDocument:self check:(rv == NSAlertFirstButtonReturn) actionName:NSLocalizedString(@"AutoFile Files", @"Undo action name")];
        } else {
            NSBeep();
        }
    }
}

#pragma mark Cite Keys and Crossref support

- (void)generateCiteKeysForPublications:(NSArray *)pubs{
        
    // !!! early return
    for (id editor in [self windowControllers]) {
        // only commit editors for publications for which we try to generate a cite key
        if ([editor isKindOfClass:[BDSKEditor class]] && [pubs containsObject:[editor publication]] && [editor commitEditing] == NO) {
            NSBeep();
            return;
        }
    }
    
    pubs = [pubs copy]; // copy in case we were passed a mutable aray and the order changes
    
    [self runScriptHookWithName:BDSKScriptHookNameWillGenerateCiteKey forPublications:pubs
        field:BDSKCiteKeyString oldValues:[pubs valueForKey:@"citeKey"] newValues:[pubs valueForKey:@"suggestedCiteKey"]
        completionHandler:^(BOOL cancelled){
        
        if (cancelled) {
            NSBeep();
            return;
        }
        
        NSMutableArray *arrayOfPubs = [NSMutableArray array];
        NSMutableArray *arrayOfOldValues = [NSMutableArray array];
        NSMutableArray *arrayOfNewValues = [NSMutableArray array];
        NSInteger numChanged = 0;
        
        for (BibItem *aPub in pubs){
            @autoreleasepool {
                NSString *oldKey = [aPub citeKey];
                NSString *newKey = [aPub suggestedCiteKey];
                NSString *crossref = [aPub valueOfField:BDSKCrossrefString inherit:NO];
                if (crossref != nil && [crossref isCaseInsensitiveEqual:newKey]) {
                    NSAlert *alert = [[NSAlert alloc] init];
                    [alert setMessageText:NSLocalizedString(@"Could not generate cite key", @"Message in alert dialog when failing to generate cite key")];
                    [alert setInformativeText:[NSString stringWithFormat:NSLocalizedString(@"The cite key for \"%@\" could not be generated because the generated key would be the same as the crossref key.", @"Informative text in alert dialog"), [aPub citeKey]]];
                    [alert beginSheetModalForWindow:documentWindow completionHandler:NULL];
                    continue;
                }
                [arrayOfPubs addObject:aPub];
                [arrayOfOldValues addObject:oldKey];
                [arrayOfNewValues addObject:newKey];
                if ([newKey isEqualToString:oldKey] == NO) {
                    [aPub setCiteKey:newKey];
                    ++numChanged;
                }
            }
        }
        
        if (numChanged > 0)
            [[self undoManager] setActionName:(numChanged > 1 ? NSLocalizedString(@"Generate Cite Keys", @"Undo action name") : NSLocalizedString(@"Generate Cite Key", @"Undo action name"))];
        
        if ([arrayOfPubs count] > 0)
            [self runScriptHookWithName:BDSKScriptHookNameDidGenerateCiteKey forPublications:arrayOfPubs
                field:BDSKCiteKeyString oldValues:arrayOfOldValues newValues:arrayOfNewValues];
    }];
}    

- (IBAction)generateCiteKey:(id)sender
{
    NSUInteger numberOfSelectedPubs = [self numberOfSelectedPubs];
	if (numberOfSelectedPubs == 0 ||
        [self displaysFileSearch] == NSControlStateValueMixed ||
        [self hasGroupTypeSelected:BDSKExternalGroupType]) return;
    
    if([[NSUserDefaults standardUserDefaults] boolForKey:BDSKWarnOnCiteKeyChangeKey]){
        NSString *alertTitle = numberOfSelectedPubs > 1 ? NSLocalizedString(@"Really Generate Cite Keys?", @"Message in alert dialog when generating cite keys") : NSLocalizedString(@"Really Generate Cite Key?", @"Message in alert dialog when generating cite keys");
        NSString *message = numberOfSelectedPubs > 1 ? [NSString stringWithFormat:NSLocalizedString(@"This action will generate cite keys for %lu publications.  This action is undoable.", @"Informative text in alert dialog"), (unsigned long)numberOfSelectedPubs] : NSLocalizedString(@"This action will generate a cite key for the selected publication.  This action is undoable.", @"Informative text in alert dialog");
        NSAlert *alert = [[NSAlert alloc] init];
        [alert setMessageText:alertTitle];
        [alert setInformativeText:message];
        [alert addButtonWithTitle:NSLocalizedString(@"Generate", @"Button title")];
        [alert addButtonWithTitle:NSLocalizedString(@"Cancel", @"Button title")];
        [alert setShowsSuppressionButton:YES];
        [alert beginSheetModalForWindow:documentWindow completionHandler:^(NSModalResponse returnCode){
            if([[alert suppressionButton] state] == NSControlStateValueOn)
                [[NSUserDefaults standardUserDefaults] setBool:NO forKey:BDSKWarnOnCiteKeyChangeKey];
            if (returnCode == NSAlertFirstButtonReturn)
                [self generateCiteKeysForPublications:[self selectedPublications]];
        }];
    } else {
        [self generateCiteKeysForPublications:[self selectedPublications]];
    }
}

- (void)reorderPublications:(NSArray *)newPubs{
    NSUndoManager *undoManager = [self undoManager];
    [[undoManager prepareWithInvocationTarget:self] reorderPublications:[publications copy]];
    [publications setReorderedArray:newPubs];
    [self sortPubsByKey:nil];
}

- (void)performSortForCrossrefs{
    NSMutableArray *copyOfPubs = [publications mutableCopy];
	BibItem *parent;
	NSString *key;
	NSMutableSet *prevKeys = [NSMutableSet set];
	BOOL moved = NO;
	
	// We only move parents that come before a child.
	for (BibItem *pub in publications){
		key = [[pub valueOfField:BDSKCrossrefString inherit:NO] lowercaseString];
		if (![NSString isEmptyString:key] && [prevKeys containsObject:key]) {
            [prevKeys removeObject:key];
			parent = [publications itemForCiteKey:key];
			[copyOfPubs removeObjectIdenticalTo:parent];
			[copyOfPubs addObject:parent];
			moved = YES;
		}
		[prevKeys addObject:[[pub citeKey] lowercaseString]];
	}
	
	if (moved) {
		[self reorderPublications:copyOfPubs];
		[self setStatus:NSLocalizedString(@"Publications sorted for cross references.", @"Status message")];
	}
}

- (IBAction)sortForCrossrefs:(id)sender{
	[self performSortForCrossrefs];
	[[self undoManager] setActionName:NSLocalizedString(@"Sort Publications", @"Undo action name")];
}

- (void)selectCrossrefParentForItem:(BibItem *)item{
    BibItem *parent = [item crossrefParent];
    if(parent){
        [tableView deselectAll:nil];
        [self selectPublication:parent];
        [tableView scrollRowToCenter:[tableView selectedRow]];
    } else
        NSBeep(); // if no parent found
}

- (IBAction)selectCrossrefParentAction:(id)sender{
    BDSKASSERT([self displaysFileSearch] == NSControlStateValueOff);
    BibItem *selectedBI = [[self clickedOrSelectedPublications] lastObject];
    [self selectCrossrefParentForItem:selectedBI];
}

- (IBAction)selectCrossrefs:(id)sender{
    NSArray *selPubs = [self selectedPublications];
    if ([selPubs count]) {
        NSMutableArray *allSelPubs = [selPubs mutableCopy];
        for (BibItem *pub in selPubs) {
            BibItem *parent = [pub crossrefParent];
            if (parent && [allSelPubs containsObject:parent] == NO)
                [allSelPubs addObject:parent];
        }
        if ([allSelPubs count] > [selPubs count])
            [self selectPublications:allSelPubs];
    }
}

- (IBAction)duplicateTitleToBooktitle:(id)sender{
	if ([self numberOfSelectedPubs] == 0 ||
        [self displaysFileSearch] == NSControlStateValueMixed ||
        [self hasGroupTypeSelected:BDSKExternalGroupType]) return;
	
    NSAlert *alert = [[NSAlert alloc] init];
    [alert setMessageText:NSLocalizedString(@"Overwrite Booktitle?", @"Message in alert dialog when duplicating Title to Booktitle")];
    [alert setInformativeText:NSLocalizedString(@"Do you want me to overwrite the Booktitle field when it was already entered?", @"Informative text in alert dialog")];
    [alert addButtonWithTitle:NSLocalizedString(@"Don't Overwrite", @"Button title: overwrite Booktitle")];
    [alert addButtonWithTitle:NSLocalizedString(@"Overwrite", @"Button title: don't overwrite Booktitle")];
    [alert beginSheetModalForWindow:documentWindow completionHandler:^(NSModalResponse returnCode){
        if ([self commitPendingEdits]) {
            BOOL overwrite = (returnCode == NSAlertSecondButtonReturn);
            NSSet *parentTypes = [NSSet setWithArray:[[NSUserDefaults standardUserDefaults] arrayForKey:BDSKTypesForDuplicateBooktitleKey]];
            BOOL didSet = NO;
            
            for (BibItem *aPub in [self selectedPublications]) {
                if ([parentTypes containsObject:[aPub pubType]] && [aPub duplicateTitleToBooktitleOverwriting:overwrite])
                    didSet = YES;
            }
            if (didSet)
                [[self undoManager] setActionName:([self numberOfSelectedPubs] > 1 ? NSLocalizedString(@"Duplicate Titles", @"Undo action name") : NSLocalizedString(@"Duplicate Title", @"Undo action name"))];
        } else {
            NSBeep();
        }
    }];
}

#pragma mark Duplicate and Incomplete searching

// select duplicates, then allow user to delete/copy/whatever
- (IBAction)selectPossibleDuplicates:(id)sender{
    
	[self setSearchString:@""]; // make sure we can see everything
    
    [documentWindow makeFirstResponder:tableView]; // make sure tableview has the focus
    
    CFIndex idx = [shownPublications count];
    id object1 = nil, object2 = nil;
    
    BDSKASSERT(sortKey);
    
    NSMutableIndexSet *rowsToSelect = [NSMutableIndexSet indexSet];
    CFIndex countOfItems = 0;
    BOOL isURL = [sortKey isGeneralURLField];
    
    // Compare objects in the currently sorted table column using the isEqual: method to test adjacent cells in order to check for duplicates based on a specific sort key.  BibTool does this, but its effectiveness is obviously limited by the key used <http://lml.ls.fi.upm.es/manuales/bibtool/m_2_11_1.html>.
    while(idx--){
        object1 = object2;
        object2 = isURL ? [[shownPublications objectAtIndex:idx] valueOfField:sortKey] : [[shownPublications objectAtIndex:idx] displayValueOfField:sortKey];
        if([object1 isEqual:object2]){
            [rowsToSelect addIndexesInRange:NSMakeRange(idx, 2)];
            countOfItems++;
        }
    }
    
    if(countOfItems){
        [tableView selectRowIndexes:rowsToSelect byExtendingSelection:NO];
        [tableView scrollRowToCenter:[rowsToSelect firstIndex]];  // make sure at least one item is visible
    }else
        NSBeep();
    
	NSString *pubSingularPlural = (countOfItems == 1) ? NSLocalizedString(@"publication", @"publication, in status message") : NSLocalizedString(@"publications", @"publications, in status message");
    // update status line after the updateStatus notification, or else it gets overwritten
    [self setStatus:[NSString stringWithFormat:NSLocalizedString(@"%ld duplicate %@ found.", @"Status message: [number] duplicate publication(s) found"), (long)countOfItems, pubSingularPlural]];
}

- (void)selectDuplicatesForAll:(BOOL)allCandidates {
	[self setSearchString:@""]; // make sure we can see everything
    
    [documentWindow makeFirstResponder:tableView]; // make sure tableview has the focus
    
    NSMutableArray *duplicatePubs = nil;
    CFIndex countOfItems = [publications count];
    NSPointerFunctions *pointerFunctions = nil;
    NSArray *pubs = nil;

    if ([self hasGroupTypeSelected:BDSKExternalGroupType]) {
        // allCandidates should always be YES for external groups
        duplicatePubs = [[NSMutableArray alloc] initWithArray:groupedPublications];
        pointerFunctions = [NSPointerFunctions equivalencePointerFunctions];
        pubs = [publications copy];
    } else {
        duplicatePubs = [[NSMutableArray alloc] initWithArray:publications];
        pointerFunctions = [NSPointerFunctions itemEqualityPointerFunctions];
        
        // Tests equality based on standard fields (high probability that these will be duplicates)
        countOfItems = [duplicatePubs count];
        NSHashTable *uniquePubs = [[NSHashTable alloc] initWithPointerFunctions:pointerFunctions capacity:countOfItems];
        for (BibItem *pub in publications)
            [uniquePubs addObject:pub];
        // remove all unique ones based on pointer equality
        for (BibItem *pub in uniquePubs)
            [duplicatePubs removeObjectIdenticalTo:pub];
        
        if (allCandidates) {
            pubs = [duplicatePubs copy];
            [duplicatePubs setArray:publications];
        }
    }
    
    if (allCandidates) {
        NSHashTable *removeSet = [[NSHashTable alloc] initWithPointerFunctions:pointerFunctions capacity:countOfItems];
        for (BibItem *pub in pubs)
            [removeSet addObject:pub];

        NSUInteger idx = [duplicatePubs count];
        
        while(idx--){
            if([removeSet containsObject:[duplicatePubs objectAtIndex:idx]] == NO)
                [duplicatePubs removeObjectAtIndex:idx];
        }
    }
    
    [self selectPublications:duplicatePubs];
    
    if(countOfItems)
        [tableView scrollRowToCenter:[tableView selectedRow]];  // make sure at least one item is visible
    else
        NSBeep();
    
	NSString *pubSingularPlural = (countOfItems == 1) ? NSLocalizedString(@"publication", @"publication, in status message") : NSLocalizedString(@"publications", @"publications, in status message");
    [self setStatus:[NSString stringWithFormat:NSLocalizedString(@"%ld duplicate %@ found.", @"Status message: [number] duplicate publication(s) found"), (long)countOfItems, pubSingularPlural]];
}

// select duplicates, then allow user to delete/copy/whatever
- (IBAction)selectDuplicates:(id)sender{
    if ([self hasGroupTypeSelected:BDSKExternalGroupType]) {
        // for external groups we compare to the items in Library, so all duplicates should be selected
        [self selectDuplicatesForAll:YES];
    } else {
        // let the user decide if he wants to select all the duplicates, or randomly leave one duplicate out of the selection
        NSAlert *alert = [[NSAlert alloc] init];
        [alert setMessageText:NSLocalizedString(@"Select duplicates", @"Message in alert dialog when trying to find duplicates")];
        [alert setInformativeText:NSLocalizedString(@"Do you want to select all duplicate items, or only strict duplicates? If you choose \"Only Duplicates\", one randomly selected duplicate will not be selected." , @"Informative text in alert dialog")];
        [alert addButtonWithTitle:NSLocalizedString(@"All Candidates", @"Button title")];
        [alert addButtonWithTitle:NSLocalizedString(@"Only Duplicates", @"Button title")];
        [alert addButtonWithTitle:NSLocalizedString(@"Cancel", @"Button title")];
        [alert beginSheetModalForWindow:documentWindow completionHandler:^(NSModalResponse returnCode){
            if (returnCode != NSAlertThirdButtonReturn)
                [self selectDuplicatesForAll:returnCode == NSAlertFirstButtonReturn];
        }];
    }
}

- (IBAction)selectIncompletePublications:(id)sender{
	[self setSearchString:@""]; // make sure we can see everything
    
    [documentWindow makeFirstResponder:tableView]; // make sure tableview has the focus
    
    CFIndex i, idx = [shownPublications count], countOfItems = 0;
    BibItem *pub;
    NSMutableIndexSet *rowsToSelect = [NSMutableIndexSet indexSet];
    BDSKTypeManager *typeman = [BDSKTypeManager sharedManager];
    NSArray *reqFields;
    
    while(idx--){
        pub = [shownPublications objectAtIndex:idx];
        reqFields = [typeman requiredFieldsForType:[pub pubType]];
        i = [reqFields count];
        while(i--){
            if([NSString isEmptyString:[pub valueOfField:[reqFields objectAtIndex:i]]]){
                [rowsToSelect addIndex:idx];
                countOfItems++;
                break;
            }
        }
    }
    
    if(countOfItems){
        [tableView selectRowIndexes:rowsToSelect byExtendingSelection:NO];
        [tableView scrollRowToCenter:[rowsToSelect firstIndex]];  // make sure at least one item is visible
    }else
        NSBeep();
    
	NSString *pubSingularPlural = (countOfItems == 1) ? NSLocalizedString(@"publication", @"publication, in status message") : NSLocalizedString(@"publications", @"publications, in status message");
    [self setStatus:[NSString stringWithFormat:NSLocalizedString(@"%ld incomplete %@ found.", @"Status message: [number] incomplete publication(s) found"), (long)countOfItems, pubSingularPlural]];
}

- (IBAction)selectPublicationsFromAuxFile:(id)sender{
    NSOpenPanel *openPanel = [NSOpenPanel openPanel];
    [openPanel setPrompt:NSLocalizedString(@"Choose", @"")];
    [openPanel setAllowedFileTypes:@[@"aux"]];
    [openPanel beginSheetModalForWindow:documentWindow completionHandler:^(NSModalResponse result){
        if (result == NSModalResponseOK) {
            NSURL *fileURL = [openPanel URL];
            if (fileURL)
                [self selectItemsInAuxFileURL:fileURL];
        }
    }];
}

#pragma mark Find

- (IBAction)performFindPanelAction:(id)sender {
    if ([sender tag] == NSFindPanelActionShowFindPanel)
        [[BDSKFindController sharedFindController] showWindow:self];
}

@end
