//  BDSKCustomCiteDrawerController.m
//  BibDesk
//
//  Created by Christiaan Hofman on 11/15/2006.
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

#import "BDSKCustomCiteDrawerController.h"
#import "BibDocument.h"
#import "BibDocument_DataSource.h"
#import "BibDocument_Groups.h"
#import "BDSKStringConstants.h"
#import "NSString_BDSKExtensions.h"
#import "NSTableView_BDSKExtensions.h"
#import "BDSKTableView.h"


@implementation BDSKCustomCiteDrawerController

@synthesize tableView;
@dynamic contentWidth;

- (instancetype)initForDocument:(BibDocument *)aDocument{
    if(self = [super initWithNibName:@"BDSKCustomCiteDrawer" bundle:nil]){
		customStringArray = [NSMutableArray arrayWithCapacity:6];
		[customStringArray setArray:[[NSUserDefaults standardUserDefaults] arrayForKey:BDSKCustomCiteStringsKey]];
        document = aDocument;
    }
    return self;
}

- (void)viewDidLoad {
    [super viewDidLoad];
    
    NSMenu *menu = [[NSMenu alloc] init];
    [menu setDelegate:self];
    [tableView setMenu:menu];
    
    [tableView setBackgroundColor:[[NSColor controlAlternatingRowBackgroundColors] lastObject]];
    
    if (@available(macOS 11.0, *))
        [tableView setStyle:NSTableViewStylePlain];
    
    [tableView setDraggingSourceOperationMask:NSDragOperationNone forLocal:YES];
    [tableView setDraggingSourceOperationMask:NSDragOperationCopy forLocal:NO];
    
    [tableView setToolTip:NSLocalizedString(@"Drag from this list to use a custom cite-string.", @"Tool tip message")];
}

- (CGFloat)contentWidth {
    NSInteger row, numRows = [customStringArray count];
    id cell = [[[tableView tableColumns] firstObject] dataCell];
    CGFloat width = 0.0;
    
    for (row = 0; row < numRows; row++) {
        [cell setObjectValue:[customStringArray objectAtIndex:row]];
        width = fmax(width, [cell cellSize].width);
    }
    width = ceil(width);
    return width;
}

#pragma mark Actions

- (IBAction)add:(id)sender{
    NSInteger row = [customStringArray count];
    [customStringArray addObject:@"citeCommand"];
    [tableView reloadData];
    [tableView selectRowIndexes:[NSIndexSet indexSetWithIndex:row] byExtendingSelection:NO];
    [tableView editColumn:0 row:row withEvent:nil select:YES];
    
    [[NSUserDefaults standardUserDefaults] setObject:customStringArray forKey:BDSKCustomCiteStringsKey];
}

- (IBAction)remove:(id)sender{
    NSInteger row = [tableView clickedOrSelectedRow];
    if(row == -1)
        return;
    
    if ([tableView editedTextRow] == row)
        [[tableView window] makeFirstResponder:tableView];
    [customStringArray removeObjectAtIndex:row];
    [tableView reloadData];
    
    [[NSUserDefaults standardUserDefaults] setObject:customStringArray forKey:BDSKCustomCiteStringsKey];
}

- (IBAction)changeCiteString:(id)sender {
    NSInteger row = [tableView rowForView:sender];
    NSString *citeString = [sender stringValue];
    if (row != -1 ) {
        if ([NSString isEmptyString:citeString]) {
            [sender setStringValue:[customStringArray objectAtIndex:row]];
        } else {
            [customStringArray replaceObjectAtIndex:row withObject:citeString];
            [[NSUserDefaults standardUserDefaults] setObject:customStringArray forKey:BDSKCustomCiteStringsKey];
        }
    }
}

- (void)menuNeedsUpdate:(NSMenu *)menu {
    [menu removeAllItems];
    NSMenuItem *item;
    if ([(BDSKTableView *)tableView canCopy]) {
        item = [menu addItemWithTitle:NSLocalizedString(@"Copy Cite Command", @"menu item title") action:@selector(copy:) keyEquivalent:@""];
        [item setTarget:tableView];
    }
    item = [menu addItemWithTitle:NSLocalizedString(@"Add Command", @"Menu item title") action:@selector(add:) keyEquivalent:@""];
    [item setTarget:self];
    if ([tableView clickedOrSelectedRow] != -1) {
        item = [menu addItemWithTitle:NSLocalizedString(@"Remove Command", @"Menu item title") action:@selector(remove:) keyEquivalent:@""];
        [item setTarget:self];
    }
}

#pragma mark -
#pragma mark TableView data source

- (NSInteger)numberOfRowsInTableView:(NSTableView *)tView{
    return [customStringArray count];
}

#pragma mark TableView delegate

- (NSView *)tableView:(NSTableView *)tv viewForTableColumn:(NSTableColumn *)tableColumn row:(NSInteger)row {
    NSTableCellView *view = [tv makeViewWithIdentifier:[tableColumn identifier] owner:self];
    [[view textField] setObjectValue:[customStringArray objectAtIndex:row]];
    return view;
}

#pragma mark TableView dragging source

- (BOOL)tableView:(NSTableView *)tv writeRowsWithIndexes:(NSIndexSet *)rowIndexes toPasteboard:(NSPasteboard *)pboard{
	NSString *citeString = [customStringArray objectAtIndex:[rowIndexes firstIndex]];
    NSArray *pubs = [document selectedPublications];
    
	BDSKPRECONDITION(pboard == [NSPasteboard pasteboardWithName:NSPasteboardNameDrag] || pboard == [NSPasteboard pasteboardWithName:NSPasteboardNameGeneral]);

    // check the publications table to see if an item is selected, otherwise we get an error on dragging from the cite drawer
    if([pubs count] == 0){
        NSAlert *alert = [[NSAlert alloc] init];
        [alert setMessageText:NSLocalizedString(@"Nothing selected in document", @"Message in alert dialog when trying to drag from drawer with empty selection")];
        [alert setInformativeText:NSLocalizedString(@"You need to select an item in the document before dragging from the custom citations.", @"Informative text in alert dialog")];
        [alert beginSheetModalForWindow:[document windowForSheet] completionHandler:NULL];
        return NO;
    }
	
	return [document writePublications:pubs forDragCopyType:BDSKDragCopyCite citeString:citeString toPasteboard:pboard];
}

- (void)tableView:(NSTableView *)tv concludeDragOperation:(NSDragOperation)operation{
    [[NSPasteboard pasteboardWithName:NSPasteboardNameDrag] clearContents];
}

- (NSImage *)tableView:(NSTableView *)tv dragImageForRowsWithIndexes:(NSIndexSet *)dragRows{
    return [document dragImageForPromisedItemsUsingCiteString:[customStringArray objectAtIndex:[dragRows firstIndex]]];
}

- (BOOL)tableView:(NSTableView *)tv canCopyRowsWithIndexes:(NSIndexSet *)rowIndexes{
    return [[tv clickedOrSelectedRowIndexes] count] > 0 && [[document selectedPublications] count] > 0;
}

@end
