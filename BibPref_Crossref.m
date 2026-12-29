//
//  BibPref_Crossref.m
//  
//
//  Created by Christiaan Hofman on 28/5/05.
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

#import "BibPref_Crossref.h"
#import "NSString_BDSKExtensions.h"
#import "BDSKStringConstants.h"
#import "NSTableView_BDSKExtensions.h"


@interface BibPref_Crossref ()
- (void)updateAddRemoveButton;
- (void)updateDuplicateTypes;
@end


@implementation BibPref_Crossref

@synthesize autoSortCheckButton, warnOnEditInheritedCheckButton, duplicateBooktitleCheckButton, forceDuplicateBooktitleCheckButton, addRemoveTypeButton, tableView;

- (void)viewDidLoad {
    [super viewDidLoad];
    
    typesArray = [[NSMutableArray alloc] initWithCapacity:4];
	[typesArray setArray:[sud arrayForKey:BDSKTypesForDuplicateBooktitleKey]];
    
    [self updateAddRemoveButton];
    [self updateDuplicateTypes];
    
    [self addObserverForUserDefaultsKey:BDSKWarnOnEditInheritedKey];
}

- (void)defaultsDidRevert {
    // reset UI, but only if we loaded the nib
    if ([self isViewLoaded]) {
        [typesArray setArray:[sud arrayForKey:BDSKTypesForDuplicateBooktitleKey]];
        
        [self updateAddRemoveButton];
        [self updateDuplicateTypes];
    }
}

- (void)updateDuplicateTypes {
    [sud setObject:typesArray forKey:BDSKTypesForDuplicateBooktitleKey];
	[tableView reloadData];
}

- (void)updateAddRemoveButton {
	BOOL duplicate = [sud boolForKey:BDSKDuplicateBooktitleKey];
	[addRemoveTypeButton setEnabled:duplicate forSegment:0];
	[addRemoveTypeButton setEnabled:duplicate && [tableView numberOfSelectedRows] > 0 forSegment:1];
}

- (IBAction)addRemoveType:(id)sender{
    if ([sender selectedSegment] == 0) { // add
        
        NSString *newType = @"type"; // do not localize
        [typesArray addObject:newType];
        NSInteger row = [typesArray count] - 1;
        [tableView reloadData];
        [tableView selectRowIndexes:[NSIndexSet indexSetWithIndex:row] byExtendingSelection:NO];
        [tableView editColumn:0 row:row withEvent:nil select:YES];
        
    } else { // remove
        
        NSInteger row = [tableView selectedRow];
        if(row != -1){
            if ([tableView editedTextRow] != -1)
                [[[self view] window] makeFirstResponder:tableView];
            [typesArray removeObjectAtIndex:row];
            [self updateDuplicateTypes];
        }
        
    }
}

- (IBAction)changeDuplicateType:(id)sender {
    NSInteger row = [tableView rowForView:sender];
    if (row == -1)
        return;
    NSString *type = [sender stringValue];
    NSString *oldType =  [typesArray objectAtIndex:row];
    if ([type isEqualToString:oldType])
        return;
    if ([type isEqualToString:@""])
        [typesArray removeObjectAtIndex:row];
    else
        [typesArray replaceObjectAtIndex:row withObject:[type entryType]];
    [self updateDuplicateTypes];
}

#pragma mark TableView datasource methods

- (NSInteger)numberOfRowsInTableView:(NSTableView *)tv{
    return [typesArray count];
}

- (NSView *)tableView:(NSTableView *)tv viewForTableColumn:(NSTableColumn *)tableColumn row:(NSInteger)row {
    NSTableCellView *view = [tv makeViewWithIdentifier:[tableColumn identifier] owner:self];
    [[view textField] setObjectValue:[typesArray objectAtIndex:row]];
    [[view textField] setEnabled:[tv isEnabled]];
    return view;
}

- (BOOL)tableView:(NSTableView *)tv shouldSelectRow:(NSInteger)row{
	return [tv isEnabled];
}

- (void)tableViewSelectionDidChange:(NSNotification *)aNote{
    [self updateAddRemoveButton];
}

#pragma mark KVO

- (void)observeValueForUserDefaultsKey:(NSString *)key {
    [self updateAddRemoveButton];
}

@end

@implementation BDSKDisablingTableView

- (void)setEnabled:(BOOL)flag{
	[super setEnabled:flag];
    NSInteger row, numRows = [self numberOfRows], column, numCols = [self numberOfColumns];
    for (row = 0; row < numRows; row++) {
        for (column = 0; column < numCols; column++)
            [[[self viewAtColumn:column row:row makeIfNecessary:NO] textField] setEnabled:flag];
    }
    if (flag == NO) [self deselectAll:nil];
}

- (BOOL)acceptsFirstResponder{
	return [self isEnabled] && [super acceptsFirstResponder];
}

- (BOOL)validateProposedFirstResponder:(NSResponder *)responder forEvent:(NSEvent *)event {
    return [self isEnabled] && [super validateProposedFirstResponder:responder forEvent:event];
}

@end
