//
//  BDSKTextImportController.h
//  BibDesk
//
//  Created by Michael McCracken on 4/13/05.
/*
 This software is Copyright (c) 2001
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

#import <Cocoa/Cocoa.h>
#import "BDSKOwnerProtocol.h"
#import "BDSKTextImportItemTableView.h"

NS_ASSUME_NONNULL_BEGIN

@class BibDocument, BibItem, BDSKEdgeView, BDSKWKWebView;
@class BDSKCiteKeyFormatter, BDSKComplexStringFormatter, BDSKCitationFormatter;
@class BDSKDownload;

@interface BDSKTextImportController : NSWindowController <BDSKOwner, BDSKTextImportItemTableViewDelegate, NSTableViewDataSource, NSTextViewDelegate, NSSplitViewDelegate, NSTouchBarDelegate> {
    NSTextView *sourceTextView;
    BDSKTextImportItemTableView *itemTableView;
    NSTextField *citeKeyField;
    NSTextField *statusLine;
    NSTextField *linkedFileField1;
    NSImageView *linkedFileImageView1;
    NSTextField *linkedFileField2;
    NSImageView *linkedFileImageView2;
    NSButton *addButton;
    NSButton *addAndCloseButton;
    NSButton *closeButton;
    NSButton *clearButton;
    NSPopUpButton *itemTypeButton;
    NSPopUpButton *actionMenuButton;
    NSSplitView *splitView;
    NSView *sourceView;
    BDSKEdgeView *webViewBox;
    NSView *webViewView;
    NSProgressIndicator *progressIndicator;
    NSButton *backButton;
    NSButton *forwardButton;
    NSButton *stopOrReloadButton;
    NSButton *citeKeyWarningButton;
    
	__weak id <BDSKOwner> owner;
    BDSKPublicationsArray *publications;
	NSMutableArray<BibItem *> *itemsAdded;
    NSMutableArray<NSString *> *fields;
	NSString *webSelection;
    
    NSUndoManager *undoManager;
    
	BDSKComplexStringFormatter *tableCellFormatter;
	BDSKCiteKeyFormatter *crossrefFormatter;
	BDSKCiteKeyFormatter *citeKeyFormatter;
	BDSKCitationFormatter *citationFormatter;
	NSTextView *tableFieldEditor;
	
	BOOL showingWebView;
	BOOL isLoading;
	BOOL isDownloading;
	
    BDSKWKWebView *webView;
    NSInteger customMenuAction;
    
    BDSKDownload *download;
	NSString *downloadFileName;
    NSInteger receivedContentLength;
    NSInteger expectedContentLength;
	
    BOOL temporaryTypeSelectMode;
    NSResponder *savedFirstResponder;
}

- (instancetype)initForOwner:(id <BDSKOwner>)anOwner NS_DESIGNATED_INITIALIZER;

- (instancetype)initWithWindow:(nullable NSWindow *)window NS_UNAVAILABLE;
- (nullable instancetype)initWithCoder:(NSCoder *)coder NS_UNAVAILABLE;

@property (nonatomic, nullable, strong) IBOutlet NSTextView* sourceTextView;
@property (nonatomic, nullable, strong) IBOutlet BDSKTextImportItemTableView* itemTableView;
@property (nonatomic, nullable, strong) IBOutlet NSTextField *citeKeyField;
@property (nonatomic, nullable, strong) IBOutlet NSTextField *statusLine;
@property (nonatomic, nullable, strong) IBOutlet NSTextField *linkedFileField1;
@property (nonatomic, nullable, strong) IBOutlet NSImageView *linkedFileImageView1;
@property (nonatomic, nullable, strong) IBOutlet NSTextField *linkedFileField2;
@property (nonatomic, nullable, strong) IBOutlet NSImageView *linkedFileImageView2;
@property (nonatomic, nullable, strong) IBOutlet NSButton *addButton;
@property (nonatomic, nullable, strong) IBOutlet NSButton *addAndCloseButton;
@property (nonatomic, nullable, strong) IBOutlet NSButton *closeButton;
@property (nonatomic, nullable, strong) IBOutlet NSButton *clearButton;
@property (nonatomic, nullable, strong) IBOutlet NSPopUpButton *itemTypeButton;
@property (nonatomic, nullable, strong) IBOutlet NSPopUpButton *actionMenuButton;
@property (nonatomic, nullable, strong) IBOutlet NSSplitView *splitView;
@property (nonatomic, nullable, strong) IBOutlet NSView *sourceView;
@property (nonatomic, nullable, strong) IBOutlet BDSKEdgeView *webViewBox;
@property (nonatomic, nullable, strong) IBOutlet NSView *webViewView;
@property (nonatomic, nullable, strong) IBOutlet NSProgressIndicator *progressIndicator;
@property (nonatomic, nullable, strong) IBOutlet NSButton *backButton;
@property (nonatomic, nullable, strong) IBOutlet NSButton *forwardButton;
@property (nonatomic, nullable, strong) IBOutlet NSButton *stopOrReloadButton;
@property (nonatomic, nullable, strong) IBOutlet NSButton *citeKeyWarningButton;

@property (nonatomic, nullable, readonly) BDSKWKWebView *webView;

@property (nonatomic, readonly) BibItem *publication;
@property (nonatomic, readonly) NSArray<BibItem *> *addedPublications;

- (void)beginSheetForURL:(nullable NSURL *)aURL modalForWindow:(NSWindow *)aWindow completionHandler:(void (^ _Nullable )(NSModalResponse result))handler;

- (IBAction)addItemAction:(nullable id)sender;
- (IBAction)closeAction:(nullable id)sender;
- (IBAction)addItemAndCloseAction:(nullable id)sender;
- (IBAction)clearAction:(nullable id)sender;
- (IBAction)showHelpAction:(nullable id)sender;
- (IBAction)addTextToCurrentFieldAction:(nullable id)sender;
- (IBAction)changeTypeOfBibAction:(nullable id)sender;
- (IBAction)importFromPasteboardAction:(nullable id)sender;
- (IBAction)importFromFileAction:(nullable id)sender;
- (IBAction)importFromWebAction:(nullable id)sender;
- (IBAction)openBookmark:(nullable id)sender;
- (IBAction)stopOrReloadAction:(nullable id)sender;
- (IBAction)addField:(nullable id)sender;
- (IBAction)changeCiteKey:(nullable id)sender;
- (IBAction)changeValue:(nullable id)sender;
- (IBAction)editSelectedFieldAsRawBibTeX:(nullable id)sender;
- (IBAction)generateCiteKey:(nullable id)sender;
- (IBAction)showCiteKeyWarning:(nullable id)sender;

- (void)addBookmark:(nullable id)sender;
- (void)copyLocationAsRemoteUrl:(nullable id)sender;

@end

NS_ASSUME_NONNULL_END
