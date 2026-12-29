//
//  BDSKOrphanedFilesFinder.h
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

#import <Cocoa/Cocoa.h>
#import <Quartz/Quartz.h>
#import "BDSKTableView.h"
#import <stdatomic.h>

NS_ASSUME_NONNULL_BEGIN

@class BDSKTableView;

@interface BDSKOrphanedFilesFinder : NSWindowController <NSTableViewDelegate, NSTableViewDataSource, QLPreviewPanelDataSource, QLPreviewPanelDelegate> {
    BDSKTableView *tableView;
    NSButton *refreshButton;
    NSArrayController *arrayController;
    NSProgressIndicator *progressIndicator;
    NSTextField *statusField;
    NSMenu *contextMenu;
    NSButton *matchButton;
    NSMutableArray<NSURL *> *orphanedFiles;
    NSString *searchString;
    BOOL showsMatches;
    BOOL wasLaunched;
    NSArray<NSURL *> *draggedFiles;
    NSMutableArray<NSURL *> *foundFiles;
    dispatch_queue_t queue;
    _Atomic(BOOL) keepEnumerating;
    _Atomic(BOOL) allFilesEnumerated;
}

@property (class, nonatomic, readonly) BDSKOrphanedFilesFinder *sharedFinder;

@property (nonatomic, nullable, strong) IBOutlet BDSKTableView *tableView;
@property (nonatomic, nullable, strong) IBOutlet NSButton *refreshButton;
@property (nonatomic, nullable, strong) IBOutlet NSArrayController *arrayController;
@property (nonatomic, nullable, strong) IBOutlet NSProgressIndicator *progressIndicator;
@property (nonatomic, nullable, strong) IBOutlet NSTextField *statusField;
@property (nonatomic, nullable, strong) IBOutlet NSMenu *contextMenu;
@property (nonatomic, nullable, strong) IBOutlet NSButton *matchButton;

// shows the panel and refreshes
- (IBAction)showOrphanedFiles:(nullable id)sender;
- (IBAction)refreshOrphanedFiles:(nullable id)sender;
- (IBAction)stopRefreshing:(nullable id)sender;

- (IBAction)matchFilesWithPubs:(nullable id)sender;

- (IBAction)showFile:(nullable id)sender;
- (IBAction)moveToTrash:(nullable id)sender;
- (IBAction)search:(nullable id)sender;
- (IBAction)showMatches:(nullable id)sender;

- (NSArray<NSURL *> *)orphanedFiles;
- (NSUInteger)countOfOrphanedFiles;
- (NSURL *)objectInOrphanedFilesAtIndex:(NSUInteger)theIndex;
- (void)insertObject:(NSURL *)obj inOrphanedFilesAtIndex:(NSUInteger)theIndex;
- (void)removeObjectFromOrphanedFilesAtIndex:(NSUInteger)theIndex;

@property (nonatomic, nullable, strong) NSString *searchString;

@property (nonatomic, readonly) BOOL wasLaunched;

@end

NS_ASSUME_NONNULL_END
