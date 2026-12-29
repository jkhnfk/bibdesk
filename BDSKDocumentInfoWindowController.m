//
//  BDSKDocumentInfoWindowController.m
//  Bibdesk
//
//  Created by Christiaan Hofman on 5/31/06.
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

#import "BDSKDocumentInfoWindowController.h"
#import "NSWindowController_BDSKExtensions.h"
#import "NSString_BDSKExtensions.h"
#import "BDSKTouchBarButtonGroup.h"
#import "NSTableView_BDSKExtensions.h"
#import "NSPointerFunctions_BDSKExtensions.h"

#define BDSKTouchBarItemIdentifierButtons @"edu.ucsd.mmccrack.bibdesk.touchbar-item.buttons"

@implementation BDSKDocumentInfoWindowController

@synthesize tableView, addRemoveButton, okButton, cancelButton, info;

- (instancetype)initWithWindow:(NSWindow *)window {
    self = [super initWithWindow:nil];
    if (self) {
        info = [[NSMapTable alloc] initWithKeyPointerFunctions:[NSPointerFunctions caseInsensitiveStringPointerFunctions] valuePointerFunctions:[NSPointerFunctions strongObjectPointerFunctions] capacity:0];
        keys = nil;
    }
    return self;
}

- (NSString *)windowNibName {
    return @"DocumentInfoWindow";
}

#pragma mark Resetting

- (void)refreshKeys{
    if (keys == nil)
        keys = [[NSMutableArray alloc] init];
    [keys removeAllObjects];
    for (NSString *key in info)
        [keys addObject:key];
    [keys sortUsingSelector:@selector(compare:)];
}

- (void)updateButtons{
	[addRemoveButton setEnabled:[tableView numberOfSelectedRows] > 0 forSegment:1];
}

- (void)windowDidLoad{
    [tableView reloadData];
    [self updateButtons];
}

- (BOOL)commitEditing {
    id firstResponder = [[self window] firstResponder];
    if ([firstResponder isKindOfClass:[NSText class]])
        return [[self window] makeFirstResponder:[self window]];
    else
        return YES;
}

- (void)discardEditing {
    id firstResponder = [[self window] firstResponder];
    if ([firstResponder isKindOfClass:[NSText class]]) {
        if ([[firstResponder delegate] respondsToSelector:@selector(abortEditing)])
            [[firstResponder delegate] abortEditing];
        else
            [[self window] endEditingFor:nil];
    }
}

- (void)windowWillClose:(NSNotification *)notification{
    [self discardEditing];
}

- (void)setInfo:(NSMapTable *)newInfo {
    if (info != newInfo) {
        info = [newInfo copy];
    }
    [self refreshKeys];
}

#pragma mark Button actions

- (IBAction)addRemoveKey:(id)sender{
    if ([sender selectedSegment] == 0) { // add
        
        // find a unique new key
        NSInteger i = 0;
        NSString *newKey = @"key";
        while([info objectForKey:newKey] != nil)
            newKey = [NSString stringWithFormat:@"key%ld", (long)++i];
        
        [info setObject:@"" forKey:newKey];
        [self refreshKeys];
        [tableView reloadData];
        
        NSInteger row = [keys indexOfObject:newKey];
        [tableView selectRowIndexes:[NSIndexSet indexSetWithIndex:row] byExtendingSelection:NO];
        [tableView editColumn:0 row:row withEvent:nil select:YES];
        
    } else { // remove
        
        // in case we're editing the selected field we need to end editing.
        // we don't give it a chance to modify state.
        id responder = [[self window] firstResponder];
        if ([responder isKindOfClass:[NSText class]] && [tableView rowForView:responder] != -1 && [[self window] makeFirstResponder:nil] == NO)
            [[self window] endEditingFor:[responder delegate]];
        
        for (NSString *key in [keys objectsAtIndexes:[tableView selectedRowIndexes]])
            [info removeObjectForKey:key];
        [self refreshKeys];
        [tableView reloadData];
        
    }
}

#pragma mark TableView cell view actions

- (IBAction)changeKey:(id)sender {
    NSInteger row = [tableView rowForView:sender];
    if (row == -1)
        return;
    
    NSString *key = [keys objectAtIndex:row];
    NSString *value = [info objectForKey:key];
    NSString *newKey = [sender objectValue];
    
    if ([key isCaseInsensitiveEqual:newKey] == NO) {
        [info removeObjectForKey:key];
        [info setObject:value forKey:newKey];
        [self refreshKeys];
    }
}

- (IBAction)changeValue:(id)sender {
    NSInteger row = [tableView rowForView:sender];
    if (row == -1)
        return;
    
    NSString *key = [keys objectAtIndex:row];
    NSString *value = [info objectForKey:key];
    NSString *newValue = [sender objectValue];
    
    if ([value isEqualToString:newValue] == NO)
        [info setObject:newValue forKey:key];
}

#pragma mark TableView DataSource methods

- (NSInteger)numberOfRowsInTableView:(NSTableView *)tv{
    return [keys count];
}

#pragma mark TableView Delegate methods

- (NSView *)tableView:(NSTableView *)tv viewForTableColumn:(NSTableColumn *)tableColumn row:(NSInteger)row {
    NSTableCellView *view = [tv makeViewWithIdentifier:[tableColumn identifier] owner:self];
    NSString *value = [keys objectAtIndex:row];
    if ([[tableColumn identifier] isEqualToString:@"value"])
        value = [info objectForKey:value];
    [[view textField] setObjectValue:value];
    return view;
}

- (void)tableViewSelectionDidChange:(NSNotification *)notification{
    [self updateButtons];
}

#pragma mark TableView Control Delegate methods

- (BOOL)control:(NSControl *)control isValidObject:(id)object {
    NSInteger row = [tableView rowForView:control];
    NSInteger column = [tableView columnForView:control];
    
    if (row == -1 || column == -1)
        return YES;
    
    NSString *key = [keys objectAtIndex:row];
    NSString *value = [info objectForKey:key];
    
    if (column == 0) {
        
        if ([object isEqualToString:@""]) {
            NSAlert *alert = [[NSAlert alloc] init];
            [alert setMessageText:NSLocalizedString(@"Empty Key", @"Message in alert dialog when trying to set an empty string for a key")];
            [alert setInformativeText:NSLocalizedString(@"The key can not be empty.", @"Informative text in alert dialog when trying to set an empty string for a key")];
            [alert beginSheetModalForWindow:[self window] completionHandler:NULL];
            return NO;
        }
        
        if ([info objectForKey:object] && [key isCaseInsensitiveEqual:object] == NO) {
            NSAlert *alert = [[NSAlert alloc] init];
            [alert setMessageText:NSLocalizedString(@"Duplicate Key", @"Message in alert dialog when trying to add a duplicate key")];
            [alert setInformativeText:NSLocalizedString(@"The key must be unique.", @"Informative text in alert dialog when trying to add a duplicate key")];
            [alert beginSheetModalForWindow:[self window] completionHandler:NULL];
            return NO;
        }
        
    } else {
        
        if ([value isStringTeXQuotingBalancedWithBraces:YES connected:NO] == NO) {
            NSAlert *alert = [[NSAlert alloc] init];
            [alert setMessageText:NSLocalizedString(@"Unbalanced Braces", @"Message in alert dialog when trying to set a value with unbalanced braces")];
            [alert setInformativeText:NSLocalizedString(@"Braces must be balanced within the value.", @"Informative text in alert dialog")];
            [alert beginSheetModalForWindow:[self window] completionHandler:NULL];
            return NO;
        }
        
    }
    
    return YES;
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
