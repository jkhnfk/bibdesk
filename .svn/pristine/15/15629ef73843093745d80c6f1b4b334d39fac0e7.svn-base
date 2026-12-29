//
//  BDSKSearchGroupSheetController.m
//  Bibdesk
//
//  Created by Adam Maxwell on 12/26/06.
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

#import "BDSKSearchGroupSheetController.h"
#import "BDSKSearchGroup.h"
#import "BDSKZoomGroupServer.h"
#import "BDSKSRUGroupServer.h"
#import "BDSKServerInfo.h"
#import "BDSKSearchGroupServerManager.h"
#import "NSString_BDSKExtensions.h"
#import "NSWindowController_BDSKExtensions.h"
#import "BDSKTouchBarButtonGroup.h"

#define DEFAULT_SERVER_NAME @"PubMed"

#define BDSKSearchGroupServersDidChangeNotification @"BDSKSearchGroupServersDidChangeNotification"

#define BDSKTouchBarItemIdentifierButtons @"edu.ucsd.mmccrack.bibdesk.touchbar-item.buttons"

#define BDSKUppercaseOrDefaultTransformerName @"BDSKUppercaseOrDefault"

@interface BDSKUppercaseOrDefaultTransformer: NSValueTransformer
@end

#pragma mark -

@implementation BDSKSearchGroupSheetController

@synthesize serverPopup, nameField, addressField, portField, databaseField, passwordField, userField, syntaxPopup, encodingComboBox, removeDiacriticsButton, liteButton, editButton, addRemoveButton, serverView, revealButton, okButton, cancelButton, bottomConstraint, objectController, custom, editable, resettable, serverInfo;
@dynamic databases, recordSyntaxes, undoManager;

+ (void)initialize {
    BDSKINITIALIZE;
    [NSValueTransformer setValueTransformer:[[BDSKUppercaseOrDefaultTransformer alloc] init] forName:BDSKUppercaseOrDefaultTransformerName];
}

+ (NSSet *)keyPathsForValuesAffectingValueForKey:(NSString *)key {
    NSSet *keyPaths = [super keyPathsForValuesAffectingValueForKey:key];
    if ([@"databases" isEqualToString:key] || [@"recordSyntaxes" isEqualToString:key])
        keyPaths = [keyPaths setByAddingObject:@"serverInfo.type"];
    return keyPaths;
}

- (instancetype)initWithServerInfo:(BDSKServerInfo *)aServerInfo {
    self = [super initWithWindow:nil];
    if (self) {
        undoManager = nil;
        
        serverInfo = [aServerInfo mutableCopy] ?: [[BDSKServerInfo defaultServerInfoWithType:BDSKSearchGroupEntrez] mutableCopy];
        originalServerInfo = aServerInfo;
        
        custom = NO;
        editable = NO;
    }
    return self;
}

- (instancetype)initWithWindow:(NSWindow *)window {
    return [self initWithServerInfo:nil];
}

- (NSString *)windowNibName { return @"BDSKSearchGroupSheet"; }

- (void)reloadServersSelectingServerNamed:(NSString *)name{
    NSArray *servers = [[BDSKSearchGroupServerManager sharedManager] servers];
    NSArray *names = [servers valueForKey:@"name"];
    NSUInteger idx = (name == nil || [names count] == 0) ? [names count] + 1 : [names indexOfObject:name];
    if (idx == NSNotFound)
        idx = 0;
    [serverPopup removeAllItems];
    [serverPopup addItemsWithTitles:names];
    [[serverPopup menu] addItem:[NSMenuItem separatorItem]];
    [serverPopup addItemWithTitle:NSLocalizedString(@"Other", @"Popup menu item name for other search group server")];
    [serverPopup selectItemAtIndex:idx];
    [self selectPredefinedServer:serverPopup];
}

- (void)handleServersChanged:(NSNotification *)note {
    if ([note object] != self) {
        NSString *name = nil;
        NSArray *servers = [[BDSKSearchGroupServerManager sharedManager] servers];
        BDSKServerInfo *info = [[self serverInfo] copy];
        
        if ([self isCustom] == NO) {
            NSUInteger idx = [servers indexOfObject:info];
            if (idx == NSNotFound)
                idx = [[servers valueForKey:@"name"] indexOfObject:[serverPopup titleOfSelectedItem]];
            if (idx != NSNotFound)
                name = [[servers objectAtIndex:idx] name];
        }
        
        [self reloadServersSelectingServerNamed:name];
        
        if (name == nil)
            [self setServerInfo:info];
    }
}

- (void)windowDidLoad
{
    [revealButton performClick:self];
    
    NSString *name = nil;
    NSArray *servers = [[BDSKSearchGroupServerManager sharedManager] servers];
    
    if (originalServerInfo) {
        NSUInteger idx = [servers indexOfObject:originalServerInfo];
        if (idx != NSNotFound)
            name = [[servers objectAtIndex:idx] name];
    } else if ([servers count]) {
        name = DEFAULT_SERVER_NAME;
    }
    
    [self reloadServersSelectingServerNamed:name];
    
    [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(handleServersChanged:) name:BDSKSearchGroupServersDidChangeNotification object:nil];
}

#pragma mark Actions

- (BOOL)shouldDismissSheetWithReturnCode:(NSModalResponse)returnCode {
    if ([super shouldDismissSheetWithReturnCode:returnCode] == NO)
        return NO;
    if (returnCode == NSModalResponseOK && [self isEditable])
        [serverInfo savePasswordInKeychain];
    return YES;
}

- (IBAction)selectPredefinedServer:(id)sender;
{
    NSInteger i = [sender indexOfSelectedItem];
    
    [editButton setTitle:NSLocalizedString(@"Edit", @"Button title")];
    [editButton setToolTip:NSLocalizedString(@"Edit the selected default server settings", @"Tool tip message")];
    
    if (i == [sender numberOfItems] - 1) {
        [self setServerInfo:originalServerInfo ?: [BDSKServerInfo defaultServerInfoWithType:[[self serverInfo] type]]];
        if ([revealButton state] == NSControlStateValueOff)
            [revealButton performClick:self];
        [self setCustom:YES];
        [self setEditable:YES];
        [self setResettable:NO];
        [addRemoveButton setTitle:NSLocalizedString(@"Add", @"Button title")];
        [addRemoveButton setToolTip:NSLocalizedString(@"Add a new default server with the current settings", @"Tool tip message")];
    } else {
        NSArray *servers = [[BDSKSearchGroupServerManager sharedManager] servers];
        [self setServerInfo:[servers objectAtIndex:i]];
        [self setCustom:NO];
        [self setEditable:NO];
        if ([[BDSKSearchGroupServerManager sharedManager] isCustomizedDefaultServerName:[[self serverInfo] name]]) {
            [self setResettable:YES];
            [addRemoveButton setTitle:NSLocalizedString(@"Reset", @"Button title")];
            [addRemoveButton setToolTip:NSLocalizedString(@"Reset the selected default server to its default settings", @"Tool tip message")];
        } else {
            [self setResettable:NO];
            [addRemoveButton setTitle:NSLocalizedString(@"Remove", @"Button title")];
            [addRemoveButton setToolTip:NSLocalizedString(@"Remove the selected default server", @"Tool tip message")];
        }
    }
}

- (IBAction)selectSyntax:(id)sender;
{
    NSString *syntax = [sender indexOfSelectedItem] == 0 ? nil : [sender titleOfSelectedItem];
    [serverInfo setRecordSyntax:syntax];
}

- (IBAction)addRemoveServer:(id)sender;
{
    if ([self commitEditing] == NO) {
        NSBeep();
        return;
    }
    
    if ([self isCustom]) {
        // add the custom server as a default server
        
        NSArray *servers = [[BDSKSearchGroupServerManager sharedManager] servers];
        if ([[servers valueForKey:@"name"] containsObject:[[self serverInfo] name]]) {
            NSAlert *alert = [[NSAlert alloc] init];
            [alert setMessageText:NSLocalizedString(@"Duplicate Server Name", @"Message in alert dialog when adding a search group server with a duplicate name")];
            [alert setInformativeText:NSLocalizedString(@"A default server with the specified name already exists. Edit and Set the default server or use a different name.", @"Informative text in alert dialog when adding a search group server server with a duplicate name")];
            [alert beginSheetModalForWindow:[self window] completionHandler:NULL];
            return;
        }
        
        [[BDSKSearchGroupServerManager sharedManager] addServer:[self serverInfo]];
        [self reloadServersSelectingServerNamed:[[self serverInfo] name]];
        [[NSNotificationCenter defaultCenter] postNotificationName:BDSKSearchGroupServersDidChangeNotification object:self];
        
    } else if ([self isResettable]) {
        // reset the selected default server
        
        [[BDSKSearchGroupServerManager sharedManager] resetServerAtIndex:[serverPopup indexOfSelectedItem]];
        [self selectPredefinedServer:serverPopup];
        
    } else {
        // remove the selected default server
        
        [[BDSKSearchGroupServerManager sharedManager] removeServerAtIndex:[serverPopup indexOfSelectedItem]];
        [self reloadServersSelectingServerNamed:DEFAULT_SERVER_NAME];
        [[NSNotificationCenter defaultCenter] postNotificationName:BDSKSearchGroupServersDidChangeNotification object:self];
        
    }
}

- (IBAction)editServer:(id)sender;
{
    if ([revealButton state] == NSControlStateValueOff)
        [revealButton performClick:sender];
    
    if ([self isCustom]) {
        NSBeep();
        return;
    }
    
    if ([self isEditable]) {
        if ([self commitEditing] == NO)
            return;
        
        NSUInteger idx = [serverPopup indexOfSelectedItem];
        NSUInteger existingIndex = [[[[BDSKSearchGroupServerManager sharedManager] servers] valueForKey:@"name"] indexOfObject:[serverPopup titleOfSelectedItem]];
        if (existingIndex != NSNotFound && existingIndex != idx) {
            NSAlert *alert = [[NSAlert alloc] init];
            [alert setMessageText:NSLocalizedString(@"Duplicate Server Name", @"Message in alert dialog when setting a search group server with a duplicate name")];
            [alert setInformativeText:NSLocalizedString(@"Another default server with the specified name already exists. Edit and Set the default server or use a different name.", @"Informative text in alert dialog when setting a search group server server with a duplicate name")];
            [alert beginSheetModalForWindow:[self window] completionHandler:NULL];
            return;
        }
        
        [[BDSKSearchGroupServerManager sharedManager] setServer:[self serverInfo] atIndex:idx];
        [self reloadServersSelectingServerNamed:[[self serverInfo] name]];
        [[NSNotificationCenter defaultCenter] postNotificationName:BDSKSearchGroupServersDidChangeNotification object:self];
    } else {
        [editButton setTitle:NSLocalizedString(@"Set", @"Button title")];
        [editButton setToolTip:NSLocalizedString(@"Set the selected default server settings", @"Tool tip message")];
        [self setEditable:YES];
        
        NSAlert *alert = [[NSAlert alloc] init];
        [alert setMessageText:NSLocalizedString(@"Edit Server Setting", @"Message in alert dialog when editing default search group server")];
        [alert setInformativeText:NSLocalizedString(@"After editing, commit by choosing Set.", @"Informative text in alert dialog when editing default search group server")];
        [alert beginSheetModalForWindow:[self window] completionHandler:NULL];
    }
}

- (IBAction)resetServers:(id)sender;
{
    NSAlert *alert = [[NSAlert alloc] init];
    [alert setMessageText:NSLocalizedString(@"Reset Servers", @"Message in alert dialog when resetting default search group servers")];
    [alert setInformativeText:NSLocalizedString(@"This will restore the default server settings to their original values. This action cannot be undone.", @"Informative text in alert dialog when resetting default search group servers")];
    [alert addButtonWithTitle:NSLocalizedString(@"OK", @"Button title")];
    [alert addButtonWithTitle:NSLocalizedString(@"Cancel", @"Button title")];
    [alert beginSheetModalForWindow:[self window] completionHandler:^(NSModalResponse returnCode){
        if (returnCode == NSAlertFirstButtonReturn) {
            [[BDSKSearchGroupServerManager sharedManager] resetServers];
            [self reloadServersSelectingServerNamed:DEFAULT_SERVER_NAME];
            [[NSNotificationCenter defaultCenter] postNotificationName:BDSKSearchGroupServersDidChangeNotification object:self];
        }
    }];
}

- (IBAction)toggle:(id)sender;
{
    BOOL collapse = [revealButton state] == NSControlStateValueOff;
    CGFloat constant = collapse ? -[serverView fittingSize].width : 0.0;
    if (collapse == NO)
        [serverView setHidden:NO];
    if ([[self window] isVisible]) {
        [NSAnimationContext runAnimationGroup:^(NSAnimationContext *context){         [[bottomConstraint animator] setConstant:constant];
        }
        completionHandler:^{
            if (collapse)
                [serverView setHidden:YES];
        }];
    } else {
        [bottomConstraint setConstant:constant];
        if (collapse)
            [serverView setHidden:YES];
    }
}

#pragma mark Accessors

- (void)setServerInfo:(BDSKServerInfo *)info;
{
    [objectController discardEditing];
    if (info != serverInfo) {
        serverInfo = [info mutableCopy];
    }
}
 
- (NSArray *)databases {
    switch ([serverInfo serverType]) {
        case BDSKServerTypeEntrez:
        {
            static NSArray *entrezDatabases = nil;
            if (entrezDatabases == nil)
                entrezDatabases = @[@"pubmed", @"protein", @"nuccore", @"ipg", @"nucleotide", @"structure", @"genome", @"annotinfo", @"assembly", @"bioproject", @"biosample", @"blastdbinfo", @"books", @"cdd", @"clinvar", @"gap", @"gapplus", @"grasp", @"dbvar", @"gene", @"gds", @"geoprofiles", @"homologene", @"medgen", @"mesh", @"nlmcatalog", @"omim", @"orgtrack", @"pmc", @"popset", @"proteinclusters", @"pcassay", @"protfam", @"pccompound", @"pcsubstance", @"seqannot", @"snp", @"sra", @"taxonomy", @"biocollections", @"gtr"];
            return entrezDatabases;
        }
        case BDSKServerTypeDBLP:
        {
            static NSArray *dblpDatabases = nil;
            if (dblpDatabases == nil)
                dblpDatabases = @[@"Publications", @"Authors"];
            return dblpDatabases;
        }
        case BDSKServerTypeISI:
        {
            static NSArray *zoomDatabases = nil;
            if (zoomDatabases == nil)
                zoomDatabases = @[@"WOK", @"WOS", @"WOS SCI", @"WOS SSCI", @"WOS AHCI", @"WOS BSCI", @"WOS BHCI", @"WOS ISTP", @"WOS ISSHP", @"WOS ESCI", @"WOS IC", @"WOS CCR"];
            return zoomDatabases;
        }
        default:
            return @[];
    }
}

- (NSArray *)recordSyntaxes {
    static NSArray *defaultSyntaxes = nil;
    if (defaultSyntaxes == nil)
        defaultSyntaxes = @[NSLocalizedString(@"Default", @"Default syntax title")];
    switch ([serverInfo serverType]) {
        case BDSKServerTypeZoom:
        {
            static NSArray *zoomSyntaxes = nil;
            if (zoomSyntaxes == nil)
                zoomSyntaxes = [defaultSyntaxes arrayByAddingObjectsFromArray:[BDSKZoomGroupServer supportedRecordSyntaxes]];
            return zoomSyntaxes;
        }
        case BDSKServerTypeSRU:
        {
            static NSArray *sruSyntaxes = nil;
            if (sruSyntaxes == nil)
                sruSyntaxes = [defaultSyntaxes arrayByAddingObjectsFromArray:[BDSKSRUGroupServer supportedRecordSyntaxes]];
            return sruSyntaxes;
        }
        default:
            return defaultSyntaxes;
    }
}

#pragma mark NSEditor

- (BOOL)commitEditing {
    id firstResponder = [[self window] firstResponder];
    NSTextView *editor = nil;
    NSRange selection = {0, 0};
    
    if ([firstResponder isKindOfClass:[NSTextView class]]) {
        editor = firstResponder;
        selection = [editor selectedRange];
        if ([editor isFieldEditor])
            firstResponder = [firstResponder delegate];
    }
    
    if ([objectController commitEditing] == NO)
        return NO;
    
    if (editor && [[self window] firstResponder] != editor && 
        [[self window] makeFirstResponder:firstResponder] && 
        [[editor string] length] >= NSMaxRange(selection))
        [editor setSelectedRange:selection];
    
    NSString *message = nil;
    
    if ([[self serverInfo] isZoom] == NO && ([NSString isEmptyString:[serverInfo name]] || [NSString isEmptyString:[serverInfo database]])) {
        message = NSLocalizedString(@"Unable to create a search group with an empty server name or database", @"Informative text in alert dialog when search group is invalid");
    } else if ([[self serverInfo] isZoom] && ([NSString isEmptyString:[serverInfo name]] || [NSString isEmptyString:[serverInfo host]] || [NSString isEmptyString:[serverInfo database]] || [[serverInfo port] integerValue] == 0)) {
        message = NSLocalizedString(@"Unable to create a search group with an empty server name, address, database or port", @"Informative text in alert dialog when search group is invalid");
    }
    if (message) {
        NSAlert *alert = [[NSAlert alloc] init];
        [alert setMessageText:NSLocalizedString(@"Empty value", @"Message in alert dialog when data for a search group is invalid")];
        [alert setInformativeText:message];
        [alert beginSheetModalForWindow:[self window] completionHandler:NULL];
        return NO;
    }
    return YES;
}

#pragma mark Undo support

- (NSUndoManager *)undoManager{
    if(undoManager == nil)
        undoManager = [[NSUndoManager alloc] init];
    return undoManager;
}

- (NSUndoManager *)windowWillReturnUndoManager:(NSWindow *)sender{
    return [self undoManager];
}

#pragma mark Touch Bar

- (NSTouchBar *)makeTouchBar {
    NSTouchBar *touchBar = [[NSTouchBar alloc] init];
    [touchBar setDelegate:self];
    [touchBar setDefaultItemIdentifiers:@[NSTouchBarItemIdentifierFlexibleSpace, BDSKTouchBarItemIdentifierButtons, NSTouchBarItemIdentifierFixedSpaceLarge]];
    return touchBar;
}

- (NSTouchBarItem *)touchBar:(NSTouchBar *)aTouchBar makeItemForIdentifier:(NSString *)identifier {
    NSCustomTouchBarItem *item = nil;
    if ([identifier isEqualToString:BDSKTouchBarItemIdentifierButtons]) {
        item = [[NSCustomTouchBarItem alloc] initWithIdentifier:identifier];
        [(NSCustomTouchBarItem *)item setViewController:[[BDSKTouchBarButtonGroup alloc] initByReferencingButtons:@[okButton, cancelButton]]];
    }
    return item;
}
@end

#pragma mark -

@implementation BDSKUppercaseOrDefaultTransformer

+ (Class)transformedValueClass {
    return [NSString class];
}

+ (BOOL)allowsReverseTransformation {
    return YES;
}

- (id)transformedValue:(id)string {
    return [string uppercaseString] ?: NSLocalizedString(@"Default", @"Default syntax title");
}

- (id)reverseTransformedValue:(id)string {
    return [string isEqualToString:NSLocalizedString(@"Default", @"Default syntax title")] ? nil : string;
}

@end
