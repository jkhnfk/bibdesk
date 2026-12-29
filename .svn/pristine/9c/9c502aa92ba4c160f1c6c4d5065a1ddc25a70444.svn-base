//
//  BDSKSearchBookmarkController.m
//  Bibdesk
//
//  Created by Christiaan Hofman on 3/26/07.
/*
 This software is Copyright (c) 2007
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

#import "BDSKSearchBookmarkController.h"
#import "BDSKSearchBookmark.h"
#import "BDSKServerInfo.h"
#import "BDSKSearchGroupSheetController.h"
#import "BDSKStringConstants.h"
#import "NSImage_BDSKExtensions.h"
#import "NSMenu_BDSKExtensions.h"
#import "BDSKOutlineView.h"
#import "NSWindowController_BDSKExtensions.h"
#import "NSAnimationContext_BDSKExtensions.h"
#import "NSTableView_BDSKExtensions.h"
#import "NSPasteboard_BDSKExtensions.h"
#import "BibDocument_Groups.h"

#define BDSKSearchBookmarksWindowFrameAutosaveName @"BDSKSearchBookmarksWindow"

#define BDSKPasteboardTypeSearchBookmarkRows @"edu.ucsd.mmccrack.bibdesk.pasteboard.search-bookmark-rows"

#define BDSKSearchBookmarksToolbarIdentifier                    @"BDSKSearchBookmarksToolbarIdentifier"
#define BDSKSearchBookmarksNewFolderToolbarItemIdentifier       @"BDSKSearchBookmarksNewFolderToolbarItemIdentifier"
#define BDSKSearchBookmarksNewSeparatorToolbarItemIdentifier    @"BDSKSearchBookmarksNewSeparatorToolbarItemIdentifier"
#define BDSKSearchBookmarksDeleteToolbarItemIdentifier          @"BDSKSearchBookmarksDeleteToolbarItemIdentifier"
#define BDSKSearchBookmarksEditToolbarItemIdentifier            @"BDSKSearchBookmarksEditToolbarItemIdentifier"

#define BDSKSearchBookmarksTouchBarIdentifier  @"edu.ucsd.mmccrack.bibdesk.touchbar.searchBookmarks"
#define BDSKTouchBarItemIdentifierNewFolder    @"edu.ucsd.mmccrack.bibdesk.touchbar-item.newFolder"
#define BDSKTouchBarItemIdentifierNewSeparator @"edu.ucsd.mmccrack.bibdesk.touchbar-item.newSeparator"
#define BDSKTouchBarItemIdentifierDelete       @"edu.ucsd.mmccrack.bibdesk.touchbar-item.delete"
#define BDSKTouchBarItemIdentifierEdit         @"edu.ucsd.mmccrack.bibdesk.touchbar-item.edit"

#define CHILDREN_KEY    @"children"
#define LABEL_KEY       @"label"
#define INFO_KEY        @"info"
#define SEARCHTERM_KEY  @"searchTerm"

#define INDENT 9.0
#define OLD_INDENT 16.0

static char BDSKSearchBookmarkPropertiesObservationContext;

@interface BDSKSearchBookmarkController ()
- (void)setupToolbar;
- (void)endEditing;
- (void)startObservingBookmarks:(NSArray *)newBookmarks;
- (void)stopObservingBookmarks:(NSArray *)oldBookmarks;
@end

@implementation BDSKSearchBookmarkController

@synthesize outlineView, addFolderButton, addSeparatorButton, deleteButton, editButton, bookmarkRoot;
@dynamic undoManager;

static BDSKSearchBookmarkController *sharedBookmarkController = nil;

+ (BDSKSearchBookmarkController *)sharedBookmarkController {
    if (sharedBookmarkController == nil)
        (void)[[self alloc] init];
    return sharedBookmarkController;
}

+ (id)allocWithZone:(NSZone *)zone {
    return sharedBookmarkController ?: [super allocWithZone:zone];
}

- (instancetype)init {
    if (sharedBookmarkController == nil) {
        self = [super initWithWindow:nil];
        if (self) {
            NSArray *bookmarksData = [[NSUserDefaults standardUserDefaults] arrayForKey:BDSKSearchGroupBookmarksKey];
            
            bookmarkRoot = [[BDSKSearchBookmark alloc] initRootWithChildrenDictionaries:bookmarksData];
            [self startObservingBookmarks:@[bookmarkRoot]];
        }
        sharedBookmarkController = self;
    } else if (self != sharedBookmarkController) {
        BDSKASSERT_NOT_REACHED("shouldn't be able to create multiple instances");
        self = sharedBookmarkController;
    }
    return self;
}

- (instancetype)initWithWindow:(NSWindow *)window {
    return [self init];
}

- (instancetype)initWithCoder:(NSCoder *)coder {
    return [self init];
}

- (void)encodeWithCoder:(NSCoder *)coder {}

- (NSString *)windowNibName {
    return @"SearchBookmarksWindow";
}

- (void)windowDidLoad {
    [self setupToolbar];
    [self setWindowFrameAutosaveName:BDSKSearchBookmarksWindowFrameAutosaveName];
    [outlineView setAutoresizesOutlineColumn:NO];
    [outlineView setStronglyReferencesItems:YES];
    [outlineView registerForDraggedTypes:@[BDSKPasteboardTypeSearchBookmarkRows, NSPasteboardTypeFileURL, NSFilenamesPboardType]];
    [outlineView setDraggingSourceOperationMask:NSDragOperationMove forLocal:YES];
    [outlineView setDraggingSourceOperationMask:NSDragOperationDelete forLocal:NO];
    [outlineView setDoubleAction:@selector(editAction:)];
    [outlineView setTarget:self];
    [outlineView sizeToFit];
    if ([outlineView numberOfRows] > 0)
        [outlineView scrollRowToVisible:0];
}

static NSArray *minimumCoverForBookmarks(NSArray *items) {
    BDSKSearchBookmark *lastBm = nil;
    NSMutableArray *minimalCover = [NSMutableArray array];
    
    for (BDSKSearchBookmark *bm in items) {
        if ([bm isDescendantOf:lastBm] == NO) {
            [minimalCover addObject:bm];
            lastBm = bm;
        }
    }
    return minimalCover;
}

- (void)saveBookmarks {
    [[NSUserDefaults standardUserDefaults] setObject:[[bookmarkRoot children] valueForKey:@"dictionaryValue"] forKey:BDSKSearchGroupBookmarksKey];
}

#define OV_ITEM(parent) (parent == bookmarkRoot ? nil : parent)

- (void)insertBookmarks:(NSArray *)newBookmarks atIndexes:(NSIndexSet *)indexes ofBookmark:(BDSKSearchBookmark *)parent animate:(BOOL)animate {
    NSTableViewAnimationOptions options = NSTableViewAnimationEffectGap | NSTableViewAnimationSlideDown;
    if (animate == NO || [self isWindowVisible] == NO || [NSAnimationContext defaultAnimationTimeInterval] <= 0.0)
        options = NSTableViewAnimationEffectNone;
    if (needsBeginUpdates) {
        [outlineView beginUpdates];
        needsBeginUpdates = NO;
    }
    [outlineView insertItemsAtIndexes:indexes inParent:OV_ITEM(parent) withAnimation:options];
    [parent insertChildren:newBookmarks atIndexes:indexes];
}

- (void)removeBookmarksAtIndexes:(NSIndexSet *)indexes ofBookmark:(BDSKSearchBookmark *)parent animate:(BOOL)animate {
    NSTableViewAnimationOptions options = NSTableViewAnimationEffectGap | NSTableViewAnimationSlideUp;
    if (animate == NO || [self isWindowVisible] == NO || [NSAnimationContext defaultAnimationTimeInterval] <= 0.0)
        options = NSTableViewAnimationEffectNone;
    if (needsBeginUpdates) {
        [outlineView beginUpdates];
        needsBeginUpdates = NO;
    }
    [outlineView removeItemsAtIndexes:indexes inParent:OV_ITEM(parent) withAnimation:options];
    [parent removeChildrenAtIndexes:indexes];
}

- (void)moveBookmarkAtIndex:(NSUInteger)fromIndex ofBookmark:(BDSKSearchBookmark *)fromParent toIndex:(NSUInteger)toIndex ofBookmark:(BDSKSearchBookmark *)toParent {
    [outlineView moveItemAtIndex:fromIndex inParent:OV_ITEM(fromParent) toIndex:toIndex inParent:OV_ITEM(toParent)];
    BDSKSearchBookmark *bookmark = [fromParent objectInChildrenAtIndex:fromIndex];
    [fromParent removeObjectFromChildrenAtIndex:fromIndex];
    [toParent insertObject:bookmark inChildrenAtIndex:toIndex];
}

- (void)insertBookmark:(BDSKSearchBookmark *)bookmark atIndex:(NSUInteger)anIndex ofBookmark:(BDSKSearchBookmark *)parent animate:(BOOL)animate {
    [outlineView beginUpdates];
    [self insertBookmarks:@[bookmark] atIndexes:[NSIndexSet indexSetWithIndex:anIndex] ofBookmark:parent animate:animate];
    [outlineView endUpdates];
}

- (void)removeBookmarkAtIndex:(NSUInteger)anIndex ofBookmark:(BDSKSearchBookmark *)parent animate:(BOOL)animate {
    [outlineView beginUpdates];
    [self removeBookmarksAtIndexes:[NSIndexSet indexSetWithIndex:anIndex] ofBookmark:parent animate:animate];
    [outlineView endUpdates];
}

- (void)addBookmark:(BDSKSearchBookmark *)bookmark {
    NSInteger rowIndex = [outlineView clickedRow];
    NSIndexSet *indexes = [outlineView selectedRowIndexes];
    if (rowIndex != -1 && [indexes containsIndex:rowIndex] == NO)
        indexes = [NSIndexSet indexSetWithIndex:rowIndex];
    rowIndex = [indexes lastIndex];
    
    BDSKSearchBookmark *item = bookmarkRoot;
    NSUInteger idx = [bookmarkRoot countOfChildren];
    
    if (rowIndex != NSNotFound) {
        BDSKSearchBookmark *selectedItem = [outlineView itemAtRow:rowIndex];
        if ([outlineView isItemExpanded:selectedItem]) {
            item = selectedItem;
            idx = [item countOfChildren];
        } else {
            item = [selectedItem parent];
            idx = [[item children] indexOfObject:selectedItem] + 1;
        }
    }
    
    [self insertBookmark:bookmark atIndex:idx ofBookmark:item animate:YES];
    
    NSInteger row = [outlineView rowForItem:bookmark];
    [outlineView selectRowIndexes:[NSIndexSet indexSetWithIndex:row] byExtendingSelection:NO];
}

#pragma mark Actions

- (IBAction)insertBookmarkFolder:(id)sender {
    BDSKSearchBookmark *folder = [[BDSKSearchBookmark alloc] initFolderWithLabel:NSLocalizedString(@"Folder", @"default folder name")];
    [self addBookmark:folder];
    
    CGFloat delay = [NSAnimationContext defaultAnimationTimeInterval] > 0.0 ? 0.25 : 0.0;
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(delay * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        NSInteger row = [outlineView rowForItem:folder];
        [outlineView editColumn:0 row:row withEvent:nil select:YES];
    });
}

- (IBAction)insertBookmarkSeparator:(id)sender {
    BDSKSearchBookmark *separator = [[BDSKSearchBookmark alloc] initSeparator];
    [self addBookmark:separator];
}

- (IBAction)deleteBookmark:(id)sender {
    [outlineView delete:sender];
}

- (IBAction)editAction:(id)sender {
    NSInteger rowIndex = [[outlineView selectedRowIndexes] lastIndex];
    if (rowIndex != NSNotFound) {
        BDSKSearchBookmark *selectedItem = [outlineView itemAtRow:rowIndex];
        if ([selectedItem bookmarkType] == BDSKSearchBookmarkTypeBookmark) {
            NSDictionary *oldInfo = [selectedItem info];
            BDSKServerInfo *serverInfo = [[BDSKServerInfo alloc] initWithDictionary:oldInfo];
            BDSKSearchGroupSheetController *sheetController = [[BDSKSearchGroupSheetController alloc] initWithServerInfo:serverInfo];
            [sheetController beginSheetModalForWindow:[self window] completionHandler:^(NSModalResponse result){
                if (result == NSModalResponseOK) {
                    NSMutableDictionary *info = [[[sheetController serverInfo] dictionaryValue] mutableCopy];
                    [info setValue:[oldInfo valueForKey:@"search term"] forKey:@"search term"];
                    [info setValue:[oldInfo valueForKey:@"history"] forKey:@"history"];
                    [info setValue:[oldInfo valueForKey:@"class"] forKey:@"class"];
                    [selectedItem setInfo:info];
                }
            }];
        }
    }
}

- (void)endEditing {
    if ([outlineView editedTextRow] != -1 && [[self window] makeFirstResponder:outlineView] == NO)
        [[self window] endEditingFor:nil];
}

- (BOOL)validateMenuItem:(NSMenuItem *)menuItem {
    if ([menuItem action] == @selector(editAction:)) {
        return [outlineView numberOfSelectedRows] == 1 && [[[outlineView selectedItems] lastObject] bookmarkType] == BDSKSearchBookmarkTypeBookmark;
    }
    return YES;
}

#pragma mark NSMenu delegate

- (void)addItemForBookmark:(BDSKSearchBookmark *)bookmark toMenu:(NSMenu *)menu {
    if ([bookmark bookmarkType] == BDSKSearchBookmarkTypeFolder) {
        NSString *label = [bookmark label] ?: @"";
        NSMenu *submenu = [[NSMenu alloc] initWithTitle:label];
        [submenu setDelegate:self];
        NSMenuItem *item = [menu addItemWithTitle:label submenu:submenu];
        [item setRepresentedObject:bookmark];
        [item setImageAndSize:[bookmark icon]];
        [bookmark setMenuNeedsUpdate:YES];
    } else if ([bookmark bookmarkType] == BDSKSearchBookmarkTypeSeparator) {
        [menu addItem:[NSMenuItem separatorItem]];
    } else {
        NSString *label = [bookmark label] ?: @"";
        NSMenuItem *item = [menu addItemWithTitle:label action:@selector(newSearchGroupFromBookmark:)  keyEquivalent:@""];
        [item setRepresentedObject:bookmark];
        [item setImageAndSize:[bookmark icon]];
    }
}

- (void)updateMenu:(NSMenu *)menu {
    BOOL isMain = [menu supermenu] == [NSApp mainMenu];
    BDSKSearchBookmark *bookmark = isMain ? [self bookmarkRoot] : [[menu supermenuItem] representedObject];
    
    if ([bookmark isKindOfClass:[BDSKSearchBookmark class]] == NO || [bookmark menuNeedsUpdate] == NO)
        return;

    NSArray *bookmarks = [bookmark children];
    if (isMain) {
        NSInteger i = [menu numberOfItems];
        while (i-- > 0 && ([[menu itemAtIndex:i] isSeparatorItem] || [[menu itemAtIndex:i] representedObject]))
            [menu removeItemAtIndex:i];
        if ([bookmarks count] > 0)
            [menu addItem:[NSMenuItem separatorItem]];
    } else {
        [menu removeAllItems];
    }
    for (BDSKSearchBookmark *bm in bookmarks)
        [self addItemForBookmark:bm toMenu:menu];
    [bookmark setMenuNeedsUpdate:NO];
}

- (void)menuNeedsUpdate:(NSMenu *)menu {
    [self updateMenu:menu];
}

- (BOOL)menuHasKeyEquivalent:(NSMenu *)menu forEvent:(NSEvent *)event target:(id *)target action:(SEL *)action {
    if ([[NSUserDefaults standardUserDefaults] objectForKey:@"NSUserKeyEquivalents"])
        [self updateMenu:menu];
    return NO;
}

#pragma mark Undo support

- (void)handleWillUndoChange:(NSNotification *)notification {
    needsBeginUpdates = YES;
}

- (void)handleDidUndoChange:(NSNotification *)notification {
    if (needsBeginUpdates == NO)
        [outlineView endUpdates];
    needsBeginUpdates = NO;
}

- (NSUndoManager *)undoManager {
    if(undoManager == nil) {
        undoManager = [[NSUndoManager alloc] init];
        NSNotificationCenter *nc = [NSNotificationCenter defaultCenter];
        [nc addObserver:self selector:@selector(handleWillUndoChange:) name:NSUndoManagerWillUndoChangeNotification object:undoManager];
        [nc addObserver:self selector:@selector(handleWillUndoChange:) name:NSUndoManagerWillRedoChangeNotification object:undoManager];
        [nc addObserver:self selector:@selector(handleDidUndoChange:) name:NSUndoManagerDidUndoChangeNotification object:undoManager];
        [nc addObserver:self selector:@selector(handleDidUndoChange:) name:NSUndoManagerDidRedoChangeNotification object:undoManager];
    }
    return undoManager;
}

- (NSUndoManager *)windowWillReturnUndoManager:(NSWindow *)sender {
    return [self undoManager];
}

- (void)startObservingBookmarks:(NSArray *)newBookmarks {
    for (BDSKSearchBookmark *bm in newBookmarks) {
        if ([bm bookmarkType] != BDSKSearchBookmarkTypeSeparator) {
            [bm addObserver:self forKeyPath:LABEL_KEY options:(NSKeyValueObservingOptionNew | NSKeyValueObservingOptionOld) context:&BDSKSearchBookmarkPropertiesObservationContext];
            [bm addObserver:self forKeyPath:INFO_KEY options:(NSKeyValueObservingOptionNew | NSKeyValueObservingOptionOld) context:&BDSKSearchBookmarkPropertiesObservationContext];
            [bm addObserver:self forKeyPath:SEARCHTERM_KEY options:(NSKeyValueObservingOptionNew | NSKeyValueObservingOptionOld) context:&BDSKSearchBookmarkPropertiesObservationContext];
            if ([bm bookmarkType] == BDSKSearchBookmarkTypeFolder) {
                [bm addObserver:self forKeyPath:CHILDREN_KEY options:(NSKeyValueObservingOptionNew | NSKeyValueObservingOptionOld) context:&BDSKSearchBookmarkPropertiesObservationContext];
                [self startObservingBookmarks:[bm children]];
            }
        }
    }
}

- (void)stopObservingBookmarks:(NSArray *)oldBookmarks {
    for (BDSKSearchBookmark *bm in oldBookmarks) {
        if ([bm bookmarkType] != BDSKSearchBookmarkTypeSeparator) {
            [bm removeObserver:self forKeyPath:LABEL_KEY context:&BDSKSearchBookmarkPropertiesObservationContext];
            [bm removeObserver:self forKeyPath:INFO_KEY context:&BDSKSearchBookmarkPropertiesObservationContext];
            [bm removeObserver:self forKeyPath:SEARCHTERM_KEY context:&BDSKSearchBookmarkPropertiesObservationContext];
            if ([bm bookmarkType] == BDSKSearchBookmarkTypeFolder) {
                [bm removeObserver:self forKeyPath:CHILDREN_KEY context:&BDSKSearchBookmarkPropertiesObservationContext];
                [self stopObservingBookmarks:[bm children]];
            }
        }
    }
}

#pragma mark KVO

- (void)observeValueForKeyPath:(NSString *)keyPath ofObject:(id)object change:(NSDictionary *)change context:(void *)context {
    if (context == &BDSKSearchBookmarkPropertiesObservationContext) {
        BDSKSearchBookmark *bookmark = (BDSKSearchBookmark *)object;
        id newValue = [change objectForKey:NSKeyValueChangeNewKey];
        id oldValue = [change objectForKey:NSKeyValueChangeOldKey];
        NSIndexSet *indexes = [[change objectForKey:NSKeyValueChangeIndexesKey] copy];
        
        if ([newValue isEqual:[NSNull null]]) newValue = nil;
        if ([oldValue isEqual:[NSNull null]]) oldValue = nil;
        
        switch ([[change objectForKey:NSKeyValueChangeKindKey] unsignedIntegerValue]) {
            case NSKeyValueChangeSetting:
                if ([keyPath isEqualToString:CHILDREN_KEY]) {
                    NSMutableArray *old = [NSMutableArray arrayWithArray:oldValue];
                    NSMutableArray *new = [NSMutableArray arrayWithArray:newValue];
                    [old removeObjectsInArray:newValue];
                    [new removeObjectsInArray:oldValue];
                    [self stopObservingBookmarks:old];
                    [self startObservingBookmarks:new];
                    if ([oldValue count])
                        [[[self undoManager] prepareWithInvocationTarget:self] insertBookmarks:[oldValue copy] atIndexes:indexes ofBookmark:bookmark animate:YES];
                    NSUInteger count = [newValue count];
                    if (count)
                        [[[self undoManager] prepareWithInvocationTarget:self] removeBookmarksAtIndexes:[NSIndexSet indexSetWithIndexesInRange:NSMakeRange(0, count)] ofBookmark:bookmark animate:YES];
                } else if ([keyPath isEqualToString:LABEL_KEY]) {
                    [[[self undoManager] prepareWithInvocationTarget:bookmark] setLabel:oldValue];
                } else if ([keyPath isEqualToString:SEARCHTERM_KEY]) {
                    [[[self undoManager] prepareWithInvocationTarget:bookmark] setSearchTerm:oldValue];
                } else if ([keyPath isEqualToString:INFO_KEY]) {
                    [[[self undoManager] prepareWithInvocationTarget:bookmark] setInfo:[oldValue copy]];
                }
                break;
            case NSKeyValueChangeInsertion:
                if ([keyPath isEqualToString:CHILDREN_KEY]) {
                    [self startObservingBookmarks:newValue];
                    [[[self undoManager] prepareWithInvocationTarget:self] removeBookmarksAtIndexes:indexes ofBookmark:bookmark animate:YES];
                }
                break;
            case NSKeyValueChangeRemoval:
                if ([keyPath isEqualToString:CHILDREN_KEY]) {
                    [self stopObservingBookmarks:oldValue];
                    [[[self undoManager] prepareWithInvocationTarget:self] insertBookmarks:[oldValue copy] atIndexes:indexes ofBookmark:bookmark animate:YES];
                }
                break;
            case NSKeyValueChangeReplacement:
                if ([keyPath isEqualToString:CHILDREN_KEY]) {
                    [self stopObservingBookmarks:oldValue];
                    [self startObservingBookmarks:newValue];
                    [[[self undoManager] prepareWithInvocationTarget:self] insertBookmarks:[oldValue copy] atIndexes:indexes ofBookmark:bookmark animate:YES];
                    [[[self undoManager] prepareWithInvocationTarget:self] removeBookmarksAtIndexes:indexes ofBookmark:bookmark animate:YES];
                }
                break;
        }
        
        if ([keyPath isEqualToString:CHILDREN_KEY])
            [bookmark setMenuNeedsUpdate:YES];
        else if ([keyPath isEqualToString:LABEL_KEY])
            [[bookmark parent] setMenuNeedsUpdate:YES];
        
        [self saveBookmarks];
    } else {
        [super observeValueForKeyPath:keyPath ofObject:object change:change context:context];
    }
}

#pragma mark NSOutlineView datasource methods

- (NSInteger)outlineView:(NSOutlineView *)ov numberOfChildrenOfItem:(id)item {
    return [[(item ?: bookmarkRoot) children] count];
}

- (BOOL)outlineView:(NSOutlineView *)ov isItemExpandable:(id)item {
    return [item bookmarkType] == BDSKSearchBookmarkTypeFolder;
}

- (id)outlineView:(NSOutlineView *)ov child:(NSInteger)idx ofItem:(id)item {
    return [[(item ?: bookmarkRoot) children] objectAtIndex:idx];
}

- (id)outlineView:(NSOutlineView *)ov objectValueForTableColumn:(NSTableColumn *)tableColumn byItem:(id)item {
    return item;
}

- (id<NSPasteboardWriting>)outlineView:(NSOutlineView *)ov pasteboardWriterForItem:(id)item {
    NSPasteboardItem *pbItem = [[NSPasteboardItem alloc] init];
    [pbItem setData:[NSData data] forType:BDSKPasteboardTypeSearchBookmarkRows];
    return pbItem;
}

- (void)outlineView:(NSOutlineView *)ov draggingSession:(NSDraggingSession *)session willBeginAtPoint:(NSPoint)screenPoint forItems:(NSArray *)draggedItems {
    draggedBookmarks = nil;
    draggedBookmarks = minimumCoverForBookmarks(draggedItems);
}

- (void)outlineView:(NSOutlineView *)ov updateDraggingItemsForDrag:(id<NSDraggingInfo>)draggingInfo {
    if ([draggingInfo draggingSource] != ov) {
        NSArray *classes = @[[NSURL class]];
        NSDictionary *searchOptions = @{NSPasteboardURLReadingFileURLsOnlyKey:@YES, NSPasteboardURLReadingContentsConformToTypesKey:@[@"net.sourceforge.bibdesk.bdsksearch"]};
        NSTableColumn *tableColumn = [ov outlineTableColumn];
        NSTableCellView *view = [ov makeViewWithIdentifier:[tableColumn identifier] owner:self];
        __block NSInteger validCount = 0;
        NSRect frame = NSMakeRect(0.0, 0.0, [tableColumn width], [ov rowHeight]);
        if (@available(macOS 11.0, *))
            frame.size.width -= INDENT;
        else
            frame.size.width -= OLD_INDENT;
        [view setFrame:frame];
        frame.origin = [draggingInfo draggingLocation];
        
        [draggingInfo enumerateDraggingItemsWithOptions:NSDraggingItemEnumerationClearNonenumeratedImages forView:ov classes:classes searchOptions:searchOptions usingBlock:^(NSDraggingItem *draggingItem, NSInteger idx, BOOL *stop){
            NSURL *fileURL = [draggingItem item];
            NSString *label = [[fileURL lastPathComponent] stringByDeletingPathExtension];
            BDSKSearchBookmark *bookmark = [[BDSKSearchBookmark alloc] initWithInfo:@{} label:label];
            if (bookmark) {
                [draggingItem setImageComponentsProvider:^{
                    [view setObjectValue:bookmark];
                    return [view draggingImageComponents];
                }];
                [draggingItem setDraggingFrame:frame];
                validCount++;
            } else {
                [draggingItem setImageComponentsProvider:nil];
            }
        }];
        [draggingInfo setNumberOfValidItemsForDrop:validCount];
        [draggingInfo setDraggingFormation:NSDraggingFormationList];
    }
}

- (NSDragOperation)outlineView:(NSOutlineView *)ov validateDrop:(id <NSDraggingInfo>)info proposedItem:(id)item proposedChildIndex:(NSInteger)idx {
    NSPasteboard *pboard = [info draggingPasteboard];
    if ([info draggingSource] == ov && 
        [pboard canReadItemWithDataConformingToTypes:@[BDSKPasteboardTypeSearchBookmarkRows]]) {
        if (idx == NSOutlineViewDropOnItemIndex) {
            if ([item bookmarkType] == BDSKSearchBookmarkTypeFolder && [outlineView isItemExpanded:item]) {
                [ov setDropItem:item dropChildIndex:0];
            } else if (item) {
                [ov setDropItem:(BDSKSearchBookmark *)[item parent] == bookmarkRoot ? nil : [item parent] dropChildIndex:[[[item parent] children] indexOfObject:item] + 1];
            } else {
                [ov setDropItem:nil dropChildIndex:[[bookmarkRoot children] count]];
            }
        }
        return [item isDescendantOfArray:draggedBookmarks] ? NSDragOperationNone : NSDragOperationMove;
    } else if ([pboard canReadFileURLOfTypes:@[@"net.sourceforge.bibdesk.bdsksearch"]]) {
        if (idx == NSOutlineViewDropOnItemIndex && (item == nil || [item bookmarkType] != BDSKSearchBookmarkTypeBookmark)) {
            if ([item bookmarkType] == BDSKSearchBookmarkTypeFolder && [outlineView isItemExpanded:item]) {
                [ov setDropItem:item dropChildIndex:0];
            } else if (item) {
                [ov setDropItem:(BDSKSearchBookmark *)[item parent] == bookmarkRoot ? nil : [item parent] dropChildIndex:[[[item parent] children] indexOfObject:item] + 1];
            } else {
                [ov setDropItem:nil dropChildIndex:[[bookmarkRoot children] count]];
            }
        }
        return NSDragOperationEvery;
    }
    return NSDragOperationNone;
}

- (BOOL)outlineView:(NSOutlineView *)ov acceptDrop:(id <NSDraggingInfo>)info item:(id)item childIndex:(NSInteger)idx {
    NSPasteboard *pboard = [info draggingPasteboard];
    
    if ([info draggingSource] == ov &&
        [pboard canReadItemWithDataConformingToTypes:@[BDSKPasteboardTypeSearchBookmarkRows]]) {
        NSMutableArray *movedBookmarks = [NSMutableArray array];
        NSMutableIndexSet *indexes = [NSMutableIndexSet indexSet];
        
        if (item == nil) item = bookmarkRoot;
        
        [self endEditing];
        
        [ov beginUpdates];
        for (BDSKSearchBookmark *bookmark in draggedBookmarks) {
            BDSKSearchBookmark *parent = [bookmark parent];
            NSInteger bookmarkIndex = [[parent children] indexOfObject:bookmark];
            if (item == parent) {
                if (idx > bookmarkIndex)
                    idx--;
                if (idx == bookmarkIndex) {
                    idx++;
                    continue;
                }
            }
            [self moveBookmarkAtIndex:bookmarkIndex ofBookmark:parent toIndex:idx++ ofBookmark:item];
            [movedBookmarks addObject:bookmark];
        }
        [ov endUpdates];
        
        for (BDSKSearchBookmark *bookmark in movedBookmarks) {
            NSInteger row = [outlineView rowForItem:bookmark];
            if (row != -1)
                [indexes addIndex:row];
        }
        if ([indexes count])
            [outlineView selectRowIndexes:indexes byExtendingSelection:NO];
        
        return YES;
    } else {
        NSArray *fileURLs = [pboard readFileURLsOfTypes:@[@"net.sourceforge.bibdesk.bdsksearch"]];
        if ([fileURLs count] > 0) {
            if (idx == NSOutlineViewDropOnItemIndex && [item bookmarkType] == BDSKSearchBookmarkTypeBookmark) {
                NSURL *fileURL = [fileURLs objectAtIndex:0];
                NSMutableDictionary *dict = [[NSMutableDictionary alloc] initWithContentsOfURL:fileURL error:NULL];
                if (dict) {
                    NSDictionary *oldInfo = [item info];
                    [dict setValue:[oldInfo valueForKey:@"search term"] forKey:@"search term"];
                    [dict setValue:[oldInfo valueForKey:@"history"] forKey:@"history"];
                    [item setInfo:dict];
                }
            } else {
                if (idx == NSOutlineViewDropOnItemIndex)
                    idx = [[item children] count];
                NSMutableArray *newBookmarks = [NSMutableArray array];
                for (NSURL *fileURL in fileURLs) {
                    NSDictionary *dict = [[NSDictionary alloc] initWithContentsOfURL:fileURL error:NULL];
                    if (dict) {
                        NSString *label = [[fileURL lastPathComponent] stringByDeletingPathExtension];
                        BDSKSearchBookmark *bookmark = [[BDSKSearchBookmark alloc] initWithInfo:dict label:label];
                        if (bookmark)
                            [newBookmarks addObject:bookmark];
                    }
                }
                [self endEditing];
                NSMutableIndexSet *indexes = [NSMutableIndexSet indexSetWithIndexesInRange:NSMakeRange(idx, [newBookmarks count])];
                [ov beginUpdates];
                [self insertBookmarks:newBookmarks atIndexes:indexes ofBookmark:item animate:YES];
                [ov endUpdates];
                if (item == bookmarkRoot || [outlineView isItemExpanded:item]) {
                    if (item == bookmarkRoot)
                        [indexes shiftIndexesStartingAtIndex:0 by:[outlineView rowForItem:item] + 1];
                    [outlineView selectRowIndexes:indexes byExtendingSelection:NO];
                }
            }
            return YES;
        }
    }
    return NO;
}

- (void)outlineView:(NSOutlineView *)ov concludeDragOperation:(NSDragOperation)operation {
    if (operation == NSDragOperationDelete && [draggedBookmarks count])
        [self outlineView:ov deleteItems:draggedBookmarks];
    draggedBookmarks = nil;
}

- (BOOL)outlineView:(NSOutlineView *)ov canCopyItems:(NSArray *)items {
    return NO;
}

#pragma mark NSOutlineView delegate methods

- (NSView *)outlineView:(NSOutlineView *)ov viewForTableColumn:(NSTableColumn *)tableColumn item:(id)item {
    BOOL isSep = ([item bookmarkType] == BDSKSearchBookmarkTypeSeparator);
    NSString *identifier = isSep ? @"separator" : [tableColumn identifier];
    NSTableCellView *view = [ov makeViewWithIdentifier:identifier owner:self];
    if (@available(macOS 11.0, *)) {} else {
        BOOL isLast = [[tableColumn identifier] isEqualToString:@"server"];
        if (isLast || isSep) {
            for (NSLayoutConstraint *constraint in [view constraints]) {
                if ([constraint firstItem] == view && [constraint firstAttribute] == NSLayoutAttributeTrailing) {
                    [constraint setConstant:isSep == NO ? 4.0 : isLast ? 2.0 : 0.0];
                    break;
                }
            }
        }
    }
    if ([identifier isEqualToString:@"server"])
        [[view textField] setTextColor:[item bookmarkType] == BDSKSearchBookmarkTypeBookmark ? [NSColor controlTextColor] : [NSColor disabledControlTextColor]];
    else if ([identifier isEqualToString:@"search term"])
        [[view textField] setEnabled:[item bookmarkType] == BDSKSearchBookmarkTypeBookmark];
    return view;
}

- (void)outlineViewSelectionDidChange:(NSNotification *)notification {
    BOOL enabled = [outlineView numberOfSelectedRows] > 0;
    [deleteButton setEnabled:enabled];
    [deleteTouchBarButton setEnabled:enabled];
    enabled = [outlineView numberOfSelectedRows] == 1 && [[[outlineView selectedItems] lastObject] bookmarkType] == BDSKSearchBookmarkTypeBookmark;
    [editButton setEnabled:enabled];
    [editTouchBarButton setEnabled:enabled];
}

- (void)outlineView:(NSOutlineView *)ov deleteItems:(NSArray *)items {
    [self endEditing];
    
    [ov beginUpdates];
    NSMutableIndexSet *indexes = [NSMutableIndexSet indexSet];
    BDSKSearchBookmark *parent = nil;
    for (BDSKSearchBookmark *item in minimumCoverForBookmarks(items)) {
        BDSKSearchBookmark *itemParent = [item parent];
        NSUInteger itemIndex = [[itemParent children] indexOfObject:item];
        if (itemIndex != NSNotFound) {
            if (itemParent != parent) {
                if (parent && [indexes count])
                    [self removeBookmarksAtIndexes:indexes ofBookmark:parent animate:YES];
                parent = itemParent;
                [indexes removeAllIndexes];
            }
            [indexes addIndex:itemIndex];
        }
    }
    if (parent && [indexes count])
        [self removeBookmarksAtIndexes:indexes ofBookmark:parent animate:YES];
    [ov endUpdates];
}

#pragma mark Toolbar

- (void)setupToolbar {
    // Create a new toolbar instance, and attach it to our document window
    NSToolbar *toolbar = [[NSToolbar alloc] initWithIdentifier:BDSKSearchBookmarksToolbarIdentifier];
    NSToolbarItem *item;
    
    toolbarItems = [[NSMutableDictionary alloc] initWithCapacity:3];
    
    // Set up toolbar properties: Allow customization, give a default display mode, and remember state in user defaults
    [toolbar setAllowsUserCustomization: YES];
    [toolbar setAutosavesConfiguration: YES];
    [toolbar setDisplayMode: NSToolbarDisplayModeDefault];
    
    // We are the delegate
    [toolbar setDelegate: self];
    
    // Add template toolbar items
    
    item = [[NSToolbarItem alloc] initWithItemIdentifier:BDSKSearchBookmarksNewFolderToolbarItemIdentifier];
    [item setLabel:NSLocalizedString(@"New Folder", @"Toolbar item label")];
    [item setPaletteLabel:NSLocalizedString(@"New Folder", @"Toolbar item label")];
    [item setToolTip:NSLocalizedString(@"Add a New Folder", @"Tool tip message")];
    [item setView:addFolderButton];
    if (@available(macOS 11.0, *)) {} else
        [addFolderButton setImageScaling:NSImageScaleNone forSegment:0];
    [toolbarItems setObject:item forKey:BDSKSearchBookmarksNewFolderToolbarItemIdentifier];
    
    item = [[NSToolbarItem alloc] initWithItemIdentifier:BDSKSearchBookmarksNewSeparatorToolbarItemIdentifier];
    [item setLabel:NSLocalizedString(@"New Separator", @"Toolbar item label")];
    [item setPaletteLabel:NSLocalizedString(@"New Separator", @"Toolbar item label")];
    [item setToolTip:NSLocalizedString(@"Add a New Separator", @"Tool tip message")];
    [item setView:addSeparatorButton];
    if (@available(macOS 11.0, *)) {} else
        [addSeparatorButton setImageScaling:NSImageScaleNone forSegment:0];
    [toolbarItems setObject:item forKey:BDSKSearchBookmarksNewSeparatorToolbarItemIdentifier];
    
    item = [[NSToolbarItem alloc] initWithItemIdentifier:BDSKSearchBookmarksDeleteToolbarItemIdentifier];
    [item setLabel:NSLocalizedString(@"Delete", @"Toolbar item label")];
    [item setPaletteLabel:NSLocalizedString(@"Delete", @"Toolbar item label")];
    [item setToolTip:NSLocalizedString(@"Delete Selected Items", @"Tool tip message")];
    [item setView:deleteButton];
    if (@available(macOS 11.0, *)) {} else
        [deleteButton setImageScaling:NSImageScaleNone forSegment:0];
    [deleteButton setEnabled:[outlineView numberOfSelectedRows] > 0];
    [toolbarItems setObject:item forKey:BDSKSearchBookmarksDeleteToolbarItemIdentifier];
    
    item = [[NSToolbarItem alloc] initWithItemIdentifier:BDSKSearchBookmarksEditToolbarItemIdentifier];
    [item setLabel:NSLocalizedString(@"Edit", @"Toolbar item label")];
    [item setPaletteLabel:NSLocalizedString(@"Edit", @"Toolbar item label")];
    [item setToolTip:NSLocalizedString(@"Edit Selected Item", @"Tool tip message")];
    [item setView:editButton];
    if (@available(macOS 11.0, *)) {} else
        [editButton setImageScaling:NSImageScaleNone forSegment:0];
    [editButton setEnabled:[outlineView numberOfSelectedRows] == 1 && [[[outlineView selectedItems] lastObject] bookmarkType] == BDSKSearchBookmarkTypeBookmark];
    [toolbarItems setObject:item forKey:BDSKSearchBookmarksEditToolbarItemIdentifier];
    
    // Attach the toolbar to the window
    [[self window] setToolbar:toolbar];
}

- (NSToolbarItem *)toolbar:(NSToolbar *)toolbar itemForItemIdentifier:(NSString *)itemIdent willBeInsertedIntoToolbar:(BOOL)willBeInserted {
    NSToolbarItem *item = [toolbarItems objectForKey:itemIdent];
    if (willBeInserted == NO)
        item = [item copy];
    return item;
}

- (NSArray *)toolbarDefaultItemIdentifiers:(NSToolbar *)toolbar {
    return @[
        BDSKSearchBookmarksNewFolderToolbarItemIdentifier, 
        BDSKSearchBookmarksNewSeparatorToolbarItemIdentifier, 
        BDSKSearchBookmarksDeleteToolbarItemIdentifier];
}

- (NSArray *)toolbarAllowedItemIdentifiers:(NSToolbar *)toolbar {
    return @[
        BDSKSearchBookmarksNewFolderToolbarItemIdentifier, 
        BDSKSearchBookmarksNewSeparatorToolbarItemIdentifier, 
		BDSKSearchBookmarksDeleteToolbarItemIdentifier, 
		BDSKSearchBookmarksEditToolbarItemIdentifier, 
        NSToolbarFlexibleSpaceItemIdentifier, 
		NSToolbarSpaceItemIdentifier, 
		NSToolbarSeparatorItemIdentifier, 
		NSToolbarCustomizeToolbarItemIdentifier];
}

#pragma mark Touch bar

- (NSTouchBar *)makeTouchBar {
    NSTouchBar *touchBar = [[NSTouchBar alloc] init];
    [touchBar setCustomizationIdentifier:BDSKSearchBookmarksTouchBarIdentifier];
    [touchBar setDelegate:self];
    [touchBar setCustomizationAllowedItemIdentifiers:@[BDSKTouchBarItemIdentifierNewFolder, BDSKTouchBarItemIdentifierNewSeparator, BDSKTouchBarItemIdentifierDelete, BDSKTouchBarItemIdentifierEdit]];
    [touchBar setDefaultItemIdentifiers:@[BDSKTouchBarItemIdentifierNewFolder, BDSKTouchBarItemIdentifierNewSeparator, BDSKTouchBarItemIdentifierDelete]];
    return touchBar;
}

- (NSTouchBarItem *)touchBar:(NSTouchBar *)aTouchBar makeItemForIdentifier:(NSString *)identifier {
    NSCustomTouchBarItem *item = nil;
    if ([identifier isEqualToString:BDSKTouchBarItemIdentifierNewFolder]) {
        item = [[NSCustomTouchBarItem alloc] initWithIdentifier:identifier];
        if (addFolderTouchBarButton == nil)
            addFolderTouchBarButton = [NSButton buttonWithImage:[NSImage imageNamed:NSImageNameTouchBarNewFolderTemplate] target:self action:@selector(insertBookmarkFolder:)];
        [item setView:addFolderTouchBarButton];
        [item setCustomizationLabel:NSLocalizedString(@"New Folder", @"Toolbar item label")];
    } else if ([identifier isEqualToString:BDSKTouchBarItemIdentifierNewSeparator]) {
        item = [[NSCustomTouchBarItem alloc] initWithIdentifier:identifier];
        if (addSeparatorTouchBarButton == nil)
            addSeparatorTouchBarButton = [NSButton buttonWithImage:[NSImage imageNamed:BDSKImageNameTouchBarAddSeparatorTemplate] target:self action:@selector(insertBookmarkSeparator:)];
        [item setView:addSeparatorTouchBarButton];
        [item setCustomizationLabel:NSLocalizedString(@"New Separator", @"Toolbar item label")];
    } else if ([identifier isEqualToString:BDSKTouchBarItemIdentifierDelete]) {
        item = [[NSCustomTouchBarItem alloc] initWithIdentifier:identifier];
        if (deleteTouchBarButton == nil) {
            deleteTouchBarButton = [NSButton buttonWithImage:[NSImage imageNamed:NSImageNameTouchBarDeleteTemplate] target:self action:@selector(deleteBookmark:)];
            [deleteTouchBarButton setEnabled:[outlineView numberOfSelectedRows] > 0];
        }
        [item setView:deleteTouchBarButton];
        [item setCustomizationLabel:NSLocalizedString(@"Delete", @"Toolbar item label")];
    } else if ([identifier isEqualToString:BDSKTouchBarItemIdentifierEdit]) {
        item = [[NSCustomTouchBarItem alloc] initWithIdentifier:identifier];
        if (editTouchBarButton == nil) {
            editTouchBarButton = [NSButton buttonWithImage:[NSImage imageNamed:NSImageNameTouchBarAddDetailTemplate] target:self action:@selector(editAction:)];
            [editTouchBarButton setEnabled:[outlineView numberOfSelectedRows] == 1 && [[[outlineView selectedItems] lastObject] bookmarkType] == BDSKSearchBookmarkTypeBookmark];
        }
        [item setView:editTouchBarButton];
        [item setCustomizationLabel:NSLocalizedString(@"Edit", @"Toolbar item label")];
    }
    return item;
}

@end
