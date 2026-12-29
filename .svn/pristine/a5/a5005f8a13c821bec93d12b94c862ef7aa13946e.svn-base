//  BibDocument.m

//  Created by Michael McCracken on Mon Dec 17 2001.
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

#import "BibDocument.h"
#import "BDSKOwnerProtocol.h"
#import "BibItem.h"
#import "BibAuthor.h"
#import "BibDocument_DataSource.h"
#import "BibDocument_UI.h"
#import "BibDocument_Actions.h"
#import "BibDocument_Groups.h"
#import "BibDocument_Search.h"
#import "BibDocument_Toolbar.h"
#import "BDSKStringConstants.h"
#import "BDSKGroup.h"
#import "BDSKParentGroup.h"
#import "BDSKStaticGroup.h"
#import "BDSKSearchGroup.h"
#import "BDSKLastImportGroup.h"
#import "BDSKPublicationsArray.h"
#import "BDSKGroupsArray.h"

#import "BDSKDocumentGroupViewController.h"
#import "BDSKDocumentMainTableController.h"
#import "BDSKDocumentPreviewController.h"

#import "BDSKUndoManager.h"
#import "NSPrintOperation_BDSKExtensions.h"
#import "NSWorkspace_BDSKExtensions.h"
#import "NSFileManager_BDSKExtensions.h"
#import "BDSKStringEncodingManager.h"
#import "BDSKScriptHook.h"
#import "BDSKFilterController.h"
#import "NSSortDescriptor_BDSKExtensions.h"
#import "BDSKFieldSheetController.h"
#import "BDSKPreviewer.h"
#import "BDSKEditor.h"

#import "BDSKMainTableView.h"
#import "BDSKConverter.h"
#import "BDSKBibTeXParser.h"
#import "BDSKStringParser.h"

#import "BDSKImagePopUpButton.h"
#import "BDSKRatingButton.h"
#import "BDSKZoomablePDFView.h"
#import "BDSKZoomableTextView.h"
#import "BDSKColorLabelWell.h"

#import "BDSKItemPasteboardHelper.h"
#import "BDSKMacroResolver.h"
#import "BDSKErrorObjectController.h"
#import "BDSKGroupOutlineView.h"
#import "BDSKFileContentSearchController.h"
#import "NSString_BDSKExtensions.h"
#import "BDSKComplexString.h"
#import "BDSKStatusBar.h"
#import "NSArray_BDSKExtensions.h"
#import "NSTableView_BDSKExtensions.h"
#import "BDSKSharingServer.h"
#import "BDSKSharingBrowser.h"
#import "BDSKTemplate.h"
#import "BDSKGroupOutlineView.h"
#import "BDSKTemplateParser.h"
#import "BDSKTemplateObjectProxy.h"
#import "NSMenu_BDSKExtensions.h"
#import "NSWindowController_BDSKExtensions.h"
#import "NSData_BDSKExtensions.h"
#import "NSURL_BDSKExtensions.h"
#import "NSError_BDSKExtensions.h"
#import "BDSKCustomCiteDrawerController.h"
#import "BDSKDocumentController.h"
#import "BDSKFiler.h"
#import "BDSKNotesSearchIndex.h"
#import <FileView/FileView.h>
#import "BDSKLinkedFile.h"
#import "NSDate_BDSKExtensions.h"
#import "BDSKFileMigrationController.h"
#import "BDSKDocumentSearch.h"
#import "NSImage_BDSKExtensions.h"
#import <SkimNotesBase/SkimNotesBase.h>
#import "NSWorkspace_BDSKExtensions.h"
#import "NSView_BDSKExtensions.h"
#import "NSColor_BDSKExtensions.h"
#import "BDSKTask.h"
#import "NSInvocation_BDSKExtensions.h"
#import "NSEvent_BDSKExtensions.h"
#import "BDSKMetadataCacheOperation.h"
#import "NSAttributedString_BDSKExtensions.h"
#import "NSPasteboard_BDSKExtensions.h"
#import "BDSKSaveAccessoryViewController.h"
#import "NSObject_BDSKExtensions.h"
#import "BDSKCompletionManager.h"
#import "NSPointerFunctions_BDSKExtensions.h"
#import "BDSKWebGroupViewController.h"

// these are the same as in Info.plist
NSString * const BDSKBibTeXDocumentType = @"BibTeX Database";
NSString * const BDSKRISDocumentType = @"RIS/Medline File";
NSString * const BDSKReferDocumentType = @"Refer";
NSString * const BDSKMinimalBibTeXDocumentType = @"Minimal BibTeX Database";
NSString * const BDSKLTBDocumentType = @"Amsrefs LTB";
NSString * const BDSKEndNoteDocumentType = @"EndNote XML";
NSString * const BDSKMODSDocumentType = @"MODS XML";
NSString * const BDSKAtomDocumentType = @"Atom XML";
NSString * const BDSKWordDocumentType = @"Word XML";
NSString * const BDSKArchiveDocumentType = @"BibTeX and Papers Archive";

NSPasteboardType const BDSKPasteboardTypePublications = @"edu.ucsd.mmccrack.bibdesk.pasteboard.publications";

NSString * const BDSKDocumentPublicationsKey = @"publications";

NSString * const BDSKDocumentCountKey = @"count";
NSString * const BDSKDocumentNameKey = @"stringValue"; // backward compatibility

// pasteboard type from Reference Miner, determined using Pasteboard Peeker
#define BDSKReferenceMinerStringPboardType @"CorePasteboardFlavorType 0x57454253"

// private keys used for storing window information in xattrs
#define BDSKMainWindowExtendedAttributeKey @"net.sourceforge.bibdesk.BDSKDocumentWindowAttributes"
#define BDSKGroupPaneWidthKey @"BDSKGroupPaneWidth"
#define BDSKSidebarWidthKey @"BDSKSidebarWidth"
#define BDSKMainTableSplitViewFractionKey @"BDSKMainTableSplitViewFractionKey"
#define BDSKWebViewFractionKey @"BDSKWebViewFractionKey"
#define BDSKDocumentWindowFrameKey @"BDSKDocumentWindowFrameKey"
#define BDSKSelectedPublicationsKey @"BDSKSelectedPublicationsKey"
#define BDSKDocumentStringEncodingKey @"BDSKDocumentStringEncodingKey"
#define BDSKDocumentScrollPercentageKey @"BDSKDocumentScrollPercentageKey"
#define BDSKSelectedGroupsKey @"BDSKSelectedGroupsKey"
#define BDSKDocumentGroupsToExpandKey @"BDSKDocumentGroupsToExpandKey"

#define BDSKDisableMigrationWarningKey @"BDSKDisableMigrationWarning"
#define BDSKRemoveExtendedAttributesFromDocumentsKey @"BDSKRemoveExtendedAttributesFromDocuments"
#define BDSKDisableDocumentExtendedAttributesKey @"BDSKDisableDocumentExtendedAttributes"
#define BDSKDisableExportAttributesKey @"BDSKDisableExportAttributes"

#pragma mark -

static inline BOOL BDSKIsSaveOperation(NSSaveOperationType saveOperation) {
    return saveOperation == NSSaveOperation || saveOperation == NSAutosaveInPlaceOperation;
}

static inline BOOL BDSKIsSaveOrSaveAsOperation(NSSaveOperationType saveOperation) {
    return saveOperation == NSSaveOperation || saveOperation == NSSaveAsOperation || saveOperation == NSAutosaveInPlaceOperation;
}

static inline BOOL BDSKIsSaveToOperation(NSSaveOperationType saveOperation) {
    return saveOperation == NSSaveToOperation;
}

@interface BibDocument ()
@property (nonatomic, strong) NSString *basePath;
@end

@implementation BibDocument

@synthesize documentWindow, statusBar, groupActionButton, groupAddButton, groupButtonView, groupButtonViewWidthConstraint, groupFieldMenu, sidePreviewButton, sidePreviewButtonView, sidePreviewButtonViewWidthConstraint, bottomPreviewButton, actionMenuButton, groupActionMenuButton, searchField, groupMenu, actionMenu, sharingMenu, publications, shownPublications, groups, documentInfo, macroResolver, documentStringEncoding, basePath, openDate;
@dynamic atomData, MODSData, endNoteData, wordXMLData, numberOfSelectedPubs, numberOfClickedOrSelectedPubs, selectedPublications, clickedOrSelectedPublications, singleSelectedPublication, selectedFileURLs, clickedOrSelectedFileURLs, selectedRemoteURLs, clickedOrSelectedRemoteURLs, selectedStringForFind;

+ (NSSet *)keyPathsForValuesAffectingValueForKey:(NSString *)key {
    NSSet *keyPaths = [super keyPathsForValuesAffectingValueForKey:key];
    if ([key isEqualToString:@"displayName"])
        keyPaths = [keyPaths setByAddingObjectsFromSet:[NSSet setWithObjects:@"fileURL", nil]];
    return keyPaths;
}

+ (BOOL)autosavesInPlace {
    return [[NSDocumentController sharedDocumentController] autosavesInPlace];
}

+ (BOOL)autosavesDrafts {
    return NO;
}

+ (void)initialize {
    BDSKINITIALIZE;
    // copy template file to application support, do this before any document may be opened
    [[NSFileManager defaultManager] copyFileFromSharedSupportToApplicationSupport:@"template.txt" overwrite:NO];
}

- (instancetype)init{
    if(self = [super init]){
        
        publications = [[BDSKPublicationsArray alloc] init];
        shownPublications = [[NSMutableArray alloc] init];
        groupedPublications = [[NSMutableArray alloc] init];
        groups = [(BDSKGroupsArray *)[BDSKGroupsArray alloc] initWithDocument:self];
        
        frontMatter = nil;
        documentInfo = [[NSMapTable alloc] initWithKeyPointerFunctions:[NSPointerFunctions caseInsensitiveStringPointerFunctions] valuePointerFunctions:[NSPointerFunctions strongObjectPointerFunctions] capacity:0];
        macroResolver = [[BDSKMacroResolver alloc] initWithOwner:self];
        
        openDate = [[NSDate alloc] init];
        
        BDSKUndoManager *newUndoManager = [[BDSKUndoManager alloc] init];
        [newUndoManager setDelegate:self];
        [self setUndoManager:newUndoManager];
        
        // these are set in windowControllerDidLoadNib: from the xattr defaults if available
        tableColumnWidths = nil;
        sortKey = nil;
        previousSortKey = nil;
        tmpSortKey = nil;
        sortGroupsKey = nil;
        lastWebViewFraction = 0.0;
        
        controlViewDisplay = 0;
        
        memset(&docFlags, 0, sizeof(docFlags));
        
        // need to set this for new documents
        documentStringEncoding = [BDSKStringEncodingManager defaultEncoding];
        
        // these are created lazily when needed
        pboardHelper = nil;
        fileSearchController = nil;
        documentSearch = nil;
        customCiteController = nil;
        toolbarItems = nil;
        
        if ([[NSUserDefaults standardUserDefaults] boolForKey:BDSKUseLocalUrlAndUrlKey] == NO && [[[NSUserDefaults standardUserDefaults] stringArrayForKey:BDSKQuickSearchFieldsKey] containsObject:BDSKSkimNotesString]) {
            notesSearchIndex = [[BDSKNotesSearchIndex alloc] initForOwner:self];
            [notesSearchIndex setDelegate:self];
        } else {
            notesSearchIndex = nil;
        }
        rowToSelectAfterDelete = -1;
    }
    return self;
}

// implement a dummy implementation for NSCoding, as the Action popup toolbar item can call this because we're the delegate of a menu item
// I consider this an AppKit bug
- (instancetype)initWithCoder:(NSCoder *)coder {
    self = nil;
    return nil;
}

- (void)encodeWithCoder:(NSCoder *)encoder {}

#pragma mark Document opening

- (NSString *)windowNibName{
        return @"BibDocument";
}

- (void)showWindows{
    NSWindowController *windowController = [[self windowControllers] firstObject];
    BOOL wasVisible = [windowController isWindowLoaded] && [[windowController window] isVisible];
    
    [super showWindows];
    
    if (docFlags.displayMigrationAlert) {
        docFlags.displayMigrationAlert = NO;
        // If a single file was migrated, this alert will be shown even if all other BibItems already use BDSKLinkedFFile.  However, I think that's an edge case, since the user had to manually add that pub in a text editor or by setting the local-url field.  Items imported or added in BD will already use BDSKLinkedFile, so this notification won't be posted.
        NSString *verify = NSLocalizedString(@"Verify", @"button title for migration alert");
        NSAlert *alert = [[NSAlert alloc] init];
        [alert setMessageText:NSLocalizedString(@"Local File and URL fields have been automatically converted", @"warning in document")];
        [alert setInformativeText:[NSString stringWithFormat:NSLocalizedString(@"These fields are being deprecated.  BibDesk now uses a more flexible storage format in place of these fields.  Choose \"%@\" to manually verify the conversion and optionally remove the old fields.  Conversion can be done at any time from the \"%@\" menu.  See the Defaults preferences for more options.", @"alert text"), verify, NSLocalizedString(@"Database", @"Database main menu title")]];
        [alert addButtonWithTitle:verify];
        [alert addButtonWithTitle:NSLocalizedString(@"Later", @"")];
        
        // @@ Should we show a check button? If the user saves the doc as-is, it'll have local-url and bdsk-file fields in it, and there will be no warning the next time it's opened.  Someone who uses a script hook to convert bdsk-file back to local-url won't want to see it, though.
        [alert setShowsSuppressionButton:YES];
        [alert setShowsHelp:YES];
        [alert setHelpAnchor:@"FileMigration"];
        
        if ([documentWindow attachedSheet]) {
            NSInteger returnCode = [alert runModal];
            if ([[alert suppressionButton] state] == NSControlStateValueOn)
                [[NSUserDefaults standardUserDefaults] setBool:YES forKey:BDSKDisableMigrationWarningKey];
            if (NSAlertFirstButtonReturn == returnCode)
                [self migrateFiles:self];
        } else {
            [alert beginSheetModalForWindow:documentWindow completionHandler:^(NSModalResponse returnCode){
                if ([[alert suppressionButton] state] == NSControlStateValueOn)
                    [[NSUserDefaults standardUserDefaults] setBool:YES forKey:BDSKDisableMigrationWarningKey];
                if (NSAlertFirstButtonReturn == returnCode)
                    [self migrateFiles:self];
            }];
        }
    }
    
    if (wasVisible == NO)
        [self runScriptHookWithName:BDSKScriptHookNameOpenDocument forPublications:nil];
}

- (void)publicationDidAutoConvertFiles {
    // display after the window loads so we can use a sheet, and the migration controller window is in front
    if (docFlags.displayMigrationAlert == NO && [[NSUserDefaults standardUserDefaults] boolForKey:BDSKDisableMigrationWarningKey] == NO)
        docFlags.displayMigrationAlert = YES;
}

- (void)windowControllerDidLoadNib:(NSWindowController *) aController
{
    [super windowControllerDidLoadNib:aController];
    
    groupViewController = [[BDSKDocumentGroupViewController alloc] init];
    [groupViewController setDocument:self];
    mainTableController = [[BDSKDocumentMainTableController alloc] init];
    [mainTableController setDocument:self];
    sidePreviewController = [[BDSKDocumentPreviewController alloc] init];
    [sidePreviewController setDocument:self];
    bottomPreviewController = [[BDSKDocumentPreviewController alloc] init];
    [bottomPreviewController setDocument:self];
    
    NSSplitViewItem *splitViewItem;
    NSViewController *centerViewController = [[NSViewController alloc] init];
    NSView *centerContentView = [[NSView alloc] init];
    [centerViewController setView:centerContentView];
    
    splitViewController = [[NSSplitViewController alloc] init];
    splitViewItem = [NSSplitViewItem sidebarWithViewController:groupViewController];
    [splitViewItem setCollapsed:NO];
    [splitViewItem setMinimumThickness:100.0];
    [splitViewController addSplitViewItem:splitViewItem];
    splitViewItem = [NSSplitViewItem splitViewItemWithViewController:centerViewController];
    [splitViewItem setMinimumThickness:150.0];
    [splitViewController addSplitViewItem:splitViewItem];
    splitViewItem = [NSSplitViewItem sidebarWithViewController:sidePreviewController];
    [splitViewItem setCollapsed:NO];
    [splitViewItem setMinimumThickness:100.0];
    [splitViewController addSplitViewItem:splitViewItem];
    
    mainSplitViewController = [[NSSplitViewController alloc] init];
    splitViewItem = [NSSplitViewItem splitViewItemWithViewController:mainTableController];
    [mainSplitViewController addSplitViewItem:splitViewItem];
    
    centerSplitViewController = [[NSSplitViewController alloc] init];
    splitViewItem = [NSSplitViewItem splitViewItemWithViewController:mainSplitViewController];
    [centerSplitViewController addSplitViewItem:splitViewItem];
    splitViewItem = [NSSplitViewItem splitViewItemWithViewController:bottomPreviewController];
    [splitViewItem setCanCollapse:YES];
    [splitViewItem setCollapsed:NO];
    [splitViewItem setMinimumThickness:50.0];
    [centerSplitViewController addSplitViewItem:splitViewItem];
    [[centerSplitViewController splitView] setVertical:NO];
    [[centerSplitViewController splitView] setDividerStyle:NSSplitViewDividerStylePaneSplitter];
    
    NSView *contentView = [documentWindow contentView];
    NSView *view = [splitViewController view];
    NSArray *constraints = @[
        [[view leadingAnchor] constraintEqualToAnchor:[contentView leadingAnchor]],
        [[contentView trailingAnchor] constraintEqualToAnchor:[view trailingAnchor]],
        [[view topAnchor] constraintEqualToAnchor:[contentView topAnchor]],
        [[statusBar topAnchor] constraintEqualToAnchor:[view bottomAnchor]]];
    [view setTranslatesAutoresizingMaskIntoConstraints:NO];
    [contentView addSubview:view];
    [NSLayoutConstraint activateConstraints:constraints];
    
    view = [centerSplitViewController view];
    controlContentView = [[NSView alloc] init];
    controlContentViewTopOrHeightConstraint = [[controlContentView heightAnchor] constraintEqualToConstant:0.0];
    [view setTranslatesAutoresizingMaskIntoConstraints:NO];
    [controlContentView setTranslatesAutoresizingMaskIntoConstraints:NO];
    [controlContentViewTopOrHeightConstraint setActive:YES];
    constraints = @[
        [[view leadingAnchor] constraintEqualToAnchor:[centerContentView leadingAnchor]],
        [[centerContentView trailingAnchor] constraintEqualToAnchor:[view trailingAnchor]],
        [[view topAnchor] constraintEqualToAnchor:[controlContentView bottomAnchor]],
        [[centerContentView bottomAnchor] constraintEqualToAnchor:[view bottomAnchor]],
        [[controlContentView leadingAnchor] constraintEqualToAnchor:[centerContentView leadingAnchor]],
        [[centerContentView trailingAnchor] constraintEqualToAnchor:[controlContentView trailingAnchor]],
        [[controlContentView topAnchor] constraintEqualToAnchor:[centerContentView topAnchor]]];
    [centerContentView addSubview:view];
    [centerContentView addSubview:controlContentView];
    [NSLayoutConstraint activateConstraints:constraints];
    
    groupOutlineView = [groupViewController outlineView];
    tableView = [mainTableController tableView];
    
    [[sidePreviewController tabView] removeTabViewItem:[[sidePreviewController tabView] tabViewItemAtIndex:BDSKPreviewDisplayTeX]];
    
    [groupOutlineView expandItem:[groupOutlineView itemAtRow:0]];
    [self selectLibraryGroup:nil];
    
    // this is the controller for the main window
    [aController setShouldCloseDocument:YES];
    
    NSUserDefaults *sud = [NSUserDefaults standardUserDefaults];
    
    docFlags.intersectGroups = [sud boolForKey:BDSKIntersectGroupsKey];
    
    // hidden default to remove xattrs; this presently occurs before we use them, but it may need to be earlier at some point
    if ([sud boolForKey:BDSKRemoveExtendedAttributesFromDocumentsKey] && [self fileURL])
        [[SKNExtendedAttributeManager sharedNoSplitManager] removeAllExtendedAttributesAtPath:[[self fileURL] path] traverseLink:YES error:NULL];
    
    [self setupToolbar];
    
    // First remove the statusbar if we should, as it affects proper resizing of the window and splitViews
    [statusBar setAlignment:NSTextAlignmentCenter];
	if ([sud boolForKey:BDSKShowStatusBarKey] == NO)
		[self toggleStatusBar:nil];
    
    BDSKPreviewDisplay previewDisplay = [self integerForStickySetupKey:BDSKBottomPreviewDisplayKey];
    if (previewDisplay == BDSKPreviewDisplayTeX && [[NSUserDefaults standardUserDefaults] boolForKey:BDSKUsesTeXKey] == NO)
        previewDisplay = BDSKPreviewDisplayText;
    [bottomPreviewController setPreviewDisplay:previewDisplay];
    [bottomPreviewController setPreviewDisplayTemplate:[self objectForStickySetupKey:BDSKBottomPreviewDisplayTemplateKey]];
    
    [bottomPreviewButton setMenu:[bottomPreviewButton menu] forSegment:0];
    [bottomPreviewButton setMenu:nil];
    [bottomPreviewButton setEnabled:[sud boolForKey:BDSKUsesTeXKey] forSegment:BDSKPreviewDisplayTeX];
    [bottomPreviewButton selectSegmentWithTag:previewDisplay];
    
    previewDisplay = [self integerForStickySetupKey:BDSKSidePreviewDisplayKey];
    [sidePreviewController setPreviewDisplay:previewDisplay];
    [sidePreviewController setPreviewDisplayTemplate:[self objectForStickySetupKey:BDSKSidePreviewDisplayTemplateKey]];
    
    [sidePreviewButton setMenu:[sidePreviewButton menu] forSegment:0];
    [sidePreviewButton setMenu:nil];
    [sidePreviewButton selectSegmentWithTag:previewDisplay];
    
    // this gives NSZeroRect for incompatible or nil values
    NSRect frameRect = NSRectFromString([self objectForSetupKey:BDSKDocumentWindowFrameKey defaultValue:nil]);
    
    [aController setWindowFrameAutosaveNameOrCascade:@"Main Window Frame Autosave" setFrame:frameRect];
    
    NSSplitView *splitView = [splitViewController splitView];
    CGFloat width = [self doubleForStickySetupKey:BDSKGroupPaneWidthKey defaultValue:-1.0];
    if (width > 0.0)
        [splitView setPosition:width ofDividerAtIndex:0];
    else if (width >= 0.0)
        [[[splitViewController splitViewItems] firstObject] setCollapsed:YES];
    width = [self doubleForStickySetupKey:BDSKSidebarWidthKey defaultValue:-1.0];
    if (width > 0.0)
        [splitView setPosition:NSWidth([splitView bounds]) - width - [splitView dividerThickness] ofDividerAtIndex:1];
    else if (width >= 0.0)
        [[[splitViewController splitViewItems] lastObject] setCollapsed:YES];
    CGFloat fraction = [self doubleForStickySetupKey:BDSKMainTableSplitViewFractionKey defaultValue:-1.0];
    if (fraction > 0.0) {
        splitView = [centerSplitViewController splitView];
        [splitView setPosition:round((1.0 - fraction) * fmax(1.0, NSHeight([splitView frame]) - [splitView dividerThickness])) ofDividerAtIndex:0];
    } else if (fraction >= 0.0) {
        [[[centerSplitViewController splitViewItems] lastObject] setCollapsed:YES];
    }
    
    [statusBar layoutSubtreeIfNeeded];
    [self handleCenterPaneFrameChanged:nil];
    
    lastWebViewFraction = [self doubleForSetupKey:BDSKWebViewFractionKey defaultValue:0.0];
    
    tableColumnWidths = [self objectForSetupKey:BDSKColumnWidthsKey defaultValue:nil];
    [tableView setupTableColumnsWithIdentifiers:[self objectForStickySetupKey:BDSKShownColsNamesKey]];
    sortKey = [self objectForStickySetupKey:BDSKDefaultSortedTableColumnKey];
    docFlags.sortDescending = [self boolForStickySetupKey:BDSKDefaultSortedTableColumnIsDescendingKey];
    previousSortKey = [self objectForStickySetupKey:BDSKDefaultSubsortedTableColumnKey];
    docFlags.previousSortDescending = [self boolForStickySetupKey:BDSKDefaultSubsortedTableColumnIsDescendingKey];
    if (previousSortKey == nil) {
        previousSortKey = sortKey;
        docFlags.previousSortDescending = docFlags.sortDescending;
    }
    [tableView setHighlightedTableColumn:[tableView tableColumnWithIdentifier:sortKey]];
    
    sortGroupsKey = [self objectForStickySetupKey:BDSKSortGroupsKey];
    docFlags.sortGroupsDescending = [self boolForStickySetupKey:BDSKSortGroupsDescendingKey];
    // don't use setter, because we don't want to change the prefs here, and the value should be nil at this point
    NSArray *currentGroupFields = [self objectForStickySetupKey:BDSKCurrentGroupFieldsKey];
    for (NSString *groupField in currentGroupFields)
        [groups addCategoryParent:[[BDSKCategoryParentGroup alloc] initWithKey:groupField]];
    
    FVFileView *fileView = [sidePreviewController fileView];
    FVDisplayMode displayMode = [self integerForStickySetupKey:BDSKSideFileViewDisplayModeKey];
    CGFloat iconScale;
    [fileView setDisplayMode:displayMode];
    if (displayMode == FVDisplayModeGrid) {
        iconScale = [self doubleForStickySetupKey:BDSKSideFileViewIconScaleKey];
        if (iconScale < 0.00001)
            [fileView setDisplayMode:FVDisplayModeColumn];
        else
            [fileView setIconScale:iconScale];
    }

    fileView = [bottomPreviewController fileView];
    displayMode = [self integerForStickySetupKey:BDSKBottomFileViewDisplayModeKey];
    [fileView setDisplayMode:displayMode];
    if (displayMode == FVDisplayModeGrid) {
        iconScale = [self doubleForStickySetupKey:BDSKBottomFileViewIconScaleKey];
        if (iconScale < 0.00001)
            [fileView setDisplayMode:FVDisplayModeRow];
        else
            [fileView setIconScale:iconScale];
    }
    
    [fileView setBackgroundColor:[[NSColor controlAlternatingRowBackgroundColors] lastObject]];
    
    [[sidePreviewController textView] setScaleFactor:[self doubleForSetupKey:BDSKSidePreviewScaleFactorKey defaultValue:1.0]];
    [[bottomPreviewController textView] setScaleFactor:[self doubleForSetupKey:BDSKBottomPreviewScaleFactorKey defaultValue:1.0]];
    
    [bottomPreviewController setPDFScaleFactor:[self doubleForSetupKey:BDSKPreviewPDFScaleFactorKey defaultValue:0.0]];
    
    colorLabelWell = [[BDSKColorLabelWell alloc] initWithFrame:NSMakeRect(0.0, 0.0, 198, 36.0)];
    if (@available(macOS 11.0, *))
        [colorLabelWell setMargin:14.0];
    else
        [colorLabelWell setMargin:20.0];
    [colorLabelWell setShowLabel:YES];
    [colorLabelWell sizeToFit];
    [colorLabelWell setColor:[NSColor clearSRGBColor]];
    [colorLabelWell setAction:@selector(changeColorLabel:)];
    [colorLabelWell setTarget:self];
    
    NSInteger idx = [actionMenu indexOfItemWithTarget:self andAction:@selector(changeMainTableFont:)];
    if (idx == -1)
        idx = [actionMenu numberOfItems];
    NSMenuItem *item = [[NSMenuItem alloc] init];
    [item setView:colorLabelWell];
    [actionMenu insertItem:[NSMenuItem separatorItem] atIndex:idx];
    [actionMenu insertItem:item atIndex:idx];
    
	// ImagePopUpButtons setup
	[actionMenuButton setMenu:actionMenu];
	[groupActionMenuButton setMenu:groupMenu];
    
    // array of BDSKSharedGroup objects and zeroconf support, doesn't do anything when already enabled
    // we don't do this in appcontroller as we want our data to be loaded
    if([sud boolForKey:BDSKShouldLookForSharedFilesKey]){
        if([[BDSKSharingBrowser sharedBrowser] isBrowsing])
            // force an initial update of the tableview, if browsing is already in progress
            [self handleSharedGroupsChangedNotification:nil];
        else
            [[BDSKSharingBrowser sharedBrowser] enableSharedBrowsing];
    }
    if([sud boolForKey:BDSKShouldShareFilesKey])
        [[BDSKSharingServer sharedServer] enableSharing];
    
    // The UI update from setPublications is too early when loading a new document
    [self updateFilteringGroups];
    
    // this shouldn't be necessary
    [documentWindow recalculateKeyViewLoop];
    [documentWindow makeFirstResponder:tableView];
    
    [self registerForNotifications];
    
    [self startObserving];
    
    NSArray *groupsToExpand = [self objectForSetupKey:BDSKDocumentGroupsToExpandKey defaultValue:nil];
    // this will automatically sort the expanded groups and set their sort descriptors
    for (BDSKParentGroup *parent in groups) {
        if (parent != [groups libraryParent] && (groupsToExpand == nil || [groupsToExpand containsObject:[parent identifier]]))
            [groupOutlineView expandItem:parent];
    }
    
    NSData *groupData = [self objectForSetupKey:BDSKSelectedGroupsKey defaultValue:nil];
    if ([groupData length]) {
        NSArray *groupsToSelect = [NSKeyedUnarchiver unarchivedObjectOfClasses:[NSSet setWithObjects:[NSArray class], [BDSKGroup class], nil] fromData:groupData error:NULL];
        if ([groupsToSelect count]) {
            groupsToSelect = [self currentEquivalentGroups:groupsToSelect];
            if ([groupsToSelect count])
                [self selectGroups:groupsToSelect];
        }
    }
    
    [self selectItemsForCiteKeys:[self objectForSetupKey:BDSKSelectedPublicationsKey defaultValue:@[]] selectLibrary:NO];
    
    // this gives NSZeroPoint when the value is incompatible or missing
    NSPoint scrollPoint = NSPointFromString([self objectForSetupKey:BDSKDocumentScrollPercentageKey defaultValue:nil]);
    [tableView setScrollPositionAsPercentage:scrollPoint];
    
    [self performSelectorOnce:@selector(doUpdatePreviews) withObject:nil afterDelay:0.0];
}

#pragma mark Document closing

- (void)document:(NSDocument *)doc shouldClose:(BOOL)shouldClose contextInfo:(void *)contextInfo {
    NSInvocation *invocation = (NSInvocation *)CFBridgingRelease(contextInfo);
    if (invocation) {
        __unsafe_unretained NSDocument *theDoc = doc;
        [invocation setArgument:&theDoc atIndex:2];
        [invocation setArgument:&shouldClose atIndex:3];
        // delay the closing when the document saved and we want to run a script hook
        if (shouldClose && docFlags.isSaving) {
            shouldCloseInvocation = invocation;
        } else {
            [invocation invoke];
        }
    }
}

- (void)canCloseDocumentWithDelegate:(id)delegate shouldCloseSelector:(SEL)shouldCloseSelector contextInfo:(void *)contextInfo {
    NSInvocation *invocation = nil;
    if (delegate && shouldCloseSelector) {
        invocation = [NSInvocation invocationWithTarget:delegate selector:shouldCloseSelector];
        [invocation setArgument:&contextInfo atIndex:4];
    }
    [super canCloseDocumentWithDelegate:self shouldCloseSelector:@selector(document:shouldClose:contextInfo:) contextInfo:(void *)CFBridgingRetain(invocation)];
}

- (BOOL)windowShouldClose:(id)sender {
    // closing the main window during Lion FullScreen mode leads to a crash https://sourceforge.net/tracker/?func=detail&aid=3529044&group_id=61487&atid=497423
    //if (([documentWindow styleMask] & NSWindowStyleMaskFullScreen) != 0)
      //  return NO;
    return YES;
}

- (void)windowWillClose:(NSNotification *)notification{
        
    docFlags.isDocumentClosed = YES;
    
    // remove all queued invocations
    [[self class] cancelPreviousPerformRequestsWithTarget:self];
    
    [documentSearch terminate];
    [fileSearchController terminateForDocumentURL:[self fileURL]];
    [fileSearchController setDelegate:nil];
    [notesSearchIndex terminate];
    
    [self saveWindowSetupInExtendedAttributesAtURL:[self fileURL] forEncoding:[self documentStringEncoding] resetLocal:NO];
    
    // reset the previewer; don't send [self updatePreviews:] here, as the tableview will be gone by the time the queue posts the notification
    if ([self numberOfSelectedPubs] != 0)
        [self updateSharedPreviewerIfNeeded];

    // always release these on the main thread, many need cleanup on the main thread,
    // and having dispatch_sync for every one seperately is inefficient
    [groups setValue:nil forKey:@"document"];
    groups = nil;
    // the outline view retains its items, so clean them up as well
    [groupOutlineView reloadData];
    
    [pboardHelper setDelegate:nil];
    pboardHelper = nil;
    
    // this will also reset delegate etc from their views
    [sidePreviewController setDocument:nil];
    [bottomPreviewController setDocument:nil];
    [mainTableController setDocument:nil];
    [groupViewController setDocument:nil];
    
    [[self undoManager] removeAllActions];
    [(BDSKUndoManager *)[self undoManager] setDelegate:nil];
    
    [self endObserving];
    
    // discard completions from temporary draft documents, but keep them from saved ones
    if ([self fileURL] == nil)
        [[BDSKCompletionManager sharedManager] removeCompletionsFromItems:publications];
    
    // workaround for crash: to reproduce, create empty doc, hit cmd-n for new editor window, then cmd-q to quit, choose "don't save"; this results in an -undoManager message to the dealloced document
    [publications setValue:nil forKey:@"owner"];
    
    changedPublications = nil;
    
    // safety call here, in case the pasteboard is retaining the document; we don't want notifications after the window closes, since all the pointers to UI elements will be garbage
    [[NSNotificationCenter defaultCenter] removeObserver:self];
}

- (id)windowWillReturnFieldEditor:(NSWindow *)sender toObject:(id)anObject {
    if ([self displaysControlView:BDSKControlViewWebGroup] && [webGroupViewController respondsToSelector:_cmd])
        return [webGroupViewController windowWillReturnFieldEditor:sender toObject:anObject];
    return nil;
}

- (void)updateChangeCount:(NSDocumentChangeType)change {
    [super updateChangeCount:change];
    if (change == NSChangeDone || change == NSChangeRedone)
        ++changeCount;
    else if (changeCount == NSChangeUndone)
        --changeCount;
    else if (change == NSChangeCleared)
        changeCount = 0;
}

- (void)updateChangeCountWithToken:(id)changeCountToken forSaveOperation:(NSSaveOperationType)saveOperation {
    [super updateChangeCountWithToken:changeCountToken forSaveOperation:saveOperation];
    if (saveOperation == NSSaveOperation || saveOperation == NSSaveAsOperation)
        changeCount = 0;
}

- (BOOL)undoManagerShouldUndoChange:(NSUndoManager *)sender{
    if ([[self class] autosavesInPlace] ? changeCount == 0 : [self isDocumentEdited] == NO) {
        NSAlert *alert = [[NSAlert alloc] init];
        [alert setMessageText:NSLocalizedString(@"Warning", @"Message in alert dialog")];
        [alert setInformativeText:NSLocalizedString(@"You are about to undo past the last point this file was saved. Do you want to do this?", @"Informative text in alert dialog")];
        [alert addButtonWithTitle:NSLocalizedString(@"Yes", @"Button title")];
        [alert addButtonWithTitle:NSLocalizedString(@"No", @"Button title")];

        NSInteger rv = [alert runModal];
        if (rv == NSAlertSecondButtonReturn)
            return NO;
    }
    return YES;
}

#pragma mark Setup from extended attributes

- (id)objectFromExtendedAttributesForSetupKey:(NSString *)key {
    if (mainWindowSetupDictionary == nil) {
        if ([self fileURL]) {
            mainWindowSetupDictionary = [[SKNExtendedAttributeManager sharedNoSplitManager] propertyListFromExtendedAttributeNamed:BDSKMainWindowExtendedAttributeKey atPath:[[self fileURL] path] traverseLink:YES error:NULL];
            if (mainWindowSetupDictionary && [mainWindowSetupDictionary isKindOfClass:[NSDictionary class]] == NO) {
                NSLog(@"Window setup EAs had wrong class %@", [mainWindowSetupDictionary class]);
                mainWindowSetupDictionary = nil;
            }
        }
        if (nil == mainWindowSetupDictionary)
            mainWindowSetupDictionary = @{};
    }
    return [mainWindowSetupDictionary objectForKey:key];
}

- (void)saveWindowSetupInExtendedAttributesAtURL:(NSURL *)anURL forEncoding:(NSStringEncoding)encoding resetLocal:(BOOL)reset {
    
    NSString *path = [anURL path];
    NSMutableDictionary *dictionary = nil;
    
    if (path && [[NSUserDefaults standardUserDefaults] boolForKey:BDSKDisableDocumentExtendedAttributesKey] == NO) {
        
        // We could set each of these as a separate attribute name on the file, but then we'd need to muck around with prepending net.sourceforge.bibdesk. to each key, and that seems messy.
        if (mainWindowSetupDictionary == nil)
            [self objectFromExtendedAttributesForSetupKey:@""];
        dictionary = [mainWindowSetupDictionary mutableCopy];
        
        [dictionary setObject:[[[tableView tableColumnIdentifiers] arrayByRemovingObject:BDSKImportOrderString] arrayByRemovingObject:BDSKRelevanceString] forKey:BDSKShownColsNamesKey];
        [dictionary setObject:[self currentTableColumnWidthsAndIdentifiers] forKey:BDSKColumnWidthsKey];
        [dictionary setObject:sortKey ?: BDSKTitleString forKey:BDSKDefaultSortedTableColumnKey];
        [dictionary setObject:[NSNumber numberWithBool:docFlags.sortDescending] forKey:BDSKDefaultSortedTableColumnIsDescendingKey];
        if (previousSortKey) {
            [dictionary setObject:previousSortKey forKey:BDSKDefaultSubsortedTableColumnKey];
            [dictionary setObject:[NSNumber numberWithBool:docFlags.previousSortDescending] forKey:BDSKDefaultSubsortedTableColumnIsDescendingKey];
        }
        [dictionary setObject:sortGroupsKey forKey:BDSKSortGroupsKey];
        [dictionary setObject:[NSNumber numberWithBool:docFlags.sortGroupsDescending] forKey:BDSKSortGroupsDescendingKey];
        [dictionary setObject:NSStringFromRect([documentWindow frame]) forKey:BDSKDocumentWindowFrameKey];
        NSSplitViewItem *item = [[splitViewController splitViewItems] firstObject];
        [dictionary setObject:[NSNumber numberWithDouble:[item isCollapsed] ? 0.0 : NSWidth([[[item viewController] view] frame])] forKey:BDSKGroupPaneWidthKey];
        item = [[splitViewController splitViewItems] lastObject];
        [dictionary setObject:[NSNumber numberWithDouble:[item isCollapsed] ? 0.0 : NSWidth([[[item viewController] view] frame])] forKey:BDSKSidebarWidthKey];
        if ([self displaysControlView:BDSKControlViewWebGroup] == NO) {
            item = [[centerSplitViewController splitViewItems] lastObject];
            CGFloat fraction = 0.0;
            if ([item isCollapsed] == NO) {
                NSSplitView *splitView = [centerSplitViewController splitView];
                fraction = NSHeight([[[item viewController] view] frame]) / fmax(1.0, NSHeight([splitView frame]) - [splitView dividerThickness]);
            }
            [dictionary setObject:[NSNumber numberWithDouble:fraction] forKey:BDSKMainTableSplitViewFractionKey];
        }
        [dictionary setObject:[NSNumber numberWithDouble:lastWebViewFraction] forKey:BDSKWebViewFractionKey];
        [dictionary setObject:[self currentGroupFields] forKey:BDSKCurrentGroupFieldsKey];
        
        // we can't just use -documentStringEncoding, because that may be different for SaveTo
        if (encoding != BDSKNoStringEncoding)
            [dictionary setObject:[NSNumber numberWithUnsignedInteger:encoding] forKey:BDSKDocumentStringEncodingKey];
        
        // encode groups so we can select them later with isEquivalent: (saving row indexes would not be as reliable)
        [dictionary setObject:([self hasGroupTypeSelected:BDSKExternalGroupType | BDSKLibraryGroupType] ? [NSData data] : [NSKeyedArchiver archivedDataWithRootObject:[self selectedGroups] requiringSecureCoding:YES error:NULL]) forKey:BDSKSelectedGroupsKey];
        
        NSArray *selectedKeys = [[self selectedPublications] valueForKey:@"citeKey"];
        if ([selectedKeys count] == 0 || [self hasGroupTypeSelected:BDSKExternalGroupType])
            selectedKeys = @[];
        [dictionary setObject:selectedKeys forKey:BDSKSelectedPublicationsKey];
        [dictionary setObject:NSStringFromPoint([tableView scrollPositionAsPercentage]) forKey:BDSKDocumentScrollPercentageKey];
        
        [dictionary setObject:[NSNumber numberWithInteger:[bottomPreviewController previewDisplay]] forKey:BDSKBottomPreviewDisplayKey];
        [dictionary setObject:[bottomPreviewController previewDisplayTemplate] forKey:BDSKBottomPreviewDisplayTemplateKey];
        [dictionary setObject:[NSNumber numberWithInteger:[sidePreviewController previewDisplay]] forKey:BDSKSidePreviewDisplayKey];
        [dictionary setObject:[sidePreviewController previewDisplayTemplate] forKey:BDSKSidePreviewDisplayTemplateKey];
        
        FVFileView *fileView = [bottomPreviewController fileView];
        [dictionary setObject:[NSNumber numberWithInteger:[fileView displayMode]] forKey:BDSKBottomFileViewDisplayModeKey];
        [dictionary setObject:[NSNumber numberWithDouble:([fileView displayMode] == FVDisplayModeGrid ? [fileView iconScale] : 0.0)] forKey:BDSKBottomFileViewIconScaleKey];
        fileView = [sidePreviewController fileView];
        [dictionary setObject:[NSNumber numberWithInteger:[fileView displayMode]] forKey:BDSKSideFileViewDisplayModeKey];
        [dictionary setObject:[NSNumber numberWithDouble:([fileView displayMode] == FVDisplayModeGrid ? [fileView iconScale] : 0.0)] forKey:BDSKSideFileViewIconScaleKey];
        
        [dictionary setObject:[NSNumber numberWithDouble:[[bottomPreviewController textView] scaleFactor]] forKey:BDSKBottomPreviewScaleFactorKey];
        [dictionary setObject:[NSNumber numberWithDouble:[[sidePreviewController textView] scaleFactor]] forKey:BDSKSidePreviewScaleFactorKey];
        
        [dictionary setObject:[NSNumber numberWithDouble:[bottomPreviewController PDFScaleFactor]] forKey:BDSKPreviewPDFScaleFactorKey];
        
        if(fileSearchController){
            [dictionary setObject:[fileSearchController sortDescriptorData] forKey:BDSKFileContentSearchSortDescriptorKey];
        }
        
        NSMutableArray *groupsToExpand = [NSMutableArray array];
        for (BDSKParentGroup *parent in groups) {
            if (parent != [groups libraryParent] && [groupOutlineView isItemExpanded:parent])
                [groupsToExpand addObject:[parent identifier]];
            
        }
        [dictionary setObject:groupsToExpand forKey:BDSKDocumentGroupsToExpandKey];
        
        NSError *error;
        
        if ([[SKNExtendedAttributeManager sharedNoSplitManager] setExtendedAttributeNamed:BDSKMainWindowExtendedAttributeKey 
                                                  toPropertyListValue:dictionary
                                                               atPath:path options:0 error:&error] == NO) {
            NSLog(@"failed to save EAs for %@: %@", self, error);
            if ([[error domain] isEqualToString:NSPOSIXErrorDomain] && [error code] == E2BIG) {
                // the dictionary was too big, remove the items that are most likely to cause this as they can grow indefinitely
                [dictionary removeObjectForKey:BDSKSelectedPublicationsKey]; 
                [dictionary removeObjectForKey:BDSKSelectedGroupsKey]; 
                if ([[SKNExtendedAttributeManager sharedNoSplitManager] setExtendedAttributeNamed:BDSKMainWindowExtendedAttributeKey 
                                                          toPropertyListValue:dictionary
                                                                       atPath:path options:0 error:&error] == NO) {
                    NSLog(@"failed to save partial EAs for %@: %@", self, error);
                }
            }
        }
        
        if (reset)
            mainWindowSetupDictionary = [dictionary copy];
    }
}

- (BOOL)boolForStickySetupKey:(NSString *)key {
    id value = [self objectFromExtendedAttributesForSetupKey:key];
    return [value respondsToSelector:@selector(boolValue)] ? [value boolValue] : [[NSUserDefaults standardUserDefaults] boolForKey:key];
}

- (NSInteger)integerForStickySetupKey:(NSString *)key {
    id value = [self objectFromExtendedAttributesForSetupKey:key];
    return [value respondsToSelector:@selector(integerValue)] ? [value integerValue] : [[NSUserDefaults standardUserDefaults] integerForKey:key];
}

- (double)doubleForStickySetupKey:(NSString *)key {
    id value = [self objectFromExtendedAttributesForSetupKey:key];
    return [value respondsToSelector:@selector(doubleValue)] ? [value doubleValue] : [[NSUserDefaults standardUserDefaults] doubleForKey:key];
}

- (id)objectForStickySetupKey:(NSString *)key {
    return [self objectFromExtendedAttributesForSetupKey:key] ?: [[NSUserDefaults standardUserDefaults] objectForKey:key];
}

- (NSInteger)integerForSetupKey:(NSString *)key defaultValue:(NSInteger)defaultValue {
    id value = [self objectFromExtendedAttributesForSetupKey:key];
    return [value respondsToSelector:@selector(integerValue)] ? [value integerValue] : defaultValue;
}

- (double)doubleForSetupKey:(NSString *)key defaultValue:(double)defaultValue {
    id value = [self objectFromExtendedAttributesForSetupKey:key];
    return [value respondsToSelector:@selector(doubleValue)] ? [value doubleValue] : defaultValue;
}

- (id)objectForSetupKey:(NSString *)key defaultValue:(id)defaultValue {
    return [self objectFromExtendedAttributesForSetupKey:key] ?: defaultValue;
}

- (double)doubleForStickySetupKey:(NSString *)key defaultValue:(double)defaultValue {
    id value = [self objectForStickySetupKey:key];
    return [value respondsToSelector:@selector(doubleValue)] ? [value doubleValue] : defaultValue;
}

#pragma mark -
#pragma mark BDSKOwner protocol

// the following 3 are needed for the BDSKOwner protocol
- (NSUndoManager *)undoManager {
    return [super undoManager];
}

- (NSURL *)fileURL {
    return [super fileURL];
}

- (void)setFileURL:(NSURL *)absoluteURL{
    [super setFileURL:absoluteURL];
    [self setBasePath:[[[absoluteURL URLByStandardizingPath] URLByDeletingLastPathComponent] path]];
    [self updateFileViews];
    [self updatePreviews];
    [[NSNotificationCenter defaultCenter] postNotificationName:BDSKDocumentFileURLDidChangeNotification object:self];
}

- (void)setBasePath:(NSString *)newBasePath {
    if ([newBasePath isEqualToString:basePath] == NO) {
        basePath = newBasePath;
        if (basePath)
            [publications makeObjectsPerformSelector:@selector(basePathDidChange)];
    }
}

- (BOOL)isDocument{
    return YES;
}

- (NSWindow *)windowForSheetForObject:(id)object {
    if ([object isKindOfClass:[BibItem class]]) {
        BDSKEditor *editor = [self editorForPublication:object];
        if (editor)
            return [editor window];
    }
    return [self windowForSheet];
}

#pragma mark Publications acessors

// This is not undoable!
- (void)setPublications:(NSArray *)newPubs{
    [[BDSKCompletionManager sharedManager] removeCompletionsFromItems:publications];
    
    [publications setValue:nil forKey:@"owner"];
    [publications setArray:newPubs];
    [publications setValue:self forKey:@"owner"];
    
    [[BDSKCompletionManager sharedManager] addCompletionsFromItems:publications];
    
    [notesSearchIndex resetWithPublications:newPubs];
    [fileSearchController resetWithPublications:newPubs];
}

- (void)insertPublications:(NSArray *)pubs atIndexes:(NSIndexSet *)indexes{
    // this assertion is only necessary to preserve file order for undo
    NSParameterAssert([indexes count] == [pubs count]);
    [[[self undoManager] prepareWithInvocationTarget:self] removePublicationsAtIndexes:indexes];
		
	[publications insertObjects:pubs atIndexes:indexes];        
    
	[pubs setValue:self forKey:@"owner"];
	
    [[BDSKCompletionManager sharedManager] addCompletionsFromItems:pubs];

    NSDictionary *notifInfo = @{BDSKDocumentPublicationsKey:pubs};
	[[NSNotificationCenter defaultCenter] postNotificationName:BDSKDocumentDidAddItemNotification
														object:self
													  userInfo:notifInfo];
}

- (void)addPublications:(NSArray *)pubs{
    [self insertPublications:pubs atIndexes:[NSIndexSet indexSetWithIndexesInRange:NSMakeRange(0,[pubs count])]];
}

- (void)addPublication:(BibItem *)pub{
    // insert new pubs at the beginning, so item number is handled properly
    [self insertPublications:@[pub] atIndexes:[NSIndexSet indexSetWithIndex:0]];
}

- (void)removePublicationsAtIndexes:(NSIndexSet *)indexes{
    NSArray *pubs = [publications objectsAtIndexes:indexes];
	[[[self undoManager] prepareWithInvocationTarget:self] insertPublications:pubs atIndexes:indexes];
	
    NSDictionary *notifInfo = @{BDSKDocumentPublicationsKey:pubs};
	[[NSNotificationCenter defaultCenter] postNotificationName:BDSKDocumentWillRemoveItemNotification
														object:self
													  userInfo:notifInfo];	
    
    [[groups lastImportGroup] removePublicationsInArray:pubs];
    [[groups staticGroups] makeObjectsPerformSelector:@selector(removePublicationsInArray:) withObject:pubs];
    
	[publications removeObjectsAtIndexes:indexes];
	
    [[BDSKCompletionManager sharedManager] removeCompletionsFromItems:pubs];
    
    [pubs setValue:nil forKey:@"owner"];
    NSFileManager *fm = [NSFileManager defaultManager];
    for (BibItem *pub in pubs)
        [fm removeSpotlightCacheFileForCiteKey:[pub citeKey]];
	
    notifInfo = @{BDSKDocumentPublicationsKey:pubs};
	[[NSNotificationCenter defaultCenter] postNotificationName:BDSKDocumentDidRemoveItemNotification
														object:self
													  userInfo:notifInfo];
}

- (void)removePublications:(NSArray *)pubs{
    [self removePublicationsAtIndexes:[publications indexesOfObjectsIdenticalTo:pubs]];
}

- (void)removePublication:(BibItem *)pub{
    [self removePublicationsAtIndexes:[NSIndexSet indexSetWithIndex:[publications indexOfObjectIdenticalTo:pub]]];
}

#pragma mark Document Info

- (void)setDocumentInfo:(NSMapTable *)docInfo{
    if (docInfo != documentInfo) {
        [[[self undoManager] prepareWithInvocationTarget:self] setDocumentInfo:[documentInfo copy]];
        documentInfo = [docInfo copy];
    }
}

- (NSString *)documentInfoForKey:(NSString *)key{
    return [documentInfo objectForKey:key];
}

- (void)setDocumentInfo:(NSString *)value forKey:(NSString *)key {
    [[[self undoManager] prepareWithInvocationTarget:self] setDocumentInfo:[documentInfo objectForKey:key] forKey:key];
    if (value)
        [documentInfo setObject:value forKey:key];
    else
        [documentInfo removeObjectForKey:key];
}

- (id)valueForUndefinedKey:(NSString *)key{
    return [self documentInfoForKey:key];
}

- (NSString *)documentInfoString{
    NSMutableString *string = [NSMutableString stringWithString:@"@bibdesk_info{document_info"];
    for (NSString *key in documentInfo) 
        [string appendStrings:@",\n\t", [key lowercaseString], @" = ", [[self documentInfoForKey:key] stringAsBibTeXString], nil];
    [string appendString:@"\n}\n"];
    
    return string;
}

#pragma mark -
#pragma mark Document reading

- (BOOL)checkEncoding:(NSStringEncoding *)encodingPtr forURL:(NSURL *)absoluteURL error:(NSError **)outError {
    // make sure we reread the setup from extended attributes from the file, in particular on revert
    mainWindowSetupDictionary = nil;
    
    NSStringEncoding encoding = *encodingPtr;
    
    // This is only a sanity check; an encoding of 0 is not valid, so is a signal we should ignore xattrs; could only check for public.text UTIs, but it will be zero if it was never written (and we don't warn in that case).  The user can do many things to make the attribute incorrect, so this isn't very robust.
    NSStringEncoding encodingFromFile = [self integerForSetupKey:BDSKDocumentStringEncodingKey defaultValue:BDSKNoStringEncoding];
    
    if (encodingFromFile == BDSKNoStringEncoding)
        encodingFromFile = [[NSFileManager defaultManager] appleStringEncodingAtURL:absoluteURL error:NULL] ?: BDSKNoStringEncoding;
    
    if (encodingFromFile == BDSKNoStringEncoding || encodingFromFile == encoding)
        return YES;
    
    if (outError) {
        NSMutableDictionary *userInfo = [NSMutableDictionary dictionary];
        [userInfo setValue:NSLocalizedString(@"Incorrect encoding", @"Message in alert dialog when opening a document with different encoding") forKey:NSLocalizedDescriptionKey];
        [userInfo setValue:[NSString stringWithFormat:NSLocalizedString(@"BibDesk tried to open the document using encoding %@, but it should have been opened with encoding %@.", @"Informative text in alert dialog when opening a document with different encoding"), [NSString localizedNameOfStringEncoding:encoding], [NSString localizedNameOfStringEncoding:encodingFromFile]] forKey:NSLocalizedRecoverySuggestionErrorKey];
        [userInfo setValue:absoluteURL forKey:NSURLErrorKey];
        [userInfo setValue:[NSNumber numberWithUnsignedInteger:encoding] forKey:NSStringEncodingErrorKey];
        NSError *error = [NSError localErrorWithCode:kBDSKStringEncodingError userInfo:userInfo];
        *outError = error;
    }
    
    // If we allow the user to reopen here, NSDocumentController puts up an open failure here when we return NO from this instance, and the message appears after the successfully opened file is on-screen...which is confusing, to say the least.
    NSAlert *alert = [[NSAlert alloc] init];
    [alert setMessageText:NSLocalizedString(@"Incorrect encoding", @"error title when opening file")];
    [alert setInformativeText:[NSString stringWithFormat:NSLocalizedString(@"The document will be opened with encoding %@, but it was previously saved with encoding %@.  You should cancel opening and then reopen with the correct encoding.", @"Informative text in alert dialog when opening a document with different encoding"), [NSString localizedNameOfStringEncoding:encoding], [NSString localizedNameOfStringEncoding:encodingFromFile]]];
    [alert addButtonWithTitle:NSLocalizedString(@"Cancel", @"Button title")];
    [alert addButtonWithTitle:NSLocalizedString(@"Reopen", @"Button title")];
    [alert addButtonWithTitle:NSLocalizedString(@"Ignore", @"Button title")];
    
    NSInteger rv = [alert runModal];
    
    if (rv == NSAlertFirstButtonReturn) {
        // the user said to give up
        return NO;
    } else if (rv == NSAlertSecondButtonReturn) {
        // we just use the encoding which was used for saving
        *encodingPtr = encodingFromFile;
        return YES;
    } else {
        NSLog(@"User ignored encoding alert");
        return YES;
    }
}

- (BOOL)readFromBibTeXData:(NSData *)data string:(NSString *)string fromURL:(NSURL *)absoluteURL encoding:(NSStringEncoding)encoding error:(NSError **)outError {
    NSURL *fileURL = absoluteURL;
    NSStringEncoding parserEncoding = encoding;
    
    if ([BDSKBibTeXParser isUnparseableEncoding:encoding]) {
        if (string == nil)
            string = [[NSString alloc] initWithData:data encoding:encoding];
        if([string canBeConvertedToEncoding:NSUTF8StringEncoding]){
            data = [string dataUsingEncoding:NSUTF8StringEncoding];
            fileURL = [[NSFileManager defaultManager] temporaryFileURLWithBasename:[fileURL lastPathComponent]];
            [data writeToURL:fileURL atomically:YES];
            parserEncoding = NSUTF8StringEncoding;
        }else{
            NSLog(@"Unable to convert data from encoding %@ to UTF-8", [NSString localizedNameOfStringEncoding:encoding]);
        }
    }
    
    NSError *error = nil;
    NSArray *newPubs;
    NSMapTable *newMacros = nil;
    NSDictionary *newGroups = nil;
    NSDictionary *newDocumentInfo = nil;
    NSString *newFrontMatter = nil;
    
    newPubs = [BDSKBibTeXParser itemsFromData:data macros:&newMacros documentInfo:&newDocumentInfo groups:&newGroups frontMatter:&newFrontMatter filePath:[fileURL path] owner:self encoding:parserEncoding error:&error];
    
    // @@ move this to NSDocumentController; need to figure out where to add it, though
    // @@ should we check for kBDSKBibTeXParserFailed instead? The difference is whether we ignore warnings for circular macros (kBDSKParserIgnoredFrontMatter), which we used to do
    if (error) {
        NSMutableDictionary *userInfo = [NSMutableDictionary dictionary];
        [userInfo setValue:[error localizedDescription] ?: NSLocalizedString(@"Error reading file!", @"Message in alert dialog when unable to read file") forKey:NSLocalizedDescriptionKey];
        [userInfo setValue:NSLocalizedString(@"There was a problem reading the file.  Do you want to give up, edit the file to correct the errors, or keep going with everything that could be analyzed?\n\nIf you choose \"Keep Going\" and then save the file, you will probably lose data.", @"Informative text in alert dialog") forKey:NSLocalizedRecoverySuggestionErrorKey];
        [userInfo setValue:[BDSKErrorObjectController sharedErrorObjectController] forKey:NSRecoveryAttempterErrorKey];
        [userInfo setValue:@[NSLocalizedString(@"Give Up", @"Button title"), NSLocalizedString(@"Keep Going", @"Button title"), NSLocalizedString(@"Edit File", @"Button title")] forKey:NSLocalizedRecoveryOptionsErrorKey];
        [userInfo setValue:error forKey:NSUnderlyingErrorKey];
        // initial read is before makeWindowControllers, tell the recoveryAttempter to remove this document when accepting the error
        if ([[self windowControllers] count] == 0)
            [userInfo setValue:self forKey:BDSKFailedDocumentErrorKey];
        NSError *recoveryError = [NSError localErrorWithCode:[error code] userInfo:userInfo];
        
        if ([self presentError:recoveryError])
            // the user said to keep going, so if they save, they might clobber data...
            // if we don't return YES, NSDocumentController puts up its lame alert saying the document could not be opened, and we get no partial data
            error = nil;
        else if (outError)
            // return NSUserCancelledError so NSDocumentController won't show another alert
            *outError = [NSError errorWithDomain:NSCocoaErrorDomain code:NSUserCancelledError userInfo:@{NSUnderlyingErrorKey:error}];
    }
    
    if (fileURL != absoluteURL)
        [[NSFileManager defaultManager] removeItemAtURL:fileURL error:NULL];
    
    if (error == nil) {
        NSMapTable *newDocInfo = [[NSMapTable alloc] initWithKeyPointerFunctions:[NSPointerFunctions caseInsensitiveStringPointerFunctions] valuePointerFunctions:[NSPointerFunctions strongObjectPointerFunctions] capacity:0];
        [newDocumentInfo enumerateKeysAndObjectsUsingBlock:^(NSString *key, NSString *value, BOOL *stop){
            [newDocInfo setObject:value forKey:key];
        }];
        [self setPublications:newPubs macros:newMacros documentInfo:newDocInfo groups:newGroups frontMatter:newFrontMatter encoding:encoding];
        return YES;
    } else {
        return NO;
    }
}

- (BOOL)readFromURL:(NSURL *)absoluteURL ofType:(NSString *)aType error:(NSError **)outError
{
    BOOL success = NO;
    NSError *error = nil;
    
    // when using the Open panel this should be initialized to the selected encoding, otherwise the default encoding from the prefs, or for revert whatever it was
    NSStringEncoding encoding = [[BDSKDocumentController sharedDocumentController] lastSelectedEncodingForURL:absoluteURL];
    if (encoding == BDSKNoStringEncoding)
        encoding = [self documentStringEncoding];
    else
        [self setDocumentStringEncoding:encoding];
    
    if (NO == [self checkEncoding:&encoding forURL:absoluteURL error:&error]) {
        // wrong encoding and the user said to give up
        if (outError) *outError = error;
        return NO;
    }
    
    NSData *data = [NSData dataWithContentsOfURL:absoluteURL options:NSDataReadingUncached error:&error];
    if (data == nil) {
        if (outError) *outError = error;
        return NO;
    }
    
    if ([aType isEqualToString:BDSKBibTeXDocumentType]){
        success = [self readFromBibTeXData:data string:nil fromURL:absoluteURL encoding:encoding error:&error];
    }else{
        // sniff the string to see what format we got
        NSString *string = [[NSString alloc] initWithData:data encoding:encoding];
        BDSKStringType type = [string contentStringType];
        if(string == nil){
            NSMutableDictionary *userInfo = [NSMutableDictionary dictionary];
            [userInfo setValue:NSLocalizedString(@"Unable To Open Document", @"Error description") forKey:NSLocalizedDescriptionKey];
            [userInfo setValue:[NSString stringWithFormat:NSLocalizedString(@"Unable to interpret data as %@.  Try a different encoding.", @"Error informative text"), [NSString localizedNameOfStringEncoding:encoding]] forKey:NSLocalizedRecoverySuggestionErrorKey];
            [userInfo setValue:[NSNumber numberWithUnsignedInteger:encoding] forKey:NSStringEncodingErrorKey];
            error = [NSError localErrorWithCode:kBDSKParserFailed userInfo:userInfo];
        }else if(type == BDSKStringTypeBibTeX){
            success = [self readFromBibTeXData:data string:string fromURL:absoluteURL encoding:encoding error:&error];
        }else if (type == BDSKStringTypeNoKeyBibTeX){
            error = [NSError localErrorWithCode:kBDSKParserFailed localizedDescription:NSLocalizedString(@"Unable To Open Document", @"Error description") localizedRecoverySuggestion:NSLocalizedString(@"This file appears to contain invalid BibTeX because of missing cite keys. Try to open using temporary cite keys to fix this.", @"Error informative text")];
        }else if (type == BDSKStringTypeUnknown){
            error = [NSError localErrorWithCode:kBDSKParserFailed localizedDescription:NSLocalizedString(@"Unable To Open Document", @"Error description") localizedRecoverySuggestion:NSLocalizedString(@"This text file does not contain a recognized data type.", @"Error informative text")];
        }else{
            NSArray *newPubs = [BDSKStringParser itemsFromString:string ofType:type error:&error];
            if (newPubs) {
                [self setPublications:newPubs macros:nil documentInfo:nil groups:nil frontMatter:nil encoding:[self documentStringEncoding]];
                // since we can't save other files in their native format (BibTeX is handled separately)
                [self setFileURL:nil];
                success = YES;
            } else {
                error = [NSError localErrorWithCode:kBDSKParserFailed localizedDescription:NSLocalizedString(@"Unable To Open Document", @"Error description") localizedRecoverySuggestion:NSLocalizedString(@"This text file does not contain a recognized data type.", @"Error informative text")];
            }
        }
    }
    
    if(success == NO && outError) *outError = error;
    
    return success;
}

- (BOOL)revertToContentsOfURL:(NSURL *)absoluteURL ofType:(NSString *)typeName error:(NSError **)outError {
    BOOL success = [super revertToContentsOfURL:absoluteURL ofType:typeName error:outError];
    if (success)
        [self runScriptHookWithName:BDSKScriptHookNameRevertDocument forPublications:nil];
    return success;
}

#pragma mark -

- (void)setPublications:(NSArray *)newPubs macros:(NSMapTable *)newMacros documentInfo:(NSMapTable *)newDocumentInfo groups:(NSDictionary *)newGroups frontMatter:(NSString *)newFrontMatter encoding:(NSStringEncoding)newEncoding {
    NSEnumerator *wcEnum = [[self windowControllers] objectEnumerator];
    BOOL wasLoaded = nil != [wcEnum nextObject]; // initial read is before makeWindowControllers
    
    if (wasLoaded) {
        NSArray *oldPubs = [publications copy];
        NSMapTable *oldMacros = [[[self macroResolver] macroDefinitions] copy];
        NSMutableDictionary *oldGroups = [NSMutableDictionary dictionary];
        NSData *groupData;
        
        if ((groupData = serializedGroupsData([[self groups] smartGroups])))
            [oldGroups setObject:groupData forKey:[NSNumber numberWithUnsignedInteger:BDSKSmartGroupType]];
        if ((groupData = serializedGroupsData([[self groups] staticGroups])))
            [oldGroups setObject:groupData forKey:[NSNumber numberWithUnsignedInteger:BDSKStaticGroupType]];
        if ((groupData = serializedGroupsData([[self groups] URLGroups])))
            [oldGroups setObject:groupData forKey:[NSNumber numberWithUnsignedInteger:BDSKURLGroupType]];
        if ((groupData = serializedGroupsData([[self groups] scriptGroups])))
            [oldGroups setObject:groupData forKey:[NSNumber numberWithUnsignedInteger:BDSKScriptGroupType]];
        
        [[[self undoManager] prepareWithInvocationTarget:self] setPublications:oldPubs macros:oldMacros documentInfo:[documentInfo copy] groups:oldGroups frontMatter:frontMatter encoding:[self documentStringEncoding]];
        
        // we need to stop the file search controller on revert, as this will be invalid after we update our publications
        if ([self displaysControlView:BDSKControlViewFileSearch])
            [self setSearchString:@""];
        [fileSearchController terminateForDocumentURL:[self fileURL]];
        fileSearchController = nil;
        
        // first remove all editor windows, as they will be invalid afterwards
        NSWindowController *wc;
        while ((wc = [wcEnum nextObject])) {
            if ([wc respondsToSelector:@selector(discardEditing)])
                [wc discardEditing];
            [wc close];
        }
        
        // make sure we clear all groups that are saved in the file, should only have those for revert
        [groups removeAllUndoableGroups]; // this also removes editor windows for external groups
    }
    
    [self setDocumentStringEncoding:newEncoding];
    [self setPublications:newPubs];
    documentInfo = [newDocumentInfo copy];
    [[self macroResolver] setMacroDefinitions:newMacros];
    // important that groups are loaded after publications, otherwise the static groups won't find their publications
    [newGroups enumerateKeysAndObjectsUsingBlock:^(NSNumber *groupType, NSData *data, BOOL *stop){
        [[self groups] setGroupsOfType:[groupType unsignedIntegerValue] fromSerializedData:data];
    }];
    frontMatter = newFrontMatter;
    
    if (wasLoaded) {
        [self setSearchString:@""];
        [self updateFilteringGroups];
        [self sortGroupsByKey:nil]; // resort
        [tableView deselectAll:self]; // clear before resorting
        [self search:nil]; // redo the search
        [self sortPubsByKey:nil]; // resort
    }
}

#pragma mark -

- (void)markAsImported {
    // set date-added for imports
    [BibItem markItemsAsNew:publications];
}

- (void)generateForTemporaryCiteKey:(NSString *)tmpKey {
    NSArray *selItems = [self selectedPublications];
    [self selectPublications:[[self publications] itemsForCiteKey:tmpKey]];
    [self generateCiteKeysForPublications:[self selectedPublications]];
    [self selectPublications:selItems];
}

- (void)reportTemporaryCiteKeysForNewDocument:(BOOL)isNew{
    if([publications count] == 0)
        return;
    
    NSString *tmpKey = [BibItem placeholderCiteKey];
    NSArray *tmpKeyItems = [[self publications] itemsForCiteKey:tmpKey];
    
    if([tmpKeyItems count] == 0)
        return;
    
    if(isNew)
        [self selectPublications:tmpKeyItems];
    
    NSString *infoFormat = isNew ? NSLocalizedString(@"This document was opened using the temporary cite key \"%@\" for the selected publications.  In order to use your file with BibTeX, you must generate valid cite keys for all of these items.  Do you want me to do this now?", @"Informative text in alert dialog")
                            : NSLocalizedString(@"New items are added using the temporary cite key \"%@\".  In order to use your file with BibTeX, you must generate valid cite keys for these items.  Do you want me to do this now?", @"Informative text in alert dialog");
    
    NSAlert *alert = [[NSAlert alloc] init];
    [alert setMessageText:NSLocalizedString(@"Temporary Cite Keys", @"Message in alert dialog when opening a file with temporary cite keys")];
    [alert setInformativeText:[NSString stringWithFormat:infoFormat, tmpKey]];
    [alert addButtonWithTitle:NSLocalizedString(@"Generate", @"Button title")];
    [alert addButtonWithTitle:NSLocalizedString(@"Don't Generate", @"Button title")];
    if ([documentWindow attachedSheet] == nil) {
        [alert beginSheetModalForWindow:documentWindow completionHandler:^(NSModalResponse returnCode){
            if (returnCode == NSAlertFirstButtonReturn)
                [self generateForTemporaryCiteKey:tmpKey];
        }];
    } else if ([alert runModal] == NSAlertFirstButtonReturn) {
        [self generateForTemporaryCiteKey:tmpKey];
    }
}

#pragma mark -
#pragma mark  Document Saving

+ (NSArray *)writableTypes {
    NSMutableArray *writableTypes = [[super writableTypes] mutableCopy];
    [writableTypes addObjectsFromArray:[BDSKTemplate allStyleNames]];
    return writableTypes;
}

- (NSString *)fileNameExtensionForType:(NSString *)typeName saveOperation:(NSSaveOperationType)saveOperation
{
    // this will never be called on 10.4, so we can safely call super
    return [super fileNameExtensionForType:typeName saveOperation:saveOperation] ?: [[BDSKTemplate templateForStyle:typeName] fileExtension];
}

#define SAVE_ENCODING_VIEW_OFFSET 30.0
#define SAVE_FORMAT_POPUP_OFFSET 66.0

- (void)changeExportType:(id)sender {
    NSString *type = [saveAccessoryController selectedFileType];
    [[saveAccessoryController savePanel] setAllowedFileTypes:[NSArray arrayWithObjects:[self fileNameExtensionForType:type saveOperation:NSSaveToOperation], nil]];
    [saveAccessoryController setSaveTextEncodingPopupButtonEnabled:[self needsEncodingForType:type]];
}

- (NSString *)fileTypeFromLastRunSavePanel {
    return [saveAccessoryController selectedFileType] ?: [super fileTypeFromLastRunSavePanel];
}

- (BOOL)shouldRunSavePanelWithAccessoryView {
    return NO;
}

// if the user is saving in one of our plain text formats, give them an encoding option as well
// this also requires overriding saveToURL:ofType:forSaveOperation:delegate:didSaveSelector:contextInfo:
// to set the document's encoding before after to the file
- (BOOL)prepareSavePanel:(NSSavePanel *)savePanel{
    if([super prepareSavePanel:savePanel] == NO)
        return NO;
    
    saveAccessoryController = [[BDSKSaveAccessoryViewController alloc] init];
    
    if(docFlags.isExporting){
        NSPopUpButton *saveFormatPopupButton = [saveAccessoryController formatTypePopupButton];
        NSDocumentController *docController = [NSDocumentController sharedDocumentController];
        for (NSString *type in [self writableTypesForSaveOperation:NSSaveToOperation]) {
            [saveFormatPopupButton addItemWithTitle:[docController displayNameForType:type]];
            [[saveFormatPopupButton lastItem] setRepresentedObject:type];
        }
        [saveFormatPopupButton selectItemAtIndex:0];
        [saveFormatPopupButton setAction:@selector(changeExportType:)];
        [saveFormatPopupButton setTarget:self];
        [savePanel setAccessoryView:[saveAccessoryController exportAccessoryView]];
        [saveAccessoryController setSavePanel:savePanel];
        [self changeExportType:saveFormatPopupButton];
    }else{
        [savePanel setAccessoryView:[saveAccessoryController saveAccessoryView]];
    }
    
    // set the popup to reflect the document's present string encoding
    [saveAccessoryController setSaveTextEncoding:[self documentStringEncoding]];
    [saveAccessoryController setSaveTextEncodingPopupButtonEnabled:YES];
    
    [saveAccessoryController setExportSelection:NO];
    if(docFlags.isExporting)
        [saveAccessoryController setExportSelectionCheckButtonEnabled:[self numberOfSelectedPubs] > 0 || [self hasGroupTypeSelected:BDSKLibraryGroupType] == NO];
    
    return YES;
}

- (BOOL)needsEncodingForType:(NSString *)typeName {
    return [[NSSet setWithObjects:BDSKBibTeXDocumentType, BDSKRISDocumentType, BDSKMinimalBibTeXDocumentType, BDSKLTBDocumentType, BDSKArchiveDocumentType, nil] containsObject:typeName];
}

- (NSArray *)publicationsForSaving {
    if (docFlags.isExporting == NO || [saveAccessoryController exportSelection] == NO)
        return publications;
    else if ([self numberOfSelectedPubs] == 0)
        return groupedPublications;
    else
        return [self selectedPublications];
}

- (NSStringEncoding)encodingForSaving {
    NSStringEncoding encoding = 0;
    
    // export operations need their own encoding
    if (saveAccessoryController)
        encoding = [saveAccessoryController saveTextEncoding];
    else if (docFlags.isExporting)
        encoding = [BDSKStringEncodingManager defaultEncoding];
    else
        encoding = [self documentStringEncoding];
    
    BDSKASSERT(encoding != 0 && encoding != BDSKNoStringEncoding);
    
    return encoding;
}

- (void)document:(NSDocument *)doc didSave:(BOOL)didSave contextInfo:(void *)contextInfo {
    NSInvocation *invocation = (NSInvocation *)CFBridgingRelease(contextInfo);
    
    docFlags.isExporting = NO;
    saveAccessoryController = nil;
    
    if (invocation) {
        __unsafe_unretained NSDocument *theDoc = doc;
        [invocation setArgument:&theDoc atIndex:2];
        [invocation setArgument:&didSave atIndex:3];
        [invocation invoke];
    }
}

- (void)runModalSavePanelForSaveOperation:(NSSaveOperationType)saveOperation delegate:(id)delegate didSaveSelector:(SEL)didSaveSelector contextInfo:(void *)contextInfo {
    // save this early, so we can setup the panel correctly, the other setting will come later
    docFlags.isExporting = BDSKIsSaveToOperation(saveOperation);
    NSInvocation *invocation = nil;
    if (delegate && didSaveSelector) {
        invocation = [NSInvocation invocationWithTarget:delegate selector:didSaveSelector];
        [invocation setArgument:&contextInfo atIndex:4];
    }
    [super runModalSavePanelForSaveOperation:saveOperation delegate:self didSaveSelector:@selector(document:didSave:contextInfo:) contextInfo:(void *)CFBridgingRetain(invocation)];
}

// This is always used for saving on 10.7+, but does not exist on 10.6
// saveToURL:ofType:forSaveOperation:delegate:didSaveSelector:contextInfo: does not seem to be used by autosave on 10.7+
- (void)saveToURL:(NSURL *)absoluteURL ofType:(NSString *)typeName forSaveOperation:(NSSaveOperationType)saveOperation completionHandler:(void (^)(NSError *))completionHandler {
    
    // Override so we can determine if this is an autosave in writeToURL:ofType:error:.
    docFlags.isExporting = BDSKIsSaveToOperation(saveOperation);
    docFlags.isSaving = BDSKIsSaveOrSaveAsOperation(saveOperation);

    [super saveToURL:absoluteURL ofType:typeName forSaveOperation:saveOperation completionHandler:^(NSError *errorOrNil){
        
        docFlags.isExporting = NO;
        
        if (completionHandler)
            completionHandler(errorOrNil);
        
        void (^saveCompletionHandler)(BOOL) = ^(BOOL cancelled){
            docFlags.isSaving = NO;
            if (shouldCloseInvocation) {
                [shouldCloseInvocation invoke];
                shouldCloseInvocation = nil;
            }
        };
        
        if (errorOrNil == nil && BDSKIsSaveOrSaveAsOperation(saveOperation)) {
            // rebuild metadata cache for this document whenever we save
            [[BDSKMetadataCacheQueue sharedQueue] saveMetadataCacheForPublications:[self publications] documentURL:absoluteURL isUpdate:BDSKIsSaveOperation(saveOperation)];
            [self runScriptHookWithName:BDSKScriptHookNameSaveDocument forPublications:nil completionHandler:saveCompletionHandler];
        } else {
            saveCompletionHandler(NO);
        }
    }];
}

- (BOOL)writeToURL:(NSURL *)fileURL ofType:(NSString *)docType error:(NSError **)outError{
    BOOL success = YES;
    NSError *nsError = nil;
    
    // callers are responsible for making sure all edits are committed
    //NSParameterAssert([self commitPendingEdits]);
    
    if ([docType isEqualToString:BDSKArchiveDocumentType])
        success = [self writeArchiveToURL:fileURL error:&nsError];
    else
        success = [super writeToURL:fileURL ofType:docType error:&nsError];
    
    // see if this is our error or Apple's
    if (NO == success && [nsError isLocalError]) {
        NSString *errTitle = NSLocalizedString(@"Unable to save file", @"Error description");
        
        // @@ do this in fileWrapperOfType:forPublications:error:?  should just use error localizedDescription
        NSString *errMsg = [nsError valueForKey:NSLocalizedRecoverySuggestionErrorKey] ?: NSLocalizedString(@"The underlying cause of this error is unknown.  Please submit a bug report with the file attached.", @"Error informative text");
        
        NSMutableDictionary *userInfo = [NSMutableDictionary dictionary];
        [userInfo setValue:errTitle forKey:NSLocalizedDescriptionKey];
        [userInfo setValue:errMsg forKey:NSLocalizedRecoverySuggestionErrorKey];
        [userInfo setValue:nsError forKey:NSUnderlyingErrorKey];
        nsError = [NSError localErrorWithCode:kBDSKDocumentSaveError userInfo:userInfo];
    }
    
    // setting to nil is okay
    if (outError) *outError = nsError;
    
    return success;
}

- (BOOL)writeSafelyToURL:(NSURL *)absoluteURL ofType:(NSString *)typeName forSaveOperation:(NSSaveOperationType)saveOperation error:(NSError **)outError;
{
    if (docFlags.isDuplicating == NO)
        saveTargetURL = [absoluteURL copy];
    
    BOOL didSave = [super writeSafelyToURL:absoluteURL ofType:typeName forSaveOperation:saveOperation error:outError];
    
    saveTargetURL = nil;
    
    if (didSave && docFlags.isDuplicating == NO) {
        NSFileManager *fm = [NSFileManager defaultManager];
        NSStringEncoding encoding = NSUTF8StringEncoding;
        if ([self needsEncodingForType:typeName]) {
            encoding = [self encodingForSaving];
            // Set the string encoding according to the popup when Save As changed it
            if (saveOperation == NSSaveAsOperation)
                [self setDocumentStringEncoding:encoding];
        }
        
        // set com.apple.TextEncoding for other apps
        NSString *UTI = [[NSWorkspace sharedWorkspace] typeOfFile:[absoluteURL path] error:NULL];
        if (UTI && [[NSWorkspace sharedWorkspace] type:UTI conformsToType:(__bridge NSString *)kUTTypePlainText])
            [fm setAppleStringEncoding:encoding atURL:absoluteURL error:NULL];
        
        if (BDSKIsSaveToOperation(saveOperation)) {
            // write template accessory files if necessary
            BDSKTemplate *selectedTemplate = [BDSKTemplate templateForStyle:typeName];
            if(selectedTemplate){
                NSURL *destDirURL = [[absoluteURL URLByStandardizingPath] URLByDeletingLastPathComponent];
                for (NSURL *accessoryURL in [selectedTemplate accessoryFileURLs])
                    [fm copyItemAtURL:accessoryURL toURL:[destDirURL URLByAppendingPathComponent:[accessoryURL lastPathComponent] isDirectory:NO] error:NULL];
            }
        }
        
        // save our window setup if we save or export to BibTeX
        if (([[self class] isNativeType:typeName] || [typeName isEqualToString:BDSKMinimalBibTeXDocumentType]) &&
            (docFlags.isExporting == NO || [saveAccessoryController exportSelection] == NO))
            [self saveWindowSetupInExtendedAttributesAtURL:absoluteURL forEncoding:encoding resetLocal:BDSKIsSaveOrSaveAsOperation(saveOperation)];
    }
    
    return didSave;
}

- (id)duplicateAndReturnError:(NSError **)outError {
    [[NSDocumentController sharedDocumentController] willDuplicateTemplate:NO withEncoding:[self documentStringEncoding]];
    docFlags.isDuplicating = YES;
    id doc = [super duplicateAndReturnError:outError];
    docFlags.isDuplicating = NO;
    return doc;
}

- (BOOL)writeArchiveToURL:(NSURL *)fileURL error:(NSError **)outError{
    NSURL *dirURL = [fileURL URLByDeletingLastPathComponent];
    NSString *bibtexFile = [[[saveTargetURL lastPathComponent] stringByDeletingPathExtension] stringByAppendingPathExtension:@"bib"];
    NSFileManager *fm = [NSFileManager defaultManager];
    NSWorkspace *ws = [NSWorkspace sharedWorkspace];
    NSMutableSet *parents = [NSMutableSet set];
    NSString *commonParent = nil;
    NSMutableSet *localFiles = [NSMutableSet set];
    NSSet *localFileFields = [[NSUserDefaults standardUserDefaults] boolForKey:BDSKUseLocalUrlAndUrlKey] ? [[BDSKTypeManager sharedManager] localFileFieldsSet] : nil;
    
    for (BibItem *item in [self publicationsForSaving]) {
        for (BDSKLinkedFile *file in [item localFiles]) {
            NSString *filePath = [file path];
            if (filePath && [fm fileExistsAtPath:filePath] && [ws isFolderAtPath:filePath] == NO) {
                [localFiles addObject:filePath];
                [parents addObject:[filePath stringByDeletingLastPathComponent]];
            }
        }
        for (NSString *field in localFileFields) {
            NSString *filePath = [[item localFileURLForField:field] path];
            if (filePath && [fm fileExistsAtPath:filePath] && [ws isFolderAtPath:filePath] == NO) {
                [localFiles addObject:filePath];
                [parents addObject:[filePath stringByDeletingLastPathComponent]];
            }
        }
    }
    
    commonParent = [NSString commonRootPathOfFiles:[parents allObjects]];
    
    if ([localFiles count] > 1 && [commonParent isEqualToString:NSHomeDirectory()] == NO && [commonParent isEqualToString:[self basePath]] == NO && [[commonParent stringByDeletingLastPathComponent] isEqualToString:@"/"] == NO && [parents containsObject:commonParent])
        commonParent = [commonParent stringByDeletingLastPathComponent];
    
    NSData *bibtexData = [self bibTeXDataDroppingInternal:NO relativeToPath:commonParent error:outError];
    NSURL *bibtexURL = [dirURL URLByAppendingPathComponent:bibtexFile isDirectory:NO];
    BOOL success = [bibtexData writeToURL:bibtexURL options:0 error:outError];
    
    if (success) {
        [fm setAppleStringEncoding:[self encodingForSaving] atURL:bibtexURL error:NULL];
        
        NSMutableArray *args = [NSMutableArray arrayWithObjects:@"-czf", [fileURL path], bibtexFile, nil];
        if ([localFiles count]) {
            [args addObject:@"-C"];
            [args addObject:commonParent];
            for (NSString *filePath in localFiles)
                [args addObject:[filePath relativePathFromPath:commonParent]];
        }
        NSTask *task = [[BDSKTask alloc] init];
        [task setLaunchPath:@"/usr/bin/tar"];
        [task setArguments:args];
        [task setCurrentDirectoryPath:[dirURL path]];
        @try { [task launch]; }
        @catch (id e) {}
        [task waitUntilExit];
        success = [task terminationStatus] == 0;
        [fm removeItemAtURL:bibtexURL error:NULL];
    }
    
    return success;
}

#pragma mark Data representations

- (NSFileWrapper *)fileWrapperOfType:(NSString *)aType error:(NSError **)outError
{
    NSFileWrapper *fileWrapper = nil;
    
    // check if we need a fileWrapper; only needed for RTFD templates
    BDSKTemplate *selectedTemplate = [BDSKTemplate templateForStyle:aType];
    if([selectedTemplate templateFormat] & BDSKTemplateFormatRTFD){
        fileWrapper = [self fileWrapperUsingTemplate:selectedTemplate];
        if(fileWrapper == nil){
            if (outError) 
                *outError = [NSError localErrorWithCode:kBDSKDocumentSaveError localizedDescription:NSLocalizedString(@"Unable to create file wrapper for the selected template", @"Error description")];
        }
    }else if ([aType isEqualToString:BDSKArchiveDocumentType]){
        BDSKASSERT_NOT_REACHED("Should not save a fileWrapper for archive");
    }else{
        fileWrapper = [super fileWrapperOfType:aType error:outError];
    }
    return fileWrapper;
}

- (NSData *)dataOfType:(NSString *)aType error:(NSError **)outError
{
    NSData *data = nil;
    NSError *error = nil;
    BOOL isBibTeX = [aType isEqualToString:BDSKBibTeXDocumentType] || [aType isEqualToString:BDSKMinimalBibTeXDocumentType];
    
    if (isBibTeX){
        if([[NSUserDefaults standardUserDefaults] boolForKey:BDSKAutoSortForCrossrefsKey])
            [self performSortForCrossrefs];
        NSString *theBasePath = [[[saveTargetURL URLByStandardizingPath] path] stringByDeletingLastPathComponent];
        BOOL drop = [aType isEqualToString:BDSKMinimalBibTeXDocumentType];  
        data = [self bibTeXDataDroppingInternal:drop relativeToPath:theBasePath error:&error];
    }else if ([aType isEqualToString:BDSKRISDocumentType]){
        data = [self RISDataAndReturnError:&error];
    }else if ([aType isEqualToString:BDSKReferDocumentType]){
        data = [self referDataAndReturnError:&error];
    }else if ([aType isEqualToString:BDSKLTBDocumentType]){
        data = [self LTBDataAndReturnError:&error];
    }else if ([aType isEqualToString:BDSKEndNoteDocumentType]){
        data = [self endNoteData];
    }else if ([aType isEqualToString:BDSKMODSDocumentType]){
        data = [self MODSData];
    }else if ([aType isEqualToString:BDSKAtomDocumentType]){
        data = [self atomData];
    }else if ([aType isEqualToString:BDSKWordDocumentType]){
        data = [self wordXMLData];
    }else{
        data = [self dataUsingTemplate:[BDSKTemplate templateForStyle:aType]];
    }
    
    // grab the underlying error; if we recognize it, pass it up as a kBDSKDocumentSaveError
    if(nil == data && outError){
        // see if this was an encoding failure; if so, we can suggest how to fix it
        // NSLocalizedRecoverySuggestion is appropriate for display as error message in alert
        if([error isLocalErrorWithCode:kBDSKStringEncodingError]){
            // encoding conversion failure (string to data)
            NSStringEncoding usedEncoding = [[error valueForKey:NSStringEncodingErrorKey] integerValue];
            NSMutableString *message = [NSMutableString stringWithFormat:NSLocalizedString(@"The document cannot be saved using %@ encoding.", @"Error informative text"), [NSString localizedNameOfStringEncoding:usedEncoding]];
            
            // this is likely nil, so keep NSMutableString from raising
            if ([error valueForKey:NSLocalizedRecoverySuggestionErrorKey]) {
                [message appendString:@"  "];
                [message appendString:[error valueForKey:NSLocalizedRecoverySuggestionErrorKey]];
            }
            [message appendString:@"  "];
            
            // see if TeX conversion is enabled; it will help for ASCII, and possibly other encodings, but not UTF-8
            // only for BibTeX, though!
            if (isBibTeX && [[NSUserDefaults standardUserDefaults] boolForKey:BDSKShouldTeXifyWhenSavingAndCopyingKey] == NO) {
                [message appendFormat:NSLocalizedString(@"You should enable accented character conversion in the Files preference pane or save using an encoding such as %@.", @"Error informative text"), [NSString localizedNameOfStringEncoding:NSUTF8StringEncoding]];
            } else if (NSUTF8StringEncoding != usedEncoding){
                // could suggest disabling TeX conversion, but the error might be from something out of the range of what we try to convert, so combining TeXify && UTF-8 would work
                [message appendFormat:NSLocalizedString(@"You should save using an encoding such as %@.", @"Error informative text"), [NSString localizedNameOfStringEncoding:NSUTF8StringEncoding]];
            } else {
                // if UTF-8 fails, you're hosed...
                [message appendString:NSLocalizedString(@"Please report this error to BibDesk's developers.", @"Error informative text")];
            }
            
            NSMutableDictionary *userInfo = [NSMutableDictionary dictionary];
            [userInfo setValue:NSLocalizedString(@"Unable to save document", @"Error description") forKey:NSLocalizedDescriptionKey];
            [userInfo setValue:message forKey:NSLocalizedRecoverySuggestionErrorKey];
            [userInfo setValue:error forKey:NSUnderlyingErrorKey];
            error = [NSError localErrorWithCode:kBDSKDocumentSaveError userInfo:userInfo];
                        
        }
        *outError = error;
    }
    
    return data;    
}

static NSData *serializedGroupsData(NSArray *groupArray) {
    NSData *data = nil;
    if ([groupArray count]) {
        NSArray *array = [groupArray valueForKey:@"dictionaryValue"];
        NSError *error = nil;
        data = [NSPropertyListSerialization dataWithPropertyList:array format:NSPropertyListXMLFormat_v1_0 options:0 error:&error];
        if (error) {
            NSLog(@"Error serializing: %@", error);
            return nil;
        }
    }
    return data;
}

- (NSData *)bibTeXDataDroppingInternal:(BOOL)drop relativeToPath:(NSString *)aBasePath error:(NSError **)outError{
    NSMutableData *outputData = [NSMutableData dataWithCapacity:4096];
    NSData *pubData;
    NSError *error = nil;
    BOOL isOK = YES;
    BOOL hasData = NO;
        
    BOOL shouldAppendFrontMatter = YES;
    NSStringEncoding encoding = [self encodingForSaving];
    NSString *encodingName = [NSString localizedNameOfStringEncoding:encoding];
    NSStringEncoding groupsEncoding = [BDSKBibTeXParser isUnparseableEncoding:encoding] ? encoding : NSUTF8StringEncoding;
    
    if([[NSUserDefaults standardUserDefaults] boolForKey:BDSKShouldUseTemplateFileKey]){
        NSURL *templateURL = [[[NSFileManager defaultManager] applicationSupportDirectoryURL] URLByAppendingPathComponent:@"template.txt" isDirectory:NO];
        NSMutableString *templateFile = [NSMutableString stringWithContentsOfURL:templateURL usedEncoding:NULL error:NULL] ?: [NSMutableString string];
        
        NSString *userName = NSFullUserName();
        if ([userName canBeConvertedToEncoding:encoding] == NO)
            userName = [[NSString alloc] initWithData:[userName dataUsingEncoding:encoding allowLossyConversion:YES] encoding:encoding];
        
        [templateFile appendFormat:@"\n%%%% Created for %@ at %@ \n\n", [userName stringByRemovingString:@"@"], [[NSDate date] standardDescription]];

        [templateFile appendFormat:@"\n%%%% Saved with string encoding %@ \n\n", encodingName];
        
        // remove all whitespace so we can make a comparison; just collapsing isn't quite good enough, unfortunately
        NSString *collapsedTemplate = [[templateFile stringByRemovingWhitespace] stringByCollapsingAndTrimmingCharactersInSet:[NSCharacterSet newlineCharacterSet]];
        NSString *collapsedFrontMatter = [[frontMatter stringByRemovingWhitespace] stringByCollapsingAndTrimmingCharactersInSet:[NSCharacterSet newlineCharacterSet]];
        if([NSString isEmptyString:collapsedFrontMatter]){
            shouldAppendFrontMatter = NO;
        }else if([collapsedTemplate rangeOfString:collapsedFrontMatter].length){
            NSLog(@"*** WARNING! *** Found duplicate preamble %@.  Using template from preferences.", frontMatter);
            shouldAppendFrontMatter = NO;
        }
        
        isOK = [outputData appendDataFromString:templateFile encoding:encoding error:&error];
        if(NO == isOK){
            error = [error errorWithLocalizedRecoverySuggestion:NSLocalizedString(@"Unable to convert template string.", @"string encoding error context")];
        }
    } else if ([NSString isEmptyString:frontMatter]) {
        shouldAppendFrontMatter = NO;
    }
    
    NSData *doubleNewlineData = [[@"\n\n" dataUsingEncoding:encoding] dataByRemovingBOMForEncoding:encoding];

    // only append this if it wasn't redundant (this assumes that the original frontmatter is either a subset of the necessary frontmatter, or that the user's preferences should override in case of a conflict)
    if(isOK && shouldAppendFrontMatter){
        hasData = YES;
        isOK = [outputData appendDataFromString:frontMatter encoding:encoding error:&error];
        if(NO == isOK){
            error = [error errorWithLocalizedRecoverySuggestion:NSLocalizedString(@"Unable to convert file header.", @"string encoding error context")];
        }
        [outputData appendData:doubleNewlineData];
    }
        
    if(isOK && [documentInfo count]){
        hasData = YES;
        isOK = [outputData appendDataFromString:[self documentInfoString] encoding:encoding error:&error];
        if(NO == isOK){
            error = [error errorWithLocalizedRecoverySuggestion:NSLocalizedString(@"Unable to convert document info.", @"string encoding error context")];
        }
    }
    
    // output the document's macros:
    if(isOK){
        NSString *macroString = [[self macroResolver] bibTeXString];
        if ([NSString isEmptyString:macroString] == NO) {
            hasData = YES;
            isOK = [outputData appendDataFromString:macroString encoding:encoding error:&error];
            if(NO == isOK){
                error = [error errorWithLocalizedRecoverySuggestion:NSLocalizedString(@"Unable to convert macros.", @"string encoding error context")];
            }
        }
    }
    
    // output the bibs
    
    NSArray *pubs = [self publicationsForSaving];
    if ([pubs count] > 0) {
        BDSKBibTeXOption options = 0;
        if ([[NSUserDefaults standardUserDefaults] boolForKey:BDSKShouldTeXifyWhenSavingAndCopyingKey])
            options |= BDSKBibTeXOptionTeXify;
        if (drop)
            options |= BDSKBibTeXOptionDropInternal;
        if (docFlags.isExporting && aBasePath) {
            // exported pubs can come from an external group
            NSString *pubBasePath = [[[pubs firstObject] owner] basePath];
            if (pubBasePath && [aBasePath isEqualToString:pubBasePath] == NO)
                options |= BDSKBibTeXOptionRedirectRelativeFiles;
        }
        
        hasData = YES;
        for (BibItem *pub in pubs){
            if (isOK == NO) break;
            pubData = [[pub bibTeXDataWithOptions:options relativeToPath:aBasePath encoding:encoding error:&error] dataByRemovingBOMForEncoding:encoding];
            if((isOK = (pubData != nil))){
                [outputData appendData:doubleNewlineData];
                [outputData appendData:pubData];
            }else if([error valueForKey:NSLocalizedRecoverySuggestionErrorKey] == nil){
                error = [error errorWithLocalizedRecoverySuggestion:[NSString stringWithFormat:NSLocalizedString(@"Unable to convert item with cite key %@.", @"string encoding error context"), [pub citeKey]]];
            }
        }
    }
    
    if (drop == NO) {
        // The data from groups is always UTF-8, and we shouldn't convert it unless we have an unparseable encoding; the comment key strings should be representable in any encoding
        NSData *groupData;
        if(isOK && (groupData = serializedGroupsData([groups staticGroups]))){
            hasData = YES;
            isOK = [outputData appendDataFromString:@"\n\n@comment{BibDesk Static Groups{\n" encoding:encoding error:&error] &&
                   [outputData appendUTF8StringData:groupData encoding:groupsEncoding error:&error] &&
                   [outputData appendDataFromString:@"}}" encoding:encoding error:&error];
            if(NO == isOK){
                error = [error errorWithLocalizedRecoverySuggestion:NSLocalizedString(@"Unable to convert static groups.", @"string encoding error context")];
            }
        }
        if(isOK && (groupData = serializedGroupsData([groups smartGroups]))){
            hasData = YES;
            isOK = [outputData appendDataFromString:@"\n\n@comment{BibDesk Smart Groups{\n" encoding:encoding error:&error] &&
                   [outputData appendUTF8StringData:groupData encoding:groupsEncoding error:&error] &&
                   [outputData appendDataFromString:@"}}" encoding:encoding error:&error];
            if(NO == isOK){
                error = [error errorWithLocalizedRecoverySuggestion:NSLocalizedString(@"Unable to convert smart groups.", @"string encoding error context")];
            }
        }
        if(isOK && (groupData = serializedGroupsData([groups URLGroups]))){
            hasData = YES;
            isOK = [outputData appendDataFromString:@"\n\n@comment{BibDesk URL Groups{\n" encoding:encoding error:&error] &&
                   [outputData appendUTF8StringData:groupData encoding:groupsEncoding error:&error] &&
                   [outputData appendDataFromString:@"}}" encoding:encoding error:&error];
            if(NO == isOK){
                error = [error errorWithLocalizedRecoverySuggestion:NSLocalizedString(@"Unable to convert external file groups.", @"string encoding error context")];
            }
        }
        if(isOK && (groupData = serializedGroupsData([groups scriptGroups]))){
            hasData = YES;
            isOK = [outputData appendDataFromString:@"\n\n@comment{BibDesk Script Groups{\n" encoding:encoding error:&error] &&
                   [outputData appendUTF8StringData:groupData encoding:groupsEncoding error:&error] &&
                   [outputData appendDataFromString:@"}}" encoding:encoding error:&error];
            if(NO == isOK){
                error = [error errorWithLocalizedRecoverySuggestion:NSLocalizedString(@"Unable to convert script groups.", @"string encoding error context")];
            }
        }
    }
    
    if (hasData == NO)
        [outputData setLength:0];
    else if(isOK)
        [outputData appendDataFromString:@"\n" encoding:encoding error:&error];
        
    if (NO == isOK && outError != NULL) *outError = error;

    return isOK ? outputData : nil;
        
}

- (NSData *)RISDataAndReturnError:(NSError **)error{
    NSString *RISString = [[[self publicationsForSaving] valueForKey:@"RISStringValue"]  componentsJoinedByString:@"\n\n"];
    NSStringEncoding encoding = [self encodingForSaving];
    NSData *data = [RISString dataUsingEncoding:encoding allowLossyConversion:NO];
    if (nil == data && error) {
        NSMutableDictionary *userInfo = [NSMutableDictionary dictionary];
        [userInfo setValue:[NSString stringWithFormat:NSLocalizedString(@"Unable to convert the bibliography to encoding %@", @"Error description"), [NSString localizedNameOfStringEncoding:encoding]] forKey:NSLocalizedDescriptionKey];
        [userInfo setValue:[NSNumber numberWithUnsignedInteger:encoding] forKey:NSStringEncodingErrorKey];
        *error = [NSError localErrorWithCode:kBDSKStringEncodingError userInfo:userInfo];
    }
    return data;
}

- (NSData *)referDataAndReturnError:(NSError **)error{
    NSString *referString = [[[self publicationsForSaving] valueForKey:@"referStringValue"]  componentsJoinedByString:@"\n\n"];
    NSStringEncoding encoding = [self encodingForSaving];
    NSData *data = [referString dataUsingEncoding:encoding allowLossyConversion:NO];
    if (nil == data && error) {
        NSMutableDictionary *userInfo = [NSMutableDictionary dictionary];
        [userInfo setValue:[NSString stringWithFormat:NSLocalizedString(@"Unable to convert the bibliography to encoding %@", @"Error description"), [NSString localizedNameOfStringEncoding:encoding]] forKey:NSLocalizedDescriptionKey];
        [userInfo setValue:[NSNumber numberWithUnsignedInteger:encoding] forKey:NSStringEncodingErrorKey];
        *error = [NSError localErrorWithCode:kBDSKStringEncodingError userInfo:userInfo];
    }
    return data;
}

- (NSData *)LTBDataAndReturnError:(NSError **)error{
    NSPasteboard *pboard = [NSPasteboard pasteboardWithUniqueName];
    [self writePublications:[self publicationsForSaving] forDragCopyType:BDSKDragCopyLTB toPasteboard:pboard];
    NSArray *ltbStrings = [pboard readObjectsForClasses:@[[NSString class]] options:@{}];
    [pboard clearContents]; // this will clear the pasteboard helper for this pasteboard
    [pboard releaseGlobally];
	if([ltbStrings count] == 0){
        if (error)
            *error = [NSError localErrorWithCode:kBDSKDocumentSaveError localizedDescription:NSLocalizedString(@"Unable to run TeX processes for these publications", @"Error description")];
		return nil;
    }
    
    NSMutableString *s = [NSMutableString stringWithString:@"\\documentclass{article}\n\\usepackage{amsrefs}\n\\begin{document}\n\n"];
	[s appendString:[ltbStrings objectAtIndex:0]];
	[s appendString:@"\n\\end{document}\n"];
    
    NSStringEncoding encoding = [self encodingForSaving];
    NSData *data = [s dataUsingEncoding:encoding allowLossyConversion:NO];
    if (nil == data && error) {
        NSMutableDictionary *userInfo = [NSMutableDictionary dictionary];
        [userInfo setValue:[NSString stringWithFormat:NSLocalizedString(@"Unable to convert the bibliography to encoding %@", @"Error description"), [NSString localizedNameOfStringEncoding:encoding]] forKey:NSLocalizedDescriptionKey];
        [userInfo setValue:[NSNumber numberWithUnsignedInteger:encoding] forKey:NSStringEncodingErrorKey];
        *error = [NSError localErrorWithCode:kBDSKStringEncodingError userInfo:userInfo];
    }
	return data;
}

static NSData *XMLDataWithRootElement(NSXMLElement *rootElement) {
    NSXMLDocument *xmlDoc = [NSXMLNode documentWithRootElement:rootElement];
    [xmlDoc setDocumentContentKind:NSXMLDocumentXMLKind];
    [xmlDoc setVersion:@"1.0"];
    [xmlDoc setCharacterEncoding:@"UTF-8"];
    
    return [xmlDoc XMLData];
}

- (NSData *)atomData{
    NSXMLElement *rootElement = [NSXMLNode elementWithName:@"feed" children:[[self publicationsForSaving] valueForKey:@"atomXMLValue"] attributes:nil];
    [rootElement addNamespace:[NSXMLNode namespaceWithName:@"" stringValue:@"http://purl.org/atom/ns#"]];
    
    // TODO: output general feed info
    
    return XMLDataWithRootElement(rootElement);
}

- (NSData *)MODSData{
    NSXMLElement *rootElement = [NSXMLNode elementWithName:@"modsCollection" children:[[self publicationsForSaving] valueForKey:@"MODSXMLValue"] attributes:nil];
    [rootElement addNamespace:[NSXMLNode namespaceWithName:@"" stringValue:@"http://www.loc.gov/mods/v3"]];
    
    return XMLDataWithRootElement(rootElement);
}

- (NSData *)endNoteData{
    NSXMLElement *rootElement = [NSXMLNode elementWithName:@"xml"];
    NSXMLElement *recordsElement = [NSXMLNode elementWithName:@"records" children:[[self publicationsForSaving] valueForKey:@"endNoteXMLValue"] attributes:nil];
    
    [rootElement addChild:recordsElement];
    
    return XMLDataWithRootElement(rootElement);
}

- (NSData *)wordXMLData {
    NSXMLElement *rootElement = [NSXMLNode elementWithName:@"b:Sources"
                                                  children:[[self publicationsForSaving] valueForKey:@"wordXMLValue"]
                                                attributes:@[[NSXMLNode attributeWithName:@"SelectedStyle" stringValue:@""]]];
    [rootElement addNamespace:[NSXMLNode namespaceWithName:@"b" stringValue:@"http://schemas.openxmlformats.org/officeDocument/2006/bibliography"]];
    [rootElement addNamespace:[NSXMLNode namespaceWithName:@"" stringValue:@"http://schemas.openxmlformats.org/officeDocument/2006/bibliography"]];
    
    return XMLDataWithRootElement(rootElement);
}

- (NSData *)dataUsingTemplate:(BDSKTemplate *)template{
    if (nil == template)
        return nil;
    
    NSData *data = nil;
    
    if ([template scriptPath]) {
        data = [BDSKTemplateObjectProxy dataByParsingTemplate:template withObject:self publications:[self publicationsForSaving]];
    } else if ([template templateFormat] & BDSKTemplateFormatPlainText) {
        NSString *string = [BDSKTemplateObjectProxy stringByParsingTemplate:template withObject:self publications:[self publicationsForSaving]];
        
        data = [string dataUsingEncoding:NSUTF8StringEncoding allowLossyConversion:NO];
    } else {
        BDSKPRECONDITION([template templateFormat] != BDSKTemplateFormatRTFD);
        
        NSDictionary *docAttributes = nil;
        NSAttributedString *attrString = [BDSKTemplateObjectProxy attributedStringByParsingTemplate:template withObject:self publications:[self publicationsForSaving] documentAttributes:&docAttributes];
        NSMutableDictionary *mutableAttributes = [NSMutableDictionary dictionaryWithDictionary:docAttributes];
        
        // create some useful metadata, with an option to disable for the paranoid
        if(NO == [[NSUserDefaults standardUserDefaults] boolForKey:BDSKDisableExportAttributesKey])
            [mutableAttributes addEntriesFromDictionary:@{NSAuthorDocumentAttribute:NSFullUserName(), NSCreationTimeDocumentAttribute:[NSDate date], NSTitleDocumentAttribute:[NSLocalizedString(@"BibDesk export of ", @"Error description") stringByAppendingString:[[self fileURL] lastPathComponent]]}];
        [mutableAttributes setObject:[template documentType] forKey:NSDocumentTypeDocumentAttribute];
        
        data = [attrString dataFromRange:NSMakeRange(0, [attrString length]) documentAttributes:mutableAttributes error:NULL];
    }
    return data;
}

- (NSFileWrapper *)fileWrapperUsingTemplate:(BDSKTemplate *)template{
    if (nil == template)
        return nil;
    
    BDSKPRECONDITION([template templateFormat] & BDSKTemplateFormatRTFD);
    
    NSDictionary *docAttributes = nil;
    NSAttributedString *fileTemplate = [BDSKTemplateObjectProxy attributedStringByParsingTemplate:template withObject:self publications:[self publicationsForSaving] documentAttributes:&docAttributes];
    NSMutableDictionary *mutableAttributes = [NSMutableDictionary dictionaryWithDictionary:docAttributes];
    
    // create some useful metadata, with an option to disable for the paranoid
    if(NO == [[NSUserDefaults standardUserDefaults] boolForKey:BDSKDisableExportAttributesKey])
        [mutableAttributes addEntriesFromDictionary:@{NSAuthorDocumentAttribute:NSFullUserName(), NSCreationTimeDocumentAttribute:[NSDate date], NSTitleDocumentAttribute:[NSLocalizedString(@"BibDesk export of ", @"Error description") stringByAppendingString:[[self fileURL] lastPathComponent]]}];
    [mutableAttributes setObject:NSRTFDTextDocumentType forKey:NSDocumentTypeDocumentAttribute];
    
    return [fileTemplate RTFDFileWrapperFromRange:NSMakeRange(0,[fileTemplate length]) documentAttributes:docAttributes];
}

#pragma mark -
#pragma mark String representations

- (NSString *)bibTeXStringDroppingInternal:(BOOL)drop forPublications:(NSArray *)items{
    NSMutableString *s = [NSMutableString string];
	BDSKBibTeXOption options = 0;
    
    if ([[NSUserDefaults standardUserDefaults] boolForKey:BDSKShouldTeXifyWhenSavingAndCopyingKey])
        options |= BDSKBibTeXOptionTeXify;
    if (drop)
        options |= BDSKBibTeXOptionDropInternal;
    
    for (BibItem *pub in items)
        [s appendStrings:@"\n", [pub bibTeXStringWithOptions:options], @"\n", nil];
	
	return s;
}

- (NSString *)previewBibTeXStringForPublications:(NSArray *)items{
    
    if([items count]) NSParameterAssert([[items objectAtIndex:0] isKindOfClass:[BibItem class]]);
    
	NSUInteger numberOfPubs = [items count];
	NSMutableString *bibString = [[NSMutableString alloc] initWithCapacity:(numberOfPubs * 100)];
    BDSKMacroResolver *aMacroResolver = [[items firstObject] macroResolver] ?: [self macroResolver];
    
    BDSKBibTeXOption options = BDSKBibTeXOptionDropLinkedURLs;
    if ([[NSUserDefaults standardUserDefaults] boolForKey:BDSKShouldTeXifyWhenSavingAndCopyingKey])
        options |= BDSKBibTeXOptionTeXify;
    
	// in case there are @preambles in it
	if (frontMatter) {
        [bibString appendString:frontMatter];
        [bibString appendString:@"\n"];
	}
    
    [bibString appendString:[[BDSKMacroResolver defaultMacroResolver] bibTeXString]];
    [bibString appendString:[aMacroResolver bibTeXString]];
	
	NSMutableSet *parentItems = [NSMutableSet set];
	NSMutableArray *selParentItems = [NSMutableArray array];
    
	for (BibItem *aPub in items) {
        BibItem *aParent = [aPub crossrefParent];
        if (aParent)
			[parentItems addObject:aParent];
	}
	
	for (BibItem *aPub in items) {
		if ([parentItems containsObject:aPub]) {
			[parentItems removeObject:aPub];
			[selParentItems addObject:aPub];
		} else {
            [bibString appendStrings:[aPub bibTeXStringWithOptions:options], @"\n", nil];
		}
	}
	
	for (BibItem *aPub in selParentItems)
        [bibString appendStrings:[aPub bibTeXStringWithOptions:options], @"\n", nil];
	
	for (BibItem *aPub in parentItems)
        [bibString appendStrings:[aPub bibTeXStringWithOptions:options], @"\n", nil];
    
	return bibString;
}

#pragma mark -
#pragma mark Import publications

// sniff the contents of each file, returning them in an array of BibItems, while unparseable files are added to the mutable array passed as a parameter
- (NSArray *)extractPublicationsFromFileURL:(NSURL *)fileURL verbose:(BOOL)verbose error:(NSError **)outError {
    BDSKStringType type = BDSKStringTypeUnknown;
    
    // some common types that people might use as attachments; we don't need to sniff these
    // we /can/ create a string from these (usually), but there's no point in wasting the memory
    NSSet *unreadableTypes = [NSSet setWithObjects:@"pdf", @"ps", @"eps", @"doc", @"htm", @"textclipping", @"webloc", @"html", @"rtf", @"tiff", @"tif", @"png", @"jpg", @"jpeg", nil];
    
    NSError *parseError = nil;
    NSArray *contentArray = nil;
    
    if ([unreadableTypes containsObject:[[fileURL pathExtension] lowercaseString]] == NO) {

        // try to create a string
        NSString *contentString = [[NSString alloc] initWithContentsOfURL:fileURL guessedEncoding:[self documentStringEncoding]];
        
        if (contentString != nil) {
            NSString *theUTI = [[NSWorkspace sharedWorkspace] typeOfFile:[[[fileURL URLByStandardizingPath] URLByResolvingSymlinksInPath] path] error:NULL];
            if ([theUTI isEqualToUTI:@"org.tug.tex.bibtex"])
                type = BDSKStringTypeBibTeX;
            else if([theUTI isEqualToUTI:@"net.sourceforge.bibdesk.ris"])
                type = BDSKStringTypeRIS;
            else
                type = [contentString contentStringType];
            
            if (type != BDSKStringTypeUnknown) {
                contentArray = [BDSKStringParser itemsFromString:contentString ofType:type owner:self error:&parseError];
                
                if([parseError isLocalErrorWithCode:kBDSKBibTeXParserFailed]) {
                    if (verbose == NO) {
                        contentArray = nil;
                    } else {
                        if ([self presentError:parseError] == NO)
                            contentArray = nil;
                        parseError = nil;
                    }
                } else if (parseError && verbose) {
                    [self presentError:parseError];
                    parseError = nil;
                }
            }
        }
    }
    
    // forward any temporaryCiteKey warning
    if (parseError && outError) *outError = parseError;
    
    return contentArray;
}

- (void)importPublications:(NSArray *)newPubs publicationsToAutoFile:(NSArray *)pubsToAutoFile options:(BDSKImportOptions)options {
    NSUserDefaults *sud = [NSUserDefaults standardUserDefaults];
    
    // set Date-Added to the current date, since unarchived items will have their own (incorrect) date
    [BibItem markItemsAsNew:newPubs];
    
    if ((options & BDSKImportSelectLibrary))
        [self selectLibraryGroup:nil];     
	[self addPublications:newPubs];
    if ([self hasGroupTypeSelected:BDSKLibraryGroupType])
        [self selectPublications:newPubs];
    
    BOOL autoGenerate = [sud boolForKey:BDSKCiteKeyAutogenerateKey];
    NSMutableArray *autogeneratePubs = [NSMutableArray arrayWithCapacity:[newPubs count]];
    BOOL hasDuplicateCiteKey = NO;
    
    for (BibItem *pub in newPubs) {
        if ((autoGenerate ? [pub canAutogenerateCiteKey] : [pub hasEmptyOrDefaultCiteKey]))
            [autogeneratePubs addObject:pub];
        else if ([pub isValidCiteKey:[pub citeKey]] == NO)
            hasDuplicateCiteKey = YES;
    }
    if ([autogeneratePubs count])
        [self generateCiteKeysForPublications:autogeneratePubs];
    
    BOOL useLocalUrlAndUrl = [sud boolForKey:BDSKUseLocalUrlAndUrlKey];
    
    for (BibItem *pub in pubsToAutoFile) {
        if (useLocalUrlAndUrl) {
            [pub autoFileLocalUrl];
        } else {
            for (BDSKLinkedFile *file in [pub localFiles])
                [pub autoFileLinkedFile:file];
        }
    }
    
    if ([sud boolForKey:BDSKDownloadImportedURLsKey]) {
        NSArray *types = [sud stringArrayForKey:BDSKURLTypesToDownloadKey];
        BDSKDownloadOption dlOptions = BDSKDownloadCheckType;
        if ([sud boolForKey:BDSKReplaceDownloadedURLsKey])
            dlOptions |= BDSKDownloadReplace;
        for (BibItem *pub in newPubs) {
            if (useLocalUrlAndUrl) {
                if ([pub canDownloadURLForField:BDSKUrlString] && [NSString isEmptyString:[pub valueOfField:BDSKLocalUrlString inherit:NO]] && [types containsObject:[[[pub remoteURLForField:BDSKUrlString] pathExtension] lowercaseString] ?: @""])
                    [pub downloadURLForField:BDSKUrlString options:dlOptions];
            } else if ([[pub localFiles] count] == 0) {
                for (BDSKLinkedFile *linkedURL in [pub remoteURLs]) {
                    if ([pub canDownloadLinkedFile:linkedURL] &&
                        [types containsObject:[[[linkedURL URL] pathExtension] lowercaseString] ?: @""]) {
                        [pub downloadLinkedFile:linkedURL options:dlOptions];
                    }
                }
            }
        }
    }
    
    [[self undoManager] setActionName:NSLocalizedString(@"Add Publication", @"Undo action name")];
    
	if((options & BDSKImportNoEdit) == 0 && [sud boolForKey:BDSKEditOnPasteKey])
		[self editPublications:newPubs]; // this will ask the user when there are many pubs
	
    NSMutableArray *importedItems = [NSMutableArray array];
    BOOL aggregate = (options & BDSKImportAggregate) != 0;
    BDSKLastImportGroup *lastImportGroup = [groups lastImportGroup];
    if (aggregate && docFlags.aggregateImport && lastImportGroup)
        [importedItems addObjectsFromArray:[lastImportGroup publications]];
    docFlags.aggregateImport = aggregate;
    [importedItems addObjectsFromArray:newPubs];
    
    // set up the smart group that shows the latest import
    if (lastImportGroup)
        [lastImportGroup setPublications:importedItems];
    else
        [groups addChildGroup:[[BDSKLastImportGroup alloc] initWithLastImport:importedItems]];
	[self runScriptHookWithName:BDSKScriptHookNameImportPublications forPublications:newPubs];
    
    if ((options & BDSKImportWithTemporaryCiteKey)) {
        [self reportTemporaryCiteKeysForNewDocument:NO];
    } else if (hasDuplicateCiteKey) { // should we do this when we don't edit?
        NSAlert *alert = [[NSAlert alloc] init];
        [alert setMessageText:NSLocalizedString(@"Duplicate Cite Key", @"Message in alert dialog when duplicate cite key was found")];
        [alert setInformativeText:NSLocalizedString(@"One or more items you added have a cite key which is either already used in this document. You should provide a unique one.", @"Informative text in alert dialog")];
        // don't begin a sheet, because the edit command may have one put up already
        [alert runModal];
    }
}

- (void)importPublications:(NSArray *)newPubs options:(BDSKImportOptions)options {
    [self importPublications:newPubs publicationsToAutoFile:nil options:options];
}

- (NSArray *)importPublicationsFromPasteboard:(NSPasteboard *)pboard options:(BDSKImportOptions)options {
    NSArray *newPubs = nil;
    NSMutableArray *newFilePubs = nil;
	NSError *error = nil;
    BOOL verbose = (options & BDSKImportNonVerbose) == 0;
    
    if ([pboard canReadItemWithDataConformingToTypes:@[BDSKPasteboardTypePublications]]) {
        newPubs = [BibItem publicationsFromPasteboard:pboard macroResolver:[self macroResolver]];
    } else {
        NSArray *newURLs = [pboard readURLs];
        if ([newURLs count] > 0) {
            NSMutableArray *newURLPubs = [NSMutableArray array];
            NSArray *titles = [pboard readURLNames];
            if ([titles count] != [newURLs count])
                titles = nil;
            for (NSURL *newURL in newURLs) {
                if ([newURL isFileURL]) {
                    NSURL *fileURL = newURL;
                    NSArray *parsedItems = [self extractPublicationsFromFileURL:fileURL verbose:verbose error:&error];
                    if ([parsedItems count] > 0) {
                        [newURLPubs addObjectsFromArray:parsedItems];
                    } else {
                        if ([fileURL isFileReferenceURL])
                            fileURL = [fileURL filePathURL];
                        BibItem *item = [BibItem itemWithFileURL:fileURL owner:self];
                        if (newFilePubs == nil)
                            newFilePubs = [NSMutableArray array];
                        [newURLPubs addObject:item];
                        [newFilePubs addObject:item];
                    }
                } else {
                    [newURLPubs addObject:[BibItem itemWithURL:newURL title:[titles objectAtIndex:[newURLs indexOfObject:newURL]] owner:self]];
                }
            }
            if ([newURLPubs count] > 0)
                newPubs = newURLPubs;
        } else {
            NSArray *strings = [pboard readObjectsForClasses:@[[NSString class]] options:@{}];
            if ([strings count] > 0) {
                NSString *string = [strings componentsJoinedByString:@"\n\n"];
                BDSKStringType stringType = BDSKStringTypeUnknown;
                // sniffing the string for RIS is broken because RefMiner puts junk at the beginning
                if ([pboard canReadItemWithDataConformingToTypes:@[BDSKReferenceMinerStringPboardType]])
                    stringType = BDSKStringTypeReferenceMiner;
                newPubs = [BDSKStringParser itemsFromString:string ofType:stringType owner:self error:&error];
            } else {
                // errors are key, value
                error = [NSError localErrorWithCode:kBDSKParserFailed localizedDescription:NSLocalizedString(@"Did not find anything appropriate on the pasteboard", @"Error description")];
            }
        }
    }
    
    if ([error isLocalErrorWithCode:kBDSKHadMissingCiteKeys]) {
        // warning shown later
        options |= BDSKImportWithTemporaryCiteKey;
    } else if ([error isLocalErrorWithCode:kBDSKBibTeXParserFailed]) {
        // this asks whether to ignore partially failed bibtex when verbose, otherwise just ignore
        if (verbose == NO || [self presentError:error] == NO)
            newPubs = nil;
    } else if (error && verbose) {
        // display error for non-bibtex string parsers when verbose
        [self presentError:error];
    }
    
    if([newPubs count] > 0)
		[self importPublications:newPubs publicationsToAutoFile:newFilePubs options:options];
    
    return newPubs;
}

#pragma mark -
#pragma mark Sorting

- (void)sortPubsByKey:(NSString *)key{
    if (key == nil && sortKey == nil)
        return;
    
    BOOL shouldSave = NO;
    
    if (key == nil) {
        // a nil argument means resort the current column in the same order
    } else if ([key isEqualToString:BDSKImportOrderString] == NO && [key isEqualToString:BDSKRelevanceString] == NO) {
        if ([sortKey isEqualToString:key] == NO) {
            previousSortKey = sortKey;
            docFlags.previousSortDescending = docFlags.sortDescending;
            sortKey = key;
            docFlags.sortDescending = NO;
            shouldSave = YES;
        } else if (tmpSortKey == nil) {
            // User clicked same column, change sort order, 
            // however if tmpSortKey was set this is probably after removing an ImportOrder or Relevance column, and we should reinstate the previous sort order
            docFlags.sortDescending = !docFlags.sortDescending;
            shouldSave = YES;
        }
        tmpSortKey = nil;
    } else if ([tmpSortKey isEqualToString:key]) {
        // User clicked same column, change sort order
        docFlags.tmpSortDescending = !docFlags.tmpSortDescending;
    } else {
        tmpSortKey = key;
        docFlags.tmpSortDescending = [key isEqualToString:BDSKRelevanceString];
    }
    
    if (previousSortKey == nil) {
        previousSortKey = sortKey;
        docFlags.previousSortDescending = docFlags.sortDescending;
    }
    
    if (shouldSave) {
        NSUserDefaults *sud = [NSUserDefaults standardUserDefaults];
        [sud setObject:sortKey forKey:BDSKDefaultSortedTableColumnKey];
        [sud setBool:docFlags.sortDescending forKey:BDSKDefaultSortedTableColumnIsDescendingKey];
        [sud setObject:previousSortKey forKey:BDSKDefaultSubsortedTableColumnKey];
        [sud setBool:docFlags.previousSortDescending forKey:BDSKDefaultSubsortedTableColumnIsDescendingKey];
    }
    
    NSMutableArray *sortDescriptors = [NSMutableArray arrayWithObjects:
        [NSSortDescriptor tableSortDescriptorForIdentifier:sortKey ascending:!docFlags.sortDescending],
        [NSSortDescriptor tableSortDescriptorForIdentifier:previousSortKey ascending:!docFlags.previousSortDescending], nil];
    
    // Set the graphic for the new column header
    NSTableColumn *oldTC = [tableView highlightedTableColumn];
    NSTableColumn *newTC;
    BOOL ascending;
    if (tmpSortKey) {
        newTC = [tableView tableColumnWithIdentifier:tmpSortKey];
        ascending = !docFlags.tmpSortDescending;
        [sortDescriptors insertObject:[NSSortDescriptor tableSortDescriptorForIdentifier:tmpSortKey ascending:!docFlags.tmpSortDescending] atIndex:0];
    } else {
        newTC = [tableView tableColumnWithIdentifier:sortKey];
        ascending = !docFlags.sortDescending;
    }
    if ([oldTC isEqual:newTC] == NO) {
        [tableView setHighlightedTableColumn:newTC];
        if (oldTC)
            [tableView setIndicatorImage:nil inTableColumn:oldTC];
    }
    [tableView setIndicatorImageForAscending:ascending inTableColumn:newTC];
    
    // @@ DON'T RETURN WITHOUT RESETTING THIS!
    // this is a hack to keep us from getting selection change notifications while sorting (which updates the TeX and attributed text previews)
    docFlags.ignoreSelectionChange = YES;
    
    // cache the selection; this works for multiple publications
    NSArray *pubsToSelect = nil;
    if ([tableView numberOfSelectedRows])
        pubsToSelect = [shownPublications objectsAtIndexes:[tableView selectedRowIndexes]];
    
    // sort by new primary column, subsort with previous primary column
    [shownPublications mergeSortUsingDescriptors:sortDescriptors];
    
    // have to reload so the rows get set up right, but a full updateStatus flashes the preview, which is annoying (and the preview won't change if we're maintaining the selection)
    [tableView reloadData];
    
    // fix the selection
    [self selectPublications:pubsToSelect];
    [tableView scrollRowToCenter:[tableView selectedRow]]; // just go to the last one
    
    // reset
    docFlags.ignoreSelectionChange = NO;
}

#pragma mark -
#pragma mark Selection

- (NSInteger)numberOfSelectedPubs{
    if ([self displaysControlView:BDSKControlViewFileSearch])
        return [[fileSearchController selectedIdentifierURLs] count];
    else
        return [tableView numberOfSelectedRows];
}

- (NSArray *)selectedPublications{
    NSArray *selPubs = nil;
    if ([self displaysControlView:BDSKControlViewFileSearch]) {
        if ([[fileSearchController tableView] numberOfSelectedRows])
            selPubs =  [publications itemsForIdentifierURLs:[fileSearchController selectedIdentifierURLs]];
    } else if ([tableView numberOfSelectedRows]) {
        selPubs = [shownPublications objectsAtIndexes:[tableView selectedRowIndexes]];
    }
    return selPubs;
}

- (NSInteger)numberOfClickedOrSelectedPubs{
    switch ([self displaysFileSearch]) {
        case NSControlStateValueOff: return [tableView numberOfClickedOrSelectedRows];
        case NSControlStateValueOn: return [[fileSearchController clickedOrSelectedIdentifierURLs] count];
        default: return 0;
    }
}

- (NSArray *)clickedOrSelectedPublications{
    NSArray *selPubs = nil;
    switch ([self displaysFileSearch]) {
        case NSControlStateValueOff:
            if ([tableView numberOfClickedOrSelectedRows])
                selPubs = [shownPublications objectsAtIndexes:[tableView clickedOrSelectedRowIndexes]];
            break;
        case NSControlStateValueOn:
            if ([[fileSearchController clickedOrSelectedResults] count])
                selPubs =  [publications itemsForIdentifierURLs:[fileSearchController clickedOrSelectedIdentifierURLs]];
            break;
        default: break;
    }
    return selPubs;
}

- (BibItem *)singleSelectedPublication {
    if ([self displaysControlView:BDSKControlViewFileSearch] == NO && [self hasGroupTypeSelected:BDSKExternalGroupType] == NO && [tableView numberOfSelectedRows] == 1)
        return [shownPublications objectAtIndex:[tableView selectedRow]];
    return nil;
}

- (BOOL)selectItemsForCiteKeys:(NSArray *)citeKeys selectLibrary:(BOOL)flag {

    // make sure we can see the publication, if it's still in the document
    if (flag)
        [self selectLibraryGroup:nil];
    [tableView deselectAll:self];
    [self setSearchString:@""];

    NSMutableArray *itemsToSelect = [NSMutableArray array];
    for (NSString *key in citeKeys)
        [itemsToSelect addObjectsFromArray:[publications itemsForCiteKey:key]];
    if ([itemsToSelect count] > 0) {
        [self selectPublications:itemsToSelect];
        return YES;
    } else {
        return NO;
    }
}

- (void)selectPublication:(BibItem *)bib{
	[self selectPublications:@[bib]];
}

- (void)selectPublications:(NSArray *)bibArray{
    
	NSIndexSet *indexes = [shownPublications indexesOfObjectsIdenticalTo:bibArray];
    
    [tableView selectRowIndexes:indexes byExtendingSelection:NO];
    if([indexes count])
        [tableView scrollRowToCenter:[indexes firstIndex]];
}

- (NSArray *)selectedFileURLs {
    if ([self displaysControlView:BDSKControlViewFileSearch])
        return [fileSearchController selectedURLs];
    else
        return [[self selectedPublications] valueForKeyPath:@"@unionOfArrays.localFiles.URL"];
}

- (NSArray *)clickedOrSelectedFileURLs {
    switch ([self displaysFileSearch]) {
        case NSControlStateValueOff: return [[self clickedOrSelectedPublications] valueForKeyPath:@"@unionOfArrays.localFiles.URL"];
        case NSControlStateValueOn: return [fileSearchController clickedOrSelectedURLs];
        default: return nil;
    }
}

- (NSArray *)selectedRemoteURLs {
    return [[self selectedPublications] valueForKeyPath:@"@unionOfArrays.remoteURLs.URL"];
}

- (NSArray *)clickedOrSelectedRemoteURLs {
    return [[self clickedOrSelectedPublications] valueForKeyPath:@"@unionOfArrays.remoteURLs.URL"];
}

- (NSArray *)selectedURLsForField:(NSString *)field {
    NSMutableArray *urls = [NSMutableArray array];
    for (BibItem *pub in [self selectedPublications]) {
        NSURL *url = [pub URLForField:field];
        if (url)
            [urls addObject:url];
    }
    return urls;
}

- (NSArray *)clickedOrSelectedURLsForField:(NSString *)field {
    NSMutableArray *urls = [NSMutableArray array];
    for (BibItem *pub in [self clickedOrSelectedPublications]) {
        NSURL *url = [pub URLForField:field];
        if (url)
            [urls addObject:url];
    }
    return urls;
}

#pragma mark Find panel

- (NSString *)selectedStringForFind {
    // @@ check for hidden?
    return [bottomPreviewController currentSelectionString] ?: [sidePreviewController currentSelectionString];
}

#pragma mark -
#pragma mark Printing support

- (NSPrintOperation *)printOperationWithSettings:(NSDictionary *)printSettings error:(NSError **)outError {
    NSString *string = [self bibTeXStringDroppingInternal:NO forPublications:[self publications]];
    NSAttributedString *attrString = [[NSAttributedString alloc] initWithString:string attributeName:NSFontAttributeName attributeValue:[NSFont userFontOfSize:0.0]];
    return [NSPrintOperation printOperationWithAttributedString:attrString printInfo:[self printInfo] settings:printSettings];
}

#pragma mark -
#pragma mark Auto handling of changes

- (BDSKAutoGenerateStatus)userChangedField:(NSString *)fieldName ofPublications:(NSArray *)pubs from:(NSArray *)oldValues to:(NSArray *)newValues{
    BDSKAutoGenerateStatus rv = BDSKAutoGeneratedNone;
    
    NSMutableArray *generateKeyPubs = [NSMutableArray arrayWithCapacity:[pubs count]];
    NSMutableArray *autoFilePapers = [NSMutableArray arrayWithCapacity:[pubs count]];
    BOOL shouldAutoFile = [[NSUserDefaults standardUserDefaults] boolForKey:BDSKFilePapersAutomaticallyKey];
    BOOL autoFileLocalUrl = [[NSUserDefaults standardUserDefaults] boolForKey:BDSKUseLocalUrlAndUrlKey];

    for (BibItem *pub in pubs) {
        
        // ??? will this ever happen?
        BDSKEditor *editor = [self editorForPublication:pub];
        if (editor && [editor commitEditing] == NO)
            continue;
        
        // generate cite key if we have enough information
        if ([pub canAutogenerateCiteKey])
            [generateKeyPubs addObject:pub];
        
        // autofile paper if we have enough information
        if (shouldAutoFile){
            if (autoFileLocalUrl == NO) {
                for (BDSKLinkedFile *file in [pub localFiles])
                    if ([[pub filesToBeFiled] containsObject:file] && [pub canSetURLForLinkedFile:file])
                        [autoFilePapers addObject:file];
            } else if ([pub canSetURLForField:BDSKLocalUrlString]) {
                [autoFilePapers addObject:pub];
            }
        }
	}
    
    if([generateKeyPubs count]){
        [self generateCiteKeysForPublications:generateKeyPubs];
        rv |= BDSKAutoGeneratedCiteKey;
    }
    if([autoFilePapers count]){
        if (autoFileLocalUrl)
            [[BDSKFiler sharedFiler] autoFileItems:autoFilePapers forField:BDSKLocalUrlString fromDocument:self check:NO actionName:nil];
        else
            [[BDSKFiler sharedFiler] autoFileLinkedFiles:autoFilePapers fromDocument:self check:NO actionName:nil];
        rv |= BDSKAutoFiled;
    }
    
	[self runScriptHookWithName:BDSKScriptHookNameChangeField
        forPublications:pubs field:fieldName oldValues:oldValues newValues:newValues];
    
    return rv;
}

- (BDSKAutoGenerateStatus)userChangedField:(NSString *)fieldName ofPublication:(BibItem *)pub from:(id)oldValue to:(id)newValue{
    return [self userChangedField:fieldName ofPublications:@[pub] from:@[oldValue ?: @""] to:@[oldValue ?: @""]];
}

- (void)userAddedURL:(NSURL *)aURL forPublication:(BibItem *)pub {
	BDSKTypeManager *typeMan = [BDSKTypeManager sharedManager];
    if ([aURL isFileURL] == NO && [NSString isEmptyString:[pub valueOfField:BDSKUrlString]] && [[pub remoteURLs] count] == 1 && 
        ([[typeMan requiredFieldsForType:[pub pubType]] containsObject:BDSKUrlString] || [[typeMan optionalFieldsForType:[pub pubType]] containsObject:BDSKUrlString])) {
        [pub setField:BDSKUrlString toValue:[aURL absoluteString]];
    }
    
    [self runScriptHookWithName:BDSKScriptHookNameAddFile
        forPublications:@[pub]
        field:[aURL isFileURL] ? BDSKLocalFileString : BDSKRemoteURLString 
        oldValues:@[] newValues:@[[aURL isFileURL] ? [aURL path] : [aURL absoluteString]]];
}

- (void)userRemovedURL:(NSURL *)aURL forPublication:(BibItem *)pub {
	[self runScriptHookWithName:BDSKScriptHookNameRemoveFile
        forPublications:@[pub]
        field:([aURL isEqual:[NSNull null]] || [aURL isFileURL]) ? BDSKLocalFileString : BDSKRemoteURLString 
        oldValues:@[[aURL isEqual:[NSNull null]] ? (id)aURL : [aURL isFileURL] ? [aURL path] : [aURL absoluteString]] newValues:@[]];
}

- (void)runScriptHookWithName:(NSString *)name forPublications:(NSArray *)items {
    [self runScriptHookWithName:name forPublications:items field:nil oldValues:nil newValues:nil completionHandler:NULL];
}

- (void)runScriptHookWithName:(NSString *)name forPublications:(NSArray *)items field:(NSString *)field oldValues:(NSArray *)oldValues newValues:(NSArray *)newValues {
    [self runScriptHookWithName:name forPublications:items field:field oldValues:oldValues newValues:newValues completionHandler:NULL];
}

- (void)runScriptHookWithName:(NSString *)name forPublications:(NSArray *)items completionHandler:(void (^)(BOOL cancelled))handler {
    [self runScriptHookWithName:name forPublications:items field:nil oldValues:nil newValues:nil completionHandler:handler];
}

- (void)runScriptHookWithName:(NSString *)name forPublications:(NSArray *)items field:(NSString *)field oldValues:(NSArray *)oldValues newValues:(NSArray *)newValues completionHandler:(void (^)(BOOL cancelled))handler {
    BDSKScriptHook *scriptHook = [BDSKScriptHook newWithName:name];
    if (scriptHook) {
        // set the values
        [scriptHook setDocument:self];
        [scriptHook setField:field];
        [scriptHook setOldValues:oldValues];
        [scriptHook setValues:newValues];
        [scriptHook runWithPublications:items completionHandler:handler];
    } else if (handler) {
        handler(NO);
    }
}

@end
