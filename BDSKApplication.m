//
//  BDSKApplication.m
//  Bibdesk
//
//  Created by Christiaan Hofman on 10/26/06.
/*
 This software is Copyright (c) 2006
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

#import "BDSKApplication.h"
#import "BibDocument.h"
#import "BDSKStringConstants.h"
#import "NSURL_BDSKExtensions.h"
#import "BDSKMacroResolver.h"
#import "BDSKMacroResolver+Scripting.h"
#import "BDSKFontManager.h"


@implementation BDSKApplication

@dynamic delegate;

// I don't know where else to do this
// the documentation says applicationWillFinishLaunching:, but that comes too late
- (instancetype)init {
    self = [super init];
    [NSFontManager setFontManagerFactory:[BDSKFontManager class]];
    return self;
}

- (IBAction)terminate:(id)sender {
    NSArray *docs = [self orderedDocuments];
    NSMutableArray *array = [NSMutableArray arrayWithCapacity:[docs count]];
    for (NSDocument *doc in docs){
        NSURL *fileURL = [doc fileURL];
        NSData *data = [fileURL bookmarkDataWithOptions:0 includingResourceValuesForKeys:nil relativeToURL:nil error:NULL];
        [array addObject:[NSDictionary dictionaryWithObjectsAndKeys:[fileURL path], @"fileName", data, @"bookmark", nil]];
    }
    [[NSUserDefaults standardUserDefaults] setObject:array forKey:BDSKLastOpenFileNamesKey];
    
    [super terminate:sender];
}

- (void)relaunch {
    NSString *relaunchPath = [[[NSBundle mainBundle] URLForAuxiliaryExecutable:@"relaunch"] path];
    if ([[NSFileManager defaultManager] isExecutableFileAtPath:relaunchPath] == NO) {
        NSBeep();
        return;
    }
    NSString *pid = [NSString stringWithFormat:@"%d", [[NSProcessInfo processInfo] processIdentifier]];
    NSString *bundlePath = [[NSBundle mainBundle] bundlePath];
    if ([[self delegate] respondsToSelector:@selector(applicationWillRelaunch:)])
        [[self delegate] applicationWillRelaunch:self];
    [NSTask launchedTaskWithLaunchPath:relaunchPath arguments:@[pid, bundlePath]];
    [self terminate:self];
}

- (void)sendEvent:(NSEvent *)event {
    [super sendEvent:event];
    if ([event type] == NSEventTypeFlagsChanged)
        [[NSNotificationCenter defaultCenter] postNotificationName:BDSKFlagsChangedNotification object:self];
}

- (void)reorganizeWindowsItem:(NSWindow *)aWindow {
    NSMenu *windowsMenu = [self windowsMenu];
    NSInteger nItems = [windowsMenu numberOfItems];
    NSInteger i = nItems;
    NSMutableArray *mainItems = [NSMutableArray array];
    NSMutableArray *auxItems = [NSMutableArray array];
    NSMutableArray *toSort = nil;
    NSMapTable *subItems = [NSMapTable strongToStrongObjectsMapTable];
    NSMenuItem *item;
    
    while (i-- > 0) {
        item = [windowsMenu itemAtIndex:i];
        if ([item isSeparatorItem] || [item action] != @selector(makeKeyAndOrderFront:)) break;
        
        NSWindow *window = [item target];
        NSWindowController *wc = [window windowController];
        NSDocument *doc = [wc document];
        NSMutableArray *items = nil;
        
        if (doc == nil) {
            items = auxItems;
        } else if ([wc isEqual:[[doc windowControllers] firstObject]]) {
            items = mainItems;
        } else {
            items = [subItems objectForKey:doc];
            if (items == nil) {
                items = [NSMutableArray array];
                [subItems setObject:items forKey:doc];
            }
            [item setIndentationLevel:1];
        }
        if (window == aWindow)
            toSort = items;
        [items insertObject:item atIndex:0];
        [windowsMenu removeItemAtIndex:i];
    }
    
    if ([toSort count] > 1)
        [toSort sortUsingDescriptors:@[[[NSSortDescriptor alloc] initWithKey:@"title" ascending:YES selector:@selector(caseInsensitiveCompare:)]]];
    
    for (NSMenuItem *anItem in mainItems) {
        [windowsMenu addItem:anItem];
        NSDocument *doc = [[[anItem target] windowController] document];
        NSArray *subArray = [subItems objectForKey:doc];
        if ([subArray count]) {
            for (NSMenuItem *subItem in subArray)
                [windowsMenu addItem:subItem];
        }
        [subItems removeObjectForKey:doc];
    }
    
    if ([subItems count]) {
        for (NSDocument *doc in subItems) {
            for (NSMenuItem *anItem in [subItems objectForKey:doc])
                [windowsMenu addItem:anItem];
        }
    }
    
    for (NSMenuItem *anItem in auxItems)
        [windowsMenu addItem:anItem];
}

- (void)addWindowsItem:(NSWindow *)aWindow title:(NSString *)aString filename:(BOOL)isFilename {
    [super addWindowsItem:aWindow title:aString filename:isFilename];
    
    [self reorganizeWindowsItem:aWindow];
}

- (void)changeWindowsItem:(NSWindow *)aWindow title:(NSString *)aString filename:(BOOL)isFilename {
    [super changeWindowsItem:aWindow title:aString filename:isFilename];
    
    [self reorganizeWindowsItem:aWindow];
}

- (void)removeWindowsItem:(NSWindow *)aWindow {
    [super removeWindowsItem:aWindow];
    
    NSMenu *windowsMenu = [self windowsMenu];
    NSInteger idx = [windowsMenu numberOfItems];
    BOOL wasSeparator = YES;
    
    while (idx--) {
        if ([[windowsMenu itemAtIndex:idx] isSeparatorItem] == NO)
            wasSeparator = NO;
        else if (wasSeparator)
            [windowsMenu removeItemAtIndex:idx];
        else
            wasSeparator = YES;
    }
}

#pragma mark Scripting support

- (NSArray *)orderedDocuments {
    NSMutableArray *orderedDocuments = [[super orderedDocuments] mutableCopy];
    NSInteger i = [orderedDocuments count];
    
    while (i--)
        if ([[orderedDocuments objectAtIndex:i] isKindOfClass:[BibDocument class]] == NO)
            [orderedDocuments removeObjectAtIndex:i];
    
    return orderedDocuments;
}

#pragma mark Template support

- (NSDate *)date { return [NSDate date]; }

- (NSString *)userName { return NSUserName(); }

- (NSString *)fullUserName { return NSFullUserName(); }

- (NSArray *)macros { return [[BDSKMacroResolver defaultMacroResolver] macros]; }

@end
