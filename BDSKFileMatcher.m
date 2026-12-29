//
//  BDSKFileMatcher.m
//  Bibdesk
//
//  Created by Adam Maxwell on 02/09/07.
/*
 This software is Copyright (c) 2007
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

#import "BDSKFileMatcher.h"
#import "BibItem.h"
#import "BDSKTreeNode.h"
#import "BDSKDocumentController.h"
#import "BDSKStringConstants.h"
#import "NSString_BDSKExtensions.h"
#import "NSWorkspace_BDSKExtensions.h"
#import "BibDocument_Actions.h"
#import "NSImage_BDSKExtensions.h"
#import "BibAuthor.h"
#import "BDSKFileMatchConfigController.h"
#import "BDSKOutlineView.h"
#import "NSGeometry_BDSKExtensions.h"
#import "NSBezierPath_BDSKExtensions.h"
#import "BDSKLinkedFile.h"
#import "NSParagraphStyle_BDSKExtensions.h"
#import "NSInvocation_BDSKExtensions.h"
#import "NSWindowController_BDSKExtensions.h"
#import "NSPasteboard_BDSKExtensions.h"
#import "NSEvent_BDSKExtensions.h"
#import "NSView_BDSKExtensions.h"
#import "BDSKPublicationsArray.h"

#define BDSKShouldLogFilesAddedToMatchingSearchIndexKey @"BDSKShouldLogFilesAddedToMatchingSearchIndex"

#define MAX_SEARCHKIT_RESULTS 10
#define LEAF_ROW_HEIGHT 20.0
#define GROUP_ROW_HEIGHT 24.0

#define PUB_KEY             @"pub"
#define FILEURL_KEY         @"fileURL"
#define STRING_KEY          @"string"
#define SEARCHSTRING_KEY    @"searchString"
#define IMAGE_KEY           @"image"
#define SCORE_KEY           @"score"
#define CHILDREN_KEY        @"children"

@interface BDSKTreeNode (BDSKFileMatcher) <QLPreviewItem>
@end

@interface BDSKFileMatcher ()

- (NSArray *)copyTreeNodesWithPublications:(NSArray *)pubs;
- (void)searchIndex:(SKIndexRef)searchIndex withPublicationNodes:(NSArray *)pubNodes;

// entry point to the searching/matching; acquire indexingLock first
- (void)indexAndSearchFiles:(NSArray *)fileURLs withPublicationNodes:(NSArray *)pubNodes;

- (void)handleRemoveDocumentNotification:(NSNotification *)notification;

@end

@implementation BDSKFileMatcher

@synthesize outlineView, progressIndicator, statusField, abortButton, configureButton;

static id sharedFileMatcher = nil;

+ (BDSKFileMatcher *)sharedFileMatcher;
{
    if (nil == sharedFileMatcher)
        sharedFileMatcher = [[self alloc] init];
    return sharedFileMatcher;
}

- (instancetype)initWithWindow:(NSWindow *)window
{
    BDSKPRECONDITION(sharedFileMatcher == nil);
    self = [super initWithWindow:nil];
    if (self) {
        matches = [[NSMutableArray alloc] init];
        shouldAbort = NO;
    }
    return self;
}

- (NSString *)windowNibName { return @"FileMatcher"; }

- (void)windowDidLoad
{
    [self setWindowFrameAutosaveName:@"Orphaned File Matcher Panel"];
    
    [outlineView setStronglyReferencesItems:YES];
    
    [outlineView setDoubleAction:@selector(openAction:)];
    [outlineView setTarget:self];
    [outlineView registerForDraggedTypes:@[NSPasteboardTypeFileURL, NSFilenamesPboardType]];
    [progressIndicator setUsesThreadedAnimation:YES];
    [abortButton setEnabled:NO];
    [statusField setStringValue:@""];
    
    [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(handleRemoveDocumentNotification:) name:BDSKDocumentControllerRemoveDocumentNotification object:nil];
}

// API: try to match these files (pass nil for pubs to use the front document)
- (void)matchFiles:(NSArray *)absoluteURLs withPublications:(NSArray *)pubs;
{
    
    if (nil == pubs) {
        BibDocument *doc = [[NSDocumentController sharedDocumentController] mainDocument];
        if (nil == doc) {
            NSAlert *alert = [[NSAlert alloc] init];
            [alert setMessageText:NSLocalizedString(@"No front document", @"")];
            [alert setInformativeText:NSLocalizedString(@"You need to open a document in order to match publications.", @"")];
            [alert runModal];
            return;
        }
        pubs = [[NSArray alloc] initWithArray:[doc publications] copyItems:NO];
    }
    
    // for the progress indicator
    [[self window] makeKeyAndOrderFront:self];
    [abortButton setEnabled:YES];
    [statusField setStringValue:@""];
    [progressIndicator setDoubleValue:0.0];
    [progressIndicator startAnimation:nil];

    // wait for the current aborted block is finished
    if (group) {
        atomic_store(&shouldAbort, YES);
        dispatch_group_wait(group, DISPATCH_TIME_FOREVER); 
    } else {
        group = dispatch_group_create();
    }
    
    [matches removeAllObjects];
    [outlineView reloadData];
    
    atomic_store(&shouldAbort, NO);
    
    // get the root nodes array on the main thread, since it uses BibItem methods
    NSArray *treeNodes = [self copyTreeNodesWithPublications:pubs];
    
    dispatch_group_async(group, dispatch_get_global_queue(DISPATCH_QUEUE_PRIORITY_DEFAULT, 0), ^{
        [self indexAndSearchFiles:absoluteURLs withPublicationNodes:treeNodes];
    });
}

- (IBAction)openAction:(id)sender;
{
    id clickedItem = [outlineView itemAtRow:[outlineView clickedRow]];
    id obj = [clickedItem valueForKey:PUB_KEY];
    if (obj && [[obj owner] respondsToSelector:@selector(editPub:)])
        [[obj owner] editPub:obj];
    else if ((obj = [clickedItem valueForKey:FILEURL_KEY]))
        [[NSWorkspace sharedWorkspace] openURLs:@[obj] withSearchString:[clickedItem valueForKey:SEARCHSTRING_KEY]];
    else NSBeep();
}

- (IBAction)abort:(id)sender;
{
    BOOL expected = NO;
    if (NO == atomic_compare_exchange_strong(&shouldAbort, &expected, YES))
        NSBeep();
    [abortButton setEnabled:NO];
    [progressIndicator stopAnimation:nil];
}

- (IBAction)configure:(id)sender;
{
    BDSKFileMatchConfigController *config = [[BDSKFileMatchConfigController alloc] init];
    [config beginSheetModalForWindow:[self window] completionHandler:^(NSModalResponse result){
        [self matchFiles:[config files] withPublications:[config publications]];
    }];
}

- (IBAction)previewAction:(id)sender;
{
    if ([QLPreviewPanel sharedPreviewPanelExists] && [[QLPreviewPanel sharedPreviewPanel] isVisible])
        [[QLPreviewPanel sharedPreviewPanel] orderOut:nil];
    else
        [[QLPreviewPanel sharedPreviewPanel] makeKeyAndOrderFront:nil];
}

- (BOOL)validateMenuItem:(NSMenuItem *)menuItem {
    if ([menuItem action] == @selector(previewAction:)) {
        return [[outlineView selectedRowIndexes] count] > 0;
    }
    return YES;
}

#pragma mark Outline view drag-and-drop

- (id<NSPasteboardWriting>)outlineView:(NSOutlineView *)olv pasteboardWriterForItem:(id)item {
    if ([item isLeaf])
        return [item fileURL];
    return nil;
}

- (NSDragOperation)outlineView:(NSOutlineView*)olv validateDrop:(id <NSDraggingInfo>)info proposedItem:(id)item proposedChildIndex:(NSInteger)idx;
{
    NSPasteboard *pboard = [info draggingPasteboard];
    if ([[info draggingSource] isEqual:outlineView] && [item isLeaf] == NO && [pboard canReadFileURLOfTypes:nil]) {
        [olv setDropItem:item dropChildIndex:NSOutlineViewDropOnItemIndex];
        return NSDragOperationLink;
    }
    return NSDragOperationNone;
}

- (BOOL)outlineView:(NSOutlineView*)olv acceptDrop:(id <NSDraggingInfo>)info item:(id)item childIndex:(NSInteger)idx;
{
    NSPasteboard *pboard = [info draggingPasteboard];
    NSArray *fileURLs = [pboard readFileURLsOfTypes:nil];
    if ([fileURLs count] == 0)
        return NO;
    
    BibItem *pub = [item valueForKey:PUB_KEY];
    if ([[NSUserDefaults standardUserDefaults] boolForKey:BDSKUseLocalUrlAndUrlKey]) {
        NSString *oldValue = [[pub valueOfField:BDSKLocalUrlString inherit:NO] copy];
        [pub setField:BDSKLocalUrlString toURLValue:[fileURLs objectAtIndex:0]];
        [(BibDocument *)[pub owner] userChangedField:BDSKLocalUrlString ofPublication:pub from:oldValue to:[pub valueOfField:BDSKLocalUrlString inherit:NO]];
    } else {
        [pub addFileForURL:[fileURLs objectAtIndex:0] autoFile:NO runScriptHook:YES];
    }
    [[pub undoManager] setActionName:NSLocalizedString(@"Edit Publication", @"Undo action name")];
    return YES;
}

#pragma mark Delegate display methods

- (NSView *)outlineView:(NSOutlineView *)ov viewForTableColumn:(NSTableColumn *)tableColumn item:(id)item {
    NSString *identifier = [tableColumn identifier];
    if ([item isLeaf] == NO)
        identifier = [identifier stringByAppendingString:@"Head"];
    return [ov makeViewWithIdentifier:identifier owner:self];
}

// return a larger row height for the items; tried using a spotlight controller image, but row size is too large to be practical
- (CGFloat)outlineView:(NSOutlineView *)ov heightOfRowByItem:(id)item
{
    return [item isLeaf] ? LEAF_ROW_HEIGHT : GROUP_ROW_HEIGHT;
}

- (BOOL)outlineView:(NSOutlineView *)ov shouldSelectItem:(id)item;
{
    return [item isLeaf];
}

#pragma mark Outline view delegate

- (void)outlineViewSelectionDidChange:(NSNotification *)notification {
    if ([QLPreviewPanel sharedPreviewPanelExists] && [[QLPreviewPanel sharedPreviewPanel] isVisible] && [[QLPreviewPanel sharedPreviewPanel] dataSource] == self)
        [[QLPreviewPanel sharedPreviewPanel] reloadData];
}

- (void)outlineViewInsertSpace:(NSOutlineView *)anOutlineView {
    [self previewAction:nil];
}

- (void)outlineViewInsertShiftSpace:(NSOutlineView *)anOutlineView {}

#pragma mark Outline view datasource

- (id)outlineView:(NSOutlineView *)ov child:(NSInteger)idx ofItem:(id)item;
{
    return nil == item ? [matches objectAtIndex:idx] : [item objectInChildrenAtIndex:idx];
}

- (BOOL)outlineView:(NSOutlineView *)ov isItemExpandable:(id)item;
{
    return item ? (NO == [item isLeaf]) : YES;
}

- (NSInteger)outlineView:(NSOutlineView *)ov numberOfChildrenOfItem:(id)item;
{
    return item ? [item countOfChildren] : [matches count];
}

- (id)outlineView:(NSOutlineView *)ov objectValueForTableColumn:(NSTableColumn *)tableColumn byItem:(id)item;
{
    return item;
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
    return [[outlineView selectedRowIndexes] count];
}

- (id <QLPreviewItem>)previewPanel:(QLPreviewPanel *)panel previewItemAtIndex:(NSInteger)anIndex {
    return [[outlineView selectedItems] objectAtIndex:anIndex];
}

- (NSRect)previewPanel:(QLPreviewPanel *)panel sourceFrameOnScreenForPreviewItem:(id <QLPreviewItem>)item {
    NSInteger row = [outlineView rowForItem:item];
    NSRect iconRect = NSZeroRect;
    if (item != nil && row != -1) {
        NSImageView *imageView = [[outlineView viewAtColumn:0 row:row makeIfNecessary:NO] imageView];
        if (imageView) {
            iconRect = [imageView bounds];
            if (NSIntersectsRect([imageView visibleRect], iconRect))
                iconRect = [imageView convertRectToScreen:iconRect];
            else
                iconRect = NSZeroRect;
        }
    }
    return iconRect;
}

- (NSImage *)previewPanel:(QLPreviewPanel *)panel transitionImageForPreviewItem:(id <QLPreviewItem>)item contentRect:(NSRect *)contentRect {
    return [(id)item valueForKey:IMAGE_KEY];
}

- (BOOL)previewPanel:(QLPreviewPanel *)panel handleEvent:(NSEvent *)event {
    if ([event type] == NSEventTypeKeyDown) {
        [outlineView keyDown:event];
        return YES;
    }
    return NO;
}

#pragma mark Private

static NSString *searchStringWithPub(BibItem *pub)
{
    // may be better ways to do this, but we'll try search for title and then append the first author's last name (if available) (note that we're not using phrase search at the moment, since it causes an occasional crash; that would require enclosing title in double quotes
    NSMutableString *searchString = [NSMutableString stringWithString:[[pub title] stringByRemovingTeX]];
    NSString *name = [[pub firstAuthorOrEditor] lastName];
    if (name)
        [searchString appendStrings:@" AND ", name, nil];
    return searchString;
}

static NSString *titleStringWithPub(BibItem *pub)
{
    return [NSString stringWithFormat:@"%@ (%@)", [pub displayTitle], [pub peopleStringForDisplayFromField:BDSKAuthorString]];
}

// caller is reponsible for releasing the array, since the autorelease pool on the main thread may pop before the invocation's return value is requested
- (NSArray *)copyTreeNodesWithPublications:(NSArray *)pubs;
{
    NSAssert([NSThread isMainThread], @"method must be called from the main thread");

    NSMutableArray *nodes = [[NSMutableArray alloc] init];
    for (BibItem *pub in pubs) {
        BDSKTreeNode *theNode = [[BDSKTreeNode alloc] init];

        // we add the pub to the tree so it's retained, but don't touch it in the thread!
        [theNode setValue:pub forKey:PUB_KEY];
        
        // grab these strings on the main thread, since we need them in the worker thread
        [theNode setValue:titleStringWithPub(pub)  forKey:STRING_KEY];
        [theNode setValue:searchStringWithPub(pub) forKey:SEARCHSTRING_KEY];

        [theNode setValue:[NSImage imageNamed:@"cacheDocIcon"] forKey:IMAGE_KEY];

        [nodes addObject:theNode];
    }
    return nodes;
}

// normalize scores on a per-parent basis
static void normalizeScoresForItem(BDSKTreeNode *parent, CGFloat maxScore)
{
    // nodes are shallow, so we only traverse 1 deep
    NSUInteger i, iMax = [parent countOfChildren];
    for (i = 0; i < iMax; i++) {
        BDSKTreeNode *child = [parent objectInChildrenAtIndex:i];
        NSNumber *score = [child valueForKey:SCORE_KEY];
        if (score) {
            CGFloat oldValue = [score doubleValue];
            double newValue = oldValue/maxScore;
            [child setValue:[NSNumber numberWithDouble:newValue] forKey:SCORE_KEY];
        }
    }
}

// this method iterates available publications, trying to match them up with a file
- (void)searchIndex:(SKIndexRef)searchIndex withPublicationNodes:(NSArray *)pubNodes;
{
    BDSKPRECONDITION([pubNodes count]);
        
    NSParameterAssert(NULL != searchIndex);
    SKIndexFlush(searchIndex);

    dispatch_async(dispatch_get_main_queue(), ^{
        [progressIndicator setDoubleValue:(0.0)];
        [statusField setStringValue:[NSLocalizedString(@"Searching document", @"") stringByAppendingEllipsis]];
    });
    
    double val = 0;
    double max = [pubNodes count];
    
    for (BDSKTreeNode *node in pubNodes) {
    
        if (atomic_load(&shouldAbort)) break;
        
        @autoreleasepool {
            
            NSString *searchString = [node valueForKey:SEARCHSTRING_KEY];
            
            SKSearchRef search = SKSearchCreate(searchIndex, (__bridge CFStringRef)searchString, kSKSearchOptionDefault);
            
            // if we get more than 10 matches back per pub, the results will be pretty useless anyway
            SKDocumentID docID[MAX_SEARCHKIT_RESULTS];
            float scores[MAX_SEARCHKIT_RESULTS];
            
            CFIndex numFound;
            
            Boolean moreToFind;
            float thisScore, maxScore = 0.0;
            BOOL foundMatches = NO;
            
            do {
                
                moreToFind = SKSearchFindMatches(search, MAX_SEARCHKIT_RESULTS, docID, scores, (CFTimeInterval)(MAX_SEARCHKIT_RESULTS/2.0), &numFound);
                
                if (numFound) {
                    
                    CFURLRef urls[MAX_SEARCHKIT_RESULTS];
                    SKIndexCopyDocumentURLsForDocumentIDs(searchIndex, numFound, docID, urls);
                    
                    NSInteger i, iMax = numFound;
                    
                    // now we have a matching file; we could remove it from the index, but multiple matches are reasonable
                    for (i =  0; i < iMax; i++) {
                        BDSKTreeNode *child = [[BDSKTreeNode alloc] init];
                        [child setValue:(__bridge NSURL *)urls[i] forKey:FILEURL_KEY];
                        [child setValue:[[(__bridge NSURL *)urls[i] path] stringByAbbreviatingWithTildeInPath] forKey:STRING_KEY];
                        [child setValue:[[NSWorkspace sharedWorkspace] iconForFile:[(__bridge NSURL *)urls[i] path]] forKey:IMAGE_KEY];
                        [child setValue:searchString forKey:SEARCHSTRING_KEY];
                        thisScore = scores[i];
                        maxScore = MAX(maxScore, thisScore);
                        [child setValue:[NSNumber numberWithDouble:thisScore] forKey:SCORE_KEY];
                        [[node mutableArrayValueForKey:CHILDREN_KEY] addObject:child];
                        CFRelease(urls[i]);
                    }
                    foundMatches = YES;
                }
                
            } while (numFound && moreToFind);
            
            SKSearchCancel(search);
            CFRelease(search);
            
            normalizeScoresForItem(node, maxScore);
            [node setValue:[NSString stringWithFormat:@"%ld", (long)[node countOfChildren]] forKey:SCORE_KEY];
            NSSortDescriptor *sort = [[NSSortDescriptor alloc] initWithKey:SCORE_KEY ascending:NO];
            NSArray *sortDescriptors = [[NSArray alloc] initWithObjects:sort, nil];
            [[node mutableArrayValueForKey:CHILDREN_KEY] sortUsingDescriptors:sortDescriptors];
            
            val++;
            dispatch_async(dispatch_get_main_queue(), ^{
                if (foundMatches) {
                    [matches addObject:node];
                    [outlineView reloadData];
                }
                [progressIndicator setDoubleValue:(val/max)];
            });
        }
    }
    
    if (NO == atomic_load(&shouldAbort)) {
        dispatch_async(dispatch_get_main_queue(), ^{
            [progressIndicator setDoubleValue:(1.0)];
            [statusField setStringValue:NSLocalizedString(@"Search complete!", @"")];
        });
    } else {
        dispatch_async(dispatch_get_main_queue(), ^{
            [statusField setStringValue:NSLocalizedString(@"Search aborted.", @"")];
        });
    }
}

static SKIndexRef createSearchIndex()
{
    CFMutableDataRef indexData = CFDataCreateMutable(CFAllocatorGetDefault(), 0);
    
    CFMutableDictionaryRef opts = CFDictionaryCreateMutable(NULL, 0, &kCFTypeDictionaryKeyCallBacks, &kCFTypeDictionaryValueCallBacks);
    
    // we generally shouldn't need to index the (default) first 2000 terms just to get title and author
    CFDictionaryAddValue(opts, kSKMaximumTerms, (__bridge CFNumberRef)@200);
    
    // kSKProximityIndexing is unused for now, since it slows things down and caused a crash on one of my files rdar://problem/4988691 (fixed in 10.5)
    CFDictionaryAddValue(opts, kSKProximityIndexing, kCFBooleanTrue);
    SKIndexRef searchIndex = SKIndexCreateWithMutableData(indexData, NULL, kSKIndexInverted, opts);
    CFRelease(opts);
    CFRelease(indexData);
    return searchIndex;
}   

- (void)indexAndSearchFiles:(NSArray *)fileURLs withPublicationNodes:(NSArray *)pubNodes;
{    
    SKIndexRef searchIndex = createSearchIndex();
    double val = 0;
    double max = [fileURLs count];
    
    dispatch_async(dispatch_get_main_queue(), ^{
        [progressIndicator setDoubleValue:0.0];
        [statusField setStringValue:[NSLocalizedString(@"Indexing files", @"") stringByAppendingEllipsis]];
    });
    
    // some HTML files cause a deadlock or crash in -[NSHTMLReader _loadUsingLibXML2] rdar://problem/4988303 (fixed in 10.5)
    BOOL shouldLog = [[NSUserDefaults standardUserDefaults] boolForKey:BDSKShouldLogFilesAddedToMatchingSearchIndexKey];
    
    for (NSURL *url in fileURLs) {
        if (atomic_load(&shouldAbort)) break;
        
        SKDocumentRef doc = SKDocumentCreateWithURL((__bridge CFURLRef)url);
        
        if (shouldLog)
            NSLog(@"%@", url);
        
        if (doc) {
            SKIndexAddDocument(searchIndex, doc, NULL, TRUE);
            CFRelease(doc);
        }
        // forcing a redisplay at every step is ok since adding documents to the index is pretty slow
        val++;
        dispatch_async(dispatch_get_main_queue(), ^{
            [progressIndicator setDoubleValue:(val/max)];
        });
    }
    
    if (NO == atomic_load(&shouldAbort)) {
        dispatch_async(dispatch_get_main_queue(), ^{
            [progressIndicator setDoubleValue:(1.0)];
            [statusField setStringValue:NSLocalizedString(@"Indexing complete!", @"")];
        });
        [self searchIndex:searchIndex withPublicationNodes:pubNodes];
    } else {
        dispatch_async(dispatch_get_main_queue(), ^{
            [statusField setStringValue:NSLocalizedString(@"Indexing aborted.", @"")];
        });
    }
    
    if (searchIndex)
        CFRelease(searchIndex);
    
    // disable the stop button and progress animation
    dispatch_sync(dispatch_get_main_queue(), ^{
        [abortButton setEnabled:NO];
        [progressIndicator stopAnimation:nil];
        if (documentWasRemoved)
            [self handleRemoveDocumentNotification:nil];
    });
}

- (void)handleRemoveDocumentNotification:(NSNotification *)notification {
    if ([abortButton isEnabled]) {
        documentWasRemoved = YES;
    } else {
        NSArray *nodesToRemove = [matches filteredArrayUsingPredicate:[NSPredicate predicateWithFormat:@"pub.owner = nil"]];
        if ([nodesToRemove count]) {
            [matches removeObjectsInArray:nodesToRemove];
            [outlineView reloadData];
        }
        documentWasRemoved = NO;
    }
}

@end

@implementation BDSKTreeNode (BDSKFileMatcher)

- (NSURL *)previewItemURL {
    return [self valueForKey:FILEURL_KEY];
}

- (NSString *)previewItemTitle {
    return [self valueForKey:STRING_KEY];
}

@end
