//
//  BDSKPreferenceController.m
//  Bibdesk
//
//  Created by Adam Maxwell on 05/04/06.
/*
 This software is Copyright (c) 2006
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

#import "BDSKPreferenceController.h"
#import "BDSKPreferenceRecord.h"
#import "BDSKPreferencePane.h"
#import "BDSKColoredView.h"
#import "NSAnimationContext_BDSKExtensions.h"
#import "NSColor_BDSKExtensions.h"
#import <Quartz/Quartz.h>
#import "NSFont_BDSKExtensions.h"

#define BDSKPreferencesWindowFrameAutosaveName @"BDSKPreferencesWindow"

#define DEFAULTS_TABLE              @"Preferences"
#define IDENTIFIER_KEY              @"identifier"
#define TITLE_KEY                   @"title"
#define INITIAL_VALUES_KEY          @"initialValues"
#define PANES_KEY                   @"panes"

#define BDSKPreferencesToolbarIdentifier                 @"BDSKPreferencesToolbarIdentifier"
#define BDSKPreferencesToolbarShowAllItemIdentifier      @"BDSKPreferencesToolbarShowAllItemIdentifier"
#define BDSKPreferencesToolbarNextPreviousItemIdentifier @"BDSKPreferencesToolbarPreviousItemIdentifier"
#define BDSKPreferencesToolbarSearchItemIdentifier       @"BDSKPreferencesToolbarSearchItemIdentifier"
#define BDSKPreferencesToolbarTitleItemIdentifier        @"BDSKPreferencesToolbarTitleItemIdentifier"

#define BDSKTouchBarItemIdentifierShowAll      @"edu.ucsd.mmccrack.bibdesk.touchbar-item.showAll"
#define BDSKTouchBarItemIdentifierPreviousNext @"edu.ucsd.mmccrack.bibdesk.touchbar-item.previous-next"
#define BDSKTouchBarItemIdentifierReset        @"edu.ucsd.mmccrack.bibdesk.touchbar-item.reset"
#define BDSKTouchBarItemIdentifierResetAll     @"edu.ucsd.mmccrack.bibdesk.touchbar-item.resetAll"

#define MINIMUM_ICON_WIDTH 0.0
#define MINIMUM_ICON_HEIGHT 0.0
#define MAXIMUM_ICON_WIDTH 100.0
#define MAXIMUM_ICON_HEIGHT 200.0
#define TOP_MARGIN 2.0
#define BOTTOM_MARGIN 0.0
#define TOP_CAPTION_MARGIN 4.0
#define SIDE_CAPTION_MARGIN 12.0
#define SIDE_ICON_MARGIN 16.0
#define COLLAPSE_SIDE_ICON_MARGIN YES
#define ICON_SPACING 2.0
#define COLLAPSE_ICON_SPACING YES
#define TOP_ICON_MARGIN 8.0
#define BOTTOM_ICON_MARGIN 12.0
#define DIVIDER_HEIGHT 1.0
#define MASK_ALPHA 0.3
#define MAXIMUM_BLUR 10

@interface BDSKPreferenceFieldEditor : NSTextView
@end

@interface BDSKPreferenceController ()

@property (nonatomic, readonly) BDSKPreferencePane *selectedPane;
@property (nonatomic, copy) NSString *selectedPaneIdentifier;
@property (nonatomic, readonly) NSView *iconView;

+ (void)makeImages;

- (BDSKPreferencePane *)paneForIdentifier:(NSString *)identifier;
- (void)setupToolbar;
- (void)loadPreferences;
- (void)loadPanes;
- (void)showSpotlightsForIdentifiers:(NSArray *)identifiers;
- (void)changeContentView:(NSView *)view from:(NSView *)oldView display:(BOOL)display;

@end


@implementation BDSKPreferenceController

@synthesize controlView, revertButton, revertAllButton, helpButton, iconsButton, goLeftRightButton, searchField, titleField, categories, selectedPaneIdentifier, updaterController;
@dynamic allPaneIdentifiers, selectedPane, iconView;

+ (void)initialize {
    BDSKINITIALIZE;
    [self makeImages];
}

// we want to be able to get the shared instance in MainMenu.nib, which passes through alloc/init, so we need to be a bit more careful

static BDSKPreferenceController *sharedController = nil;

+ (BDSKPreferenceController *)sharedPreferenceController {
    if (nil == sharedController)
        (void)[[self alloc] init];
    return sharedController;
}

+ (id)allocWithZone:(NSZone *)zone {
    return sharedController ?: [super allocWithZone:zone];
}

- (instancetype)init {
    if (sharedController == nil) {
        self = [super initWithWindow:nil];
        if (self) {
            categories = [[NSMutableArray alloc] init];
            categoryDicts = [[NSMutableDictionary alloc] init];
            records = [[NSMutableDictionary alloc] init];
            panes = [[NSMutableDictionary alloc] init];
            identifierSearchTerms = [[NSMutableDictionary alloc] init];
            iconButtons = [[NSMutableDictionary alloc] init];
            selectedPaneIdentifier = @"";
            helpBookName = [[NSBundle mainBundle] objectForInfoDictionaryKey:@"CFBundleHelpBookName"];
            [self loadPreferences];
        }
        sharedController = self;
    } else if (self != sharedController) {
        BDSKASSERT_NOT_REACHED("shouldn't be able to create multiple instances");
        self = sharedController;
    }
    return self;
}

- (instancetype)initWithWindow:(NSWindow *)window {
    return [self init];
}

- (instancetype)initWithCoder:(NSCoder *)coder {
    return [self init];
}

- (void)encodeWithCoder:(NSCoder *)coder {}

- (NSString *)windowNibName {
    return @"BDSKPreferences";
}

- (NSString *)defaultWindowTitle {
    return [NSString stringWithFormat:NSLocalizedString(@"%@ Preferences", @""), [[NSBundle mainBundle] objectForInfoDictionaryKey:@"CFBundleName"]];
}

// windowDidLoad comes after the window is already moved onscreen, I think that's wrong
- (void)windowDidLoad {
    NSWindow *window = [self window];
    
    [window setTitle:[self defaultWindowTitle]];
    
    [self loadPanes];
    
    [self setupToolbar];
    [window setShowsToolbarButton:NO];
    
    [window setTitleVisibility:NSWindowTitleHidden];
    // we need to do this because we want to restore the top position, otherwise the bottom position will be restored
    [self setWindowFrameAutosaveName:BDSKPreferencesWindowFrameAutosaveName];
    [window setFrameUsingName:BDSKPreferencesWindowFrameAutosaveName force:YES];
    
    [[window contentView] setWantsLayer:YES];
    
    CGFloat width = [iconView fittingSize].width;
    for (BDSKPreferencePane *pane in [panes objectEnumerator])
        width = fmax(width, [[pane view] fittingSize].width);
    NSRect frame = [window frame];
    frame.size.width = width;
    [window setFrame:frame display:NO];
    
    [self changeContentView:[self iconView] from:nil display:NO];
    
    [self setSelectedPaneIdentifier:@""];
    
    [helpButton setHidden:YES];
    [revertButton setEnabled:NO];
}

- (BOOL)windowShouldClose:(id)window {
    if ([window attachedSheet])
        return NO;
    BDSKPreferencePane *pane = [self selectedPane];
    if (pane == nil)
        return YES;
    __block BOOL shouldClose = NO;
    [pane shouldHideWithReply:^(BOOL shouldHide){
        shouldClose = shouldHide;
    }];
    return shouldClose;
}

- (void)windowWillClose:(NSNotification *)notification {
    [[self selectedPane] willHide];
}

- (id)windowWillReturnFieldEditor:(NSWindow *)sender toObject:(id)anObject {
    if (fieldEditor == nil) {
        fieldEditor = [[BDSKPreferenceFieldEditor alloc] init];
        [fieldEditor setFieldEditor:YES];
    }
    return fieldEditor;
}

- (void)showWindow:(id)sender {
    BOOL wasVisible = [[self window] isVisible];
    if (wasVisible == NO)
        [[self selectedPane] willShow];
    [super showWindow:sender];
    if (wasVisible == NO)
        [[self selectedPane] didShow];
}

- (NSString *)localizedString:(NSString *)string {
    return string ? [[NSBundle mainBundle] localizedStringForKey:string value:nil table:DEFAULTS_TABLE] : nil;
}

#pragma mark Actions

- (IBAction)revertPaneDefaults:(id)sender {
    NSString *label = [self localizedString:[[self selectedPane] label]];
    NSAlert *alert = [[NSAlert alloc] init];
    [alert setMessageText:[NSString stringWithFormat:NSLocalizedString(@"Reset %@ preferences to their original values?", @"Message in alert dialog when pressing Reset All button"), label]];
    [alert setInformativeText:NSLocalizedString(@"Choosing Reset will restore all settings in this pane to the state they were in when the application was first installed.", @"Informative text in alert dialog when pressing Reset All button")];
    [alert addButtonWithTitle:NSLocalizedString(@"Reset", @"Button title")];
    [alert addButtonWithTitle:NSLocalizedString(@"Cancel", @"Button title")];
    [alert beginSheetModalForWindow:[self window] completionHandler:^(NSModalResponse returnCode){
        if (returnCode == NSAlertFirstButtonReturn) {
            NSDictionary *initialValues = [[self selectedPane] initialValues];
            if ([initialValues count])
                [[[NSUserDefaultsController sharedUserDefaultsController] values] setValuesForKeysWithDictionary:initialValues];
            [[self selectedPane] defaultsDidRevert];
        }
    }];
}

- (IBAction)revertAllDefaults:(id)sender {
    NSAlert *alert = [[NSAlert alloc] init];
    [alert setMessageText:NSLocalizedString(@"Reset all preferences to their original values?", @"Message in alert dialog when pressing Reset All button")];
    [alert setInformativeText:NSLocalizedString(@"Choosing Reset will restore all settings to the state they were in when the application was first installed.", @"Informative text in alert dialog when pressing Reset All button")];
    [alert addButtonWithTitle:NSLocalizedString(@"Reset", @"Button title")];
    [alert addButtonWithTitle:NSLocalizedString(@"Cancel", @"Button title")];
    [alert beginSheetModalForWindow:[self window] completionHandler:^(NSModalResponse returnCode){
        if (returnCode == NSAlertFirstButtonReturn) {
            [[NSUserDefaultsController sharedUserDefaultsController] revertToInitialValues:nil];
            [[panes allValues] makeObjectsPerformSelector:@selector(defaultsDidRevert)];
        }
    }];
}

- (IBAction)showHelp:(id)sender {
    NSString *helpAnchor;
    NSURL *helpURL;
    if (helpBookName && (helpAnchor = [[self selectedPane] helpAnchor]))
        [[NSHelpManager sharedHelpManager] openHelpAnchor:helpAnchor inBook:helpBookName];
    else if ((helpURL = [[self selectedPane] helpURL]))
        [[NSWorkspace sharedWorkspace] openURL:helpURL];
    else
        [NSApp showHelp:sender];
}

- (IBAction)showAll:(id)sender {
    [self selectPaneWithIdentifier:@""];
}

- (void)iconViewShowPane:(id)sender {
    [self selectPaneWithIdentifier:[sender identifier]];
}

- (IBAction)showNextPreviousPane:(id)sender {
    BDSKPreferencePane *pane = [self selectedPane];
    NSString *identifier = [pane identifier];
    NSArray *allPanes = [self allPaneIdentifiers];
    NSUInteger idx = identifier ? [allPanes indexOfObject:identifier] : NSNotFound;
    if ([sender selectedSegment] == 1) {
        if (idx == NSNotFound || idx + 1 >= [allPanes count])
            idx = 0;
        else
            idx++;
    } else {
        if (idx == NSNotFound || idx == 0)
            idx = [allPanes count] - 1;
        else
            idx--;
    }
    [self selectPaneWithIdentifier:[allPanes objectAtIndex:idx]];
}

- (IBAction)search:(id)sender {
    NSString *searchTerm = [searchField stringValue];
    if ([searchTerm length] > 0) {
        NSMutableArray *identifiers = [NSMutableArray array];
        [identifierSearchTerms enumerateKeysAndObjectsUsingBlock:^(NSString *identifier, NSString *string, BOOL *stop){
            if ([string rangeOfString:searchTerm options:NSCaseInsensitiveSearch | NSDiacriticInsensitiveSearch].location != NSNotFound)
                [identifiers addObject:identifier];
        }];
        [self showSpotlightsForIdentifiers:identifiers];
        if ([[self selectedPaneIdentifier] isEqualToString:@""] == NO)
            [self selectPaneWithIdentifier:@""];
    } else {
        [self showSpotlightsForIdentifiers:nil];
    }
}

- (IBAction)changeFont:(id)sender {
    if ([[self selectedPane] respondsToSelector:@selector(changeFont:)])
        [[self selectedPane] changeFont:sender];
}

#pragma mark Categories and Panes

- (NSArray *)paneIdentifiersForCategory:(NSString *)category {
    return [[categoryDicts objectForKey:category] valueForKey:PANES_KEY];
}

- (NSArray *)allPaneIdentifiers {
    NSMutableArray *result = [NSMutableArray array];
    for (NSString *cat in categories)
        [result addObjectsFromArray:[self paneIdentifiersForCategory:cat]];
    return result;
}

- (BDSKPreferencePane *)paneForIdentifier:(NSString *)identifier {
    return [panes objectForKey:identifier];
}

- (BDSKPreferencePane *)selectedPane {
    NSString *paneID = [self selectedPaneIdentifier];
    return [paneID length] ? [self paneForIdentifier:paneID] : nil;
}

- (void)selectPaneWithIdentifier:(NSString *)identifier {
    if ([identifier isEqualToString:[self selectedPaneIdentifier]] == NO) {
        BDSKPreferencePane *pane = [self paneForIdentifier:identifier];
        BDSKPreferencePane *oldPane = [self selectedPane];
        NSView *view = pane ? [pane view] : [self iconView];
        NSView *oldView = oldPane ? [oldPane view] : [self iconView];
        NSWindow *window = [self window];
        if ((pane || [identifier isEqualToString:@""]) && view && [window attachedSheet] == nil) {
            void (^reply)(BOOL) = ^(BOOL shouldHide){
                if (shouldHide) {
                    [oldPane willHide];
                    [pane willShow];
                    [window setTitle:[self localizedString:[pane title]] ?: [self defaultWindowTitle]];
                    [titleField setStringValue:[window title]];
                    if (@available(macOS 11.0, *)) {} else {
                        NSToolbarItem *titleItem = [toolbarItems objectForKey:BDSKPreferencesToolbarTitleItemIdentifier];
                        [titleField sizeToFit];
                        [titleItem setMinSize:[titleField frame].size];
                        [titleItem setMaxSize:[titleField frame].size];
                    }
                    [self changeContentView:view from:oldView display:[window isVisible]];
                    [oldPane didHide];
                    [pane didShow];
                    [self setSelectedPaneIdentifier:identifier];
                    [helpButton setHidden:(helpBookName == nil || [pane helpAnchor] == nil) && [pane helpURL] == nil];
                    [revertButton setEnabled:[[pane initialValues] count] > 0];
                    [tbRevertButton setEnabled:[[pane initialValues] count] > 0];
                }
            };
            if (oldPane)
                [oldPane shouldHideWithReply:reply];
            else
                reply(YES);
        }
    }
}

#pragma mark NSToolbar delegate

- (void)setupToolbar {
    NSToolbar *toolbar = [[NSToolbar alloc] initWithIdentifier:BDSKPreferencesToolbarIdentifier];
    [toolbar setDelegate:self];
    [[self window] setToolbar:toolbar];
    [toolbar setVisible:YES];
    [toolbar setDisplayMode:NSToolbarDisplayModeIconOnly];
    [toolbar setSelectedItemIdentifier:BDSKPreferencesToolbarShowAllItemIdentifier];
}

- (NSToolbarItem *)toolbar:(NSToolbar *)toolbar itemForItemIdentifier:(NSString *)itemIdentifier willBeInsertedIntoToolbar:(BOOL)flag {
    NSToolbarItem *item = [toolbarItems objectForKey:itemIdentifier];
    if (item == nil) {
        if (toolbarItems == nil)
            toolbarItems = [[NSMutableDictionary alloc] init];
        if ([itemIdentifier isEqualToString:BDSKPreferencesToolbarShowAllItemIdentifier]) {
            if ((item = [[NSToolbarItem alloc] initWithItemIdentifier:itemIdentifier])) {
                [item setView:iconsButton];
                //[item setLabel:NSLocalizedString(@"Show All", @"Toolbar item label")];
            }
        } else if ([itemIdentifier isEqualToString:BDSKPreferencesToolbarNextPreviousItemIdentifier]) {
            if ((item = [[NSToolbarItem alloc] initWithItemIdentifier:itemIdentifier])) {
                [goLeftRightButton setSegmentStyle:NSSegmentStyleSeparated];
                [item setView:goLeftRightButton];
                //[item setLabel:NSLocalizedString(@"Previous", @"Toolbar item label")];
            }
        } else if ([itemIdentifier isEqualToString:BDSKPreferencesToolbarSearchItemIdentifier]) {
            if ((item = [[NSToolbarItem alloc] initWithItemIdentifier:itemIdentifier])) {
                if (@available(macOS 11.0, *)) {
                    [searchField setTranslatesAutoresizingMaskIntoConstraints:NO];
                    [NSLayoutConstraint activateConstraints:@[[[searchField widthAnchor] constraintGreaterThanOrEqualToConstant:NSWidth([searchField frame])], [[searchField widthAnchor] constraintLessThanOrEqualToConstant:200.0]]];
                } else {
                    [item setMinSize:[searchField frame].size];
                    [item setMaxSize:NSMakeSize(200.0, NSHeight([searchField frame]))];
                }
                [item setView:searchField];
                //[item setLabel:NSLocalizedString(@"Search", @"Toolbar item label")];
            }
        } else if ([itemIdentifier isEqualToString:BDSKPreferencesToolbarTitleItemIdentifier]) {
            if ((item = [[NSToolbarItem alloc] initWithItemIdentifier:itemIdentifier])) {
                [titleField setStringValue:[[self window] title]];
                if (@available(macOS 11.0, *))
                    [titleField setTranslatesAutoresizingMaskIntoConstraints:NO];
                else
                    [titleField sizeToFit];
                [item setView:titleField];
            }
        }
        if (item) {
            [toolbarItems setObject:item forKey:itemIdentifier];
        }
    }
    if (flag == NO)
        item = [item copy];
	return item;
}

- (NSArray *)toolbarDefaultItemIdentifiers:(NSToolbar *)toolbar {
    NSArray *identifiers = @[
        BDSKPreferencesToolbarShowAllItemIdentifier,
        BDSKPreferencesToolbarNextPreviousItemIdentifier,
        NSToolbarFlexibleSpaceItemIdentifier,
        BDSKPreferencesToolbarTitleItemIdentifier,
        NSToolbarFlexibleSpaceItemIdentifier,
        BDSKPreferencesToolbarSearchItemIdentifier];
	return identifiers;
}

- (NSArray *)toolbarAllowedItemIdentifiers:(NSToolbar *)toolbar {
	NSArray *identifiers = @[
        BDSKPreferencesToolbarShowAllItemIdentifier, 
        BDSKPreferencesToolbarNextPreviousItemIdentifier,
        NSToolbarFlexibleSpaceItemIdentifier,
        BDSKPreferencesToolbarTitleItemIdentifier,
        BDSKPreferencesToolbarSearchItemIdentifier];
	return identifiers;
}

#pragma mark Touch Bar

- (NSTouchBar *)makeTouchBar {
    NSTouchBar *touchBar = [[NSTouchBar alloc] init];
    [touchBar setDelegate:self];
    [touchBar setDefaultItemIdentifiers:@[BDSKTouchBarItemIdentifierPreviousNext, BDSKTouchBarItemIdentifierShowAll, NSTouchBarItemIdentifierFixedSpaceSmall, BDSKTouchBarItemIdentifierReset, BDSKTouchBarItemIdentifierResetAll]];
    return touchBar;
}

- (NSTouchBarItem *)touchBar:(NSTouchBar *)aTouchBar makeItemForIdentifier:(NSString *)identifier {
    NSTouchBarItem *item = nil;
    if ([identifier isEqualToString:BDSKTouchBarItemIdentifierPreviousNext]) {
        NSArray *images = @[[NSImage imageNamed:NSImageNameTouchBarGoBackTemplate], [NSImage imageNamed:NSImageNameTouchBarGoForwardTemplate]];
        NSSegmentedControl *button = [NSSegmentedControl segmentedControlWithImages:images trackingMode:NSSegmentSwitchTrackingMomentary target:self action:@selector(showNextPreviousPane:)];
        [button setSegmentStyle:NSSegmentStyleSeparated];
        item = [[NSCustomTouchBarItem alloc] initWithIdentifier:identifier];
        [(NSCustomTouchBarItem *)item setView:button];
    } else if ([identifier isEqualToString:BDSKTouchBarItemIdentifierShowAll]) {
        NSButton *button = [NSButton buttonWithImage:[NSImage imageNamed:NSImageNameTouchBarIconViewTemplate] target:self action:@selector(showAll:)];
        item = [[NSCustomTouchBarItem alloc] initWithIdentifier:identifier];
        [(NSCustomTouchBarItem *)item setView:button];
    } else if ([identifier isEqualToString:BDSKTouchBarItemIdentifierReset]) {
        if (tbRevertButton == nil) {
            tbRevertButton = [NSButton buttonWithTitle:NSLocalizedString(@"Reset", @"Button title") target:self action:@selector(revertPaneDefaults:)];
            [tbRevertButton setEnabled:[[[self selectedPane] initialValues] count] > 0];
        }
        item = [[NSCustomTouchBarItem alloc] initWithIdentifier:identifier];
        [(NSCustomTouchBarItem *)item setView:tbRevertButton];
    } else if ([identifier isEqualToString:BDSKTouchBarItemIdentifierResetAll]) {
        if (tbRevertAllButton == nil) {
            tbRevertAllButton = [NSButton buttonWithTitle:NSLocalizedString(@"Reset All", @"Button title") target:self action:@selector(revertAllDefaults:)];
        }
        item = [[NSCustomTouchBarItem alloc] initWithIdentifier:identifier];
        [(NSCustomTouchBarItem *)item setView:tbRevertAllButton];
    }
    return item;
}

#pragma mark Private

// we redraw the images for Files and Templates using the doc icon for the user system
+ (void)makeImages {
    static NSImage *filesPreferencesImage = nil;
    static NSImage *templatePreferencesImage = nil;
    
    NSRect rect = NSMakeRect(0.0, 0.0, 32.0, 32.0);
    NSRect badgeRect = NSMakeRect(8.0, 8.0, 16.0, 16.0);
    NSRect fileRect = NSMakeRect(16.0, 16.0, 16.0, 16.0);
    NSRect textRect = NSMakeRect(0.0, 16.0, 16.0, 16.0);
    NSImage *docImage = [[NSWorkspace sharedWorkspace] iconForFileType:NSFileTypeForHFSTypeCode(kGenericDocumentIcon)];
    NSImage *badgeImage = [NSImage imageNamed:@"docBadge"];
    NSImage *textImage = [[NSWorkspace sharedWorkspace] iconForFileType:NSFileTypeForHFSTypeCode(kClippingTextTypeIcon)];
    
    if (@available(macOS 11.0, *))
        badgeRect.origin.y -= 1.0;
    
    filesPreferencesImage = [[NSImage alloc] initWithSize:rect.size];
    [filesPreferencesImage  lockFocus];
    [docImage drawInRect:rect];
    [badgeImage drawInRect:badgeRect fromRect:NSZeroRect operation:NSCompositingOperationMultiply fraction:1.0];
    [filesPreferencesImage unlockFocus];
    [filesPreferencesImage setName:@"FilesPreferences"];

    badgeImage = [NSImage imageNamed:@"stampBadge"];
    templatePreferencesImage = [[NSImage alloc] initWithSize:rect.size];
    [templatePreferencesImage  lockFocus];
    [docImage drawInRect:rect];
    [badgeImage drawInRect:badgeRect fromRect:NSZeroRect operation:NSCompositingOperationMultiply fraction:1.0];
    [templatePreferencesImage unlockFocus];
    [templatePreferencesImage setName:@"TemplatePreferences"];
    
    NSImage *fieldPreferencesImage = [NSImage imageNamed:@"DefaultFieldsPreferences"];
    [fieldPreferencesImage lockFocus];
    [docImage drawInRect:fileRect fromRect:rect operation:NSCompositingOperationCopy fraction:1.0];
    [textImage drawInRect:textRect fromRect:rect operation:NSCompositingOperationCopy fraction:1.0];
    [fieldPreferencesImage unlockFocus];
}

- (void)loadPreferences {
    NSURL *plistURL = [[NSBundle mainBundle] URLForResource:DEFAULTS_TABLE withExtension:@"plist"];
    NSArray *categoryArray = [NSArray arrayWithContentsOfURL:plistURL error:NULL];
    NSMutableDictionary *initialValues = [NSMutableDictionary dictionary];
	
    NSAssert(categoryArray != nil, @"Could not find preferences in main bundle");
    
    for (NSDictionary *dict in categoryArray) {
        NSMutableArray *paneArray = [[NSMutableArray alloc] init];
        
        for (NSDictionary *paneDict in [dict valueForKey:PANES_KEY]) {
            BDSKPreferenceRecord *record = [[BDSKPreferenceRecord alloc] initWithDictionary:paneDict];
            NSString *identifier = [record identifier];
            // should we register defaults for panes that are not loaded?
            [initialValues addEntriesFromDictionary:[record initialValues]];
            [records setObject:record forKey:identifier];
            [paneArray addObject:identifier];
        }
        
        NSString *category = [dict valueForKey:IDENTIFIER_KEY];
        BDSKPOSTCONDITION(category != nil);
        NSMutableDictionary *catDict = [[NSMutableDictionary alloc] init];
        [catDict setValue:category forKey:IDENTIFIER_KEY];
        [catDict setValue:[dict valueForKey:TITLE_KEY] forKey:TITLE_KEY];
        [catDict setObject:paneArray forKey:PANES_KEY];
        [categoryDicts setObject:catDict forKey:category];
        [categories addObject:category];
        [initialValues addEntriesFromDictionary:[dict valueForKey:INITIAL_VALUES_KEY]];
    }
    
    if ([initialValues count]) {
        [[NSUserDefaults standardUserDefaults] registerDefaults:initialValues];
        [[NSUserDefaultsController sharedUserDefaultsController] setInitialValues:initialValues];
    }
}

- (void)loadPanes {
    for (NSString *category in categories) {
        for (NSString *identifier in [self paneIdentifiersForCategory:category]) {
            BDSKPreferenceRecord *record = [records objectForKey:identifier];
            BDSKPreferencePane *pane = [[[record paneClass] alloc] initWithRecord:record forPreferenceController:self];
            BDSKPOSTCONDITION(pane != nil);
            [panes setObject:pane forKey:identifier];
            NSArray *searchTerms = [record searchTerms];
            if ([searchTerms count]) {
                NSMutableString *searchString = [[NSMutableString alloc] init];
                for (NSString *string in searchTerms)
                    [searchString appendFormat:@"%@%C", [self localizedString:string], (unichar)0x1E];
                [identifierSearchTerms setObject:searchString forKey:identifier];
            }
        }
    }
}

- (void)changeContentView:(NSView *)view from:(NSView *)oldView display:(BOOL)display {
    NSWindow *window = [self window];
    NSView *contentView = [window contentView];
    BOOL wasIcons = [oldView isEqual:[self iconView]];
    BOOL isIcons = [view isEqual:[self iconView]];
    
    NSRect contentRect = [window contentRectForFrameRect:[window frame]];
    CGFloat contentHeight = [view fittingSize].height;
    if (isIcons == NO)
        contentHeight += [controlView fittingSize].height;
    contentRect.origin.y = NSMaxY(contentRect) - contentHeight;
    contentRect.size.height = contentHeight;
    contentRect = [window frameRectForContentRect:contentRect];
    
    NSRect screenRect = [([window screen] ?: [NSScreen mainScreen]) visibleFrame];
    if (NSMaxX(contentRect) > NSMaxX(screenRect))
        contentRect.origin.y = NSMaxX(screenRect) - NSWidth(contentRect);
    if (NSMinX(contentRect) < NSMinX(screenRect))
        contentRect.origin.y = NSMinY(screenRect);
    if (NSMinY(contentRect) < NSMinY(screenRect))
        contentRect.origin.y = NSMinY(screenRect);
    if (NSMaxY(contentRect) > NSMaxY(screenRect))
        contentRect.origin.y = NSMaxY(screenRect) - NSHeight(contentRect);
    
    NSArray *controlsConstraints = nil;
    if (wasIcons)
        controlsConstraints = @[
            [[controlView leadingAnchor] constraintEqualToAnchor:[contentView leadingAnchor]],
            [[contentView trailingAnchor] constraintEqualToAnchor:[controlView trailingAnchor]],
            [[contentView bottomAnchor] constraintEqualToAnchor:[controlView bottomAnchor]]];
    NSArray *constraints = @[
        [[view leadingAnchor] constraintEqualToAnchor:[contentView leadingAnchor]],
        [[view leadingAnchor] constraintGreaterThanOrEqualToAnchor:[contentView leadingAnchor]],
        [[view centerXAnchor] constraintEqualToAnchor:[contentView centerXAnchor]],
        (isIcons ? [[contentView bottomAnchor] constraintEqualToAnchor:[view bottomAnchor]] : [[controlView topAnchor] constraintEqualToAnchor:[view bottomAnchor]])];
    [[constraints firstObject] setPriority:100.0];
    
    NSTimeInterval duration = [NSAnimationContext defaultAnimationTimeInterval];
    if (display && duration > 0.0) {
        duration = fmax(duration, [window animationResizeTime:contentRect]);
        [NSAnimationContext runAnimationGroup:^(NSAnimationContext *context){
                [context setDuration:duration];
                if (isIcons) {
                    [[controlView animator] removeFromSuperview];
                } else if (wasIcons) {
                    [[contentView animator] addSubview:controlView];
                    [NSLayoutConstraint activateConstraints:controlsConstraints];
                }
                if ([oldView superview]) {
                    [[contentView animator] replaceSubview:oldView with:view];
                } else {
                    [[contentView animator] addSubview:view];
                }
                [NSLayoutConstraint activateConstraints:constraints];
                [[window animator] setFrame:contentRect display:YES];
            }
            completionHandler:^{
                [window recalculateKeyViewLoop];
        }];
	} else {
        if (isIcons) {
            [controlView removeFromSuperview];
        } else if (wasIcons) {
            [contentView addSubview:controlView];
            [NSLayoutConstraint activateConstraints:controlsConstraints];
        }
        // don't use replaceSubview:with: because oldView can be nil here
        [oldView removeFromSuperview];
        [contentView addSubview:view];
        [NSLayoutConstraint activateConstraints:constraints];
        [window setFrame:contentRect display:display];
        [window recalculateKeyViewLoop];
    }
}

#pragma mark Icon View

- (NSView *)iconView {
    if (iconView)
        return iconView;
    
    iconView = [[NSView alloc] init];
    
    NSButton *firstButton = nil;
    BDSKColoredView *prevBgView = nil;
    NSLayoutConstraint *bottomConstraint = nil;
    NSMutableArray *constraints = [NSMutableArray array];
    NSColor *backgroundColor = [NSColor colorWithAquaColor:[NSColor colorWithGenericGamma22White:0.0 alpha:0.03] darkAquaColor:[NSColor colorWithGenericGamma22White:1.0 alpha:0.03]];
    NSColor *dividerColor;
    if (@available(macOS 10.14, *))
        dividerColor = [NSColor separatorColor];
    else
        dividerColor = [NSColor colorWithGenericGamma22White:0.0 alpha:0.1];
    BOOL drawsBackground = NO;
    
    for (NSString *category in categories) {
        BDSKColoredView *bgView = [[BDSKColoredView alloc] init];
        if (drawsBackground)
            [bgView setBackgroundColor:backgroundColor];
        drawsBackground = NO == drawsBackground;
        [bgView setTranslatesAutoresizingMaskIntoConstraints:NO];
        [iconView addSubview:bgView];
        
        NSMutableArray *constraints2 = [NSMutableArray array];
        
        [constraints addObject:[[bgView leadingAnchor] constraintEqualToAnchor:[iconView leadingAnchor]]];
        [constraints addObject:[[iconView trailingAnchor] constraintEqualToAnchor:[bgView trailingAnchor]]];
        
        if (prevBgView) {
            BDSKColoredView *dividerView = nil;
            dividerView = [[BDSKColoredView alloc] init];
            [dividerView setBackgroundColor:dividerColor];
            [[[dividerView heightAnchor] constraintEqualToConstant:DIVIDER_HEIGHT] setActive:YES];
            [dividerView setTranslatesAutoresizingMaskIntoConstraints:NO];
            [iconView addSubview:dividerView];
            
            [constraints addObject:[[dividerView leadingAnchor] constraintEqualToAnchor:[iconView leadingAnchor]]];
            [constraints addObject:[[iconView trailingAnchor] constraintEqualToAnchor:[dividerView trailingAnchor]]];
            [constraints addObject:[[dividerView topAnchor] constraintEqualToAnchor:[prevBgView bottomAnchor]]];
            [constraints addObject:[[bgView topAnchor] constraintEqualToAnchor:[dividerView bottomAnchor]]];
        } else {
            [constraints addObject:[[bgView topAnchor] constraintEqualToAnchor:[iconView topAnchor]]];
        }
        
        NSTextField *captionField = [[NSTextField alloc] init];
        [captionField setBordered:NO];
        [captionField setEditable:NO];
        [captionField setDrawsBackground:NO];
        [captionField setFont:[[NSFont systemFontOfSize:0.0] demiFont]];
        [captionField setTextColor:[NSColor labelColor]];
        [captionField setStringValue:[self localizedString:[[categoryDicts objectForKey:category] valueForKey:TITLE_KEY] ?: category]];
        [captionField setTranslatesAutoresizingMaskIntoConstraints:NO];
        [bgView addSubview:captionField];
        
        [constraints2 addObject:[[captionField leadingAnchor] constraintEqualToAnchor:[bgView leadingAnchor] constant:SIDE_CAPTION_MARGIN]];
        [constraints2 addObject:[[bgView trailingAnchor] constraintGreaterThanOrEqualToAnchor:[captionField trailingAnchor] constant:SIDE_CAPTION_MARGIN]];
        [constraints2 addObject:[[captionField topAnchor] constraintEqualToAnchor:[bgView topAnchor] constant:prevBgView ? TOP_CAPTION_MARGIN : TOP_CAPTION_MARGIN + TOP_MARGIN]];
        
        NSButton *prevButton = nil;
        for (NSString *identifier in [self paneIdentifiersForCategory:category]) {
            BDSKPreferencePane *pane = [self paneForIdentifier:identifier];
            
            NSButton *button = [[NSButton alloc] init];
            [button setImage:[pane icon]];
            [button setTitle:[self localizedString:[pane label]]];
            [button setToolTip:[self localizedString:[pane toolTip]]];
            [button setFont:[NSFont labelFontOfSize:12.0]];
            [button setImagePosition:NSImageAbove];
            [button setBordered:NO];
            [button setButtonType:NSButtonTypeMomentaryChange];
            [button setTarget:self];
            [button setAction:@selector(iconViewShowPane:)];
            [button setIdentifier:identifier];
            [iconButtons setObject:button forKey:identifier];
            [button setTranslatesAutoresizingMaskIntoConstraints:NO];
            [bgView addSubview:button];
            
            if (firstButton) {
                NSMutableArray *constraints3 = bgView == [firstButton superview] ? constraints2 : constraints;
                [constraints3 addObject:[[button widthAnchor] constraintEqualToAnchor:[firstButton widthAnchor]]];
                [constraints3 addObject:[[button heightAnchor] constraintEqualToAnchor:[firstButton heightAnchor]]];
            } else {
                firstButton = button;
            }
            if (prevButton) {
                [constraints2 addObject:[[button leadingAnchor] constraintEqualToAnchor:[prevButton trailingAnchor] constant:ICON_SPACING]];
                [constraints2 addObject:[[prevButton topAnchor] constraintEqualToAnchor:[button topAnchor]]];
            } else {
                [constraints2 addObject:[[button leadingAnchor] constraintEqualToAnchor:[bgView leadingAnchor] constant:SIDE_ICON_MARGIN]];
                [constraints2 addObject:[[button topAnchor] constraintEqualToAnchor:[captionField bottomAnchor] constant:TOP_ICON_MARGIN]];
                [constraints2 addObject:[[bgView bottomAnchor] constraintEqualToAnchor:[button bottomAnchor] constant:BOTTOM_ICON_MARGIN]];
                bottomConstraint = [constraints2 lastObject];
            }
            
            prevButton = button;
        }
        
        [constraints2 addObject:[[bgView trailingAnchor] constraintGreaterThanOrEqualToAnchor:[prevButton trailingAnchor] constant:SIDE_ICON_MARGIN]];
        [constraints2 addObject:[[bgView trailingAnchor] constraintEqualToAnchor:[prevButton trailingAnchor] constant:SIDE_ICON_MARGIN]];
        [[constraints2 lastObject] setPriority:99.0];
        
        [NSLayoutConstraint activateConstraints:constraints2];
        
        prevBgView = bgView;
    }
    [constraints addObject:[[iconView bottomAnchor] constraintEqualToAnchor:[prevBgView bottomAnchor]]];
    [bottomConstraint setConstant:BOTTOM_ICON_MARGIN + BOTTOM_MARGIN];
    [NSLayoutConstraint activateConstraints:constraints];
    [iconView setTranslatesAutoresizingMaskIntoConstraints:NO];
    
    return iconView;
}

- (CGImageRef)createSpotlightImageForIdentifiers:(NSArray *)identifiers {
    CGFloat blurPadding = MAXIMUM_BLUR * 2.0;
    CGFloat scale = [iconView convertSizeToBacking:NSMakeSize(1.0, 1.0)].width;
    CGAffineTransform t = CGAffineTransformTranslate(CGAffineTransformMakeScale(scale, scale), blurPadding, blurPadding);
    CGRect bounds = NSRectToCGRect([iconView bounds]);
    // we make the bounds larger so the blurred edges will fall outside the view
    CGRect maskRect = CGRectInset(bounds, -blurPadding, -blurPadding);
    
    CGColorSpaceRef colorSpace = CGColorSpaceCreateWithName(kCGColorSpaceGenericRGB);
    CGContextRef context = CGBitmapContextCreate(NULL, CGRectGetWidth(maskRect) * scale, CGRectGetHeight(maskRect) * scale, 8, 0, colorSpace, kCGImageAlphaPremultipliedLast);
    CGColorSpaceRelease(colorSpace);
    CGColorRef color = CGColorCreateGenericRGB(0.0, 0.0, 0.0, MASK_ALPHA);
    CGContextSetFillColorWithColor(context, color);
    CGColorRelease(color);
    
    // we need to scale and shift because canvas of the image is at positive values in backing space
    CGContextConcatCTM(context, t);
    CGContextAddRect(context, maskRect);
    for (NSString *identifier in identifiers) {
        NSButton *button = [iconButtons objectForKey:identifier];
        NSRect rect = [iconView convertRect:[button bounds] fromView:button];
        CGFloat diameter = fmax(NSHeight(rect), NSWidth(rect));
        CGRect circleRect = CGRectMake(NSMidX(rect) - 0.5 * diameter, NSMidY(rect) - 0.5 * diameter, diameter, diameter);
        CGContextAddEllipseInRect(context, circleRect);
    }
    CGContextEOFillPath(context);
    
    CGImageRef cgImage = CGBitmapContextCreateImage(context);
    CGContextRelease(context);
    
    CIImage *ciImage = [CIImage imageWithCGImage:cgImage];
    CGImageRelease(cgImage);
    // apply the blur filter to soften the edges of the circles
    CIFilter *gaussianBlurFilter = [CIFilter filterWithName:@"CIGaussianBlur"];
    // sys prefs uses fuzzier circles for more matches; filter range 0 -- 100, values 0 -- 10 are reasonable?
    [gaussianBlurFilter setValue:[NSNumber numberWithDouble:MIN([identifiers count], MAXIMUM_BLUR) * scale] forKey:kCIInputRadiusKey];
    // see NSCIImageRep.h for this and other useful methods that aren't documented
    [gaussianBlurFilter setValue:ciImage forKey:kCIInputImageKey];
    ciImage = [gaussianBlurFilter valueForKey:kCIOutputImageKey];
    
    return [[CIContext context] createCGImage:ciImage fromRect:CGRectApplyAffineTransform(bounds, t)];
}

- (void)showSpotlightsForIdentifiers:(NSArray *)identifiers {
    if (identifiers == nil) {
        
        [spotlightLayer setContents:nil];
        
    } else {
        
        if (spotlightLayer == nil) {
            spotlightLayer = [[CALayer alloc] init];
            [spotlightLayer setFrame:[iconView bounds]];
            [spotlightLayer setAutoresizingMask:kCALayerWidthSizable | kCALayerHeightSizable];
            [spotlightLayer setZPosition:1.0];
            [iconView setWantsLayer:YES];
            [iconView displayIfNeeded];
            [[iconView layer] addSublayer:spotlightLayer];
        }
        
        CGImageRef image = [self createSpotlightImageForIdentifiers:identifiers];
        [spotlightLayer setContents:(__bridge id)image];
        CGImageRelease(image);
        
    }
}

@end


@implementation BDSKTitleCell

- (NSFont *)font { return [NSFont titleBarFontOfSize:13.0]; }

@end


@implementation BDSKPreferenceFieldEditor

- (BOOL)respondsToSelector:(SEL)aSelector {
    return aSelector != @selector(changeFont:) && [super respondsToSelector:aSelector];
}

@end
