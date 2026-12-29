//
//  BDSKScriptMenu.m
//  Bibdesk
//
//  Created by Christiaan Hofman on 30/10/05.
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

#import "BDSKScriptMenu.h"
#import "NSWorkspace_BDSKExtensions.h"
#import "NSMenu_BDSKExtensions.h"
#import "NSString_BDSKExtensions.h"
#import "BDSKTask.h"
#import "NSFileManager_BDSKExtensions.h"
#import "NSCharacterSet_BDSKExtensions.h"

#define SCRIPTS_MENU_TITLE  @"Scripts"
#define SCRIPTS_FOLDER_NAME @"Scripts"
#define FILENAME_KEY        @"filename"
#define TITLE_KEY           @"title"
#define CONTENT_KEY         @"content"

#define BDSKScriptMenuDisabledKey @"BDSKScriptMenuDisabled"

static char BDSKScriptMenuDefaultsObservationContext;

@interface BDSKScriptMenuController : NSObject <NSMenuDelegate> {
    NSMenu *scriptMenu;
    FSEventStreamRef streamRef;
    NSArray *scriptFolders;
    NSArray *sortDescriptors;
    BOOL menuNeedsUpdate;
}

@property (class, nonatomic, readonly) BDSKScriptMenuController *sharedController;

@property (nonatomic, readonly) NSMenu *scriptMenu;

@property (nonatomic) BOOL menuNeedsUpdate;

- (void)executeScript:(id)sender;
- (void)openScript:(id)sender;

@end


@implementation BDSKScriptMenuController

@synthesize scriptMenu, menuNeedsUpdate;

+ (BDSKScriptMenuController *)sharedController {
    static BDSKScriptMenuController *sharedController = nil;
    if (sharedController == nil)
        sharedController = [[self alloc] init];
    return sharedController;
}

static NSArray *scriptFolderPaths() {
    NSString *appSupportDirectory = [[NSBundle mainBundle] objectForInfoDictionaryKey:(__bridge NSString *)kCFBundleNameKey];
    
    NSMutableArray *paths = [NSMutableArray array];
    for (NSString *library in NSSearchPathForDirectoriesInDomains(NSApplicationSupportDirectory, NSAllDomainsMask, YES))
        [paths addObject:[[library stringByAppendingPathComponent:appSupportDirectory] stringByAppendingPathComponent:SCRIPTS_FOLDER_NAME]];
    
    return paths;
}

static void fsevents_callback(FSEventStreamRef streamRef, void *clientCallBackInfo, int numEvents, const char *const eventPaths[], const FSEventStreamEventFlags *eventMasks, const uint64_t *eventIDs) {
    [(__bridge id)clientCallBackInfo setMenuNeedsUpdate:YES];
}

- (void)handleApplicationWillTerminateNotification:(NSNotification *)notification {
    if (streamRef) {
        FSEventStreamStop(streamRef);
        FSEventStreamInvalidate(streamRef);
        FSEventStreamRelease(streamRef);
        streamRef = NULL;
    }
    [scriptMenu setDelegate:nil];
}

- (instancetype)init {
    self = [super init];
    if (self) {
        if ([[NSUserDefaults standardUserDefaults] boolForKey:BDSKScriptMenuDisabledKey] == NO) {
            NSFileManager *fm = [NSFileManager defaultManager];
            NSMutableArray *folders = [NSMutableArray array];
            BOOL isDir;
            
            for (NSString *folder in scriptFolderPaths()) {
                if ([fm fileExistsAtPath:folder isDirectory:&isDir] && isDir)
                    [folders addObject:folder];
            }
            
            scriptMenu = [[NSMenu alloc] initWithTitle:SCRIPTS_MENU_TITLE];
            NSMenuItem *scriptItem = [[NSMenuItem alloc] initWithTitle:SCRIPTS_MENU_TITLE action:NULL keyEquivalent:@""];
            [[NSImage imageNamed:@"ScriptMenu"] setTemplate:YES];
            [scriptItem setImage:[NSImage imageNamed:@"ScriptMenu"]];
            [scriptItem setSubmenu:scriptMenu];
            NSInteger itemIndex = [[NSApp mainMenu] numberOfItems] - 1;
            if (itemIndex > 0)
                [[NSApp mainMenu] insertItem:scriptItem atIndex:itemIndex];
            
            scriptFolders = [folders copy];
            sortDescriptors = [[NSArray alloc] initWithObjects:[[NSSortDescriptor alloc] initWithKey:FILENAME_KEY ascending:YES selector:@selector(localizedCaseInsensitiveNumericCompare:)], nil];
            
            FSEventStreamContext context = {0, (__bridge void *)self, NULL, NULL, NULL};
            
            if ([scriptFolders count]) {
                streamRef = FSEventStreamCreate(kCFAllocatorDefault,
                                                (FSEventStreamCallback)&fsevents_callback, // callback
                                                &context, // context
                                                (__bridge CFArrayRef)scriptFolders, // pathsToWatch
                                                kFSEventStreamEventIdSinceNow, // sinceWhen
                                                1.0, // latency
                                                kFSEventStreamCreateFlagWatchRoot); // flags
                if (streamRef) {
                    FSEventStreamScheduleWithRunLoop(streamRef, CFRunLoopGetCurrent(), kCFRunLoopDefaultMode);
                    FSEventStreamStart(streamRef);
                    
                    [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(handleApplicationWillTerminateNotification:) name:NSApplicationWillTerminateNotification object:NSApp];
                }
            }
            
            menuNeedsUpdate = YES;
            
            [scriptMenu setDelegate:self];
            
            [[NSUserDefaults standardUserDefaults] addObserver:self forKeyPath:@"NSUserKeyEquivalents" options:0 context:&BDSKScriptMenuDefaultsObservationContext];
        }
    }
    return self;
}    

- (void)observeValueForKeyPath:(NSString *)keyPath ofObject:(id)object change:(NSDictionary<NSKeyValueChangeKey,id> *)change context:(void *)context {
    if (context == &BDSKScriptMenuDefaultsObservationContext)
        [self setMenuNeedsUpdate:YES];
    else
        [super observeValueForKeyPath:keyPath ofObject:object change:change context:context];
}

- (NSArray *)directoryContentsAtPath:(NSString *)path recursionDepth:(NSInteger)recursionDepth
{
	NSMutableArray *fileArray = [NSMutableArray array];
    NSFileManager *fm = [NSFileManager defaultManager];
    NSWorkspace *wm = [NSWorkspace sharedWorkspace];
    
    for (NSString *file in [fm contentsOfDirectoryAtPath:path error:NULL]) {
        NSString *filePath = [path stringByAppendingPathComponent:file];
        NSDictionary *fileAttributes = [fm attributesOfItemAtPath:filePath error:NULL];
        NSString *fileType = [fileAttributes valueForKey:NSFileType];
        BOOL isDir = [fileType isEqualToString:NSFileTypeDirectory];
        NSString *title = [file lastPathComponent];
        NSDictionary *dict = nil;
        
        NSUInteger dashLoc = [title rangeOfString:@"-"].location;
        if (dashLoc != NSNotFound && dashLoc > 0 && [title rangeOfCharacterFromSet:[NSCharacterSet nonDecimalDigitCharacterSet] options:0 range:NSMakeRange(0, dashLoc)].location == NSNotFound)
            title = [title substringFromIndex:dashLoc + 1];
        
        if ([file hasPrefix:@"."]) {
        } else if ([title length] == 0 || [title isEqualToString:@"-"]) {
            dict = [[NSDictionary alloc] initWithObjectsAndKeys:filePath, FILENAME_KEY, nil];
        } else if ([wm isAppleScriptFileAtPath:filePath] || [wm isApplicationAtPath:filePath] || [wm isAutomatorWorkflowAtPath:filePath] || ([fm isExecutableFileAtPath:filePath] && isDir == NO)) {
            static NSSet *scriptExtensions = nil;
            if (scriptExtensions == nil)
                scriptExtensions = [[NSSet alloc] initWithObjects:@"scpt", @"scptd", @"applescript", @"sh", @"csh", @"command", @"py", @"rb", @"pl", @"pm", @"app", @"workflow", nil];
            // why not use displayNameAtPath: or stringByDeletingPathExtension?
            // we want to remove the standard script filetype extension even if they're displayed in Finder
            // but we don't want to truncate a non-extension from a script without a filetype extension.
            // e.g. "Foo.scpt" -> "Foo" but not "Foo 2.5" -> "Foo 2"
            if ([scriptExtensions containsObject:[[title pathExtension] lowercaseString]])
                title = [title stringByDeletingPathExtension];
            dict = [[NSDictionary alloc] initWithObjectsAndKeys:filePath, FILENAME_KEY, title, TITLE_KEY, nil];
        } else if (isDir && [wm isFolderAtPath:filePath] && recursionDepth < 3) {
            // avoid recursing too many times (and creating an excessive number of submenus)
            NSArray *content = [self directoryContentsAtPath:filePath recursionDepth:recursionDepth + 1];
            if ([content count] > 0)
                dict = [[NSDictionary alloc] initWithObjectsAndKeys:filePath, FILENAME_KEY, title, TITLE_KEY, content, CONTENT_KEY, nil];
        }
        if (dict) {
            [fileArray addObject:dict];
        }
    }
    [fileArray sortUsingDescriptors:sortDescriptors];
	
    return fileArray;
}

- (void)updateSubmenu:(NSMenu *)menu withScripts:(NSArray *)scripts;
{        
    // we call this method recursively; if the menu is nil, the stuff we add won't be retained
    NSParameterAssert(menu != nil);
    
    NSDictionary *shortcuts = [[NSUserDefaults standardUserDefaults] dictionaryForKey:@"NSUserKeyEquivalents"];
    
    [menu setAutoenablesItems:NO];
    [menu removeAllItems];
    
    for (NSDictionary *scriptInfo in scripts) {
        NSString *scriptFilename = [scriptInfo objectForKey:FILENAME_KEY];
		NSArray *folderContent = [scriptInfo objectForKey:CONTENT_KEY];
        NSString *scriptName = [scriptInfo objectForKey:TITLE_KEY];
		NSMenuItem *item;
		
		if (scriptName == nil) {
			[menu addItem:[NSMenuItem separatorItem]];
		} else if (folderContent) {
			NSMenu *submenu = [[NSMenu alloc] initWithTitle:scriptName];
			
			item = [[NSMenuItem alloc] initWithTitle:scriptName action:NULL keyEquivalent:@""];
			[item setSubmenu:submenu];
			[menu addItem:item];
			
			[self updateSubmenu:submenu withScripts:folderContent];
		} else {
			NSString *showScriptName = [NSString stringWithFormat:NSLocalizedString(@"Show \"%@\"", @"menu item title"), scriptName];
            
			item = [[NSMenuItem alloc] initWithTitle:scriptName action:@selector(executeScript:) keyEquivalent:@""];
			[item setTarget:self];
			[item setEnabled:YES];
			[item setRepresentedObject:scriptFilename];
			[menu addItem:item];
            if (shortcuts && ([shortcuts objectForKey:scriptName] || [shortcuts objectForKey:[NSString stringWithFormat:@"%CScripts%C%@", 0x1B,0x1B, scriptName]]))
                continue;
			item = [[NSMenuItem alloc] initWithTitle:showScriptName action:@selector(openScript:) keyEquivalent:@""];
			[item setKeyEquivalentModifierMask:NSEventModifierFlagOption];
			[item setTarget:self];
			[item setEnabled:YES];
			[item setRepresentedObject:scriptFilename];
			[item setAlternate:YES];
			[menu addItem:item];
		}
    }
}
        
- (void)menuNeedsUpdate:(NSMenu *)menu
{
    // don't recreate the menu unless the content on disk has actually changed
    if (menuNeedsUpdate) {
        NSMutableArray *scripts = [[NSMutableArray alloc] init];
        
        // walk the subdirectories for each domain
        for (NSString *folder in scriptFolders)
            [scripts addObjectsFromArray:[self directoryContentsAtPath:folder recursionDepth:0]];
        [scripts sortUsingDescriptors:sortDescriptors];
        
        NSMutableArray *defaultScripts = [[self directoryContentsAtPath:[[[NSBundle mainBundle] sharedSupportPath] stringByAppendingPathComponent:@"Scripts"] recursionDepth:0] mutableCopy];
        
        if ([defaultScripts count]) {
            [defaultScripts sortUsingDescriptors:sortDescriptors];
            if ([scripts count])
                [scripts insertObject:@{} atIndex:0];
            [scripts insertObjects:defaultScripts atIndexes:[NSIndexSet indexSetWithIndexesInRange:NSMakeRange(0, [defaultScripts count])]];
        }
        
        [self updateSubmenu:menu withScripts:scripts];        
        
        menuNeedsUpdate = NO;
    }
}

- (void)executeScript:(id)sender;
{
    NSFileManager *fm = [NSFileManager defaultManager];
    NSWorkspace *wm = [NSWorkspace sharedWorkspace];
    NSString *scriptFilename, *scriptName;
    
    scriptFilename = [sender representedObject];
    scriptName = [fm displayNameAtPath:scriptFilename];
    
    if ([wm isAppleScriptFileAtPath:scriptFilename]) {
        NSError *error = nil;
        NSUserAppleScriptTask *script = [[NSUserAppleScriptTask alloc] initWithURL:[NSURL fileURLWithPath:scriptFilename isDirectory:NO] error:&error];
        if (script == nil) {
            dispatch_async(dispatch_get_main_queue(), ^{
                NSAlert *alert = [[NSAlert alloc] init];
                [alert setMessageText:[NSString stringWithFormat:NSLocalizedString(@"The script file '%@' could not be opened.", @"Message in alert dialog when failing to load script"), scriptName]];
                [alert setInformativeText:[NSString stringWithFormat:NSLocalizedString(@"AppleScript reported the following error:\n%@", @"Informative text in alert dialog"), [error localizedDescription]]];
                [alert runModal];
            });
        } else {
            [script executeWithAppleEvent:nil completionHandler:^(NSAppleEventDescriptor *result, NSError *error2){
                if (result == nil && [error2 code] != -128) {
                    dispatch_async(dispatch_get_main_queue(), ^{
                        NSAlert *alert = [[NSAlert alloc] init];
                        [alert setMessageText:[NSString stringWithFormat:NSLocalizedString(@"The script '%@' could not complete.", @"Message in alert dialog when failing to execute script"), scriptName]];
                        [alert setInformativeText:[NSString stringWithFormat:NSLocalizedString(@"AppleScript reported the following error:\n%@", @"Informative text in alert dialog"), [error localizedDescription]]];
                        [alert addButtonWithTitle:NSLocalizedString(@"OK", @"Button title")];
                        [alert addButtonWithTitle:NSLocalizedString(@"Edit Script", @"Button title")];
                        if ([alert runModal] == NSAlertSecondButtonReturn) {
                            [[NSWorkspace sharedWorkspace] openFile:scriptFilename];
                        }
                    });
                }
            }];
        }
    } else if ([wm isApplicationAtPath:scriptFilename]) {
        BOOL result = [wm launchApplication:scriptFilename];
        if (result == NO) {
            NSAlert *alert = [[NSAlert alloc] init];
            [alert setMessageText:[NSString stringWithFormat:NSLocalizedString(@"The application '%@' could not be launched.", @"Message in alert dialog when failing to launch an app"), scriptName]];
            [alert addButtonWithTitle:NSLocalizedString(@"OK", @"Button title")];
            [alert addButtonWithTitle:NSLocalizedString(@"Show", @"Button title")];
            if ([alert runModal] == NSAlertSecondButtonReturn) {
                [wm selectFile:scriptFilename inFileViewerRootedAtPath:@""];
            }
        }
    } else if ([wm isAutomatorWorkflowAtPath:scriptFilename] || [fm isExecutableFileAtPath:scriptFilename]) {
        [[[NSUserScriptTask alloc] initWithURL:[NSURL fileURLWithPath:scriptFilename isDirectory:NO] error:NULL] executeWithCompletionHandler:NULL];
    }
}

- (void)openScript:(id)sender;
{
    NSString *scriptFilename = [sender representedObject];
	NSWorkspace *wm = [NSWorkspace sharedWorkspace];
    
    if ([wm isApplicationAtPath:scriptFilename]) {
        [wm selectFile:scriptFilename inFileViewerRootedAtPath:@""];
    } else if ([scriptFilename hasPrefix:[[NSBundle mainBundle] sharedSupportPath]]) {
        // if it's one of our default scripts, show a temporary copy of the file
        NSFileManager *fm = [NSFileManager defaultManager];
        NSURL *tmpURL = [[fm chewableItemsFolderURL] URLByAppendingPathComponent:[scriptFilename lastPathComponent] isDirectory:NO];
        // if the file already exists, we assume it is already copied
        if ([tmpURL checkResourceIsReachableAndReturnError:NULL] == NO)
            [fm copyItemAtURL:[NSURL fileURLWithPath:scriptFilename isDirectory:NO] toURL:tmpURL error:NULL];
        [wm openFile:[tmpURL path]];
    } else {
        [wm openFile:scriptFilename];
    }
}

@end


@implementation NSApplication (BDSKScriptMenu)

- (NSMenu *)scriptMenu {
    return [[BDSKScriptMenuController sharedController] scriptMenu];
}

@end
