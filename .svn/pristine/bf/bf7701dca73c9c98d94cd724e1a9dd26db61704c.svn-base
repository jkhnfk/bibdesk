//
//  BDSKTypeInfoEditor.m
//  BibDesk
//
//  Created by Christiaan Hofman on 5/4/05.
/*
 This software is Copyright (c) 2005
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

#import "BDSKTypeInfoEditor.h"
#import "BDSKFieldNameFormatter.h"
#import "BDSKTypeNameFormatter.h"
#import "BDSKTypeManager.h"
#import "NSString_BDSKExtensions.h"
#import "NSWindowController_BDSKExtensions.h"
#import "BDSKTouchBarButtonGroup.h"

#define REQUIRED_KEY @"required"
#define OPTIONAL_KEY @"optional"

#define BDSKPasteboardTypeInfoRows @"edu.ucsd.mmccrack.bibdesk.pasteboard.type-info-rows"
#define BDSKPasteboardTypeInfo     @"edu.ucsd.mmccrack.bibdesk.pasteboard.type-info"

#define BDSKTouchBarItemIdentifierButtons @"edu.ucsd.mmccrack.bibdesk.touchbar-item.buttons"

static BDSKTypeInfoEditor *sharedTypeInfoEditor;

@implementation BDSKTypeInfoEditor

@synthesize typeTableView, requiredTableView, optionalTableView, addRemoveTypeButton, addRemoveRequiredButton, addRemoveOptionalButton, revertCurrentToDefaultButton, revertAllToDefaultButton, canEditDefaultTypesButton, okButton, cancelButton, currentType;

+ (BDSKTypeInfoEditor *)sharedTypeInfoEditor{
    if (sharedTypeInfoEditor == nil) 
        sharedTypeInfoEditor = [[BDSKTypeInfoEditor alloc] init];
    return sharedTypeInfoEditor;
}

- (instancetype)initWithWindow:(NSWindow *)window
{
    BDSKPRECONDITION(sharedTypeInfoEditor == nil);
    self = [super initWithWindow:nil];
    if (self) {
        canEditDefaultTypes = NO;
        
		fieldsForTypesDict = [[NSMutableDictionary alloc] init];
		types = [[NSMutableArray alloc] init];
		[self revertTypes]; // this loads the current typeInfo from BDSKTypeManager
    }
    return self;
}

- (NSString *)windowNibName {
    return @"BDSKTypeInfoEditor";
}

- (void)windowDidLoad
{
    // we want to be able to reorder the items
	[typeTableView registerForDraggedTypes:@[BDSKPasteboardTypeInfoRows]];
    [requiredTableView registerForDraggedTypes:@[BDSKPasteboardTypeInfoRows]];
    [optionalTableView registerForDraggedTypes:@[BDSKPasteboardTypeInfoRows]];
	
    [typeTableView sizeToFit];
    [requiredTableView sizeToFit];
    [optionalTableView sizeToFit];
    
    [canEditDefaultTypesButton setState:canEditDefaultTypes ? NSControlStateValueOn : NSControlStateValueOff];
    
	[typeTableView reloadData];
	[requiredTableView reloadData];
	[optionalTableView reloadData];
	
	[self updateButtons];
}

- (void)commitWhenEditingTableView:(NSTableView *)tableView {
    NSWindow *window = [self window];
    id firstResponder = [window firstResponder];
    if ([firstResponder isKindOfClass:[NSTextView class]] && -1 != [tableView rowForView:firstResponder])
        [window makeFirstResponder:nil];
}

- (void)abortEditing {
    NSWindow *window = [self window];
    id firstResponder = [window firstResponder];
    if ([firstResponder isKindOfClass:[NSTextView class]] && [[firstResponder delegate] isKindOfClass:[NSTextField class]])
        [(NSTextField *)[firstResponder delegate] abortEditing];
}

- (void)revertTypes {
    BDSKTypeManager *btm = [BDSKTypeManager sharedManager];
    NSMutableDictionary *fieldsDict = [NSMutableDictionary dictionaryWithCapacity:2];
    
    [self abortEditing];
    
    [types removeAllObjects];
    [fieldsForTypesDict removeAllObjects];
    for (NSString *type in [btm types]) {
        [fieldsDict setObject:[btm requiredFieldsForType:type] forKey:REQUIRED_KEY];
        [fieldsDict setObject:[btm optionalFieldsForType:type] forKey:OPTIONAL_KEY];
        [self addType:type withFields:fieldsDict];
    }
    [types sortUsingSelector:@selector(compare:)];
    
    [typeTableView reloadData];
    [self setCurrentType:nil];
    
    [self setDocumentEdited:NO];
}

# pragma mark Accessors

- (void)insertType:(NSString *)newType withFields:(NSDictionary *)fieldsDict atIndex:(NSUInteger)idx {
	[types insertObject:newType atIndex:idx];
	
	// create mutable containers for the fields
	NSMutableArray *requiredFields;
	NSMutableArray *optionalFields;
	
	if (fieldsDict) {
		requiredFields = [NSMutableArray arrayWithArray:[fieldsDict objectForKey:REQUIRED_KEY]];
		optionalFields = [NSMutableArray arrayWithArray:[fieldsDict objectForKey:OPTIONAL_KEY]];
	} else {
		requiredFields = [NSMutableArray arrayWithCapacity:1];
		optionalFields = [NSMutableArray arrayWithCapacity:1];
	}
	NSMutableDictionary *newDict = [NSMutableDictionary dictionaryWithObjectsAndKeys: requiredFields, REQUIRED_KEY, optionalFields, OPTIONAL_KEY, nil];
	[fieldsForTypesDict setObject:newDict forKey:newType];
}

- (void)addType:(NSString *)newType withFields:(NSDictionary *)fieldsDict {
    [self insertType:newType withFields:fieldsDict atIndex:[types count]];
}

- (void)setCurrentType:(NSString *)newCurrentType {
    if (currentType == nil || ![currentType isEqualToString:newCurrentType]) {
        
        [self commitWhenEditingTableView:requiredTableView];
        [self commitWhenEditingTableView:optionalTableView];
        
        currentType = [newCurrentType copy];
		
		if (currentType) {
            NSDictionary *defaultFieldsDict = [[[BDSKTypeManager sharedManager] defaultFieldsForTypes] objectForKey:currentType];
			currentRequiredFields = [[fieldsForTypesDict objectForKey:currentType] objectForKey:REQUIRED_KEY];
			currentOptionalFields = [[fieldsForTypesDict objectForKey:currentType] objectForKey:OPTIONAL_KEY]; 
			currentDefaultRequiredFields = [defaultFieldsDict objectForKey:REQUIRED_KEY];
			currentDefaultOptionalFields = [defaultFieldsDict objectForKey:OPTIONAL_KEY];
		} else {
			currentRequiredFields = nil;
			currentOptionalFields = nil;
			currentDefaultRequiredFields = nil;
			currentDefaultOptionalFields = nil;
		}
		
		[requiredTableView reloadData];
		[optionalTableView reloadData];
		
		[self updateButtons];
    }
}

#pragma mark Actions

- (IBAction)dismiss:(id)sender {
    [[self window] makeFirstResponder:nil]; // commit edit before saving
	
    if ([sender tag] == NSModalResponseOK) {
        [[BDSKTypeManager sharedManager] updateUserTypes:types andFields:fieldsForTypesDict];
        [self setDocumentEdited:NO];
    } else {
        [self revertTypes];
    }
	
    [super dismiss:sender];
}

- (IBAction)addRemoveType:(id)sender {
    [self commitWhenEditingTableView:typeTableView];
    if ([sender selectedSegment] == 0) { // add
        
        NSString *newType = @"new-type";
        NSInteger i = 0;
        while ([types containsObject:newType]) {
            newType = [NSString stringWithFormat:@"new-type-%ld", (long)++i];
        }
        [self addType:newType withFields:nil];
        
        [typeTableView reloadData];
        
        NSInteger row = [types indexOfObject:newType];
        [typeTableView selectRowIndexes:[NSIndexSet indexSetWithIndex:row] byExtendingSelection:NO];
        [typeTableView editColumn:0 row:row withEvent:nil select:YES];
        
    } else { // remove
        
        NSIndexSet *indexesToRemove = [typeTableView selectedRowIndexes];
        NSArray *typesToRemove = [types objectsAtIndexes:indexesToRemove];
        
        // make sure we stop editing
        [[self window] makeFirstResponder:typeTableView];
        
        [types removeObjectsAtIndexes:indexesToRemove];
        [fieldsForTypesDict removeObjectsForKeys:typesToRemove];
        
        [typeTableView reloadData];
        [typeTableView deselectAll:nil];
        
    }
    
    [self setDocumentEdited:YES];
}

- (IBAction)addRemoveRequired:(id)sender {
    [self commitWhenEditingTableView:requiredTableView];
    if ([sender selectedSegment] == 0) { // add
        
        NSString *newField = @"New-Field";
        NSInteger i = 0;
        while ([currentRequiredFields containsObject:newField]) {
            newField = [NSString stringWithFormat:@"New-Field-%ld", (long)++i];
        }
        [currentRequiredFields addObject:newField];
        
        [requiredTableView reloadData];
        
        NSInteger row = [currentRequiredFields indexOfObject:newField];
        [requiredTableView selectRowIndexes:[NSIndexSet indexSetWithIndex:row] byExtendingSelection:NO];
        [requiredTableView editColumn:0 row:row withEvent:nil select:YES];
        
    } else { // remove
        
        NSIndexSet *indexesToRemove = [requiredTableView selectedRowIndexes];
        
        // make sure we stop editing
        [[self window] makeFirstResponder:requiredTableView];
        
        [currentRequiredFields removeObjectsAtIndexes:indexesToRemove];
        
        [requiredTableView reloadData];
        [requiredTableView deselectAll:nil];
        
    }
    
    [self setDocumentEdited:YES];
}

- (IBAction)addRemoveOptional:(id)sender {
    [self commitWhenEditingTableView:optionalTableView];
    if ([sender selectedSegment] == 0) { // add
        
        NSString *newField = @"New-Field";
        NSInteger i = 0;
        while ([currentOptionalFields containsObject:newField]) {
            newField = [NSString stringWithFormat:@"New-Field-%ld", (long)++i];
        }
        [currentOptionalFields addObject:newField];
        
        [optionalTableView reloadData];
        
        NSInteger row = [currentOptionalFields indexOfObject:newField];
        [optionalTableView selectRowIndexes:[NSIndexSet indexSetWithIndex:row] byExtendingSelection:NO];
        [optionalTableView editColumn:0 row:row withEvent:nil select:YES];
        
    } else { // remove
        
        NSIndexSet *indexesToRemove = [optionalTableView selectedRowIndexes];
        
        // make sure we stop editing
        [[self window] makeFirstResponder:optionalTableView];

        [currentOptionalFields removeObjectsAtIndexes:indexesToRemove];
        
        [optionalTableView reloadData];
        [optionalTableView deselectAll:nil];
        
    }
    
    [self setDocumentEdited:YES];
}

- (IBAction)revertCurrentToDefault:(id)sender {
	if (currentType == nil) 
		return;
	
	// make sure we stop editing
	[self abortEditing];
	
	[currentRequiredFields removeAllObjects];
	[currentRequiredFields addObjectsFromArray:currentDefaultRequiredFields];
	[currentOptionalFields removeAllObjects];
	[currentOptionalFields addObjectsFromArray:currentDefaultOptionalFields];
	
	[requiredTableView reloadData];
	[optionalTableView reloadData];
	
	[self setDocumentEdited:YES];
}

- (IBAction)revertAllToDefault:(id)sender {
	// make sure we stop editing
	[[self window] makeFirstResponder:nil];
	
	[fieldsForTypesDict removeAllObjects];
	[types removeAllObjects];
    NSDictionary *defaultFieldsForTypesDict = [[BDSKTypeManager sharedManager] defaultFieldsForTypes];
    NSArray *defaultTypes = [[BDSKTypeManager sharedManager] defaultTypes];
	for (NSString *type in defaultTypes)
		[self addType:type withFields:[defaultFieldsForTypesDict objectForKey:type]];
	[types sortUsingSelector:@selector(compare:)];
	[typeTableView reloadData];
	[self setCurrentType:nil];
	
	[self setDocumentEdited:YES];
}

- (void)doChangeCanEditDefaultTypes:(BOOL)canEdit {
    canEditDefaultTypes = canEdit;
    [canEditDefaultTypesButton setState:canEditDefaultTypes ? NSControlStateValueOn : NSControlStateValueOff];
    
    for (NSTableView *tv in @[typeTableView, requiredTableView, optionalTableView]) {
        NSUInteger row, numRows = [tv numberOfRows];
        for (row = 0; row < numRows; row++) {
            NSTextField *textField = [[tv viewAtColumn:0 row:row makeIfNecessary:NO] textField];
            if (tv == typeTableView)
                [textField setEnabled:[self canEditType:[textField stringValue]]];
            else
                [textField setEnabled:[self canEditField:[textField stringValue]]];
        }
    }
    
	[self updateButtons];
}

- (IBAction)changeCanEditDefaultTypes:(id)sender {
    if ([sender state] == NSControlStateValueOn) {
        NSAlert *alert = [[NSAlert alloc] init];
        [alert setMessageText:NSLocalizedString(@"Are you sure you want to edit default types?", @"Message in alert dialog")];
        [alert setInformativeText:NSLocalizedString(@"Changing the default bibtex types and fields can give misleading information.", @"Informative text in alert dialog")];
        [alert addButtonWithTitle:NSLocalizedString(@"OK", @"Button title")];
        [alert addButtonWithTitle:NSLocalizedString(@"Cancel", @"Button title")];
        [alert beginSheetModalForWindow:[self window] completionHandler:^(NSModalResponse returnCode){
            [self doChangeCanEditDefaultTypes:returnCode == NSAlertFirstButtonReturn];
        }];
	} else {
        [self doChangeCanEditDefaultTypes:NO];
    }
}

- (IBAction)changeType:(id)sender {
    NSInteger row = [typeTableView rowForView:sender];
    if (row >= 0) {
        // NSDictionary copies its keys, so types may be the only thing retaining oldValue (see bug #1596532)
        NSString *oldValue = [types objectAtIndex:row];
        NSString *newValue = [[sender stringValue] entryType];
        if (NO == [NSString isEmptyString:newValue] &&
            NO == [newValue isEqualToString:oldValue] &&
            NO == [types containsObject:newValue]) {
            
            [types replaceObjectAtIndex:row withObject:newValue];
            [fieldsForTypesDict setObject:[fieldsForTypesDict objectForKey:oldValue] forKey:newValue];
            [fieldsForTypesDict removeObjectForKey:oldValue];
            [self setCurrentType:newValue];
            
            [self setDocumentEdited:YES];
        }
    }
}

- (IBAction)changeRequiredField:(id)sender {
    NSInteger row = [requiredTableView rowForView:sender];
    if (row >= 0) {
        // NSDictionary copies its keys, so types may be the only thing retaining oldValue (see bug #1596532)
        NSString *oldValue = [currentRequiredFields objectAtIndex:row];
        NSString *newValue = [[sender stringValue] fieldName];
        if (NO == [NSString isEmptyString:newValue] &&
            NO == [newValue isEqualToString:oldValue] &&
            NO == [currentRequiredFields containsObject:newValue] &&
            NO == [currentOptionalFields containsObject:newValue]) {
            
            [currentRequiredFields replaceObjectAtIndex:row withObject:newValue];
            
            [self setDocumentEdited:YES];
        }
    }
}

- (IBAction)changeOptionalField:(id)sender {
    NSInteger row = [optionalTableView rowForView:sender];
    if (row >= 0) {
        // NSDictionary copies its keys, so types may be the only thing retaining oldValue (see bug #1596532)
        NSString *oldValue = [currentOptionalFields objectAtIndex:row];
        NSString *newValue = [[sender stringValue] fieldName];
        if (NO == [NSString isEmptyString:newValue] &&
            NO == [newValue isEqualToString:oldValue] &&
            NO == [currentRequiredFields containsObject:newValue] &&
            NO == [currentOptionalFields containsObject:newValue]) {
            
            [currentOptionalFields replaceObjectAtIndex:row withObject:newValue];
            
            [self setDocumentEdited:YES];
        }
    }
}

#pragma mark validation methods

- (BOOL)canEditType:(NSString *)type {
	return (canEditDefaultTypes || NO == [[BDSKTypeManager sharedManager] isStandardType:type]);
}

- (BOOL)canEditField:(NSString *)field{
	if (currentType == nil) // there is nothing to edit
		return NO;
	if ([self canEditType:currentType]) // we allow any edits for non-default types
		return YES;
	if ([currentDefaultRequiredFields containsObject:field] ||
		[currentDefaultOptionalFields containsObject:field]) // we don't allow edits of default fields for default types
		return NO;
	return YES; // any other fields of default types can be removed
}

- (void)updateButtons {
	NSIndexSet *rowIndexes;
	__block BOOL canRemove;
	
	[addRemoveTypeButton setEnabled:YES forSegment:0];
	
	if ([typeTableView numberOfSelectedRows] == 0) {
		[addRemoveTypeButton setEnabled:NO forSegment:1];
	} else {
		rowIndexes = [typeTableView selectedRowIndexes];
		canRemove = YES;
		[rowIndexes enumerateIndexesUsingBlock:^(NSUInteger row, BOOL *stop){
			NSString *value = [types objectAtIndex:row];
			if (![self canEditType:value]) {
				canRemove = NO;
				*stop = YES;
			}
        }];
		[addRemoveTypeButton setEnabled:canRemove forSegment:1];
	}
	
	[addRemoveRequiredButton setEnabled:currentType != nil forSegment:0];
	
	if ([requiredTableView numberOfSelectedRows] == 0) {
		[addRemoveRequiredButton setEnabled:NO forSegment:1];
	} else {
		rowIndexes = [requiredTableView selectedRowIndexes];
		canRemove = YES;
        [rowIndexes enumerateIndexesUsingBlock:^(NSUInteger row, BOOL *stop){
			NSString *value = [currentRequiredFields objectAtIndex:row];
			if (![self canEditField:value]) {
				canRemove = NO;
                *stop = YES;
			}
        }];
		[addRemoveRequiredButton setEnabled:canRemove forSegment:1];
	}
	
	[addRemoveOptionalButton setEnabled:currentType != nil forSegment:0];
	
	if ([optionalTableView numberOfSelectedRows] == 0) {
		[addRemoveOptionalButton setEnabled:NO forSegment:1];
	} else {
		rowIndexes = [optionalTableView selectedRowIndexes];
		canRemove = YES;
        [rowIndexes enumerateIndexesUsingBlock:^(NSUInteger row, BOOL *stop){
			NSString *value = [currentOptionalFields objectAtIndex:row];
			if (![self canEditField:value]) {
				canRemove = NO;
				*stop = YES;
			}
        }];
		[addRemoveOptionalButton setEnabled:canRemove forSegment:1];
	}
	
	[revertCurrentToDefaultButton setEnabled:(currentType && [[[BDSKTypeManager sharedManager] defaultFieldsForTypes] objectForKey:currentType])];
}

#pragma mark NSTableview datasource

- (NSInteger)numberOfRowsInTableView:(NSTableView *)tv {
	if (tv == typeTableView) {
		return [types count];
	}
	
	if (currentType == nil) return 0;
	
	if (tv == requiredTableView) {
		return [currentRequiredFields count];
	}
	else if (tv == optionalTableView) {
		return [currentOptionalFields count];
	}
    // not reached
    return 0;
}

#pragma mark NSTableview delegate

- (NSView *)tableView:(NSTableView *)tv viewForTableColumn:(NSTableColumn *)tableColumn row:(NSInteger)row {
    NSTableCellView *view = [tv makeViewWithIdentifier:[tableColumn identifier] owner:self];
    NSTextField *textField = [view textField];
    NSString *value = nil;
    BOOL editable = NO;
    if (tv == typeTableView) {
        value = [types objectAtIndex:row];
        editable = [self canEditType:value];
    } else if (tv == requiredTableView) {
        value = [currentRequiredFields objectAtIndex:row];
        editable = [self canEditField:value];
    } else if (tv == optionalTableView) {
        value = [currentOptionalFields objectAtIndex:row];
        editable = [self canEditField:value];
    }
    [textField setObjectValue:value];
    [textField setEnabled:editable];
    return view;
}

#pragma mark Paste/Duplicate support

// used by OmniAppKit category methods
- (void)tableView:(NSTableView *)tv pasteFromPasteboard:(NSPasteboard *)pboard {
    if ([tv isEqual:typeTableView] && [[pboard types] containsObject:BDSKPasteboardTypeInfo]) {
        NSArray *newTypes = [pboard propertyListForType:BDSKPasteboardTypeInfo];
        NSString *newType = nil;
        
        for (NSDictionary *aType in newTypes) {
            // append "copy" here instead of in the loop
            NSString *name = [[aType objectForKey:@"name"] stringByAppendingString:@"-copy"];
            newType = name;
            NSInteger i = 0;
            while ([types containsObject:newType])
                newType = [NSString stringWithFormat:@"%@-%ld", name, (long)++i];
            [self addType:newType withFields:[aType objectForKey:@"fields"]];
            
        }
        [typeTableView reloadData];
        
        // select and edit the first item we added
        NSInteger row = [types count] - [newTypes count];

        [typeTableView selectRowIndexes:[NSIndexSet indexSetWithIndex:row] byExtendingSelection:NO];
        [typeTableView editColumn:0 row:row withEvent:nil select:YES];
        
        [self setDocumentEdited:YES];
    }
}

- (BOOL)tableViewCanPasteFromPasteboard:(NSTableView *)tv {
    NSPasteboard *pboard = [NSPasteboard generalPasteboard];
    return [tv isEqual:typeTableView] && [pboard canReadItemWithDataConformingToTypes:@[BDSKPasteboardTypeInfo]];
}

#pragma mark NSTableView dragging

- (BOOL)tableView:(NSTableView *)tv writeRowsWithIndexes:(NSIndexSet *)rowIndexes toPasteboard:(NSPasteboard *)pboard {
	// we only drag our own rows
	[pboard clearContents];
	// write the rows to the pasteboard
	[pboard setData:[NSKeyedArchiver archivedDataWithRootObject:rowIndexes requiringSecureCoding:YES error:NULL] forType:BDSKPasteboardTypeInfoRows];
    if ([tv isEqual:typeTableView] && [rowIndexes count]) {
        NSMutableArray *newTypes = [NSMutableArray array];
        [rowIndexes enumerateIndexesUsingBlock:^(NSUInteger row, BOOL *stop){
            NSMutableDictionary *aType = [NSMutableDictionary dictionary];
            NSString *name = [types objectAtIndex:row];
            [aType setObject:name forKey:@"name"];
            [aType setObject:[fieldsForTypesDict objectForKey:name] forKey:@"fields"];
            [newTypes addObject:aType];
        }];
        [pboard setPropertyList:newTypes forType:BDSKPasteboardTypeInfo];
    }
	return YES;
}

- (NSDragOperation)tableView:(NSTableView*)tv validateDrop:(id <NSDraggingInfo>)info proposedRow:(NSInteger)row proposedDropOperation:(NSTableViewDropOperation)op {
	NSPasteboard *pboard = [info draggingPasteboard];
    
    if ([info draggingSource] != tv) {// we don't allow dragging between tables, as we want to keep default types in the same place
		if ([info draggingSource] == typeTableView || tv == typeTableView || [self canEditType:currentType] == NO)
            return NSDragOperationNone;
	}
    
    if (NO == [pboard canReadItemWithDataConformingToTypes:@[BDSKPasteboardTypeInfoRows]]) {
        return NSDragOperationNone;
    }
    
	if (row == -1) // redirect drops on the table to the first item
		[tv setDropRow:0 dropOperation:NSTableViewDropAbove];
	if (op == NSTableViewDropOn) // redirect drops on an item
		[tv setDropRow:row dropOperation:NSTableViewDropAbove];
	
    if (tv == typeTableView && [info draggingSourceOperationMask] == NSDragOperationCopy)
        return NSDragOperationCopy;
	else
        return NSDragOperationMove;
}

- (BOOL)tableView:(NSTableView *)tv acceptDrop:(id <NSDraggingInfo> )info row:(NSInteger)row dropOperation:(NSTableViewDropOperation)op {
	NSPasteboard *pboard = [info draggingPasteboard];
    
    if (NO == [[pboard types] containsObject:BDSKPasteboardTypeInfoRows]) {
        return NO;
    }
    
	NSIndexSet *rowIndexes = [NSKeyedUnarchiver unarchivedObjectOfClass:[NSIndexSet class] fromData:[pboard dataForType:BDSKPasteboardTypeInfoRows] error:NULL];
    NSIndexSet *insertIndexes;
    NSTableView *sourceTv = [info draggingSource];
	
    if (tv == typeTableView && [info draggingSourceOperationMask] == NSDragOperationCopy) {
        
        NSString *newType;
        NSInteger i;
        
        insertIndexes = [NSIndexSet indexSetWithIndexesInRange:NSMakeRange(row, [rowIndexes count])];
        
        for (NSString *type in [types objectsAtIndexes:rowIndexes]) {
            newType = [NSString stringWithFormat:@"%@-copy", type];
            i = 0;
            while ([types containsObject:newType]) {
                newType = [NSString stringWithFormat:@"%@-copy-%ld", type, (long)++i];
            }
            [self insertType:newType withFields:[fieldsForTypesDict objectForKey:type] atIndex:row];
        }
        
    } else {
        
        __block NSInteger insertRow = row;
        NSMutableArray *sourceFields = nil;
        NSMutableArray *targetFields = nil;
        NSArray *draggedFields;
        NSMutableIndexSet *removeIndexes = [NSMutableIndexSet indexSet];
        
        // find the array of fields
        if (sourceTv == typeTableView) {
            sourceFields = types;
        } else if (sourceTv == requiredTableView) {
            sourceFields = currentRequiredFields;
        } else if (sourceTv == optionalTableView) {
            sourceFields = currentOptionalFields;
        }
        if (tv == typeTableView) {
            targetFields = types;
        } else if (tv == requiredTableView) {
            targetFields = currentRequiredFields;
        } else if (tv == optionalTableView) {
            targetFields = currentOptionalFields;
        }
        
        NSAssert(sourceFields != nil && targetFields != nil, @"An error occurred:  fields must not be nil when dragging");
        
        [rowIndexes enumerateIndexesUsingBlock:^(NSUInteger i, BOOL *stop){
            if (sourceTv == tv && (NSInteger)i < row) insertRow--;
            [removeIndexes addIndex:i];
        }];
        
        draggedFields = [sourceFields objectsAtIndexes:removeIndexes];
        insertIndexes = [NSIndexSet indexSetWithIndexesInRange:NSMakeRange(insertRow, [rowIndexes count])];
        [sourceFields removeObjectsAtIndexes:removeIndexes];
        [targetFields insertObjects:draggedFields atIndexes:insertIndexes];
        
    }
    
    // select the moved rows
    if(![tv allowsMultipleSelection])
        insertIndexes = [NSIndexSet indexSetWithIndex:[insertIndexes firstIndex]];
    [tv selectRowIndexes:insertIndexes byExtendingSelection:NO];
    [tv reloadData];
    if (sourceTv != tv)
        [sourceTv reloadData];
    
    [self setDocumentEdited:YES];
    
    return YES;
}

#pragma mark NSTableView notifications

- (void)tableViewSelectionDidChange:(NSNotification *)aNotification {
	NSTableView *tv = [aNotification object];
	
	if (tv == typeTableView) {
		if ([typeTableView numberOfSelectedRows] == 1) {
			[self setCurrentType:[types objectAtIndex:[typeTableView selectedRow]]];
		} else {
			[self setCurrentType:nil];
		}
		// the fields changed, so update their tableViews
		[requiredTableView reloadData];
		[optionalTableView reloadData];
	}
	[self updateButtons];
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
        [(NSCustomTouchBarItem *)item setViewController:[[BDSKTouchBarButtonGroup alloc] initByReferencingButtons:@[okButton, cancelButton]]];
    }
    return item;
}
@end
