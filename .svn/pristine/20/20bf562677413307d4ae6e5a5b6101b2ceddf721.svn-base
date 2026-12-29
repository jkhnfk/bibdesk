//
//  BDSKFileContentSearchController.m
//  BibDesk
//
//  Created by Adam Maxwell on 10/06/05.
/*
 This software is Copyright (c) 2005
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

#import "BDSKFileContentSearchController.h"
#import "BDSKFileSearchIndex.h"
#import "BDSKEdgeView.h"
#import "BibItem.h"
#import "BDSKStringConstants.h"
#import "NSString_BDSKExtensions.h"
#import "NSImage_BDSKExtensions.h"
#import "NSWorkspace_BDSKExtensions.h"
#import "NSAttributedString_BDSKExtensions.h"
#import "BDSKFileSearch.h"
#import "BDSKFileSearchResult.h"
#import "BDSKLevelIndicatorCell.h"
#import "BDSKOwnerProtocol.h"
#import "BibDocument_Search.h"
#import "NSArray_BDSKExtensions.h"
#import "BDSKPublicationsArray.h"
#import "BDSKTableView.h"
#import "NSTableView_BDSKExtensions.h"


@implementation BDSKFileContentSearchController

@synthesize resultsArrayController, tableView, controlView, indexProgressBar, statusField, delegate, searchField, savedRecentSearches, results, filteredResults;
@dynamic shouldShowControlView, selectedIdentifierURLs, selectedURLs, selectedResults, clickedOrSelectedIdentifierURLs, clickedOrSelectedURLs, clickedOrSelectedResults, sortDescriptorData;

- (instancetype)initForOwner:(id<BDSKOwner>)owner
{    
    self = [super initWithNibName:@"BDSKFileContentSearch" bundle:nil];
    if (self) {
        results = nil;
        filteredResults = nil;
        filterURLs = nil;
        canceledSearch = NO;
        searchIndex = [[BDSKFileSearchIndex alloc] initForOwner:owner];
        search = [[BDSKFileSearch alloc] initWithIndex:searchIndex delegate:self];
        savedRecentSearches = [[NSArray alloc] init];
        // make sure the nib is loaded, as various methods require objects from it
        [self view];
    }
    return self;
}

- (void)dealloc
{
    [tableView setDelegate:nil];
    [tableView setDataSource:nil];
}

- (void)viewDidLoad {
    [super viewDidLoad];
    
    [tableView setFontNamePreferenceKey:BDSKFileContentSearchTableViewFontNameKey];
    [tableView setFontSizePreferenceKey:BDSKFileContentSearchTableViewFontSizeKey];
    
    if (@available(macOS 11.0, *))
        [tableView setStyle:NSTableViewStyleFullWidth];
    
    // Do custom view setup
    [controlView setEdges:BDSKRectEdgesMinY];
    [controlView setColor:[controlView colorForEdge:NSRectEdgeMaxY] forEdge:NSRectEdgeMinY];
    
    // we might remove this, so keep a retained reference
    [tableView enclosingScrollView];
    
    // @@ workaround: the font from prefs seems to be overridden by the nib; maybe bindings issue?
    [tableView changeFont:nil];
    
    [tableView sizeToFit];
    
    [indexProgressBar setMaxValue:100.0];
    [indexProgressBar setMinValue:0.0];
    [indexProgressBar setDoubleValue:[searchIndex progressValue]];
}    

- (BOOL)shouldShowControlView
{
    return [searchIndex status] < BDSKSearchIndexStatusRunning;
}

#pragma mark -
#pragma mark Searching

- (void)searchForString:(NSString *)searchString
{
    // searchString should not be empty
        
    // empty array; this takes care of updating the table for us
    [self setResults:@[]];
    // set before starting the search, or we can end up updating with it == YES
    canceledSearch = NO;
    
    // may be hidden if we called restoreDocumentState while indexing
    if ([self shouldShowControlView] && [indexProgressBar isHiddenOrHasHiddenAncestor]) {
        // setHidden:NO doesn't seem to apply to subviews
        [indexProgressBar setHidden:NO];
    }
    
    [search searchForString:searchString];
}

#pragma mark -
#pragma mark Accessors

- (void)updateFilteredResults
{
    if (filterURLs == nil) {
        [self setFilteredResults:results];
    } else {
        NSMutableArray *newFilteredResults = [NSMutableArray arrayWithCapacity:[results count]];
        for (BDSKFileSearchResult *result in results)
            if ([filterURLs containsObject:[result identifierURL]])
                [newFilteredResults addObject:result];
        [self setFilteredResults:newFilteredResults];
    }
    [[self delegate] fileContentSearchDidUpdate:self];
}

- (void)setResults:(NSArray *)newResults
{
    if(newResults != results){
        results = [newResults copy];
        [self updateFilteredResults];
    }
}

- (void)setFilteredResults:(NSArray *)newFilteredResults
{
    if(newFilteredResults != filteredResults){
        filteredResults = [newFilteredResults copy];
    }
}

- (void)filterUsingURLs:(NSArray *)newFilterURLs;
{
    filterURLs = newFilterURLs == nil ? nil : [[NSSet alloc] initWithArray:newFilterURLs];
    [self updateFilteredResults];
}

- (NSData *)sortDescriptorData
{
    return [NSKeyedArchiver archivedDataWithRootObject:[resultsArrayController sortDescriptors] requiringSecureCoding:YES error:NULL];
}

- (void)setSortDescriptorData:(NSData *)data
{
    NSMutableArray *sortDescriptors = [NSMutableArray array];
    NSArray *array = [NSKeyedUnarchiver unarchivedObjectOfClasses:[NSSet setWithObjects:[NSArray class], [NSSortDescriptor class], nil] fromData:data error:NULL];
    if (array == nil) {
#pragma clang diagnostic push
#pragma clang diagnostic ignored "-Wdeprecated-declarations"
        @try { array = [NSUnarchiver unarchiveObjectWithData:data]; }
#pragma clang diagnostic pop
        @catch (id e) {}
    }
    [sortDescriptors addObjectsFromArray:array];
    NSUInteger i = [sortDescriptors count];
    // see https://sourceforge.net/tracker/index.php?func=detail&aid=1837498&group_id=61487&atid=497423
    // We changed BDSKFileSearchResult and started saving sort descriptors in EA at about the same time, so apparently a user ended up with a sort key of @"dictionary.string" in EA; this caused a bunch of ignored exceptions, and content search failed.  Another possibility (remote) is that the EA were corrupted somehow.  Anyway, check for the correct keys to avoid this in future.
    NSSet *keys = [NSSet setWithObjects:@"string", @"score", nil];
    while (i--) {
        NSSortDescriptor *sort = [sortDescriptors objectAtIndex:i];
        if ([keys containsObject:[sort key]] == NO)
            [sortDescriptors removeObjectAtIndex:i];
        else
            [sort allowEvaluation];
    }
    [resultsArrayController setSortDescriptors:sortDescriptors];
}

- (NSArray *)selectedIdentifierURLs
{
    return [[resultsArrayController selectedObjects] valueForKeyPath:@"@distinctUnionOfObjects.identifierURL"];
}

- (NSArray *)selectedURLs {
    return [[resultsArrayController selectedObjects] valueForKeyPath:@"@distinctUnionOfObjects.URL"];
}

- (NSArray *)selectedResults {
    return [resultsArrayController selectedObjects];
}

- (NSArray *)clickedOrSelectedIdentifierURLs
{
    return [[self clickedOrSelectedResults] valueForKeyPath:@"@distinctUnionOfObjects.identifierURL"];
}

- (NSArray *)clickedOrSelectedURLs {
    return [[self clickedOrSelectedResults] valueForKeyPath:@"@distinctUnionOfObjects.URL"];
}

- (NSArray *)clickedOrSelectedResults {
    return [[resultsArrayController arrangedObjects] objectsAtIndexes:[tableView clickedOrSelectedRowIndexes]];
}

- (NSArray *)identifierURLsAtIndexes:(NSIndexSet *)indexes
{
    return [[[resultsArrayController arrangedObjects] objectsAtIndexes:indexes] valueForKeyPath:@"@distinctUnionOfObjects.identifierURL"];
}

- (NSArray *)URLsAtIndexes:(NSIndexSet *)indexes {
    return [[[resultsArrayController arrangedObjects] objectsAtIndexes:indexes] valueForKeyPath:@"@distinctUnionOfObjects.URL"];
}

- (NSArray *)resultsAtIndexes:(NSIndexSet *)indexes {
    return [[resultsArrayController arrangedObjects] objectsAtIndexes:indexes];
}

#pragma mark -
#pragma mark SearchKit methods

- (void)search:(BDSKFileSearch *)aSearch didUpdateWithResults:(NSArray *)anArray;
{
    if ([search isEqual:aSearch]) {
        
        // don't reset the array
        if (NO == canceledSearch)
            [self setResults:anArray];
        [indexProgressBar setDoubleValue:[searchIndex progressValue]];
    }
}

- (void)search:(BDSKFileSearch *)aSearch didUpdateStatus:(BDSKSearchIndexStatus)status;
{
    if ([search isEqual:aSearch]) {
        switch (status) {
            case BDSKSearchIndexStatusStarting:
                [statusField setStringValue:[NSLocalizedString(@"Starting Index", @"status message") stringByAppendingEllipsis]];
                break;
            case BDSKSearchIndexStatusVerifying:
                [statusField setStringValue:[NSLocalizedString(@"Verifying Index", @"status message") stringByAppendingEllipsis]];
                break;
            case BDSKSearchIndexStatusIndexing:
                [statusField setStringValue:[NSLocalizedString(@"Indexing Files", @"status message") stringByAppendingEllipsis]];
                break;
            case BDSKSearchIndexStatusRunning:
                [statusField setStringValue:@""];
                break;
            default:
                break;
        }
        BOOL shouldShowControlView = status < BDSKSearchIndexStatusRunning;
        if (shouldShowControlView == [indexProgressBar isHiddenOrHasHiddenAncestor])
            [indexProgressBar setHidden:shouldShowControlView == NO];
        [[self delegate] fileContentSearch:self didUpdateStatus:shouldShowControlView];
    }
}

- (NSString *)search:(BDSKFileSearch *)aSearch titleForIdentifierURL:(NSURL *)identifierURL;
{
    return [[self delegate] fileContentSearch:self titleForIdentifierURL:identifierURL];
}

#pragma mark -
#pragma mark Document interaction

- (void)saveSortDescriptors
{
    [[NSUserDefaults standardUserDefaults] setObject:[self sortDescriptorData] forKey:BDSKFileContentSearchSortDescriptorKey];
}

// called before removing from the UI
- (void)finish
{
    [self saveSortDescriptors];
    
    // cancel the search
    [search cancel];
    // this will cancel updates to the tableview
    canceledSearch = YES;
    
    // hide this so it doesn't flash during the transition
    [indexProgressBar setHidden:YES];
}

- (void)resetWithPublications:(NSArray *)pubs
{
    [searchIndex resetWithPublications:pubs];
    [indexProgressBar setDoubleValue:[searchIndex progressValue]];
}

- (void)terminateForDocumentURL:(NSURL *)fileURL
{
    [self saveSortDescriptors];
    
    // cancel the search
    [search cancel];
    // this will cancel updates to the tableview
    canceledSearch = YES;
    
    // the index may continue sending the search object update messages, so make sure it doesn't try to pass them on
    [search setDelegate:nil];
    
    // extra safety here; make sure the index stops messaging the search object now
    [searchIndex setDelegate:nil];
    
    // stops the search index runloop, let the index know the document's location so it can cache the index to disk
    [searchIndex cancelForDocumentURL:fileURL];
    searchIndex = nil;
    
    [tableView setFontNamePreferenceKey:nil];
    [tableView setFontSizePreferenceKey:nil];
}

@end

// The array controller is set to preserve selection, but it seems to work based on pointer equality or else isn't implemented for setContent:.  Consequently, each time setContent: is called (via setResults:), the selection changes randomly.  Here we explicitly preserve selection based on isEqual:, which is implemented correctly for the BDSKSearchResults.  This is generally pretty fast, since the number of selected objects is typically small.

@implementation BDSKSelectionPreservingArrayController

- (void)setContent:(id)object
{
    NSArray *previouslySelectedObjects = [[NSArray alloc] initWithArray:[self selectedObjects] copyItems:NO];
    [super setContent:object];
    
    NSUInteger cnt = [previouslySelectedObjects count];
    NSArray *arrangedObjects = [self arrangedObjects];
    NSMutableIndexSet *indexesToSelect = [NSMutableIndexSet indexSet];
    while (cnt--) {
        id oldObject = [previouslySelectedObjects objectAtIndex:cnt];
        NSUInteger i = [arrangedObjects indexOfObject:oldObject];
        if (NSNotFound != i)
            [indexesToSelect addIndex:i];
    }
    if ([indexesToSelect count])
        [self setSelectionIndexes:indexesToSelect];
}

@end


