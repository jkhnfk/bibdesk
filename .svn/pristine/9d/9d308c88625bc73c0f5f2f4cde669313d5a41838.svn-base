//  BibDocument_Toolbar.m

//  Created by Michael McCracken on Wed Jul 03 2002.
/*
 This software is Copyright (c) 2002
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

#import "BibDocument_Toolbar.h"
#import "BDSKAppController.h"
#import "NSImage_BDSKExtensions.h"
#import "BDSKToolbarItem.h"
#import "BDSKImagePopUpButton.h"
#import "BibDocument_Actions.h"
#import "BibDocument_Search.h"
#import "BibDocument_UI.h"
#import "BDSKCustomCiteDrawerController.h"
#import "NSEvent_BDSKExtensions.h"

#define BibDocumentToolbarIdentifier @"BibDocumentToolbarIdentifier"
#define BibDocumentToolbarNewItemIdentifier @"BibDocumentToolbarNewItemIdentifier"
#define BibDocumentToolbarSearchItemIdentifier @"BibDocumentToolbarSearchItemIdentifier"
#define BibDocumentToolbarActionItemIdentifier @"BibDocumentToolbarActionItemIdentifier"
#define BibDocumentToolbarGroupActionItemIdentifier @"BibDocumentToolbarGroupActionItemIdentifier"
#define BibDocumentToolbarEditItemIdentifier @"BibDocumentToolbarEditItemIdentifier"
#define BibDocumentToolbarDeleteItemIdentifier @"BibDocumentToolbarDeleteItemIdentifier"
#define BibDocumentToolbarPreviewItemIdentifier @"BibDocumentToolbarPreviewItemIdentifier"
#define BibDocumentToolbarCiteDrawerItemIdentifier @"BibDocumentToolbarCiteDrawerItemIdentifier"

#define BibDocumentTouchBarIdentifier @"edu.ucsd.mmccrack.bibdesk.touchbar.document"
#define BibDocumentTouchBarNewItemIdentifier @"edu.ucsd.mmccrack.bibdesk.touchbar-item.new"
#define BibDocumentTouchBarEditItemIdentifier @"edu.ucsd.mmccrack.bibdesk.touchbar-item.edit"
#define BibDocumentTouchBarDeleteItemIdentifier @"edu.ucsd.mmccrack.bibdesk.touchbar-item.delete"
#define BibDocumentTouchBarQuickLookItemIdentifier @"edu.ucsd.mmccrack.bibdesk.touchbar-item.quickLook"

#if SDK_BEFORE_11_0
@interface NSSearchToolbarItem : NSToolbarItem
@property (strong) NSSearchField *searchField;
@property BOOL resignsFirstResponderWithCancel;
@property CGFloat preferredWidthForSearchField;
- (void)beginSearchInteraction;
- (void)endSearchInteraction;
@end
#endif

@implementation BibDocument (Toolbar)

#pragma mark Toolbar

// called from WindowControllerDidLoadNib.
- (void) setupToolbar {
    // Create a new toolbar instance, and attach it to our document window
    NSToolbar *toolbar = [[NSToolbar alloc] initWithIdentifier:BibDocumentToolbarIdentifier];
    NSToolbarItem *item;
    NSMenuItem *menuItem;
    
    toolbarItems = [[NSMutableDictionary alloc] initWithCapacity:9];
    
    // Set up toolbar properties: Allow customization, give a default display mode, and remember state in user defaults
    [toolbar setAllowsUserCustomization: YES];
    [toolbar setAutosavesConfiguration: YES];
    [toolbar setDisplayMode: NSToolbarDisplayModeDefault];

    // We are the delegate
    [toolbar setDelegate: self];

    // Add template toolbar items
    
    // New
    item = [[BDSKToolbarItem alloc] initWithItemIdentifier:BibDocumentToolbarNewItemIdentifier];
    [item setLabel:NSLocalizedString(@"New", @"Toolbar item label")];
    [item setPaletteLabel:NSLocalizedString(@"New Publication", @"Toolbar item label")];
    [item setToolTip:NSLocalizedString(@"Create new publication", @"Tool tip message")];
    [item setTarget:self];
    [item setImage:[NSImage imageNamed: @"ToolbarNewPublication"]];
    [item setAction:@selector(newPub:)];
    [toolbarItems setObject:item forKey:BibDocumentToolbarNewItemIdentifier];
    
    // Delete
    item = [[BDSKToolbarItem alloc] initWithItemIdentifier:BibDocumentToolbarDeleteItemIdentifier];
    [item setLabel:NSLocalizedString(@"Delete", @"Toolbar item label")];
    [item setPaletteLabel:NSLocalizedString(@"Delete Publication", @"Toolbar item label")];
    [item setToolTip:NSLocalizedString(@"Delete selected publication(s)", @"Tool tip message")];
    [item setTarget:self];
    [item setImage:[[NSWorkspace sharedWorkspace] iconForFileType:NSFileTypeForHFSTypeCode(kToolbarDeleteIcon)]];
    [item setAction:@selector(deleteSelectedPubs:)];
    [toolbarItems setObject:item forKey:BibDocumentToolbarDeleteItemIdentifier];
    
    // Edit
    item = [[BDSKToolbarItem alloc] initWithItemIdentifier:BibDocumentToolbarEditItemIdentifier];
    [item setLabel:NSLocalizedString(@"Edit", @"Toolbar item label")];
    [item setPaletteLabel:NSLocalizedString(@"Edit Publication", @"Toolbar item label")];
    [item setToolTip:NSLocalizedString(@"Edit selected publication(s)", @"Tool tip message")];
    [item setTarget:self];
    [item setImage:[NSImage imageNamed: @"ToolbarEditPublication"]];
    [item setAction:@selector(editPubCmd:)];
    [toolbarItems setObject:item forKey:BibDocumentToolbarEditItemIdentifier];
    
    // Preview (nil targeted -> app delegate)
    item = [[BDSKToolbarItem alloc] initWithItemIdentifier:BibDocumentToolbarPreviewItemIdentifier];
    [item setLabel:NSLocalizedString(@"TeX Preview", @"Toolbar item label")];
    [item setPaletteLabel:NSLocalizedString(@"Show/Hide TeX Preview", @"Toolbar item label")];
    [item setToolTip:NSLocalizedString(@"Show/Hide TeX preview panel", @"Tool tip message")];
    [item setTarget:nil];
    [item setImage:[NSImage imageNamed: @"ToolbarPreview"]];
    [item setAction:@selector(toggleShowingPreviewPanel:)];
    [toolbarItems setObject:item forKey:BibDocumentToolbarPreviewItemIdentifier];
    
    // Cite Drawer
    item = [[BDSKToolbarItem alloc] initWithItemIdentifier:BibDocumentToolbarCiteDrawerItemIdentifier];
    [item setLabel:NSLocalizedString(@"Custom Citations", @"Toolbar item label")];
    [item setPaletteLabel:NSLocalizedString(@"Toggle Custom Citations", @"Toolbar item label")];
    [item setToolTip:NSLocalizedString(@"Toggle custom citations", @"Tool tip message")];
    [item setTarget:self];
    [item setImage:[NSImage imageNamed: @"ToolbarCitations"]];
    [item setAction:@selector(toggleShowingCustomCitations:)];
    [toolbarItems setObject:item forKey:BibDocumentToolbarCiteDrawerItemIdentifier];
	
	// Search
	menuItem = [[NSMenuItem alloc] initWithTitle:NSLocalizedString(@"Search", @"Toolbar item label")
										   action:@selector(makeSearchFieldKey:)
									keyEquivalent:@""];
	[menuItem setTarget:self];
    if (@available(macOS 11.0, *)) {
#if SDK_BEFORE_11_0
        NSSearchToolbarItem *searchItem = [[NSClassFromString(@"NSSearchToolbarItem") alloc] initWithItemIdentifier:BibDocumentToolbarSearchItemIdentifier];
#else
        NSSearchToolbarItem *searchItem = [[NSSearchToolbarItem alloc] initWithItemIdentifier:BibDocumentToolbarSearchItemIdentifier];
#endif
        [searchItem setSearchField:searchField];
        [searchItem setPreferredWidthForSearchField:400.0];
        item = searchItem;
    } else {
        item = [[BDSKToolbarItem alloc] initWithItemIdentifier:BibDocumentToolbarSearchItemIdentifier];
        [item setView:searchField];
        [item setMinSize:NSMakeSize(140.0, 22.0)];
        [item setMaxSize:NSMakeSize(240.0, 22.0)];
    }
    [item setLabel:NSLocalizedString(@"Search", @"Toolbar item label")];
    [item setPaletteLabel:NSLocalizedString(@"Search", @"Toolbar item label")];
    [item setTarget:self];
    [item setAction:@selector(search:)];
    [item setMenuFormRepresentation:menuItem];
    [toolbarItems setObject:item forKey:BibDocumentToolbarSearchItemIdentifier];
	
	// Action
	menuItem = [[NSMenuItem alloc] initWithTitle:NSLocalizedString(@"Action", @"Toolbar item label")
										   action:NULL 
									keyEquivalent:@""];
	[menuItem setSubmenu: actionMenu];
    item = [[BDSKToolbarItem alloc] initWithItemIdentifier:BibDocumentToolbarActionItemIdentifier];
    [item setLabel:NSLocalizedString(@"Action", @"Toolbar item label")];
    [item setPaletteLabel:NSLocalizedString(@"Publication Action", @"Toolbar item label")];
    [item setToolTip:NSLocalizedString(@"Action for selected publications", @"Tool tip message")];
    [item setTarget:self];
    [item setView:actionMenuButton];
    [item setMenuFormRepresentation:menuItem];
    [toolbarItems setObject:item forKey:BibDocumentToolbarActionItemIdentifier];
	
	// Group Action
	menuItem = [[NSMenuItem alloc] initWithTitle:NSLocalizedString(@"Group Action", @"Toolbar item label")
										   action:NULL 
									keyEquivalent:@""];
	[menuItem setSubmenu: groupMenu];
    item = [[BDSKToolbarItem alloc] initWithItemIdentifier:BibDocumentToolbarGroupActionItemIdentifier];
    [item setLabel:NSLocalizedString(@"Group Action", @"Toolbar item label")];
    [item setPaletteLabel:NSLocalizedString(@"Group Action", @"Toolbar item label")];
    [item setToolTip:NSLocalizedString(@"Action for groups list", @"Tool tip message")];
    [item setTarget:self];
    [item setView:groupActionMenuButton];
    [item setMenuFormRepresentation:menuItem];
    [toolbarItems setObject:item forKey:BibDocumentToolbarGroupActionItemIdentifier];
    
    // Attach the toolbar to the document window
    [documentWindow setToolbar: toolbar];
}

- (NSToolbarItem *)toolbar:(NSToolbar *)toolbar itemForItemIdentifier:(NSString *)itemIdent willBeInsertedIntoToolbar:(BOOL)willBeInserted {
    BDSKToolbarItem *item = [toolbarItems objectForKey:itemIdent];
    if (willBeInserted == NO) {
        // sharing menu cannot be archived, as NSSharingService does not conform to NSCoding
        if ([itemIdent isEqualToString:BibDocumentToolbarActionItemIdentifier])
            [sharingMenu removeAllItems];
        item = [item copy];
        if ([[item view] isKindOfClass:[NSControl class]]) {
            [(NSControl *)[item view] setControlSize:NSControlSizeRegular];
            [(NSControl *)[item view] setFont:[NSFont systemFontOfSize:[NSFont systemFontSizeForControlSize:NSControlSizeRegular]]];
            [(NSControl *)[item view] sizeToFit];
        }
    }
    return item;
}



- (NSArray *) toolbarDefaultItemIdentifiers: (NSToolbar *) toolbar {
    return @[
		BibDocumentToolbarActionItemIdentifier,
		NSToolbarSpaceItemIdentifier, 
		BibDocumentToolbarNewItemIdentifier,
		BibDocumentToolbarEditItemIdentifier, 
		BibDocumentToolbarDeleteItemIdentifier, 
		NSToolbarSeparatorItemIdentifier, 
		BibDocumentToolbarPreviewItemIdentifier,
		NSToolbarFlexibleSpaceItemIdentifier, 
		BibDocumentToolbarSearchItemIdentifier,
		BibDocumentToolbarCiteDrawerItemIdentifier];
}


- (NSArray *) toolbarAllowedItemIdentifiers: (NSToolbar *) toolbar {
    return @[
		BibDocumentToolbarNewItemIdentifier, 
		BibDocumentToolbarEditItemIdentifier, 
		BibDocumentToolbarDeleteItemIdentifier,
		BibDocumentToolbarPreviewItemIdentifier , 
		BibDocumentToolbarActionItemIdentifier,
		BibDocumentToolbarGroupActionItemIdentifier,
		BibDocumentToolbarSearchItemIdentifier,
		BibDocumentToolbarCiteDrawerItemIdentifier,
		NSToolbarPrintItemIdentifier,
		NSToolbarFlexibleSpaceItemIdentifier, 
		NSToolbarSpaceItemIdentifier, 
		NSToolbarSeparatorItemIdentifier, 
		NSToolbarCustomizeToolbarItemIdentifier];
}

/*
- (void) toolbarWillAddItem: (NSNotification *) notif {
    NSToolbarItem *addedItem = [[notif userInfo] objectForKey: @"item"];

}

- (void) toolbarDidRemoveItem: (NSNotification *) notif {
    // Optional delegate method   After an item is removed from a toolbar the notification is sent   self allows
    // the chance to tear down information related to the item that may have been cached   The notification object
    // is the toolbar to which the item is being added   The item being added is found by referencing the @"item"
    // key in the userInfo
    NSToolbarItem *removedItem = [[notif userInfo] objectForKey: @"item"];


}*/

- (BOOL) validateToolbarItem: (NSToolbarItem *) toolbarItem {
    // Optional method   self message is sent to us since we are the target of some toolbar item actions
    // (for example:  of the save items action)
    BOOL enable = YES;
    if([[toolbarItem itemIdentifier] isEqualToString: BibDocumentToolbarEditItemIdentifier]
			 || [[toolbarItem itemIdentifier] isEqualToString: BibDocumentToolbarActionItemIdentifier]){
        if([self numberOfSelectedPubs] == 0 || [self displaysFileSearch] == NSControlStateValueMixed) enable = NO;
    }else if([[toolbarItem itemIdentifier] isEqualToString: BibDocumentToolbarDeleteItemIdentifier]){
        if([self numberOfSelectedPubs] == 0 || [self displaysFileSearch] == NSControlStateValueMixed || [documentWindow isKeyWindow] == NO) enable = NO;  // disable click-through
    }else if([[toolbarItem itemIdentifier] isEqualToString: BibDocumentToolbarNewItemIdentifier]){
        if(([NSEvent standardModifierFlags] & NSEventModifierFlagOption) && ([self numberOfSelectedPubs] != 1 || [self displaysFileSearch] == NSControlStateValueMixed)) enable = NO;
    }
    return enable;
}


- (IBAction)makeSearchFieldKey:(id)sender{
    NSToolbar *toolbar = [documentWindow toolbar];
    NSArray *items = [[toolbar items] valueForKey:@"itemIdentifier"];
    if ([items containsObject:BibDocumentToolbarSearchItemIdentifier] == NO)
        [toolbar insertItemWithItemIdentifier:BibDocumentToolbarSearchItemIdentifier atIndex:[[items lastObject] isEqualToString:BibDocumentToolbarCiteDrawerItemIdentifier] ? [items count] - 1 : [items count]];
    if([toolbar displayMode] == NSToolbarDisplayModeLabelOnly)
        [toolbar setDisplayMode:NSToolbarDisplayModeIconAndLabel];
    [toolbar setVisible:YES];
	
    [searchField selectText:nil];
}

#pragma mark Touch Bar

- (NSTouchBar *)touchBar {
    if (touchBar == nil) {
        touchBar = [[NSTouchBar alloc] init];
        [touchBar setCustomizationIdentifier:BibDocumentTouchBarIdentifier];
        [touchBar setDelegate:self];
        [touchBar setCustomizationAllowedItemIdentifiers:@[BibDocumentTouchBarEditItemIdentifier, BibDocumentTouchBarNewItemIdentifier, BibDocumentTouchBarDeleteItemIdentifier, BibDocumentTouchBarQuickLookItemIdentifier, NSTouchBarItemIdentifierFlexibleSpace]];
        [touchBar setDefaultItemIdentifiers:@[BibDocumentTouchBarEditItemIdentifier, BibDocumentTouchBarNewItemIdentifier, BibDocumentTouchBarDeleteItemIdentifier]];
    }
    return touchBar;
}

- (NSTouchBarItem *)touchBar:(NSTouchBar *)aTouchBar makeItemForIdentifier:(NSString *)identifier {
    NSTouchBarItem *item = nil;
    if ([identifier isEqualToString:BibDocumentTouchBarNewItemIdentifier]) {
        NSButton *button = [NSButton buttonWithImage:[NSImage imageNamed:NSImageNameTouchBarAddTemplate] target:self action:@selector(newPub:)];
        item = [[NSCustomTouchBarItem alloc] initWithIdentifier:identifier];
        [(NSCustomTouchBarItem *)item setView:button];
        [(NSCustomTouchBarItem *)item setCustomizationLabel:NSLocalizedString(@"New Publication", @"Toolbar item label")];
    } else if ([identifier isEqualToString:BibDocumentTouchBarEditItemIdentifier]) {
        NSButton *button = [NSButton buttonWithImage:[NSImage imageNamed:NSImageNameTouchBarComposeTemplate] target:self action:@selector(editPubCmd:)];
        item = [[NSCustomTouchBarItem alloc] initWithIdentifier:identifier];
        [(NSCustomTouchBarItem *)item setView:button];
        [(NSCustomTouchBarItem *)item setCustomizationLabel:NSLocalizedString(@"Edit Publication", @"Toolbar item label")];
    } else if ([identifier isEqualToString:BibDocumentTouchBarDeleteItemIdentifier]) {
        NSButton *button = [NSButton buttonWithImage:[NSImage imageNamed:NSImageNameTouchBarDeleteTemplate] target:self action:@selector(deleteSelectedPubs:)];
        item = [[NSCustomTouchBarItem alloc] initWithIdentifier:identifier];
        [(NSCustomTouchBarItem *)item setView:button];
        [(NSCustomTouchBarItem *)item setCustomizationLabel:NSLocalizedString(@"Delete Publication", @"Toolbar item label")];
    } else if ([identifier isEqualToString:BibDocumentTouchBarQuickLookItemIdentifier]) {
        NSButton *button = [NSButton buttonWithImage:[NSImage imageNamed:NSImageNameTouchBarQuickLookTemplate] target:self action:@selector(previewAction:)];
        item = [[NSCustomTouchBarItem alloc] initWithIdentifier:identifier];
        [(NSCustomTouchBarItem *)item setView:button];
        [(NSCustomTouchBarItem *)item setCustomizationLabel:NSLocalizedString(@"Quick Look", @"Toolbar item label")];
    }
    return item;
}

@end
