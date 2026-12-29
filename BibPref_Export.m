//
//  BibPref_Export.m
//  Bibdesk
//
//  Created by Adam Maxwell on 05/18/06.
/*
 This software is Copyright (c) 2006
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

#import "BibPref_Export.h"
#import "NSString_BDSKExtensions.h"
#import "BDSKStringConstants.h"
#import "BDSKTypeManager.h"
#import "NSFileManager_BDSKExtensions.h"
#import "BDSKTemplate.h"
#import "BDSKAppController.h"
#import "NSMenu_BDSKExtensions.h"
#import "BDSKPreferenceRecord.h"
#import "NSPasteboard_BDSKExtensions.h"
#import "NSColor_BDSKExtensions.h"
#import "NSFont_BDSKExtensions.h"

#define BDSKPasteboardTypeTemplateRows @"edu.ucsd.mmccrack.bibdesk.pasteboard.template-rows"

@interface BibPref_Export ()
- (void)updateUI;
- (void)synchronizePrefs;
- (void)setItemNodes:(NSArray *)array;
- (BOOL)canAddItem;
- (BOOL)canDeleteSelectedItem;
@end


@implementation BibPref_Export

@synthesize outlineView, addRemoveButton, exportRadioButton, serviceRadioButton, chooseMainPageSheet, chooseMainPagePopup, templatePrefList;

- (instancetype)initWithRecord:(BDSKPreferenceRecord *)aRecord forPreferenceController:(BDSKPreferenceController *)aController {
	if(self = [super initWithRecord:aRecord forPreferenceController:aController]){
        
        [self setItemNodes:[BDSKTemplate exportTemplates]];
        
        fileTypes = [[NSArray alloc] initWithObjects:@"html", @"rss", @"csv", @"txt", @"rtf", @"rtfd", @"doc", @"docx", @"odt", @"webarchive", nil];
        
        roles = [[NSMutableArray alloc] initWithObjects:[BDSKTemplate localizedMainPageString], [BDSKTemplate localizedDefaultItemString], [BDSKTemplate localizedAccessoryString], [BDSKTemplate localizedScriptString], nil];
        [roles addObjectsFromArray:[[BDSKTypeManager sharedManager] types]];
        
        templatePrefList = BDSKTemplateListExport;
	}
	return self;
}

- (void)defaultsDidRevert {
    [BDSKTemplate setExportTemplates:nil];
    [BDSKTemplate setServiceTemplates:nil];
    [self setItemNodes:templatePrefList == BDSKTemplateListExport ? [BDSKTemplate exportTemplates] : [BDSKTemplate serviceTemplates]];
    if ([self isViewLoaded])
        [self updateUI];
}

- (void)viewDidLoad {
    [super viewDidLoad];
    
    [outlineView registerForDraggedTypes:@[BDSKPasteboardTypeTemplateRows, NSPasteboardTypeFileURL, NSFilenamesPboardType]];
    [outlineView setDoubleAction:@selector(chooseFileDoubleAction:)];
    [outlineView setTarget:self];
    
    [outlineView setStronglyReferencesItems:YES];
    
    [self updateUI];
}

- (void)synchronizePrefs
{
    if (templatePrefList == BDSKTemplateListExport)
        [BDSKTemplate setExportTemplates:itemNodes];
    else
        [BDSKTemplate setServiceTemplates:itemNodes];
}

- (void)updateUI
{
    [outlineView reloadData];
    [addRemoveButton setEnabled:[self canAddItem] forSegment:0];
    [addRemoveButton setEnabled:[self canDeleteSelectedItem] forSegment:1];
}

- (void)setItemNodes:(NSArray *)array;
{
    if(array != itemNodes){
        itemNodes = [[NSMutableArray alloc] initWithArray:array copyItems:YES];
    }
}

- (void)setTemplatePrefList:(BDSKTemplateListType)list {
    if (list != templatePrefList) {
        templatePrefList = list;
        [self setItemNodes:templatePrefList == BDSKTemplateListExport ? [BDSKTemplate exportTemplates] : [BDSKTemplate serviceTemplates]];
        [self updateUI];
    }
}

- (IBAction)resetDefaultFiles:(id)sender;
{
    NSAlert *alert = [[NSAlert alloc] init];
    [alert setMessageText:NSLocalizedString(@"Reset default template files to their original value?", @"Message in alert dialog when resetting default template files")];
	[alert setInformativeText:NSLocalizedString(@"Choosing Reset Default Files will restore the original content of all the standard export and service template files.", @"Informative text in alert dialog")];
    [alert addButtonWithTitle:NSLocalizedString(@"OK", @"Button title")];
    [alert addButtonWithTitle:NSLocalizedString(@"Cancel", @"Button title")];
    [alert beginSheetModalForWindow:[[self view] window] completionHandler:^(NSModalResponse returnCode){
        if (NSAlertFirstButtonReturn == returnCode)
            [[NSFileManager defaultManager] copyFileFromSharedSupportToApplicationSupport:@"Templates" overwrite:YES];
    }];
}

- (IBAction)addRemoveNode:(id)sender;
{
    if (sender && [sender selectedSegment] == 0) { // add
        
        // may be nil
        NSInteger row = [outlineView selectedRow];
        BDSKTemplate *selectedNode = row == -1 ? nil : [outlineView itemAtRow:row];
        BDSKTemplate *newNode = [[BDSKTemplate alloc] init];

        if([selectedNode isLeaf]){
            // add as a sibling of the selected node
            // we're already expanded, and newNode won't be expandable
            [[[selectedNode parent] mutableArrayValueForKey:@"children"] addObject:newNode];
        } else if(nil != selectedNode && [outlineView isItemExpanded:selectedNode]){
            // add as a child of the selected node
            // selected node is expanded, so no need to expand
            [[selectedNode mutableArrayValueForKey:@"children"] addObject:newNode];
        } else if(BDSKTemplateListExport == templatePrefList){
            // add as a non-leaf node
            [itemNodes addObject:newNode];
            
            // each style needs at least a Main Page child, and newNode will be recognized as a non-leaf node
            BDSKTemplate *child = [[BDSKTemplate alloc] init];
            [child setValue:BDSKTemplateRoleMainPage forKey:BDSKTemplateRoleKey];
            [[newNode mutableArrayValueForKey:@"children"] addObject:child];
            
            // reload so we can expand this new parent node
            [outlineView reloadData];
            [outlineView expandItem:newNode];
        }
        
    } else { // remove
        
        NSInteger row = [outlineView selectedRow];
        BDSKTemplate *selectedNode = row == -1 ? nil : [outlineView itemAtRow:row];
        if(nil != selectedNode){
            if([selectedNode isLeaf])
                [[[selectedNode parent] mutableArrayValueForKey:@"children"] removeObject:selectedNode];
            else
                [itemNodes removeObjectIdenticalTo:selectedNode];
        } else {
            NSBeep();
            return;
        }
        
    }
    
    [self synchronizePrefs];
    [self updateUI];
}

#pragma mark Outline View

- (BOOL)outlineView:(NSOutlineView *)ov isItemExpandable:(id)item
{
    return item ? (NO == [item isLeaf]) : YES;
}

- (NSInteger)outlineView:(NSOutlineView *)ov numberOfChildrenOfItem:(id)item
{ 
    return item ? [item countOfChildren] : [itemNodes count];
}

- (id)outlineView:(NSOutlineView *)ov child:(NSInteger)idx ofItem:(id)item
{
    return nil == item ? [itemNodes objectAtIndex:idx] : [item objectInChildrenAtIndex:idx];
}

- (id)outlineView:(NSOutlineView *)ov itemForPersistentObject:(id)object
{
    return [NSKeyedUnarchiver unarchivedObjectOfClass:[BDSKTreeNode class] fromData:object error:NULL];
}

// return archived item
- (id)outlineView:(NSOutlineView *)ov persistentObjectForItem:(id)item
{
    return [NSKeyedArchiver archivedDataWithRootObject:item requiringSecureCoding:YES error:NULL];
}

- (NSView *)outlineView:(NSOutlineView *)ov viewForTableColumn:(NSTableColumn *)tableColumn item:(id)item {
    NSTableCellView *view = [ov makeViewWithIdentifier:[tableColumn identifier] owner:self];
    NSTextField *textField = [view textField];
    NSString *columnID = [tableColumn identifier];
    
    id value = [item valueForKey:columnID];
    if ([columnID isEqualToString:BDSKTemplateRoleKey])
        value = [BDSKTemplate localizedRoleString:value];
    [textField setObjectValue:value];
    
    NSColor *color = [NSColor labelColor];
    NSFont *font = [NSFont labelFontOfSize:11.0];
    
    if ([item isLeaf] == NO) {
        color = [NSColor secondaryLabelColor];
        static NSFont *bolderFont = nil;
        if (bolderFont == nil)
            bolderFont = [font demiFont];
        font = bolderFont;
    }
    [textField setTextColor:color];
    [textField setFont:font];
    
    if ([columnID isEqualToString:BDSKTemplateRoleKey]) {
        [(NSComboBox *)textField removeAllItems];
        [(NSComboBox *)textField addItemsWithObjectValues:([item isLeaf]) ? roles : fileTypes];
        [textField setEnabled:(templatePrefList == BDSKTemplateListExport &&
            ([item isLeaf] == NO || [[item valueForKey:BDSKTemplateRoleKey] isEqualToString:BDSKTemplateRoleMainPage] == NO))];
        [textField setPlaceholderString:[item isLeaf] ? NSLocalizedString(@"Choose role", @"Default text for template role") : NSLocalizedString(@"Choose file type", @"Default text for template type")];
    } else if ([columnID isEqualToString:BDSKTemplateNameKey]) {
        [textField setEditable:(templatePrefList == BDSKTemplateListExport && [item isLeaf] == NO)];
        [textField setPlaceholderString:[item isLeaf] ? NSLocalizedString(@"Double-click to choose file", @"Default text for template file") : NSLocalizedString(@"Click twice to change name", @"Default text for template name")];
        if ([item isLeaf])
            [textField setToolTip:[[item representedFileURLNoUI] path]];
    }
    
    return view;
}

// Formerly implemented in outlineView:shouldEditTableColumn:item:, but on Leopard a second click on the selected row (outside the double click interval) would cause the open panel to run.  This was highly annoying.
- (IBAction)chooseFileDoubleAction:(id)sender
{
    NSInteger row = [outlineView clickedRow];
    NSInteger column = [outlineView clickedColumn];
    if (row >= 0 && column >= 0) {
        
        NSString *columnID = [[[outlineView tableColumns] objectAtIndex:column] identifier];
        BDSKTemplate *node = [outlineView itemAtRow:row];
        if ([node isLeaf] && [columnID isEqualToString:BDSKTemplateNameKey])
            [self chooseFile:nil];
    }
}

- (IBAction)changeName:(id)sender {
    NSInteger row = [outlineView rowForView:sender];
    if (row == -1)
        return;
    
    id item = [outlineView itemAtRow:row];
    NSString *name = [sender objectValue];
    NSString *oldName = [item valueForKey:BDSKTemplateNameKey];
    
    if ([name isEqualToString:oldName])
        return;
    
    [item setValue:name forKey:BDSKTemplateNameKey];
    [self synchronizePrefs];
}

- (IBAction)changeRole:(id)sender {
    NSInteger row = [outlineView rowForView:sender];
    if (row == -1)
        return;
    
    id item = [outlineView itemAtRow:row];
    NSString *role = [BDSKTemplate unlocalizedRoleString:[sender objectValue]];
    
    if ([item isLeaf] && [role isEqualToString:BDSKTemplateRoleAccessory] == NO && [(BDSKTemplate *)[item parent] childForRole:role] != nil) {
        [outlineView reloadDataForRowIndexes:[NSIndexSet indexSetWithIndex:row] columnIndexes:[NSIndexSet indexSetWithIndex:1]];
    } else if (role != nil) { // object can be nil when a NSComboBoxCell is edited while the options are shown, looks like an AppKit bug
        [item setValue:role forKey:BDSKTemplateRoleKey];
        [self synchronizePrefs];
    }
}

- (CGFloat)outlineView:(NSOutlineView *)ov heightOfRowByItem:(id)item {
    return [item isLeaf] ? [ov rowHeight] : [ov rowHeight] + 2.0;
}

- (BOOL)canDeleteItem:(BDSKTemplate *)item
{
    return ((templatePrefList == BDSKTemplateListExport && [item isLeaf] == NO) || 
            ([item isLeaf]  && [[item valueForKey:BDSKTemplateRoleKey] isEqualToString:BDSKTemplateRoleMainPage] == NO));
}

- (BOOL)canDeleteSelectedItem
{
    NSInteger row = [outlineView selectedRow];
    if (row == -1)
        return NO;
    return [self canDeleteItem:[outlineView itemAtRow:row]];
}

// we can't add items to the services outline view
- (BOOL)canAddItem
{
    return ((templatePrefList == BDSKTemplateListExport) || -1 != [outlineView selectedRow]);
}

- (void)outlineViewSelectionDidChange:(NSNotification *)notification;
{
    [addRemoveButton setEnabled:[self canAddItem] forSegment:0];
    [addRemoveButton setEnabled:[self canDeleteSelectedItem] forSegment:1];
}

- (void)outlineView:(NSOutlineView *)ov deleteItems:(NSArray *)items;
{
    // currently we don't allow multiple selection
    BDSKTemplate *item = [items lastObject];
    if(item && [self canDeleteItem:item]) {
        [self addRemoveNode:nil];
        if ([item isLeaf])
            [[[item parent] mutableArrayValueForKey:@"children"] removeObject:item];
        else
            [itemNodes removeObjectIdenticalTo:item];
        [self synchronizePrefs];
        [self updateUI];
    } else
        NSBeep();
}

- (BOOL)outlineView:(NSOutlineView *)ov canDeleteItems:(NSArray *)items {
    // currently we don't allow multiple selection
    return [self canDeleteItem:[items lastObject]];
}

#pragma mark Drag / drop

- (id<NSPasteboardWriting>)outlineView:(NSOutlineView *)ov pasteboardWriterForItem:(id)item {
    if ([item isLeaf] == NO || [[item valueForKey:BDSKTemplateRoleKey] isEqualToString:BDSKTemplateRoleMainPage] == NO) {
        draggedTemplate = item;
        NSPasteboardItem *pbItem = [[NSPasteboardItem alloc] init];
        [pbItem setData:[NSData data] forType:BDSKPasteboardTypeTemplateRows];
        return pbItem;
    }
    return nil;
}

- (BOOL)outlineView:(NSOutlineView *)ov canCopyItems:(NSArray *)items {
    return NO;
}

- (NSDragOperation)outlineView:(NSOutlineView *)ov validateDrop:(id <NSDraggingInfo>)info proposedItem:(id)item proposedChildIndex:(NSInteger)idx{
    NSPasteboard *pboard = [info draggingPasteboard];
    
    if ([pboard canReadFileURLOfTypes:nil]) {
        if ([item isLeaf] && idx == NSOutlineViewDropOnItemIndex) {
            return NSDragOperationCopy;
        } else if (item == nil) {
            if (idx == NSOutlineViewDropOnItemIndex)
                [outlineView setDropItem:nil dropChildIndex:[itemNodes count]];
            return NSDragOperationCopy;
        } else if ([item isLeaf] == NO && idx != NSOutlineViewDropOnItemIndex && idx > 0) {
            return NSDragOperationCopy;
        }
    } else if ([pboard availableTypeFromArray:@[BDSKPasteboardTypeTemplateRows]]) {
        if (idx == NSOutlineViewDropOnItemIndex)
            return NSDragOperationNone;
        if ([draggedTemplate isLeaf]) {
            if ([(NSArray *)[item children] containsObject:draggedTemplate] && idx > 0)
                return NSDragOperationMove;
        } else {
            if (item == nil)
                return NSDragOperationMove;
        }
    }
    return NSDragOperationNone;
}

- (IBAction)dismissChooseMainPageSheet:(id)sender{
    [chooseMainPageSheet orderOut:self];
    [NSApp endSheet:chooseMainPageSheet returnCode:[sender tag]];
}

- (BOOL)outlineView:(NSOutlineView *)ov acceptDrop:(id <NSDraggingInfo>)info item:(id)item childIndex:(NSInteger)idx{
    NSPasteboard *pboard = [info draggingPasteboard];
    NSArray *fileURLs = [pboard readFileURLsOfTypes:nil];
    
    if ([fileURLs count] > 0) {
        NSURL *fileURL;
        id newNode = nil;
        
        if ([item isLeaf] && idx == NSOutlineViewDropOnItemIndex) {
            fileURL = [fileURLs objectAtIndex:0];
            if ([fileURL isFileReferenceURL])
                fileURL = [fileURL filePathURL];
            [item setValue:fileURL forKey:BDSKTemplateFileURLKey];
            newNode = item;
        } else if (item == nil && idx != NSOutlineViewDropOnItemIndex) {
            if ([fileURLs count] == 1){
                newNode = [[BDSKTemplate alloc] init];
                id childNode = [[BDSKTemplate alloc] init];
                [itemNodes insertObject:newNode atIndex:idx++];
                [[newNode mutableArrayValueForKey:@"children"] addObject:childNode];
                [childNode setValue:BDSKTemplateRoleMainPage forKey:BDSKTemplateRoleKey];
                fileURL = [fileURLs objectAtIndex:0];
                if ([fileURL isFileReferenceURL])
                    fileURL = [fileURL filePathURL];
                [childNode setValue:fileURL forKey:BDSKTemplateFileURLKey];
            } else {
                [chooseMainPagePopup removeAllItems];
                [chooseMainPagePopup addItemWithTitle:NSLocalizedString(@"Separate templates", @"Popup menu item title")];
                [chooseMainPagePopup addItemsWithTitles:[fileURLs valueForKey:@"lastPathComponent"]];
                [chooseMainPagePopup selectItemAtIndex:0];
                
                [[[self view] window] beginSheet:chooseMainPageSheet completionHandler:^(NSModalResponse result){
                    if (result == NSModalResponseCancel)
                        return;
                    
                    NSInteger insertIdx = idx;
                    NSInteger mainIndex = [chooseMainPagePopup indexOfSelectedItem] - 1;
                    NSInteger i, count = [fileURLs count];
                    id addedNode = nil;
                    id childNode = nil;
                    NSMutableArray *addedItems = [NSMutableArray array];
                    
                    for (i = 0; i < count; i++) {
                        if (mainIndex == -1 || i == 0) {
                            addedNode = [[BDSKTemplate alloc] init];
                            [itemNodes insertObject:addedNode atIndex:insertIdx++];
                            [addedItems addObject:addedNode];
                        }
                        childNode = [[BDSKTemplate alloc] init];
                        if (mainIndex == -1 || i == mainIndex) {
                            [childNode setValue:BDSKTemplateRoleMainPage forKey:BDSKTemplateRoleKey];
                            [addedNode insertObject:childNode inChildrenAtIndex:0];
                        } else {
                            [[addedNode mutableArrayValueForKey:@"children"] addObject:childNode];
                        }
                        [childNode setValue:[fileURLs objectAtIndex:i] forKey:BDSKTemplateFileURLKey];
                    }
                    
                    [self synchronizePrefs];
                    [self updateUI];
                    count = [addedItems count];
                    for (i = 0; i < count; i++)
                        [outlineView expandItem:[addedItems objectAtIndex:i]];
                    [outlineView selectRowIndexes:[NSIndexSet indexSetWithIndex:[outlineView rowForItem:addedNode]] byExtendingSelection:NO];
                }];
                return YES;
            }
        } else if ([item isLeaf] == NO && idx != NSOutlineViewDropOnItemIndex && idx > 0) {
            for (fileURL in fileURLs) {
                if ([fileURL isFileReferenceURL])
                    fileURL = [fileURL filePathURL];
                newNode = [[BDSKTemplate alloc] init];
                [item insertObject:newNode inChildrenAtIndex:idx++];
                [newNode setValue:fileURL forKey:BDSKTemplateFileURLKey];
            }
        } else return NO;
        [self synchronizePrefs];
        [self updateUI];
        [outlineView selectRowIndexes:[NSIndexSet indexSetWithIndex:[outlineView rowForItem:newNode]] byExtendingSelection:NO];
        if ([newNode isLeaf] == NO)
            [outlineView expandItem:newNode];
        return YES;
    } else if ([pboard availableTypeFromArray:@[BDSKPasteboardTypeTemplateRows]]) {
        if ([draggedTemplate isLeaf]) {
            NSUInteger sourceIndex = [(NSArray *)[item children] indexOfObject:draggedTemplate];
            if (sourceIndex == NSNotFound)
                return NO;
            if ((NSInteger)sourceIndex < idx)
                --idx;
            if ((NSInteger)sourceIndex != idx) {
                NSMutableArray *children = [(BDSKTemplate *)item mutableArrayValueForKey:@"children"];
                [children removeObject:draggedTemplate];
                [children insertObject:draggedTemplate atIndex:idx];
            }
        } else {
            NSUInteger sourceIndex = [itemNodes indexOfObject:draggedTemplate];
            if (sourceIndex == NSNotFound)
                return NO;
            if ((NSInteger)sourceIndex < idx)
                --idx;
            if ((NSInteger)sourceIndex != idx) {
                [itemNodes removeObjectAtIndex:sourceIndex];
                [itemNodes insertObject:draggedTemplate atIndex:idx];
            }
        }
        [self synchronizePrefs];
        [self updateUI];
        [outlineView selectRowIndexes:[NSIndexSet indexSetWithIndex:[outlineView rowForItem:draggedTemplate]] byExtendingSelection:NO];
        return YES;
    }
    return NO;
}

- (void)outlineView:(NSOutlineView *)ov concludeDragOperation:(NSDragOperation)operation {
    draggedTemplate = nil;
}

#pragma mark ToolTips and Context menu

- (void)menuNeedsUpdate:(NSMenu *)menu {
    if (menu == [outlineView menu]) {
        NSInteger row = [outlineView clickedRow];
        [menu removeAllItems];
        if (row != -1) {
            BDSKTemplate *item = [outlineView itemAtRow:row];
            if ([outlineView clickedColumn] == 0 && [item isLeaf]) {
                NSURL *theURL = [item representedFileURLNoUI];
                NSMenuItem *menuItem = nil;
            
                if(nil != theURL){
                    [menu addItemWithTitle:NSLocalizedString(@"Open With", @"Menu item title") andSubmenuOfApplicationsForURL:theURL];
                    
                    menuItem = [menu addItemWithTitle:NSLocalizedString(@"Reveal in Finder", @"Menu item title") action:@selector(revealInFinder:) keyEquivalent:@""];
                    [menuItem setTarget:self];
                    [menuItem setRepresentedObject:theURL];
                }
                
                menuItem = [menu addItemWithTitle:[NSLocalizedString(@"Choose File", @"Menu item title") stringByAppendingEllipsis] action:@selector(chooseFile:) keyEquivalent:@""];
                [menuItem setTarget:self];
                [menuItem setRepresentedObject:[NSNumber numberWithInteger:row]];
            }
        }
    }
}

- (BOOL)validateMenuItem:(NSMenuItem *)menuItem;
{
    SEL action = [menuItem action];
    BOOL validate = YES;
    if (@selector(revealInFinder:) == action || @selector(chooseFile:) == action) {
        if ([menuItem representedObject] == nil) {
            NSInteger row = [outlineView selectedRow];
            validate = row != -1 && [[outlineView itemAtRow:row] isLeaf];
        }
    }
    return validate;
}

- (IBAction)revealInFinder:(id)sender;
{
    NSURL *theURL = [sender representedObject];
    if (theURL == nil) {
        NSInteger row = [outlineView selectedRow];
        if (row >= 0)
            theURL = [[outlineView itemAtRow:row] representedFileURLNoUI];
    }
    if (theURL)
        [[NSWorkspace sharedWorkspace] activateFileViewerSelectingURLs:@[theURL]];
}

- (IBAction)chooseFile:(id)sender;
{
    NSNumber *rowNumber = [sender representedObject];
    NSInteger row = rowNumber ? [rowNumber integerValue] : [outlineView selectedRow];
    id item = row == -1 ? nil : [outlineView itemAtRow:row];
    
    NSOpenPanel *openPanel = [NSOpenPanel openPanel];
    [openPanel setCanChooseDirectories:YES];
    [openPanel setCanCreateDirectories:NO];
    [openPanel setPrompt:NSLocalizedString(@"Choose", @"Prompt for Choose panel")];
    // start the panel in the same directory as the item's existing path (may be nil)
    [openPanel setDirectoryURL:[[item representedFileURLNoUI] URLByDeletingLastPathComponent]];
    
    [openPanel beginSheetModalForWindow:[[self view] window] completionHandler:^(NSModalResponse result){
        NSURL *fileURL = [[openPanel URLs] lastObject];
        if(NSModalResponseOK == result && nil != fileURL){
            // this will set the name property
            [item setValue:fileURL forKey:BDSKTemplateFileURLKey];
        }
        [openPanel orderOut:nil];
        [self synchronizePrefs];
        [self updateUI];
    }];
}

@end
