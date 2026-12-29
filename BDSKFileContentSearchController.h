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


#import <Cocoa/Cocoa.h>
#import "BDSKFileSearch.h"

NS_ASSUME_NONNULL_BEGIN

@class BDSKFileContentSearchController;

@protocol BDSKFileContentSearchControllerDelegate

- (NSString *)fileContentSearch:(BDSKFileContentSearchController *)fileContentSearch titleForIdentifierURL:(NSURL *)identifierURL;
- (void)fileContentSearchDidUpdate:(BDSKFileContentSearchController *)fileContentSearch;
- (void)fileContentSearch:(BDSKFileContentSearchController *)fileContentSearch didUpdateStatus:(BOOL)shouldShowControlView;

@end

@class BDSKFileSearchIndex, BDSKTableView, BDSKEdgeView, BibDicument, BibItem, BDSKFileSearchResult;

@protocol BDSKOwner;

@interface BDSKSelectionPreservingArrayController : NSArrayController
@end

@interface BDSKFileContentSearchController : NSViewController <BDSKSearchDelegate, NSTableViewDelegate, NSSearchFieldDelegate>
{
    NSArray<BDSKFileSearchResult *> *results;
    NSArray<BDSKFileSearchResult *> *filteredResults;
    NSSet<NSURL *> *filterURLs;
    BDSKFileSearch *search;
    BDSKFileSearchIndex *searchIndex;
    
    __weak id <BDSKFileContentSearchControllerDelegate> delegate;
    
    BDSKSelectionPreservingArrayController *resultsArrayController;
    BDSKTableView *tableView;
    
    BDSKEdgeView *controlView;
    NSProgressIndicator *indexProgressBar;
    NSTextField *statusField;
    BOOL canceledSearch;
}

// Use this method to instantiate a search controller for use within a document window
- (instancetype)initForOwner:(nullable id<BDSKOwner>)owner NS_DESIGNATED_INITIALIZER;

- (instancetype)initWithNibName:(nullable NSString *)nibNameOrNil bundle:(nullable NSBundle *)nibBundleOrNil NS_UNAVAILABLE;
- (nullable instancetype)initWithCoder:(NSCoder *)coder NS_UNAVAILABLE;

@property (nonatomic, nullable, strong) IBOutlet BDSKSelectionPreservingArrayController *resultsArrayController;
@property (nonatomic, nullable, strong) IBOutlet BDSKTableView *tableView;
@property (nonatomic, nullable, strong) IBOutlet BDSKEdgeView *controlView;
@property (nonatomic, nullable, strong) IBOutlet NSProgressIndicator *indexProgressBar;
@property (nonatomic, nullable, strong) IBOutlet NSTextField *statusField;


@property (nonatomic, nullable, weak) id<BDSKFileContentSearchControllerDelegate> delegate;

// Use this to connect a search field and initiate a search
@property (nonatomic, nullable, strong) NSSearchField *searchField;
@property (nonatomic, nullable, copy) NSArray<NSString *> *savedRecentSearches;
@property (nonatomic, readonly) BOOL shouldShowControlView;

@property (nonatomic, nullable, readonly) NSArray<NSURL *> *selectedIdentifierURLs;
@property (nonatomic, nullable, readonly) NSArray<NSURL *> *selectedURLs;
@property (nonatomic, nullable, readonly) NSArray<BDSKFileSearchResult *> *selectedResults;

@property (nonatomic, nullable, readonly) NSArray<NSURL *> *clickedOrSelectedIdentifierURLs;
@property (nonatomic, nullable, readonly) NSArray<NSURL *> *clickedOrSelectedURLs;
@property (nonatomic, nullable, readonly) NSArray<BDSKFileSearchResult *> *clickedOrSelectedResults;

- (NSArray<NSURL *> *)identifierURLsAtIndexes:(NSIndexSet *)indexes;
- (NSArray<NSURL *> *)URLsAtIndexes:(NSIndexSet *)indexes;
- (NSArray<BDSKFileSearchResult *> *)resultsAtIndexes:(NSIndexSet *)indexes;

@property (nonatomic, nullable, copy) NSArray<BDSKFileSearchResult *> *results;
@property (nonatomic, nullable, copy) NSArray<BDSKFileSearchResult *> *filteredResults;

- (void)filterUsingURLs:(nullable NSArray<NSURL *> *)newFilterURLs;

@property (nonatomic, nullable, copy) NSData *sortDescriptorData;

- (void)finish;
- (void)resetWithPublications:(nullable NSArray<BibItem *> *)pubs;
- (void)terminateForDocumentURL:(nullable NSURL *)fileURL;

- (void)searchForString:(nullable NSString *)searchString;

@end

NS_ASSUME_NONNULL_END
