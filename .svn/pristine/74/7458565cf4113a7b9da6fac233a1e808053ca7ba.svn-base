//
//  NSWorkspace_BDSKExtensions.m
//  Bibdesk
//
//  Created by Adam Maxwell on 10/27/05.
/*
 This software is Copyright (c) 2005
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

#import "NSWorkspace_BDSKExtensions.h"
#import <Carbon/Carbon.h>
#import "NSAppleEventDescriptor_BDSKExtensions.h"
#import "NSString_BDSKExtensions.h"
#import "BDSKStringConstants.h"

#define BDSKDefaultBrowserKey @"BDSKDefaultBrowserKey"

@implementation NSWorkspace (BDSKExtensions)

- (BOOL)openURLs:(NSArray *)fileURLs withSearchString:(NSString *)searchString
{
    BOOL success = YES;
    
    if ([NSString isEmptyString:searchString]) {
        for (NSURL *url in fileURLs) {
            if (NO == [self openURLWithDefaultApp:url])
                success = NO;
        }
        return success;
    }
    
    NSMutableDictionary *urlsForApps = [NSMutableDictionary dictionary];
    NSURL *appURL;
    NSDictionary *defaultViewers = [[NSUserDefaults standardUserDefaults] dictionaryForKey:BDSKDefaultViewersKey];
    
    for (NSURL *url in fileURLs) {
        if ([url isEqual:[NSNull null]]) continue;
        // Find the application that should open this file
        NSString *extension = [[url pathExtension] lowercaseString];
        NSString *appID = [defaultViewers objectForKey:extension];
        appURL = appID ? [self URLForApplicationWithBundleIdentifier:appID] : nil;
        if (appURL == nil) {
            if ((appURL = [self URLForApplicationToOpenURL:url]))
                appID = [[NSBundle bundleWithURL:appURL] bundleIdentifier];
        }
        if (appID == nil)
            appID = @"";
        NSMutableArray *urls = [urlsForApps objectForKey:appID];
        if (urls == nil) {
            urls = [NSMutableArray array];
            [urlsForApps setObject:urls forKey:appID];
        }
        [urls addObject:url];
    }
    
    for (NSString *appID in urlsForApps) {
        NSArray *urls = [urlsForApps objectForKey:appID];
        BOOL didOpen = NO;
        
        if ([appID isEqualToString:@""] == NO) {
            // Create the odoc Apple event
            NSAppleEventDescriptor *openEvent = [NSAppleEventDescriptor appleEventWithEventClass:kCoreEventClass eventID:kAEOpenDocuments targetDescriptor:nil returnID:kAutoGenerateReturnID transactionID:kAnyTransactionID];
            NSAppleEventDescriptor *fileListDesc = [NSAppleEventDescriptor listDescriptor];
            NSInteger i = 0;
            for (NSURL *url in urls)
                [fileListDesc insertDescriptor:[NSAppleEventDescriptor descriptorWithFileURL:url] atIndex:++i];
            [openEvent setParamDescriptor:fileListDesc forKeyword:keyDirectObject];
            [openEvent setParamDescriptor:[NSAppleEventDescriptor descriptorWithString:searchString] forKeyword:keyAESearchText];
            
            NSRunningApplication *runningApp = [[NSRunningApplication runningApplicationsWithBundleIdentifier:appID] firstObject];
            if (runningApp) {
                pid_t pid = [runningApp processIdentifier];
                [openEvent setAttributeDescriptor:[NSAppleEventDescriptor descriptorWithDescriptorType:typeKernelProcessID bytes:&pid length:sizeof(pid)] forKeyword:keyAddressAttr];
                [runningApp activateWithOptions:0];
                if (noErr == AESendMessage([openEvent aeDesc], NULL, kAENoReply, kAEDefaultTimeout))
                    didOpen = YES;
            } else if ((appURL = [self URLForApplicationWithBundleIdentifier:appID])) {
                NSDictionary *config = [NSDictionary dictionaryWithObjectsAndKeys:openEvent, NSWorkspaceLaunchConfigurationAppleEvent, nil];
                runningApp = [self launchApplicationAtURL:appURL options:NSWorkspaceLaunchDefault configuration:config error:NULL];
                didOpen = runningApp != nil;
            }
        }
        
        if (didOpen == NO) {
            // handle the case where somehow we are still not able to open
            didOpen = YES;
            for (NSURL *url in urls) {
                if (NO == [self openURLWithDefaultApp:url])
                    didOpen = NO;
            }
        }
        
        success = success && didOpen;
    }
 
    return success;
}

- (BOOL)openURL:(NSURL *)fileURL withApplicationURL:(NSURL *)applicationURL andSearchString:(NSString *)searchString {
    BOOL success = NO;
    
    if ([NSString isEmptyString:searchString]) {
        
        success = nil != [self openURLs:@[fileURL] withApplicationAtURL:applicationURL options:NSWorkspaceLaunchDefault configuration:@{} error:NULL];
        
    } else {
        
        NSAppleEventDescriptor *openEvent = [NSAppleEventDescriptor appleEventWithEventClass:kCoreEventClass eventID:kAEOpenDocuments targetDescriptor:nil returnID:kAutoGenerateReturnID transactionID:kAnyTransactionID];
        NSAppleEventDescriptor *fileListDesc = [NSAppleEventDescriptor listDescriptor];
        [fileListDesc insertDescriptor:[NSAppleEventDescriptor descriptorWithFileURL:fileURL] atIndex:1];
        [openEvent setParamDescriptor:fileListDesc forKeyword:keyDirectObject];
        [openEvent setParamDescriptor:[NSAppleEventDescriptor descriptorWithString:searchString] forKeyword:keyAESearchText];
        
        NSRunningApplication *runningApp = nil;
        NSString *appID = [[NSBundle bundleWithURL:applicationURL] bundleIdentifier];
        NSArray *runningApps = [NSRunningApplication runningApplicationsWithBundleIdentifier:appID];
        for (runningApp in runningApps)
            if ([[runningApp bundleURL] isEqual:applicationURL]) break;
        if (runningApp) {
            pid_t pid = [runningApp processIdentifier];
            [openEvent setAttributeDescriptor:[NSAppleEventDescriptor descriptorWithDescriptorType:typeKernelProcessID bytes:&pid length:sizeof(pid)] forKeyword:keyAddressAttr];
            [runningApp activateWithOptions:0];
            if (noErr == AESendMessage([openEvent aeDesc], NULL, kAENoReply, kAEDefaultTimeout))
                success = YES;
        } else {
            NSDictionary *config = [NSDictionary dictionaryWithObjectsAndKeys:openEvent, NSWorkspaceLaunchConfigurationAppleEvent, nil];
            runningApp = [self launchApplicationAtURL:applicationURL options:NSWorkspaceLaunchDefault configuration:config error:NULL];
            success = runningApp != nil;
        }
        
    }
    
    return success;
}

- (BOOL)openURLWithDefaultApp:(NSURL *)aURL {
    BOOL rv = NO;
    NSString *appID = nil;
    if ([aURL isFileURL]) {
        NSString *extension = [[aURL pathExtension] lowercaseString];
        NSDictionary *defaultViewers = [[NSUserDefaults standardUserDefaults] dictionaryForKey:BDSKDefaultViewersKey];
        appID = [defaultViewers objectForKey:extension];
    } else {
        appID = [[NSUserDefaults standardUserDefaults] stringForKey:BDSKDefaultBrowserKey];
    }
    if (appID) {
        rv = [self openURLs:@[aURL] withAppBundleIdentifier:appID options:NSWorkspaceLaunchDefault additionalEventParamDescriptor:nil launchIdentifiers:NULL];
    }
    if (rv == NO)
        rv = [self openURL:aURL];
    return rv;
}

- (NSArray *)editorAndViewerURLsForURL:(NSURL *)aURL;
{
    NSParameterAssert(aURL);
    
    NSArray *applications = CFBridgingRelease(LSCopyApplicationURLsForURL((__bridge CFURLRef)aURL, kLSRolesEditor | kLSRolesViewer));
    
    if(nil != applications){
        // LS seems to return duplicates (same full path), so we'll remove those to avoid confusion
        NSSet *uniqueApplications = [[NSSet alloc] initWithArray:applications];
        
        // sort by application name
        NSSortDescriptor *sort = [[NSSortDescriptor alloc] initWithKey:@"path.lastPathComponent.stringByDeletingPathExtension" ascending:YES selector:@selector(localizedCaseInsensitiveCompare:)];
        applications = [[uniqueApplications allObjects] sortedArrayUsingDescriptors:@[sort]];
    }
    
    return applications;
}

- (NSArray *)editorAndViewerNamesAndBundleIDsForType:(NSString *)fileType;
{
    NSParameterAssert(fileType);
    
    NSArray *bundleIDs = CFBridgingRelease(LSCopyAllRoleHandlersForContentType((__bridge CFStringRef)fileType, kLSRolesEditor | kLSRolesViewer));
    
    NSMutableSet *set = [[NSMutableSet alloc] init];
    NSMutableArray *applications = [NSMutableArray array];
    NSFileManager *fm = [NSFileManager defaultManager];
    
    for (NSString *bundleID in bundleIDs) {
        if ([set containsObject:bundleID]) continue;
        NSString *appPath = [[self URLForApplicationWithBundleIdentifier:bundleID] path];
        if (appPath == nil || [fm fileExistsAtPath:appPath] == NO) continue;
        NSString *name = [[fm displayNameAtPath:appPath] stringByDeletingPathExtension];
        if (name == nil) continue;
        NSImage *icon = [self iconForFile:appPath];
        NSDictionary *dict = [[NSDictionary alloc] initWithObjectsAndKeys:bundleID, @"bundleID", name, @"name", icon, @"icon", nil];
        [applications addObject:dict];
        [set addObject:bundleID];
    }
    
    // sort by application name
    NSSortDescriptor *sort = [[NSSortDescriptor alloc] initWithKey:@"name" ascending:YES selector:@selector(localizedCaseInsensitiveCompare:)];
    [applications sortUsingDescriptors:@[sort]];
    
    return applications;
}

- (BOOL)isAppleScriptFileAtPath:(NSString *)path {
    NSString *theUTI = [self typeOfFile:[[path stringByStandardizingPath] stringByResolvingSymlinksInPath] error:NULL];
    return theUTI ? ([self type:theUTI conformsToType:@"com.apple.applescript.script"] ||
                     [self type:theUTI conformsToType:@"com.apple.applescript.text"] ||
                     [self type:theUTI conformsToType:@"com.apple.applescript.script-bundle"] ) : NO;
}

- (BOOL)isApplicationAtPath:(NSString *)path {
    NSString *theUTI = [self typeOfFile:[[path stringByStandardizingPath] stringByResolvingSymlinksInPath] error:NULL];
    return theUTI ? [self type:theUTI conformsToType:(__bridge NSString *)kUTTypeApplication] : NO;
}

- (BOOL)isAutomatorWorkflowAtPath:(NSString *)path {
    NSString *theUTI = [self typeOfFile:[[path stringByStandardizingPath] stringByResolvingSymlinksInPath] error:NULL];
    return theUTI ? [self type:theUTI conformsToType:@"com.apple.automator-workflow"] : NO;
}

- (BOOL)isFolderAtPath:(NSString *)path {
    NSString *theUTI = [self typeOfFile:[[path stringByStandardizingPath] stringByResolvingSymlinksInPath] error:NULL];
    return theUTI ? [self type:theUTI conformsToType:(__bridge NSString *)kUTTypeFolder] : NO;
}

#pragma mark Email support

- (void)emailTo:(NSString *)receiver subject:(NSString *)subject body:(NSString *)body attachments:(NSArray *)files {
    NSMutableString *scriptString = nil;
    NSURL *appURL = [[NSWorkspace sharedWorkspace] URLForApplicationToOpenURL:[NSURL URLWithString:@"mailto://"]];
    NSString *mailAppID = appURL ? [[NSBundle bundleWithURL:appURL] bundleIdentifier] : @"com.apple.mail";
    
    subject = [subject stringByBackslashEscapingDoubleQuotes];
    body = [body stringByBackslashEscapingDoubleQuotes];
    body = [body stringByBackslashEscapingDoubleQuotes];
    files = [files valueForKey:@"stringByBackslashEscapingDoubleQuotes"];
    
    if ([@"com.microsoft.entourage" isCaseInsensitiveEqual:mailAppID]) {
        scriptString = [NSMutableString stringWithString:@"tell application \"Microsoft Entourage\"\n"];
        [scriptString appendString:@"activate\n"];
        [scriptString appendFormat:@"set m to make new draft window with properties {subject: \"%@\", visible: true}\n", subject ?: @""];
        [scriptString appendString:@"tell m\n"];
        if (receiver)
            [scriptString appendFormat:@"set recipient to {address: {address: \"%@\", display name: \"%@\"}, recipient type: to recipient}}\n", receiver, receiver];
        if (body)
            [scriptString appendFormat:@"set content to \"%@\"\n", body];
        for (NSString *fileName in files)
            [scriptString appendFormat:@"make new attachment with properties {file: POSIX file \"%@\"}\n", fileName];
        [scriptString appendString:@"end tell\n"];
        [scriptString appendString:@"end tell\n"];
    } else if ([@"com.microsoft.outlook" isCaseInsensitiveEqual:mailAppID]) {
        scriptString = [NSMutableString stringWithString:@"tell application \"Microsoft Outlook\"\n"];
        [scriptString appendString:@"activate\n"];
        [scriptString appendFormat:@"set m to make new draft window with properties {subject: \"%@\", visible: true}\n", subject ?: @""];
        [scriptString appendString:@"tell m\n"];
        if (receiver)
            [scriptString appendFormat:@"set recipient to {address: {address: \"%@\", display name: \"%@\"}, recipient type: to recipient}}\n", receiver, receiver];
        if (body)
            [scriptString appendFormat:@"set content to \"%@\"\n", body];
        for (NSString *fileName in files)
            [scriptString appendFormat:@"make new attachment with properties {file: POSIX file \"%@\"}\n", fileName];
        [scriptString appendString:@"end tell\n"];
        [scriptString appendString:@"end tell\n"];
    } else if ([@"com.barebones.mailsmith" isCaseInsensitiveEqual:mailAppID]) {
        scriptString = [NSMutableString stringWithString:@"tell application \"Mailsmith\"\n"];
        [scriptString appendString:@"activate\n"];
        [scriptString appendFormat:@"set m to make new message window with properties {subject: \"%@\", visible: true}\n", subject ?: @""];
        [scriptString appendString:@"tell m\n"];
        if (receiver)
            [scriptString appendFormat:@"make new to_recipient at end with properties {address: \"%@\"}\n", receiver];
        if (body)
            [scriptString appendFormat:@"set contents to \"%@\"\n", body];
        for (NSString *fileName in files)
            [scriptString appendFormat:@"make new enclosure with properties {file: POSIX file \"%@\"}\n", fileName];
        [scriptString appendString:@"end tell\n"];
        [scriptString appendString:@"end tell\n"];
    } else if ([@"com.mailplaneapp.Mailplane" isCaseInsensitiveEqual:mailAppID]) {
        scriptString = [NSMutableString stringWithString:@"tell application \"Mailplane\"\n"];
        [scriptString appendString:@"activate\n"];
        [scriptString appendFormat:@"set m to make new outgoing message with properties {subject: \"%@\", visible: true}\n", subject ?: @""];
        [scriptString appendString:@"tell m\n"];
        if (receiver)
            [scriptString appendFormat:@"make new to recipient at end with properties {address: \"%@\"}\n", receiver];
        if (body)
            [scriptString appendFormat:@"set content to \"%@\"\n", body];
        for (NSString *fileName in files)
            [scriptString appendFormat:@"make new mail attachment with properties {path: \"%@\"}\n", fileName];
        [scriptString appendString:@"end tell\n"];
        [scriptString appendString:@"end tell\n"];
    } else if ([@"com.postbox-inc.postboxexpress" isCaseInsensitiveEqual:mailAppID]) {
        scriptString = [NSMutableString stringWithString:@"tell application \"PostboxExpress\"\n"];
        [scriptString appendString:@"activate\n"];
        [scriptString appendFormat:@"send message subject \"%@\"", subject ?: @""];
        if (receiver)
            [scriptString appendFormat:@" recipient \"%@\"", receiver];
        if (body)
            [scriptString appendFormat:@" body \"%@\"", body];
        if ([files count])
            [scriptString appendFormat:@" attachment \"%@\"", [files objectAtIndex:0]];
        [scriptString appendString:@"\n"];
        [scriptString appendString:@"end tell\n"];
    } else if ([@"com.postbox-inc.postbox" isCaseInsensitiveEqual:mailAppID]) {
        scriptString = [NSMutableString stringWithString:@"tell application \"Postbox\"\n"];
        [scriptString appendString:@"activate\n"];
        [scriptString appendFormat:@"send message subject \"%@\"", subject ?: @""];
        if (receiver)
            [scriptString appendFormat:@" recipient \"%@\"", receiver];
        if (body)
            [scriptString appendFormat:@" body \"%@\"", body];
        if ([files count])
            [scriptString appendFormat:@" attachment \"%@\"", [files objectAtIndex:0]];
        [scriptString appendString:@"\n"];
        [scriptString appendString:@"end tell\n"];
    } else {
        scriptString = [NSMutableString stringWithString:@"tell application \"Mail\"\n"];
        [scriptString appendString:@"activate\n"];
        [scriptString appendFormat:@"set m to make new outgoing message with properties {subject: \"%@\", visible: true}\n", subject ?: @""];
        [scriptString appendString:@"tell m\n"];
        if (receiver)
            [scriptString appendFormat:@"make new to recipient at end of to recipients with properties {address: \"%@\"}\n", receiver];
        if (body)
            [scriptString appendFormat:@"set content to \"%@\"\n", body];
        [scriptString appendString:@"tell its content\n"];
        for (NSString *fileName in files)
            [scriptString appendFormat:@"make new attachment at after last character with properties {file name: \"%@\"}\n", fileName];
        [scriptString appendString:@"end tell\n"];
        [scriptString appendString:@"end tell\n"];
        [scriptString appendString:@"end tell\n"];
    }
    
    if (scriptString) {
        NSAppleScript *script = [[NSAppleScript alloc] initWithSource:scriptString];
        static dispatch_queue_t appleScriptQueue = NULL;
        if (appleScriptQueue == NULL)
            appleScriptQueue = dispatch_queue_create("edu.ucsd.cs.mmccrack.bibdesk.queue.NSAppleScript", NULL);
        dispatch_async(appleScriptQueue, ^{
            NSDictionary *errorDict = nil;
            NSAppleEventDescriptor *result = [script executeAndReturnError:&errorDict];
            if (result == nil)
                NSLog(@"Error running mail to script: %@", errorDict);
        });
    }
}

@end

@implementation NSString (UTIExtensions)

- (BOOL)isEqualToUTI:(NSString *)UTIString;
{
    return (UTIString == nil || UTTypeEqual((__bridge CFStringRef)self, (__bridge CFStringRef)UTIString) == FALSE) ? NO : YES;
}

@end
