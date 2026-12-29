//
//  BDSKOrphanedFilesFinder.m
//  BibDesk
//
//  Created by Christiaan Hofman on 8/11/06.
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

#import "BDSKOrphanedFilesFinder.h"
#import "BDSKStringConstants.h"
#import "BDSKTypeManager.h"
#import "BDSKAppController.h"
#import "BibDocument.h"
#import "BibItem.h"
#import "NSString_BDSKExtensions.h"
#import "NSURL_BDSKExtensions.h"
#import "NSImage_BDSKExtensions.h"
#import "NSBezierPath_BDSKExtensions.h"
#import "NSTableView_BDSKExtensions.h"
#import "NSWindowController_BDSKExtensions.h"
#import "BDSKFileMatcher.h"
#import "NSWorkspace_BDSKExtensions.h"
#import "BDSKLinkedFile.h"
#import "BDSKTableView.h"
#import "NSMenu_BDSKExtensions.h"
#import "NSPasteboard_BDSKExtensions.h"
#import "NSEvent_BDSKExtensions.h"
#import "NSView_BDSKExtensions.h"
#import "BDSKFileImageTransformer.h"
#import "BDSKFilePathTransformer.h"
#import "BDSKLinkedFile.h"
#import "BDSKPublicationsArray.h"

#define BDSKOrphanedFilesWindowFrameAutosaveName @"BDSKOrphanedFilesWindow"

@interface BDSKOrphanedFilesFinder ()
- (void)refreshOrphanedFiles;
- (void)startAnimationWithStatusMessage:(NSString *)message;
- (void)stopAnimationWithStatusMessage:(NSString *)message;
- (void)checkForOrphansWithKnownFiles:(NSSet *)theFiles baseURL:(NSURL *)theURL;
- (void)flushFoundFiles;
- (void)clearFoundFiles;
- (BOOL)allFilesEnumerated;
- (void)stopEnumerating;
@end

@implementation BDSKOrphanedFilesFinder

@synthesize tableView, refreshButton, arrayController, progressIndicator, statusField, contextMenu, matchButton, searchString, wasLaunched;

+ (void)initialize {
    BDSKINITIALIZE;
    [BDSKFileImageTransformer class];
    [BDSKFilePathTransformer class];
}

static BDSKOrphanedFilesFinder *sharedFinder = nil;

+ (BDSKOrphanedFilesFinder *)sharedFinder {
    if (sharedFinder == nil)
        sharedFinder = [[self alloc] init];
    return sharedFinder;
}

- (instancetype)initWithWindow:(NSWindow *)window {
    BDSKPRECONDITION(sharedFinder == nil);
    self = [super initWithWindow:nil];
    if (self) {
        orphanedFiles = [[NSMutableArray alloc] init];
        wasLaunched = NO;
        foundFiles = [[NSMutableArray alloc] initWithCapacity:32];
        showsMatches = YES;
        keepEnumerating = 0;
        allFilesEnumerated = 0;
    }
    return self;
}

- (void)windowDidLoad{
    [self setWindowFrameAutosaveName:BDSKOrphanedFilesWindowFrameAutosaveName];
    [tableView setDoubleAction:@selector(showFile:)];
    [tableView setFontNamePreferenceKey:BDSKOrphanedFilesTableViewFontNameKey];
    [tableView setFontSizePreferenceKey:BDSKOrphanedFilesTableViewFontSizeKey];
    [tableView setDraggingSourceOperationMask:NSDragOperationEvery forLocal:YES];
    [tableView setDraggingSourceOperationMask:NSDragOperationCopy | NSDragOperationDelete forLocal:NO];
    [progressIndicator setUsesThreadedAnimation:YES];
}

- (NSString *)windowNibName{
    return @"BDSKOrphanedFilesFinder";
}

- (IBAction)showWindow:(id)sender{
    [super showWindow:sender];
    if (wasLaunched == NO) {
        wasLaunched = YES;
        [self refreshOrphanedFiles:sender];
    }
}

- (void)windowWillClose:(NSNotification *)aNotification{
    [self stopRefreshing:nil];
}

- (IBAction)showOrphanedFiles:(id)sender{
    [super showWindow:sender];
    [self refreshOrphanedFiles:nil];
    wasLaunched = YES;
}

- (IBAction)matchFilesWithPubs:(id)sender;
{
    [self close];
    [(BDSKFileMatcher *)[BDSKFileMatcher sharedFileMatcher] matchFiles:[self orphanedFiles] withPublications:nil];
}

- (NSURL *)baseURL
{
    NSString *papersFolderPath = [[NSUserDefaults standardUserDefaults] stringForKey:BDSKPapersFolderPathKey];
    // old prefs may not have a standarized path
    papersFolderPath = [papersFolderPath stringByStandardizingPath];
    
    NSURL *papersFolderURL = nil;
    if ([NSString isEmptyString:papersFolderPath]) {
        NSArray *documents = [[NSDocumentController sharedDocumentController] documents];
        if ([documents count] == 1)
            papersFolderURL = [BDSKFormatParser folderURLForFilingPapersFromDocumentAtURL:[[documents objectAtIndex:0] fileURL]];
    } else {
        papersFolderURL = [NSURL fileURLWithPath:papersFolderPath isDirectory:YES];
    }
    
    return [papersFolderURL fileURLByResolvingAliases];
}

- (NSSet *)knownFiles
{
    NSMutableSet *knownFiles = [NSMutableSet set];
    NSURL *fileURL;
    BOOL useLocalURL = [[NSUserDefaults standardUserDefaults] boolForKey:BDSKUseLocalUrlAndUrlKey];
    
    for (BibDocument *doc in [[NSDocumentController sharedDocumentController] documents]) {
        fileURL = [doc fileURL];
        if ([fileURL checkResourceIsReachableAndReturnError:NULL])
            [knownFiles addObject:fileURL];
        for (BibItem *pub in [doc publications]) {
            for (BDSKLinkedFile *linkedFile in [pub localFiles]) {
                if ((fileURL = [linkedFile URL]))
                    [knownFiles addObject:fileURL];
            }
            if (useLocalURL) {
                fileURL = [pub localFileURLForField:BDSKLocalUrlString];
                if ([fileURL checkResourceIsReachableAndReturnError:NULL])
                    [knownFiles addObject:fileURL];
            }
        }
    }
    return knownFiles;
}

- (void)updateFilter {
    NSPredicate *predicate = nil;
    if ([NSString isEmptyString:searchString] == NO) {
        if (showsMatches)
            predicate = [NSPredicate predicateWithFormat:@"path CONTAINS[CD] %@", searchString];
        else
            predicate = [NSPredicate predicateWithFormat:@"NOT ( path CONTAINS[CD] %@ )", searchString];
    }
    [arrayController setFilterPredicate:predicate];
    NSUInteger count = [[arrayController arrangedObjects] count];
    NSString *message = count == 1 ? [NSString stringWithFormat:NSLocalizedString(@"%ld orphaned file found", @"Status message"), (long)count] : [NSString stringWithFormat:NSLocalizedString(@"%ld orphaned files found", @"Status message"), (long)count];
    [statusField setStringValue:message];
}

- (IBAction)refreshOrphanedFiles:(id)sender{
    
    NSString *papersFolderPath = [[self baseURL] path];
    
    if ([NSHomeDirectory() isEqualToString:papersFolderPath]) {
        NSAlert *alert = [[NSAlert alloc] init];
        [alert setMessageText:NSLocalizedString(@"Find Orphaned Files", @"Message in alert dialog when trying to find orphaned files in Home folder")];
        [alert setInformativeText:NSLocalizedString(@"You have chosen your Home Folder as your Papers Folder. Finding all orphaned files in this folder could take a long time. Do you want to proceed?", @"Informative text in alert dialog")];
        [alert addButtonWithTitle:NSLocalizedString(@"Find", @"Button title: find orphaned files")];
        [alert addButtonWithTitle:NSLocalizedString(@"Don't Find", @"Button title: don't find orphaned files")];
        [alert beginSheetModalForWindow:[self window] completionHandler:^(NSModalResponse returnCode){
            if (returnCode == NSAlertFirstButtonReturn)
                [self refreshOrphanedFiles];
        }];
    } else {
        [self refreshOrphanedFiles];
    }

}

- (IBAction)stopRefreshing:(id)sender{
    [self stopEnumerating];
}

- (IBAction)search:(id)sender{
    [self setSearchString:[sender stringValue]];
    [self updateFilter];
}    

- (IBAction)showMatches:(id)sender;
{
    showsMatches = [sender tag];
    [self updateFilter];
}

- (IBAction)previewAction:(id)sender
{
    if ([QLPreviewPanel sharedPreviewPanelExists] && [[QLPreviewPanel sharedPreviewPanel] isVisible])
        [[QLPreviewPanel sharedPreviewPanel] orderOut:nil];
    else
        [[QLPreviewPanel sharedPreviewPanel] makeKeyAndOrderFront:nil];
}

- (BOOL)validateMenuItem:(NSMenuItem *)menuItem {
    if ([menuItem action] == @selector(previewAction:)) {
        return [[tableView selectedRowIndexes] count] > 0;
    } else if ([menuItem action] == @selector(showMatches:)) {
        [menuItem setState:showsMatches == [menuItem tag] ? NSControlStateValueOn : NSControlStateValueOff];
        return YES;
    }
    return YES;
}

#pragma mark Accessors
 
- (NSArray *)orphanedFiles {
    return [orphanedFiles copy];
}

- (NSUInteger)countOfOrphanedFiles {
    return [orphanedFiles count];
}

- (NSURL *)objectInOrphanedFilesAtIndex:(NSUInteger)theIndex {
    return [orphanedFiles objectAtIndex:theIndex];
}

- (void)insertObject:(NSURL *)obj inOrphanedFilesAtIndex:(NSUInteger)theIndex {
    [orphanedFiles insertObject:obj atIndex:theIndex];
}

- (void)removeObjectFromOrphanedFilesAtIndex:(NSUInteger)theIndex {
    [orphanedFiles removeObjectAtIndex:theIndex];
}

#pragma mark TableView stuff

// dummy dataSource implementation
- (NSInteger)numberOfRowsInTableView:(NSTableView *)tv { return 0; }

- (NSView *)tableView:(NSTableView *)tv viewForTableColumn:(NSTableColumn *)tableColumn row:(NSInteger)row {
    return [tv makeViewWithIdentifier:[tableColumn identifier] owner:self];
}

- (IBAction)showFile:(id)sender{
    NSInteger row = [tableView clickedRow];
    if (row == -1)
        return;
    
    NSIndexSet *rowIndexes = [tableView selectedRowIndexes];
    if ([rowIndexes containsIndex:row] == NO)
        rowIndexes = [NSIndexSet indexSetWithIndex:row];
    
    NSArray *paths = [[[arrayController arrangedObjects] objectsAtIndexes:rowIndexes] valueForKey:@"path"];
    NSInteger type = ([sender isKindOfClass:[NSMenuItem class]]) ? [sender tag] : 0;
    NSWorkspace *ws = [NSWorkspace sharedWorkspace];
    NSMutableArray *urls = [NSMutableArray array];
    
    for (NSString *path in paths)
        [urls addObject:[NSURL fileURLWithPath:path isDirectory:NO]];
    if(type == 1)
        [ws openURLs:urls withSearchString:@""];
    else
        [ws activateFileViewerSelectingURLs:urls];
}   

- (void)trashFiles:(NSArray *)files {
    [[self mutableArrayValueForKey:@"orphanedFiles"] removeObjectsInArray:files];
    [[NSWorkspace sharedWorkspace] recycleURLs:files completionHandler:nil];
}

- (IBAction)moveToTrash:(id)sender{
    NSInteger row = [tableView clickedRow];
    if (row == -1)
        return;
    
    NSIndexSet *rowIndexes = [tableView selectedRowIndexes];
    if ([rowIndexes containsIndex:row] == NO)
        rowIndexes = [NSIndexSet indexSetWithIndex:row];
    
    NSArray *files = [[arrayController arrangedObjects] objectsAtIndexes:rowIndexes];
    NSAlert *alert = [[NSAlert alloc] init];
    [alert setMessageText:NSLocalizedString(@"Move Files to Trash?", @"Message in alert dialog when deleting a file")];
    [alert setInformativeText:NSLocalizedString(@"Do you want to move the removed files to the trash?", @"Informative text in alert dialog")];
    [alert addButtonWithTitle:NSLocalizedString(@"Yes", @"Button title")];
    [alert addButtonWithTitle:NSLocalizedString(@"No", @"Button title")];
    [alert beginSheetModalForWindow:[self window] completionHandler:^(NSModalResponse returnCode){
        if (returnCode == NSAlertFirstButtonReturn)
            [self trashFiles:files];
    }];
}

- (id<NSPasteboardWriting>)tableView:(NSTableView *)tv pasteboardWriterForRow:(NSInteger)row {
    return [[arrayController arrangedObjects] objectAtIndex:row];
}

- (void)tableView:(NSTableView *)tv draggingSession:(NSDraggingSession *)session willBeginAtPoint:(NSPoint)screenPoint forRowIndexes:(NSIndexSet *)rowIndexes {
    draggedFiles = nil;
    draggedFiles = [[arrayController arrangedObjects] objectsAtIndexes:rowIndexes];
}

- (void)tableView:(NSTableView *)tv concludeDragOperation:(NSDragOperation)operation{
    if (operation == NSDragOperationDelete && [draggedFiles count]) {
        NSAlert *alert = [[NSAlert alloc] init];
        [alert setMessageText:NSLocalizedString(@"Move Files to Trash?", @"Message in alert dialog when deleting a file")];
        [alert setInformativeText:NSLocalizedString(@"Do you want to move the removed files to the trash?", @"Informative text in alert dialog")];
        [alert addButtonWithTitle:NSLocalizedString(@"Yes", @"Button title")];
        [alert addButtonWithTitle:NSLocalizedString(@"No", @"Button title")];
        [alert beginSheetModalForWindow:[self window] completionHandler:^(NSModalResponse returnCode){
            if (returnCode == NSAlertFirstButtonReturn)
                [self trashFiles:draggedFiles];
        }];
    }
    draggedFiles = nil;
}

- (NSImage *)tableView:(NSTableView *)aTableView dragImageForRowsWithIndexes:(NSIndexSet *)dragRows{
    NSPasteboard *pboard = [NSPasteboard pasteboardWithName:NSPasteboardNameDrag];
    NSArray *fileURLs = [pboard readFileURLsOfTypes:nil];
    NSImage *image = nil;
    
    if ([fileURLs count] > 0)
        image = [[NSWorkspace sharedWorkspace] iconForFiles:[fileURLs valueForKey:@"path"]];
    
    return [image dragImageWithCount:[fileURLs count]];
}

- (void)tableViewSelectionDidChange:(NSNotification *)notification {
    if ([QLPreviewPanel sharedPreviewPanelExists] && [[QLPreviewPanel sharedPreviewPanel] isVisible] && [[QLPreviewPanel sharedPreviewPanel] dataSource] == self)
        [[QLPreviewPanel sharedPreviewPanel] reloadData];
}

- (void)tableViewInsertSpace:(NSTableView *)aTableView {
    [self previewAction:nil];
}

- (void)tableViewInsertShiftSpace:(NSTableView *)aTableView {}

#pragma mark Contextual menu

- (void)menuNeedsUpdate:(NSMenu *)menu {
    [menu removeAllItems];
    if (menu == [tableView menu] && [tableView clickedRow] != -1)
        [menu addItemsFromMenu:contextMenu];
}
#pragma mark Quick Look Panel Support

- (BOOL)acceptsPreviewPanelControl:(QLPreviewPanel *)panel {
    return YES;
}

- (void)beginPreviewPanelControl:(QLPreviewPanel *)panel {
    [panel setDelegate:self];
    [panel setDataSource:self];
}

- (void)endPreviewPanelControl:(QLPreviewPanel *)panel {
}

- (NSInteger)numberOfPreviewItemsInPreviewPanel:(QLPreviewPanel *)panel {
    return [[tableView selectedRowIndexes] count];
}

- (id <QLPreviewItem>)previewPanel:(QLPreviewPanel *)panel previewItemAtIndex:(NSInteger)anIndex {
    return [[[arrayController arrangedObjects] objectsAtIndexes:[tableView selectedRowIndexes]] objectAtIndex:anIndex];
}

- (NSRect)previewPanel:(QLPreviewPanel *)panel sourceFrameOnScreenForPreviewItem:(id <QLPreviewItem>)item {
    NSUInteger row = [[arrayController arrangedObjects] indexOfObject:item];
    NSRect iconRect = NSZeroRect;
    if (item != nil && row != NSNotFound) {
        NSImageView *imageView = [[tableView viewAtColumn:0 row:row makeIfNecessary:NO] imageView];
        if (imageView && NSIsEmptyRect([imageView visibleRect]) == NO)
            iconRect = [imageView convertRectToScreen:[imageView bounds]];
    }
    return iconRect;
}

- (NSImage *)previewPanel:(QLPreviewPanel *)panel transitionImageForPreviewItem:(id <QLPreviewItem>)item contentRect:(NSRect *)contentRect {
    return [[NSWorkspace sharedWorkspace] iconForFile:[(NSURL *)item path]];
}

- (BOOL)previewPanel:(QLPreviewPanel *)panel handleEvent:(NSEvent *)event {
    if ([event type] == NSEventTypeKeyDown) {
        [tableView keyDown:event];
        return YES;
    }
    return NO;
}

#pragma mark Private

- (void)refreshOrphanedFiles{
    [self startAnimationWithStatusMessage:[NSLocalizedString(@"Looking for orphaned files", @"Status message") stringByAppendingEllipsis]];
    // do the actual work with a zero delay to let the UI update 
    dispatch_async(dispatch_get_main_queue(), ^{

        [[self mutableArrayValueForKey:@"orphanedFiles"] removeAllObjects];
        
        NSURL *baseURL = [self baseURL];
        
        if (baseURL) {
            if (queue == NULL)
                queue = dispatch_queue_create("edu.ucsd.cs.mmccrack.bibdesk.queue.BDSKOrphanedFilesFinder", NULL);
            
            NSSet *knownFiles = [self knownFiles];
            dispatch_async(queue, ^{
                [self checkForOrphansWithKnownFiles:knownFiles baseURL:baseURL];
            });
            
        } else {
            NSBeep();
            [self stopAnimationWithStatusMessage:NSLocalizedString(@"Unknown papers folder.", @"Status message")];
        }
    });
}

- (void)startAnimationWithStatusMessage:(NSString *)message{
    [progressIndicator startAnimation:nil];
    [refreshButton setTitle:NSLocalizedString(@"Stop", @"Button title")];
    [refreshButton setAction:@selector(stopRefreshing:)];
    [refreshButton setToolTip:NSLocalizedString(@"Stop looking for orphaned files", @"Tool tip message")];
    [statusField setStringValue:message];
}

- (void)stopAnimationWithStatusMessage:(NSString *)message{
    [progressIndicator stopAnimation:nil];
    [refreshButton setTitle:NSLocalizedString(@"Refresh", @"Button title")];
    [refreshButton setAction:@selector(refreshOrphanedFiles:)];
    [refreshButton setToolTip:NSLocalizedString(@"Refresh the list of orphaned files", @"Tool tip message")];
    [statusField setStringValue:message];
}

- (void)checkForOrphansWithKnownFiles:(NSSet *)theFiles baseURL:(NSURL *)theURL;
{
    // set the stop flag so enumeration ceases
    // CMH: is this necessary, shouldn't we already be done as we're on the same thread?
    atomic_store(&keepEnumerating, NO);
    
    [self clearFoundFiles];
    
    atomic_store(&keepEnumerating, YES);
    atomic_store(&allFilesEnumerated, NO);
    
    // increase file limit for enumerating a home directory http://developer.apple.com/qa/qa2001/qa1292.html
    struct rlimit limit;
    int err;
    
    err = getrlimit(RLIMIT_NOFILE, &limit);
    if (err == 0) {
        limit.rlim_cur = RLIM_INFINITY;
        (void) setrlimit(RLIMIT_NOFILE, &limit);
    }
        
    // run directory enumerator; if knownFiles doesn't contain object, add to foundFiles
    NSFileManager *fm = [[NSFileManager alloc] init];
    NSDirectoryEnumerator *dirEnum = [fm enumeratorAtURL:theURL includingPropertiesForKeys:@[NSURLIsDirectoryKey, NSURLIsPackageKey] options:NSDirectoryEnumerationSkipsHiddenFiles errorHandler:nil];
    
    for (NSURL *aURL in dirEnum) {
        if (NO == atomic_load(&keepEnumerating))
            break;
        
        if ([foundFiles count] >= 16)
            [self flushFoundFiles];
        
        NSNumber *isDir = nil;
        NSNumber *isPackage = nil;
        [aURL getResourceValue:&isDir forKey:NSURLIsDirectoryKey error:NULL];
        [aURL getResourceValue:&isPackage forKey:NSURLIsPackageKey error:NULL];
        
        if ((NO == [isDir boolValue] || [isPackage boolValue]) && [theFiles containsObject:aURL] == NO)
            [foundFiles addObject:aURL];
    }
    
    
    // see if we have some left in the cache
    [self flushFoundFiles];
    
    // keepEnumerating is 0 when enumeration was stopped
    if (atomic_load(&keepEnumerating) == YES)
        atomic_store(&allFilesEnumerated, YES);
    
    // notify the delegate that we're done
    dispatch_async(dispatch_get_main_queue(), ^{
        NSUInteger count = [[arrayController arrangedObjects] count];
        NSString *message = count == 1 ? [NSString stringWithFormat:NSLocalizedString(@"%ld orphaned file found", @"Status message"), (long)count] : [NSString stringWithFormat:NSLocalizedString(@"%ld orphaned files found", @"Status message"), (long)count];
        if ([self allFilesEnumerated] == NO)
            message = [NSString stringWithFormat:@"%@. %@", NSLocalizedString(@"Stopped", @"Partial status message"), message];
        [self stopAnimationWithStatusMessage:message];
        [[NSNotificationCenter defaultCenter] postNotificationName:BDSKOrphanedFilesFinderFinishedNotification object:self];
    });
}

- (void)flushFoundFiles;
{
    if([foundFiles count]){
        NSArray *newFiles = [foundFiles copy];
        dispatch_async(dispatch_get_main_queue(), ^{
            NSMutableArray *mutableArray = [self mutableArrayValueForKey:@"orphanedFiles"];
            [mutableArray addObjectsFromArray:newFiles];
            NSUInteger count = [[arrayController arrangedObjects] count];
            NSString *message = count == 1 ? [NSString stringWithFormat:NSLocalizedString(@"%ld orphaned file found", @"Status message"), (long)count] : [NSString stringWithFormat:NSLocalizedString(@"%ld orphaned files found", @"Status message"), (long)count];
            [statusField setStringValue:[message stringByAppendingEllipsis]];
        });
        [self clearFoundFiles];
    }
}

- (void)clearFoundFiles;
{
    [foundFiles removeAllObjects];
}

- (BOOL)allFilesEnumerated { return YES == atomic_load(&allFilesEnumerated); }

- (void)stopEnumerating { atomic_store(&keepEnumerating, NO); }

@end
