//
//  BDSKBookmarkController.h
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

#import <Cocoa/Cocoa.h>
#import <WebKit/WebKit.h>

NS_ASSUME_NONNULL_BEGIN

@class BDSKBookmark, BDSKOutlineView;

@interface BDSKBookmarkController : NSWindowController <NSOutlineViewDelegate, NSOutlineViewDataSource, NSToolbarDelegate, NSTouchBarDelegate, NSMenuDelegate> {
    BDSKOutlineView *outlineView;
    NSSegmentedControl *addBookmarkButton;
    NSSegmentedControl *addFolderButton;
    NSSegmentedControl *addSeparatorButton;
    NSSegmentedControl *deleteButton;
    NSButton *addBookmarkTouchBarButton;
    NSButton *addFolderTouchBarButton;
    NSButton *addSeparatorTouchBarButton;
    NSButton *deleteTouchBarButton;
    BDSKBookmark *bookmarkRoot;
    NSUndoManager *undoManager;
    NSArray<BDSKBookmark *> *draggedBookmarks;
    NSMutableDictionary<NSString *, NSToolbarItem *> *toolbarItems;
    BOOL needsBeginUpdates;
}

- (instancetype)init NS_DESIGNATED_INITIALIZER;

@property (class, nonatomic, readonly) BDSKBookmarkController *sharedBookmarkController;

@property (nonatomic, nullable, strong) IBOutlet BDSKOutlineView *outlineView;
@property (nonatomic, nullable, strong) IBOutlet NSSegmentedControl *addBookmarkButton;
@property (nonatomic, nullable, strong) IBOutlet NSSegmentedControl *addFolderButton;
@property (nonatomic, nullable, strong) IBOutlet NSSegmentedControl *addSeparatorButton;
@property (nonatomic, nullable, strong) IBOutlet NSSegmentedControl *deleteButton;

@property (nonatomic, readonly) BDSKBookmark *bookmarkRoot;

- (void)insertBookmark:(BDSKBookmark *)bookmark atIndex:(NSUInteger)anIndex ofBookmark:(BDSKBookmark *)parent animate:(BOOL)animate;
- (void)removeBookmarkAtIndex:(NSUInteger)anIndex ofBookmark:(BDSKBookmark *)parent animate:(BOOL)animate;

- (void)addBookmarkWithURL:(NSURL *)aURL proposedName:(NSString *)name modalForWindow:(NSWindow *)window;

- (IBAction)insertBookmark:(nullable id)sender;
- (IBAction)insertBookmarkFolder:(nullable id)sender;
- (IBAction)insertBookmarkSeparator:(nullable id)sender;
- (IBAction)deleteBookmark:(nullable id)sender;

@property (nonatomic, readonly) NSUndoManager *undoManager;

@end

NS_ASSUME_NONNULL_END
