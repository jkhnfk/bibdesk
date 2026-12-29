//
//  NSMenu_BDSKExtensions.m
//  Bibdesk
//
//  Created by Adam Maxwell on 07/09/06.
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

#import "NSMenu_BDSKExtensions.h"
#import "NSString_BDSKExtensions.h"
#import "NSURL_BDSKExtensions.h"
#import "NSWorkspace_BDSKExtensions.h"
#import "NSFileManager_BDSKExtensions.h"
#import "NSArray_BDSKExtensions.h"
#import "BDSKVersionNumber.h"
#import "NSImage_BDSKExtensions.h"

#define BDSKMenuTargetURL @"BDSKMenuTargetURL"
#define BDSKMenuApplicationURL @"BDSKMenuApplicationURL"
#define BDSKMenuSearchString @"BDSKMenuSearchString"

@interface BDSKOpenWithMenuController : NSObject <NSMenuDelegate>
+ (id)sharedInstance;
@end

@implementation NSMenu (BDSKExtensions)

- (NSMenuItem *)itemWithAction:(SEL)action {
    NSUInteger i = [self numberOfItems];
    while (i--) {
        NSMenuItem *item = [self itemAtIndex:i];
        if ([item action] == action)
            return item;
    }
    return nil;
}

- (NSMenuItem *)supermenuItem {
    NSMenu *menu = [self supermenu];
    if (menu == nil)
        return nil;
    NSInteger i = [menu indexOfItemWithSubmenu:self];
    if (i == -1)
        return nil;
    return [menu itemAtIndex:i];
}

- (void)addItemsFromMenu:(NSMenu *)other;
{
    for (NSMenuItem *otherItem in [other itemArray]) {
        NSMenuItem *anItem = [otherItem copy];
        if ([[otherItem view] respondsToSelector:@selector(target)])
            [(id)[anItem view] setTarget:[(id)[otherItem view] target]];
        if ([otherItem submenu])
            [[anItem submenu] setDelegate:[[otherItem submenu] delegate]];
        [self addItem:anItem];
    }
}

- (NSMenuItem *)insertItemWithTitle:(NSString *)itemTitle submenu:(NSMenu *)submenu atIndex:(NSUInteger)idx;
{
    NSMenuItem *item = [[NSMenuItem alloc] initWithTitle:itemTitle action:NULL keyEquivalent:@""];
    [item setSubmenu:submenu];
    [self insertItem:item atIndex:idx];
    return item;
}

- (NSMenuItem *)addItemWithTitle:(NSString *)itemTitle submenu:(NSMenu *)submenu;
{
    return [self insertItemWithTitle:itemTitle submenu:submenu atIndex:[self numberOfItems]];
}

- (NSMenuItem *)insertItemWithTitle:(NSString *)itemTitle submenuTitle:(NSString *)submenuTitle submenuDelegate:(id)delegate atIndex:(NSUInteger)idx;
{
    NSMenuItem *item = [[NSMenuItem alloc] initWithTitle:itemTitle action:NULL keyEquivalent:@""];
    NSMenu *submenu = [[NSMenu alloc] initWithTitle:submenuTitle];
    [submenu setDelegate:delegate];
    [item setSubmenu:submenu];
    [self insertItem:item atIndex:idx];
    return item;
}

- (NSMenuItem *)addItemWithTitle:(NSString *)itemTitle submenuTitle:(NSString *)submenuTitle submenuDelegate:(id)delegate;
{
    return [self insertItemWithTitle:itemTitle submenuTitle:submenuTitle submenuDelegate:delegate atIndex:[self numberOfItems]];
}

- (NSMenuItem *)insertItemWithTitle:(NSString *)itemTitle andSubmenuOfApplicationsForURL:(NSURL *)theURL atIndex:(NSUInteger)idx;
{
    return [self insertItemWithTitle:itemTitle andSubmenuOfApplicationsForURL:theURL searchString:nil atIndex:idx];
}

- (NSMenuItem *)insertItemWithTitle:(NSString *)itemTitle andSubmenuOfApplicationsForURL:(NSURL *)theURL searchString:(NSString *)searchString atIndex:(NSUInteger)idx;
{
    NSMenuItem *openWithItem = nil;
    if (theURL == nil) {
        // just return an empty item
        openWithItem = [self insertItemWithTitle:itemTitle action:NULL keyEquivalent:@"" atIndex:idx];
    } else {
        openWithItem = [self insertItemWithTitle:itemTitle submenuTitle:@"" submenuDelegate:[BDSKOpenWithMenuController sharedInstance] atIndex:idx];
        // add a dumm choose... item with the URL, the real items will be generated
        NSDictionary *representedObject = [[NSDictionary alloc] initWithObjectsAndKeys:theURL, BDSKMenuTargetURL, searchString, BDSKMenuSearchString, nil];
        NSMenuItem *item = [[openWithItem submenu] addItemWithTitle:@"" action:NULL keyEquivalent:@""];
        [item setRepresentedObject:representedObject];
    }
    return openWithItem;
}

- (NSMenuItem *)addItemWithTitle:(NSString *)itemTitle andSubmenuOfApplicationsForURL:(NSURL *)theURL;
{
    return [self insertItemWithTitle:itemTitle andSubmenuOfApplicationsForURL:theURL atIndex:[self numberOfItems]];
}

@end

#pragma mark -

/* Private singleton to act as target for the "Open With..." menu item, or run a modal panel to choose a different application.
*/

@implementation BDSKOpenWithMenuController

static id sharedOpenWithController = nil;

+ (id)sharedInstance
{
    if (sharedOpenWithController == nil)
        sharedOpenWithController = [[self alloc] init];
    return sharedOpenWithController;
}

- (id)copyWithZone:(NSZone *)zone{ return self; }

- (instancetype)initWithCoder:(NSCoder *)decoder {
    self = nil;
    return sharedOpenWithController;
}

- (instancetype)init {
    BDSKPRECONDITION(sharedOpenWithController == nil);
    return [super init];
}

- (void)chooseApplicationToOpenURL:(NSURL *)aURL withSearchString:(NSString *)searchString;
{
    NSOpenPanel *openPanel = [NSOpenPanel openPanel];
    [openPanel setCanChooseDirectories:NO];
    [openPanel setAllowsMultipleSelection:NO];
    [openPanel setPrompt:NSLocalizedString(@"Choose Viewer", @"Prompt for Choose panel")];
    [openPanel setDirectoryURL:[[NSFileManager defaultManager] applicationsDirectoryURL]];
    [openPanel setAllowedFileTypes:@[(__bridge NSString *)kUTTypeApplicationBundle]];
    
    NSInteger rv = [openPanel runModal];
    if(NSModalResponseOK == rv)
        [[NSWorkspace sharedWorkspace] openURL:aURL withApplicationURL:[[openPanel URLs] firstObject] andSearchString:searchString];
}

// action for opening a file with a specific application
- (void)openURLWithApplication:(id)sender;
{
    NSURL *applicationURL = [[sender representedObject] valueForKey:BDSKMenuApplicationURL];
    NSURL *targetURL = [[sender representedObject] valueForKey:BDSKMenuTargetURL];
    NSString *searchString = [[sender representedObject] valueForKey:BDSKMenuSearchString];

    if(nil == applicationURL)
        [self chooseApplicationToOpenURL:targetURL withSearchString:searchString];
    else if([[NSWorkspace sharedWorkspace] openURL:targetURL withApplicationURL:applicationURL andSearchString:searchString] == NO)
        NSBeep();
}

static BOOL fileIsInApplicationsOrSystem(NSURL *fileURL)
{
    NSCParameterAssert([fileURL isFileURL]);    
    NSURLRelationship relationship;
    if ([[NSFileManager defaultManager] getRelationship:&relationship ofDirectory:NSAllApplicationsDirectory inDomain:0 toItemAtURL:fileURL error:NULL])
            return relationship == NSURLRelationshipContains;
    FSRef fileRef;
    Boolean result = false;
#pragma clang diagnostic push
#pragma clang diagnostic ignored "-Wdeprecated-declarations"
    if (CFURLGetFSRef((__bridge CFURLRef)fileURL, &fileRef)) {
        FSDetermineIfRefIsEnclosedByFolder(0, kApplicationsFolderType, &fileRef, &result);
        if (result == false)
            FSDetermineIfRefIsEnclosedByFolder(0, kSystemFolderType, &fileRef, &result);
    }
#pragma clang diagnostic pop
    return result;
}

static inline NSString *displayNameForURL(NSURL *appURL) {
    return [[[NSFileManager defaultManager] displayNameAtPath:[appURL path]] stringByDeletingPathExtension];
}

static inline NSArray *copyUniqueVersionedNamesAndURLsForURLsInRange(NSArray *appURLs, NSRange range, NSURL *defaultAppURL) {
    NSMutableArray *uniqueNamesAndURLs = [[NSMutableArray alloc] init];
    NSUInteger i;
    
    if (range.length > 1) {
        NSMutableSet *versionStrings = [[NSMutableSet alloc] init];
        
        for (i = range.location; i < NSMaxRange(range); i++) {
            NSURL *appURL = [appURLs objectAtIndex:i];
            NSDictionary *appInfo = [[NSBundle bundleWithURL:appURL] infoDictionary];
            NSString *versionString = [appInfo objectForKey:@"CFBundleVersion"];
            NSString *shortVersionString = [appInfo objectForKey:@"CFBundleShortVersionString"];
            if (versionString == nil)
                versionString = shortVersionString;
            if (shortVersionString == nil)
                shortVersionString = versionString;
            // we always include the default app and any version in Applications or System
            BOOL isDefault = [defaultAppURL isEqual:appURL];
            BOOL isPreferred = isDefault || fileIsInApplicationsOrSystem(appURL);
            if (isPreferred) {
                // if it's preferred, remove any alternative
                NSUInteger idx = [[uniqueNamesAndURLs valueForKey:@"versionString"] indexOfObject:versionString];
                if (idx != NSNotFound) {
                    NSURL *altURL = [[uniqueNamesAndURLs objectAtIndex:idx] objectForKey:@"appURL"];
                    BOOL altIsInApplications = fileIsInApplicationsOrSystem(altURL);
                    if ([defaultAppURL isEqual:altURL] == NO && altIsInApplications == NO)
                        [uniqueNamesAndURLs removeObjectAtIndex:idx];
                    else if (isDefault == NO && altIsInApplications)
                        isPreferred = NO;
                }
            }
            if ([versionStrings containsObject:versionString ?: (id)[NSNull null]] == NO || isPreferred) {
                BDSKVersionNumber *versionNumber = versionString ? [[BDSKVersionNumber alloc] initWithVersionString:versionString] : nil;
                NSDictionary *dict = [[NSDictionary alloc] initWithObjectsAndKeys:appURL, @"appURL", versionString, @"versionString", shortVersionString, @"shortVersionString", versionNumber, @"versionNumber", nil];
                [versionStrings addObject:versionString ?: (id)[NSNull null]];
                [uniqueNamesAndURLs addObject:dict];
            }
        }
        
        NSSortDescriptor *sort = [[NSSortDescriptor alloc] initWithKey:@"versionNumber" ascending:NO selector:@selector(compare:)];
        [uniqueNamesAndURLs sortUsingDescriptors:@[sort]];
    } else if (range.length == 1) {
        NSDictionary *dict = [[NSDictionary alloc] initWithObjectsAndKeys:[appURLs objectAtIndex:range.location], @"appURL", nil];
        [uniqueNamesAndURLs addObject:dict];
    }
    
    return uniqueNamesAndURLs;
}

- (void)replaceAllItemsInMenu:(NSMenu *)menu withApplicationsForURL:(NSURL *)aURL searchString:(NSString *)searchString;
{    
    NSMenuItem *item;
    
    NSWorkspace *workspace = [NSWorkspace sharedWorkspace];
    NSArray *appURLs = [workspace editorAndViewerURLsForURL:aURL];
    NSURL *defaultAppURL = [workspace URLForApplicationToOpenURL:aURL];
    NSArray *namesAndURLs;
    NSURL *appURL;
    NSString *appName;
    NSString *menuTitle;
    NSString *version;
    NSDictionary *dict;
    NSUInteger i, j, subCount, count = [appURLs count];
    
    [menu removeAllItems];
    
    for (i = 0; i < count; i++) {
        appURL = [appURLs objectAtIndex:i];
        appName = displayNameForURL(appURL);
        
        j = i + 1;
        while (j < count && [displayNameForURL([appURLs objectAtIndex:j]) isEqualToString:appName]) j++;
        namesAndURLs = copyUniqueVersionedNamesAndURLsForURLsInRange(appURLs, NSMakeRange(i, j - i), defaultAppURL);
        i = j - 1;
        
        subCount = [namesAndURLs count];
        for (j = 0; j < subCount; j++) {
            dict = [namesAndURLs objectAtIndex:j];
            appURL = [dict objectForKey:@"appURL"];
            menuTitle = appName;
            if ([appURL isEqual:defaultAppURL])
                menuTitle = [menuTitle stringByAppendingString:NSLocalizedString(@" (Default)", @"Menu item title, Need a single leading space")];
            if (subCount > 1 && (version = [dict objectForKey:@"shortVersionString"]))
                menuTitle = [menuTitle stringByAppendingFormat:@" (%@)", version];
            item = [[NSMenuItem alloc] initWithTitle:menuTitle action:@selector(openURLWithApplication:) keyEquivalent:@""];
            [item setTarget:self];
            
            dict = [[NSDictionary alloc] initWithObjectsAndKeys:aURL, BDSKMenuTargetURL, appURL, BDSKMenuApplicationURL, searchString, BDSKMenuSearchString, nil];
            [item setRepresentedObject:dict];
            
            // use NSWorkspace to get an image; using [NSImage imageForURL:] doesn't work for some reason
            [item setImageAndSize:[workspace iconForFile:[appURL path]]];
            if ([appURL isEqual:defaultAppURL]) {
                [menu insertItem:[NSMenuItem separatorItem] atIndex:0];
                [menu insertItem:item atIndex:0];
            } else {
                [menu addItem:item];
            }
        }
    }
    
    count = [menu numberOfItems];
    if (count > 0 && [[menu itemAtIndex:count - 1] isSeparatorItem] == NO)
        [menu addItem:[NSMenuItem separatorItem]];
    
    item = [[NSMenuItem alloc] initWithTitle:[NSLocalizedString(@"Choose", @"Menu item title") stringByAppendingEllipsis] action:@selector(openURLWithApplication:) keyEquivalent:@""];        
    [item setTarget:self];
    
    dict = [[NSDictionary alloc] initWithObjectsAndKeys:aURL, BDSKMenuTargetURL, nil];
    [item setRepresentedObject:dict];
    
    [menu addItem:item];
}

- (void)menuNeedsUpdate:(NSMenu *)menu{
    BDSKASSERT([menu numberOfItems] > 0);
    NSDictionary *dict = [[[menu itemArray] lastObject] representedObject];
    NSURL *theURL = [dict valueForKey:BDSKMenuTargetURL];
    NSString *searchString = [dict valueForKey:BDSKMenuSearchString ];
    BDSKASSERT(theURL != nil);
    if(theURL != nil)
        [self replaceAllItemsInMenu:menu withApplicationsForURL:theURL searchString:searchString];
}

// this is needed to prevent the menu from being updated just to look for key equivalents, 
// which would lead to considerable slowdown of key events
- (BOOL)menuHasKeyEquivalent:(NSMenu *)menu forEvent:(NSEvent *)event target:(id *)target action:(SEL *)action{
    return NO;
}
 
- (BOOL)validateMenuItem:(NSMenuItem*)menuItem{
    if ([menuItem action] == @selector(openURLWithApplication:)) {
        NSURL *theURL = [[menuItem representedObject] valueForKey:BDSKMenuTargetURL];
        if([theURL isFileURL])
            theURL = [theURL fileURLByStrictlyResolvingAliases];
        return (theURL == nil ? NO : YES);
    }
    return YES;
}

@end

@implementation NSMenuItem (BDSKImageExtensions)

- (void)setImageAndSize:(NSImage *)image;
{
    NSLayoutManager *layoutManager = [[NSLayoutManager alloc] init];
    [layoutManager setTypesetterBehavior:NSTypesetterBehavior_10_4];
    CGFloat lineHeight = [layoutManager defaultLineHeightForFont:[NSFont menuFontOfSize:0]];
    NSSize dstSize = { lineHeight, lineHeight };
    NSSize srcSize = [image size];
    if (NSEqualSizes(srcSize, dstSize)) {
        [self setImage:image];
    } else {
        NSImage *newImage = [[NSImage alloc] initBitmapWithSize:dstSize drawingHandler:^(NSRect rect){
            [image drawInRect:rect fromRect:NSZeroRect operation:NSCompositingOperationCopy fraction:1.0];
        }];
        [self setImage:newImage];
    }
}
        
@end
