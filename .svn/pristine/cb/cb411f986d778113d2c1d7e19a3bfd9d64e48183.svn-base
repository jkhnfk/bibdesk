//  BDSKEditor.m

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


#import "BDSKEditor.h"
#import "BDSKOwnerProtocol.h"
#import "BibDocument.h"
#import "BibDocument_Actions.h"
#import "BibDocument_DataSource.h"
#import "NSImage_BDSKExtensions.h"
#import "BDSKComplexString.h"
#import "BDSKComplexStringFormatter.h"
#import "BDSKScriptHook.h"
#import "BDSKEdgeView.h"
#import "NSString_BDSKExtensions.h"
#import "BDSKFieldSheetController.h"
#import "BDSKFiler.h"
#import "BibItem.h"
#import "BDSKCiteKeyFormatter.h"
#import "BDSKAppController.h"
#import "BDSKRatingButton.h"
#import "BDSKStatusBar.h"
#import "BibAuthor.h"
#import "NSFileManager_BDSKExtensions.h"
#import "BDSKFieldEditor.h"
#import "NSURL_BDSKExtensions.h"
#import "BDSKPreviewer.h"
#import "NSWorkspace_BDSKExtensions.h"
#import "BDSKPersistentSearch.h"
#import "BDSKMacroResolver.h"
#import "NSMenu_BDSKExtensions.h"
#import "BDSKBibTeXParser.h"
#import "BDSKStringParser.h"
#import "NSArray_BDSKExtensions.h"
#import "NSWindowController_BDSKExtensions.h"
#import "BDSKPublicationsArray.h"
#import "BDSKNotesWindowController.h"
#import "BDSKLinkedFile.h"
#import "BDSKEditorTableView.h"
#import "BDSKEditorTextField.h"
#import "BDSKEditorTextView.h"
#import "BDSKCompletionManager.h"
#import "BDSKMergeController.h"
#import "NSEvent_BDSKExtensions.h"
#import "NSColor_BDSKExtensions.h"
#import "BDSKURLSheetController.h"
#import "NSEvent_BDSKExtensions.h"
#import "BDSKTemplate.h"
#import "BDSKGroupsArray.h"
#import "BDSKExternalGroup.h"
#import "NSTableView_BDSKExtensions.h"
#import "NSInvocation_BDSKExtensions.h"
#import "NSTextView_BDSKExtensions.h"
#import "NSError_BDSKExtensions.h"
#import "NSPasteboard_BDSKExtensions.h"
#import "BDSKItemDownload.h"
#import "BDSKField.h"
#import "NSBezierPath_BDSKExtensions.h"
#import "NSFont_BDSKExtensions.h"
#import "BDSKTextUndoManager.h"
#import "NSObject_BDSKExtensions.h"
#import "NSAnimationContext_BDSKExtensions.h"

#define BDSKEditorFrameAutosaveName @"BDSKEditor window autosave name"

#define BDSKEditorSidebarWidthKey @"BDSKEditorSidebarWidth"
#define BDSKEditorAuthorTableHeightKey @"BDSKEditorAuthorTableHeight"

#define BDSKTouchBarItemIdentifierQuickLook @"edu.ucsd.mmccrack.bibdesk.touchbar-item.quickLook"

#define BDSKNeedsToGenerateCiteKeyIdentifier @"BDSKNeedsToGenerateCiteKey"
#define BDSKNeedsToBeFiledIdentifier @"BDSKNeedsToBeFiled"

static char BDSKEditorObservationContext;

// offset of the table from the left window edge
#define TABLE_OFFSET 13.0

#define FIELD_COLUMNID @"field"

#define IS_FIELD(fieldToIgnore) ^(NSString *editedField){ return [editedField isEqualToString:fieldToIgnore]; }
#define IS_EMPTY_FIELD ^(NSString *editedField){ return [NSString isEmptyAsComplexString:[publication valueOfField:editedField inherit:NO]]; }
#define IS_FIELD_OR_EMPTY(fieldToIgnore) ^(NSString *editedField){ return (BOOL)([editedField isEqualToString:fieldToIgnore] || [NSString isEmptyAsComplexString:[publication valueOfField:editedField inherit:NO]]); }
#define IS_ANY_FIELD ^(NSString *editedField){ return YES; }

@interface BDSKEditor ()

- (void)bibWillBeRemoved:(NSNotification *)notification;
- (void)groupWillBeRemoved:(NSNotification *)notification;
- (void)bibWasAddedOrRemoved:(NSNotification *)notification;
- (void)bibDidChange:(NSNotification *)notification;
- (void)typeInfoDidChange:(NSNotification *)aNotification;
- (void)macrosDidChange:(NSNotification *)aNotification;
- (void)fileURLDidChange:(NSNotification *)notification;
- (void)needsToBeFiledDidChange:(NSNotification *)notification;

- (BOOL)control:(NSControl *)control didFailToFormatString:(NSString *)string errorDescription:(NSString *)errorString error:(NSError **)error;
- (BOOL)control:(NSControl *)control isValidObject:(id)obj error:(NSError **)error;
- (BOOL)textShouldEndEditing:(NSText *)aTextObject error:(NSError **)error;

- (void)recordChangingField:(NSString *)fieldName toValue:(NSString *)value;

- (void)openParentItemForField:(NSString *)field;

- (void)deleteURLsAtIndexes:(NSIndexSet *)indexSet moveToTrash:(BDSKMoveToTrashOption)moveToTrash;

- (void)setupCollectionView;
- (void)collectionViewFrameDidChange:(NSNotification *)notification;
- (void)setupTypePopUp;
- (NSArray *)currentFields;
- (void)reloadTableWithFields:(NSArray *)newFields ignoreEditing:(BOOL(^)(NSString *field))ignoreEditing;
- (void)updateTableViewDisplay;
- (void)registerForNotifications;
- (void)updateCiteKeyDuplicateWarning;
- (void)recordChangingField:(NSString *)fieldName toValue:(NSString *)value;
- (void)userChangedField:(NSString *)fieldName from:(NSString *)oldValue to:(NSString *)newValue;
- (void)updateStatusForAutoGenerate:(BDSKAutoGenerateStatus)mask;
- (void)mergeWithPublication:(BibItem *)pub;
- (BDSKEditorTextField *)textFieldAtRow:(NSInteger)row;
- (void)editTextFieldAtRow:(NSInteger)row forField:(NSString *)field selection:(NSArray *)selection;
- (id)representedObjectForValue:(NSString *)value forField:(NSString *)field;

@end

@implementation BDSKEditor

@synthesize mainViewController, fileViewController, authorViewController, bibTypeButton, tableView, collectionView, tabView, notesView, abstractView, rssDescriptionView, citeKeyField, citeKeyTitle, actionButton, addFieldButton, contextMenu, statusBar, citeKeyWarningButton, authorTableView, fileView, heightConstraint, publication;
@dynamic status, keyField, numberOfPersons, persons;

- (NSString *)windowNibName{
    return @"BDSKEditor";
}

- (instancetype)initWithPublication:(BibItem *)aBib{
    self = [super initWithWindow:nil];
    if (self) {
        publication = aBib;
        fields = [[NSMutableArray alloc] init];
        editorFlags.isEditable = [[publication owner] isDocument];
    }
    return self;
}

// implement NSCoding because we might be encoded as the delegate of some menus
// mainly for the toolbar popups in a customization palette 
- (instancetype)initWithCoder:(NSCoder *)decoder{
    self = nil;
    return nil;
}

- (void)encodeWithCoder:(NSCoder *)coder{}

- (void)windowDidLoad{
	
    // we should have a document at this point, as the nib is not loaded before -window is called, which shouldn't happen before the document shows us
    BDSKASSERT([self document]);
    
    splitViewController = [[NSSplitViewController alloc] init];
    sidebarSplitViewController = [[NSSplitViewController alloc] init];
    
    NSSplitViewItem *item = [NSSplitViewItem splitViewItemWithViewController:fileViewController];
    [sidebarSplitViewController addSplitViewItem:item];
    item = [NSSplitViewItem splitViewItemWithViewController:authorViewController];
    [item setCanCollapse:YES];
    [item setCollapsed:NO];
    [item setMinimumThickness:50.0];
    [item setHoldingPriority:260.0];
    [sidebarSplitViewController addSplitViewItem:item];
    [[sidebarSplitViewController splitView] setVertical:NO];
    [[sidebarSplitViewController splitView] setDividerStyle:NSSplitViewDividerStylePaneSplitter];
    
    item = [NSSplitViewItem splitViewItemWithViewController:mainViewController];
    [item setMinimumThickness:200.0];
    [splitViewController addSplitViewItem:item];
    item = [NSSplitViewItem splitViewItemWithViewController:sidebarSplitViewController];
    [item setCanCollapse:YES];
    [item setCollapsed:NO];
    [item setMinimumThickness:50.0];
    [item setHoldingPriority:260.0];
    [splitViewController addSplitViewItem:item];
    
    NSView *view = [splitViewController view];
    NSView *contentView = [[self window] contentView];
    NSArray *constraints = @[
        [[view leadingAnchor] constraintEqualToAnchor:[contentView leadingAnchor]],
        [[contentView trailingAnchor] constraintEqualToAnchor:[view trailingAnchor]],
        [[view topAnchor] constraintEqualToAnchor:[contentView topAnchor]],
        [[statusBar topAnchor] constraintEqualToAnchor:[view bottomAnchor]]];
    [view setTranslatesAutoresizingMaskIntoConstraints:NO];
    [contentView addSubview:view];
    [NSLayoutConstraint activateConstraints:constraints];
    
    if (editorFlags.isEditable)
        [tableView setDoubleAction:@selector(raiseChangeFieldName:)];
    
    if (@available(macOS 11.0, *)) {
        [tableView setStyle:NSTableViewStylePlain];
        [authorTableView setStyle:NSTableViewStylePlain];
    }
    
    [bibTypeButton setEnabled:editorFlags.isEditable];
    [addFieldButton setEnabled:editorFlags.isEditable];
    
    // Setup the statusbar
    [statusBar layoutSubtreeIfNeeded];
    [statusBar setDelegate:self];
    [statusBar setLeftMargin:NSMaxX([actionButton frame]) + 5.0];
    if ([[NSUserDefaults standardUserDefaults] boolForKey:BDSKShowEditorStatusBarKey] == NO)
        [self toggleStatusBar:nil];
    
    BDSKEdgeView *edgeView = (BDSKEdgeView *)[[[collectionView enclosingScrollView] superview] superview];
	[edgeView setEdges:BDSKRectEdgesMaxY];
    [edgeView setColor:[edgeView colorForEdge:NSRectEdgeMinY] forEdge:NSRectEdgeMaxY];
    [edgeView setBackgroundColors:nil];
    [edgeView setBackgroundView:nil];

    [self setWindowFrameAutosaveNameOrCascade:BDSKEditorFrameAutosaveName];
    
    NSNumber *number = [[NSUserDefaults standardUserDefaults] objectForKey:BDSKEditorSidebarWidthKey];
    if (number) {
        CGFloat width = [number doubleValue];
        item = [[splitViewController splitViewItems] lastObject];
        if (width > 0.0) {
            NSSplitView *splitView = [splitViewController splitView];
            [splitView setPosition:NSWidth([splitView frame]) - [splitView dividerThickness] - width ofDividerAtIndex:0];
        } else {
            [item setCollapsed:YES];
        }
    }
    number = [[NSUserDefaults standardUserDefaults] objectForKey:BDSKEditorAuthorTableHeightKey];
    if (number) {
        CGFloat height = [number doubleValue];
        item = [[sidebarSplitViewController splitViewItems] lastObject];
        if (height > 0.0) {
            NSSplitView *splitView = [sidebarSplitViewController splitView];
            [splitView setPosition:NSHeight([splitView frame]) - [splitView dividerThickness] - height ofDividerAtIndex:0];
        } else {
            [item setCollapsed:YES];
        }
    }
    
    tableCellFormatter = [[BDSKComplexStringFormatter alloc] initWithMacroResolver:[publication macroResolver]];
    crossrefFormatter = [[BDSKCiteKeyFormatter alloc] init];
    [crossrefFormatter setAllowsEmptyString:YES];
    citationFormatter = [[BDSKCitationFormatter alloc] initWithDelegate:self];
    
    citeKeyConstraint = [[citeKeyTitle widthAnchor] constraintEqualToConstant:[citeKeyTitle intrinsicContentSize].width];
    [citeKeyConstraint setActive:YES];
    
    [self reloadTableWithFields:[self currentFields] ignoreEditing:nil];
    [self setupCollectionView];
    if (editorFlags.isEditable)
        [tableView registerForDraggedTypes:@[BDSKPasteboardTypePublications, NSPasteboardTypeString, NSPasteboardTypeURL, NSPasteboardTypeFileURL, NSURLPboardType, NSFilenamesPboardType]];
    
    // Setup the citekey textfield
	[citeKeyField setStringValue:[publication citeKey]];
    [citeKeyField setEditable:editorFlags.isEditable];
	
    // Setup the type popup
    [self setupTypePopUp];
    
    [authorTableView setDoubleAction:@selector(showPersonDetail:)];
    
    // Setup the textviews
    [notesView setUsesDefaultFont:YES];
    [notesView setIdentifier:BDSKAnnoteString];
    [notesView setString:[publication valueOfField:BDSKAnnoteString inherit:NO] ?: @""];
    [notesView setEditable:editorFlags.isEditable];
    [notesView setTextColor:[NSColor textColor]];
    [abstractView setIdentifier:BDSKAbstractString];
    [abstractView setUsesDefaultFont:YES];
    [abstractView setString:[publication valueOfField:BDSKAbstractString inherit:NO] ?: @""];
    [abstractView setEditable:editorFlags.isEditable];
    [abstractView setTextColor:[NSColor textColor]];
    [rssDescriptionView setIdentifier:BDSKRssDescriptionString];
    [rssDescriptionView setUsesDefaultFont:YES];
    [rssDescriptionView setString:[publication valueOfField:BDSKRssDescriptionString inherit:NO] ?: @""];
    [rssDescriptionView setEditable:editorFlags.isEditable];
    [rssDescriptionView setTextColor:[NSColor textColor]];
    if (@available(macOS 10.14, *)) {
        [notesView setDrawsBackground:NO];
        [abstractView setDrawsBackground:NO];
        [rssDescriptionView setDrawsBackground:NO];
    }
	currentEditedView = nil;
    
    // Set up identifiers for the tab view items, since we receive delegate messages from it
    NSArray *tabViewItems = [tabView tabViewItems];
    [[tabViewItems objectAtIndex:0] setIdentifier:BDSKBibtexString];
    [[tabViewItems objectAtIndex:1] setIdentifier:BDSKAnnoteString];
    [[tabViewItems objectAtIndex:2] setIdentifier:BDSKAbstractString];
    [[tabViewItems objectAtIndex:3] setIdentifier:BDSKRssDescriptionString];
	
	// Update the statusbar message and icons
    if (editorFlags.isEditable) {
        [self needsToBeFiledDidChange:nil];
        [self updateCiteKeyAutoGenerateStatus];
    }
    
    [self registerForNotifications];
    
    [[self window] setDelegate:self];
    if (editorFlags.isEditable)
        [[self window] registerForDraggedTypes:@[BDSKPasteboardTypePublications, NSPasteboardTypeString]];
	
    [self updateCiteKeyDuplicateWarning];
    
    if ([fileView backgroundColor])
        [[fileView enclosingScrollView] setBackgroundColor:[fileView backgroundColor]];
    [fileView setDisplayMode:[[NSUserDefaults standardUserDefaults] integerForKey:BDSKEditorFileViewDisplayModeKey]];
    [fileView setIconScale:[[NSUserDefaults standardUserDefaults] doubleForKey:BDSKEditorFileViewIconScaleKey]];
    [fileView addObserver:self forKeyPath:@"iconScale" options:0 context:&BDSKEditorObservationContext];
    [fileView addObserver:self forKeyPath:@"displayMode" options:0 context:&BDSKEditorObservationContext];
    [fileView setEditable:editorFlags.isEditable];
    [fileView setAllowsDownloading:editorFlags.isEditable];
    
    for (BDSKItemDownload *download in [publication downloads]) {
        CGFloat progress = [download progress];
        if ([download index] == NSNotFound) {
            if (progress < 0.0) {
                [statusBar setProgressIndicatorStyle:BDSKProgressIndicatorStyleIndeterminate];
            } else {
                [statusBar setProgressIndicatorStyle:BDSKProgressIndicatorStyleDeterminate];
                [statusBar setProgressIndicatorValue:progress];
            }
        } else {
            [fileView updateProgressIndicator:[download progress] forURL:[download URL] atIndex:[download index]];
        }
    }
}

- (NSString *)windowTitleForDocumentDisplayName:(NSString *)displayName{
    return [publication displayTitle];
}

- (void)synchronizeWindowTitleWithDocumentName {
    [super synchronizeWindowTitleWithDocumentName];
    // replace the proxy icon with the first linked file, somehow passing nil does not work
    [[self window] setRepresentedURL:[publication localURL]];
}

#pragma mark NSEditor protocol

- (void)setEditing:(BOOL)flag {
    if (editorFlags.isEditing != flag) {
        if (flag)
            [[self document] objectDidBeginEditing:(id)self];
        else
            [[self document] objectDidEndEditing:(id)self];
        editorFlags.isEditing = flag;
    }
}

- (void)discardEditing {
    if (editorFlags.isEditing == NO)
        return;
    
    id firstResponder = [[self window] firstResponder];
    // check textviews first
    if ([firstResponder isKindOfClass:[NSText class]]) {
        if (currentEditedView == firstResponder) {
            // need some reasonable state for annote et al. textviews
            [publication setEditedField:nil];
            [publication setEditedValue:nil];
            [currentEditedView setString:[publication valueOfField:[currentEditedView identifier] inherit:NO] ?: @""];
            // make sure to stop editing
            [[self window] makeFirstResponder:[self window]];
        }
        // now handle any field editor(s)
        else {
         
            /*
             Omit the standard check for [[self window] fieldEditor:NO forObject:nil],
             since that returns nil for the tableview's field editor.
             */
            
            NSControl *control = (NSControl *)[(NSText *)firstResponder delegate];
            
            // may be self, if a textview was being edited (but we should have taken the first branch in that case)
            if ([control respondsToSelector:@selector(abortEditing)]) {
                [control abortEditing];
                if ([tableView rowForView:control] != -1)
                    // controlTextDidEndEditing: is not called when calling abortEditing
                    [tableCellFormatter setEditAsComplexString:NO];
                [self setEditing:NO];
            }
            else {
                fprintf(stderr, "%s, control does not respond to abortEditing\n", __func__);
                [[self window] endEditingFor:nil];
            }
        }
    }
    [self setEditing:NO];
}

- (BOOL)commitEditing {
    if (editorFlags.isEditing == NO)
        return YES;
    
    NSWindow *window = [self window];
    NSResponder *firstResponder = [window firstResponder];
    
    /*
     Need to finalize text field cells being edited or the abstract/annote text views, since the
     text views bypass the normal undo mechanism for speed, and won't cause the doc to be marked
     dirty on subsequent edits.
     */
    if([firstResponder isKindOfClass:[NSText class]]){
        
        NSTextView *textView = (NSTextView *)firstResponder;
        NSInteger editedRow = -1;
        NSString *editedField = nil;
        NSArray *selection = [textView selectedRanges];
        if ([textView isFieldEditor]) {
            firstResponder = (NSResponder *)[textView delegate];
            editedRow = [tableView rowForView:textView];
            if (editedRow != -1)
                editedField = [fields objectAtIndex:editedRow];
        }
        
        // commit edits (formatters may refuse to allow this)
        if ([window makeFirstResponder:window] == NO)
            return NO;
        
        // for inherited fields, we should do something here to make sure the user doesn't have to go through the warning sheet
        
        if (editedRow != -1) {
            // fields may be changed due to the commit
            [self editTextFieldAtRow:editedRow forField:editedField selection:selection];
        } else if ([window makeFirstResponder:firstResponder]) {
            if ([firstResponder isKindOfClass:[NSTextField class]])
                textView = (NSTextView *)[(NSTextField *)firstResponder currentEditor];
            [textView setSafeSelectedRanges:selection];
        }
        
    }
    return YES;
}

// this can return a recoverable error, which we want for some methods but not for commitEditingAndReturnError
- (BOOL)commitEditingAndReturnRecoverableError:(NSError **)error {
    if (editorFlags.isEditing == NO)
        return YES;
    
    NSWindow *window = [self window];
    NSResponder *firstResponder = [window firstResponder];
    
	/*
     Need to finalize text field cells being edited or the abstract/annote text views, since the 
     text views bypass the normal undo mechanism for speed, and won't cause the doc to be marked 
     dirty on subsequent edits.
     */
	if([firstResponder isKindOfClass:[NSText class]]){
        
        NSTextView *textView = (NSTextView *)firstResponder;
        NSTextField *textField = nil;
		NSInteger editedRow = -1;
        NSString *editedField = nil;
        if ([textView isFieldEditor]) {
            firstResponder = (NSResponder *)[textView delegate];
            if ([firstResponder isKindOfClass:[NSTextField class]])
                textField = (NSTextField *)firstResponder;
            editedRow = [tableView rowForView:textView];
            if (editedRow != -1)
                editedField = [fields objectAtIndex:editedRow];
        }
        
        // first validate the text field or text view so we can return an error without presenting it
        if (textField) {
            
            NSString *string = [textView string];
            NSString *obj = string;
            NSFormatter *formatter = [textField formatter];
            
            if (formatter) {
                NSString *errorString = nil;
                if (NO == [formatter getObjectValue:&obj forString:string errorDescription:&errorString] &&
                    NO == [self control:textField didFailToFormatString:string errorDescription:errorString error:error])
                    return NO;
            }
            if (NO == [self control:textField isValidObject:obj error:error])
                return NO;
            
        } else if (currentEditedView && NO == [self textShouldEndEditing:textView error:error]) {
            // the string of the edited textView has unbalanced braces
            return NO;
        }
        
        // commit should now succeed without errors
        
        NSArray *selection = [textView selectedRanges];
        
        // commit edits (formatters and validation methods should allow this at this point)
        if ([window makeFirstResponder:window] == NO) {
            // should not be reached, we should have found errors above
            if (error)
                *error = [NSError localErrorWithCode:kBDSKFailedToCommit localizedDescription:NSLocalizedString(@"Failed to commit edits", @"Error message")];
            return NO;
        }
        
        // for inherited fields, we should do something here to make sure the user doesn't have to go through the warning sheet
		
        if (editedRow != -1) {
            // fields may be changed due to the commit
            [self editTextFieldAtRow:editedRow forField:editedField selection:selection];
        } else if ([window makeFirstResponder:firstResponder]) {
            if (textField)
                textView = (NSTextView *)[textField currentEditor];
            [textView setSafeSelectedRanges:selection];
        }
        
    }
    return YES;
}

- (BOOL)commitEditingAndReturnError:(NSError **)error {
    editorFlags.rejectFragileCharacters = YES;
    BOOL didCommit = [self commitEditingAndReturnRecoverableError:error];
    editorFlags.rejectFragileCharacters = NO;
    return didCommit;
}

- (void)didPresentErrorWithRecovery:(BOOL)didRecover contextInfo:(void *)contextInfo {
    if (didRecover && [citeKeyField currentEditor]) {
        // we must be committing the citeKeyField with fragile characters
        editorFlags.allowFragileCharacters = YES;
        didRecover = [self commitEditingAndReturnError:NULL];
        editorFlags.allowFragileCharacters = NO;
    }
    NSInvocation *invocation = (NSInvocation *)CFBridgingRelease(contextInfo);
    if (invocation) {
        __unsafe_unretained id editor = self;
        [invocation setArgument:&editor atIndex:2];
        [invocation setArgument:&didRecover atIndex:3];
        [invocation invoke];
    }
}

- (void)commitEditingWithDelegate:(id)delegate didCommitSelector:(SEL)didCommitSelector contextInfo:(void *)contextInfo {
    NSError *error = nil;
    BOOL didCommit = [self commitEditingAndReturnRecoverableError:&error];
    if (didCommit == NO && [error localizedRecoveryOptions]) {
        NSInvocation *invocation = nil;
        if (delegate && didCommitSelector) {
            invocation = [NSInvocation invocationWithTarget:delegate selector:didCommitSelector];
            [invocation setArgument:&contextInfo atIndex:4];
        }
        [self presentError:error modalForWindow:[self window] delegate:self didPresentSelector:@selector(didPresentErrorWithRecovery:contextInfo:) contextInfo:(void *)CFBridgingRetain(invocation)];
    } else {
        if (didCommit == NO && error && [error code] != kBDSKComplexStringError)
            [self presentError:error modalForWindow:[self window] delegate:nil didPresentSelector:NULL contextInfo:NULL];
        if (delegate && didCommitSelector) {
            // - (void)editor:(id)editor didCommit:(BOOL)didCommit contextInfo:(void *)contextInfo
            dispatch_async(dispatch_get_main_queue(), ^{
                void (*didCommitImp)(id, SEL, id, BOOL, void *) = (void (*)(id, SEL, id, BOOL, void *))[delegate methodForSelector:didCommitSelector];
                if (didCommitImp)
                    didCommitImp(delegate, didCommitSelector, self, didCommit, contextInfo);
            });
        }
    }
}

#pragma mark Actions

- (IBAction)copy:(id)sender {
    NSPasteboard *pboard = [NSPasteboard generalPasteboard];
    NSArray *pubs = @[publication];
    [[self document] writePublications:pubs forDragCopyType:BDSKDragCopyDefault toPasteboard:pboard];
}

- (IBAction)copyAsAction:(id)sender {
	BDSKDragCopyType copyType = [sender tag];
    NSPasteboard *pboard = [NSPasteboard generalPasteboard];
    NSArray *pubs = @[publication];
	[[self document] writePublications:pubs forDragCopyType:copyType toPasteboard:pboard];
}

- (IBAction)openLinkedFile:(id)sender{
    NSArray *urls;
	NSURL *fileURL = [sender representedObject];
    
    if (fileURL)
        urls = @[fileURL];
    else if ([[NSUserDefaults standardUserDefaults] boolForKey:BDSKUseLocalUrlAndUrlKey])
        urls = [NSArray arrayWithObjects:[publication localFileURLForField:BDSKLocalUrlString], nil];
    else
        urls = [publication valueForKeyPath:@"localFiles.URL"];
    
    for (NSURL *url in urls) {
        if ([url isEqual:[NSNull null]] == NO)
            [[NSWorkspace sharedWorkspace] openURLWithDefaultApp:url];
    }
}

- (IBAction)revealLinkedFile:(id)sender{
    NSArray *urls;
	NSURL *fileURL = [sender representedObject];
    
    if (fileURL)
        urls = @[fileURL];
    else if ([[NSUserDefaults standardUserDefaults] boolForKey:BDSKUseLocalUrlAndUrlKey])
        urls = [NSArray arrayWithObjects:[publication localFileURLForField:BDSKLocalUrlString], nil];
    else
        urls = [publication valueForKeyPath:@"localFiles.URL"];
    
    if ([urls count])
        [[NSWorkspace sharedWorkspace] activateFileViewerSelectingURLs:urls];
}

- (IBAction)openLinkedURL:(id)sender{
    NSArray *urls;
	NSURL *remoteURL = [sender representedObject];
    
    if (remoteURL)
        urls = @[remoteURL];
    else if ([[NSUserDefaults standardUserDefaults] boolForKey:BDSKUseLocalUrlAndUrlKey])
        urls = [NSArray arrayWithObjects:[publication remoteURLForField:BDSKUrlString], nil];
    else
        urls = [publication valueForKeyPath:@"remoteURLs.URL"];
    
    for (NSURL *url in urls) {
        if ([url isEqual:[NSNull null]] == NO) {
			[[NSWorkspace sharedWorkspace] openURLWithDefaultApp:url];
        }
    }
}

- (IBAction)showNotesForLinkedFile:(id)sender{
    NSArray *urls;
	NSURL *fileURL = [sender representedObject];
    
    if (fileURL)
        urls = @[fileURL];
    else if ([[NSUserDefaults standardUserDefaults] boolForKey:BDSKUseLocalUrlAndUrlKey])
        urls = [NSArray arrayWithObjects:[publication localFileURLForField:BDSKLocalUrlString], nil];
    else
        urls = [publication valueForKeyPath:@"localFiles.URL"];
    
    for (NSURL *url in urls) {
        if ([url isEqual:[NSNull null]] == NO) {
            BDSKNotesWindowController *notesController = [[BDSKNotesWindowController alloc] initWithURL:url];
        
            [[self document] addWindowController:notesController];
            [notesController showWindow:self];
        }
    }
}

- (IBAction)copyNotesForLinkedFile:(id)sender{
    NSArray *urls;
	NSURL *fileURL = [sender representedObject];
    NSMutableString *string = [NSMutableString string];
    
    if (fileURL)
        urls = @[fileURL];
    else if ([[NSUserDefaults standardUserDefaults] boolForKey:BDSKUseLocalUrlAndUrlKey])
        urls = [NSArray arrayWithObjects:[publication localFileURLForField:BDSKLocalUrlString], nil];
    else
        urls = [publication valueForKeyPath:@"localFiles.URL"];
    
    for (NSURL *url in urls) {
        if ([url isEqual:[NSNull null]] == NO) {
            NSString *notes = [url textSkimNotes];
            
            if ([notes length]) {
                if ([string length])
                    [string appendString:@"\n\n"];
                [string appendString:notes];
            }
            
        }
    }
    if ([string length]) {
        NSPasteboard *pboard = [NSPasteboard generalPasteboard];
        [pboard clearContents];
        [pboard writeObjects:@[string]];
    }
}

- (IBAction)downloadRemoteURL:(id)sender{
    if ([[NSUserDefaults standardUserDefaults] boolForKey:BDSKUseLocalUrlAndUrlKey] == NO) {
        for (BDSKLinkedFile *file in [publication remoteURLs]) {
            if ([publication canDownloadLinkedFile:file])
                [publication downloadLinkedFile:file options:BDSKDownloadDefault];
        }
    } else if ([publication canDownloadURLForField:BDSKUrlString]) {
        if ([NSString isEmptyString:[publication valueOfField:BDSKLocalUrlString inherit:NO]]) {
            [publication downloadURLForField:BDSKUrlString options:BDSKDownloadDefault];
        } else {
            NSAlert *alert = [[NSAlert alloc] init];
            [alert setMessageText:NSLocalizedString(@"Local-Url is set", @"Message in alert dialog")];
            [alert setInformativeText:NSLocalizedString(@"Downloading will overwrite the current value of the Local-Url field. Do you want to proceed?", @"Informative text in alert dialog")];
            [alert addButtonWithTitle:NSLocalizedString(@"Download", @"Button title")];
            [alert addButtonWithTitle:NSLocalizedString(@"Cancel", @"Button title")];
            [alert beginSheetModalForWindow:[self window] completionHandler:^(NSModalResponse returnCode){
                if (returnCode == NSAlertFirstButtonReturn)
                    [publication downloadURLForField:BDSKUrlString options:BDSKDownloadDefault];
            }];
        }
    }
}

- (IBAction)previewAction:(id)sender {
    if (editorFlags.controllingQLPreviewPanel) {
        [self stopPreviewing];
    } else if ([[NSUserDefaults standardUserDefaults] boolForKey:BDSKUseLocalUrlAndUrlKey]) {
        NSURL *theURL = [publication localFileURLForField:BDSKLocalUrlString];
        if (theURL == nil)
            theURL = [publication remoteURLForField:BDSKUrlString];
        if (theURL)
            [self previewURLs:@[theURL]];
    } else {
        NSArray *theURLs = [publication valueForKeyPath:@"localFiles.URL"];
        if ([theURLs count] == 0)
            theURLs = [publication valueForKeyPath:@"remoteURLs.URL"];
        [self previewURLs:theURLs];
    }
}

- (IBAction)showCiteKeyWarning:(id)sender{
    if ([publication hasEmptyOrDefaultCiteKey]) {
        NSAlert *alert = [[NSAlert alloc] init];
        [alert setMessageText:NSLocalizedString(@"Cite Key Not Set", @"Message in alert dialog when duplicate cite key was found")];
        [alert setInformativeText:NSLocalizedString(@"The cite key has not been set. Please provide one.", @"Informative text in alert dialog")];
        [alert beginSheetModalForWindow:[self window] completionHandler:NULL];
    } else if ([publication isValidCiteKey:[publication citeKey]] == NO) {
        NSAlert *alert = [[NSAlert alloc] init];
        [alert setMessageText:NSLocalizedString(@"Duplicate Cite Key", @"Message in alert dialog when duplicate cite key was found")];
        [alert setInformativeText:NSLocalizedString(@"The cite key you entered is either already used in this document. Please provide a unique one.", @"Informative text in alert dialog")];
        [alert beginSheetModalForWindow:[self window] completionHandler:NULL];
    }
}

- (IBAction)chooseLocalFile:(id)sender{
    NSNumber *indexNumber = [sender representedObject];
    NSUInteger anIndex = indexNumber ? [indexNumber unsignedIntegerValue] : NSNotFound;
    BOOL useLocalUrl = [[NSUserDefaults standardUserDefaults] boolForKey:BDSKUseLocalUrlAndUrlKey];
    BOOL setLocalUrl = useLocalUrl && indexNumber == nil;
    NSURL *url = anIndex == NSNotFound ? nil :  [[publication objectInFilesAtIndex:anIndex] URL];
    
    NSOpenPanel *oPanel = [NSOpenPanel openPanel];
    [oPanel setAllowsMultipleSelection:NO];
    [oPanel setResolvesAliases:NO];
    [oPanel setCanChooseDirectories:YES];
    [oPanel setPrompt:NSLocalizedString(@"Choose", @"Prompt for Choose panel")];
    if (url) {
        [oPanel setDirectoryURL:[url URLByDeletingLastPathComponent]];
        [oPanel setNameFieldStringValue:[url lastPathComponent]];
    }
    
    if ([[NSUserDefaults standardUserDefaults] boolForKey:BDSKFilePapersAutomaticallyKey] && useLocalUrl == setLocalUrl) {
        if (disableAutoFileButton == nil) {
            disableAutoFileButton = [[NSButton alloc] init];
            [disableAutoFileButton setBezelStyle:NSBezelStyleRounded];
            [disableAutoFileButton setButtonType:NSButtonTypeSwitch];
            [disableAutoFileButton setTitle:NSLocalizedString(@"Disable Auto File", @"Choose local file button title")];
            [disableAutoFileButton sizeToFit];
        }
        [disableAutoFileButton setState:NSControlStateValueOff];
        [oPanel setAccessoryView:disableAutoFileButton];
	}
    
    [oPanel beginSheetModalForWindow:[self window] completionHandler:^(NSModalResponse result){
        if(result == NSModalResponseOK){
            NSURL *aURL = [[oPanel URLs] objectAtIndex:0];
            BOOL shouldAutoFile = disableAutoFileButton && [oPanel accessoryView] == disableAutoFileButton && [disableAutoFileButton state] == NSControlStateValueOff;
            if (anIndex != NSNotFound) {
                BDSKLinkedFile *aFile = [BDSKLinkedFile linkedFileWithURL:aURL delegate:publication];
                if (aFile == nil)
                    return;
                NSURL *oldURL = [[publication objectInFilesAtIndex:anIndex] URL];
                [publication replaceObjectInFilesAtIndex:anIndex withObject:aFile];
                [[self undoManager] setActionName:NSLocalizedString(@"Edit Publication", @"Undo action name")];
                if (oldURL)
                    [[self document] userRemovedURL:oldURL forPublication:publication];
                [[self document] userAddedURL:aURL forPublication:publication];
                if (shouldAutoFile && [publication autoFileLinkedFile:aFile])
                    [self updateStatusForAutoGenerate:BDSKAutoFiled];
            } else if (setLocalUrl) {
                NSString *oldValue = [publication valueOfField:BDSKLocalUrlString];
                [publication setField:BDSKLocalUrlString toURLValue:aURL];
                BDSKAutoGenerateStatus status = [[self document] userChangedField:BDSKLocalUrlString ofPublication:publication from:oldValue to:[publication valueOfField:BDSKLocalUrlString]];
                if (shouldAutoFile && [publication autoFileLocalUrl])
                    status |= BDSKAutoFiled;
                [self updateStatusForAutoGenerate:status];
                [[self undoManager] setActionName:NSLocalizedString(@"Edit Publication", @"Undo action name")];
            } else {
                [publication addFileForURL:aURL autoFile:shouldAutoFile runScriptHook:YES];
                [[self undoManager] setActionName:NSLocalizedString(@"Edit Publication", @"Undo action name")];
            }
        }        
    }];
}

- (void)addLinkedFileFromMenuItem:(id)sender{
	NSURL *aURL = [sender representedObject];
    [publication addFileForURL:aURL autoFile:YES runScriptHook:YES];
    [[self undoManager] setActionName:NSLocalizedString(@"Edit Publication", @"Undo action name")];
}

- (IBAction)chooseRemoteURL:(id)sender{
    NSNumber *indexNumber = [sender representedObject];
    NSUInteger anIndex = indexNumber ? [indexNumber unsignedIntegerValue] : NSNotFound;
    BOOL useUrl = [[NSUserDefaults standardUserDefaults] boolForKey:BDSKUseLocalUrlAndUrlKey];
    BOOL setUrl = useUrl && indexNumber == nil;
    NSString *urlString = anIndex == NSNotFound ? @"https://" : [[[publication objectInFilesAtIndex:anIndex] URL] absoluteString];
    
    BDSKURLSheetController *urlController = [[BDSKURLSheetController alloc] init];
    
    [urlController setUrlString:urlString];
    [urlController beginSheetModalForWindow:[self window] completionHandler:^(NSModalResponse result){
        if (result == NSModalResponseOK) {
            // remove the sheet in case we get an alert
            [[urlController window] orderOut:nil];
            
            NSURL *aURL = [urlController URL];
            if (aURL == nil)
                return;
            if (anIndex != NSNotFound) {
                BDSKLinkedFile *aFile = [BDSKLinkedFile linkedFileWithURL:aURL delegate:publication];
                if (aFile == nil)
                    return;
                NSURL *oldURL = [[publication objectInFilesAtIndex:anIndex] URL];
                [publication replaceObjectInFilesAtIndex:anIndex withObject:aFile];
                if (oldURL)
                    [[self document] userRemovedURL:oldURL forPublication:publication];
                [[self document] userAddedURL:aURL forPublication:publication];
                if ([aFile isFile] && [publication autoFileLinkedFile:aFile])
                    [self updateStatusForAutoGenerate:BDSKAutoFiled];
            } else if (setUrl) {
                NSString *field = [aURL isFileURL] ? BDSKLocalUrlString : BDSKUrlString;
                NSString *oldValue = [publication valueOfField:field inherit:NO];
                [publication setField:field toURLValue:aURL];
                [self userChangedField:field from:oldValue to:[publication valueOfField:field inherit:NO]];
                [[self undoManager] setActionName:NSLocalizedString(@"Edit Publication", @"Undo action name")];
            } else {
                [publication addFileForURL:aURL autoFile:NO runScriptHook:YES];
                [[self undoManager] setActionName:NSLocalizedString(@"Edit Publication", @"Undo action name")];
            }
        }
    }];
}

- (void)addLinkedURLFromMenuItem:(id)sender{
    NSURL *aURL = [sender representedObject];
    [publication addFileForURL:aURL autoFile:YES runScriptHook:YES];
    [[self undoManager] setActionName:NSLocalizedString(@"Edit Publication", @"Undo action name")];
}

- (IBAction)trashLinkedFiles:(id)sender{
    [self deleteURLsAtIndexes:[sender representedObject] moveToTrash:BDSKMoveToTrashYes];
}

// raises the add field sheet
- (IBAction)raiseAddField:(id)sender{
    BDSKTypeManager *typeMan = [BDSKTypeManager sharedManager];
    NSArray *fieldNames;
    NSMutableArray *currentFields = [fields mutableCopy];
    
    [currentFields addObjectsFromArray:[[typeMan integerFieldsSet] allObjects]];
    [currentFields addObjectsFromArray:[[typeMan noteFieldsSet] allObjects]];
    
    fieldNames = [typeMan allFieldNamesIncluding:@[BDSKCrossrefString] excluding:currentFields];
    
    if ([tableView editedTextRow] == -1 || [self commitEditing]) {
        if ([[[tabView selectedTabViewItem] identifier] isEqualToString:BDSKBibtexString] == NO)
            [tabView selectFirstTabViewItem:nil];
        
        BDSKFieldSheetController *addFieldController = [BDSKFieldSheetController fieldSheetControllerWithChoosableFields:fieldNames
                                                                                 label:NSLocalizedString(@"Name of field to add:", @"Label for adding field")];
        [addFieldController beginSheetModalForWindow:[self window] completionHandler:^(NSModalResponse result){
            if (result == NSModalResponseCancel)
                return;
            
            NSString *newField = [addFieldController chosenField];
            
            if (newField == nil)
                return;
            
            // remove the sheet in case we get an alert
            [[addFieldController window] orderOut:nil];
            
            newField = [newField fieldName];
            if([currentFields containsObject:newField] == NO){
                if (addedFields == nil)
                    addedFields = [[NSMutableSet alloc] init];
                [addedFields addObject:newField];
                [self reloadTableWithFields:[self currentFields] ignoreEditing:nil];
                [self editTextFieldAtRow:NSNotFound forField:newField selection:nil];
            }
        }];
    }
}

- (IBAction)raiseDelField:(id)sender{
    // populate the popupbutton
	NSArray *removableFields = [fields objectsAtIndexes:customFieldRows];
    
    NSString *prompt = [removableFields count] ? NSLocalizedString(@"Name of field to remove:", @"Label for removing field") : NSLocalizedString(@"No fields to remove", @"Label when no field to remove");
    
    BDSKFieldSheetController *removeFieldController = [BDSKFieldSheetController fieldSheetControllerWithSelectableFields:removableFields
                                                                                label:prompt];
    NSInteger selectedRow = [tableView clickedRow];
    if (selectedRow == -1)
        selectedRow = [tableView editedTextRow];
    NSString *selectedField = selectedRow == -1 ? nil : [fields objectAtIndex:selectedRow];
    if([removableFields containsObject:selectedField])
        [removeFieldController setSelectedField:selectedField];
	
    if ([[[tabView selectedTabViewItem] identifier] isEqualToString:BDSKBibtexString] == NO)
        [tabView selectFirstTabViewItem:nil];
    
    [removeFieldController beginSheetModalForWindow:[self window] completionHandler:^(NSModalResponse result){
        if (result == NSModalResponseCancel || [removableFields count] == 0)
            return;
        
        NSString *oldField = [removeFieldController selectedField];
        NSString *oldValue = [publication valueOfField:oldField inherit:NO];
        
        if (oldField == nil)
            return;
        
        // remove the sheet in case we get an alert
        [[removeFieldController window] orderOut:nil];
        
        NSInteger row = [tableView editedTextRow];
        if (row != -1 && [[fields objectAtIndex:row] isEqualToString:oldField] == NO && [self commitEditing] == NO)
            return;
        
        [addedFields removeObject:oldField];
        if ([NSString isEmptyAsComplexString:oldValue]) {
            [self reloadTableWithFields:[self currentFields] ignoreEditing:IS_FIELD(oldField)];
        } else {
            [publication setField:oldField toValue:nil];
            [[self undoManager] setActionName:NSLocalizedString(@"Remove Field", @"Undo action name")];
            [self userChangedField:oldField from:oldValue to:nil];
        }
    }];
}

- (IBAction)raiseChangeFieldName:(id)sender{
    if([fields count] == 0){
        NSBeep();
        return;
    }
    
    NSString *field = nil;
    NSInteger row = [tableView clickedRow];
    if (row == -1)
        row = [tableView editedTextRow];
    if (row != -1)
        field = [fields objectAtIndex:row];
    
    if ([tableView editedTextRow] != -1 && [self commitEditing] == NO)
        return;
    
    if ([[[tabView selectedTabViewItem] identifier] isEqualToString:BDSKBibtexString] == NO)
        [tabView selectFirstTabViewItem:nil];
    
    BDSKTypeManager *typeMan = [BDSKTypeManager sharedManager];
    NSArray *fieldNames;
    NSMutableArray *currentFields = [fields mutableCopy];
    
    [currentFields addObjectsFromArray:[[typeMan integerFieldsSet] allObjects]];
    [currentFields addObjectsFromArray:[[typeMan noteFieldsSet] allObjects]];
    
    fieldNames = [typeMan allFieldNamesIncluding:@[BDSKCrossrefString] excluding:currentFields];
    
    BDSKFieldSheetController *changeFieldController = [BDSKFieldSheetController fieldSheetControllerWithSelectableFields:fields
                                                                                label:NSLocalizedString(@"Name of field to change:", @"Label for changing field name")
                                                                                choosableFields:fieldNames
                                                                                label:NSLocalizedString(@"New field name:", @"Label for changing field name")];
    
    BDSKASSERT(field == nil || [fields containsObject:field]);
    if (field)
        [changeFieldController setSelectedField:field];
    
	[changeFieldController beginSheetModalForWindow:[self window] completionHandler:^(NSModalResponse result){
        if (result == NSModalResponseCancel)
            return;
        
        NSString *oldField = [changeFieldController selectedField];
        NSString *newField = [changeFieldController chosenField];
        NSString *oldValue = [publication valueOfField:oldField inherit:NO] ?: @"";
        BDSKAutoGenerateStatus autoGenerateStatus = BDSKAutoGeneratedNone;
        
        if ([NSString isEmptyString:newField] || [newField isEqualToString:oldField] || [currentFields containsObject:newField])
            return;
        
        // remove the sheet in case we get an alert
        [[changeFieldController window] orderOut:nil];
        
        [addedFields removeObject:oldField];
        if (addedFields == nil)
            addedFields = [[NSMutableSet alloc] init];
        [addedFields addObject:newField];
        
        if ([NSString isEmptyAsComplexString:oldValue]) {
            [self reloadTableWithFields:[self currentFields] ignoreEditing:IS_FIELD(oldField)];
        } else {
            [publication setField:oldField toValue:nil];
            [publication setField:newField toValue:oldValue];
            [[self undoManager] setActionName:NSLocalizedString(@"Change Field Name", @"Undo action name")];
            autoGenerateStatus = [[self document] userChangedField:oldField ofPublication:publication from:oldValue to:nil];
            autoGenerateStatus |= [[self document] userChangedField:newField ofPublication:publication from:nil to:oldValue];
            [self updateStatusForAutoGenerate:autoGenerateStatus];
        }
        [self setKeyField:newField];
	}];
}

- (void)generateCiteKey {
	NSArray *oldValues = @[[publication citeKey]];
	NSArray *newValues = @[[publication suggestedCiteKey]];
    NSArray *pubs = @[publication];
	
	[[self document] runScriptHookWithName:BDSKScriptHookNameWillGenerateCiteKey
        forPublications:pubs
        field:BDSKCiteKeyString oldValues:oldValues newValues:newValues
        completionHandler:^(BOOL cancelled){
        
        if (cancelled) {
            NSBeep();
            return;
        }
        
        // get them again, as the script hook might have changed some values
        NSString *oldKey = [publication citeKey];
        NSString *newKey = [publication suggestedCiteKey];
        
        NSString *crossref = [publication valueOfField:BDSKCrossrefString inherit:NO];
        if (crossref != nil && [crossref isCaseInsensitiveEqual:newKey]) {
            NSAlert *alert = [[NSAlert alloc] init];
            [alert setMessageText:NSLocalizedString(@"Could not generate cite key", @"Message in alert dialog when failing to generate cite key")];
            [alert setInformativeText:[NSString stringWithFormat:NSLocalizedString(@"The cite key for \"%@\" could not be generated because the generated key would be the same as the crossref key.", @"Informative text in alert dialog"), oldKey]];
            [alert beginSheetModalForWindow:[self window] completionHandler:NULL];
            return;
        }
        
        if ([oldKey isEqualToString:newKey] == NO) {
            [publication setCiteKey:newKey];
            
            [[self undoManager] setActionName:NSLocalizedString(@"Generate Cite Key", @"Undo action name")];
            [tabView selectFirstTabViewItem:self];
        }
        
        [[self document] runScriptHookWithName:BDSKScriptHookNameDidGenerateCiteKey
            forPublications:pubs
            field:BDSKCiteKeyString oldValues:oldValues newValues:@[newKey]];
    }];
}
     
- (IBAction)generateCiteKey:(id)sender{
    
    /*
     If citekey is being edited, abort that edit, which avoids any validation for whatever is
     currently in the field.  If any other field is being edited, validate pending changes to 
     other controls before trying to generate a key.
     */
    if ([citeKeyField currentEditor]) {
        [self discardEditing];
        [citeKeyField selectText:nil];
    } else if ([self commitEditing] == NO) {
        NSBeep();
        return;
    }
    
    if([publication hasEmptyOrDefaultCiteKey] == NO && 
       [[NSUserDefaults standardUserDefaults] boolForKey:BDSKWarnOnCiteKeyChangeKey]){
        NSAlert *alert = [[NSAlert alloc] init];
        [alert setMessageText:NSLocalizedString(@"Really Generate Cite Key?", @"Message in alert dialog when generating cite keys")];
        [alert setInformativeText:NSLocalizedString(@"This action will generate a new cite key for the publication.  This action is undoable.", @"Informative text in alert dialog")];
        [alert addButtonWithTitle:NSLocalizedString(@"Generate", @"Button title")];
        [alert addButtonWithTitle:NSLocalizedString(@"Cancel", @"Button title")];
        [alert setShowsSuppressionButton:YES];
        
        // use didDismissSelector or else we can have sheets competing for the window
        [alert beginSheetModalForWindow:[self window] completionHandler:^(NSModalResponse returnCode){
            if ([[alert suppressionButton] state] == NSControlStateValueOn)
                [[NSUserDefaults standardUserDefaults] setBool:NO forKey:BDSKWarnOnCiteKeyChangeKey];
            if (returnCode == NSAlertFirstButtonReturn) {
                // remove the sheet in case we get an alert
                [[alert window] orderOut:nil];
                [self generateCiteKey];
            }
        }];
    } else {
        [self generateCiteKey];
    }
}

- (void)consolidateLinkedFilesAtIndex:(NSUInteger)anIndex wait:(BOOL)wait {
    NSArray *files = nil;
    BOOL useLocalUrl = anIndex == NSNotFound && [[NSUserDefaults standardUserDefaults] boolForKey:BDSKUseLocalUrlAndUrlKey];
    
    if (useLocalUrl)
        files = @[publication];
    else if (anIndex == NSNotFound)
        files = [publication localFiles];
    else
        files = @[[publication objectInFilesAtIndex:anIndex]];
    
    if (wait) {
        if (useLocalUrl) {
            [publication setLocalUrlNeedsToBeFiled:YES];
            files = nil;
        } else {
            NSMutableArray *tmpFiles = [NSMutableArray array];
            
            for (BDSKLinkedFile *file in files) {
                if([publication canSetURLForLinkedFile:file])
                    [tmpFiles addObject:file];
                else if([file URL])
                    [publication addFileToBeFiled:file];
            }
            files = tmpFiles;
        }
    }
    
    if ([files count] == 0)
        return;
    
    if (useLocalUrl)
        [[BDSKFiler sharedFiler] autoFileItems:files forField:BDSKLocalUrlString fromDocument:[self document] check:NO actionName:NSLocalizedString(@"Move File", @"Undo action name")];
    else
        [[BDSKFiler sharedFiler] autoFileLinkedFiles:files fromDocument:[self document] check:NO actionName:NSLocalizedString(@"Move File", @"Undo action name")];
    
	[tabView selectFirstTabViewItem:self];
}

- (IBAction)consolidateLinkedFiles:(id)sender{
    
    if ([self commitEditing] == NO)
        return;
	
    // context menu sets item index as represented object; otherwise we try to autofile everything
    NSNumber *indexNumber = [sender representedObject];
    NSUInteger anIndex = NSNotFound;
	BOOL canSet = YES;
    
    if (indexNumber) {
        anIndex = [indexNumber unsignedIntegerValue];
        canSet = [publication canSetURLForLinkedFile:[publication objectInFilesAtIndex:anIndex]];
    } else if ([[NSUserDefaults standardUserDefaults] boolForKey:BDSKUseLocalUrlAndUrlKey]) {
        if([publication canSetURLForField:BDSKLocalUrlString] == NO)
            canSet = NO;
    } else {
        for (BDSKLinkedFile *file in [publication localFiles]){
            if([publication canSetURLForLinkedFile:file] == NO){
                canSet = NO;
                break;
            }
        }
    }
    
	if (canSet == NO){
		NSString *message = NSLocalizedString(@"Not all fields needed for generating the file location are set.  Do you want me to file the paper now using the available fields, or cancel autofile for this paper?",@"Informative text in alert dialog");
		NSString *otherButton = nil;
		if([[NSUserDefaults standardUserDefaults] boolForKey:BDSKFilePapersAutomaticallyKey]){
			message = NSLocalizedString(@"Not all fields needed for generating the file location are set. Do you want me to file the paper now using the available fields, cancel autofile for this paper, or wait until the necessary fields are set?", @"Informative text in alert dialog"),
			otherButton = NSLocalizedString(@"Wait", @"Button title");
		}
        NSAlert *alert = [[NSAlert alloc] init];
        [alert setMessageText:NSLocalizedString(@"Warning", @"Message in alert dialog")];
        [alert setInformativeText:message];
        [alert addButtonWithTitle:NSLocalizedString(@"File Now", @"Button title")];
        if (otherButton)
            [alert addButtonWithTitle:otherButton];
        [[alert addButtonWithTitle:NSLocalizedString(@"Cancel", @"Button title")] setTag:NSAlertThirdButtonReturn];
        [alert beginSheetModalForWindow:[self window] completionHandler:^(NSModalResponse returnCode){
            if (returnCode != NSAlertThirdButtonReturn) {
                // remove the sheet in case we get an alert
                [[alert window] orderOut:nil];
                
                [self consolidateLinkedFilesAtIndex:anIndex wait:returnCode == NSAlertSecondButtonReturn];
            }
        }];
	} else {
        [self consolidateLinkedFilesAtIndex:anIndex wait:NO];
    }
}

- (IBAction)duplicateTitleToBooktitle:(id)sender{
	if ([self commitEditing]) {
        if ([publication duplicateTitleToBooktitleOverwriting:YES])
            [[self undoManager] setActionName:NSLocalizedString(@"Duplicate Title", @"Undo action name")];
    }
}

- (IBAction)changeType:(id)sender{
	if ([self commitEditing]) {
        NSString *newType = [bibTypeButton titleOfSelectedItem];
        if(![[publication pubType] isEqualToString:newType]){
            [publication setPubType:newType];
            [[NSUserDefaults standardUserDefaults] setObject:newType
                                                              forKey:BDSKPubTypeStringKey];
            
            [[self undoManager] setActionName:NSLocalizedString(@"Change Type", @"Undo action name")];
        }
    } else {
        // revert to previous
        [bibTypeButton selectItemWithTitle:[publication pubType]];
    }
}

- (IBAction)changeFlag:(id)sender{
	NSString *field = [[sender cell] representedObject];
    NSInteger oldValue = [publication integerValueOfField:field];
    NSInteger newValue = [sender integerValue];
        
    if (newValue == oldValue) return;
    
    NSString *oldString = nil;
    NSString *newString = nil;
    
    if ([field isBooleanField]) {
        oldString = [NSString stringWithBool:oldValue];
        newString = [NSString stringWithBool:newValue];
    } else if ([field isTriStateField]) {
        oldString = [NSString stringWithTriStateValue:oldValue];
        newString = [NSString stringWithTriStateValue:newValue];
    } else if ([field isRatingField]) {
        oldString = [NSString stringWithFormat:@"%ld", (long)oldValue];
        newString = [NSString stringWithFormat:@"%ld", (long)newValue];
    } else {
        return;
    }
     
    [publication setField:field toValue:newString];
    [[self undoManager] setActionName:[field isRatingField] ? NSLocalizedString(@"Change Rating", @"Undo action name") : NSLocalizedString(@"Change Flag", @"Undo action name")];
    [self userChangedField:field from:oldString to:newString];
}

- (IBAction)changeValue:(id)sender {
    if (editorFlags.isEditable == NO)
        return;
    
    NSInteger row = [tableView rowForView:sender];
    if (row == -1)
        return;
    
    NSString *field = [fields objectAtIndex:row];
    NSString *oldValue = [publication valueOfField:field] ?: @"";
    NSString *value = [sender objectValue] ?: @"";
    
    if (([oldValue isInherited] && [NSString isEmptyAsComplexString:value]) || [value isInherited]) {
        [sender setObjectValue:oldValue];
    } else if (NO == [value isEqualAsComplexString:oldValue]) {
        [self recordChangingField:field toValue:value];
        // button should be update implicitly by the bibDidChange notification
    }
}

- (IBAction)changeCiteKey:(id)sender {
    if (editorFlags.isEditable == NO)
        return;
    
    NSString *newKey = [sender stringValue];
    NSString *oldKey = [publication citeKey];
    
    if ([newKey isEqualToString:oldKey] == NO) {
        [publication setCiteKey:newKey];
        
        [[self undoManager] setActionName:NSLocalizedString(@"Change Cite Key", @"Undo action name")];
        
        [self userChangedField:BDSKCiteKeyString from:oldKey to:newKey];
        
        [self updateCiteKeyDuplicateWarning];
        
    }
}

- (IBAction)tableButtonAction:(id)sender{
    id object = [sender representedObject];
    if ([object isKindOfClass:[NSURL class]])
        [[NSWorkspace sharedWorkspace] openURLWithDefaultApp:object];
    else if ([object isKindOfClass:[BDSKField class]])
        [self openParentItemForField:[(BDSKField *)object name]];
}

// these methods are for crossref interaction with the table
- (void)openParentItemForField:(NSString *)field{
    BibItem *parent = [publication crossrefParent];
    if (parent) {
        BDSKEditor *editor = [[self document] editPub:parent];
        if (field && [field isEqualToString:BDSKCrossrefString] == NO)
            [editor setKeyField:field];
    }
}

- (IBAction)selectCrossrefParentAction:(id)sender{
    [[self document] selectCrossrefParentForItem:publication];
}

- (IBAction)createNewPubUsingCrossrefAction:(id)sender{
    [[self document] createNewPubUsingCrossrefForItem:publication];
}

- (IBAction)showPersonDetail:(id)sender{
    NSInteger i = [authorTableView clickedRow];
    
    if(i == -1)
        NSBeep();
    else
        [[self document] showPerson:[self personAtIndex:i]];
}

- (IBAction)toggleSideBar:(id)sender {
    NSSplitViewItem *item = [[splitViewController splitViewItems] lastObject];
    NSTimeInterval duration = [NSAnimationContext defaultAnimationTimeInterval];
    
    if (duration > 0.0) {
        [NSAnimationContext runAnimationGroup:^(NSAnimationContext *context){
            [context setDuration:duration];
            [[item animator] setCollapsed:[item isCollapsed] == NO];
        }];
    } else {
        [item setCollapsed:[item isCollapsed] == NO];
    }
}

- (IBAction)toggleStatusBar:(id)sender {
	[[NSUserDefaults standardUserDefaults] setBool:[statusBar isVisible] == NO forKey:BDSKShowEditorStatusBarKey];
    [statusBar toggleBelowView:[splitViewController view] animate:sender != nil];
}

- (IBAction)editAction:(id)sender {
    [[authorTableView selectedRowIndexes] enumerateIndexesUsingBlock:^(NSUInteger i, BOOL *stop){
        [[self document] showPerson:[self personAtIndex:i]];
    }];
}

- (IBAction)printSelection:(id)sender {
    [[self document] printPublications:@[publication]];
}

- (IBAction)pasteAndMerge:(id)sender {
    BibItem *tempBI = [BibItem itemFromPasteboard:[NSPasteboard generalPasteboard] owner:[publication owner]];
    
    if (tempBI == nil) {
        NSBeep();
        return;
    }
    
    [self mergeWithPublication:tempBI];
}

#pragma mark Menus

- (void)fileView:(FVFileView *)aFileView willPopUpMenu:(NSMenu *)menu onIconAtIndex:(NSUInteger)anIndex {
    
    NSURL *theURL = anIndex == NSNotFound ? nil : [[publication objectInFilesAtIndex:anIndex] URL];
	NSMenuItem *item;
    NSInteger i = 0;
    
    if (theURL && [[aFileView selectionIndexes] count] <= 1) {
        i = [menu indexOfItemWithTag:FVOpenMenuItemTag];
        if (i != -1) {
            [menu insertItemWithTitle:NSLocalizedString(@"Open With", @"Menu item title")
                andSubmenuOfApplicationsForURL:theURL atIndex:++i];
            
            if ([theURL isFileURL]) {
                i = [menu indexOfItemWithTag:FVRevealMenuItemTag];
                item = [menu insertItemWithTitle:[NSLocalizedString(@"Skim Notes", @"Menu item title") stringByAppendingEllipsis]
                                          action:@selector(showNotesForLinkedFile:)
                                   keyEquivalent:@""
                                         atIndex:++i];
                [item setRepresentedObject:theURL];
                
                item = [menu insertItemWithTitle:[NSLocalizedString(@"Copy Skim Notes", @"Menu item title") stringByAppendingEllipsis]
                                          action:@selector(copyNotesForLinkedFile:)
                                   keyEquivalent:@""
                                         atIndex:++i];
                [item setRepresentedObject:theURL];
                
                if (editorFlags.isEditable) {
                    i = [menu indexOfItemWithTag:FVRemoveMenuItemTag];
                    item = [menu insertItemWithTitle:NSLocalizedString(@"AutoFile Linked File", @"Menu item title")
                                              action:@selector(consolidateLinkedFiles:)
                                       keyEquivalent:@""
                                             atIndex:++i];
                    [item setRepresentedObject:[NSNumber numberWithUnsignedInteger:anIndex]];
                    
                    item = [menu insertItemWithTitle:[NSLocalizedString(@"Replace File", @"Menu item title") stringByAppendingEllipsis]
                                              action:@selector(chooseLocalFile:)
                                       keyEquivalent:@""
                                             atIndex:++i];
                    [item setRepresentedObject:[NSNumber numberWithUnsignedInteger:anIndex]];

                }
            }
        } else if (editorFlags.isEditable) {
            i = [menu indexOfItemWithTag:FVRemoveMenuItemTag];
            item = [menu insertItemWithTitle:[NSLocalizedString(@"Replace URL", @"Menu item title") stringByAppendingEllipsis]
                                      action:@selector(chooseRemoteURL:)
                               keyEquivalent:@""
                                     atIndex:++i];
            [item setRepresentedObject:[NSNumber numberWithUnsignedInteger:anIndex]];
        }
    }
    
    if (editorFlags.isEditable) {
        NSIndexSet *selectedIndexes = [fileView selectionIndexes];
        if ([[[[publication files] objectsAtIndexes:selectedIndexes] valueForKey:@"isFileURL"] containsObject:@1]) {
            i = [menu indexOfItemWithTag:FVRemoveMenuItemTag];
            item = [menu insertItemWithTitle:NSLocalizedString(@"Move To Trash", @"Menu item title")
                                      action:@selector(trashLinkedFiles:)
                               keyEquivalent:@""
                                     atIndex:++i];
            [item setRepresentedObject:selectedIndexes];
        }
        
        [menu addItem:[NSMenuItem separatorItem]];
        
        item = [menu addItemWithTitle:[NSLocalizedString(@"Choose File", @"Menu item title") stringByAppendingEllipsis]
                               action:@selector(chooseLocalFile:)
                        keyEquivalent:@""];
        [item setRepresentedObject:[NSNumber numberWithUnsignedInteger:NSNotFound]];
        
        // get recent downloads (Tiger only) by searching the system downloads directory
        // should work for browsers other than Safari, if they use IC to get/set the download directory
        // don't create this in the delegate method; it needs to start working in the background
        [menu addItemWithTitle:NSLocalizedString(@"Link to Recent Download", @"Menu item title")
                  submenuTitle:@"recentDownloadsMenu"
               submenuDelegate:self];
        
        item = [menu addItemWithTitle:[NSLocalizedString(@"Choose URL", @"Menu item title") stringByAppendingEllipsis]
                               action:@selector(chooseRemoteURL:)
                        keyEquivalent:@""];
        [item setRepresentedObject:[NSNumber numberWithUnsignedInteger:NSNotFound]];
    }
}

- (NSArray *)safariDownloadHistory{
    static NSURL *downloadPlistURL = NULL;
    if(NULL == downloadPlistURL){
        NSString *downloadPlistFileName = [NSSearchPathForDirectoriesInDomains(NSLibraryDirectory, NSUserDomainMask, YES) lastObject];
        downloadPlistFileName = [downloadPlistFileName stringByAppendingPathComponent:@"Safari"];
        downloadPlistFileName = [downloadPlistFileName stringByAppendingPathComponent:@"Downloads.plist"];
        downloadPlistURL = [[NSURL alloc] initFileURLWithPath:downloadPlistFileName];
    }
    
    NSDictionary *theDictionary = [NSDictionary dictionaryWithContentsOfURL:downloadPlistURL error:NULL];
    
    if(nil == theDictionary)
        NSLog(@"failed to read Safari download property list %@ ", downloadPlistURL);
    
    return [theDictionary objectForKey:@"DownloadHistory"];
}

- (void)updateRecentDownloadsMenu:(NSMenu *)menu{
    [menu removeAllItems];
    
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        [[BDSKPersistentSearch sharedSearch] addRecentDownloadsQuery];
    });
    
    NSArray *paths = [[BDSKPersistentSearch sharedSearch] resultsForQuery:[BDSKPersistentSearch recentDownloadsQuery] attribute:(__bridge NSString *)kMDItemPath];
    NSMenuItem *item;
    
    for (NSString *filePath in paths) {
        item = [menu addItemWithTitle:[filePath lastPathComponent]
                               action:@selector(addLinkedFileFromMenuItem:)
                        keyEquivalent:@""];
        [item setRepresentedObject:[NSURL fileURLWithPath:filePath isDirectory:NO]];
        [item setImageAndSize:[[NSWorkspace sharedWorkspace] iconForFile:filePath]];
    }
    
    if ([menu numberOfItems] == 0) {
        [menu addItemWithTitle:NSLocalizedString(@"No Recent Downloads", @"Menu item title") action:NULL keyEquivalent:@""];
    }
}

- (void)updateContextMenu:(NSMenu *)menu {
    NSInteger row = [tableView clickedRow];
    NSInteger column = [tableView clickedColumn];
    if (row != -1 && column == 0 && editorFlags.isEditable) {
        [menu removeAllItems];
        [menu addItemsFromMenu:contextMenu];
        
        // kick out every item we won't need:
        NSInteger i = [menu numberOfItems];
        BOOL wasSeparator = YES;
        
        while (--i >= 0) {
            NSMenuItem *item = [menu itemAtIndex:i];
            if (([item isSeparatorItem] == NO && [self validateMenuItem:item] == NO) || ((wasSeparator || i == 0) && [item isSeparatorItem]))
                [menu removeItem:item];
            else
                wasSeparator = [item isSeparatorItem];
        }
        while ([menu numberOfItems] > 0 && [(NSMenuItem*)[menu itemAtIndex:0] isSeparatorItem])	
            [menu removeItemAtIndex:0];
    }
}

- (void)menuNeedsUpdate:(NSMenu *)menu{
    NSString *menuTitle = [menu title];
    if([menuTitle isEqualToString:@"recentDownloadsMenu"])
        [self updateRecentDownloadsMenu:menu];
    else if (menu == [tableView menu])
        [self updateContextMenu:menu];
}

// prevents the menus from being updated just to look for key equivalents
- (BOOL)menuHasKeyEquivalent:(NSMenu *)menu forEvent:(NSEvent *)event target:(id *)target action:(SEL *)action{
    return NO;
}

- (BOOL)validateMenuItem:(NSMenuItem *)menuItem{
    
    SEL theAction = [menuItem action];
    
	if (theAction == @selector(copy:)) {
		return (editorFlags.isEditable && [[publication localFiles] count]);
	}
	else if (theAction == @selector(copyAsAction:)) {
        if ([[NSUserDefaults standardUserDefaults] boolForKey:BDSKUsesTeXKey])
            return YES;
        BDSKDragCopyType copyType = [menuItem tag];
        return (copyType != BDSKDragCopyPDF && copyType != BDSKDragCopyRTF && copyType != BDSKDragCopyLaTeX && copyType != BDSKDragCopyLTB);
	}
    else if (theAction == @selector(generateCiteKey:)) {
		return editorFlags.isEditable;
	}
	else if (theAction == @selector(consolidateLinkedFiles:)) {
        if (editorFlags.isEditable == NO)
            return NO;
        else if ([menuItem representedObject])
            return YES;
        else if ([[NSUserDefaults standardUserDefaults] boolForKey:BDSKUseLocalUrlAndUrlKey])
            return nil != [publication localFileURLForField:BDSKLocalUrlString];
        else
            return [[publication localFiles] count] > 0;
	}
	else if (theAction == @selector(duplicateTitleToBooktitle:)) {
		return (editorFlags.isEditable && ![NSString isEmptyString:[publication valueOfField:BDSKTitleString]]);
	}
	else if (theAction == @selector(selectCrossrefParentAction:)) {
        return ([NSString isEmptyString:[publication valueOfField:BDSKCrossrefString inherit:NO]] == NO);
	}
	else if (theAction == @selector(createNewPubUsingCrossrefAction:)) {
        return (editorFlags.isEditable && [NSString isEmptyString:[publication valueOfField:BDSKCrossrefString inherit:NO]]);
	}
	else if (theAction == @selector(openLinkedFile:) ||
             theAction == @selector(revealLinkedFile:) ||
             theAction == @selector(showNotesForLinkedFile:) ||
             theAction == @selector(copyNotesForLinkedFile:) ||
             theAction == @selector(previewAction:)) {
        if ([menuItem representedObject] != nil)
            return YES;
        else if ([[NSUserDefaults standardUserDefaults] boolForKey:BDSKUseLocalUrlAndUrlKey])
            return [publication localFileURLForField:BDSKLocalUrlString] != nil;
        else
            return [[publication localFiles] count] > 0;
	}
    else if (theAction == @selector(openLinkedURL:)) {
        if ([menuItem representedObject] != nil)
            return YES;
        else if ([[NSUserDefaults standardUserDefaults] boolForKey:BDSKUseLocalUrlAndUrlKey])
            return [publication remoteURLForField:BDSKUrlString] != nil;
        else
            return [[publication remoteURLs] count] > 0;
	}
    else if (theAction == @selector(downloadRemoteURL:)) {
        if ([[NSUserDefaults standardUserDefaults] boolForKey:BDSKUseLocalUrlAndUrlKey]) {
            return [publication canDownloadURLForField:BDSKUrlString];
        } else {
            for (BDSKLinkedFile *file in [publication remoteURLs]) {
                if ([publication canDownloadLinkedFile:file])
                    return YES;
            }
            return NO;
        }
    }
    else if (theAction == @selector(editSelectedFieldAsRawBibTeX:)) {
        if (editorFlags.isEditable == NO)
            return NO;
        NSInteger row = [tableView editedTextRow];
		return (row != -1 && [tableCellFormatter editAsComplexString] == NO && 
                [[fields objectAtIndex:row] isEqualToString:BDSKCrossrefString] == NO && [[fields objectAtIndex:row] isCitationField] == NO);
    }
	else if (theAction == @selector(toggleSideBar:)) {
		if ([[[splitViewController splitViewItems] lastObject] isCollapsed])
            [menuItem setTitle:NSLocalizedString(@"Show Sidebar", @"Menu item title")];
        else
            [menuItem setTitle:NSLocalizedString(@"Hide Sidebar", @"Menu item title")];
        return YES;
	}
	else if (theAction == @selector(toggleStatusBar:)) {
		if ([statusBar isVisible])
            [menuItem setTitle:NSLocalizedString(@"Hide Status Bar", @"Menu item title")];
        else
            [menuItem setTitle:NSLocalizedString(@"Show Status Bar", @"Menu item title")];
        return YES;
	}
	else if (theAction == @selector(editAction:)) {
        return [[self window] firstResponder] == authorTableView && [authorTableView numberOfSelectedRows] > 0;
    }
    else if (theAction == @selector(raiseAddField:) || 
             theAction == @selector(raiseChangeFieldName:) ||
             theAction == @selector(chooseLocalFile:) || 
             theAction == @selector(chooseRemoteURL:) || 
             theAction == @selector(addLinkedFileFromMenuItem:) || 
             theAction == @selector(addLinkedURLFromMenuItem:)) {
        return editorFlags.isEditable;
    }
    else if (theAction == @selector(raiseDelField:)) {
        return editorFlags.isEditable && [customFieldRows count];
    }
    else if (theAction == @selector(pasteAndMerge:)) {
        return [BibItem canReadItemFromPasteboard:[NSPasteboard generalPasteboard]];
    }
    
	return YES;
}

#pragma mark FVFileView support

- (NSUInteger)numberOfURLsInFileView:(FVFileView *)aFileView { return [publication countOfFiles]; }

- (NSURL *)fileView:(FVFileView *)aFileView URLAtIndex:(NSUInteger)idx;
{
    return [[publication objectInFilesAtIndex:idx] displayURL];
}

- (BOOL)fileView:(FVFileView *)aFileView moveURLsAtIndexes:(NSIndexSet *)aSet toIndex:(NSUInteger)anIndex forDrop:(id <NSDraggingInfo>)info dropOperation:(FVDropOperation)operation;
{
    BDSKASSERT(anIndex != NSNotFound);
    anIndex -= [aSet countOfIndexesInRange:NSMakeRange(0, anIndex)];
    [publication moveFilesAtIndexes:aSet toIndexes:[NSIndexSet indexSetWithIndexesInRange:NSMakeRange(anIndex, [aSet count])]];
    return YES;
}

- (BOOL)fileView:(FVFileView *)fileView replaceURLAtIndex:(NSUInteger)anIndex withURL:(NSURL *)newURL forDrop:(id <NSDraggingInfo>)info dropOperation:(FVDropOperation)operation;
{
    BDSKLinkedFile *aFile = [BDSKLinkedFile linkedFileWithURL:newURL delegate:publication];
    if (aFile == nil)
        return NO;
    NSURL *oldURL = [[publication objectInFilesAtIndex:anIndex] URL];
    [publication replaceObjectInFilesAtIndex:anIndex withObject:aFile];
    if (oldURL)
        [[self document] userRemovedURL:oldURL forPublication:publication];
    [[self document] userAddedURL:newURL forPublication:publication];
    if ((info == nil || ([NSEvent standardModifierFlags] & NSEventModifierFlagCommand) == 0) && [aFile isFile] && [publication autoFileLinkedFile:aFile])
        [self updateStatusForAutoGenerate:BDSKAutoFiled];
    return YES;
}

- (BOOL)fileView:(FVFileView *)aFileView insertURLs:(NSArray *)absoluteURLs atIndexes:(NSIndexSet *)aSet forDrop:(id <NSDraggingInfo>)info dropOperation:(FVDropOperation)operation;
{
    NSMutableArray *files = [NSMutableArray array];
    
    for (NSURL *aURL in absoluteURLs) {
        BDSKLinkedFile *aFile = [BDSKLinkedFile linkedFileWithURL:aURL delegate:publication];
        if (aFile == nil) {
            NSBeep();
            return NO;
        }
        [files addObject:aFile];
    }
    
    [publication insertFiles:files atIndexes:aSet];
    
    for (NSURL *aURL in absoluteURLs)
        [[self document] userAddedURL:aURL forPublication:publication];
    
    BDSKAutoGenerateStatus mask = 0;
    
    if (info == nil || ([NSEvent standardModifierFlags] & NSEventModifierFlagCommand) == 0) {
        for (BDSKLinkedFile *aFile in files) {
            if ([aFile isFile] && [publication autoFileLinkedFile:aFile])
                mask |= BDSKAutoFiled;
        }
    }
    
    [self updateStatusForAutoGenerate:mask];
    return YES;
}

- (BOOL)fileView:(FVFileView *)fileView deleteURLsAtIndexes:(NSIndexSet *)indexSet;
{
    NSInteger moveToTrash = [[NSUserDefaults standardUserDefaults] boolForKey:BDSKAskToTrashFilesKey] ? BDSKMoveToTrashAsk : BDSKMoveToTrashNo;
    [self deleteURLsAtIndexes:indexSet moveToTrash:moveToTrash];
    return YES;
}

- (BOOL)fileView:(FVFileView *)aFileView shouldOpenURL:(NSURL *)aURL {
    return [[NSWorkspace sharedWorkspace] openURLWithDefaultApp:aURL] == NO;
}

- (NSDragOperation)fileView:(FVFileView *)aFileView validateDrop:(id <NSDraggingInfo>)info proposedIndex:(NSUInteger)anIndex proposedDropOperation:(FVDropOperation)dropOperation proposedDragOperation:(NSDragOperation)dragOperation {
    NSDragOperation dragOp = dragOperation;
    if ([[info draggingSource] isEqual:fileView] && dropOperation == FVDropOn && dragOperation != NSDragOperationCopy) {
        // redirect local drop on icon and drop on view
        NSIndexSet *dragIndexes = [fileView selectionIndexes];
        NSUInteger firstIndex = [dragIndexes firstIndex], endIndex = [dragIndexes lastIndex] + 1, count = [publication countOfFiles];
        if (anIndex == NSNotFound)
            anIndex = count;
        // if we're dragging a continuous range, don't move when we drop on that range
        if ([dragIndexes count] != endIndex - firstIndex || anIndex < firstIndex || anIndex > endIndex) {
            dragOp = NSDragOperationMove;
            if (anIndex == count) // note that the count must be > 0, or we wouldn't have a local drag
                [fileView setDropIndex:count - 1 dropOperation:FVDropAfter];
            else
                [fileView setDropIndex:anIndex dropOperation:FVDropBefore];
        }
    } else if (dragOperation == NSDragOperationLink && ([NSEvent standardModifierFlags] & NSEventModifierFlagCommand) == 0) {
        dragOp = NSDragOperationGeneric;
    }
    return dragOp;
}

- (BOOL)fileView:(FVFileView *)aFileView shouldDownloadURL:(NSURL *)aURL atIndex:(NSUInteger)anIndex replace:(BOOL)replace {
    BDSKLinkedFile *file = [publication objectInFilesAtIndex:anIndex];
    if ([publication canDownloadLinkedFile:file])
        [publication downloadLinkedFile:file options:replace ? BDSKDownloadReplace : BDSKDownloadDefault];
    return NO;
}

- (void)deleteURLsAtIndexes:(NSIndexSet *)indexSet moveToTrash:(BDSKMoveToTrashOption)moveToTrash{
    NSMutableArray *URLs = [NSMutableArray array];
    NSMutableArray *fileURLs = moveToTrash == BDSKMoveToTrashNo ? nil : [NSMutableArray array];
    [indexSet enumerateIndexesUsingBlock:^(NSUInteger idx, BOOL *stop){
        NSURL *aURL = [[publication objectInFilesAtIndex:idx] URL];
        if (aURL)
            [URLs addObject:aURL];
        if ([aURL isFileURL])
            [fileURLs addObject:aURL];
    }];
    [publication removeFilesAtIndexes:indexSet];
    for (NSURL *aURL in URLs)
        [[self document] userRemovedURL:aURL forPublication:publication];
    if ([fileURLs count]) {
        if (moveToTrash == BDSKMoveToTrashYes) {
            [[NSWorkspace sharedWorkspace] recycleURLs:fileURLs completionHandler:nil];
        } else if (moveToTrash == BDSKMoveToTrashAsk) {
            NSAlert *alert = [[NSAlert alloc] init];
            [alert setMessageText:NSLocalizedString(@"Move Files to Trash?", @"Message in alert dialog when deleting a file")];
            [alert setInformativeText:NSLocalizedString(@"Do you want to move the removed files to the trash?", @"Informative text in alert dialog")];
            [alert addButtonWithTitle:NSLocalizedString(@"No", @"Button title")];
            [alert addButtonWithTitle:NSLocalizedString(@"Yes", @"Button title")];
            [alert setShowsSuppressionButton:YES];
            [alert beginSheetModalForWindow:[self window] completionHandler:^(NSModalResponse returnCode){
                if (alert && [[alert suppressionButton] state] == NSControlStateValueOn)
                    [[NSUserDefaults standardUserDefaults] setBool:NO forKey:BDSKAskToTrashFilesKey];
                if (returnCode == NSAlertSecondButtonReturn)
                    [[NSWorkspace sharedWorkspace] recycleURLs:fileURLs completionHandler:nil];
            }];
        }
    }
}

#pragma mark KVO

- (void)observeValueForKeyPath:(NSString *)keyPath ofObject:(id)object change:(NSDictionary *)change context:(void *)context {
    if (context == &BDSKEditorObservationContext) {
        [[NSUserDefaults standardUserDefaults] setInteger:[fileView displayMode] forKey:BDSKEditorFileViewDisplayModeKey];
        [[NSUserDefaults standardUserDefaults] setDouble:[fileView iconScale] forKey:BDSKEditorFileViewIconScaleKey];
    } else {
        [super observeValueForKeyPath:keyPath ofObject:object change:change context:context];
    }
}

#pragma mark People

- (NSInteger)numberOfPersons {
    NSArray *allArrays = [[publication people] allValues];
    NSUInteger count = 0, i = [allArrays count];
    
    while(i--)
        count += [[allArrays objectAtIndex:i] count];
    
    return count;
}

- (BibAuthor *)personAtIndex:(NSUInteger)anIndex {
    return [[self persons] objectAtIndex:anIndex];
}

- (NSArray *)persons {
    NSMutableArray *array = [NSMutableArray array];
    
    for (NSArray *arr in [[publication people] allValues])
        [array addObjectsFromArray:arr];
    [array sortUsingSelector:@selector(sortCompare:)];
    
    return array;
}

#pragma mark Quick Look support

- (void)previewURLs:(NSArray *)theURLs {
    if ([theURLs count] == 0) {
        [self stopPreviewing];
    } else {
        if (editorFlags.controllingQLPreviewPanel) {
            [[QLPreviewPanel sharedPreviewPanel] reloadData];
            [[QLPreviewPanel sharedPreviewPanel] refreshCurrentPreviewItem];
        } else {
            // the QL preview panel uses the responder chain, so make sure a file view does not steal it from us
            if ([[[self window] firstResponder] isEqual:fileView]) {
                [[self window] makeFirstResponder:[self window]]; 
                if ([[QLPreviewPanel sharedPreviewPanel] isVisible])
                    [[QLPreviewPanel sharedPreviewPanel] updateController];
            }
            [[QLPreviewPanel sharedPreviewPanel] makeKeyAndOrderFront:nil];
        }
    }
}

- (void)stopPreviewing {
    if (editorFlags.controllingQLPreviewPanel) {
        [[QLPreviewPanel sharedPreviewPanel] orderOut:nil];
        [[QLPreviewPanel sharedPreviewPanel] setDataSource:nil];
        [[QLPreviewPanel sharedPreviewPanel] setDelegate:nil];
    }
}

- (void)updatePreviewing {
    if (editorFlags.controllingQLPreviewPanel) {
        NSArray *theURLs = [publication valueForKeyPath:@"localFiles.URL"];
        if ([theURLs count] == 0)
            theURLs = [publication valueForKeyPath:@"remoteURLs.URL"];
        [self previewURLs:theURLs];
    }
}

- (BOOL)acceptsPreviewPanelControl:(QLPreviewPanel *)panel {
    return YES;
}

- (void)beginPreviewPanelControl:(QLPreviewPanel *)panel {
    editorFlags.controllingQLPreviewPanel = YES;
    [[QLPreviewPanel sharedPreviewPanel] setDataSource:self];
    [[QLPreviewPanel sharedPreviewPanel] setDelegate:self];
    [[QLPreviewPanel sharedPreviewPanel] reloadData];    
}

- (void)endPreviewPanelControl:(QLPreviewPanel *)panel {
    editorFlags.controllingQLPreviewPanel = NO;
    [[QLPreviewPanel sharedPreviewPanel] setDataSource:nil];
    [[QLPreviewPanel sharedPreviewPanel] setDelegate:nil];
}

- (NSInteger)numberOfPreviewItemsInPreviewPanel:(QLPreviewPanel *)panel {
    return [[publication localFiles] count] ?: [[publication remoteURLs] count];
}

- (id <QLPreviewItem>)previewPanel:(QLPreviewPanel *)panel previewItemAtIndex:(NSInteger)idx {
    NSArray *files = [publication localFiles];
    if ([files count] == 0)
        files = [publication remoteURLs];
    return [[files objectAtIndex:idx] URL];
}

- (BOOL)previewPanel:(QLPreviewPanel *)panel handleEvent:(NSEvent *)event {
    if ([event type] == NSEventTypeKeyDown && [[[self window] firstResponder] respondsToSelector:@selector(keyDown:)]) {
        [[[self window] firstResponder] keyDown:event];
        return YES;
    }
    return NO;
}

#pragma mark Key field

- (NSString *)keyField{
    NSString *keyField = nil;
    NSString *tabId = [[tabView selectedTabViewItem] identifier];
    if ([tabId isEqualToString:BDSKBibtexString]) {
        id firstResponder = [[self window] firstResponder];
        if ([firstResponder isKindOfClass:[NSText class]] && [firstResponder isFieldEditor])
            firstResponder = [firstResponder delegate];
        if ([firstResponder isKindOfClass:[NSControl class]] == NO) {
            keyField = nil;
        } else if ([firstResponder isDescendantOf:collectionView]) {
            keyField = [[firstResponder cell] representedObject];
        } else if (firstResponder == citeKeyField) {
            keyField = BDSKCiteKeyString;
        } else if (firstResponder == bibTypeButton) {
            keyField = BDSKPubTypeString;
        } else {
            NSInteger row = [tableView rowForView:firstResponder];
            if (row != -1)
                keyField = [fields objectAtIndex:row];
        }
    } else {
        keyField = tabId;
    }
    return keyField;
}

- (void)setKeyField:(NSString *)fieldName{
    if([NSString isEmptyString:fieldName]){
        return;
    }else if([fieldName isNoteField]){
        [tabView selectTabViewItemWithIdentifier:fieldName];
    }else{
        [tabView selectTabViewItemWithIdentifier:BDSKBibtexString];
        if([fieldName isEqualToString:BDSKPubTypeString]){
            [[self window] makeFirstResponder:bibTypeButton];
        }else if([fieldName isEqualToString:BDSKCiteKeyString]){
            [citeKeyField selectText:nil];
        }else if([fieldName isIntegerField]){
            NSUInteger idx = [[collectionView content] indexOfObject:fieldName];
            if (idx != NSNotFound)
                [[self window] makeFirstResponder:[(BDSKEditorCollectionViewItem *)[collectionView itemAtIndex:idx] button]];
        }else{
            [self editTextFieldAtRow:NSNotFound forField:fieldName selection:nil];
        }
    }
}

#pragma mark Text Change handling

- (IBAction)editSelectedFieldAsRawBibTeX:(id)sender{
	NSInteger row = [tableView editedTextRow];
    // this should never happen
	if (row == -1 || [tableCellFormatter editAsComplexString] ||
        [[fields objectAtIndex:row] isEqualToString:BDSKCrossrefString] || [[fields objectAtIndex:row] isCitationField])
		return;
    if (NO == [[self window] makeFirstResponder:nil]) {
        NSBeep();
        return;
    }
    [tableCellFormatter setEditAsComplexString:YES];
    [self editTextFieldAtRow:row forField:nil selection:nil];
}

// this is called when the user actually starts editing
- (BOOL)control:(NSControl *)control textShouldBeginEditing:(NSText *)fieldEditor{
    if (editorFlags.isEditable == NO) {
        // should never reach this
        return NO;
    }
    
    NSInteger row = [tableView rowForView:control];
    if (row != -1) {
        // check if we're editing an inherited field
        NSString *field = [fields objectAtIndex:row];
        NSString *value = [publication valueOfField:field];
        
        if ([value isInherited] &&
            [[NSUserDefaults standardUserDefaults] boolForKey:BDSKWarnOnEditInheritedKey]) {
            NSAlert *alert = [[NSAlert alloc] init];
            [alert setMessageText:NSLocalizedString(@"Inherited Value", @"Message in alert dialog when trying to edit inherited value")];
            [alert setInformativeText:NSLocalizedString(@"The value was inherited from the item linked to by the Crossref field. Do you want to overwrite the inherited value?", @"Informative text in alert dialog")];
            [alert addButtonWithTitle:NSLocalizedString(@"OK", @"Button title")];
            [alert addButtonWithTitle:NSLocalizedString(@"Edit Parent", @"Button title")];
            [alert addButtonWithTitle:NSLocalizedString(@"Cancel", @"Button title")];
            [alert setShowsSuppressionButton:YES];
            
            NSInteger rv = [alert runModal];
            
            if ([[alert suppressionButton] state] == NSControlStateValueOn)
                [[NSUserDefaults standardUserDefaults] setBool:NO forKey:BDSKWarnOnEditInheritedKey];
            
            if (rv == NSAlertThirdButtonReturn) {
                return NO;
            } else if (rv == NSAlertSecondButtonReturn) {
                [self openParentItemForField:field];
                return NO;
            }
        }
    }
    return YES;
}

- (void)controlTextDidBeginEditing:(NSNotification *)note {
    [self setEditing:YES];
}

// send by the formatter when validation failed
- (void)control:(NSControl *)control didFailToValidatePartialString:(NSString *)string errorDescription:(NSString *)error{
    // Don't show an annoying warning. This fails only when invalid cite key characters are used, which are simply removed by the formatter.
}

- (BOOL)control:(NSControl *)control didFailToFormatString:(NSString *)aString errorDescription:(NSString *)errorString error:(NSError **)error {
    if (editorFlags.isEditable == NO)
        return YES;
    
    if (error == NULL)
        return NO;
    
    NSError *err = nil;
    
    if (nil == errorString) {
        // shouldn't get here
        err = [NSError localErrorWithCode:kBDSKFailedToCommit localizedDescription:NSLocalizedString(@"Invalid Value", @"Message in alert dialog when entering an invalid value")];
        NSLog(@"%@:%d formatter failed for unknown reason", __FILENAMEASNSSTRING__, __LINE__);
    } else if (control == citeKeyField) {
        // !!! may have to revisit this with strict invalid keys?
        // this may occur if the cite key formatter fails to format
        err = [NSError localErrorWithCode:kBDSKFailedToCommit localizedDescription:NSLocalizedString(@"Invalid Cite Key", @"Message in alert dialog when enetring invalid cite key") localizedRecoverySuggestion:errorString];
        
    } else {
        
        NSFormatter *formatter = [(NSTextField *)control formatter];
        if (formatter == crossrefFormatter) {
            // this may occur if the cite key formatter fails to format
            err = [NSError localErrorWithCode:kBDSKFailedToCommit localizedDescription:NSLocalizedString(@"Invalid Crossref Key", @"Message in alert dialog when entering invalid Crossref key") localizedRecoverySuggestion:errorString];
        } else if (formatter == citationFormatter) {
            // this may occur if the citation formatter fails to format
            err = [NSError localErrorWithCode:kBDSKFailedToCommit localizedDescription:NSLocalizedString(@"Invalid Citation Key", @"Message in alert dialog when entering invalid Crossref key") localizedRecoverySuggestion:errorString];
        } else if (formatter != tableCellFormatter) {
            // shouldn't get here
            err = [NSError localErrorWithCode:kBDSKFailedToCommit localizedDescription:NSLocalizedString(@"Invalid Value", @"Message in alert dialog when entering an invalid value") localizedRecoverySuggestion:errorString];
            NSLog(@"%@:%d unidentified formatter failed", __FILENAMEASNSSTRING__, __LINE__);
        } else if (NO == [tableCellFormatter editAsComplexString]) {
            // this is a simple string, an error means that there are unbalanced braces
            err = [NSError localErrorWithCode:kBDSKFailedToCommit localizedDescription:NSLocalizedString(@"Invalid Value", @"Message in alert dialog when entering an invalid value") localizedRecoverySuggestion:NSLocalizedString(@"The value you entered contains unbalanced braces and cannot be saved.", @"Informative text in alert dialog")];
        } else {
            err = [NSError localErrorWithCode:kBDSKComplexStringError localizedDescription:NSLocalizedString(@"Invalid Value", @"Message in alert dialog when entering an invalid value") localizedRecoverySuggestion:errorString];
        }
    }
    
    *error = err;
    
    return NO;
}

// send by the formatter when formatting in getObjectValue... failed
- (BOOL)control:(NSControl *)control didFailToFormatString:(NSString *)aString errorDescription:(NSString *)error{
    if (editorFlags.isEditable == NO)
        return YES;
    
    NSError *err = nil;
    BOOL isValid = [self control:control didFailToFormatString:aString errorDescription:error error:&err];
    
    if (isValid == NO) {
        if ([err code] != kBDSKComplexStringError)
            [self presentError:err modalForWindow:[self window] delegate:nil didPresentSelector:NULL contextInfo:NULL];
        else
            NSBeep();
    }
    
    return isValid;
}

- (BOOL)attemptRecoveryFromError:(NSError *)error optionIndex:(NSUInteger)recoveryOptionIndex {
    if (recoveryOptionIndex == 0) {
        NSText *text = [citeKeyField currentEditor];
        if (text) {
            // user said to remove fragile characters
            NSCharacterSet *invalidSet = [[BDSKTypeManager sharedManager] fragileCiteKeyCharacterSet];
            [citeKeyField setStringValue:[[text string] stringByReplacingCharactersInSet:invalidSet withString:@""]];
        }
    }
    return recoveryOptionIndex == 1;
}

- (BOOL)control:(NSControl *)control isValidObject:(id)obj error:(NSError **)error {
    if (editorFlags.isEditable == NO)
        return YES;
    
    BOOL isValid = YES;
    
    if (control == citeKeyField) {
        
        // check whether we won't crossref to the new citekey
        BDSKCrossrefError errorCode = [publication canSetCiteKey:obj];
        if (errorCode != BDSKNoCrossrefError) {
            isValid = NO;
            if (error) {
                NSString *message = nil;
                if (errorCode == BDSKSelfCrossrefError)
                    message = NSLocalizedString(@"An item cannot cross reference to itself.", @"Informative text in alert dialog");
                else // shouldn't happen
                    message = NSLocalizedString(@"Cannot set this cite key as this would lead to a crossreff chain.", @"Informative text in alert dialog");
                
                NSError *err = [NSError localErrorWithCode:kBDSKFailedToCommit localizedDescription:NSLocalizedString(@"Invalid Value", @"Message in alert dialog when entering an invalid value") localizedRecoverySuggestion:message];
                *error = err;
            }
        } else if (editorFlags.allowFragileCharacters == NO) {
            NSCharacterSet *invalidSet = [[BDSKTypeManager sharedManager] fragileCiteKeyCharacterSet];
            NSRange r = [obj rangeOfCharacterFromSet:invalidSet];
            
            // check for fragile invalid characters, as the formatter doesn't do this
            if (r.location != NSNotFound) {
                
                isValid = NO;
                if (error) {
                    BOOL allowRecovery = editorFlags.rejectFragileCharacters == NO && BDSKNoCrossrefError == [publication canSetCiteKey:[obj stringByReplacingCharactersInSet:invalidSet withString:@""]];
                    
                    NSMutableDictionary *userInfo = [NSMutableDictionary dictionary];
                    [userInfo setValue:NSLocalizedString(@"Invalid Value", @"Message in alert dialog when entering an invalid value") forKey:NSLocalizedDescriptionKey];
                    if (allowRecovery) {
                        [userInfo setValue:NSLocalizedString(@"The cite key you entered contains characters that could be invalid in TeX. Do you want to keep them or remove them?", @"Informative text in alert dialog") forKey:NSLocalizedRecoverySuggestionErrorKey];
                        [userInfo setValue:self forKey:NSRecoveryAttempterErrorKey];
                        [userInfo setValue:@[NSLocalizedString(@"Remove", @"Button title"), NSLocalizedString(@"Keep", @"Button title")] forKey:NSLocalizedRecoveryOptionsErrorKey];
                    } else {
                        [userInfo setValue:NSLocalizedString(@"The cite key you entered contains characters that could be invalid in TeX.", @"Informative text in alert dialog") forKey:NSLocalizedRecoverySuggestionErrorKey];
                    }
                    NSError *err = [NSError localErrorWithCode:kBDSKFailedToCommit userInfo:userInfo];
                    *error = err;
                }
                
            }
        }
        
    } else {
        
        NSInteger row = [tableView rowForView:control];
        if (row != -1 && [[fields objectAtIndex:row] isEqualToString:BDSKCrossrefString] && [NSString isEmptyString:obj] == NO) {
            NSString *message = nil;
            
            // check whether we won't get a crossref chain
            BDSKCrossrefError errorCode = [publication canSetCrossref:obj];
            if (errorCode != BDSKNoCrossrefError) {
                isValid = NO;
                if (error) {
                    if (errorCode == BDSKSelfCrossrefError)
                        message = NSLocalizedString(@"An item cannot cross reference to itself.", @"Informative text in alert dialog");
                    else if (errorCode == BDSKChainCrossrefError)
                        message = NSLocalizedString(@"Cannot cross reference to an item that has the Crossref field set.", @"Informative text in alert dialog");
                    else if (errorCode == BDSKIsCrossreffedCrossrefError)
                        message = NSLocalizedString(@"Cannot set the Crossref field, as the current item is cross referenced.", @"Informative text in alert dialog");
                    
                    NSError *err = [NSError localErrorWithCode:kBDSKFailedToCommit localizedDescription:NSLocalizedString(@"Invalid Crossref Value", @"Message in alert dialog when entering an invalid Crossref key") localizedRecoverySuggestion:message];
                    *error = err;
                }
            }
        }
    }
    
    return isValid;
}

- (BOOL)control:(NSControl *)control isValidObject:(id)obj {
    NSError *err = nil;
    BOOL isValid = [self control:control isValidObject:obj error:&err];
    
    if (isValid)
        return YES;
    
    if ([err localizedRecoveryOptions])
        isValid = [self presentError:err];
    else
        [self presentError:err modalForWindow:[self window] delegate:nil didPresentSelector:NULL contextInfo:NULL];
    return isValid;
}

- (void)controlTextDidEndEditing:(NSNotification *)notification{
    [self setEditing:NO];
	
    if ([tableView rowForView:[notification object]] != -1)
        [tableCellFormatter setEditAsComplexString:NO];
}

- (BOOL)control:(NSControl *)control textView:(NSTextView *)textView doCommandBySelector:(SEL)commandSelector {
    NSInteger row = [tableView rowForView:control];
    BOOL removable = [customFieldRows containsIndex:row];
    if (commandSelector == @selector(cancelOperation:)) {
        [control abortEditing];
        if (row != -1)
            // controlTextDidEndEditing: is not called when calling abortEditing
            [tableCellFormatter setEditAsComplexString:NO];
        [self setEditing:NO];
        return YES;
    } else if (row == -1) {
        return NO;
    } else if (commandSelector == @selector(insertTab:)) {
        if (++row == [tableView numberOfRows]) {
            [[self window] selectKeyViewFollowingView:tableView];
            return YES;
        }
    } else if (commandSelector == @selector(insertBacktab:)) {
        if (--row == -1) {
            [[self window] selectKeyViewPrecedingView:[tableView enclosingScrollView]];
            return YES;
        }
    } else if (commandSelector != @selector(insertNewline:)) {
        return NO;
    }
    if (removable == NO || editorFlags.isEditing == NO || [[[control currentEditor] string] length] > 0) {
        [self editTextFieldAtRow:row forField:nil selection:nil];
    } else {
        // ending the edit may remove the row, which could lead to an invalid row selection
        NSString *field = [fields objectAtIndex:row];
        if ([[self window] makeFirstResponder:[self window]])
            [self editTextFieldAtRow:row forField:field selection:nil];
    }
    return YES;
}


#pragma mark annote/abstract/rss

- (void)textDidBeginEditing:(NSNotification *)aNotification{
	currentEditedView = [aNotification object];
    
    [publication setEditedField:[currentEditedView identifier]];
    [publication setEditedValue:[[currentEditedView textStorage] mutableString]];
    
    [self setEditing:YES];
}

- (void)textDidChange:(NSNotification *)aNotification{
    if (currentEditedView == nil)
        return;
    
    editorFlags.ignoreFieldChange = YES;
    NSDictionary *notifInfo = @{BDSKBibItemKeyKey: [currentEditedView identifier]};
    [[NSNotificationCenter defaultCenter] postNotificationName:BDSKBibItemChangedNotification
                                                       object:publication
                                                     userInfo:notifInfo];
    editorFlags.ignoreFieldChange = NO;
}

// Clear all the undo actions when changing tab items, just in case; otherwise we
// crash if you edit in one view, switch tabs, switch back to the previous view and hit undo.
// We can't use textDidEndEditing, since just switching tabs doesn't change first responder.
- (void)tabView:(NSTabView *)tabView willSelectTabViewItem:(NSTabViewItem *)tabViewItem{
    [textViewUndoManager removeAllActions];
}

- (BOOL)tabView:(NSTabView *)tabView shouldSelectTabViewItem:(NSTabViewItem *)tabViewItem{
    return [self commitEditing];
}

- (BOOL)textShouldEndEditing:(NSText *)aTextObject error:(NSError **)error{
    BDSKASSERT(aTextObject == currentEditedView);
    BOOL isValid = [[currentEditedView string] isStringTeXQuotingBalancedWithBraces:YES connected:NO];
    if (isValid == NO && error) {
        NSError *err = [NSError localErrorWithCode:kBDSKFailedToCommit localizedDescription:NSLocalizedString(@"Invalid Value", @"Message in alert dialog when entering an invalid value") localizedRecoverySuggestion:NSLocalizedString(@"The value you entered contains unbalanced braces and cannot be saved.", @"Informative text in alert dialog")];
        *error = err;
    }
    return isValid;
}

- (BOOL)textShouldEndEditing:(NSText *)aTextObject {
    BDSKASSERT(aTextObject == currentEditedView);
    BOOL isValid = YES;
    if (aTextObject == currentEditedView) {
        NSError *error = nil;
        isValid = [self textShouldEndEditing:aTextObject error:&error];
        if (isValid == NO)
            [self presentError:error modalForWindow:[self window] delegate:nil didPresentSelector:NULL contextInfo:NULL];
    }
    return isValid;
}

// sent by the textViews
- (void)textDidEndEditing:(NSNotification *)aNotification{
    [self setEditing:NO];
    
    if (currentEditedView == nil)
        return;
    
    NSParameterAssert([[currentEditedView string] isStringTeXQuotingBalancedWithBraces:YES connected:NO]);
    
    [publication setEditedField:nil];
    [publication setEditedValue:nil];
    
    NSString *field = [currentEditedView identifier];
    NSString *oldValue = [publication valueOfField:field inherit:NO];
    NSString *value = [currentEditedView string];
    
    editorFlags.ignoreFieldChange = YES;
    if (NO == [value isEqualAsComplexString:oldValue]) {
        NSString *actionName = nil;
        if (currentEditedView == notesView)
            actionName = NSLocalizedString(@"Edit Annotation",@"Undo action name");
        else if(currentEditedView == abstractView)
            actionName = NSLocalizedString(@"Edit Abstract",@"Undo action name");
        else if(currentEditedView == rssDescriptionView)
            actionName = NSLocalizedString(@"Edit RSS Description",@"Undo action name");
        
        [publication setField:field toValue:value];
        [[self undoManager] setActionName:actionName];
        [self userChangedField:field from:oldValue to:value];
    } else {
        // this is needed to update the search index and previews
        NSMutableDictionary *notifInfo = [NSMutableDictionary dictionaryWithObject:field forKey:BDSKBibItemKeyKey];
        if ([NSString isEmptyString:oldValue] == NO)
            [notifInfo setObject:oldValue forKey:BDSKBibItemOldValueKey];
        if ([NSString isEmptyString:value] == NO)
            [notifInfo setObject:value forKey:BDSKBibItemNewValueKey];
        [[NSNotificationCenter defaultCenter] postNotificationName:BDSKBibItemChangedNotification
                                                            object:publication
                                                          userInfo:notifInfo];
    }
    editorFlags.ignoreFieldChange = NO;
    
    currentEditedView = nil;
    [textViewUndoManager removeAllActions];
}

#pragma mark Notification handling

- (void)bibDidChange:(NSNotification *)notification{
	NSDictionary *userInfo = [notification userInfo];
	NSString *changeKey = [userInfo objectForKey:BDSKBibItemKeyKey];
    NSString *newValue = [userInfo objectForKey:BDSKBibItemNewValueKey];
    NSString *oldValue = [userInfo objectForKey:BDSKBibItemOldValueKey];
	BibItem *sender = (BibItem *)[notification object];
	BOOL parentChanged = NO;
    BOOL inheritedValueChanged = NO;
    
    // If it is not our item or his crossref parent, we don't care, but our parent may have changed his cite key or an inherited value
	if (sender != publication) {
        NSString *crossref = [publication valueOfField:BDSKCrossrefString inherit:NO];
        if([NSString isEmptyString:crossref] == NO){
            if([changeKey isEqualToString:BDSKCiteKeyString])
                parentChanged = ([crossref isCaseInsensitiveEqual:newValue] || [crossref isCaseInsensitiveEqual:oldValue]);
            else if([crossref isCaseInsensitiveEqual:[sender citeKey]])
                inheritedValueChanged = (changeKey == nil || ([fields containsObject:changeKey] && [NSString isEmptyAsComplexString:[publication valueOfField:changeKey inherit:NO]]));
        }
        if(parentChanged == NO && inheritedValueChanged == NO){
            // though a change of the cite key of another item may change the duplicate status
            if ([changeKey isEqualToString:BDSKCiteKeyString])
                [self updateCiteKeyDuplicateWarning];
            return;
        }
	}
    
	if([changeKey isEqualToString:BDSKLocalFileString]){
        [fileView reloadIcons];
        if ([[NSUserDefaults standardUserDefaults] boolForKey:BDSKUseLocalUrlAndUrlKey] == NO)
            [self synchronizeWindowTitleWithDocumentName];
        [self updatePreviewing];
    }
	else if([changeKey isEqualToString:BDSKRemoteURLString]){
        [fileView reloadIcons];
        [self updatePreviewing];
    }
	else if([changeKey isEqualToString:BDSKPubTypeString]){
        // when changed outside BDSKEditor could lose invalid edits
        NSArray *currentFields = [self currentFields];
        if (currentFields)
            [self reloadTableWithFields:currentFields ignoreEditing:nil];
        if ([bibTypeButton itemWithTitle:newValue] == nil)
            [bibTypeButton addItemWithTitle:newValue];
        [bibTypeButton selectItemWithTitle:newValue];
        [self synchronizeWindowTitleWithDocumentName];
    }
    else if([changeKey isEqualToString:BDSKCrossrefString]){
        // Reset if the crossref changed.
        // We should ignore the current editing, because committing will set the edited value. This happens when it is set through drag/drop
        NSArray *currentFields = nil;
        if ([NSString isEmptyString:newValue] != [NSString isEmptyString:oldValue])
            // Crossref field was added or removed
            currentFields = [self currentFields];
        // every field value could change
        // when changed outside BDSKEditor may lose invalid edits or edits of empty/inherited fields
        [self reloadTableWithFields:currentFields ignoreEditing:IS_FIELD_OR_EMPTY(BDSKCrossrefString)];
        [authorTableView reloadData];
        [self synchronizeWindowTitleWithDocumentName];
    }
    else if(parentChanged){
        // Reset if our parent's cite key changed. Every field value could change.
        // may lose invalid edits or edits of empty/inherited fields
        [self reloadTableWithFields:nil ignoreEditing:IS_EMPTY_FIELD];
        [authorTableView reloadData];
        [self synchronizeWindowTitleWithDocumentName];
        [self updateCiteKeyDuplicateWarning];
    }
    else if([changeKey isEqualToString:BDSKCiteKeyString]){
        [citeKeyField setStringValue:[publication citeKey]];
        [self updateCiteKeyAutoGenerateStatus];
        [self updateCiteKeyDuplicateWarning];
    }
    else if([changeKey isNoteField]){
        if(editorFlags.ignoreFieldChange == NO && (newValue || oldValue)) {
            if (currentEditedView && [[currentEditedView identifier] isEqualToString:changeKey]) {
                [currentEditedView setString:newValue ?: @""];
                // undo actions in the text view are now invalid
                [textViewUndoManager removeAllActions];
            } else if ([changeKey isEqualToString:BDSKAnnoteString]) {
                [notesView setString:newValue ?: @""];
            } else if ([changeKey isEqualToString:BDSKAbstractString]) {
                [abstractView setString:newValue ?: @""];
            } else if ([changeKey isEqualToString:BDSKRssDescriptionString]) {
                [rssDescriptionView setString:newValue ?: @""];
            }
        }
    }
	else if([changeKey isIntegerField]){
        NSUInteger idx = [[collectionView content] indexOfObject:changeKey];
        if (idx != NSNotFound)
            [[(BDSKEditorCollectionViewItem *)[collectionView itemAtIndex:idx] button] setIntegerValue:[publication integerValueOfField:changeKey]];
	}
    else if (changeKey == nil){
        // all fields are set
        // this should only happen for unedited items
        [self reloadTableWithFields:[self currentFields] ignoreEditing:IS_ANY_FIELD];
        [self synchronizeWindowTitleWithDocumentName];
        [authorTableView reloadData];
        if (inheritedValueChanged == NO) {
            [self setupCollectionView];
            if (currentEditedView) {
                NSString *editedKey = [currentEditedView identifier];
                // make sure we are getting the actual current value rather than the edited value
                [publication setEditedField:nil];
                [currentEditedView setString:[publication valueOfField:editedKey inherit:NO] ?: @""];
                [publication setEditedField:editedKey];
                // undo actions in the text view are now invalid
                [textViewUndoManager removeAllActions];
            }
            if (currentEditedView != notesView)
                [notesView setString:[publication valueOfField:BDSKAnnoteString inherit:NO] ?: @""];
            if (currentEditedView != abstractView)
                [abstractView setString:[publication valueOfField:BDSKAbstractString inherit:NO] ?: @""];
            if (currentEditedView != rssDescriptionView)
                [rssDescriptionView setString:[publication valueOfField:BDSKRssDescriptionString inherit:NO] ?: @""];
        }
    }
    else if([changeKey isEqualToString:BDSKColorString] == NO){
        // this is a normal field displayed in the tableView
        
        if([changeKey isTitleField] ||
           ([[NSUserDefaults standardUserDefaults] boolForKey:BDSKUseLocalUrlAndUrlKey] && [changeKey isEqualToString:BDSKLocalUrlString]))
            [self synchronizeWindowTitleWithDocumentName];
        else if([changeKey isPersonField])
            [authorTableView reloadData];
        
        NSInteger row = [fields indexOfObject:changeKey];
        
        if ((row == NSNotFound || [customFieldRows containsIndex:row]) && ([NSString isEmptyAsComplexString:newValue] != [NSString isEmptyAsComplexString:oldValue])) {
			// a custom field was added or removed
            // when changed outside BDSKEditor may lose invalid edits or edits of changeKey
            [self reloadTableWithFields:[self currentFields] ignoreEditing:IS_FIELD(changeKey)];
        } else if (row != NSNotFound) {
            // a field value changed
            // don't use newValue, because this can be the parent's value
            NSString *tmpValue = [publication valueOfField:changeKey] ?: @"";
            BDSKEditorTextField *textField = [self textFieldAtRow:row];
            [textField setObjectValue:tmpValue];
            [textField setRepresentedObject:[self representedObjectForValue:tmpValue forField:changeKey]];
            if ([textField currentEditor] && [tableCellFormatter editAsComplexString])
                [tableCellFormatter didStartEditor:[textField currentEditor]];
        }
    }
    
}
	
- (void)bibWasAddedOrRemoved:(NSNotification *)notification{
	NSString *crossref = [publication valueOfField:BDSKCrossrefString inherit:NO];
	
	if ([NSString isEmptyString:crossref] == NO) {
        NSArray *pubs = [[notification userInfo] objectForKey:editorFlags.isEditable ? BDSKDocumentPublicationsKey : BDSKExternalGroupPublicationsKey];
        for (BibItem *pub in pubs) {
            if ([crossref isCaseInsensitiveEqual:[pub citeKey]]) {
                // changes in the parent cannot change the field names, as custom fields are never inherited
                // may lose invalid edits or edits of empty/inherited fields
                [self reloadTableWithFields:nil ignoreEditing:IS_EMPTY_FIELD];
                break;
            }
        }
    }
}

- (void)typeInfoDidChange:(NSNotification *)aNotification{
    [self setupTypePopUp];
    NSArray *currentFields = [self currentFields];
    // may lose invalid edits
    if (currentFields)
        [self reloadTableWithFields:currentFields ignoreEditing:nil];
}
 
// this is forwarded by the document rather than observed by ourselves,
// so we can be sure it is performed after the publication
- (void)customFieldsDidChange:(NSNotification *)notification{
    BDSKFieldTypeMask change = [[[notification userInfo] objectForKey:BDSKChangedFieldTypesKey] unsignedIntegerValue];
    NSArray *currentFields = nil;
    if ((change & (BDSKFieldTypeMaskInteger | BDSKFieldTypeMaskDefault)))
        currentFields = [self currentFields];
    // may lose invalid edits or edits
    if (currentFields)
        [self reloadTableWithFields:currentFields ignoreEditing:nil];
    else if ((change & (BDSKFieldTypeMaskURL | BDSKFieldTypeMaskCitation)))
        [self updateTableViewDisplay];
    if ((change & BDSKFieldTypeMaskInteger))
        [self setupCollectionView];
    if ((change & BDSKFieldTypeMaskPerson))
        [authorTableView reloadData];
}

- (void)macrosDidChange:(NSNotification *)notification{
	id changedOwner = [[notification object] owner];
	if(changedOwner == nil || changedOwner == [publication owner]) {
        [fields enumerateObjectsUsingBlock:^(NSString *field, NSUInteger row, BOOL *stop){
            if ([[publication valueOfField:field] isComplex]) {
                BDSKEditorTextField *textField = [self textFieldAtRow:row];
                if ([textField currentEditor] == nil)
                    [textField setNeedsDisplay:YES];
                else if ([tableCellFormatter editAsComplexString])
                    [tableCellFormatter didStartEditor:[textField currentEditor]];
            }
        }];
    }
}

- (void)fileURLDidChange:(NSNotification *)notification{
    [fileView reloadIcons];
}

- (void)appDidBecomeActive:(NSNotification *)notification{
    // resolve all the URLs, when a file was renamed on disk this will trigger an update notification
    [[publication files] valueForKey:@"URL"];
}

- (void)downloadUpdated:(NSNotification *)notification {
    BDSKItemDownload *download = [[notification userInfo] objectForKey:BDSKItemDownloadKey];
    NSUInteger index = [download index];
    CGFloat progress = [download progress];
    if (index != NSNotFound) {
        [fileView updateProgressIndicator:progress forURL:[download URL] atIndex:index];
    } else {
        BDSKProgressIndicatorStyle style = [statusBar progressIndicatorStyle];
        if (progress < 0.0) {
            if (style != BDSKProgressIndicatorStyleIndeterminate)
                [statusBar setProgressIndicatorStyle:BDSKProgressIndicatorStyleIndeterminate];
        } else {
            if (style != BDSKProgressIndicatorStyleDeterminate)
                [statusBar setProgressIndicatorStyle:BDSKProgressIndicatorStyleDeterminate];
            [statusBar setProgressIndicatorValue:progress];
        }
    }
}

- (void)downloadFinished:(NSNotification *)notification {
    BDSKItemDownload *download = [[notification userInfo] objectForKey:BDSKItemDownloadKey];
    NSUInteger index = [download index];
    if (index != NSNotFound) {
        [fileView removeProgressIndicatorForURL:[download URL] atIndex:index];
    } else {
        [statusBar setProgressIndicatorStyle:BDSKProgressIndicatorStyleNone];
    }
}

#pragma mark document interaction
	
- (void)bibWillBeRemoved:(NSNotification *)notification{
    NSArray *pubs = [[notification userInfo] objectForKey:editorFlags.isEditable ? BDSKDocumentPublicationsKey : BDSKExternalGroupPublicationsKey];
	
	if ([pubs containsObject:publication])
		[self close];
}
	
- (void)groupWillBeRemoved:(NSNotification *)notification{
	NSArray *groups = [[notification userInfo] objectForKey:BDSKDocumentGroupsKey];
	
	if ([groups containsObject:[publication owner]])
		[self close];
}

#pragma mark control text delegate methods

- (NSRange)control:(NSControl *)control textView:(NSTextView *)textView rangeForUserCompletion:(NSRange)charRange {
    NSInteger row = [tableView rowForView:control];
    if (row == -1) {
		return charRange;
	} else if ([tableCellFormatter editAsComplexString]) {
		return [[BDSKCompletionManager sharedManager] rangeForUserCompletion:charRange 
								  forBibTeXString:[textView string]];
	} else {
		return [[BDSKCompletionManager sharedManager] entry:[fields objectAtIndex:row]
				rangeForUserCompletion:charRange 
							  ofString:[textView string]];

	}
}

- (NSString *)control:(NSControl *)control textView:(NSTextView *)textView completion:(NSString *)word {
    if ([tableView rowForView:control] != -1 && [tableCellFormatter editAsComplexString])
        return [[BDSKCompletionManager sharedManager] possibleMatch:word];
    return word;
}

- (BOOL)control:(NSControl *)control textViewShouldAutoComplete:(NSTextView *)textview {
    if ([tableView rowForView:control] != -1)
		return [[NSUserDefaults standardUserDefaults] boolForKey:BDSKEditorFormShouldAutoCompleteKey];
	return NO;
}

- (NSArray *)control:(NSControl *)control textView:(NSTextView *)textView completions:(NSArray *)words forPartialWordRange:(NSRange)charRange indexOfSelectedItem:(NSInteger *)idx{
    NSInteger row = [tableView rowForView:control];
    if (row == -1 || charRange.length == 0) {
		return words;
	} else if ([tableCellFormatter editAsComplexString]) {
		return [[BDSKCompletionManager sharedManager] possibleMatches:[[publication macroResolver] allMacroDefinitions] 
                                 forBibTeXString:[textView string]
								partialWordRange:charRange
								indexOfBestMatch:idx];
	} else {
		return [[BDSKCompletionManager sharedManager] entry:[fields objectAtIndex:row]
						   completions:words 
				   forPartialWordRange:charRange 
							  ofString:[textView string] 
				   indexOfSelectedItem:idx];

	}
}

- (BOOL)control:(NSControl *)control textViewShouldLinkKeys:(NSTextView *)textView {
    NSInteger row = [tableView rowForView:control];
    return row != -1 && [[fields objectAtIndex:row] isCitationField];
}

static NSString *queryStringWithCiteKey(NSString *citekey)
{
    return [NSString stringWithFormat:@"(net_sourceforge_bibdesk_citekey = '%@'cd) && ((kMDItemContentType != *) || (kMDItemContentType != com.apple.mail.emlx))", citekey];
}

- (BOOL)citationFormatter:(BDSKCitationFormatter *)formatter isValidKey:(NSString *)key {
    BOOL isValid;
    if ([[[publication owner] publications] itemForCiteKey:key] == nil) {
        NSString *queryString = queryStringWithCiteKey(key);
        if ([[BDSKPersistentSearch sharedSearch] hasQuery:queryString] == NO) {
            [[BDSKPersistentSearch sharedSearch] addQuery:queryString scopes:@[[[NSFileManager defaultManager] spotlightCacheFolderURLByCreating:NULL]]];
        }
        isValid = ([[[BDSKPersistentSearch sharedSearch] resultsForQuery:queryString attribute:(__bridge NSString *)kMDItemPath] count] > 0);
    } else {
        isValid = YES;
    }
    return isValid;
}

- (BOOL)control:(NSControl *)control textView:(NSTextView *)textView isValidKey:(NSString *)key {
    if ([tableView rowForView:control] != -1) {
        return [self citationFormatter:citationFormatter isValidKey:key];
    }
    return NO;
}

- (BOOL)control:(NSControl *)control textView:(NSTextView *)textView clickedOnLink:(id)aLink atIndex:(NSUInteger)charIndex {
    if ([tableView rowForView:control] != -1) {
        BibItem *pub = [[[publication owner] publications] itemForCiteKey:aLink];
        if (nil == pub) {
            NSString *path = [[[BDSKPersistentSearch sharedSearch] resultsForQuery:queryStringWithCiteKey(aLink) attribute:(__bridge NSString *)kMDItemPath] firstObject];
            // if it was a valid key/link, we should definitely have a path, but better make sure
            if (path)
                [[NSWorkspace sharedWorkspace] openURLWithDefaultApp:[NSURL fileURLWithPath:path isDirectory:NO]];
            else
                NSBeep();
        } else {
            [[self document] editPub:[[[publication owner] publications] itemForCiteKey:aLink]];
        }
        return YES;
    }
    return NO;
}

#pragma mark Status

- (NSString *)status {
	return [statusBar stringValue];
}

- (void)setStatus:(NSString *)status {
	[statusBar setStringValue:status];
}

- (NSString *)statusBar:(BDSKStatusBar *)statusBar toolTipForIdentifier:(NSString *)identifier {
	NSArray *requiredFields = nil;
	NSMutableArray *missingFields = [NSMutableArray arrayWithCapacity:5];
	NSString *tooltip = nil;
	
	if ([identifier isEqualToString:BDSKNeedsToGenerateCiteKeyIdentifier]) {
		requiredFields = [[BDSKTypeManager sharedManager] requiredFieldsForCiteKey];
		tooltip = NSLocalizedString(@"The cite key needs to be generated.", @"Tool tip message");
	} else if ([identifier isEqualToString:BDSKNeedsToBeFiledIdentifier]) {
		requiredFields = [[BDSKTypeManager sharedManager] requiredFieldsForLocalFile];
		tooltip = NSLocalizedString(@"The linked file needs to be filed.", @"Tool tip message");
	} else {
		return nil;
	}
	
	for (NSString *field in requiredFields) {
		if ([field isEqualToString:BDSKCiteKeyString]) {
			if ([publication hasEmptyOrDefaultCiteKey])
				[missingFields addObject:field];
		} else if ([field isEqualToString:@"Document Filename"]) {
			if ([NSString isEmptyString:[[[self document] fileURL] path]])
				[missingFields addObject:field];
		} else if ([field isEqualToString:BDSKAuthorEditorString]) {
			if ([NSString isEmptyString:[publication valueOfField:BDSKAuthorString]] && [NSString isEmptyString:[publication valueOfField:BDSKEditorString]])
				[missingFields addObject:field];
		} else if ([NSString isEmptyString:[publication valueOfField:field]]) {
			[missingFields addObject:field];
		}
	}
	
	if ([missingFields count])
		return [tooltip stringByAppendingFormat:@" %@ %@", NSLocalizedString(@"Missing fields:", @"Tool tip message"), [missingFields componentsJoinedByString:@", "]];
	else
		return tooltip;
}

- (void)needsToBeFiledDidChange:(NSNotification *)notification{
    BOOL fileLocalUrl = [[NSUserDefaults standardUserDefaults] boolForKey:BDSKUseLocalUrlAndUrlKey];
    if (fileLocalUrl == NO && [[publication filesToBeFiled] count]) {
        [self setStatus:NSLocalizedString(@"Linked file needs to be filed.",@"Linked file needs to be filed.")];
        if ([[statusBar iconIdentifiers] containsObject:BDSKNeedsToBeFiledIdentifier] == NO) {
            NSString *tooltip = NSLocalizedString(@"The linked file needs to be filed.", @"Tool tip message");
            [statusBar addIcon:[NSImage imageNamed:NSImageNameFolder] withIdentifier:BDSKNeedsToBeFiledIdentifier toolTip:tooltip];
        }
    } else if (fileLocalUrl && [publication localUrlNeedsToBeFiled]) {
            [self setStatus:NSLocalizedString(@"Local-Url needs to be filed.",@"Local-Url needs to be filed.")];
            if ([[statusBar iconIdentifiers] containsObject:BDSKNeedsToBeFiledIdentifier] == NO) {
                NSString *tooltip = NSLocalizedString(@"The Local-Url needs to be filed.", @"Tool tip message");
                [statusBar addIcon:[NSImage imageNamed:NSImageNameFolder] withIdentifier:BDSKNeedsToBeFiledIdentifier toolTip:tooltip];
            }
	} else {
		[self setStatus:@""];
		[statusBar removeIconWithIdentifier:BDSKNeedsToBeFiledIdentifier];
	}
}

- (void)updateCiteKeyAutoGenerateStatus{
	if ([publication needsToAutogenerateCiteKey]) {
		if ([[statusBar iconIdentifiers] containsObject:BDSKNeedsToGenerateCiteKeyIdentifier] == NO) {
			NSString *tooltip = NSLocalizedString(@"The cite key needs to be generated.", @"Tool tip message");
			[statusBar addIcon:[NSImage imageNamed:@"CiteKeyPreferences"] withIdentifier:BDSKNeedsToGenerateCiteKeyIdentifier toolTip:tooltip];
		}
	} else {
		[statusBar removeIconWithIdentifier:BDSKNeedsToGenerateCiteKeyIdentifier];
	}
}

#pragma mark dragging destination methods

// NSWindow forwards these to its delegate, if implemented

- (NSDragOperation)draggingUpdated:(id <NSDraggingInfo>)sender {
    if ([BibItem canReadItemFromPasteboard:[sender draggingPasteboard]]) {
        // get the correct cursor depending on the modifiers
        if ( ([NSEvent standardModifierFlags] & (NSEventModifierFlagOption | NSEventModifierFlagCommand)) == (NSEventModifierFlagOption | NSEventModifierFlagCommand) )
            return NSDragOperationLink;
        else
            return NSDragOperationGeneric;
    }
    return NSDragOperationNone;
}

- (NSDragOperation)draggingEntered:(id <NSDraggingInfo>)sender {
    return [self draggingUpdated:sender];
}

- (BOOL)performDragOperation:(id <NSDraggingInfo>)sender {
    
    BibItem *tempBI = [BibItem itemFromPasteboard:[sender draggingPasteboard] owner:[publication owner]];
    
    // this happens when we didn't find a valid pboardType or parsing failed
    if (tempBI == nil)
        return NO;

	// Test a keyboard mask so that we can override all fields when dragging into the editor window (option)
	// create a crossref (cmd-option), or fill empty fields (no modifiers)
    
    // uses the Carbon function since [NSApp modifierFlags] won't work if we're not the front app
	NSUInteger modifierFlags = [NSEvent standardModifierFlags];
	
	// we always have sourceDragMask & NSDragOperationLink here for some reason, so test the mask manually
	if((modifierFlags & (NSEventModifierFlagOption | NSEventModifierFlagCommand)) == (NSEventModifierFlagOption | NSEventModifierFlagCommand)){
		
		// linking, try to set the crossref field
        NSString *crossref = [tempBI citeKey];
		NSString *message = nil;
		
		// first check if we don't create a Crossref chain
        BDSKCrossrefError errorCode = [publication canSetCrossref:crossref];
		if (errorCode == BDSKSelfCrossrefError)
			message = NSLocalizedString(@"An item cannot cross reference to itself.", @"Informative text in alert dialog");
		else if (errorCode == BDSKChainCrossrefError)
            message = NSLocalizedString(@"Cannot cross reference to an item that has the Crossref field set.", @"Informative text in alert dialog");
		else if (errorCode == BDSKIsCrossreffedCrossrefError)
            message = NSLocalizedString(@"Cannot set the Crossref field, as the current item is cross referenced.", @"Informative text in alert dialog");
		
		if (message) {
            NSAlert *alert = [[NSAlert alloc] init];
            [alert setMessageText:NSLocalizedString(@"Invalid Crossref Value", @"Message in alert dialog when entering an invalid Crossref key")];
            [alert setInformativeText:message];
            [alert beginSheetModalForWindow:[self window] completionHandler:NULL];
			return NO;
		}
		
        // add the crossref field if it doesn't exist, then set it to the citekey of the drag source's bibitem
		[self recordChangingField:BDSKCrossrefString toValue:crossref];
		
        return YES;
        
	} else {
        
        [self mergeWithPublication:tempBI];
        
        return YES;
    }
}

#pragma mark NSWindow delegate methods

- (id)windowWillReturnFieldEditor:(NSWindow *)sender toObject:(id)anObject {
	if ([anObject isKindOfClass:[NSTextField class]] == NO ||
        [tableView rowForView:anObject] == -1)
		return nil;
	if (dragFieldEditor == nil) {
		dragFieldEditor = [[BDSKFieldEditor alloc] init];
        if (editorFlags.isEditable)
            [(BDSKFieldEditor *)dragFieldEditor registerForDelegatedDraggedTypes:@[BDSKPasteboardTypePublications, NSPasteboardTypeURL, NSPasteboardTypeFileURL, NSURLPboardType, NSFilenamesPboardType]];
	}
	return dragFieldEditor;
}

- (BOOL)windowShouldClose:(id)sender{
    
    // this may trigger warning sheets, so we can't close the window
    if ([self commitEditing] == NO)
        return NO;
    
	// we shouldn't further check external items, though they could have had a macro editor
    if (editorFlags.isEditable == NO)
        return YES;
        
    NSString *errMsg = nil;
    NSString *discardMsg = nil;
    BOOL shouldAutoFile = [[NSUserDefaults standardUserDefaults] boolForKey:BDSKFilePapersAutomaticallyKey];
    BOOL autoFileLocalUrl = [[NSUserDefaults standardUserDefaults] boolForKey:BDSKUseLocalUrlAndUrlKey];
    
    if (NO == [publication hasBeenEdited]) {
        // case 1: the item has not been edited
        errMsg = NSLocalizedString(@"The item has not been edited.  Would you like to close the window and keep it, discard it, or continue editing?", @"Informative text in alert dialog");
        discardMsg = NSLocalizedString(@"Discard", @"Button title");
    } else if (shouldAutoFile && ((autoFileLocalUrl == NO && [[publication filesToBeFiled] count]) || (autoFileLocalUrl && [publication localUrlNeedsToBeFiled]))) {
        if ([publication hasEmptyOrDefaultCiteKey]) {
            // case 2: cite key hasn't been set, and paper needs to be filed
            errMsg = NSLocalizedString(@"The cite key for this entry has not been set, and AutoFile did not have enough information to file the paper.  Would you like to continue editing, or close the window and keep this entry as-is?", @"Informative text in alert dialog");
        } else {
            // case 3: only the paper needs to be filed
            errMsg = NSLocalizedString(@"AutoFile did not have enough information to file this paper.  Would you like to continue editing, or close the window and keep this entry as-is?", @"Informative text in alert dialog");
        }
    } else if ([publication hasEmptyOrDefaultCiteKey]) {
        // case 4: only the cite key needs to be set
        errMsg = NSLocalizedString(@"The cite key for this entry has not been set.  Would you like to edit the cite key, or close the window and keep this entry as-is?", @"Informative text in alert dialog");
    }
	
    if (errMsg) {
        NSAlert *alert = [[NSAlert alloc] init];
        [alert setMessageText:NSLocalizedString(@"Warning!", @"Message in alert dialog")];
        [alert setInformativeText:errMsg];
        [alert addButtonWithTitle:NSLocalizedString(@"Keep", @"Button title")];
        [alert addButtonWithTitle:NSLocalizedString(@"Edit", @"Button title")];
        if (discardMsg)
            [alert addButtonWithTitle:discardMsg];
        [alert beginSheetModalForWindow:[self window] completionHandler:^(NSModalResponse returnCode){
            switch (returnCode){
                case NSAlertSecondButtonReturn:
                    break; // do nothing
                case NSAlertThirdButtonReturn:
                    // we have a hard retain until -[BDSKEditor dealloc]
                    [[self document] removePublication:publication];
                    // now fall through to default
                default:
                    [[alert window] orderOut:nil];
                    [self close];
            }
        }];
        return NO; // this method returns before the callback
    } else {
        return YES;
    }
}

- (void)endEditing {
    if (editorFlags.isEditing) {
        editorFlags.allowFragileCharacters = YES;
        BOOL didEndEditing = [self commitEditingAndReturnError:NULL];
        editorFlags.allowFragileCharacters = NO;
        if (didEndEditing == NO)
            [self discardEditing];
    }
    if ([[[self window] firstResponder] isKindOfClass:[NSText class]] && NO == [[self window] makeFirstResponder:[self window]]) {
        [[self window] endEditingFor:nil];
        [self setEditing:NO];
    }
}

- (void)windowWillClose:(NSNotification *)notification{
    // make sure we're not registered as editor because we will be invalid, this shouldn't be necessary but there have been reports of crashes
    [self endEditing];
    
    editorFlags.isEditable = NO;
    
    @try {
        [fileView removeObserver:self forKeyPath:@"iconScale" context:&BDSKEditorObservationContext];
        [fileView removeObserver:self forKeyPath:@"displayMode" context:&BDSKEditorObservationContext];
    }
    @catch (id e) {}
    [fileView setDataSource:nil];
    [fileView setDelegate:nil];
    [tableView setDataSource:nil];
    [tableView setDelegate:nil];
    [authorTableView setDataSource:nil];
    [authorTableView setDelegate:nil];
    
    [notesView setUsesDefaultFont:NO];
    [abstractView setUsesDefaultFont:NO];
    [rssDescriptionView setUsesDefaultFont:NO];

	// this can give errors when the application quits when an editor window is open
	[[self document] runScriptHookWithName:BDSKScriptHookNameCloseEditorWindow forPublications:@[publication]];
}

- (void)setDocument:(NSDocument *)document {
    // in case the document is reset before windowWillClose: is called, I think this can happen on Tiger
    if ([self document] && document == nil && editorFlags.isEditing)
        [self endEditing];
    [super setDocument:document];
}

#pragma mark undo manager

- (NSUndoManager *)undoManager {
	return [[self document] undoManager];
}
    
// we want to have the same undoManager as our document, so we use this 
// NSWindow delegate method to return the doc's undomanager ...
- (NSUndoManager *)windowWillReturnUndoManager:(NSWindow *)sender{
	return [self undoManager];
}

// ... except for the abstract/annote/rss text views.
- (NSUndoManager *)undoManagerForTextView:(NSTextView *)aTextView {
    if(textViewUndoManager == nil)
        textViewUndoManager = [[BDSKTextUndoManager alloc] initWithNextUndoManager:[self undoManager]];
    return textViewUndoManager;
}

#pragma mark TableView datasource methods

- (NSInteger)numberOfRowsInTableView:(NSTableView *)tv{
	if ([tv isEqual:tableView]) {
        return [fields count];
	} else if ([tv isEqual:authorTableView]) {
        return [self numberOfPersons];
    }
    return 0;
}

- (NSDragOperation)tableView:(NSTableView*)tv validateDrop:(id <NSDraggingInfo>)info proposedRow:(NSInteger)row proposedDropOperation:(NSTableViewDropOperation)op{
    if ([tv isEqual:tableView]) {
        if (op ==  NSTableViewDropAbove) {
            row = fmin(row, [tableView numberOfRows] - 1);
            [tableView setDropRow:row dropOperation:NSTableViewDropOn];
        }
        
        NSPasteboard *pboard = [info draggingPasteboard];
        NSString *field = row == -1 ? nil : [fields objectAtIndex:row];
        
        if ([[info draggingSource] respondsToSelector:@selector(isDescendantOf:)] && [[info draggingSource] isDescendantOf:tableView]) {
            return NSDragOperationNone;
        } else if ([field isCitationField] || [field isEqualToString:BDSKCrossrefString]) {
            if ([pboard canReadItemWithDataConformingToTypes:@[BDSKPasteboardTypePublications]])
                return NSDragOperationEvery;
        } else if ([field isLocalFileField]) {
            if ([pboard canReadFileURLOfTypes:nil]) {
                NSDragOperation mask = [info draggingSourceOperationMask];
                return mask == NSDragOperationGeneric ? NSDragOperationLink : mask == NSDragOperationCopy ? NSDragOperationCopy : NSDragOperationEvery;
            }
        } else if ([field isRemoteURLField]) {
            if ([pboard canReadURL])
                return NSDragOperationEvery;
        } else {
            [tableView setDropRow:-1 dropOperation:NSTableViewDropOn];
            return [self draggingUpdated:info];
        }
    }
    return NSDragOperationNone;
}

- (BOOL)tableView:(NSTableView*)tv acceptDrop:(id <NSDraggingInfo>)info row:(NSInteger)row dropOperation:(NSTableViewDropOperation)op{
    if ([tv isEqual:tableView]) {
        NSPasteboard *pboard = [info draggingPasteboard];
        NSString *field = row == -1 ? nil : [fields objectAtIndex:row];
        
        if ([field isEqualToString:BDSKCrossrefString]){
            if ([pboard availableTypeFromArray:@[BDSKPasteboardTypePublications]]) {
                
                NSArray *draggedPubs = [BibItem publicationsFromPasteboard:pboard macroResolver:[publication macroResolver]];
                NSString *crossref = [[draggedPubs firstObject] citeKey];
                
                if ([NSString isEmptyString:crossref])
                    return NO;
                
                // first check if we don't create a Crossref chain
                BDSKCrossrefError errorCode = [publication canSetCrossref:crossref];
                NSString *message = nil;
                if (errorCode == BDSKSelfCrossrefError)
                    message = NSLocalizedString(@"An item cannot cross reference to itself.", @"Informative text in alert dialog");
                else if (errorCode == BDSKChainCrossrefError)
                    message = NSLocalizedString(@"Cannot cross reference to an item that has the Crossref field set.", @"Informative text in alert dialog");
                else if (errorCode == BDSKIsCrossreffedCrossrefError)
                    message = NSLocalizedString(@"Cannot set the Crossref field, as the current item is cross referenced.", @"Informative text in alert dialog");
                
                if (message) {
                    NSAlert *alert = [[NSAlert alloc] init];
                    [alert setMessageText:NSLocalizedString(@"Invalid Crossref Value", @"Message in alert dialog when entering an invalid Crossref key")];
                    [alert setInformativeText:message];
                    [alert beginSheetModalForWindow:[self window] completionHandler:NULL];
                    return NO;
                }
                
                [self recordChangingField:BDSKCrossrefString toValue:crossref];
                
                return YES;
                
            }
        } else if ([field isCitationField]) {
            if ([pboard availableTypeFromArray:@[BDSKPasteboardTypePublications]]) {
                
                NSArray *draggedPubs = [BibItem publicationsFromPasteboard:pboard macroResolver:[publication macroResolver]];
                
                if ([draggedPubs count]) {
                    
                    NSString *citeKeys = [[draggedPubs valueForKey:@"citeKey"] componentsJoinedByString:@","];
                    NSString *oldValue = [publication valueOfField:field inherit:NO];
                    NSString *newValue = [NSString isEmptyString:oldValue] ? citeKeys : [NSString stringWithFormat:@"%@,%@", oldValue, citeKeys];
                    
                    [self recordChangingField:field toValue:newValue];
                    
                    return YES;
                }
                
            }
        } else if ([field isLocalFileField]) {
            NSArray *fileURLs = [pboard readFileURLsOfTypes:nil];
            
            if ([fileURLs count] > 0) {
                
                NSURL *url = [fileURLs objectAtIndex:0];
                NSString *filename = nil;
                NSDragOperation mask = [info draggingSourceOperationMask];
                NSInteger format = [[NSUserDefaults standardUserDefaults] integerForKey:BDSKLocalFileOptionKey];
                if (mask == NSDragOperationGeneric)
                    format = format == 3 ? 1 : 3;
                else if (mask == NSDragOperationCopy)
                    format = format == 0 ? 1 : 0;
                if ([url isFileReferenceURL])
                    url = [url filePathURL];
                filename = [publication fieldValueForFileURL:url withFormat:format];
                [self recordChangingField:field toValue:filename];
                return YES;
                
            }
        } else if ([field isRemoteURLField]) {
            NSArray *urls = [pboard readURLs];
            
            if ([urls count] > 0) {
                [self recordChangingField:field toValue:[[urls objectAtIndex:0] absoluteString]];
                return YES;
            }
        } else {
            return [self performDragOperation:info];
        }
    }
    return NO;
}

#pragma mark TableView delegate methods

- (NSFont *)fieldNameFont:(BOOL)required {
    static NSFont *fieldNameFont = nil;
    static NSFont *requiredFieldNameFont = nil;
    if (fieldNameFont == nil) {
        fieldNameFont = [NSFont systemFontOfSize:0.0];
        requiredFieldNameFont = [[NSFont systemFontOfSize:0.0] demiFont];
    }
    return required ? requiredFieldNameFont : fieldNameFont;
}

- (NSView *)tableView:(NSTableView *)tv viewForTableColumn:(NSTableColumn *)tableColumn row:(NSInteger)row {
    NSString *tcID = [tableColumn identifier];
    NSTableCellView *view = [tv makeViewWithIdentifier:tcID owner:self];
    NSString *value = nil;
    NSTextField *textField = [view textField];
    if ([tv isEqual:tableView]) {
        NSString *field = [fields objectAtIndex:row];
        if ([tcID isEqualToString:FIELD_COLUMNID]) {
            value = [field localizedFieldName];
            BOOL isDefault = [[[BDSKTypeManager sharedManager] requiredFieldsForType:[publication pubType]] containsObject:field];
            [textField setFont:[self fieldNameFont:isDefault]];
        } else {
            value = [publication valueOfField:field];
            NSFormatter *formatter = tableCellFormatter;
            if ([field isEqualToString:BDSKCrossrefString])
                formatter = crossrefFormatter;
            else if ([field isCitationField])
                formatter = citationFormatter;
            [textField setFormatter:formatter];
            [(BDSKEditorTextField *)textField setButtonAction:@selector(tableButtonAction:)];
            [(BDSKEditorTextField *)textField setRepresentedObject:[self representedObjectForValue:value forField:field]];
            [textField setEditable:editorFlags.isEditable];
            // this can be reset by the previous call
            [textField setSelectable:YES];
        }
    } else if ([tv isEqual:authorTableView]) {
        value = [[self personAtIndex:row] displayName];
        BibAuthor *person = [self personAtIndex:row];
        [textField setToolTip:[NSString stringWithFormat:@"%@ (%@)", [person displayName], [[person field] localizedFieldName]]];
    }
    [textField setObjectValue:value];
    return view;
    
}

#pragma mark Touch Bar

- (NSTouchBar *)makeTouchBar {
    NSTouchBar *touchBar = [[NSTouchBar alloc] init];
    [touchBar setDelegate:self];
    [touchBar setDefaultItemIdentifiers:@[BDSKTouchBarItemIdentifierQuickLook]];
    return touchBar;
}

- (NSTouchBarItem *)touchBar:(NSTouchBar *)aTouchBar makeItemForIdentifier:(NSString *)identifier {
    NSCustomTouchBarItem *item = nil;
    if ([identifier isEqualToString:BDSKTouchBarItemIdentifierQuickLook]) {
        NSButton *button = [NSButton buttonWithImage:[NSImage imageNamed:NSImageNameTouchBarQuickLookTemplate] target:self action:@selector(previewAction:)];
        item = [[NSCustomTouchBarItem alloc] initWithIdentifier:identifier];
        [(NSCustomTouchBarItem *)item setView:button];
    }
    return item;
}

#pragma mark Private

- (void)reloadTableWithFields:(NSArray *)newFields ignoreEditing:(BOOL(^)(NSString *field))ignoreEditing{
    // if we were editing in the tableView, we will restore the selected cell and the selection
    NSString *editedField = nil;
    NSArray *selection = nil;
    NSInteger editedRow = [tableView editedTextRow];
    if (editedRow != -1) {
        NSTextField *textField = [self textFieldAtRow:editedRow];
        editedField = [fields objectAtIndex:editedRow];
        NSTextView *editor = (NSTextView *)[textField currentEditor];
        if ([editor selectedRange].length != [[editor string] length])
            selection = [editor selectedRanges];
        if (ignoreEditing && ignoreEditing(editedField)) {
            [textField abortEditing];
            [tableCellFormatter setEditAsComplexString:NO];
            [self setEditing:NO];
        } else if ([[self window] makeFirstResponder:[self window]] == NO) {
             NSLog(@"Failed to commit edits in %s, edit will be lost", __func__);
            [textField abortEditing];
            [tableCellFormatter setEditAsComplexString:NO];
            [self setEditing:NO];
        }
    }
    
    // newFields should always be different from fields or nil
    if (newFields) {
        
        [fields setArray:newFields];
        
        // align the cite key field with the form cells
        if ([fields count] > 0) {
            NSTableColumn *tableColumn = [tableView tableColumnWithIdentifier:FIELD_COLUMNID];
            NSCell *cell = [tableColumn dataCell];
            NSInteger row, numberOfRows = [fields count];
            CGFloat width = [citeKeyTitle intrinsicContentSize].width + 4.0;
            NSArray *required = [[BDSKTypeManager sharedManager] requiredFieldsForType:[publication pubType]];
            
            for (row = 0; row < numberOfRows; row++) {
                NSString *field = [fields objectAtIndex:row];
                [cell setObjectValue:[field localizedFieldName]];
                [cell setFont:[self fieldNameFont:[required containsObject:field]]];
                width = fmax(width, ceil([cell cellSize].width));
            }
            [tableColumn setMinWidth:width];
            [tableColumn setMaxWidth:width];
            [tableView sizeToFit];
            [citeKeyConstraint setConstant:width - 4.0];
        }
        
        [tableView reloadData];
        
    } else {
        
        [tableView reloadDataForRowIndexes:[NSIndexSet indexSetWithIndexesInRange:NSMakeRange(0, [fields count])] columnIndexes:[NSIndexSet indexSetWithIndex:1]];
        
    }
    
    // restore the edited cell and its selection
    if (editedField)
        [self editTextFieldAtRow:newFields ? NSNotFound : editedRow forField:editedField selection:selection];
}

- (void)updateTableViewDisplay {
    [fields enumerateObjectsUsingBlock:^(NSString *field, NSUInteger row, BOOL *stop){
        BDSKEditorTextField *textField = [self textFieldAtRow:row];
        NSString *value = [publication valueOfField:field] ?: @"";
        [textField setRepresentedObject:[self representedObjectForValue:value forField:field]];
        NSFormatter *formatter = [field isEqualToString:BDSKCrossrefString] ? crossrefFormatter : [field isCitationField] ? citationFormatter : tableCellFormatter;
        if (formatter != [textField formatter]) {
            NSTextView *editor = (NSTextView *)[textField currentEditor];
            NSString *editingString = editorFlags.isEditing ? [[editor string] copy] : nil;
            NSArray *selection = [editor selectedRanges];
            BOOL wasComplexEditing = editor && [textField formatter] == tableCellFormatter && [tableCellFormatter editAsComplexString];
            [textField setFormatter:formatter];
            [textField setObjectValue:value];
            if (editor) {
                if (wasComplexEditing)
                    [tableCellFormatter setEditAsComplexString:NO];
                else if (formatter == tableCellFormatter && [tableCellFormatter editAsComplexString])
                    [tableCellFormatter didStartEditor:editor];
                else if (editingString && [[editor string] isEqualToString:editingString] == NO)
                    [editor setString:editingString];
                [editor setSafeSelectedRanges:selection];
            }
        }
    }];
}

- (NSArray *)currentFields {
    // build the new set of fields
    NSMutableArray *currentFields = [NSMutableArray array];
    NSMutableArray *allFields = [[NSMutableArray alloc] init];
    BDSKTypeManager *tm = [BDSKTypeManager sharedManager];
    NSString *type = [publication pubType];
    NSMutableSet *ignoredKeys = [[NSMutableSet alloc] initWithObjects:BDSKDateAddedString, BDSKDateModifiedString, BDSKColorString, nil];
    NSMutableIndexSet *customIndexes = [NSMutableIndexSet indexSet];
    
    [ignoredKeys unionSet:[tm noteFieldsSet]];
    [ignoredKeys unionSet:[tm integerFieldsSet]];
    
    [allFields addObjectsFromArray:[tm regularFieldsForType:type]];
    
    for (NSString *field in allFields) {
        if ([ignoredKeys containsObject:field] == NO) {
            [ignoredKeys addObject:field];
            [currentFields addObject:field];
        }
    }
    
    allFields = [[publication allFieldNames] mutableCopy];
    [allFields addNonDuplicateObjectsFromArray:[addedFields allObjects]];
    [allFields sortUsingSelector:@selector(caseInsensitiveNumericCompare:)];
    
    for (NSString *field in allFields) {
        if ([ignoredKeys containsObject:field] == NO) {
            [ignoredKeys addObject:field];
            if ([addedFields containsObject:field]) {
                [currentFields addObject:field];
            } else if (NO == [[publication valueOfField:field inherit:NO] isEqualAsComplexString:@""]) {
                [customIndexes addIndex:[currentFields count]];
                [currentFields addObject:field];
            }
        }
    }
    
    customFieldRows = [customIndexes copy];
    
    if ([fields isEqualToArray:currentFields])
        currentFields = nil;
    
    return currentFields;
}

- (CGFloat)addButtonToCollectionViewItem:(BDSKEditorCollectionViewItem *)item {
    NSString *field = [item representedObject];
    NSView *view = [item view];
    NSButton *button = [item button];
    
    if (button == nil || [button isKindOfClass:[BDSKRatingButton class]] != [field isRatingField]) {
        [button removeFromSuperview];
        
        if ([field isRatingField]) {
            button = [[BDSKRatingButton alloc] init];
        } else {
            button = [[NSButton alloc] init];
            [button setButtonType:NSButtonTypeSwitch];
        }
        
        [button setImagePosition:NSImageLeft];
        [button setAlignment:NSTextAlignmentLeft];
        
        [button setTarget:self];
        [button setAction:@selector(changeFlag:)];
        [button setTranslatesAutoresizingMaskIntoConstraints:NO];
        
        [view addSubview:button];
        [NSLayoutConstraint activateConstraints:@[
            [[button leadingAnchor] constraintEqualToAnchor:[view leadingAnchor] constant:6.0],
            [[view trailingAnchor] constraintEqualToAnchor:[button trailingAnchor] constant:6.0],
            [[button centerYAnchor] constraintEqualToAnchor:[view centerYAnchor]]]];
        
        [item setButton:button];
    }
    
    if ([field isRatingField] == NO)
        [button setAllowsMixedState:[field isTriStateField]];
    [[button cell] setRepresentedObject:field];
    [button setTitle:[field localizedFieldName]];
    [button setEnabled:editorFlags.isEditable];
    [button setIntegerValue:[publication integerValueOfField:field]];
    
    return [view fittingSize].width;
}

- (void)setupCollectionView {
    NSString *keyField = [self keyField];
    NSMutableArray *intFields = [NSMutableArray array];
    NSUserDefaults *sud = [NSUserDefaults standardUserDefaults];
    [intFields addObjectsFromArray:[sud stringArrayForKey:BDSKRatingFieldsKey]];
    [intFields addObjectsFromArray:[sud stringArrayForKey:BDSKBooleanFieldsKey]];
    [intFields addObjectsFromArray:[sud stringArrayForKey:BDSKTriStateFieldsKey]];
    
    [collectionView setContent:intFields];
    
    NSInteger i, iMax = [intFields count];
    CGFloat width = 0.0;
    
    for (i = 0; i < iMax; i++)
        width = fmax(width, [self addButtonToCollectionViewItem:(BDSKEditorCollectionViewItem *)[collectionView itemAtIndex:i]]);
    
    NSSize size = NSMakeSize(width, 22.0);
    [collectionView setMinItemSize:size];
    [collectionView setMaxItemSize:size];
    
    [self collectionViewFrameDidChange:nil];
    
    if (keyField && [intFields containsObject:keyField])
        [self setKeyField:keyField];
}

- (void)collectionViewFrameDidChange:(NSNotification *)note {
    NSSize size = [collectionView minItemSize];
    NSInteger count = [[collectionView content] count];
    CGFloat width = fmax(size.width, NSWidth([[collectionView enclosingScrollView] frame]));
    CGFloat height = ceil(count / floor(width / size.width)) * size.height;
    if (height > 110.0) {
        [heightConstraint setConstant:110.0];
        [[collectionView enclosingScrollView] setVerticalScrollElasticity:NSScrollElasticityAutomatic];
    } else {
        [heightConstraint setConstant:height];
        [[collectionView enclosingScrollView] setVerticalScrollElasticity:NSScrollElasticityNone];
    }
}

- (void)autosaveThicknessForSplitView:(NSSplitView *)splitView {
    if (splitView == [splitViewController splitView]) {
        NSSplitViewItem *item = [[splitViewController splitViewItems] lastObject];
        CGFloat width = [item isCollapsed] ? 0.0 : NSWidth([[[item viewController] view] frame]);
        [[NSUserDefaults standardUserDefaults] setDouble:width forKey:BDSKEditorSidebarWidthKey];
    } else {
        NSSplitViewItem *item = [[sidebarSplitViewController splitViewItems] lastObject];
        CGFloat height = [item isCollapsed] ? 0.0 : NSHeight([[[item viewController] view] frame]);
        [[NSUserDefaults standardUserDefaults] setDouble:height forKey:BDSKEditorAuthorTableHeightKey];
    }
}

- (void)splitViewResizedSubviews:(NSNotification *)note {
    [self performSelectorOnce:@selector(autosaveThicknessForSplitView:) withObject:[note object] afterDelay:0.0];
}

- (void)setupTypePopUp{
    [bibTypeButton removeAllItems];
    [bibTypeButton addItemsWithTitles:[[BDSKTypeManager sharedManager] types]];
    if ([bibTypeButton itemWithTitle:[publication pubType]] == nil)
        [bibTypeButton addItemWithTitle:[publication pubType]];
    [bibTypeButton selectItemWithTitle:[publication pubType]];
}

- (void)registerForNotifications {
    NSNotificationCenter *nc = [NSNotificationCenter defaultCenter];
    [nc addObserver:self
           selector:@selector(appDidBecomeActive:)
               name:NSApplicationDidBecomeActiveNotification
             object:NSApp];
    [nc addObserver:self
           selector:@selector(bibDidChange:)
               name:BDSKBibItemChangedNotification
             object:nil];
    if(editorFlags.isEditable) {
        [nc addObserver:self
               selector:@selector(needsToBeFiledDidChange:)
                   name:BDSKNeedsToBeFiledChangedNotification
                 object:publication];
        [nc addObserver:self
               selector:@selector(bibWasAddedOrRemoved:)
                   name:BDSKDocumentDidAddItemNotification
                 object:[self document]];
        [nc addObserver:self
               selector:@selector(bibWasAddedOrRemoved:)
                   name:BDSKDocumentDidRemoveItemNotification
                 object:[self document]];
        [nc addObserver:self
               selector:@selector(bibWillBeRemoved:)
                   name:BDSKDocumentWillRemoveItemNotification
                 object:[self document]];
        [nc addObserver:self
               selector:@selector(fileURLDidChange:)
                   name:BDSKDocumentFileURLDidChangeNotification
                 object:[self document]];
        [nc addObserver:self
               selector:@selector(downloadUpdated:)
                   name:BDSKItemDownloadUpdatedNotification
                 object:publication];
        [nc addObserver:self
               selector:@selector(downloadFinished:)
                   name:BDSKItemDownloadFinishedNotification
                 object:publication];
    }else {
        [nc addObserver:self
               selector:@selector(bibWasAddedOrRemoved:)
                   name:BDSKExternalGroupUpdatedNotification
                 object:[publication owner]];
        [nc addObserver:self
               selector:@selector(bibWillBeRemoved:)
                   name:BDSKExternalGroupWillRemoveItemNotification
                 object:[publication owner]];
        [nc addObserver:self
               selector:@selector(groupWillBeRemoved:)
                   name:BDSKWillRemoveExternalGroupsNotification
                 object:[self document]];
    }
    [nc addObserver:self
           selector:@selector(typeInfoDidChange:)
               name:BDSKBibTypeInfoChangedNotification
             object:[BDSKTypeManager sharedManager]];
    [nc addObserver:self
           selector:@selector(macrosDidChange:)
               name:BDSKMacroDefinitionChangedNotification
             object:nil];
    NSView *view = [[tabView tabViewItemAtIndex:0] view];
    [nc addObserver:self
           selector:@selector(collectionViewFrameDidChange:)
               name:NSViewFrameDidChangeNotification
             object:view];
    if ([NSString isEmptyString:[[self window] frameAutosaveName]] == NO) {
        view = [splitViewController splitView];
        [nc addObserver:self
               selector:@selector(splitViewResizedSubviews:)
                   name:NSSplitViewDidResizeSubviewsNotification
                 object:view];
        view = [sidebarSplitViewController splitView];
        [nc addObserver:self
               selector:@selector(splitViewResizedSubviews:)
                   name:NSSplitViewDidResizeSubviewsNotification
                 object:view];
    }
}

- (void)updateCiteKeyDuplicateWarning{
    if (editorFlags.isEditable == NO)
        return;
    NSString *message = nil;
    if ([publication hasEmptyOrDefaultCiteKey])
        message = NSLocalizedString(@"The cite-key has not been set", @"Tool tip message");
    else if ([publication isValidCiteKey:[publication citeKey]] == NO)
        message = NSLocalizedString(@"This cite-key is a duplicate", @"Tool tip message");
    [citeKeyWarningButton setImage:message ? [NSImage imageNamed:BDSKImageNameCautionIcon] : nil];
    [citeKeyWarningButton setToolTip:message];
    [citeKeyWarningButton setHidden:message == nil];
	[citeKeyField setTextColor:(message ? [NSColor systemRedColor] : [NSColor controlTextColor])];
}

- (void)updateStatusForAutoGenerate:(BDSKAutoGenerateStatus)mask {
    if (mask != BDSKAutoGeneratedNone) {
        NSString *status = nil;
        if (mask == BDSKAutoGeneratedCiteKey)
            status = NSLocalizedString(@"Autogenerated Cite Key.", @"Status message");
        else if (mask == BDSKAutoFiled)
            status = NSLocalizedString(@"Autofiled linked file.", @"Status message");
        else if (mask == (BDSKAutoGeneratedCiteKey | BDSKAutoFiled))
            status = NSLocalizedString(@"Autogenerated Cite Key and autofiled linked file.", @"Status message");
        [self setStatus:status];
    }
}

- (void)userChangedField:(NSString *)fieldName from:(NSString *)oldValue to:(NSString *)newValue {
    BDSKAutoGenerateStatus mask = [[self document] userChangedField:fieldName ofPublication:publication from:oldValue to:newValue];
    [self updateStatusForAutoGenerate:mask];
}

- (void)recordChangingField:(NSString *)fieldName toValue:(NSString *)value{
    NSString *oldValue = [publication valueOfField:fieldName];
    
    [publication setField:fieldName toValue:value];
    
    [[self undoManager] setActionName:NSLocalizedString(@"Edit Publication", @"Undo action name")];
    
    BDSKAutoGenerateStatus mask = [[self document] userChangedField:fieldName ofPublication:publication from:oldValue to:value];
    
    if ([fieldName isEqualToString:BDSKLocalUrlString] &&
        [NSString isEmptyString:value] == NO &&
        [[NSUserDefaults standardUserDefaults] boolForKey:BDSKUseLocalUrlAndUrlKey] &&
        [[NSUserDefaults standardUserDefaults] boolForKey:BDSKFilePapersAutomaticallyKey] &&
        [publication autoFileLocalUrl])
        mask |= BDSKAutoFiled;
    [self updateStatusForAutoGenerate:mask];
}

- (void)mergeWithPublication:(BibItem *)pub {
    [self commitEditing];
    
    [BDSKMergeController mergePublication:pub withPublication:publication fromDocument:[self document] window:[self window] completionHandler:^(BOOL didMerge, BDSKAutoGenerateStatus status){
        if (didMerge)
            [self updateStatusForAutoGenerate:status];
    }];
}

- (BDSKEditorTextField *)textFieldAtRow:(NSInteger)row {
    return (BDSKEditorTextField *)[[tableView viewAtColumn:1 row:row makeIfNecessary:NO] textField];
}

- (void)editTextFieldAtRow:(NSInteger)row forField:(NSString *)field selection:(NSArray *)selection {
    if (field && (row == -1 || row >= [tableView numberOfRows] || [[fields objectAtIndex:row] isEqualToString:field] == NO)) {
        NSUInteger fieldRow = [fields indexOfObject:field];
        if (fieldRow != NSNotFound)
            row = fieldRow;
    }
    if (row != -1 && row < [tableView numberOfRows]) {
        [tableView editColumn:1 row:row withEvent:nil select:selection == nil];
        if (selection)
            [(NSTextView *)[[self textFieldAtRow:row] currentEditor] setSafeSelectedRanges:selection];
    }
}

- (id)representedObjectForValue:(NSString *)value forField:(NSString *)field {
    if ([value isInherited] || ([field isEqualToString:BDSKCrossrefString] && [NSString isEmptyString:value] == NO))
        return [[BDSKField alloc] initWithName:field bibItem:nil];
    else if ([field isURLField])
        return [publication URLForField:field];
    else
        return nil;
}

@end


@implementation BDSKTabView

- (BOOL)performKeyEquivalent:(NSEvent *)theEvent{
    NSEventType type = [theEvent type];
    // workaround for an NSForm bug: when selecting a button in a modal dialog after committing an edit it can try a keyEquivalent with the mouseUp event
    if (type != NSEventTypeKeyDown && type != NSEventTypeKeyUp)
        return NO;
    unichar c = [theEvent firstCharacter];
    NSUInteger flags = [theEvent deviceIndependentModifierFlags];
    
    if((c == NSRightArrowFunctionKey || c == NSDownArrowFunctionKey) && (flags & NSEventModifierFlagCommand) && (flags & NSEventModifierFlagOption)){
        if([self indexOfTabViewItem:[self selectedTabViewItem]] == [self numberOfTabViewItems] - 1)
            [self selectFirstTabViewItem:nil];
        else
            [self selectNextTabViewItem:nil];
        return YES;
    }else if((c == NSLeftArrowFunctionKey || c == NSUpArrowFunctionKey)  && (flags & NSEventModifierFlagCommand) && (flags & NSEventModifierFlagOption)){
        if([self indexOfTabViewItem:[self selectedTabViewItem]] == 0)
            [self selectLastTabViewItem:nil];
        else
            [self selectPreviousTabViewItem:nil];
        return YES;
    }else if(c - '1' >= 0 && c - '1' < [self numberOfTabViewItems] && flags == NSEventModifierFlagCommand){
        [self selectTabViewItemAtIndex:c - '1'];
        return YES;
    }
    return [super performKeyEquivalent:theEvent];
}

@end


@implementation BDSKEditorCollectionViewItem
@synthesize button;
@end


@implementation BDSKEditorRowView

- (void)drawDraggingDestinationFeedbackInRect:(NSRect)dirtyRect {
    [NSBezierPath drawHighlightInRect:[self bounds] radius:4.0 lineWidth:2.0 color:[NSColor alternateSelectedControlColor]];
}

@end
