//
//  BDSKBookmarkController.m
//  Bibdesk
//
//  Created by Christiaan Hofman on 8/18/07.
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

#import "BDSKBookmarkController.h"
#import "BDSKBookmark.h"
#import "NSFileManager_BDSKExtensions.h"
#import "BibDocument.h"
#import "BibDocument_Groups.h"
#import "NSImage_BDSKExtensions.h"
#import "BDSKOutlineView.h"
#import "NSImage_BDSKExtensions.h"
#import "NSMenu_BDSKExtensions.h"
#import "BDSKBookmarkSheetController.h"
#import "NSWindowController_BDSKExtensions.h"
#import "NSURL_BDSKExtensions.h"
#import "NSPasteboard_BDSKExtensions.h"
#import "NSAnimationContext_BDSKExtensions.h"
#import "NSTableView_BDSKExtensions.h"

#define BDSKBookmarksWindowFrameAutosaveName @"BDSKBookmarksWindow"

#define BDSKPasteboardBookmarkRows @"edu.ucsd.mmccrack.bibdesk.pasteboard.bookmark-rows"

#define BDSKBookmarksToolbarIdentifier                  @"BDSKBookmarksToolbarIdentifier"
#define BDSKBookmarksNewBookmarkToolbarItemIdentifier   @"BDSKBookmarksNewBookmarkToolbarItemIdentifier"
#define BDSKBookmarksNewFolderToolbarItemIdentifier     @"BDSKBookmarksNewFolderToolbarItemIdentifier"
#define BDSKBookmarksNewSeparatorToolbarItemIdentifier  @"BDSKBookmarksNewSeparatorToolbarItemIdentifier"
#define BDSKBookmarksDeleteToolbarItemIdentifier        @"BDSKBookmarksDeleteToolbarItemIdentifier"

#define BDSKBookmarksTouchBarIdentifier        @"edu.ucsd.mmccrack.bibdesk.touchbar.bookmarks"
#define BDSKTouchBarItemIdentifierNewBookmark  @"edu.ucsd.mmccrack.bibdesk.touchbar-item.newBookmark"
#define BDSKTouchBarItemIdentifierNewFolder    @"edu.ucsd.mmccrack.bibdesk.touchbar-item.newFolder"
#define BDSKTouchBarItemIdentifierNewSeparator @"edu.ucsd.mmccrack.bibdesk.touchbar-item.newSeparator"
#define BDSKTouchBarItemIdentifierDelete       @"edu.ucsd.mmccrack.bibdesk.touchbar-item.delete"

#define CHILDREN_KEY    @"children"
#define NAME_KEY        @"name"
#define URL_KEY         @"URL"

#define INDENT 9.0
#define OLD_INDENT 16.0

static char BDSKBookmarkPropertiesObservationContext;

@interface BDSKBookmarkController ()
- (void)setupToolbar;
- (void)handleApplicationWillTerminateNotification:(NSNotification *)notification;
- (void)endEditing;
- (void)startObservingBookmarks:(NSArray *)newBookmarks;
- (void)stopObservingBookmarks:(NSArray *)oldBookmarks;
@end

@implementation BDSKBookmarkController

@synthesize outlineView, addBookmarkButton, addFolderButton, addSeparatorButton, deleteButton, bookmarkRoot;
@dynamic undoManager;

static id sharedBookmarkController = nil;

+ (BDSKBookmarkController *)sharedBookmarkController {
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
            undoManager = nil;
            
            [[NSFileManager defaultManager] copyFileFromSharedSupportToApplicationSupport:@"Bookmarks.plist" overwrite:NO];
            
            NSURL *bookmarksURL = [[[NSFileManager defaultManager] applicationSupportDirectoryURL] URLByAppendingPathComponent:@"Bookmarks.plist" isDirectory:NO];
            NSArray *bookmarksData = [NSArray arrayWithContentsOfURL:bookmarksURL error:NULL];
            
            bookmarkRoot = [[BDSKBookmark alloc] initRootWithChildrenDictionaries:bookmarksData];
            [self startObservingBookmarks:@[bookmarkRoot]];
            
            [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(handleApplicationWillTerminateNotification:) name:NSApplicationWillTerminateNotification object:nil];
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
    return @"BookmarksWindow";
}

- (void)windowDidLoad {
    [self setupToolbar];
    [self setWindowFrameAutosaveName:BDSKBookmarksWindowFrameAutosaveName];
    [outlineView setAutoresizesOutlineColumn:NO];
    [outlineView registerForDraggedTypes:@[BDSKPasteboardBookmarkRows, NSPasteboardTypeURL, NSURLPboardType]];
    [outlineView setDraggingSourceOperationMask:NSDragOperationMove forLocal:YES];
    [outlineView setDraggingSourceOperationMask:NSDragOperationDelete forLocal:NO];
    [outlineView setStronglyReferencesItems:YES];
    [outlineView sizeToFit];
    if ([outlineView numberOfRows] > 0)
        [outlineView scrollRowToVisible:0];
}

static NSArray *minimumCoverForBookmarks(NSArray *items) {
    BDSKBookmark *lastBm = nil;
    NSMutableArray *minimalCover = [NSMutableArray array];
    
    for (BDSKBookmark *bm in items) {
        if ([bm isDescendantOf:lastBm] == NO) {
            [minimalCover addObject:bm];
            lastBm = bm;
        }
    }
    return minimalCover;
}

- (void)addMenuItemsForBookmarks:(NSArray *)bookmarksArray level:(NSInteger)level toMenu:(NSMenu *)menu {
            for (BDSKBookmark *bm in bookmarksArray) {
                if ([bm bookmarkType] == BDSKBookmarkTypeFolder) {
                    NSString *name = [bm name];
                    NSMenuItem *item = [menu addItemWithTitle:name ?: @"" action:NULL keyEquivalent:@""];
                    [item setImageAndSize:[bm icon]];
                    [item setIndentationLevel:level];
                    [item setRepresentedObject:bm];
                    [self addMenuItemsForBookmarks:[bm children] level:level+1 toMenu:menu];
                }
            }
}

- (void)addBookmarkWithURL:(NSURL *)aURL proposedName:(NSString *)name modalForWindow:(NSWindow *)window {
    BDSKBookmarkSheetController *bookmarkSheetController = [[BDSKBookmarkSheetController alloc] init];
    NSPopUpButton *folderPopUp = [bookmarkSheetController folderPopUpButton];
    
    [bookmarkSheetController setStringValue:name];
    [folderPopUp removeAllItems];
    [self addMenuItemsForBookmarks:@[bookmarkRoot] level:0 toMenu:[folderPopUp menu]];
    [folderPopUp selectItemAtIndex:0];
	
    [bookmarkSheetController beginSheetModalForWindow:window completionHandler:^(NSModalResponse result){
        if (result == NSModalResponseOK) {
            BDSKBookmark *bookmark = [[BDSKBookmark alloc] initWithURL:aURL name:[bookmarkSheetController stringValue]];
            if (bookmark) {
                BDSKBookmark *folder = [bookmarkSheetController selectedFolder] ?: bookmarkRoot;
                [self insertBookmark:bookmark atIndex:[folder countOfChildren] ofBookmark:folder animate:YES];
            }
        }
    }];
}

#define OV_ITEM(parent) (parent == bookmarkRoot ? nil : parent)

- (void)insertBookmarks:(NSArray *)newBookmarks atIndexes:(NSIndexSet *)indexes ofBookmark:(BDSKBookmark *)parent animate:(BOOL)animate {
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

- (void)removeBookmarksAtIndexes:(NSIndexSet *)indexes ofBookmark:(BDSKBookmark *)parent animate:(BOOL)animate {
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

- (void)moveBookmarkAtIndex:(NSUInteger)fromIndex ofBookmark:(BDSKBookmark *)fromParent toIndex:(NSUInteger)toIndex ofBookmark:(BDSKBookmark *)toParent {
    [outlineView moveItemAtIndex:fromIndex inParent:OV_ITEM(fromParent) toIndex:toIndex inParent:OV_ITEM(toParent)];
    BDSKBookmark *bookmark = [fromParent objectInChildrenAtIndex:fromIndex];
    [fromParent removeObjectFromChildrenAtIndex:fromIndex];
    [toParent insertObject:bookmark inChildrenAtIndex:toIndex];
}

- (void)insertBookmark:(BDSKBookmark *)bookmark atIndex:(NSUInteger)anIndex ofBookmark:(BDSKBookmark *)parent animate:(BOOL)animate {
    [outlineView beginUpdates];
    [self insertBookmarks:@[bookmark] atIndexes:[NSIndexSet indexSetWithIndex:anIndex] ofBookmark:parent animate:animate];
    [outlineView endUpdates];
}

- (void)removeBookmarkAtIndex:(NSUInteger)anIndex ofBookmark:(BDSKBookmark *)parent animate:(BOOL)animate {
    [outlineView beginUpdates];
    [self removeBookmarksAtIndexes:[NSIndexSet indexSetWithIndex:anIndex] ofBookmark:parent animate:animate];
    [outlineView endUpdates];
}

- (void)addBookmark:(BDSKBookmark *)bookmark {
    NSInteger rowIndex = [outlineView clickedRow];
    NSIndexSet *indexes = [outlineView selectedRowIndexes];
    if (rowIndex != -1 && [indexes containsIndex:rowIndex] == NO)
        indexes = [NSIndexSet indexSetWithIndex:rowIndex];
    rowIndex = [indexes lastIndex];
    
    BDSKBookmark *item = bookmarkRoot;
    NSUInteger idx = [bookmarkRoot countOfChildren];
    
    if (rowIndex != NSNotFound) {
        BDSKBookmark *selectedItem = [outlineView itemAtRow:rowIndex];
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
    
    if ([bookmark bookmarkType] != BDSKBookmarkTypeSeparator) {
        CGFloat delay = [NSAnimationContext defaultAnimationTimeInterval] > 0.0 ? 0.25 : 0.0;
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(delay * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
            [outlineView editColumn:0 row:row withEvent:nil select:YES];
        });
    }
}

#pragma mark Actions

- (IBAction)insertBookmark:(id)sender {
    BDSKBookmark *bookmark = [[BDSKBookmark alloc] initWithURL:[NSURL URLWithString:@"https://"] name:nil];
    [self addBookmark:bookmark];
}

- (IBAction)insertBookmarkFolder:(id)sender {
    BDSKBookmark *folder = [[BDSKBookmark alloc] initFolderWithName:NSLocalizedString(@"Folder", @"default folder name")];
    [self addBookmark:folder];
}

- (IBAction)insertBookmarkSeparator:(id)sender {
    BDSKBookmark *separator = [[BDSKBookmark alloc] initSeparator];
    [self addBookmark:separator];
}

- (IBAction)deleteBookmark:(id)sender {
    [outlineView delete:sender];
}

#pragma mark Menu delegate

- (void)addItemForBookmark:(BDSKBookmark *)bookmark toMenu:(NSMenu *)menu forDisplay:(BOOL)display {
    if ([bookmark bookmarkType] == BDSKBookmarkTypeFolder) {
        NSString *name = [bookmark name] ?: @"";
        NSMenu *submenu = [[NSMenu alloc] initWithTitle:name];
        [submenu setDelegate:self];
        NSMenuItem *item = [menu addItemWithTitle:name submenu:submenu];
        [item setRepresentedObject:bookmark];
        if (display)
            [item setImageAndSize:[bookmark icon]];
        [bookmark setMenuNeedsUpdate:YES];
    } else if ([bookmark bookmarkType] == BDSKBookmarkTypeSeparator) {
        [menu addItem:[NSMenuItem separatorItem]];
    } else {
        NSString *name = [bookmark name] ?: @"";
        NSMenuItem *item = [menu addItemWithTitle:name action:@selector(openBookmark:)  keyEquivalent:@""];
        [item setRepresentedObject:bookmark];
        if (display)
            [item setImageAndSize:[bookmark icon]];
    }
}

- (void)updateMenu:(NSMenu *)menu forDisplay:(BOOL)display {
    BOOL isMain = [menu supermenu] == [NSApp mainMenu];
    BDSKBookmark *bookmark = isMain ? [self bookmarkRoot] : [[menu supermenuItem] representedObject];
    
    if ([bookmark isKindOfClass:[BDSKBookmark class]]) {
        if ([bookmark menuNeedsUpdate]) {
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
            for (BDSKBookmark *bm in bookmarks)
                [self addItemForBookmark:bm toMenu:menu forDisplay:display];
            [bookmark setMenuNeedsUpdate:NO];
        } else if (display) {
            for (NSMenuItem *item in [menu itemArray]) {
                BDSKBookmark *bm = [item representedObject];
                if ([bm isKindOfClass:[BDSKBookmark class]])
                    [item setImageAndSize:[bm icon]];
            }
        }
    }
}

- (void)menuNeedsUpdate:(NSMenu *)menu {
    [self updateMenu:menu forDisplay:(menu.propertiesToUpdate & NSMenuPropertyItemImage) != 0];
}

- (BOOL)menuHasKeyEquivalent:(NSMenu *)menu forEvent:(NSEvent *)event target:(id *)target action:(SEL *)action {
    if ([[NSUserDefaults standardUserDefaults] objectForKey:@"NSUserKeyEquivalents"])
        [self updateMenu:menu forDisplay:NO];
    return NO;
}

#pragma mark Notification handlers

- (void)handleApplicationWillTerminateNotification:(NSNotification *)notification {
	NSError *error = nil;
	NSData *data = [NSPropertyListSerialization dataWithPropertyList:[[bookmarkRoot children] valueForKey:@"dictionaryValue"]
															  format:NSPropertyListXMLFormat_v1_0
                                                             options:0 
													           error:&error];
	if (error) {
		NSLog(@"Error writing bookmarks: %@", error);
		return;
	}
	
	NSURL *applicationSupportURL = [[NSFileManager defaultManager] applicationSupportDirectoryURL];
	NSURL *bookmarksURL = [applicationSupportURL URLByAppendingPathComponent:@"Bookmarks.plist" isDirectory:NO];
	[data writeToURL:bookmarksURL atomically:YES];
}

- (void)endEditing {
    if ([outlineView editedTextRow] != -1 && [[self window] makeFirstResponder:outlineView] == NO)
        [[self window] endEditingFor:nil];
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
    for (BDSKBookmark *bm in newBookmarks) {
        if ([bm bookmarkType] != BDSKBookmarkTypeSeparator) {
            [bm addObserver:self forKeyPath:NAME_KEY options:(NSKeyValueObservingOptionNew | NSKeyValueObservingOptionOld) context:&BDSKBookmarkPropertiesObservationContext];
            [bm addObserver:self forKeyPath:URL_KEY options:(NSKeyValueObservingOptionNew | NSKeyValueObservingOptionOld) context:&BDSKBookmarkPropertiesObservationContext];
            if ([bm bookmarkType] == BDSKBookmarkTypeFolder) {
                [bm addObserver:self forKeyPath:CHILDREN_KEY options:(NSKeyValueObservingOptionNew | NSKeyValueObservingOptionOld) context:&BDSKBookmarkPropertiesObservationContext];
                [self startObservingBookmarks:[bm children]];
            }
        }
    }
}

- (void)stopObservingBookmarks:(NSArray *)oldBookmarks {
    for (BDSKBookmark *bm in oldBookmarks) {
        if ([bm bookmarkType] != BDSKBookmarkTypeSeparator) {
            [bm removeObserver:self forKeyPath:NAME_KEY context:&BDSKBookmarkPropertiesObservationContext];
            [bm removeObserver:self forKeyPath:URL_KEY context:&BDSKBookmarkPropertiesObservationContext];
            if ([bm bookmarkType] == BDSKBookmarkTypeFolder) {
                [bm removeObserver:self forKeyPath:CHILDREN_KEY context:&BDSKBookmarkPropertiesObservationContext];
                [self stopObservingBookmarks:[bm children]];
            }
        }
    }
}

#pragma mark KVO

- (void)observeValueForKeyPath:(NSString *)keyPath ofObject:(id)object change:(NSDictionary *)change context:(void *)context {
    if (context == &BDSKBookmarkPropertiesObservationContext) {
        BDSKBookmark *bookmark = (BDSKBookmark *)object;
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
                } else if ([keyPath isEqualToString:NAME_KEY]) {
                    [(BDSKBookmark *)[[self undoManager] prepareWithInvocationTarget:bookmark] setName:oldValue];
                } else if ([keyPath isEqualToString:URL_KEY]) {
                    [[[self undoManager] prepareWithInvocationTarget:bookmark] setURL:oldValue];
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
        else if ([keyPath isEqualToString:NAME_KEY])
            [[bookmark parent] setMenuNeedsUpdate:YES];
        
    } else {
        [super observeValueForKeyPath:keyPath ofObject:object change:change context:context];
    }
}

#pragma mark NSOutlineView datasource methods

- (NSInteger)outlineView:(NSOutlineView *)ov numberOfChildrenOfItem:(id)item {
    return [[(item ?: bookmarkRoot) children] count];
}

- (BOOL)outlineView:(NSOutlineView *)ov isItemExpandable:(id)item {
    return [item bookmarkType] == BDSKBookmarkTypeFolder;
}

- (id)outlineView:(NSOutlineView *)ov child:(NSInteger)idx ofItem:(id)item {
    return [[(item ?: bookmarkRoot) children]  objectAtIndex:idx];
}

- (id)outlineView:(NSOutlineView *)ov objectValueForTableColumn:(NSTableColumn *)tableColumn byItem:(id)item {
    return item;
}

- (id<NSPasteboardWriting>)outlineView:(NSOutlineView *)ov pasteboardWriterForItem:(id)item {
    NSPasteboardItem *pbItem = [[NSPasteboardItem alloc] init];
    [pbItem setData:[NSData data] forType:BDSKPasteboardBookmarkRows];
    return pbItem;
}

- (void)outlineView:(NSOutlineView *)ov draggingSession:(NSDraggingSession *)session willBeginAtPoint:(NSPoint)screenPoint forItems:(NSArray *)draggedItems {
    draggedBookmarks = nil;
    draggedBookmarks = minimumCoverForBookmarks(draggedItems);
}

- (void)outlineView:(NSOutlineView *)ov updateDraggingItemsForDrag:(id<NSDraggingInfo>)draggingInfo {
    if ([draggingInfo draggingSource] != ov) {
        NSArray *classes = @[[BDSKURL class]];
        NSDictionary *searchOptions = @{NSPasteboardURLReadingFileURLsOnlyKey:@YES};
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
            NSURL *url = [draggingItem item];
            BDSKBookmark *bookmark = [url isKindOfClass:[NSURL class]] ? [[BDSKBookmark alloc] initWithURL:url name:[url absoluteString]] : nil;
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
    
    if ([pboard canReadItemWithDataConformingToTypes:@[BDSKPasteboardBookmarkRows]]) {
        if (idx == NSOutlineViewDropOnItemIndex) {
            if ([item bookmarkType] == BDSKBookmarkTypeFolder && [outlineView isItemExpanded:item]) {
                [ov setDropItem:item dropChildIndex:0];
            } else if (item) {
                [ov setDropItem:(BDSKBookmark *)[item parent] == bookmarkRoot ? nil : [item parent] dropChildIndex:[[[item parent] children] indexOfObject:item] + 1];
            } else {
                [ov setDropItem:nil dropChildIndex:[[bookmarkRoot children] count]];
            }
        }
        return [item isDescendantOfArray:draggedBookmarks] ? NSDragOperationNone : NSDragOperationMove;
    } else if ([pboard canReadURL]) {
        if (idx == NSOutlineViewDropOnItemIndex && (item == nil || [item bookmarkType] != BDSKBookmarkTypeBookmark)) {
            if ([item bookmarkType] == BDSKBookmarkTypeFolder && [outlineView isItemExpanded:item]) {
                [ov setDropItem:item dropChildIndex:0];
            } else if (item) {
                [ov setDropItem:(BDSKBookmark *)[item parent] == bookmarkRoot ? nil : [item parent] dropChildIndex:[[[item parent] children] indexOfObject:item] + 1];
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
    
    if (item == nil) item = bookmarkRoot;
    
    if ([pboard canReadItemWithDataConformingToTypes:@[BDSKPasteboardBookmarkRows]]) {
        NSMutableArray *movedBookmarks = [NSMutableArray array];
        NSMutableIndexSet *indexes = [NSMutableIndexSet indexSet];
        
        if (item == nil) item = bookmarkRoot;
        
        [self endEditing];
        
        [ov beginUpdates];
        for (BDSKBookmark *bookmark in draggedBookmarks) {
            BDSKBookmark *parent = [bookmark parent];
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
        
        for (BDSKBookmark *bookmark in movedBookmarks) {
            NSInteger row = [outlineView rowForItem:bookmark];
            if (row != -1)
                [indexes addIndex:row];
        }
        if ([indexes count])
            [outlineView selectRowIndexes:indexes byExtendingSelection:NO];
        
        return YES;
    } else {
        NSArray *urls = [pboard readURLs];
        NSURL *url;
        if ([urls count] > 0) {
            if (idx == NSOutlineViewDropOnItemIndex && [item bookmarkType] == BDSKBookmarkTypeBookmark) {
                url = [urls objectAtIndex:0];
                if ([url isFileReferenceURL])
                    url = [url filePathURL];
                [item setURL:url];
            } else {
                if (idx == NSOutlineViewDropOnItemIndex)
                    idx = [[item children] count];
                NSArray *names = [pboard readURLNames];
                if ([names count] != [urls count])
                    names = nil;
                NSEnumerator *nameEnum = [names objectEnumerator];
                NSMutableArray *newBookmarks = [NSMutableArray array];
                for (NSURL *aURL in urls) {
                    url = aURL;
                    if ([url isFileReferenceURL])
                        url = [url filePathURL];
                    NSString *name = [nameEnum nextObject];
                    BDSKBookmark *bookmark = [[BDSKBookmark alloc] initWithURL:url name:name];
                    if (bookmark)
                        [newBookmarks addObject:bookmark];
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
    BOOL isSep = ([item bookmarkType] == BDSKBookmarkTypeSeparator);
    NSString *identifier = isSep ? @"separator" : [tableColumn identifier];
    NSTableCellView *view = [ov makeViewWithIdentifier:identifier owner:self];
    if (@available(macOS 11.0, *)) {} else {
        BOOL isLast = [[tableColumn identifier] isEqualToString:@"url"];
        if (isLast || isSep) {
            for (NSLayoutConstraint *constraint in [view constraints]) {
                if ([constraint firstItem] == view && [constraint firstAttribute] == NSLayoutAttributeTrailing) {
                    [constraint setConstant:isSep == NO ? 4.0 : isLast ? 2.0 : 0.0];
                    break;
                }
            }
        }
    }
    if ([identifier isEqualToString:@"url"])
        [[view textField] setEnabled:[item bookmarkType] == BDSKBookmarkTypeBookmark];
    return view;
}

- (void)outlineViewSelectionDidChange:(NSNotification *)notification {
    [deleteButton setEnabled:[outlineView numberOfSelectedRows] > 0];
    [deleteTouchBarButton setEnabled:[outlineView numberOfSelectedRows] > 0];
}

- (void)outlineView:(NSOutlineView *)ov deleteItems:(NSArray *)items {
    [self endEditing];
    
    [ov beginUpdates];
    NSMutableIndexSet *indexes = [NSMutableIndexSet indexSet];
    BDSKBookmark *parent = nil;
    for (BDSKBookmark *item in minimumCoverForBookmarks(items)) {
        BDSKBookmark *itemParent = [item parent];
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
    NSToolbar *toolbar = [[NSToolbar alloc] initWithIdentifier:BDSKBookmarksToolbarIdentifier];
    NSToolbarItem *item;
    
    toolbarItems = [[NSMutableDictionary alloc] initWithCapacity:3];
    
    // Set up toolbar properties: Allow customization, give a default display mode, and remember state in user defaults
    [toolbar setAllowsUserCustomization: YES];
    [toolbar setAutosavesConfiguration: YES];
    [toolbar setDisplayMode: NSToolbarDisplayModeDefault];
    
    // We are the delegate
    [toolbar setDelegate: self];
    
    // Add template toolbar items
    
    item = [[NSToolbarItem alloc] initWithItemIdentifier:BDSKBookmarksNewBookmarkToolbarItemIdentifier];
    [item setLabel:NSLocalizedString(@"New Bookmark", @"Toolbar item label")];
    [item setPaletteLabel:NSLocalizedString(@"New Bookmark", @"Toolbar item label")];
    [item setToolTip:NSLocalizedString(@"Add a New Bookmark", @"Tool tip message")];
    [item setView:addBookmarkButton];
    if (@available(macOS 11.0, *)) {} else
        [addBookmarkButton setImageScaling:NSImageScaleNone forSegment:0];
    [toolbarItems setObject:item forKey:BDSKBookmarksNewBookmarkToolbarItemIdentifier];
    
    item = [[NSToolbarItem alloc] initWithItemIdentifier:BDSKBookmarksNewFolderToolbarItemIdentifier];
    [item setLabel:NSLocalizedString(@"New Folder", @"Toolbar item label")];
    [item setPaletteLabel:NSLocalizedString(@"New Folder", @"Toolbar item label")];
    [item setToolTip:NSLocalizedString(@"Add a New Folder", @"Tool tip message")];
    [item setView:addFolderButton];
    if (@available(macOS 11.0, *)) {} else
        [addFolderButton setImageScaling:NSImageScaleNone forSegment:0];
    [toolbarItems setObject:item forKey:BDSKBookmarksNewFolderToolbarItemIdentifier];
    
    item = [[NSToolbarItem alloc] initWithItemIdentifier:BDSKBookmarksNewSeparatorToolbarItemIdentifier];
    [item setLabel:NSLocalizedString(@"New Separator", @"Toolbar item label")];
    [item setPaletteLabel:NSLocalizedString(@"New Separator", @"Toolbar item label")];
    [item setToolTip:NSLocalizedString(@"Add a New Separator", @"Tool tip message")];
    [item setView:addSeparatorButton];
    if (@available(macOS 11.0, *)) {} else
        [addSeparatorButton setImageScaling:NSImageScaleNone forSegment:0];
    [toolbarItems setObject:item forKey:BDSKBookmarksNewSeparatorToolbarItemIdentifier];
    
    item = [[NSToolbarItem alloc] initWithItemIdentifier:BDSKBookmarksDeleteToolbarItemIdentifier];
    [item setLabel:NSLocalizedString(@"Delete", @"Toolbar item label")];
    [item setPaletteLabel:NSLocalizedString(@"Delete", @"Toolbar item label")];
    [item setToolTip:NSLocalizedString(@"Delete Selected Items", @"Tool tip message")];
    [item setView:deleteButton];
    if (@available(macOS 11.0, *)) {} else
        [deleteButton setImageScaling:NSImageScaleNone forSegment:0];
    [deleteButton setEnabled:[outlineView numberOfSelectedRows] > 0];
    [toolbarItems setObject:item forKey:BDSKBookmarksDeleteToolbarItemIdentifier];
    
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
        BDSKBookmarksNewBookmarkToolbarItemIdentifier, 
        BDSKBookmarksNewFolderToolbarItemIdentifier, 
        BDSKBookmarksNewSeparatorToolbarItemIdentifier, 
        BDSKBookmarksDeleteToolbarItemIdentifier];
}

- (NSArray *)toolbarAllowedItemIdentifiers:(NSToolbar *)toolbar {
    return @[
        BDSKBookmarksNewBookmarkToolbarItemIdentifier, 
        BDSKBookmarksNewFolderToolbarItemIdentifier, 
        BDSKBookmarksNewSeparatorToolbarItemIdentifier, 
		BDSKBookmarksDeleteToolbarItemIdentifier, 
        NSToolbarFlexibleSpaceItemIdentifier, 
		NSToolbarSpaceItemIdentifier, 
		NSToolbarSeparatorItemIdentifier, 
		NSToolbarCustomizeToolbarItemIdentifier];
}

#pragma mark Touch bar

- (NSTouchBar *)makeTouchBar {
    NSTouchBar *touchBar = [[NSTouchBar alloc] init];
    [touchBar setCustomizationIdentifier:BDSKBookmarksTouchBarIdentifier];
    [touchBar setDelegate:self];
    [touchBar setCustomizationAllowedItemIdentifiers:@[BDSKTouchBarItemIdentifierNewBookmark, BDSKTouchBarItemIdentifierNewFolder, BDSKTouchBarItemIdentifierNewSeparator, BDSKTouchBarItemIdentifierDelete]];
    [touchBar setDefaultItemIdentifiers:@[BDSKTouchBarItemIdentifierNewBookmark, BDSKTouchBarItemIdentifierNewFolder, BDSKTouchBarItemIdentifierNewSeparator, BDSKTouchBarItemIdentifierDelete]];
    return touchBar;
}

- (NSTouchBarItem *)touchBar:(NSTouchBar *)aTouchBar makeItemForIdentifier:(NSString *)identifier {
    NSCustomTouchBarItem *item = nil;
    if ([identifier isEqualToString:BDSKTouchBarItemIdentifierNewBookmark]) {
        item = [[NSCustomTouchBarItem alloc] initWithIdentifier:identifier];
        if (addBookmarkTouchBarButton == nil)
            addBookmarkTouchBarButton = [NSButton buttonWithImage:[NSImage imageNamed:BDSKImageNameTouchBarAddBookmarkTemplate] target:self action:@selector(insertBookmark:)];
        [item setView:addBookmarkTouchBarButton];
        [item setCustomizationLabel:NSLocalizedString(@"New Bookmark", @"Toolbar item label")];
    } else if ([identifier isEqualToString:BDSKTouchBarItemIdentifierNewFolder]) {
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
    }
    return item;
}

@end
