//
//  BDSKPersonController.h
//  BibDesk
//
//  Created by Michael McCracken on Thu Mar 18 2004.
/*
 This software is Copyright (c) 2004
 Michael O. McCracken. All rights reserved.

 Redistribution and use in source and binary forms, with or without
 modification, are permitted provided that the following conditions
 are met:

 - Redistributions of source code must retain the above copyright
   notice, this list of conditions and the following disclaimer.

 - Redistributions in binary form must reproduce the above copyright
    notice, this list of conditions and the following disclaimer in
    the documentation and/or other materials provided with the
    distribution.

 - Neither the name of Michael O. McCracken nor the names of any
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

#import <AppKit/AppKit.h>
#import "BDSKDragImageView.h"

NS_ASSUME_NONNULL_BEGIN

@protocol BDSKOwner;
@class BibDocument, BibAuthor, BDSKTableView;

@interface BDSKPersonController : NSWindowController <NSTableViewDelegate, NSSplitViewDelegate, BDSKDragImageViewDelegate, NSPasteboardItemDataProvider, NSFilePromiseProviderDelegate> {
    BibAuthor *person;
    __weak id<BDSKOwner> owner;
    NSMutableArray<NSDictionary<NSString *, id> *> *publicationItems;
    NSSet<NSString *> *names;
    NSSet<NSString *> *fields;
    NSTextField *nameTextField;
    BDSKDragImageView *imageView;
    BDSKTableView *publicationTableView;
    NSTableView *nameTableView;
    NSTableView *fieldTableView;
    NSSplitView *splitView;
    NSSplitView *fieldNameSplitView;
    NSArrayController *publicationArrayController;
    NSArrayController *fieldArrayController;
    NSArrayController *nameArrayController;
    NSButton *editButton;
    NSWindow *editSheet;
    NSTextField *editField;
    NSTextField *editMessageField;
    BOOL isEditable;
}

#pragma mark initialization
- (instancetype)initWithPerson:(BibAuthor *)aPerson NS_DESIGNATED_INITIALIZER;

- (instancetype)initWithWindow:(nullable NSWindow *)window NS_UNAVAILABLE;
- (nullable instancetype)initWithCoder:(NSCoder *)coder NS_UNAVAILABLE;

#pragma mark accessors
@property (nonatomic, nullable, strong) IBOutlet NSTextField *nameTextField;
@property (nonatomic, nullable, strong) IBOutlet BDSKDragImageView *imageView;
@property (nonatomic, nullable, strong) IBOutlet BDSKTableView *publicationTableView;
@property (nonatomic, nullable, strong) IBOutlet NSTableView *nameTableView;
@property (nonatomic, nullable, strong) IBOutlet NSTableView *fieldTableView;
@property (nonatomic, nullable, strong) IBOutlet NSSplitView *splitView;
@property (nonatomic, nullable, strong) IBOutlet NSSplitView *fieldNameSplitView;
@property (nonatomic, nullable, strong) IBOutlet NSArrayController *publicationArrayController;
@property (nonatomic, nullable, strong) IBOutlet NSArrayController *fieldArrayController;
@property (nonatomic, nullable, strong) IBOutlet NSArrayController *nameArrayController;
@property (nonatomic, nullable, strong) IBOutlet NSButton *editButton;
@property (nonatomic, nullable, strong) IBOutlet NSWindow *editSheet;
@property (nonatomic, nullable, strong) IBOutlet NSTextField *editField;
@property (nonatomic, nullable, strong) IBOutlet NSTextField *editMessageField;

@property (nonatomic, strong) BibAuthor *person;
@property (nonatomic, nullable, copy) NSArray<NSDictionary<NSString *, id> *> *publicationItems;
@property (nonatomic, nullable, copy) NSSet<NSString *> *names;
@property (nonatomic, copy) NSSet<NSString *> *fields;
@property (nonatomic, readonly) NSImage *image;
@property (nonatomic, nullable, readonly) id<BDSKOwner> personOwner;

#pragma mark actions
- (IBAction)edit:(nullable id)sender;
- (IBAction)dismissEditSheet:(nullable id)sender;
- (void)updateUI;
- (void)updatePublicationItems;
- (void)updateFilter;
- (void)handleBibItemAddDel:(NSNotification *)note;
- (void)handleBibItemChanged:(nullable NSNotification *)note;
- (void)handleGroupWillBeRemoved:(NSNotification *)note;
- (void)customFieldsDidChange:(NSNotification *)note;
- (void)openSelectedPub:(id)sender;
- (void)changeNameToString:(NSString *)newNameString;

@property (nonatomic, nullable, readonly) NSUndoManager *undoManager;

@end

NS_ASSUME_NONNULL_END
