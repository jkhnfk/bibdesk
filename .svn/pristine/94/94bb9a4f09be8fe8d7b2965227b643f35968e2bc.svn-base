//
//  BDSKTableView.m
//  Bibdesk
//
//  Created by Christiaan Hofman on 2/18/09.
/*
 This software is Copyright (c) 2009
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

#import "BDSKTableView.h"
#import "BDSKStringConstants.h"
#import "NSFont_BDSKExtensions.h"
#import "NSEvent_BDSKExtensions.h"
#import "NSObject_BDSKExtensions.h"
#import "NSTableView_BDSKExtensions.h"


static char BDSKTableViewFontDefaultsObservationContext;

@implementation BDSKTableView

@synthesize typeSelectHelper, fontNamePreferenceKey, fontSizePreferenceKey;
@dynamic canDelete, canCopy, canCut, canPaste, canDuplicate, delegate, dataSource;

+ (BOOL)shouldQueueTypeSelectHelper { return NO; }

- (void)dealloc {
    if (fontNamePreferenceKey || fontSizePreferenceKey || typeSelectHelper)
        BDSKENSURE_MAIN_THREAD(
            [self setFontNamePreferenceKey:nil]; // this will also stop observing
            [self setFontSizePreferenceKey:nil];
            [typeSelectHelper setDelegate:nil];
        );
}

#pragma mark TypeSelectHelper methods

- (void)setTypeSelectHelper:(BDSKTypeSelectHelper *)newTypeSelectHelper {
    if (typeSelectHelper != newTypeSelectHelper) {
        if ([typeSelectHelper delegate] == self) {
            if ([[self class] shouldQueueTypeSelectHelper])
                [[typeSelectHelper class] cancelPreviousPerformRequestsWithTarget:typeSelectHelper selector:@selector(rebuildTypeSelectSearchCache) object:nil];
            [typeSelectHelper setDelegate:nil];
        }
        typeSelectHelper = newTypeSelectHelper;
        [typeSelectHelper setDelegate:self];
    }
}

- (void)reloadData {
    [super reloadData];
    if (typeSelectHelper) {
        if ([[self class] shouldQueueTypeSelectHelper]) {
            [typeSelectHelper performSelectorOnce:@selector(rebuildTypeSelectSearchCache) withObject:nil afterDelay:0.0];
        } else {
            [typeSelectHelper rebuildTypeSelectSearchCache];
        }
    }
}

#pragma mark Font preferences methods

- (void)addObserverForFontPreferences {
    if (fontNamePreferenceKey && fontSizePreferenceKey) {
        [[NSUserDefaults standardUserDefaults] addObserver:self forKeyPath:fontSizePreferenceKey options:0 context:&BDSKTableViewFontDefaultsObservationContext];
        [[NSUserDefaults standardUserDefaults] addObserver:self forKeyPath:fontNamePreferenceKey options:0 context:&BDSKTableViewFontDefaultsObservationContext];
        if ([self window])
            [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(updateFontPanel:) name:NSWindowDidBecomeKeyNotification object:[self window]];
    }
}

- (void)removeObserverForFontPreferences {
    if (fontNamePreferenceKey && fontSizePreferenceKey) {
        [[NSUserDefaults standardUserDefaults] removeObserver:self forKeyPath:fontSizePreferenceKey context:&BDSKTableViewFontDefaultsObservationContext];
        [[NSUserDefaults standardUserDefaults] removeObserver:self forKeyPath:fontNamePreferenceKey context:&BDSKTableViewFontDefaultsObservationContext];
        if ([self window])
            [[NSNotificationCenter defaultCenter] removeObserver:self name:NSWindowDidBecomeKeyNotification object:[self window]];
    }
}

- (void)setFontNamePreferenceKey:(NSString *)newFontNamePreferenceKey{
    if (fontNamePreferenceKey != newFontNamePreferenceKey) {
        [self removeObserverForFontPreferences];
        fontNamePreferenceKey = newFontNamePreferenceKey;
        [self addObserverForFontPreferences];
        [self tableViewFontChanged];
    }
}

- (void)setFontSizePreferenceKey:(NSString *)newFontSizePreferenceKey{
    if (fontSizePreferenceKey != newFontSizePreferenceKey) {
        [self removeObserverForFontPreferences];
        fontSizePreferenceKey = newFontSizePreferenceKey;
        [self addObserverForFontPreferences];
        [self tableViewFontChanged];
    }
}

- (void)changeFont:(id)sender {
    NSString *fontNamePrefKey = [self fontNamePreferenceKey];
    NSString *fontSizePrefKey = [self fontSizePreferenceKey];
    if (fontNamePrefKey == nil || fontSizePrefKey == nil) 
        return;
    
    NSFont *newFont = [[NSFontManager sharedFontManager] convertFont:[self font]];
    [newFont setDefaultsForNameKey:fontNamePrefKey sizeKey:fontSizePrefKey];
}

- (void)tableViewFontChanged {
    if (fontNamePreferenceKey && fontSizePreferenceKey) {
        NSFont *newFont = [NSFont fontForDefaultsNameKey:fontNamePreferenceKey sizeKey:fontSizePreferenceKey];
        [self setFont:newFont];
        
        [self updateFontPanel:nil];
    }
}

- (void)observeValueForKeyPath:(NSString *)keyPath ofObject:(id)object change:(NSDictionary *)change context:(void *)context {
    if (context == &BDSKTableViewFontDefaultsObservationContext) {
        [self performSelectorOnce:@selector(tableViewFontChanged) withObject:nil afterDelay:0.0];
    } else
        [super observeValueForKeyPath:keyPath ofObject:object change:change context:context];
}

- (void)updateFontPanel:(NSNotification *)notification {
    if ([[self window] isMainWindow] && [[[self window] firstResponder] isEqual:self] && fontNamePreferenceKey && fontSizePreferenceKey) {
        [[NSFontManager sharedFontManager] setSelectedFont:[self font] isMultiple:NO];
    }
}

- (BOOL)becomeFirstResponder {
    BOOL success = [super becomeFirstResponder];
    if (success)
        [self updateFontPanel:nil];
    return success;
}

- (void)viewWillMoveToWindow:(NSWindow *)newWindow {
    [super viewWillMoveToWindow:newWindow];
    if (fontNamePreferenceKey && fontSizePreferenceKey) {
        if (newWindow)
            [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(updateFontPanel:) name:NSWindowDidBecomeMainNotification object:newWindow];
        else
            [[NSNotificationCenter defaultCenter] removeObserver:self name:NSWindowDidBecomeMainNotification object:[self window]];
    }
}

- (id)makeViewWithIdentifier:(NSString *)identifier owner:(id)owner {
    id view = [super makeViewWithIdentifier:identifier owner:owner];
    if (fontNamePreferenceKey && fontSizePreferenceKey && [self font]) {
        if ([view respondsToSelector:@selector(setFont:)])
            [view setFont:[self font]];
        else if ([view respondsToSelector:@selector(textField)])
            [[view textField] setFont:[self font]];
    }
    return view;
}

#pragma mark Keyboard shortcuts and actions

- (void)keyDown:(NSEvent *)theEvent {
    unichar eventChar = [theEvent firstCharacter];
    NSUInteger modifierFlags = [theEvent deviceIndependentModifierFlags];
    
    if ((eventChar == NSEnterCharacter || eventChar == NSFormFeedCharacter || eventChar == NSNewlineCharacter || eventChar == NSCarriageReturnCharacter) && (modifierFlags & ~NSEventModifierFlagFunction) == 0) {
        [self insertNewline:self];
    } else if ((eventChar == NSEnterCharacter || eventChar == NSFormFeedCharacter || eventChar == NSNewlineCharacter || eventChar == NSCarriageReturnCharacter) && (modifierFlags & ~NSEventModifierFlagFunction) == NSEventModifierFlagOption) {
        [self insertNewlineIgnoringFieldEditor:self];
    } else if (eventChar == 0x0020 && modifierFlags == 0 && [typeSelectHelper isProcessing] == NO) {
        [self insertSpace:self];
    } else if (eventChar== 0x0020 && modifierFlags == NSEventModifierFlagShift) {
        [self insertShiftSpace:self];
    } else if ([typeSelectHelper handleEvent:theEvent] == NO) {
        [super keyDown:theEvent];
    }
}

- (void)invertSelection:(id)sender {
    NSIndexSet *selRows = [self selectedRowIndexes];
    if ([self allowsMultipleSelection]) {
        NSMutableIndexSet *indexesToSelect = [NSMutableIndexSet indexSetWithIndexesInRange:NSMakeRange(0, [self numberOfRows])];
        [indexesToSelect removeIndexes:selRows];
        [self selectRowIndexes:indexesToSelect byExtendingSelection:NO];
    } else {
        NSBeep();
    }
}

- (void)insertNewline:(id)sender {
    if ([[self delegate] respondsToSelector:@selector(tableViewInsertNewline:)])
        [[self delegate] tableViewInsertNewline:self];
    else
        NSBeep();
}

- (void)insertNewlineIgnoringFieldEditor:(id)sender {
    if ([[self delegate] respondsToSelector:@selector(tableViewInsertNewlineIgnoringFieldEditor:)])
        [[self delegate] tableViewInsertNewlineIgnoringFieldEditor:self];
    else
        NSBeep();
}

- (void)insertSpace:(id)sender {
    if ([[self delegate] respondsToSelector:@selector(tableViewInsertSpace:)])
        [[self delegate] tableViewInsertSpace:self];
    else
        [[self enclosingScrollView] pageDown:sender];
}

- (void)insertShiftSpace:(id)sender {
    if ([[self delegate] respondsToSelector:@selector(tableViewInsertShiftSpace:)])
        [[self delegate] tableViewInsertShiftSpace:self];
    else
        [[self enclosingScrollView] pageUp:sender];
}

- (BOOL)canDelete {
    if ([self numberOfSelectedRows] == 0 || [[self dataSource] respondsToSelector:@selector(tableView:deleteRowsWithIndexes:)] == NO)
        return NO;
    else if ([[self dataSource] respondsToSelector:@selector(tableView:canDeleteRowsWithIndexes:)])
        return [[self dataSource] tableView:self canDeleteRowsWithIndexes:[self clickedOrSelectedRowIndexes]];
    else
        return YES;
}

- (void)delete:(id)sender {
    if ([self canDelete])
        [[self dataSource] tableView:self deleteRowsWithIndexes:[self clickedOrSelectedRowIndexes]];
    else
        NSBeep();
}

- (BOOL)canCopy {
    if ([self numberOfClickedOrSelectedRows] == 0 || ([[self dataSource] respondsToSelector:@selector(tableView:writeRowsWithIndexes:toPasteboard:)] == NO && [[self dataSource] respondsToSelector:@selector(tableView:pasteboardWriterForRow:)] == NO))
        return NO;
    else if ([[self dataSource] respondsToSelector:@selector(tableView:canCopyRowsWithIndexes:)])
        return [[self dataSource] tableView:self canCopyRowsWithIndexes:[self clickedOrSelectedRowIndexes]];
    else
        return YES;
}

- (BOOL)writeClickedOrSelectedItemsToPasteboard:(NSPasteboard *)pboard {
    if ([[self dataSource] respondsToSelector:@selector(tableView:pasteboardWriterForRow:)]) {
        NSMutableArray *items = [NSMutableArray array];
        [[self clickedOrSelectedRowIndexes] enumerateIndexesUsingBlock:^(NSUInteger row, BOOL *stop){
            id<NSPasteboardWriting> item = [[self dataSource] tableView:self pasteboardWriterForRow:row];
            if (item)
                [items addObject:item];
        }];
        if ([items count]) {
            [pboard clearContents];
            [pboard writeObjects:items];
            return YES;
        }
    } else if ([[self dataSource] respondsToSelector:@selector(tableView:writeRowsWithIndexes:toPasteboard:)]) {
        return [[self dataSource] tableView:self writeRowsWithIndexes:[self clickedOrSelectedRowIndexes] toPasteboard:pboard];
    }
    return NO;
}

- (void)copy:(id)sender {
    if ([self canCopy])
        [self writeClickedOrSelectedItemsToPasteboard:[NSPasteboard generalPasteboard]];
    else
        NSBeep();
}

- (BOOL)canCut {
    return [self canDelete] && [self canCopy];
}

- (void)cut:(id)sender {
    if ([self canCut] && [self writeClickedOrSelectedItemsToPasteboard:[NSPasteboard generalPasteboard]])
        [self delete:sender];
    else
        NSBeep();
}

- (BOOL)canPaste {
    if ([[self dataSource] respondsToSelector:@selector(tableView:pasteFromPasteboard:)] == NO)
        return NO;
    else if ([[self dataSource] respondsToSelector:@selector(tableViewCanPasteFromPasteboard:)])
        return [[self dataSource] tableViewCanPasteFromPasteboard:self];
    else
        return YES;
}

- (void)paste:(id)sender {
    if ([self canPaste])
        [[self dataSource] tableView:self pasteFromPasteboard:[NSPasteboard generalPasteboard]];
    else
        NSBeep();
}

- (BOOL)canDuplicate {
    if ([self numberOfClickedOrSelectedRows] == 0)
        return NO;
    else if ([[self dataSource] respondsToSelector:@selector(tableView:canDuplicateRowsWithIndexes:)])
        return [[self dataSource] tableView:self canDuplicateRowsWithIndexes:[self clickedOrSelectedRowIndexes]];
    else if ([[self dataSource] respondsToSelector:@selector(tableView:duplicateRowsWithIndexes:)])
        return YES;
    else
        return [self canPaste] && [self canCopy];
}

- (void)duplicate:(id)sender {
    if ([self canDuplicate]) {
        if ([[self dataSource] respondsToSelector:@selector(tableView:duplicateRowsWithIndexes:)]) {
            [[self dataSource] tableView:self duplicateRowsWithIndexes:[self clickedOrSelectedRowIndexes]];
        } else {
            NSPasteboard *pboard = [NSPasteboard pasteboardWithUniqueName];
            if ([self writeClickedOrSelectedItemsToPasteboard:pboard])
                [[self dataSource] tableView:self pasteFromPasteboard:pboard];
            [pboard clearContents];
            [pboard releaseGlobally];
        }
    } else
        NSBeep();
}

- (void)draggedImage:(NSImage *)anImage endedAt:(NSPoint)aPoint operation:(NSDragOperation)operation {
    if ([[BDSKTableView superclass] instancesRespondToSelector:_cmd])
        [super draggedImage:anImage endedAt:aPoint operation:operation];
	
    // We get NSDragOperationDelete now for dragging to the Trash.
    if (operation == NSDragOperationDelete && [draggedRowIndexes count] && [[self dataSource] respondsToSelector:@selector(tableView:deleteRowsWithIndexes:)] &&
        ([[self dataSource] respondsToSelector:@selector(tableView:canDeleteRowsWithIndexes:)] == NO || [[self dataSource] tableView:self canDeleteRowsWithIndexes:draggedRowIndexes])) {
        [[self dataSource] tableView:self deleteRowsWithIndexes:draggedRowIndexes];
    }
    draggedRowIndexes = nil;
            
    if([[self dataSource] respondsToSelector:@selector(tableView:concludeDragOperation:)]) 
		[[self dataSource] tableView:self concludeDragOperation:operation];
    
    // flag changes during a drag are not forwarded to the application, so we fix that at the end of the drag
    [[NSNotificationCenter defaultCenter] postNotificationName:BDSKFlagsChangedNotification object:NSApp];
}

- (NSImage *)dragImageForRowsWithIndexes:(NSIndexSet *)dragRows tableColumns:(NSArray *)tableColumns event:(NSEvent *)dragEvent offset:(NSPointPointer)dragImageOffset{
    draggedRowIndexes = dragRows;
    
    if([[self dataSource] respondsToSelector:@selector(tableView:dragImageForRowsWithIndexes:)]) {
		NSImage *image = [[self dataSource] tableView:self dragImageForRowsWithIndexes:dragRows];
		if (image != nil)
			return image;
	}
    return [super dragImageForRowsWithIndexes:dragRows tableColumns:tableColumns event:dragEvent offset:dragImageOffset];
}

- (BOOL)validateUserInterfaceItem:(id<NSValidatedUserInterfaceItem>)item {
    if ([item action] == @selector(delete:))
        return [self canDelete];
    else if ([item action] == @selector(copy:))
        return [self canCopy];
    else if ([item action] == @selector(cut:))
        return [self canCut];
    else if ([item action] == @selector(paste:))
        return [self canPaste];
    else if ([item action] == @selector(duplicate:))
        return [self canDuplicate];
    else if ([item action] == @selector(insertNewlineIgnoringFieldEditor:))
        return [[self delegate] respondsToSelector:@selector(tableViewInsertNewlineIgnoringFieldEditor:)];
    else if ([item action] == @selector(insertNewline:))
        return [[self delegate] respondsToSelector:@selector(tableViewInsertNewline:)];
    else if ([item action] == @selector(insertSpace:))
        return [[self delegate] respondsToSelector:@selector(tableViewInsertSpace:)];
    else if ([item action] == @selector(insertShiftSpace:))
        return [[self delegate] respondsToSelector:@selector(tableViewInsertShiftSpace:)];
    else if ([item action] == @selector(invertSelection:))
        return [self allowsMultipleSelection];
    else if ([[BDSKTableView superclass] instancesRespondToSelector:_cmd])
        return [super validateUserInterfaceItem:item];
    else
        return YES;
}

- (NSFont *)font {
    return font;
}

- (void)setFont:(NSFont *)newFont {
    if (font != newFont) {
        font = newFont;
        
        for (NSTableColumn *tc in [self tableColumns]) {
            NSCell *cell = [tc dataCell];
            if ([cell type] == NSTextCellType)
                [cell setFont:newFont];
        }
        
        [self enumerateAvailableRowViewsUsingBlock:^(NSTableRowView *rowView, NSInteger row){
            NSInteger i, iMax = [rowView numberOfColumns];
            for (i = 0; i < iMax; i++) {
                id view = [rowView viewAtColumn:i];
                if ([view respondsToSelector:@selector(setFont:)])
                    [view setFont:font];
                else if ([view respondsToSelector:@selector(textField)])
                    [[view textField] setFont:font];
            }
        }];
        
        [self setRowHeight:[self rowHeightForFont:font]];
        
        [self noteHeightOfRowsWithIndexesChanged:[NSIndexSet indexSetWithIndexesInRange:NSMakeRange(0, [self numberOfRows])]];
    }
}

- (CGFloat)rowHeightForFont:(NSFont *)aFont {
    CGFloat rowHeight = [aFont defaultViewLineHeight];
    if ([self selectionHighlightStyle] == NSTableViewSelectionHighlightStyleSourceList)
        rowHeight += 2.0;
    return rowHeight;
}

#pragma mark SKTypeSelectHelper datasource protocol

- (NSArray *)typeSelectHelperSelectionStrings:(BDSKTypeSelectHelper *)aTypeSelectHelper {
    if ([[self delegate] respondsToSelector:@selector(tableView:typeSelectHelperSelectionStrings:)])
        return [[self delegate] tableView:self typeSelectHelperSelectionStrings:aTypeSelectHelper];
    return nil;
}

- (NSUInteger)typeSelectHelperCurrentlySelectedIndex:(BDSKTypeSelectHelper *)aTypeSelectHelper {
    return [[self selectedRowIndexes] lastIndex];
}

- (void)typeSelectHelper:(BDSKTypeSelectHelper *)aTypeSelectHelper selectItemAtIndex:(NSUInteger)itemIndex {
    [self selectRowIndexes:[NSIndexSet indexSetWithIndex:itemIndex] byExtendingSelection:NO];
    [self scrollRowToVisible:itemIndex];
}

- (void)typeSelectHelper:(BDSKTypeSelectHelper *)aTypeSelectHelper didFailToFindMatchForSearchString:(NSString *)searchString {
    if ([[self delegate] respondsToSelector:@selector(tableView:typeSelectHelper:didFailToFindMatchForSearchString:)])
        [[self delegate] tableView:self typeSelectHelper:aTypeSelectHelper didFailToFindMatchForSearchString:searchString];
}

- (void)typeSelectHelper:(BDSKTypeSelectHelper *)aTypeSelectHelper updateSearchString:(NSString *)searchString {
    if ([[self delegate] respondsToSelector:@selector(tableView:typeSelectHelper:updateSearchString:)])
        [[self delegate] tableView:self typeSelectHelper:aTypeSelectHelper updateSearchString:searchString];
}

@end
