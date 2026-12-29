//
//  BDSKErrorEditor.h
//  Bibdesk
//
//  Created by Christiaan Hofman on 8/21/06.
/*
 This software is Copyright (c) 2006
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

NS_ASSUME_NONNULL_BEGIN

@class BDSKErrorManager, BibDocument, BDSKErrorObject;

@interface BDSKErrorEditor : NSWindowController <NSTextStorageDelegate, NSTouchBarDelegate> {
    NSTextView *textView;
    NSButton *syntaxHighlightCheckbox;
    NSButton *reopenButton;
    NSButton *saveButton;
    NSButton *reloadButton;
    NSTextField *lineNumberField;
    __weak BDSKErrorManager *manager;
    NSArray<BDSKErrorObject *> *errors;
    NSURL *fileURL;
    NSString *displayName;
    NSData *data;
    NSInteger changeCount;
    NSUInteger invalidSyntaxHighlightMark;
    BOOL enableSyntaxHighlighting;
    BOOL pasteDrag;
}

// designated initializer
- (instancetype)initWithFileURL:(nullable NSURL *)aFileURL pasteDragData:(nullable NSData *)aData NS_DESIGNATED_INITIALIZER;
// for editing document source file, load and name errors
- (instancetype)initWithFileURL:(NSURL *)aFileURL;
// for editing Paste/Drag data
- (instancetype)initWithPasteDragData:(NSData *)aData;

- (instancetype)initWithWindow:(nullable NSWindow *)window NS_UNAVAILABLE;
- (nullable instancetype)initWithCoder:(NSCoder *)coder NS_UNAVAILABLE;

@property (nonatomic, nullable, strong) IBOutlet NSTextView *textView;
@property (nonatomic, nullable, strong) IBOutlet NSButton *syntaxHighlightCheckbox;
@property (nonatomic, nullable, strong) IBOutlet NSButton *reopenButton;
@property (nonatomic, nullable, strong) IBOutlet NSButton *saveButton;
@property (nonatomic, nullable, strong) IBOutlet NSButton *reloadButton;
@property (nonatomic, nullable, strong) IBOutlet NSTextField *lineNumberField;


@property (nonatomic, nullable, weak) BDSKErrorManager *manager;

@property (nonatomic, nullable, copy) NSArray<BDSKErrorObject *> *errors;

@property (nonatomic, nullable, strong) NSURL *fileURL;
@property (nonatomic, readonly) NSString *displayName;
@property (nonatomic, nullable, readonly) NSData *pasteDragData;
@property (nonatomic, readonly, getter=isPasteDrag) BOOL pasteDrag;
@property (nonatomic) BOOL enableSyntaxHighlighting;

- (void)updateDisplayName;

- (void)updateErrorMarkers;

- (IBAction)loadFile:(nullable id)sender;
- (IBAction)reopenDocument:(nullable id)sender;
- (IBAction)saveAndReopenDocument:(nullable id)sender;
- (IBAction)changeLineNumber:(nullable id)sender;

- (void)gotoLine:(NSInteger)lineNumber;

- (void)handleSelectionDidChangeNotification:(NSNotification *)notification;
- (void)handleUndoManagerChangeUndoneNotification:(NSNotification *)notification;
- (void)handleUndoManagerChangeRedoneNotification:(NSNotification *)notification;
- (void)handleUndoManagerClosedUndoGroupNotification:(NSNotification *)notification;

@end

NS_ASSUME_NONNULL_END
