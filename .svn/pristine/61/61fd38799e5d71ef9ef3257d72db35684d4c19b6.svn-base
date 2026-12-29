//
//  BDSKMacroWindowController.m
//  BibDesk
//
//  Created by Michael McCracken on 2/21/05.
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

#import "BDSKMacroWindowController.h"
#import "BDSKOwnerProtocol.h"
#import "BDSKComplexString.h"
#import "BDSKStringConstants.h"
#import "NSString_BDSKExtensions.h"
#import "BDSKBibTeXParser.h"
#import "BDSKGroup.h"
#import "BibItem.h"
#import "BDSKMacroResolver.h"
#import "BDSKComplexStringFormatter.h"
#import "NSWindowController_BDSKExtensions.h"
#import "BDSKTypeSelectHelper.h"
#import "BibDocument.h"
#import "BDSKMacro.h"
#import "BDSKGroupsArray.h"
#import "NSTableView_BDSKExtensions.h"
#import "NSPasteboard_BDSKExtensions.h"
#import "BDSKTypeManager.h"
#import "BDSKTouchBarButtonGroup.h"
#import "BDSKPublicationsArray.h"

#define BDSKMacroWindowFrameAutosaveName @"BDSKMacroWindow"

#define BDSKTouchBarItemIdentifierButtons @"edu.ucsd.mmccrack.bibdesk.touchbar-item.buttons"

#define MACRO_COLUMNID      @"macro"
#define DEFINITION_COLUMNID @"definition"

@implementation BDSKMacroWindowController

@synthesize arrayController, tableView, closeButton, addRemoveButton, macroResolver;

- (instancetype)initWithMacroResolver:(BDSKMacroResolver *)aMacroResolver {
    self = [super initWithWindow:nil];
    if (self) {
        macroResolver = aMacroResolver;
        
        // a shadow array to keep the macro keys of the document.
        macros = [[NSMutableArray alloc] initWithCapacity:5];
                
		tableCellFormatter = [[BDSKComplexStringFormatter alloc] initWithMacroResolver:aMacroResolver];
        
        isEditable = (macroResolver == [BDSKMacroResolver defaultMacroResolver] || [[macroResolver owner] isDocument]);
        
        [self reloadMacros];
        
        // register to listen for changes in the macros.
        // mostly used to correctly catch undo changes.
        if (aMacroResolver) {
            [[NSNotificationCenter defaultCenter] addObserver:self
                                                     selector:@selector(handleMacroChangedNotification:)
                                                         name:BDSKMacroDefinitionChangedNotification
                                                       object:aMacroResolver];
            if (aMacroResolver != [BDSKMacroResolver defaultMacroResolver]) {
                [[NSNotificationCenter defaultCenter] addObserver:self
                                                         selector:@selector(handleMacroChangedNotification:)
                                                             name:BDSKMacroDefinitionChangedNotification
                                                           object:[BDSKMacroResolver defaultMacroResolver]];
            }
            if (isEditable == NO) {
                [[NSNotificationCenter defaultCenter] addObserver:self
                                                         selector:@selector(handleGroupWillBeRemovedNotification:)
                                                             name:BDSKWillRemoveExternalGroupsNotification
                                                           object:nil];
            }
        }
    }
    return self;
}

- (instancetype)initWithWindow:(NSWindow *)window {
    return [self initWithMacroResolver:[BDSKMacroResolver defaultMacroResolver]];
}

- (void)dealloc{
    [tableView setDelegate:nil];
    [tableView setDataSource:nil];
}

- (NSString *)windowNibName {
    return @"MacroWindow";
}

- (void)updateButtons{
    [addRemoveButton setEnabled:isEditable forSegment:0];
    [addRemoveButton setEnabled:isEditable && [tableView numberOfSelectedRows] forSegment:1];
}

- (void)updateEditable {
    NSInteger column, row, nCols = [tableView numberOfColumns], nRows = [tableView numberOfRows];
    for (column = 0; column < nCols; column++) {
        for (row = 0; row < nRows; row++)
            [[[tableView viewAtColumn:column row:row makeIfNecessary:NO] textField] setEditable:isEditable];
    }
}

- (void)windowDidLoad{
    if ([[macroResolver owner] isDocument])
        [self setWindowFrameAutosaveNameOrCascade:BDSKMacroWindowFrameAutosaveName];
    
    NSSortDescriptor *sortDescriptor = [[NSSortDescriptor alloc] initWithKey:@"name" ascending:YES selector:@selector(caseInsensitiveCompare:)];
    [arrayController setSortDescriptors:@[sortDescriptor]];
    
    [tableView setDraggingSourceOperationMask:NSDragOperationCopy forLocal:YES];
    [tableView setDraggingSourceOperationMask:NSDragOperationCopy forLocal:NO];
    
    if (isEditable)
        [tableView registerForDraggedTypes:@[NSPasteboardTypeString, NSPasteboardTypeURL, NSPasteboardTypeFileURL, NSURLPboardType, NSFilenamesPboardType]];
    
    BDSKTypeSelectHelper *aTypeSelectHelper = [[BDSKTypeSelectHelper alloc] init];
    [aTypeSelectHelper setMatchesPrefix:NO];
    [tableView setTypeSelectHelper:aTypeSelectHelper];
    
    [self updateButtons];
}

- (NSString *)windowTitleForDocumentDisplayName:(NSString *)displayName{
    NSString *title = NSLocalizedString(@"Macros", @"title for macros window");
    NSString *subtitle = displayName;
    if ([[macroResolver owner] isDocument] == NO)
        subtitle = [(BDSKGroup *)[macroResolver owner] displayName];
    if ([NSString isEmptyString:subtitle] == NO) {
        if (@available(macOS 11.0, *))
            [[self window] setSubtitle:subtitle];
        else
            title = [NSString stringWithFormat:@"%@ %@ %@", title, [NSString emdashString], subtitle];
    }
    return title;
}

- (void)synchronizeWindowTitleWithDocumentName {
    [super synchronizeWindowTitleWithDocumentName];
    // clearing the proxy icon when this does not belong to the documen
    if ([[macroResolver owner] isDocument] == NO)
        [[self window] setRepresentedURL:nil];
}

- (void)windowWillClose:(NSNotification *)notification{
	if(NO == ![[self window] makeFirstResponder:[self window]])
        [[self window] endEditingFor:nil];
    if (macroResolver != [BDSKMacroResolver defaultMacroResolver])
        [tableView setTypeSelectHelper:nil];
}

// we want to have the same undoManager as our document, so we use this 
// NSWindow delegate method to return the doc's undomanager.
- (NSUndoManager *)windowWillReturnUndoManager:(NSWindow *)sender{
    return [macroResolver undoManager];
}

- (void)reloadMacros {
    NSMapTable *macroDefinitions = showAll ? [macroResolver allMacroDefinitions] : [macroResolver macroDefinitions];
    NSMutableArray *tmpMacros = [NSMutableArray arrayWithCapacity:[macroDefinitions count]];
    
    for (NSString *key in macroDefinitions) {
        BDSKMacroResolver *resolver = [macroResolver valueOfMacro:key] ? macroResolver : [BDSKMacroResolver defaultMacroResolver];
        BDSKMacro *macro = [[BDSKMacro alloc] initWithName:key macroResolver:resolver];
        [tmpMacros addObject:macro];
    }
    [self setMacros:tmpMacros];
    [arrayController rearrangeObjects];
    [tableView reloadData];
}

#pragma mark Accessors

- (NSArray *)macros {
    return macros;
}

- (void)setMacros:(NSArray *)newMacros {
    [macros setArray:newMacros];
}

- (NSUInteger)countOfMacros {
    return [macros count];
}

- (BDSKMacro *)objectInMacrosAtIndex:(NSUInteger)idx {
    return [macros objectAtIndex:idx];
}

- (void)insertObject:(BDSKMacro *)obj inMacrosAtIndex:(NSUInteger)idx {
    [macros insertObject:obj atIndex:idx];
}

- (void)removeObjectFromMacrosAtIndex:(NSUInteger)idx {
    [macros removeObjectAtIndex:idx];
}

- (void)replaceObjectInMacrosAtIndex:(NSUInteger)idx withObject:(BDSKMacro *)obj {
    [macros replaceObjectAtIndex:idx withObject:obj];
}

#pragma mark Notification handlers

- (void)handleGroupWillBeRemovedNotification:(NSNotification *)notif{
	NSArray *groups = [[notif userInfo] objectForKey:BDSKDocumentGroupsKey];
	
	if ([groups containsObject:[macroResolver owner]])
		[self close];
}

- (void)handleMacroChangedNotification:(NSNotification *)notif{
    NSDictionary *info = [notif userInfo];
    BDSKMacroResolver *sender = [notif object];
    if (showAll) {
        // this is complicated, as macros can shadow macros from the other resolver
        if (sender == macroResolver || sender == [BDSKMacroResolver defaultMacroResolver])
            [self reloadMacros];
    } else if (sender == macroResolver) {
        NSString *type = [info objectForKey:BDSKMacroResolverTypeKey];
        if ([type isEqualToString:BDSKMacroResolverAddType]) {
            NSString *key = [info objectForKey:BDSKMacroResolverMacroKey];
            BDSKMacro *macro = [[BDSKMacro alloc] initWithName:key macroResolver:macroResolver];
            [self insertObject:macro inMacrosAtIndex:[self countOfMacros]];
        } else if ([type isEqualToString:BDSKMacroResolverRemoveType]) {
            NSString *key = [info objectForKey:BDSKMacroResolverMacroKey];
            NSUInteger idx = [[macros valueForKeyPath:@"name.lowercaseString"] indexOfObject:[key lowercaseString]];
            BDSKASSERT(idx != NSNotFound);
            [self removeObjectFromMacrosAtIndex:idx];
        } else if ([type isEqualToString:BDSKMacroResolverRenameType]) {
            NSString *newKey = [info objectForKey:BDSKMacroResolverNewMacroKey];
            NSString *oldKey = [info objectForKey:BDSKMacroResolverOldMacroKey];
            NSUInteger idx = [[macros valueForKeyPath:@"name.lowercaseString"] indexOfObject:[oldKey lowercaseString]];
            BDSKMacro *macro = [[BDSKMacro alloc] initWithName:newKey macroResolver:macroResolver];
            BDSKASSERT(idx != NSNotFound);
            [self replaceObjectInMacrosAtIndex:idx withObject:macro];
        } else if ([type isEqualToString:BDSKMacroResolverSetType]) {
            [self reloadMacros];
        }
        [arrayController rearrangeObjects];
        [tableView reloadData];
    }
}

#pragma mark Actions

- (IBAction)addRemoveMacro:(id)sender{
    if (sender && [sender selectedSegment] == 0) { // add
        
        BDSKASSERT(isEditable);
        NSMapTable *macroDefinitions = [macroResolver macroDefinitions];
        // find a unique new macro key
        NSInteger i = 0;
        NSString *newKey = @"macro";
        while([macroDefinitions objectForKey:newKey] != nil)
            newKey = [NSString stringWithFormat:@"macro%ld", (long)++i];
        
        [macroResolver setMacro:newKey toValue:@"definition"];
        [[[self window] undoManager] setActionName:NSLocalizedString(@"Add Macro", @"Undo action name")];
        
        NSUInteger row = [[[arrayController arrangedObjects] valueForKey:@"name"] indexOfObject:newKey];
        [tableView selectRowIndexes:[NSIndexSet indexSetWithIndex:row] byExtendingSelection:NO];
        [tableView editColumn:0 row:row withEvent:nil select:YES];
        
    } else { // remove
        
        BDSKASSERT(isEditable);
        NSArray *macrosToRemove = [[[arrayController arrangedObjects] objectsAtIndexes:[tableView selectedRowIndexes]] valueForKey:@"name"];
        for (NSString *key in macrosToRemove) {
            [macroResolver setMacro:key toValue:nil];
            [[[self window] undoManager] setActionName:NSLocalizedString(@"Delete Macro", @"Undo action name")];
        }
        
    }
}

- (void)showWindow:(id)sender{
    [tableView reloadData];
    [closeButton setKeyEquivalent:@""];
    
    [super showWindow:sender];
}

- (void)beginSheetModalForWindow:(NSWindow *)window completionHandler:(void (^)(NSModalResponse result))handler {
    [self window]; // make sure we loaded the nib
    [tableView reloadData];
    [closeButton setKeyEquivalent:@"\E"];
    
    [super beginSheetModalForWindow:window completionHandler:handler];
}

- (IBAction)closeAction:(id)sender{
	if ([[self window] isSheet]) {
		[self windowWillClose:nil];
        [self dismiss:sender];
	} else {
		[[self window] performClose:sender];
	}
}

- (IBAction)search:(id)sender {
    NSString *string = [sender stringValue];
    NSPredicate *predicate = nil;
    if ([NSString isEmptyString:string] == NO)
        predicate = [NSPredicate predicateWithFormat:@"(name CONTAINS[cd] %@) OR (value CONTAINS[cd] %@)", string, string];
    
    isEditable = showAll == NO && predicate == nil && (macroResolver == [BDSKMacroResolver defaultMacroResolver] || [[macroResolver owner] isDocument]);
    
    [self updateButtons];
    [self updateEditable];
    
    [arrayController setFilterPredicate:predicate];
    [tableView reloadData];
}

- (IBAction)changeShowAll:(id)sender{
    showAll = [sender state] == NSControlStateValueOn;
    isEditable = showAll == NO && [arrayController filterPredicate] == nil && (macroResolver == [BDSKMacroResolver defaultMacroResolver] || [[macroResolver owner] isDocument]);
    
    [self updateButtons];
    [self updateEditable];
    [self reloadMacros];
}

- (IBAction)changeMacro:(id)sender {
    NSUndoManager *undoMan = [[self window] undoManager];
    if ([undoMan isUndoing] || [undoMan isRedoing]) return;
    
    NSInteger row = [tableView rowForView:sender];
    NSArray *arrangedMacros = [arrayController arrangedObjects];
    NSParameterAssert(row >= 0 && row < (NSInteger)[arrangedMacros count]);
    NSMapTable *macroDefinitions = [macroResolver macroDefinitions];
    BDSKMacro *macro = [arrangedMacros objectAtIndex:row];
    NSString *key = [macro name];
    NSString *object = [sender objectValue];
    
    // do nothing if there was no change.
    if ([key isEqualToString:object] || row == -1)
        return;
    
    NSIndexSet *rowIndexes = [NSIndexSet indexSetWithIndex:row];
    NSIndexSet *columnIndexes = [NSIndexSet indexSetWithIndex:0];
    
    if ([object isEqualToString:@""]) {
        
        [tableView reloadDataForRowIndexes:rowIndexes columnIndexes:columnIndexes];
        [tableView selectRowIndexes:rowIndexes byExtendingSelection:NO];
        [tableView editColumn:0 row:row withEvent:nil select:YES];
        
        NSAlert *alert = [[NSAlert alloc] init];
        [alert setMessageText:NSLocalizedString(@"Empty Macro", @"Message in alert dialog when entering empty macro key")];
        [alert setInformativeText:NSLocalizedString(@"The macro can not be empty.", @"Informative text in alert dialog when entering empty macro key")];
        [alert beginSheetModalForWindow:[self window] completionHandler:NULL];
        
    } else if ([macroDefinitions objectForKey:object]) {
        
        [tableView reloadDataForRowIndexes:rowIndexes columnIndexes:columnIndexes];
        [tableView selectRowIndexes:rowIndexes byExtendingSelection:NO];
        [tableView editColumn:0 row:row withEvent:nil select:YES];
        
        NSAlert *alert = [[NSAlert alloc] init];
        [alert setMessageText:NSLocalizedString(@"Duplicate Macro", @"Message in alert dialog when entering duplicate macro key")];
        [alert setInformativeText:NSLocalizedString(@"The macro key must be unique.", @"Informative text in alert dialog when entering duplicate macro key")];
        [alert beginSheetModalForWindow:[self window] completionHandler:NULL];
        
    } else if ([macroResolver string:[macroDefinitions objectForKey:key] dependsOnMacro:object]) {
        
        [tableView reloadDataForRowIndexes:rowIndexes columnIndexes:columnIndexes];
        [tableView selectRowIndexes:rowIndexes byExtendingSelection:NO];
        [tableView editColumn:0 row:row withEvent:nil select:YES];
        
        NSAlert *alert = [[NSAlert alloc] init];
        [alert setMessageText:NSLocalizedString(@"Circular Macro", @"Message in alert dialog when entering macro with circular definition")];
        [alert setInformativeText:NSLocalizedString(@"The macro you try to define would lead to a circular definition.", @"Informative text in alert dialog")];
        [alert beginSheetModalForWindow:[self window] completionHandler:NULL];
        
    } else {
        
        [macroResolver changeMacro:key to:object];

        // Rearranging objects will likely move the row we just edited (bug #1859542), so find this macro and edit its value instead of some random macro's value.  Using [[arrayController arrangedObjects] indexOfObject:macro] won't work because the notification handler just replaced it with another object (so that's probably a garbage pointer now, as well).
        NSUInteger newRow = [[[arrayController arrangedObjects] valueForKeyPath:@"name.lowercaseString"] indexOfObject:[object lowercaseString]];
        if (NSNotFound != newRow) {
            [tableView selectRowIndexes:[NSIndexSet indexSetWithIndex:newRow] byExtendingSelection:YES];
            [tableView editColumn:1 row:newRow withEvent:nil select:YES];
        }
        
        [undoMan setActionName:NSLocalizedString(@"Change Macro Key", @"Undo action name")];
    }
}

- (IBAction)changeDefinition:(id)sender {
    NSUndoManager *undoMan = [[self window] undoManager];
    if ([undoMan isUndoing] || [undoMan isRedoing]) return;
    
    NSInteger row = [tableView rowForView:sender];
    if (row == -1)
        return;
    
    NSArray *arrangedMacros = [arrayController arrangedObjects];
    NSParameterAssert(row >= 0 && row < (NSInteger)[arrangedMacros count]);
    NSMapTable *macroDefinitions = [macroResolver macroDefinitions];
    BDSKMacro *macro = [arrangedMacros objectAtIndex:row];
    NSString *key = [macro name];
    NSString *object = [sender objectValue];
    
    // do nothing if there was no change.
    if ([[macroDefinitions objectForKey:key] isEqualAsComplexString:object])
        return;
    
    if ([macroResolver string:object dependsOnMacro:key]) {
        
        NSIndexSet *rowIndexes = [NSIndexSet indexSetWithIndex:row];
        NSIndexSet *columnIndexes = [NSIndexSet indexSetWithIndex:1];
        [tableView reloadDataForRowIndexes:rowIndexes columnIndexes:columnIndexes];
        [tableView selectRowIndexes:rowIndexes byExtendingSelection:NO];
        [tableView editColumn:0 row:row withEvent:nil select:YES];
        
        NSAlert *alert = [[NSAlert alloc] init];
        [alert setMessageText:NSLocalizedString(@"Circular Macro", @"Message in alert dialog when entering macro with circular definition")];
        [alert setInformativeText:NSLocalizedString(@"The macro you try to define would lead to a circular definition.", @"Informative text in alert dialog")];
        [alert beginSheetModalForWindow:[self window] completionHandler:NULL];
        
    } else {
        
        [macroResolver setMacro:key toValue:object];
        
        [undoMan setActionName:NSLocalizedString(@"Change Macro Definition", @"Undo action name")];
        
    }
}

#pragma mark Macro editing

- (IBAction)editSelectedFieldAsRawBibTeX:(id)sender{
    NSInteger row = [tableView selectedRow];
    if (row == -1 || [tableCellFormatter editAsComplexString])
        return;
    if ([tableView editedTextRow] != -1 && NO == [[self window] makeFirstResponder:nil]) {
        NSBeep();
        return;
    }
    [tableCellFormatter setEditAsComplexString:YES];
    [tableView editColumn:1 row:row withEvent:nil select:YES];
}

- (BOOL)validateMenuItem:(NSMenuItem *)menuItem {
    if ([menuItem action] == @selector(editSelectedFieldAsRawBibTeX:)) {
        if ([tableCellFormatter editAsComplexString] || [tableView numberOfSelectedRows] != 1)
            return NO;
        NSInteger row = [tableView selectedRow];
        if (row == -1 )
            return NO;
        NSString *field = [[[arrayController arrangedObjects] objectAtIndex:row] name];
        return ([field
            isEqualToString:BDSKCrossrefString] == NO && [field isCitationField] == NO);
    } else if ([[BDSKMacroWindowController superclass] instanceMethodForSelector:_cmd]) {
        return [super validateMenuItem:menuItem];
    } else {
        return YES;
    }
}

#pragma mark NSControl text delegate

- (void)controlTextDidEndEditing:(NSNotification *)notification {
    if ([tableView columnForView:[notification object]] == 1)
        [tableCellFormatter setEditAsComplexString:NO];
}

- (BOOL)control:(NSControl *)control textView:(NSTextView *)textView doCommandBySelector:(SEL)commandSelector {
    if (commandSelector == @selector(cancelOperation:) && [tableView columnForView:control] == 1)
        [tableCellFormatter setEditAsComplexString:NO];
    return NO;
}

#pragma mark NSTableView datasource methods

- (NSInteger)numberOfRowsInTableView:(NSTableView *)tv{
    return [[arrayController arrangedObjects] count];
}

#pragma mark || dragging operations

// this is also called from the copy: action defined in BDSKTableView
- (BOOL)tableView:(NSTableView *)tv writeRowsWithIndexes:(NSIndexSet *)rowIndexes toPasteboard:(NSPasteboard *)pboard{
    NSMutableString *pboardStr = [NSMutableString string];
    NSArray *arrangedMacros = [arrayController arrangedObjects];
    
    [rowIndexes enumerateIndexesUsingBlock:^(NSUInteger row, BOOL *stop){
        BDSKMacro *macro = [arrangedMacros objectAtIndex:row];
        [pboardStr appendStrings:@"@string{", [macro name], @" = ", [macro bibTeXString], @"}\n", nil];
    }];
    
    [pboard clearContents];
    
    return [pboard writeObjects:@[pboardStr]];
    
}

- (NSDragOperation)tableView:(NSTableView*)tv validateDrop:(id <NSDraggingInfo>)info proposedRow:(NSInteger)row proposedDropOperation:(NSTableViewDropOperation)op{
    if (isEditable == NO) {
        return NSDragOperationNone;    
    } else if ([info draggingSource]) {
        if([[info draggingSource] isEqual:tableView])
        {
            // can't copy onto same table
            return NSDragOperationNone;
        }
        [tv setDropRow:-1 dropOperation:NSTableViewDropOn];
        return NSDragOperationCopy;    
    }else{
        //it's not from me
        [tv setDropRow:-1 dropOperation:NSTableViewDropOn];
        return NSDragOperationEvery; // if it's not from me, copying is OK
    }
}

- (BOOL)tableView:(NSTableView *)tv acceptDrop:(id <NSDraggingInfo> )info row:(NSInteger)row dropOperation:(NSTableViewDropOperation)op{
    NSPasteboard *pboard = [info draggingPasteboard];
    NSArray *fileURLs = [pboard readFileURLsOfTypes:nil];
    BOOL success = NO;
    
    if ([fileURLs count] > 0) {
        NSFileManager *fm = [NSFileManager defaultManager];
        
        for (NSURL *aURL in fileURLs) {
            NSURL *fileURL = [aURL URLByStandardizingPath];
            NSString *extension = [fileURL pathExtension];
            if ([fm fileExistsAtPath:[fileURL path]] == NO ||
                ([extension isCaseInsensitiveEqual:@"bib"] == NO && [extension isCaseInsensitiveEqual:@"bst"] == NO))
                continue;
            NSString *fileStr = [NSString stringWithContentsOfURL:fileURL guessedEncoding:0];
            if (fileStr != nil)
                success = success || [self addMacrosFromBibTeXString:fileStr];
        }
    } else {
        NSArray *strings = [pboard readObjectsForClasses:@[[NSString class]] options:@{}];
        if ([strings count] > 0)
            success = [self addMacrosFromBibTeXString:[strings objectAtIndex:0]];
    }
    return success;
}

#pragma mark OA extensions

// called from tableView insertNewline: action defined in BDSKTableView
- (void)tableViewInsertNewline:(NSTableView *)tv {
    if(isEditable && [tableView numberOfSelectedRows] == 1)
        [tableView editColumn:0 row:[tableView selectedRow] withEvent:nil select:YES];
}

// called from tableView paste: action defined in BDSKTableView
- (void)tableView:(NSTableView *)tv pasteFromPasteboard:(NSPasteboard *)pboard{
    if(isEditable) {
        NSArray *strings = [pboard readObjectsForClasses:@[[NSString class]] options:@{}];
        if ([strings count] > 0)
            [self addMacrosFromBibTeXString:[strings objectAtIndex:0]];
    }
}

- (BOOL)tableViewCanPasteFromPasteboard:(NSTableView *)tv {
    return isEditable;
}

// called from tableView delete: action defined in BDSKTableView
- (void)tableView:(NSTableView *)tv deleteRowsWithIndexes:(NSIndexSet *)rowIndexes{
	if (isEditable)
        [self addRemoveMacro:nil];
}

- (BOOL)tableView:(NSTableView *)tv canDeleteRowsWithIndexes:(NSIndexSet *)rowIndexes {
    return isEditable;
}

#pragma mark NSTableView delegate methods

- (NSView *)tableView:(NSTableView *)tv viewForTableColumn:(NSTableColumn *)tableColumn row:(NSInteger)row {
    NSString *identifier = [tableColumn identifier];
    NSTableCellView *view = [tv makeViewWithIdentifier:identifier owner:self];
    BDSKMacro *macro = [[arrayController arrangedObjects] objectAtIndex:row];
    NSString *value = nil;
    NSTextField *textField = [view textField];
    if ([identifier isEqualToString:MACRO_COLUMNID]) {
        value = [macro name];
    } else {
        value = [macro value];
        [textField setFormatter:tableCellFormatter];
    }
    [textField setObjectValue:value];
    [textField setEditable:isEditable];
    return view;
}

- (void)tableViewSelectionDidChange:(NSNotification *)aNotification{
    [self updateButtons];
}

- (void)tableView:(NSTableView *)tv didClickTableColumn:(NSTableColumn *)tableColumn{
    NSSortDescriptor *sortDescriptor = [[arrayController sortDescriptors] lastObject];
    
    NSString *oldKey = [sortDescriptor key];
    NSString *newKey = [[tableColumn identifier] isEqualToString:MACRO_COLUMNID] ? @"name" : @"value";
    
    if ([newKey isEqualToString:oldKey])
        sortDescriptor = [sortDescriptor reversedSortDescriptor];
    else
       sortDescriptor = [[NSSortDescriptor alloc] initWithKey:newKey ascending:YES selector:@selector(caseInsensitiveCompare:)];
    [arrayController setSortDescriptors:@[sortDescriptor]];
    
    if ([newKey isEqualToString:oldKey] == NO)
        [tableView setIndicatorImage:nil inTableColumn:[tableView highlightedTableColumn]];
    [tableView setHighlightedTableColumn:tableColumn]; 
    [tableView setIndicatorImageForAscending:[sortDescriptor ascending] inTableColumn:tableColumn];
    
    [arrayController rearrangeObjects];
    [tableView reloadData];
}

- (NSArray *)tableView:(NSTableView *)tv typeSelectHelperSelectionStrings:(BDSKTypeSelectHelper *)aTypeSelectHelper {
    return [arrayController arrangedObjects];
}

#pragma mark Support

- (BOOL)addMacrosFromBibTeXString:(NSString *)aString{
    BOOL hadCircular = NO;
    NSMutableDictionary *defs = [NSMutableDictionary dictionary];
    
    if([aString rangeOfString:@"@string" options:NSCaseInsensitiveSearch].location != NSNotFound)
        [defs addEntriesFromDictionary:[BDSKBibTeXParser macrosFromBibTeXString:aString macroResolver:macroResolver]];
            
    if([aString rangeOfString:@"MACRO" options:NSCaseInsensitiveSearch].location != NSNotFound)
        [defs addEntriesFromDictionary:[BDSKBibTeXParser macrosFromBibTeXStyle:aString macroResolver:macroResolver]]; // in case these are style defs

    if ([defs count] == 0)
        return NO;
    
    NSString *macroString;
    
    for (NSString *macroKey in defs) {
        macroString = [defs objectForKey:macroKey];
		if([macroResolver string:macroString dependsOnMacro:macroKey] == NO)
            [(BDSKMacroResolver *)macroResolver setMacro:macroKey toValue:macroString];
		else
            hadCircular = YES;
        [[[self window] undoManager] setActionName:NSLocalizedString(@"Change Macro Definition", @"Undo action name")];
    }
    
    if(hadCircular){
        NSAlert *alert = [[NSAlert alloc] init];
        [alert setMessageText:NSLocalizedString(@"Circular Macros", @"Message in alert dialog when entering macro with circular definition")];
        [alert setInformativeText:NSLocalizedString(@"Some macros you tried to add would lead to circular definitions and were ignored.", @"Informative text in alert dialog")];
        [alert beginSheetModalForWindow:[self window] completionHandler:NULL];
    }
    return YES;
}

- (void)replaceEveryOccurrenceOfMacroKey:(NSString *)oldKey withKey:(NSString *)newKey{
	NSString *findStr = [NSString stringWithBibTeXString:oldKey macroResolver:macroResolver error:NULL];
	NSString *replStr = [NSString stringWithBibTeXString:newKey macroResolver:macroResolver error:NULL];
    NSArray *docs = [macroResolver isEqual:[BDSKMacroResolver defaultMacroResolver]] ? [NSApp orderedDocuments] : @[[macroResolver owner]];
    NSUInteger numRepl;
    NSString *oldValue;
    NSString *newValue;
    
    for (BibDocument *doc in docs) {
        for (BibItem *pub in [doc publications]) {
            for (NSString *field in [pub allFieldNames]) {
                oldValue = [pub valueOfField:field inherit:NO];
                if ([oldValue isComplex]) {
                    newValue = [oldValue stringByReplacingOccurrencesOfString:findStr withString:replStr options:NSCaseInsensitiveSearch replacements:&numRepl];
                    if (numRepl > 0)
                        [pub setField:field toValue:newValue];
                }
            }
        }
    }
}

#pragma mark Touch Bar

- (NSTouchBar *)makeTouchBar {
    NSTouchBar *touchBar = [[NSTouchBar alloc] init];
    [touchBar setDelegate:self];
    [touchBar setDefaultItemIdentifiers:@[NSTouchBarItemIdentifierFlexibleSpace, BDSKTouchBarItemIdentifierButtons, NSTouchBarItemIdentifierFixedSpaceLarge]];
    return touchBar;
}

- (NSTouchBarItem *)touchBar:(NSTouchBar *)aTouchBar makeItemForIdentifier:(NSString *)identifier {
    NSCustomTouchBarItem *item = nil;
    if ([identifier isEqualToString:BDSKTouchBarItemIdentifierButtons]) {
        item = [[NSCustomTouchBarItem alloc] initWithIdentifier:identifier];
        [(NSCustomTouchBarItem *)item setViewController:[[BDSKTouchBarButtonGroup alloc] initByReferencingButtons:@[closeButton]]];
    }
    return item;
}

@end

@implementation MacroKeyFormatter

- (NSString *)stringForObjectValue:(id)obj{
    return obj;
}

- (NSAttributedString *)attributedStringForObjectValue:(id)obj withDefaultAttributes:(NSDictionary *)attrs{
    // NSLog(@"attributed string for obj");
    return [[NSAttributedString alloc] initWithString:[self stringForObjectValue:obj] attributes:attrs];
}

- (BOOL)getObjectValue:(id *)obj forString:(NSString *)string errorDescription:(NSString **)error{
    *obj = string;
    return YES;
}

- (BOOL)isPartialStringValid:(NSString **)partialStringPtr proposedSelectedRange:(NSRangePointer)proposedSelRangePtr originalString:(NSString *)origString originalSelectedRange:(NSRange)origSelRange errorDescription:(NSString **)error{
    NSCharacterSet *invalidMacroCharSet = [[BDSKTypeManager sharedManager] invalidFieldNameCharacterSet];
	NSString *partialString = *partialStringPtr;
    
    if( [partialString rangeOfCharacterFromSet:invalidMacroCharSet].length ||
	    ([partialString length] && 
		 [[NSCharacterSet decimalDigitCharacterSet] characterIsMember:[partialString characterAtIndex:0]]) ){
        return NO;
    }
	*partialStringPtr = [partialString lowercaseString];
    return [*partialStringPtr isEqualToString:partialString];
}

@end
