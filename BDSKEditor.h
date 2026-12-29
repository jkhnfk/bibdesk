//  BDSKEditor.h

//  Created by Michael McCracken on Mon Dec 24 2001.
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

/*! @header BDSKEditor.h
    @discussion The class for editing BibItems. Handles the UI for the fields and notes.
*/ 

#import <Cocoa/Cocoa.h>
#import "BDSKStatusBar.h"
#import "BDSKCitationFormatter.h"
#import <FileView/FileView.h>
#import <Quartz/Quartz.h>

NS_ASSUME_NONNULL_BEGIN

@class BDSKStatusBar, BDSKZoomablePDFView, BDSKEditorTableView, BDSKEditorTextView;
@class BDSKCiteKeyFormatter, BDSKComplexStringFormatter;
@class BibItem, BibAuthor;

@interface BDSKEditor : NSWindowController <NSWindowDelegate, NSTableViewDelegate, NSTableViewDataSource, NSControlTextEditingDelegate, BDSKStatusBarDelegate, BDSKCitationFormatterDelegate, FVFileViewDelegate, FVFileViewDataSource, QLPreviewPanelDelegate, QLPreviewPanelDataSource, NSTouchBarDelegate> {
    NSSplitViewController *splitViewController;
    NSSplitViewController *sidebarSplitViewController;
    
    NSViewController *mainViewController;
    NSViewController *fileViewController;
    NSViewController *authorViewController;

    NSPopUpButton *bibTypeButton;
    BDSKEditorTableView *tableView;
    NSCollectionView *collectionView;
    NSTabView *tabView;
    BDSKEditorTextView *notesView;
    BDSKEditorTextView *abstractView;
    BDSKEditorTextView *rssDescriptionView;
	
    NSLayoutConstraint *heightConstraint;
    
    // one of the three previous textviews:
    NSTextView *currentEditedView;
    NSUndoManager *textViewUndoManager;
    
    // for the splitview double-click handling
	CGFloat lastFileViewWidth;
    CGFloat lastAuthorsHeight;
    
    NSTextField *citeKeyField;
    NSTextField *citeKeyTitle;
    NSPopUpButton *actionButton;
    NSButton *addFieldButton;
    NSMenu *contextMenu;
    
    NSLayoutConstraint *citeKeyConstraint;
    
    // ----------------------------------------------------------------------------------------
    BibItem *publication;
    
    NSMutableArray<NSString *> *fields;
    
    NSMutableSet<NSString *> *addedFields;
    
    NSIndexSet *customFieldRows;
    
// ----------------------------------------------------------------------------------------
// status bar stuff
// ----------------------------------------------------------------------------------------
    BDSKStatusBar *statusBar;
	
// cite-key checking stuff:
    NSButton *citeKeyWarningButton;
	
// form cell formatter
    BDSKComplexStringFormatter *tableCellFormatter;
    BDSKCiteKeyFormatter *crossrefFormatter;
	BDSKCitationFormatter *citationFormatter;
    
// Author tableView
    NSTableView *authorTableView;
    
	NSTextView *dragFieldEditor;
    
    FVFileView *fileView;
    
    NSButton *disableAutoFileButton;
    
    struct _editorFlags {
        unsigned int ignoreFieldChange:1;
        unsigned int isEditable:1;
        unsigned int isEditing:1;
        unsigned int isAnimating:1;
        unsigned int controllingQLPreviewPanel:1;
        unsigned int allowFragileCharacters:1;
        unsigned int rejectFragileCharacters:1;
    } editorFlags;
}

- (instancetype)initWithPublication:(BibItem *)aBib NS_DESIGNATED_INITIALIZER;

- (instancetype)initWithWindow:(nullable NSWindow *)window NS_UNAVAILABLE;
- (nullable instancetype)initWithCoder:(NSCoder *)coder NS_UNAVAILABLE;

@property (nonatomic, nullable, strong) IBOutlet NSViewController *mainViewController;
@property (nonatomic, nullable, strong) IBOutlet NSViewController *fileViewController;
@property (nonatomic, nullable, strong) IBOutlet NSViewController *authorViewController;
@property (nonatomic, nullable, strong) IBOutlet NSPopUpButton *bibTypeButton;
@property (nonatomic, nullable, strong) IBOutlet BDSKEditorTableView *tableView;
@property (nonatomic, nullable, strong) IBOutlet NSCollectionView *collectionView;
@property (nonatomic, nullable, strong) IBOutlet NSTabView *tabView;
@property (nonatomic, nullable, strong) IBOutlet BDSKEditorTextView *notesView;
@property (nonatomic, nullable, strong) IBOutlet BDSKEditorTextView *abstractView;
@property (nonatomic, nullable, strong) IBOutlet BDSKEditorTextView *rssDescriptionView;
@property (nonatomic, nullable, strong) IBOutlet NSTextField *citeKeyField;
@property (nonatomic, nullable, strong) IBOutlet NSTextField *citeKeyTitle;
@property (nonatomic, nullable, strong) IBOutlet NSPopUpButton *actionButton;
@property (nonatomic, nullable, strong) IBOutlet NSButton *addFieldButton;
@property (nonatomic, nullable, strong) IBOutlet NSMenu *contextMenu;
@property (nonatomic, nullable, strong) IBOutlet BDSKStatusBar *statusBar;
@property (nonatomic, nullable, strong) IBOutlet NSButton *citeKeyWarningButton;
@property (nonatomic, nullable, strong) IBOutlet NSTableView *authorTableView;
@property (nonatomic, nullable, strong) IBOutlet FVFileView *fileView;
@property (nonatomic, nullable, strong) IBOutlet NSLayoutConstraint *heightConstraint;


@property (nonatomic, readonly) BibItem *publication;

- (IBAction)chooseLocalFile:(nullable id)sender;

- (IBAction)chooseRemoteURL:(nullable id)sender;

- (IBAction)raiseAddField:(nullable id)sender;
- (IBAction)raiseDelField:(nullable id)sender;
- (IBAction)raiseChangeFieldName:(nullable id)sender;

- (IBAction)editSelectedFieldAsRawBibTeX:(nullable id)sender;

@property (nonatomic, nullable, strong) NSString *status;

- (IBAction)openLinkedFile:(nullable id)sender;

- (IBAction)revealLinkedFile:(nullable id)sender;

- (IBAction)openLinkedURL:(nullable id)sender;

- (IBAction)showNotesForLinkedFile:(nullable id)sender;

- (IBAction)copyNotesForLinkedFile:(nullable id)sender;

- (IBAction)downloadRemoteURL:(nullable id)sender;

- (IBAction)previewAction:(nullable id)sender;

- (IBAction)copy:(nullable id)sender;
- (IBAction)copyAsAction:(nullable id)sender;

- (IBAction)editAction:(nullable id)sender;

- (IBAction)printSelection:(nullable id)sender;

- (IBAction)pasteAndMerge:(nullable id)sender;

- (void)addLinkedFileFromMenuItem:(nullable id)sender;
- (void)addLinkedURLFromMenuItem:(nullable id)sender;

- (IBAction)trashLinkedFiles:(nullable id)sender;

- (IBAction)showCiteKeyWarning:(nullable id)sender;

- (IBAction)changeType:(nullable id)sender;

- (IBAction)changeFlag:(nullable id)sender;

- (IBAction)changeValue:(nullable id)sender;

- (IBAction)changeCiteKey:(nullable id)sender;

- (IBAction)generateCiteKey:(nullable id)sender;

- (IBAction)consolidateLinkedFiles:(nullable id)sender;

- (IBAction)duplicateTitleToBooktitle:(nullable id)sender;

@property (nonatomic, nullable, strong) NSString *keyField;

- (IBAction)selectCrossrefParentAction:(nullable id)sender;
- (IBAction)createNewPubUsingCrossrefAction:(nullable id)sender;

- (IBAction)tableButtonAction:(nullable id)sender;

- (void)previewURLs:(nullable NSArray<NSURL *> *)theURLs;
- (void)stopPreviewing;

- (void)customFieldsDidChange:(NSNotification *)notification;

#pragma mark Person controller

- (IBAction)showPersonDetail:(nullable id)sender;

@property (nonatomic, readonly) NSInteger numberOfPersons;
- (BibAuthor *)personAtIndex:(NSUInteger)anIndex;
@property (nonatomic, readonly) NSArray<BibAuthor *> *persons;

- (IBAction)toggleSideBar:(nullable id)sender;
- (IBAction)toggleStatusBar:(nullable id)sender;

@end


@interface BDSKTabView : NSTabView
@end


@interface BDSKEditorCollectionViewItem : NSCollectionViewItem {
    __weak NSButton *button;
}
@property (nonatomic, nullable, weak) NSButton *button;
@end


@interface BDSKEditorRowView : NSTableRowView
@end

NS_ASSUME_NONNULL_END
