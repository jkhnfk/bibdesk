//
//  BDSKTextImportController.m
//  BibDesk
//
//  Created by Michael McCracken on 4/13/05.
/*
 This software is Copyright (c) 2005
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

#import "BDSKTextImportController.h"
#import "BDSKOwnerProtocol.h"
#import "BibItem.h"
#import "BDSKTypeManager.h"
#import "BDSKTypeSelectHelper.h"
#import <WebKit/WebKit.h>
#import "BDSKWKWebView.h"
#import "BDSKCiteKeyFormatter.h"
#import "BDSKFieldNameFormatter.h"
#import "BDSKComplexStringFormatter.h"
#import "BDSKCitationFormatter.h"
#import "BDSKDownloader.h"
#import "BDSKEdgeView.h"
#import "NSFileManager_BDSKExtensions.h"
#import "BDSKAppController.h"
#import "BDSKFieldEditor.h"
#import "BDSKFieldSheetController.h"
#import "BDSKMacroResolver.h"
#import "NSImage_BDSKExtensions.h"
#import "BDSKStringParser.h"
#import "NSArray_BDSKExtensions.h"
#import "BDSKPublicationsArray.h"
#import "BDSKBookmarkController.h"
#import "BDSKLinkedFile.h"
#import "BDSKCompletionManager.h"
#import "NSEvent_BDSKExtensions.h"
#import "NSInvocation_BDSKExtensions.h"
#import "NSWindowController_BDSKExtensions.h"
#import "NSEvent_BDSKExtensions.h"
#import "BDSKURLSheetController.h"
#import "NSTextView_BDSKExtensions.h"
#import "NSError_BDSKExtensions.h"
#import "NSAttributedString_BDSKExtensions.h"
#import "NSColor_BDSKExtensions.h"
#import "NSTableView_BDSKExtensions.h"
#import "NSString_BDSKExtensions.h"
#import "BDSKComplexString.h"
#import "NSWorkspace_BDSKExtensions.h"
#import "BDSKDownloadManager.h"
#import "BDSKBookmark.h"

#define BDSKTextImportControllerFrameAutosaveName @"BDSKTextImportController Frame Autosave Name"

#define BDSKTouchBarItemIdentifierAdd @"edu.ucsd.mmccrack.bibdesk.touchbar-item.add"
#define BDSKTouchBarItemIdentifierAddAndClose @"edu.ucsd.mmccrack.bibdesk.touchbar-item.addAndClose"
#define BDSKTouchBarItemIdentifierClose @"edu.ucsd.mmccrack.bibdesk.touchbar-item.close"
#define BDSKTouchBarItemIdentifierClear @"edu.ucsd.mmccrack.bibdesk.touchbar-item.clear"

#define FIELDNAME_COLUMN @"FieldName"
#define KEY_COLUMN @"Num"

enum {
    BDSKWebViewCustomMenuActionNone,
    BDSKWebViewCustomMenuActionOpenLink = 1001,
    BDSKWebViewCustomMenuActionBookmarkLink,
    BDSKWebViewCustomMenuActionAddLink,
    BDSKWebViewCustomMenuActionSaveLink,
    BDSKWebViewCustomMenuActionDownloadLink
};

static char BDSKTextImportWebViewObservationContext;

#if MAC_OS_X_VERSION_MAX_ALLOWED < 110300
@class WKDownload;
#define WKNavigationActionPolicyDownload 2
#define WKNavigationResponsePolicyDownload 2
@protocol WKDownloadDelegate <NSObject>
@end
@interface WKDownload : NSObject <NSProgressReporting>
@property (nonatomic, readonly, nullable) NSURLRequest *originalRequest;
@property (nonatomic, readonly, weak) WKWebView *webView;
@property (nonatomic, weak) id <WKDownloadDelegate> delegate;
- (void)cancel:(void(^)(NSData * resumeData))completionHandler;
@end
@interface WKWebView (BDSKBigSurDeclarations)
- (void)startDownloadUsingRequest:(NSURLRequest *)request completionHandler:(void(^)(WKDownload *))completionHandler;
@end
@interface WKNavigationAction (BDSKBigSurDeclarations)
@property (nonatomic, readonly) BOOL shouldPerformDownload;
@end
#endif

#pragma mark -

@interface BDSKTextImportController () <BDSKCitationFormatterDelegate, BDSKDownloadDelegate, WKNavigationDelegate, BDSKUIDelegate>

- (void)handleFlagsChangedNotification:(NSNotification *)notification;
- (void)handleBibItemChangedNotification:(NSNotification *)notification;
- (void)handleTextSelectionChangedNotification:(NSNotification *)notification;

- (void)finalizeChangesPreservingSelection:(BOOL)shouldPreserveSelection;

- (void)loadPasteboardData;
- (void)showWebViewWithURL:(NSURL *)url;
- (void)loadFromFileURL:(NSURL *)url;
- (void)setShowingWebView:(BOOL)showWebView;
- (void)setupWebView;
- (void)clearWebView;
- (void)updateTypeAndFields;
- (void)updateColumnWidths;
- (void)updateLinkedFileUI;

- (void)cancelDownload;
- (void)setLocalUrlFromDownload;
- (void)setDownloading:(BOOL)downloading;

- (BOOL)addCurrentSelectionToFieldAtIndex:(NSUInteger)index;
- (void)recordChangingField:(NSString *)fieldName toValue:(NSString *)value;

- (void)autoDiscoverDataFromString:(NSString *)string;
- (void)setCiteKeyDuplicateWarning:(BOOL)set;

@end

@implementation BDSKTextImportController

@synthesize sourceTextView, itemTableView, citeKeyField, statusLine, linkedFileField1, linkedFileImageView1, linkedFileField2, linkedFileImageView2, addButton, addAndCloseButton, closeButton, clearButton, itemTypeButton, actionMenuButton, splitView, sourceView, webViewBox, webViewView, progressIndicator, backButton, forwardButton, stopOrReloadButton, citeKeyWarningButton, webView, addedPublications=itemsAdded;
@dynamic publication;

- (instancetype)initForOwner:(id <BDSKOwner>)anOwner {
    self = [super initWithWindow:nil];
    if(self){
        owner = anOwner;
        publications = [[owner publications] copyTemporary];
        BibItem *item = [[BibItem alloc] init];
        [item setOwner:self];
        [publications addObject:item];
        fields = [[NSMutableArray alloc] init];
        webView = nil;
        showingWebView = NO;
        itemsAdded = [[NSMutableArray alloc] init];
		webSelection = nil;
		tableCellFormatter = [[BDSKComplexStringFormatter alloc] initWithMacroResolver:[owner macroResolver]];
		crossrefFormatter = [[BDSKCiteKeyFormatter alloc] init];
        [crossrefFormatter setAllowsEmptyString:YES];
		citationFormatter = [[BDSKCitationFormatter alloc] initWithDelegate:self];
    }
    return self;
}

- (void)dealloc{
    BDSKASSERT(download == nil);
    [webView setNavigationDelegate:nil];
    [webView setUIDelegate:nil];
    [itemTableView setDelegate:nil];
    [itemTableView setDataSource:nil];
    [splitView setDelegate:nil];
    [citeKeyField setDelegate:nil];
}

- (NSString *)windowNibName { return @"TextImport"; }

- (void)windowDidLoad{
    [citeKeyField setStringValue:[[self publication] citeKey]];
    
    [statusLine setStringValue:@""];
	
    [itemTypeButton removeAllItems];
    [itemTypeButton addItemsWithTitles:[[BDSKTypeManager sharedManager] types]];
    [self updateTypeAndFields];
    
    [self updateLinkedFileUI];
    
    [sourceTextView setTextColor:[NSColor textColor]];
    if (@available(macOS 10.14, *))
        [sourceTextView setDrawsBackground:NO];
	
    [webViewBox setEdges:BDSKRectEdgesEvery];
    [webViewBox setBackgroundColors:nil];
    [webViewBox setBackgroundView:nil];
    
    [sourceTextView setAutomaticQuoteSubstitutionEnabled:NO];
    [sourceTextView setAutomaticDashSubstitutionEnabled:NO];
    [sourceTextView setAutomaticLinkDetectionEnabled:NO];
    
    [itemTableView registerForDraggedTypes:@[NSPasteboardTypeString, NSPasteboardTypeURL]];
    [itemTableView setDoubleAction:@selector(addTextToCurrentFieldAction:)];
    
    [itemTableView setTypeSelectHelper:[[BDSKTypeSelectHelper alloc] init]];

    [self setWindowFrameAutosaveName:BDSKTextImportControllerFrameAutosaveName];
    
    [[NSNotificationCenter defaultCenter] addObserver:self
                                             selector:@selector(handleFlagsChangedNotification:)
                                                 name:BDSKFlagsChangedNotification
                                               object:nil];
    [[NSNotificationCenter defaultCenter] addObserver:self
                                             selector:@selector(handleBibItemChangedNotification:)
                                                 name:BDSKBibItemChangedNotification
                                               object:nil];
    [[NSNotificationCenter defaultCenter] addObserver:self
                                             selector:@selector(handleTextSelectionChangedNotification:)
                                                 name:NSTextViewDidChangeSelectionNotification
                                               object:sourceTextView];
}

#pragma mark Accessors

- (BibItem *)publication {
    return [publications lastObject];
}

#pragma mark Calling the main sheet

- (void)beginSheetForURL:(NSURL *)aURL modalForWindow:(NSWindow *)aWindow completionHandler:(void (^)(NSModalResponse result))handler {
    // make sure we loaded the nib
    [self window];
    if (aURL == nil)
        [self loadPasteboardData];
	else if ([aURL isFileURL])
		[self loadFromFileURL:aURL];
	else
		[self showWebViewWithURL:aURL];
    [super beginSheetModalForWindow:aWindow completionHandler:handler];
}

- (void)beginSheetModalForWindow:(NSWindow *)aWindow completionHandler:(void (^)(NSModalResponse result))handler {
    [self beginSheetForURL:nil modalForWindow:aWindow completionHandler:handler];
}

#pragma mark Actions

- (IBAction)addItemAction:(id)sender{
    // make the tableview stop editing:
    [self finalizeChangesPreservingSelection:NO];
    [[self undoManager] removeAllActions];
    
    BibItem *lastItem = [self publication];
	[itemsAdded addObject:lastItem];
    [lastItem setOwner:nil];
    
    BibItem *newItem = ([NSEvent standardModifierFlags] & NSEventModifierFlagOption) ? [lastItem copy] : [[BibItem alloc] init];
    [newItem setOwner:self];
    [publications addObject:newItem];
	
	NSInteger numItems = [itemsAdded count];
	NSString *pubSingularPlural = (numItems == 1) ? NSLocalizedString(@"publication", @"publication, in status message") : NSLocalizedString(@"publications", @"publications, in status message");
    [statusLine setStringValue:[NSString stringWithFormat:NSLocalizedString(@"%ld %@ added.", @"format string for pubs added. args: one NSInteger for number added, then one string for singular or plural of publication(s)."), (long)numItems, pubSingularPlural]];
    
    [itemTypeButton selectItemWithTitle:[newItem pubType]];
    [citeKeyField setStringValue:[newItem citeKey]];
    [self setCiteKeyDuplicateWarning:[newItem isValidCiteKey:[newItem citeKey]] == NO];
    [itemTableView reloadData];
    [self updateLinkedFileUI];
}

- (IBAction)closeAction:(id)sender{
    // make the tableview stop editing:
    [self finalizeChangesPreservingSelection:NO];
    [[self undoManager] removeAllActions];
    
    // cleanup
    [self cancelDownload];
    [self clearWebView];
    
    [itemTableView setTypeSelectHelper:nil];
    
    [self dismiss:sender];
}

- (IBAction)addItemAndCloseAction:(id)sender{
	[self addItemAction:sender];
	[self closeAction:sender];
}

- (IBAction)clearAction:(id)sender{
    [[self undoManager] removeAllActions];
    
    [[self publication] setOwner:nil];
    [publications removeLastObject];
    
    BibItem *newItem = [[BibItem alloc] init];
    [newItem setOwner:self];
    [publications addObject:newItem];
    
    [itemTypeButton selectItemWithTitle:[newItem pubType]];
    [citeKeyField setStringValue:[newItem citeKey]];
    [self setCiteKeyDuplicateWarning:[newItem isValidCiteKey:[newItem citeKey]] == NO];
    [itemTableView reloadData];
    [self updateLinkedFileUI];
}

- (IBAction)showHelpAction:(id)sender{
    NSString *helpBookName = [[NSBundle mainBundle] objectForInfoDictionaryKey: @"CFBundleHelpBookName"];
	[[NSHelpManager sharedHelpManager] openHelpAnchor:@"AddingReferencesFromTextSources" inBook:helpBookName];
}

- (IBAction)addTextToCurrentFieldAction:(id)sender{
    
    if ([self addCurrentSelectionToFieldAtIndex:[sender selectedRow]] == NO)
        NSBeep();
}

- (IBAction)changeTypeOfBibAction:(id)sender{
    NSString *type = [[sender selectedItem] title];
    BibItem *item = [self publication];
    
    if ([[item pubType] isEqualToString:type])
        return;
    
    [item setPubType:type];
    [[NSUserDefaults standardUserDefaults] setObject:type forKey:BDSKPubTypeStringKey];

	[[self undoManager] setActionName:NSLocalizedString(@"Change Type", @"Undo action name")];
}

- (IBAction)importFromPasteboardAction:(id)sender{
	[self loadPasteboardData];
}

- (IBAction)importFromWebAction:(id)sender{
	BDSKURLSheetController *urlSheetController = [[BDSKURLSheetController alloc] init];
    [urlSheetController beginSheetModalForWindow:[self window] completionHandler:^(NSModalResponse result){
        if(result == NSModalResponseOK){
            // setup webview and load page
            
            [self setShowingWebView:YES];
            
            NSURL *url = [urlSheetController URL];
            
            if(url == nil){
                [[urlSheetController window] orderOut:nil];
                NSAlert *alert = [[NSAlert alloc] init];
                [alert setMessageText:NSLocalizedString(@"Error", @"Message in alert dialog when error occurs")];
                [alert setInformativeText:NSLocalizedString(@"Mac OS X does not recognize this as a valid URL.  Please re-enter the address and try again.", @"Informative text in alert dialog")];
                [alert beginSheetModalForWindow:[self window] completionHandler:NULL];
            } else {        
                [webView loadRequest:[NSURLRequest requestWithURL:url]];
            }
        }        
    }];
}

- (IBAction)importFromFileAction:(id)sender{
    NSOpenPanel *oPanel = [NSOpenPanel openPanel];
    [oPanel setAllowsMultipleSelection:NO];
    [oPanel setCanChooseDirectories:NO];
    [oPanel setAllowedFileTypes:[NSAttributedString textTypes]];

    [oPanel beginSheetModalForWindow:[self window] completionHandler:^(NSModalResponse result){
        if(result == NSModalResponseOK)
            [self loadFromFileURL:[[oPanel URLs] lastObject]];
    }];
}

- (IBAction)openBookmark:(id)sender{
    NSURL *url = [sender representedObject];
    if ([url isKindOfClass:[BDSKBookmark class]])
        url = [(BDSKBookmark *)url URL];
    if (url)
        [self showWebViewWithURL:url];
}

- (IBAction)stopOrReloadAction:(id)sender{
	if(isDownloading){
		[self setDownloading:NO];
	}else if (isLoading){
		[webView stopLoading:sender];
	}else{
		[webView reload:sender];
	}
}

- (IBAction)addField:(id)sender{
    BDSKTypeManager *typeMan = [BDSKTypeManager sharedManager];
    NSArray *currentFields = [[self publication] allFieldNames];
    NSArray *fieldNames = [typeMan allFieldNamesIncluding:@[BDSKCrossrefString] excluding:currentFields];
    
    BDSKFieldSheetController *addFieldController = [BDSKFieldSheetController fieldSheetControllerWithChoosableFields:fieldNames
                                                                             label:NSLocalizedString(@"Name of field to add:",@"Label for adding field")];
	[addFieldController beginSheetModalForWindow:[self window] completionHandler:^(NSModalResponse result){
        NSString *newField = [addFieldController chosenField];
        newField = [newField fieldName];
        
        if(newField == nil || [fields containsObject:newField] || result == NSModalResponseCancel)
            return;
        
        NSInteger row = [fields count];
        
        [fields addObject:newField];
        [self updateColumnWidths];
        [itemTableView reloadData];
        [itemTableView selectRowIndexes:[NSIndexSet indexSetWithIndex:row] byExtendingSelection:NO];
        [itemTableView editColumn:2 row:row withEvent:nil select:YES];
    }];
}

- (IBAction)changeCiteKey:(id)sender {
    BibItem *item = [self publication];
    NSString *newCiteKey = [sender stringValue];
    if ([newCiteKey isEqualToString:[item citeKey]] == NO) {
        [item setCiteKey:newCiteKey];
        [[self undoManager] setActionName:NSLocalizedString(@"Edit Cite Key", @"Undo action name")];
        [self setCiteKeyDuplicateWarning:[item isValidCiteKey:[item citeKey]] == NO];
    }
}

- (IBAction)changeValue:(id)sender {
    NSInteger row = [itemTableView rowForView:sender];
    if (row == -1)
        return;
    NSString *key = [fields objectAtIndex:row];
    NSString *value = [sender objectValue];
    NSString *oldValue = [[self publication] valueOfField:key];
    if ([oldValue isInherited] && [NSString isEmptyAsComplexString:value])
        [sender setObjectValue:oldValue];
    else if (NO == [value isEqualAsComplexString:oldValue])
        [self recordChangingField:key toValue:value];
}

- (IBAction)editSelectedFieldAsRawBibTeX:(id)sender{
	NSInteger row = [itemTableView selectedRow];
    if (row == -1 || [tableCellFormatter editAsComplexString] || [[fields objectAtIndex:row] isEqualToString:BDSKCrossrefString] || [[fields objectAtIndex:row] isCitationField])
        return;
    if ([itemTableView editedTextRow] != -1 && NO == [[self window] makeFirstResponder:nil]) {
        NSBeep();
        return;
    }
    [tableCellFormatter setEditAsComplexString:YES];
    [itemTableView editColumn:2 row:row withEvent:nil select:YES];
}

- (IBAction)generateCiteKey:(id)sender{
    // make the tableview stop editing:
    [self finalizeChangesPreservingSelection:YES];
	
    BibItem *item = [self publication];
    [item setCiteKey:[item suggestedCiteKey]];
    [[self undoManager] setActionName:NSLocalizedString(@"Generate Cite Key", @"Undo action name")];
}

- (IBAction)showCiteKeyWarning:(id)sender{
    NSAlert *alert = [[NSAlert alloc] init];
    [alert setMessageText:NSLocalizedString(@"Duplicate Cite Key", @"Message in alert dialog when duplicate cite key was found")];
    [alert setInformativeText:NSLocalizedString(@"The citation key you entered is either already used in this document or is empty. Please provide a unique one.", @"Informative text in alert dialog")];
    [alert beginSheetModalForWindow:[self window] completionHandler:NULL];
}

#pragma mark WebView contextual menu actions

- (void)addBookmark:(id)sender {
    NSURL *aURL = [webView URL];
    NSString *name = [webView title] ?: [aURL lastPathComponent];
    if (aURL)
        [[BDSKBookmarkController sharedBookmarkController] addBookmarkWithURL:aURL proposedName:name modalForWindow:[self window]];
}

- (void)copyLocationAsRemoteUrl:(id)sender{
    NSURL *aURL = [webView URL];
	
	if (aURL) {
        if ([[NSUserDefaults standardUserDefaults] boolForKey:BDSKUseLocalUrlAndUrlKey])
            [[self publication] setField:[aURL isFileURL] ? BDSKLocalUrlString : BDSKUrlString toURLValue:aURL];
        else
            [[self publication] addFileForURL:aURL autoFile:YES runScriptHook:NO];
        [[self undoManager] setActionName:NSLocalizedString(@"Edit Publication", @"Undo action name")];
	}
}

- (void)performCustomMenuAction:(id)sender {
    NSMenuItem *origItem = [sender representedObject];
    
    if ([origItem isKindOfClass:[NSMenuItem class]] == NO) {
        customMenuAction = BDSKWebViewCustomMenuActionNone;
        NSBeep();
        return;
    }
    
    customMenuAction = [sender tag];
    
    if (customMenuAction != BDSKWebViewCustomMenuActionNone) {
        [NSApp sendAction:[origItem action] to:[origItem target] from:origItem];
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.7 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
            customMenuAction = BDSKWebViewCustomMenuActionNone;
        });
    } else {
        NSBeep();
    }
}

#pragma mark UndoManager

- (NSUndoManager *)undoManager {
    if (undoManager == nil)
        undoManager = [[NSUndoManager alloc] init];
    return undoManager;
}

- (NSUndoManager *)windowWillReturnUndoManager:(NSWindow *)sender {
    return [self undoManager];
}

#pragma mark BDSKOwner protocol

- (BDSKPublicationsArray *)publications {
    return publications;
}

- (BDSKMacroResolver *)macroResolver {
    return [owner macroResolver];
}

- (NSURL *)fileURL {
    return [owner fileURL];
}


- (NSString *)basePath {
    return [owner basePath];
}

- (NSString *)documentInfoForKey:(NSString *)key {
    return [owner documentInfoForKey:key];
}

- (BOOL)isDocument { return NO; }

- (NSWindow *)windowForSheetForObject:(id)object {
     return [self window];
}

#pragma mark Private

- (void)handleFlagsChangedNotification:(NSNotification *)notification{
    NSUInteger modifierFlags = [NSEvent standardModifierFlags];
    
    if (modifierFlags & NSEventModifierFlagOption) {
        [addButton setTitle:NSLocalizedString(@"Add & Copy", @"Button title")];
    } else {
        [addButton setTitle:NSLocalizedString(@"Add", @"Button title")];
    }
}

- (void)handleBibItemChangedNotification:(NSNotification *)notification{
    BibItem *item = [self publication];
    
    if ([notification object] != [self publication])
        return;
	
    NSDictionary *userInfo = [notification userInfo];
	NSString *changeKey = [userInfo objectForKey:BDSKBibItemKeyKey];
    
    if ([changeKey isEqualToString:BDSKCiteKeyString]) {
        [publications changeCiteKey:[userInfo objectForKey:BDSKBibItemOldValueKey] forItem:item];
        [citeKeyField setStringValue:[item citeKey]];
        [self setCiteKeyDuplicateWarning:[item isValidCiteKey:[item citeKey]] == NO];
    } else if ([changeKey isEqualToString:BDSKCrossrefString]) {
        [publications changeCrossref:[userInfo objectForKey:BDSKBibItemOldValueKey] forItem:item];
        [itemTableView reloadData];
    } else if ([changeKey isEqualToString:BDSKPubTypeString]) {
        [self updateTypeAndFields];
    } else if ([changeKey isEqualToString:BDSKRemoteURLString]|| [changeKey isEqualToString:BDSKLocalFileString]) {
        [self updateLinkedFileUI];
    } else {
        [itemTableView reloadData];
    }
}

- (void)setTemporaryTypeSelectStatusMessage:(BOOL)shouldSet {
    NSString *message = [NSString stringWithFormat:NSLocalizedString(@"Press %@= to select a field to set the selection in.", @"Status message"), [NSString commandKeyIndicatorString]];
    if (shouldSet)
        [statusLine setStringValue:message];
    else if ([[statusLine stringValue] isEqualToString:message])
        [statusLine setStringValue:@""];
    
}

- (void)handleTextSelectionChangedNotification:(NSNotification *)notification{
    if ([sourceTextView window])
        [self setTemporaryTypeSelectStatusMessage:[sourceTextView selectedRange].length > 0];
}

- (void)finalizeChangesPreservingSelection:(BOOL)shouldPreserveSelection{
    NSResponder *firstResponder = [[self window] firstResponder];
    
	if ([firstResponder isKindOfClass:[NSText class]]) {
		NSTextView *textView = (NSTextView *)firstResponder;
		NSArray *selection = [textView selectedRanges];
		id textDelegate = [textView delegate];
        if ([textDelegate isKindOfClass:[NSTextField class]] && ([itemTableView rowForView:textDelegate] != -1 || textDelegate == citeKeyField)) {
            
            // now make sure we submit the edit
            if (NO == [[self window] makeFirstResponder:[self window]])
                [[self window] endEditingFor:nil];
            
            if (shouldPreserveSelection) {
                [textDelegate selectText:nil];
                [textView setSafeSelectedRanges:selection];
            }
        }
	}
}

#pragma mark Setup

- (void)setupWebView {
    WKWebViewConfiguration *config = [[WKWebViewConfiguration alloc] init];
    [config setApplicationNameForUserAgent:[NSString stringWithFormat:@"%@/%@", [[NSBundle mainBundle] objectForInfoDictionaryKey:(__bridge NSString *)kCFBundleNameKey], [[NSBundle mainBundle] objectForInfoDictionaryKey:@"CFBundleShortVersionString"]]];
    
    [self willChangeValueForKey:@"webView"];
    webView = [[BDSKWKWebView alloc] initWithFrame:NSRectToCGRect([webViewBox contentRect]) configuration:config];
    [self didChangeValueForKey:@"webView"];
    [webView setNavigationDelegate:self];
    [webView setUIDelegate:self];
    
    [webView addObserver:self forKeyPath:@"loading" options:0 context:&BDSKTextImportWebViewObservationContext];
    
    [webViewBox setContentView:webView];
}

- (void)clearWebView {
    [webView setNavigationDelegate:nil];
    [webView setUIDelegate:nil];
    
    @try { [webView removeObserver:self forKeyPath:@"loading" context:&BDSKTextImportWebViewObservationContext]; }
    @catch (id e) {}
}

- (void)loadPasteboardData{
    NSPasteboard *pb = [NSPasteboard generalPasteboard];

    NSURL *pbURL = [[pb readObjectsForClasses:@[[NSURL class]] options:@{}] firstObject];
    
    if(pbURL){
        // setup webview and load page
        [self showWebViewWithURL:pbURL];
        
    }else{
		
        NSString *pbType = [pb availableTypeFromArray:@[NSRTFDPboardType, NSRTFPboardType, NSStringPboardType]];
        
		[self setShowingWebView:NO];
		
        NSString *pbString = nil;
        NSAttributedString *pbAttrString = nil;
        
		if([pbType isEqualToString:NSRTFPboardType] || [pbType isEqualToString:NSRTFDPboardType]){
            pbAttrString = [[pb readObjectsForClasses:@[[NSAttributedString class]] options:@{}] firstObject];
            pbString = [[(NSAttributedString *)pbString string] stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
            if([pbString hasCaseInsensitivePrefix:@"http://"] || [pbString hasCaseInsensitivePrefix:@"https://"])
                pbURL = [NSURL URLWithString:pbString];
            
            if(pbURL){
                [self showWebViewWithURL:pbURL];
            }else{
                [[sourceTextView textStorage] setAttributedString:pbAttrString];
			}
            
		}else if([pbType isEqualToString:NSStringPboardType]){
            pbString = [[pb readObjectsForClasses:@[[NSString class]] options:@{}] firstObject];
            pbString = [pbString stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
            if([pbString hasCaseInsensitivePrefix:@"http://"] || [pbString hasCaseInsensitivePrefix:@"https://"])
                pbURL = [NSURL URLWithString:pbString];
            
            if(pbURL){
                [self showWebViewWithURL:pbURL];
            }else{
                [sourceTextView setString:pbString];
            }
		}else {
			
			[sourceTextView setString:NSLocalizedString(@"Sorry, BibDesk can't read this data type.", @"warning message when choosing \"new publication from pasteboard\" for an unsupported type")];
            return;
		}
        if (@available(macOS 10.14, *))
            [[sourceTextView textStorage] addTextColorAttribute];
        [self autoDiscoverDataFromString:[sourceTextView string]];
	}
}

- (void)showWebViewWithURL:(NSURL *)url{
    [self setShowingWebView:YES];
    [webView loadRequest:[NSURLRequest requestWithURL:url]];
}

- (void)loadFromFileURL:(NSURL *)url {
    NSTextStorage *text = [sourceTextView textStorage];
    NSLayoutManager *layoutManager = [[text layoutManagers] objectAtIndex:0];

    [[text mutableString] setString:@""];	// Empty the document
    
    [self setShowingWebView:NO];
    
    [text removeLayoutManager:layoutManager];
    [text beginEditing];			// Bracket with begin/end editing for efficiency
    [text readFromURL:url options:@{} documentAttributes:NULL error:NULL];	// Read!
    [text endEditing];
    [text addLayoutManager:layoutManager];	// Hook layout manager back up
    if (@available(macOS 10.14, *))
        [text addTextColorAttribute];
    
    [self autoDiscoverDataFromString:[text string]];
}

- (void)setShowingWebView:(BOOL)showWebView{
	if (showWebView != showingWebView) {
		showingWebView = showWebView;
		if (showingWebView) {
            if (webView == nil)
                [self setupWebView];
			[webViewView setFrame:[sourceView frame]];
			[splitView replaceSubview:sourceView with:webViewView];
		} else {
			[splitView replaceSubview:webViewView with:sourceView];
		}
        [self setTemporaryTypeSelectStatusMessage:NO];
	}
}

- (void)updateTypeAndFields {
    NSString *type = [[self publication] pubType];
    
    [itemTypeButton selectItemWithTitle:type];
    
    NSMutableArray *newFields = [NSMutableArray array];
    NSMutableArray *extraFields = [NSMutableArray array];
    NSSet *ignoredFields = [NSSet setWithObjects:BDSKDateAddedString, BDSKDateModifiedString, BDSKColorString, nil];
    BDSKTypeManager *typeMan = [BDSKTypeManager sharedManager];
    
    [newFields addObjectsFromArray:[typeMan regularFieldsForType:type]];
    [newFields addNonDuplicateObjectsFromArray:@[BDSKAbstractString, BDSKAnnoteString]];
    
    [[[self publication] pubFields] enumerateKeysAndObjectsUsingBlock:^(NSString *fieldName, NSString *value, BOOL *stop){
        if ([NSString isEmptyAsComplexString:value] == NO && [newFields containsObject:fieldName] == NO && [ignoredFields containsObject:fieldName] == NO)
            [extraFields addObject:fieldName];
    }];
    if ([extraFields count]) {
        [extraFields sortUsingSelector:@selector(caseInsensitiveNumericCompare:)];
        [newFields addObjectsFromArray:extraFields];
    }
    
    NSInteger editedRow = [itemTableView editedTextRow];
    NSString *editedField = nil;
    if (editedRow != -1) {
        [[self window] makeFirstResponder:nil];
        editedField = [fields objectAtIndex:editedRow];
    }
    
    [fields setArray:newFields];
    
    [self updateColumnWidths];
    
    [itemTableView reloadData];
    
    if (editedField && [fields containsObject:editedField]) {
        editedRow = [fields indexOfObject:editedField];
        [itemTableView selectRowIndexes:[NSIndexSet indexSetWithIndex:editedRow] byExtendingSelection:NO];
        [itemTableView editColumn:2 row:editedRow withEvent:nil select:YES];
    }
}

- (void)updateColumnWidths {
    NSTableColumn *tc1 = [itemTableView tableColumnWithIdentifier:KEY_COLUMN];
    NSTableColumn *tc2 = [itemTableView tableColumnWithIdentifier:FIELDNAME_COLUMN];
    NSCell *cell1 = [tc1 dataCell];
    NSCell *cell2 = [tc2 dataCell];
    __block CGFloat width1 = 0.0, width2 = 0.0;
    [fields enumerateObjectsUsingBlock:^(NSString *field, NSUInteger i, BOOL *stop){
        NSString *value = @"";
        if (i < 10)
            value = [NSString stringWithFormat:@"%@%lu", [NSString commandKeyIndicatorString], (unsigned long)((i + 1) % 10)];
        else if (i < 20)
            value = [NSString stringWithFormat:@"%@%@%lu", [NSString alternateKeyIndicatorString], [NSString commandKeyIndicatorString], (unsigned long)((i + 1) % 10)];
        [cell1 setStringValue:value];
        width1 = fmax(width1, ceil([cell1 cellSize].width));
        [cell2 setStringValue:[field localizedFieldName]];
        width2 = fmax(width2, ceil([cell2 cellSize].width));
    }];
    [tc1 setWidth:width1];
    [tc1 setMaxWidth:width1];
    [tc1 setMinWidth:width1];
    [tc2 setWidth:width2];
    [tc2 setMaxWidth:width2];
    [tc2 setMinWidth:width2];
    [itemTableView sizeToFit];
}

- (void)updateLinkedFileUI {
    BibItem *pub = [self publication];
    NSUInteger fileCount = [[pub localFiles] count];
    NSUInteger urlCount = [[pub remoteURLs] count];
    NSString *toolTip;
    if (fileCount > 0 && urlCount > 0) {
        [linkedFileImageView1 setImage:[NSImage paperclipImage]];
        [linkedFileField1 setStringValue:[NSString stringWithFormat:@"%lu", (unsigned long)fileCount]];
        toolTip = [[[pub existingLocalFiles] valueForKey:@"path"] componentsJoinedByString:@"\n"];
        [linkedFileImageView1 setToolTip:toolTip];
        [linkedFileField1 setToolTip:toolTip];
    } else {
        [linkedFileImageView1 setImage:nil];
        [linkedFileField1 setStringValue:@""];
        [linkedFileImageView1 setToolTip:nil];
        [linkedFileField1 setToolTip:nil];
    }
    if (urlCount > 0) {
        [linkedFileImageView2 setImage:[NSImage URLImage]];
        [linkedFileField2 setStringValue:[NSString stringWithFormat:@"%lu", (unsigned long)urlCount]];
        toolTip = [[[pub remoteURLs] valueForKeyPath:@"URL.absoluteString"] componentsJoinedByString:@"\n"];
        [linkedFileImageView2 setToolTip:toolTip];
        [linkedFileField2 setToolTip:toolTip];
    } else if (fileCount > 0) {
        [linkedFileImageView2 setImage:[NSImage paperclipImage]];
        [linkedFileField2 setStringValue:[NSString stringWithFormat:@"%lu", (unsigned long)fileCount]];
        toolTip = [[[pub existingLocalFiles] valueForKey:@"path"] componentsJoinedByString:@"\n"];
        [linkedFileImageView2 setToolTip:toolTip];
        [linkedFileField2 setToolTip:toolTip];
    } else {
        [linkedFileImageView2 setImage:nil];
        [linkedFileField2 setStringValue:@""];
        [linkedFileImageView2 setToolTip:nil];
        [linkedFileField2 setToolTip:nil];
    }
}

#pragma mark Page loading methods

- (void)setLoading:(BOOL)loading{
    if (isLoading != loading) {
        isLoading = loading;
        if (isLoading) {
			NSString *message = [NSLocalizedString(@"Loading page", @"Tool tip message") stringByAppendingEllipsis];
			[progressIndicator setToolTip:message];
			[statusLine setStringValue:@""];
			[stopOrReloadButton setImage:[NSImage imageNamed:NSImageNameStopProgressTemplate]];
			[stopOrReloadButton setToolTip:NSLocalizedString(@"Stop loading page", @"Tool tip message")];
			[stopOrReloadButton setKeyEquivalent:@""];
			[progressIndicator startAnimation:self];
			[progressIndicator setToolTip:message];
			[statusLine setStringValue:message];
		} else {
			[stopOrReloadButton setImage:[NSImage imageNamed:NSImageNameRefreshTemplate]];
			[stopOrReloadButton setToolTip:NSLocalizedString(@"Reload page", @"Tool tip message")];
			[stopOrReloadButton setKeyEquivalent:@"r"];
			[progressIndicator stopAnimation:self];
			[progressIndicator setToolTip:@""];
			[statusLine setStringValue:@""];
		}
	}
}

#pragma mark Download methods

- (void)cancelDownload{
    [download cancel];
	[self setDownloading:NO];
}

- (void)setLocalUrlFromDownload{
	NSURL *fileURL = [NSURL fileURLWithPath:downloadFileName isDirectory:NO];
	
    if ([[NSUserDefaults standardUserDefaults] boolForKey:BDSKUseLocalUrlAndUrlKey])
        [[self publication] setField:BDSKLocalUrlString toURLValue:fileURL];
    else
        [[self publication] addFileForURL:fileURL autoFile:YES runScriptHook:NO];
    [[self undoManager] setActionName:NSLocalizedString(@"Edit Publication", @"Undo action name")];
}

- (void)setDownloading:(BOOL)downloading{
    if (isDownloading != downloading) {
        isDownloading = downloading;
        if (isDownloading) {
			NSString *message = [[NSString stringWithFormat:NSLocalizedString(@"Downloading file. Received %ld%%", @"Tool tip message"), (long)0] stringByAppendingEllipsis];
			[progressIndicator setToolTip:message];
			[statusLine setStringValue:@""];
			[stopOrReloadButton setImage:[NSImage imageNamed:NSImageNameStopProgressTemplate]];
			[stopOrReloadButton setToolTip:NSLocalizedString(@"Cancel download", @"Tool tip message")];
			[stopOrReloadButton setKeyEquivalent:@""];
            [progressIndicator startAnimation:self];
			[progressIndicator setToolTip:message];
			[statusLine setStringValue:message];
			downloadFileName = nil;
        } else {
			[stopOrReloadButton setImage:[NSImage imageNamed:NSImageNameRefreshTemplate]];
			[stopOrReloadButton setToolTip:NSLocalizedString(@"Reload page", @"Tool tip message")];
			[stopOrReloadButton setKeyEquivalent:@"r"];
            [progressIndicator stopAnimation:self];
			[progressIndicator setToolTip:@""];
			[statusLine setStringValue:@""];
            download = nil;
            receivedContentLength = 0;
        }
    }
}

#pragma mark Menu validation

- (BOOL)validateMenuItem:(NSMenuItem *)menuItem{
	if ([menuItem action] == @selector(importFromPasteboardAction:)) {
		[menuItem setTitle:NSLocalizedString(@"Load Clipboard", @"Menu item title")];
		return YES;
	} else if ([menuItem action] == @selector(importFromFileAction:)) {
		[menuItem setTitle:[NSLocalizedString(@"Load File", @"Menu item title") stringByAppendingEllipsis]];
		return YES;
	} else if ([menuItem action] == @selector(importFromWebAction:)) {
		[menuItem setTitle:[NSLocalizedString(@"Load Website", @"Menu item title") stringByAppendingEllipsis]];
		return YES;
	} else if ([menuItem action] == @selector(editSelectedFieldAsRawBibTeX:)) {
		NSInteger row = [itemTableView selectedRow];
		return (row != -1 && [tableCellFormatter editAsComplexString] == NO && [[fields objectAtIndex:row] isEqualToString:BDSKCrossrefString] == NO && [[fields objectAtIndex:row] isCitationField] == NO);
	} else if ([menuItem action] == @selector(generateCiteKey:)) {
		// need to set the title, as the document can change it in the main menu
		[menuItem setTitle: NSLocalizedString(@"Generate Cite Key", @"Menu item title")];
		return YES;
	}
	return YES;
}

#pragma mark WKNavigationDelegate protocol

- (void)webView:(WKWebView *)aWebView didFailProvisionalNavigation:(WKNavigation *)navigation withError:(NSError *)error {
    if ([[error domain] isEqualToString:NSURLErrorDomain] == NO || [error code] != NSURLErrorCancelled) {
        NSURL *url = [[error userInfo] objectForKey:NSURLErrorFailingURLErrorKey];
        NSString *errorHTML = [NSString stringWithFormat:@"<html><head><title>%@</title></head><body><h1>%@</h1></body></html>", NSLocalizedString(@"Error", @"Placeholder web group label"), [error localizedDescription]];
        if (url == nil)
            [webView loadHTMLString:errorHTML baseURL:nil];
        else if (@available(macOS 12.0, *))
            [webView loadSimulatedRequest:[NSURLRequest requestWithURL:url] responseHTMLString:errorHTML];
        else
            [webView loadHTMLString:errorHTML baseURL:url];
    }
}

- (void)webView:(WKWebView *)aWebView didFailNavigation:(WKNavigation *)navigation withError:(NSError *)error {
    if ([[error domain] isEqualToString:NSURLErrorDomain] == NO || [error code] != NSURLErrorCancelled) {
        NSURL *url = [[error userInfo] objectForKey:NSURLErrorFailingURLErrorKey] ?: [webView URL];
        NSString *errorHTML = [NSString stringWithFormat:@"<html><head><title>%@</title></head><body><h1>%@</h1></body></html>", NSLocalizedString(@"Error", @"Placeholder web group label"), [error localizedDescription]];
        if (url == nil)
            [webView loadHTMLString:errorHTML baseURL:nil];
        else if (@available(macOS 12.0, *))
            [webView loadSimulatedRequest:[NSURLRequest requestWithURL:url] responseHTMLString:errorHTML];
        else
            [webView loadHTMLString:errorHTML baseURL:url];
    }
}

static inline NSString *contentDispositionHeader(NSURLResponse *response) {
    if ([response isKindOfClass:[NSHTTPURLResponse class]] == NO)
        return nil;
    else if (@available(macOS 10.15, *))
        return [(NSHTTPURLResponse *)response valueForHTTPHeaderField:@"Content-Disposition"];
    else
        return [[(NSHTTPURLResponse *)response allHeaderFields] objectForKey:@"Content-Disposition"];
}

- (void)webView:(WKWebView *)aWebView decidePolicyForNavigationResponse:(WKNavigationResponse *)navigationResponse decisionHandler:(void (^)(WKNavigationResponsePolicy))decisionHandler {
    if ([navigationResponse canShowMIMEType] && [contentDispositionHeader([navigationResponse response]) hasPrefix:@"attachment"] == NO) {
        decisionHandler(WKNavigationResponsePolicyAllow);
    } else if (@available(macOS 11.3, *)) {
        decisionHandler(WKNavigationResponsePolicyDownload);
    } else {
        NSURLRequest *request = [NSURLRequest requestWithURL:[[navigationResponse response] URL]];
        BDSKDownload *aDownload = [[BDSKDownloader sharedDownloader] startFileDownloadWithRequest:request delegate:[[BDSKDownloadManager sharedManager] bdskDownloadDelegate]];
        [[BDSKDownloadManager sharedManager] addDownload:aDownload request:request forView:webView];
        decisionHandler(WKNavigationResponsePolicyCancel);
    }
}

- (void)webView:(WKWebView *)aWebView decidePolicyForNavigationAction:(WKNavigationAction *)navigationAction preferences:(WKWebpagePreferences *)preferences decisionHandler:(void (^)(WKNavigationActionPolicy, WKWebpagePreferences *))decisionHandler  API_AVAILABLE(macos(10.15)) {
    if (@available(macOS 11.3, *)) {
        if ([navigationAction shouldPerformDownload])
            decisionHandler(WKNavigationActionPolicyDownload, preferences);
        else
            decisionHandler(WKNavigationActionPolicyAllow, preferences);
    } else if ([[[navigationAction request] valueForHTTPHeaderField:@"Content-Disposition"] hasPrefix:@"attachment"]) {
        NSURLRequest *request = [navigationAction request];
        BDSKDownload *aDownload = [[BDSKDownloader sharedDownloader] startFileDownloadWithRequest:request delegate:[[BDSKDownloadManager sharedManager] bdskDownloadDelegate]];
        [[BDSKDownloadManager sharedManager] addDownload:aDownload request:request forView:webView];
        decisionHandler(WKNavigationActionPolicyCancel, preferences);
    } else {
        decisionHandler(WKNavigationActionPolicyAllow, preferences);
    }
}

- (void)webView:(WKWebView *)aWebView navigationAction:(WKNavigationAction *)navigationAction didBecomeDownload:(WKDownload *)aDownload API_AVAILABLE(macos(11.3)) {
    [aDownload setDelegate:[[BDSKDownloadManager sharedManager] wkDownloadDelegate]];
    [[BDSKDownloadManager sharedManager] addDownload:aDownload request:[aDownload originalRequest] forView:nil];
}

- (void)webView:(WKWebView *)aWebView navigationResponse:(WKNavigationResponse *)navigationResponse didBecomeDownload:(WKDownload *)aDownload API_AVAILABLE(macos(11.3)) {
    [aDownload setDelegate:[[BDSKDownloadManager sharedManager] wkDownloadDelegate]];
    [[BDSKDownloadManager sharedManager] addDownload:aDownload request:[aDownload originalRequest] forView:nil];
}

#pragma mark BDSKUIDelegate protocol

- (NSAlert *)javaScriptAlertWithMessage:(NSString *)message initiatedByFrame:(WKFrameInfo *)frame withConfirm:(BOOL)confirm {
    NSString *title = nil;
    NSURL *url = [[frame request] URL];
    NSString *scheme = [url scheme];
    NSString *host = [url host];
    if (scheme != nil && host != nil) {
        title = [NSString stringWithFormat:@"%@://%@", scheme, [host stringByRemovingPercentEncoding]];
    } else {
        title = [url absoluteString];
        NSUInteger l = [title rangeOfCharacterFromSet:[NSCharacterSet characterSetWithCharactersInString:@"/?#"]].location;
        if (l != NSNotFound)
            title = [title substringToIndex:l];
        if ([NSString isEmptyString:title])
            title = NSLocalizedString(@"JavaScript", @"Default JavaScript alert title");
        else
            title = [title stringByRemovingPercentEncoding];
    }
    NSAlert *alert = [[NSAlert alloc] init];
    [alert setMessageText:title];
    [alert setInformativeText:message];
    if (confirm) {
        [alert addButtonWithTitle:NSLocalizedString(@"OK", @"Button title")];
        [alert addButtonWithTitle:NSLocalizedString(@"Cancel", @"Button title")];
    }
    return alert;
}

- (void)webView:(WKWebView *)aWebView runJavaScriptAlertPanelWithMessage:(NSString *)message initiatedByFrame:(WKFrameInfo *)frame completionHandler:(void (^)(void))completionHandler {
    NSAlert *alert = [self javaScriptAlertWithMessage:message initiatedByFrame:frame withConfirm:NO];
    if ([self window]) {
        [alert beginSheetModalForWindow:[self window] completionHandler:^(NSModalResponse result){
            completionHandler();
        }];
    } else {
        [alert runModal];
        completionHandler();
    }
}

- (void)webView:(WKWebView *)aWebView runJavaScriptConfirmPanelWithMessage:(NSString *)message initiatedByFrame:(WKFrameInfo *)frame completionHandler:(void (^)(BOOL result))completionHandler {
    NSAlert *alert = [self javaScriptAlertWithMessage:message initiatedByFrame:frame withConfirm:YES];
    if ([self window]) {
        [alert beginSheetModalForWindow:[self window] completionHandler:^(NSModalResponse result){
            completionHandler(result == NSAlertFirstButtonReturn);
        }];
    } else {
        completionHandler([alert runModal] == NSAlertFirstButtonReturn);
    }
}

- (void)webView:(WKWebView *)aWebView runJavaScriptTextInputPanelWithPrompt:(NSString *)prompt defaultText:(NSString *)defaultText initiatedByFrame:(WKFrameInfo *)frame completionHandler:(void (^)(NSString * result))completionHandler {
    NSAlert *alert = [self javaScriptAlertWithMessage:prompt initiatedByFrame:frame withConfirm:YES];
    NSTextField *textField = [[NSTextField alloc] initWithFrame:NSMakeRect(0.0, 0.0, 300.0, 21.0)];
    [textField sizeToFit];
    [textField setFrameSize:NSMakeSize(300.0, NSHeight([textField frame]))];
    if (defaultText)
        [textField setStringValue:defaultText];
    [alert setAccessoryView:textField];
    if ([self window]) {
        [alert beginSheetModalForWindow:[self window] completionHandler:^(NSModalResponse result){
            completionHandler(result == NSAlertFirstButtonReturn ? [textField stringValue] : nil);
        }];
    } else {
        completionHandler([alert runModal] == NSAlertFirstButtonReturn ? [textField stringValue] : nil);
    }
}

- (WKWebView *)webView:(WKWebView *)aWebView createWebViewWithConfiguration:(WKWebViewConfiguration *)configuration forNavigationAction:(WKNavigationAction *)navigationAction windowFeatures:(WKWindowFeatures *)windowFeatures {
    NSURLRequest *request = [navigationAction request];
    NSURL *url = [request URL];
    
    if (customMenuAction == BDSKWebViewCustomMenuActionOpenLink) {
        [[NSWorkspace sharedWorkspace] openURLWithDefaultApp:url];
    } else if (customMenuAction == BDSKWebViewCustomMenuActionBookmarkLink) {
        [[BDSKBookmarkController sharedBookmarkController] addBookmarkWithURL:url proposedName:[url lastPathComponent] modalForWindow:[self window]];
    } else if (customMenuAction == BDSKWebViewCustomMenuActionAddLink) {
        if ([[NSUserDefaults standardUserDefaults] boolForKey:BDSKUseLocalUrlAndUrlKey])
            [[self publication] setField:[url isFileURL] ? BDSKLocalUrlString : BDSKUrlString toURLValue:url];
        else
            [[self publication] addFileForURL:url autoFile:YES runScriptHook:NO];
        [[self undoManager] setActionName:NSLocalizedString(@"Edit Publication", @"Undo action name")];
    } else if (customMenuAction == BDSKWebViewCustomMenuActionSaveLink) {
        if (isDownloading) {
            NSBeep();
            return nil;
        }
        download = [[BDSKDownloader sharedDownloader] startFileDownloadWithRequest:request delegate:self];
        [self setDownloading:YES];
        if (download == nil) {
            NSAlert *alert = [[NSAlert alloc] init];
            [alert setMessageText:NSLocalizedString(@"Invalid or Unsupported URL", @"Message in alert dialog when unable to download file for Local-Url")];
            [alert setInformativeText:NSLocalizedString(@"The URL to download is either invalid or unsupported.", @"Informative text in alert dialog")];
            [alert beginSheetModalForWindow:[self window] completionHandler:NULL];
        }
    } else if (customMenuAction == BDSKWebViewCustomMenuActionDownloadLink) {
        if (@available(macOS 11.3, *)) {
            [webView startDownloadUsingRequest:request completionHandler:^(WKDownload *aDownload){
                [aDownload setDelegate:[[BDSKDownloadManager sharedManager] wkDownloadDelegate]];
                [[BDSKDownloadManager sharedManager] addDownload:aDownload request:request forView:nil];
            }];
        } else {
            BDSKDownload *aDownload = [[BDSKDownloader sharedDownloader] startFileDownloadWithRequest:request delegate:[[BDSKDownloadManager sharedManager] bdskDownloadDelegate]];
            [[BDSKDownloadManager sharedManager] addDownload:aDownload request:request forView:webView];
        }
    } else {
        [[NSWorkspace sharedWorkspace] openURLWithDefaultApp:url];
    }
    return nil;
}

- (void)webView:(WKWebView *)aWebView willOpenMenu:(NSMenu *)menu {
    BOOL useURLFields = [[NSUserDefaults standardUserDefaults] boolForKey:BDSKUseLocalUrlAndUrlKey];
    NSString *title;
    NSMenuItem *item;
    NSInteger i = [menu numberOfItems], j = -1;
    while (i--  > 0) {
        item = [menu itemAtIndex:i];
        NSString *itemID = [item identifier];
        if ([itemID isEqualToString:@"WKMenuItemIdentifierOpenLinkInNewWindow"]) {
            NSMenuItem *openLinkItem = item;
            [menu removeItemAtIndex:i];
            
            item = [[NSMenuItem alloc] initWithTitle:NSLocalizedString(@"Download Linked File", @"Menu item title") action:@selector(performCustomMenuAction:) keyEquivalent:@""];
            [item setTarget:self];
            [item setTag:BDSKWebViewCustomMenuActionDownloadLink];
            [item setIdentifier:@"BDSKMenuItemIdentifierDownloadLink"];
            [item setRepresentedObject:openLinkItem];
            [menu insertItem:item atIndex:i];
            
            item = [[NSMenuItem alloc] initWithTitle:NSLocalizedString(@"Save Link as Local File", @"Menu item title") action:@selector(performCustomMenuAction:) keyEquivalent:@""];
            [item setTarget:self];
            [item setTag:BDSKWebViewCustomMenuActionSaveLink];
            [item setIdentifier:@"BDSKMenuItemIdentifierSaveLink"];
            [item setRepresentedObject:openLinkItem];
            [menu insertItem:item atIndex:i];
            
            if (useURLFields)
                title = NSLocalizedString(@"Copy Link to Url Field", @"Menu item title");
            else
                title = NSLocalizedString(@"Copy Link to Linked URL", @"Menu item title");
            item = [[NSMenuItem alloc] initWithTitle:title action:@selector(performCustomMenuAction:) keyEquivalent:@""];
            [item setTarget:self];
            [item setTag:BDSKWebViewCustomMenuActionAddLink];
            [item setIdentifier:@"BDSKMenuItemIdentifierAddLink"];
            [item setRepresentedObject:openLinkItem];
            [menu insertItem:item atIndex:i];
            
            item = [[NSMenuItem alloc] initWithTitle:[NSLocalizedString(@"Bookmark Link", @"Menu item title") stringByAppendingEllipsis] action:@selector(performCustomMenuAction:) keyEquivalent:@""];
            [item setTarget:self];
            [item setTag:BDSKWebViewCustomMenuActionBookmarkLink];
            [item setIdentifier:@"BDSKMenuItemIdentifierBookmarkLink"];
            [item setRepresentedObject:openLinkItem];
            [menu insertItem:item atIndex:i];
            
            item = [[NSMenuItem alloc] initWithTitle:NSLocalizedString(@"Open Link in Browser", @"Menu item title") action:@selector(performCustomMenuAction:) keyEquivalent:@""];
            [item setTarget:self];
            [item setTag:BDSKWebViewCustomMenuActionOpenLink];
            [item setIdentifier:@"BDSKMenuItemIdentifierOpenLink"];
            [item setRepresentedObject:openLinkItem];
            [menu insertItem:item atIndex:i];
            
            if (j >= 0)
                j += 4;
        } else if ([itemID isEqualToString:@"WKMenuItemIdentifierDownloadLinkedFile"]) {
            [menu removeItemAtIndex:i];
            if (j > 0)
                j--;
        } else if ([itemID isEqualToString:@"WKMenuItemIdentifierCopy"] ||
                   [itemID isEqualToString:@"WKMenuItemIdentifierCopyLink"]) {
            if (j == -1)
                j = i;
        }
    }
    
    [menu addItem:[NSMenuItem separatorItem]];
    
    if (j == -1)
        j = [menu numberOfItems];
    else
        j++;
    
    if (j < [menu numberOfItems] && [[menu itemAtIndex:j] isSeparatorItem] == NO)
        [menu insertItem:[NSMenuItem separatorItem] atIndex:j];
    
    if (useURLFields)
        title = NSLocalizedString(@"Copy Page Location to Url Field", @"Menu item title");
    else
        title = NSLocalizedString(@"Copy Page Location To Linked URL", @"Menu item title");
    item = [[NSMenuItem alloc] initWithTitle:title action:@selector(copyLocationAsRemoteUrl:) keyEquivalent:@""];
    [item setTarget:self];
    [item setIdentifier:@"BDSKMenuItemIdentifierCopyLocationToUrl"];
    [menu insertItem:item atIndex:j];
    
    item = [[NSMenuItem alloc] initWithTitle:[NSLocalizedString(@"Bookmark This Page", @"Menu item title") stringByAppendingEllipsis] action:@selector(addBookmark:) keyEquivalent:@""];
    [item setTarget:self];
    [item setIdentifier:@"BDSKMenuItemIdentifierBookmarkPage"];
    [menu insertItem:item atIndex:j];
    
    if (j > 0 && [[menu itemAtIndex:j - 1] isSeparatorItem] == NO)
        [menu insertItem:[NSMenuItem separatorItem] atIndex:j];
}

- (void)webView:(WKWebView *)aWebView mouseDidMoveOverLink:(NSString *)link {
    [statusLine setStringValue:link ?: @""];
}

- (void)webView:(WKWebView *)aWebView didChangeSelection:(NSString *)selectedText {
    if ([NSString isEmptyString:selectedText] == NO)
        webSelection = [selectedText stringByCollapsingAndTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
    if ([webView window])
        [self setTemporaryTypeSelectStatusMessage:[NSString isEmptyString:selectedText] == NO];
}

#pragma mark  BDSKDownloadDelegate methods

- (void)download:(BDSKDownload *)aDownload didReceiveExpectedContentLength:(int64_t)length {
    expectedContentLength = length;
}

- (void)download:(BDSKDownload *)aDownload didReceiveDataOfLength:(uint64_t)length {
    if (expectedContentLength > 0) {
        receivedContentLength += length;
        NSInteger percent = round(100.0 * (double)receivedContentLength / (double)expectedContentLength);
        NSString *message = [[NSString stringWithFormat:NSLocalizedString(@"Downloading file. Received %ld%%", @"Tool tip message"), (long)percent] stringByAppendingEllipsis];
        [progressIndicator setToolTip:message];
        [statusLine setStringValue:message];
    }
}

- (void)download:(BDSKDownload *)aDownload decideDestinationWithSuggestedFilename:(NSString *)destinationName completionHandler:(void (^)(NSURL *))completionHandler {
    NSString *extension = [destinationName pathExtension];
    
    NSSavePanel *sPanel = [NSSavePanel savePanel];
    if (NO == [extension isEqualToString:@""])
        [sPanel setAllowedFileTypes:@[extension]];
    [sPanel setAllowsOtherFileTypes:YES];
    [sPanel setCanSelectHiddenExtension:YES];
    [sPanel setNameFieldStringValue:destinationName];
    
    [sPanel beginSheetModalForWindow:[self window] completionHandler:^(NSModalResponse result){
        NSURL *fileURL = nil;
        if (result == NSModalResponseOK) {
            fileURL = [sPanel URL];
            if ([fileURL checkResourceIsReachableAndReturnError:NULL])
                [[NSFileManager defaultManager] removeItemAtURL:fileURL error:nil];
        }
        completionHandler(fileURL);
    }];
}

- (void)download:(BDSKDownload *)aDownload didCreateDestination:(NSURL *)destinationURL {
	downloadFileName = [[destinationURL path] copy];
}

- (void)download:(BDSKDownload *)aDownload didCompleteWithError:(NSError *)error {
    [self setDownloading:NO];
    if (error == nil) {
        [self setLocalUrlFromDownload];
    } else if ([[error domain] isEqualToString:NSURLErrorDomain] == NO || [error code] != NSURLErrorCancelled) {
        // calling -cancel may call this delegate method
        
        NSString *errorDescription = [error localizedDescription];
        if (!errorDescription) {
            errorDescription = NSLocalizedString(@"An error occured during download.", @"Informative text in alert dialog");
        }
        
        NSAlert *alert = [[NSAlert alloc] init];
        [alert setMessageText:NSLocalizedString(@"Download Failed", @"Message in alert dialog when download failed")];
        [alert setInformativeText:errorDescription];
        [alert beginSheetModalForWindow:[self window] completionHandler:NULL];
    }
}

- (NSWindow *)downloadWindowForAuthenticationSheet:(BDSKDownload *)download {
    return [self window];
}

#pragma mark Editing

- (BOOL)addCurrentSelectionToFieldAtIndex:(NSUInteger)idx{
    if ([fields count] <= idx)
        return NO;
    
    NSString *selKey = [fields objectAtIndex:idx];
    NSString *selString = nil;

    if(showingWebView){
		selString = webSelection;
        //NSLog(@"selstr %@", selString);
    }else{
        NSRange selRange = [sourceTextView selectedRange];
        NSLayoutManager *layoutManager = [sourceTextView layoutManager];
        NSDictionary *highlightAttrs = @{NSForegroundColorAttributeName:[NSColor lightGrayColor]};

        selString = [[sourceTextView string] substringWithRange:selRange];
        [layoutManager addTemporaryAttributes:highlightAttrs
                            forCharacterRange:selRange];
    }
	if ([NSString isEmptyString:selString])
		return NO;
	
    NSString *oldValue = [[self publication] valueOfField:selKey];
    
    if(([NSEvent standardModifierFlags] & NSEventModifierFlagControl) != 0 && 
       [NSString isEmptyString:oldValue] == NO && 
       [selKey isSingleValuedField] == NO){
        
        NSString *separator;
        if([selKey isPersonField])
            separator = @" and ";
        else
            separator = [[NSUserDefaults standardUserDefaults] stringForKey:BDSKDefaultGroupFieldSeparatorKey];
        selString = [NSString stringWithFormat:@"%@%@%@", oldValue, separator, selString];
    }
    
    // convert newlines to a single space, then collapse (RFE #1480354)
    if ([selKey isNoteField] == NO && [selString rangeOfCharacterFromSet:[NSCharacterSet newlineCharacterSet]].length) {
        selString = [selString stringByReplacingCharactersInSet:[NSCharacterSet newlineCharacterSet] withString:@" "];
        selString = [selString stringByCollapsingAndTrimmingCharactersInSet:[NSCharacterSet whitespaceCharacterSet]];
    }
    
    [self recordChangingField:selKey toValue:selString];
    return YES;
}

- (NSRange)control:(NSControl *)control textView:(NSTextView *)textView rangeForUserCompletion:(NSRange)charRange {
    if ([itemTableView rowForView:control] == -1) {
		return charRange;
	} else if ([tableCellFormatter editAsComplexString]) {
		return [[BDSKCompletionManager sharedManager] rangeForUserCompletion:charRange 
								  forBibTeXString:[textView string]];
	} else {
		return [[BDSKCompletionManager sharedManager] entry:[fields objectAtIndex:[itemTableView selectedRow]] 
				rangeForUserCompletion:charRange 
							  ofString:[textView string]];

	}
}

- (NSString *)control:(NSControl *)control textView:(NSTextView *)textView completion:(NSString *)word {
    if ([itemTableView rowForView:control] != -1 && [tableCellFormatter editAsComplexString])
        return [[BDSKCompletionManager sharedManager] possibleMatch:word];
    return word;
}

- (NSArray *)control:(NSControl *)control textView:(NSTextView *)textView completions:(NSArray *)words forPartialWordRange:(NSRange)charRange indexOfSelectedItem:(NSInteger *)idx{
    NSInteger row = [itemTableView rowForView:control];
    if (row == -1 || charRange.length == 0) {
		return words;
	} else if ([tableCellFormatter editAsComplexString]) {
		return [[BDSKCompletionManager sharedManager] possibleMatches:[[self macroResolver] allMacroDefinitions]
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
- (BOOL)control:(NSControl *)control textViewShouldAutoComplete:(NSTextView *)textview {
    if ([itemTableView rowForView:control] != -1)
		return [[NSUserDefaults standardUserDefaults] boolForKey:BDSKEditorFormShouldAutoCompleteKey];
	return NO;
}

- (id)windowWillReturnFieldEditor:(NSWindow *)sender toObject:(id)anObject {
	if ([anObject isKindOfClass:[NSTextField class]] == NO || [itemTableView rowForView:anObject] == -1)
		return nil;
	if (tableFieldEditor == nil) {
		tableFieldEditor = [[BDSKFieldEditor alloc] init];
	}
	return tableFieldEditor;
}

#pragma mark BDSKCitationFormatter and BDSKTextImportItemTableView delegate

- (BOOL)citationFormatter:(BDSKCitationFormatter *)formatter isValidKey:(NSString *)key {
    return [[self publications] itemForCiteKey:key] != nil;
}

- (BOOL)control:(NSControl *)control textViewShouldLinkKeys:(NSTextView *)textView {
    NSInteger row = [itemTableView rowForView:control];
    return row != -1 && [[fields objectAtIndex:row] isCitationField];
}

- (BOOL)control:(NSControl *)control textView:(NSTextView *)textView isValidKey:(NSString *)key {
    return [itemTableView rowForView:control] != -1 && [[self publications] itemForCiteKey:key] != nil;
}

- (BOOL)control:(NSControl *)control textView:(NSTextView *)aTextView clickedOnLink:(id)aLink atIndex:(NSUInteger)charIndex {
    // we don't open the linked item from the text import sheet
    return NO;
}

#pragma mark NSControl text delegate

// @@ should we do some more error chacking for valid entries and cite keys, as well as showing warnings for formatter errors?

- (BOOL)control:(NSControl *)control isValidObject:(id)obj {
    if ([control isEqual:citeKeyField]) {
        if (BDSKNoCrossrefError != [[self publication] canSetCiteKey:obj]) {
            NSBeep();
            return NO;
        }
    } else if ([NSString isEmptyString:obj] == NO) {
        NSInteger row = [itemTableView rowForView:control];
        if (row != -1 && [[fields objectAtIndex:row] isEqualToString:BDSKCrossrefString]) {
            if (BDSKNoCrossrefError != [[self publication] canSetCrossref:obj]) {
                NSBeep();
                return NO;
            }
        }
    }
    return YES;
}

- (void)controlTextDidEndEditing:(NSNotification *)notification {
    if ([itemTableView rowForView:[notification object]] != -1)
		[tableCellFormatter setEditAsComplexString:NO];
}

- (BOOL)control:(NSControl *)control textView:(NSTextView *)textView doCommandBySelector:(SEL)commandSelector {
    if ([itemTableView rowForView:control] != -1 && commandSelector == @selector(cancelOperation:))
        [tableCellFormatter setEditAsComplexString:NO];
    return NO;
}

#pragma mark Setting a field

- (void)recordChangingField:(NSString *)fieldName toValue:(NSString *)value{
    BibItem *item = [self publication];
    [item setField:fieldName toValue:value];
	[[self undoManager] setActionName:NSLocalizedString(@"Edit Publication", @"Undo action name")];
    if([item canAutogenerateCiteKey]){
        [self generateCiteKey:nil];
        if ([item hasEmptyOrDefaultCiteKey] == NO)
            [statusLine setStringValue:NSLocalizedString(@"Autogenerated Cite Key.", @"Status message")];
    }
    [itemTableView reloadData];
}

#pragma mark Cite key duplicate warning

- (void)setCiteKeyDuplicateWarning:(BOOL)set{
    [citeKeyWarningButton setToolTip:set ? NSLocalizedString(@"This cite-key is a duplicate", @"Tool tip message") : nil];
	[citeKeyWarningButton setHidden:set == NO];
	[citeKeyField setTextColor:(set ? [NSColor systemRedColor] : [NSColor controlTextColor])];
}

#pragma mark TableView Data source

- (NSInteger)numberOfRowsInTableView:(NSTableView *)tableView{
    return [fields count]; 
}

// This method is used by NSTableView to determine a valid drop target.  Based on the mouse position, the table view will suggest a proposed drop location.  This method must return a value that indicates which dragging operation the data source will perform.  The data source may "re-target" a drop if desired by calling setDropRow:dropOperation: and returning something other than NSDragOperationNone.  One may choose to re-target for various reasons (eg. for better visual feedback when inserting into a sorted position).
- (NSDragOperation)tableView:(NSTableView*)tv validateDrop:(id <NSDraggingInfo>)info proposedRow:(NSInteger)row proposedDropOperation:(NSTableViewDropOperation)op{
    NSPasteboard *pboard = [info draggingPasteboard];
    if ([pboard canReadObjectForClasses:@[[NSURL class]] options:@{}] &&
        op ==  NSTableViewDropOn) {
        [tv setDropRow:-1 dropOperation:NSTableViewDropOn];
        return NSDragOperationGeneric;
    } else if ([pboard canReadObjectForClasses:@[[NSString class]] options:@{}] &&
               op ==  NSTableViewDropOn && row >= 0) {
        return NSDragOperationGeneric;
    }
    return NSDragOperationNone;
}

// This method is called when the mouse is released over a table view that previously decided to allow a drop via the validateDrop method.  The data source should incorporate the data from the dragging pasteboard at this time.
- (BOOL)tableView:(NSTableView*)tv acceptDrop:(id <NSDraggingInfo>)info row:(NSInteger)row dropOperation:(NSTableViewDropOperation)op{
    NSPasteboard *pboard = [info draggingPasteboard];
    NSURL *url = [[pboard readObjectsForClasses:@[[NSURL class]] options:@{}] firstObject];
    if (url) {
        if ([[NSUserDefaults standardUserDefaults] boolForKey:BDSKUseLocalUrlAndUrlKey])
            [[self publication] setField:[url isFileURL] ? BDSKLocalUrlString : BDSKUrlString toURLValue:url];
        else
            [[self publication] addFileForURL:url autoFile:YES runScriptHook:NO];
        [[self undoManager] setActionName:NSLocalizedString(@"Edit Publication", @"Undo action name")];
        
        return YES;
    } else if (row != -1) {
        NSString *value = [[pboard readObjectsForClasses:@[[NSString class]] options:@{}] firstObject];
        
        if (value) {

            NSString *key = [fields objectAtIndex:row];
            NSString *oldValue = [[self publication] valueOfField:key];
            
            if(([NSEvent standardModifierFlags] & NSEventModifierFlagControl) != 0 &&
               [NSString isEmptyString:oldValue] == NO &&
               [key isSingleValuedField] == NO){
                
                NSString *separator;
                if([key isPersonField])
                    separator = @" and ";
                else
                    separator = [[NSUserDefaults standardUserDefaults] stringForKey:BDSKDefaultGroupFieldSeparatorKey];
                value = [NSString stringWithFormat:@"%@%@%@", oldValue, separator, value];
            }
            
            [self recordChangingField:key toValue:value];
            
            return YES;
        }
    }
    return NO;
}

- (BOOL)tableViewCanPasteFromPasteboard:(NSTableView *)tv {
    NSPasteboard *pboard = [NSPasteboard generalPasteboard];
    return [pboard canReadObjectForClasses:@[[NSURL class]] options:@{}] ||
           ([pboard canReadObjectForClasses:@[[NSString class]] options:@{}] && [tv selectedRow] != -1);
}

- (void)tableView:(NSTableView *)tv pasteFromPasteboard:(NSPasteboard *)pboard{
    NSURL *url = [[pboard readObjectsForClasses:@[[NSURL class]] options:@{}] firstObject];
    if (url) {
        if ([[NSUserDefaults standardUserDefaults] boolForKey:BDSKUseLocalUrlAndUrlKey])
            [[self publication] setField:[url isFileURL] ? BDSKLocalUrlString : BDSKUrlString toURLValue:url];
        else
            [[self publication] addFileForURL:url autoFile:YES runScriptHook:NO];
        [[self undoManager] setActionName:NSLocalizedString(@"Edit Publication", @"Undo action name")];
    } else {
        NSInteger idx = [tv selectedRow];
        if (idx != -1) {
            NSString *string = [[pboard readObjectsForClasses:@[[NSString class]] options:@{}] firstObject];
            if (string) {
            
                NSString *selKey = [fields objectAtIndex:idx];
                NSString *oldValue = [[self publication] valueOfField:selKey];
                
                if(([NSEvent standardModifierFlags] & NSEventModifierFlagControl) != 0 &&
                   [NSString isEmptyString:oldValue] == NO &&
                   [selKey isSingleValuedField] == NO){
                    
                    NSString *separator;
                    if([selKey isPersonField])
                        separator = @" and ";
                    else
                        separator = [[NSUserDefaults standardUserDefaults] stringForKey:BDSKDefaultGroupFieldSeparatorKey];
                    string = [NSString stringWithFormat:@"%@%@%@", oldValue, separator, string];
                }
                
                [self recordChangingField:selKey toValue:string];
            }
        }
    }
}

- (void)tableView:(NSTableView *)tv deleteRowsWithIndexes:(NSIndexSet *)rowIndexes {
    if([rowIndexes count]){
        NSString *field = [fields objectAtIndex:[rowIndexes firstIndex]];
        if ([NSString isEmptyAsComplexString:[[self publication] valueOfField:field]] == NO)
            [self recordChangingField:field toValue:@""];
    }
}

#pragma mark TableView delegate methods

- (NSView *)tableView:(NSTableView *)tableView viewForTableColumn:(NSTableColumn *)tableColumn row:(NSInteger)row {
    NSString *identifier = [tableColumn identifier];
    NSTableCellView *view = [tableView makeViewWithIdentifier:identifier owner:self];
    NSString *key = [fields objectAtIndex:row];
    NSString *value = nil;
    if ([identifier isEqualToString:FIELDNAME_COLUMN]) {
        value = [key localizedFieldName];
    } else if ([identifier isEqualToString:KEY_COLUMN]){
        if (row < 10)
            value = [NSString stringWithFormat:@"%@%ld", [NSString commandKeyIndicatorString], (long)((row + 1) % 10)];
        else if (row < 20)
            value = [NSString stringWithFormat:@"%@%@%ld", [NSString alternateKeyIndicatorString], [NSString commandKeyIndicatorString], (long)((row + 1) % 10)];
        else
            value = @"";
    } else {
        NSFormatter *formatter = nil;
        if ([key isEqualToString:BDSKCrossrefString])
            formatter = crossrefFormatter;
        else if ([key isCitationField])
            formatter = citationFormatter;
        else
            formatter = tableCellFormatter;
        [[view textField] setFormatter:formatter];
        value = [[self publication] valueOfField:key];
    }
    [[view textField] setObjectValue:value];
    return view;
}

#pragma mark || Methods to support the type-select selector.

- (void)tableView:(NSTableView *)tv typeSelectHelper:(BDSKTypeSelectHelper *)typeSelectHelper updateSearchString:(NSString *)searchString{
    if (searchString)
        [statusLine setStringValue:[NSString stringWithFormat:@"%@ \"%@\"", NSLocalizedString(@"Finding field:", @"Status message"), [searchString fieldName]]];
    else if ([(BDSKTextImportItemTableView *)tv isInTemporaryTypeSelectMode])
        [statusLine setStringValue:NSLocalizedString(@"Press Enter to set or Tab to cancel.", @"Status message")];
    else
        [statusLine setStringValue:@""];
}

- (void)tableView:(NSTableView *)tv typeSelectHelper:(BDSKTypeSelectHelper *)typeSelectHelper didFailToFindMatchForSearchString:(NSString *)searchString{
    [statusLine setStringValue:[NSString stringWithFormat:@"%@ \"%@\"", NSLocalizedString(@"No field:", @"Status message"), [searchString fieldName]]];
}

- (NSArray *)tableView:(NSTableView *)tv typeSelectHelperSelectionStrings:(BDSKTypeSelectHelper *)typeSelectHelper{
    return fields;
}

- (void)tableViewDidChangeTemporaryTypeSelectMode:(NSTableView *)tv {
    if ([(BDSKTextImportItemTableView *)tv isInTemporaryTypeSelectMode])
        [statusLine setStringValue:NSLocalizedString(@"Start typing to select a field. Press Enter to set or Tab to cancel.", @"Status message")];
    else
        [statusLine setStringValue:@""];
}

- (BOOL)tableView:(NSTableView *)tView performActionForRow:(NSInteger)row {
    if (row != -1)
        return [self addCurrentSelectionToFieldAtIndex:row];
    return NO;
}

#pragma mark Splitview delegate methods

- (CGFloat)splitView:(NSSplitView *)sender constrainMinCoordinate:(CGFloat)proposedMin ofSubviewAt:(NSInteger)offset{
	return proposedMin + 120.0; // from IB
}

- (CGFloat)splitView:(NSSplitView *)sender constrainMaxCoordinate:(CGFloat)proposedMax ofSubviewAt:(NSInteger)offset{
	return proposedMax - 200.0;
}

#pragma mark Auto-Discovery methods

- (void)autoDiscoverFromStringWithPublication:(BibItem *)pub {
    BibItem *item = [self publication];
    [item setPubFields:[pub pubFields]];
    if ([[item pubType] isEqualToString:[pub pubType]] == NO)
        [item setPubType:[pub pubType]];
    else
        [self updateTypeAndFields];
}

- (void)autoDiscoverDataFromString:(NSString *)string{
    BDSKStringType type = [string contentStringType];
    
    if(type == BDSKStringTypeUnknown)
        return;
		
    NSError *error = nil;
    NSArray *pubs = [BDSKStringParser itemsFromString:string ofType:type owner:owner error:&error];
    
    // ignore warnings for parsing with temporary citekeys or when frontmatter was ignored, as we're not interested in the cite keys or frontmatter
    if ([error isLocalErrorWithCode:kBDSKHadMissingCiteKeys] || [error isLocalErrorWithCode:kBDSKParserIgnoredFrontMatter])
        error = nil;
    
    if(error || [pubs count] == 0)
        return;
    
    if([[self publication] hasBeenEdited]){
        NSAlert *alert = [[NSAlert alloc] init];
        [alert setMessageText:NSLocalizedString(@"Autofill bibliography information", @"Message in alert dialog when trying to auto-fill information in text import")];
        [alert setInformativeText:NSLocalizedString(@"Do you want me to autofill information from the text? This may overwrite fields that are already set.", @"Informative text in alert dialog")];
        [alert addButtonWithTitle:NSLocalizedString(@"Yes", @"Button title")];
        [alert addButtonWithTitle:NSLocalizedString(@"No", @"Button title")];
        [alert beginSheetModalForWindow:[self window] completionHandler:^(NSModalResponse returnCode){
            if (returnCode == NSAlertFirstButtonReturn)
                [self autoDiscoverFromStringWithPublication:[pubs firstObject]];
        }];
    }else{
        [self autoDiscoverFromStringWithPublication:[pubs firstObject]];
    }
}

#pragma mark KVO Observing

- (void)observeValueForKeyPath:(NSString *)keyPath ofObject:(id)object change:(NSDictionary<NSKeyValueChangeKey,id> *)change context:(void *)context {
    if (context == &BDSKTextImportWebViewObservationContext) {
        [self setLoading:[webView isLoading]];
    } else {
        [super observeValueForKeyPath:keyPath ofObject:object change:change context:context];
    }
}

#pragma mark Touch Bar

- (NSTouchBar *)makeTouchBar {
    NSTouchBar *touchBar = [[NSTouchBar alloc] init];
    [touchBar setDelegate:self];
    [touchBar setDefaultItemIdentifiers:@[BDSKTouchBarItemIdentifierClear, BDSKTouchBarItemIdentifierClose, BDSKTouchBarItemIdentifierAddAndClose, BDSKTouchBarItemIdentifierAdd]];
    return touchBar;
}

- (NSTouchBarItem *)touchBar:(NSTouchBar *)aTouchBar makeItemForIdentifier:(NSString *)identifier {
    NSCustomTouchBarItem *item = nil;
    if ([identifier isEqualToString:BDSKTouchBarItemIdentifierAdd]) {
        NSButton *button = [NSButton buttonWithTitle:[addButton title] target:[addButton target] action:[addButton action]];
        item = [[NSCustomTouchBarItem alloc] initWithIdentifier:identifier];
        [(NSCustomTouchBarItem *)item setView:button];
    } else if ([identifier isEqualToString:BDSKTouchBarItemIdentifierAdd]) {
        NSButton *button = [NSButton buttonWithTitle:[addAndCloseButton title] target:[addAndCloseButton target] action:[addAndCloseButton action]];
        item = [[NSCustomTouchBarItem alloc] initWithIdentifier:identifier];
        [(NSCustomTouchBarItem *)item setView:button];
    } else if ([identifier isEqualToString:BDSKTouchBarItemIdentifierClose]) {
        NSButton *button = [NSButton buttonWithTitle:[closeButton title] target:[closeButton target] action:[closeButton action]];
        item = [[NSCustomTouchBarItem alloc] initWithIdentifier:identifier];
        [(NSCustomTouchBarItem *)item setView:button];
    } else if ([identifier isEqualToString:BDSKTouchBarItemIdentifierClear]) {
        NSButton *button = [NSButton buttonWithTitle:[clearButton title] target:[clearButton target] action:[clearButton action]];
        item = [[NSCustomTouchBarItem alloc] initWithIdentifier:identifier];
        [(NSCustomTouchBarItem *)item setView:button];
    }
    return item;
}

@end
