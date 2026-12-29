//
//  BibPref_ScriptHooks.m
//  Bibdesk
//
//  Created by Christiaan Hofman on 17/10/05.
/*
 This software is Copyright (c) 2005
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

#import "BibPref_ScriptHooks.h"
#import "BDSKScriptHook.h"
#import "NSFileManager_BDSKExtensions.h"
#import "BDSKStringConstants.h"
#import "NSString_BDSKExtensions.h"
#import "NSArray_BDSKExtensions.h"
#import "NSPasteboard_BDSKExtensions.h"
#import "NSMenu_BDSKExtensions.h"


@implementation BibPref_ScriptHooks

@synthesize tableView, addRemoveButton, scriptHookFiles;

- (instancetype)initWithRecord:(BDSKPreferenceRecord *)aRecord forPreferenceController:(BDSKPreferenceController *)aController {
    self = [super initWithRecord:aRecord forPreferenceController:aController];
    if (self) {
        NSMutableArray *array = [[NSMutableArray alloc] init];
        NSArray *scriptHookNames = @[BDSKScriptHookNameChangeField,
                           BDSKScriptHookNameCloseEditorWindow,
                           BDSKScriptHookNameAddFile,
                           BDSKScriptHookNameRemoveFile,
                           BDSKScriptHookNameWillAutoFile,
                           BDSKScriptHookNameDidAutoFile,
                           BDSKScriptHookNameWillGenerateCiteKey,
                           BDSKScriptHookNameDidGenerateCiteKey,
                           BDSKScriptHookNameImportPublications,
                           BDSKScriptHookNameWillDeletePublications,
                           BDSKScriptHookNameSaveDocument,
                           BDSKScriptHookNameOpenDocument,
                           BDSKScriptHookNameRevertDocument];
        for (NSString *name in scriptHookNames) {
            BDSKScriptHookFile *file = [[BDSKScriptHookFile alloc] initWithName:name];
            [array addObject:file];
        }
        scriptHookFiles = [array copy];
    }
    return self;
}

- (void)viewDidLoad {
    [super viewDidLoad];
    
	[tableView setTarget:self];
	[tableView setDoubleAction:@selector(showOrChooseScriptFile:)];
    [tableView registerForDraggedTypes:@[NSPasteboardTypeFileURL, NSFilenamesPboardType]];
    
    NSTableColumn *tc = [tableView tableColumnWithIdentifier:@"name"];
    NSCell *cell = [tc dataCell];
    CGFloat width = 0.0;
    NSUInteger i, iMax = [scriptHookFiles count];
    for (i = 0; i < iMax; i++) {
        [cell setStringValue:[[scriptHookFiles objectAtIndex:i] localizedName]];
        width = fmax(width, ceil([cell cellSize].width));
    }
    [tc setWidth:width];
    [tc setMaxWidth:width];
    [tc setMinWidth:width];
    [tableView sizeToFit];
    
    NSNotification *note = nil;
    [self tableViewSelectionDidChange:note];
}

- (void)defaultsDidRevert {
    // reset UI, but only if we loaded the nib
    if ([self isViewLoaded]) {
        [tableView reloadData];
        NSNotification *note = nil;
        [self tableViewSelectionDidChange:note];
    }
}

- (void)editNewScriptFileAtRow:(NSInteger)row isJXA:(BOOL)isJXA {
    if (row == -1)
        return;
    
    BDSKScriptHookFile *file = [scriptHookFiles objectAtIndex:row];;
    NSFileManager *fm = [NSFileManager defaultManager];
    NSURL *appSupportURL = [fm applicationSupportDirectoryURL];
    NSURL *fromURL = [[[NSBundle mainBundle] sharedSupportURL] URLByAppendingPathComponent:isJXA? @"ScriptHookTemplateJXA.scpt" : @"ScriptHookTemplate.scpt"];
    NSURL *toURL = [appSupportURL URLByAppendingPathComponent:@"ScriptHooks"];
    NSString *fileName = [[file name] stringByAppendingPathExtension:@"scpt"];
    BOOL isDir = NO;
    
    if ([fromURL checkResourceIsReachableAndReturnError:NULL] == NO)
        return;
    
    if ([fm fileExistsAtPath:[toURL path] isDirectory:&isDir] == NO) {
        [fm createDirectoryAtURL:toURL withIntermediateDirectories:YES attributes:nil error:NULL];
    } else if (isDir == NO) {
        toURL = [fm uniqueFileURLWithName:@"ScriptHooks" atURL:appSupportURL isDirectory:YES];
        [fm createDirectoryAtURL:toURL withIntermediateDirectories:YES attributes:nil error:NULL];
    }
    toURL = [fm uniqueFileURLWithName:fileName atURL:toURL isDirectory:NO];
    
    if ([fm copyItemAtURL:fromURL toURL:toURL error:NULL]) {
        [file setPath:[toURL path]];
        
        [[NSWorkspace sharedWorkspace] openURL:toURL];
    }
}

- (void)closePanelAndEditNewScriptFile:(id)sender {
    NSOpenPanel *openPanel = (NSOpenPanel *)[sender window];
    // in newer OS versions the accessoryView is placed in a child window
    while (openPanel && [openPanel isKindOfClass:[NSOpenPanel class]] == NO)
        openPanel = (NSOpenPanel *)[openPanel parentWindow];
    [openPanel cancel:sender];
    
    [self editNewScriptFileAtRow:[[[sender cell] representedObject] integerValue] isJXA:[sender tag]];
}

- (IBAction)addRemoveScriptHook:(id)sender{
    if (sender == nil || [sender selectedSegment] == 0) { // add
        
        NSInteger row = [tableView selectedRow]; // cannot be -1
        if (row == -1)
            return;
        
        NSView *view = [[NSView alloc] init];
        NSButton *button1 = [[NSButton alloc] init];
        [button1 setButtonType:NSButtonTypeMomentaryPushIn];
        [button1 setBezelStyle:NSBezelStyleRounded];
        [button1 setTitle:NSLocalizedString(@"Edit New AppleScript File", @"")];
        [button1 sizeToFit];
        [button1 setAction:@selector(closePanelAndEditNewScriptFile:)];
        [button1 setTarget:self];
        [button1 setTag:0];
        [[button1 cell] setRepresentedObject:[NSNumber numberWithInteger:row]];
        [button1 setTranslatesAutoresizingMaskIntoConstraints:NO];
        [view addSubview:button1];
        NSButton *button2 = [[NSButton alloc] init];
        [button2 setButtonType:NSButtonTypeMomentaryPushIn];
        [button2 setBezelStyle:NSBezelStyleRounded];
        [button2 setTitle:NSLocalizedString(@"Edit New JXA File", @"")];
        [button2 sizeToFit];
        [button2 setAction:@selector(closePanelAndEditNewScriptFile:)];
        [button2 setTarget:self];
        [button2 setTag:1];
        [[button2 cell] setRepresentedObject:[NSNumber numberWithInteger:row]];
        [button2 setTranslatesAutoresizingMaskIntoConstraints:NO];
        [view addSubview:button2];
        [NSLayoutConstraint activateConstraints:@[
            [[view trailingAnchor] constraintEqualToAnchor:[button1 trailingAnchor] constant:20.0],
            [[button1 leadingAnchor] constraintEqualToAnchor:[button2 trailingAnchor]],
            [[button2 leadingAnchor] constraintGreaterThanOrEqualToAnchor:[view leadingAnchor] constant:20.0],
            [[button1 centerYAnchor] constraintEqualToAnchor:[view centerYAnchor]],
            [[button2 centerYAnchor] constraintEqualToAnchor:[view centerYAnchor]],
            [[button1 topAnchor] constraintEqualToAnchor:[view topAnchor] constant:10.0]]];

        NSURL *directoryURL = [[NSFileManager defaultManager] applicationSupportDirectoryURL];
        NSOpenPanel *openPanel = [NSOpenPanel openPanel];
        [openPanel setPrompt:NSLocalizedString(@"Choose", @"Prompt for Choose panel")];
        [openPanel setAllowsMultipleSelection:NO];
        [openPanel setAllowedFileTypes:@[@"scpt", @"scptd", @"applescript"]];
        [openPanel setDirectoryURL:directoryURL];
        [openPanel setAccessoryView:view];
        [openPanel setAccessoryViewDisclosed:YES];
        [openPanel beginSheetModalForWindow:[[self view] window] completionHandler:^(NSModalResponse result){
            if (result == NSModalResponseOK) {
                NSString *path = [[openPanel URL] path];
                if (path)
                    [(BDSKScriptHookFile *)[scriptHookFiles objectAtIndex:row] setPath:path];
            }
        }];
        
    } else { // remove
        
        NSInteger row = [tableView selectedRow];
        if (row != -1)
            [(BDSKScriptHookFile *)[scriptHookFiles objectAtIndex:row] setPath:nil];
    }
}

- (void)showOrChooseScriptFile:(id)sender {
	NSInteger row = [tableView clickedRow];
	
	if (row == -1)
		return;
	
	NSString *path = [(BDSKScriptHookFile *)[scriptHookFiles objectAtIndex:row] path];
	
	if ([NSString isEmptyString:path]) {
		[tableView selectRowIndexes:[NSIndexSet indexSetWithIndex:row] byExtendingSelection:NO];
		[self addRemoveScriptHook:nil];
	} else {
		NSURL *url = [NSURL fileURLWithPath:path isDirectory:NO];
		if (url)
			[[NSWorkspace sharedWorkspace] openURL:url];
		else 
			NSBeep();
	}
}

- (void)revealScriptFileInFinder:(id)sender {
    NSInteger row = [tableView clickedRow];
    
    if (row == -1)
        return;
    
    NSString *path = [(BDSKScriptHookFile *)[scriptHookFiles objectAtIndex:row] path];
    if (path)
        [[NSWorkspace sharedWorkspace] selectFile:path inFileViewerRootedAtPath:@""];
}

- (void)removeScriptFile:(id)sender {
    NSInteger row = [tableView clickedRow];
    if (row != -1)
        [[scriptHookFiles objectAtIndex:row] setValue:nil forKey:@"path"];
}

- (void)editNewScriptFile:(id)sender {
    [self editNewScriptFileAtRow:[tableView clickedRow] isJXA:[sender tag]];
}

#pragma mark TableView DataSource methods

- (NSInteger)numberOfRowsInTableView:(NSTableView *)tv{
    return 0;
}

- (id)tableView:(NSTableView *)tv objectValueForTableColumn:(NSTableColumn *)tableColumn row:(NSInteger)row{
    return nil;
}

- (NSDragOperation)tableView:(NSTableView*)tv validateDrop:(id <NSDraggingInfo>)info proposedRow:(NSInteger)row proposedDropOperation:(NSTableViewDropOperation)op{
    NSPasteboard *pboard = [info draggingPasteboard];
    NSArray *types = @[@"com.apple.applescript.script", @"com.apple.applescript.text", @"com.apple.applescript.script-bundle"];
    if ([pboard canReadFileURLOfTypes:types] && row >= 0 && row < [tableView numberOfRows]) {
        [tableView setDropRow:row dropOperation:NSTableViewDropOn];
        return NSDragOperationEvery;
    }
    return NSDragOperationNone;
}

- (BOOL)tableView:(NSTableView*)tv acceptDrop:(id <NSDraggingInfo>)info row:(NSInteger)row dropOperation:(NSTableViewDropOperation)op{
    NSPasteboard *pboard = [info draggingPasteboard];
    NSArray *types = @[@"com.apple.applescript.script", @"com.apple.applescript.text", @"com.apple.applescript.script-bundle"];
    NSArray *fileURLs = [pboard readFileURLsOfTypes:types];
    if ([fileURLs count] > 0) {
        [(BDSKScriptHookFile *)[scriptHookFiles objectAtIndex:row] setPath:[[fileURLs firstObject] path]];
        return YES;
    }
    return NO;
}

#pragma mark TableView Delegate methods

- (NSView *)tableView:(NSTableView *)tv viewForTableColumn:(NSTableColumn *)tableColumn row:(NSInteger)row {
    return [tv makeViewWithIdentifier:[tableColumn identifier] owner:self];
}

- (void)tableViewSelectionDidChange:(NSNotification *)aNotification{
    NSInteger row = [tableView selectedRow];
    [addRemoveButton setEnabled:(row != -1) forSegment:0];
    [addRemoveButton setEnabled:(row != -1) forSegment:1];
}

- (void)tableView:(NSTableView *)tv deleteRowsWithIndexes:(NSIndexSet *)rowIndexes {
    [[scriptHookFiles objectsAtIndexes:rowIndexes] setValue:nil forKey:@"path"];
}

#pragma mark Menu delegate

- (void)menuNeedsUpdate:(NSMenu *)menu {
    if (menu == [tableView menu]) {
        NSInteger row = [tableView clickedRow];
        [menu removeAllItems];
        if (row != -1) {
            BDSKScriptHookFile *file = [scriptHookFiles objectAtIndex:row];
            NSString *path = [file path];
            NSMenuItem *item;
            if (path) {
                item = [menu addItemWithTitle:[NSLocalizedString(@"Edit", @"Menu item title") stringByAppendingEllipsis] action:@selector(showOrChooseScriptFile:) keyEquivalent:@""];
                [item setTarget:self];
                item = [menu addItemWithTitle:NSLocalizedString(@"Reveal in Finder", @"Menu item title") action:@selector(revealScriptFileInFinder:) keyEquivalent:@""];
                [item setTarget:self];
                item = [menu addItemWithTitle:NSLocalizedString(@"Remove", @"Menu item title") action:@selector(removeScriptFile:) keyEquivalent:@""];
                [item setTarget:self];
            } else {
                item = [menu addItemWithTitle:[NSLocalizedString(@"Choose File", @"Menu item title") stringByAppendingEllipsis] action:@selector(showOrChooseScriptFile:) keyEquivalent:@""];
                [item setTarget:self];
                item = [menu addItemWithTitle:[NSLocalizedString(@"Edit New AppleScript File", @"Menu item title") stringByAppendingEllipsis] action:@selector(editNewScriptFile:) keyEquivalent:@""];
                [item setTarget:self];
                [item setTag:0];
                item = [menu addItemWithTitle:[NSLocalizedString(@"Edit New JXA File", @"Menu item title") stringByAppendingEllipsis] action:@selector(editNewScriptFile:) keyEquivalent:@""];
                [item setTarget:self];
                [item setTag:1];
            }
        }
    }
}

@end


@implementation BDSKScriptHookFile

@synthesize name;
@dynamic localizedName, path, icon, toolTip;

+ (NSSet *)keyPathsForValuesAffectingValueForKey:(NSString *)key {
    NSSet *keyPaths = [super keyPathsForValuesAffectingValueForKey:key];
    if ([key isEqualToString:@"abbreviatedPath"] || [key isEqualToString:@"icon"] || [key isEqualToString:@"toolTip"])
        keyPaths = [keyPaths setByAddingObjectsFromSet:[NSSet setWithObjects:@"path", nil]];
    return keyPaths;
}

- (instancetype)initWithName:(NSString *)aName {
    self = [super init];
    if (self) {
        name = aName;
    }
    return self;
}

- (NSString *)localizedName {
    return [[NSBundle mainBundle] localizedStringForKey:name value:@"" table:@"ScriptHooks"];
}

- (NSString *)path {
    return [[[NSUserDefaults standardUserDefaults] dictionaryForKey:BDSKScriptHooksKey] objectForKey:name];
}

- (void)setPath:(NSString *)path {
    NSUserDefaults *sud = [NSUserDefaults standardUserDefaults];
    NSMutableDictionary *dict = [NSMutableDictionary dictionaryWithDictionary:[sud dictionaryForKey:BDSKScriptHooksKey]];
    [dict setValue:path forKey:name];
    [sud setObject:dict forKey:BDSKScriptHooksKey];
}

- (NSString *)abbreviatedPath {
    return [[self path] stringByAbbreviatingWithTildeInPath];
}

- (NSImage *)icon {
    NSImage *icon = nil;
    NSString *path = [self path];
    if (path && [[NSFileManager defaultManager] fileExistsAtPath:path])
        icon = [[NSWorkspace sharedWorkspace] iconForFile:path];
    return icon;
}

- (NSString *)toolTip {
    NSString *path = [self path];
    if ([NSString isEmptyString:path])
        return NSLocalizedString(@"No script hook associated with this action. Doubleclick or use the \"+\" button to add one.", @"Tooltip message");
    return path;
}

@end
