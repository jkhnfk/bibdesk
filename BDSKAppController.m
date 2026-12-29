//  BDSKAppController.m

//  Created by Michael McCracken on Sat Jan 19 2002.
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

#import "BDSKAppController.h"
#import "BDSKOwnerProtocol.h"
#import <Carbon/Carbon.h>
#import "BDSKStringConstants.h"
#import "BDSKPreviewer.h"
#import "NSString_BDSKExtensions.h"
#import "BDSKTypeManager.h"
#import "BDSKCharacterConversion.h"
#import "BDSKFindController.h"
#import "BDSKScriptMenu.h"
#import "BibDocument.h"
#import "BibDocument_UI.h"
#import "BibDocument_Groups.h"
#import "BibDocument_Actions.h"
#import "BibItem.h"
#import "BDSKFormatParser.h"
#import "BDSKErrorObjectController.h"
#import "BDSKServiceProvider.h"
#import "BDSKCompletionServer.h"
#import "NSFileManager_BDSKExtensions.h"
#import "BDSKPreferenceController.h"
#import "NSURL_BDSKExtensions.h"
#import "NSMenu_BDSKExtensions.h"
#import "BDSKReadMeController.h"
#import "BDSKOrphanedFilesFinder.h"
#import "NSWindowController_BDSKExtensions.h"
#import "BDSKDocumentController.h"
#import "NSError_BDSKExtensions.h"
#import "NSImage_BDSKExtensions.h"
#import "BDSKFileMatcher.h"
#import "BDSKVersionNumber.h"
#import "BDSKURLGroup.h"
#import "BDSKSearchGroup.h"
#import "BDSKServerInfo.h"
#import "BDSKGroupsArray.h"
#import "BDSKWebGroup.h"
#import "BDSKWebGroupViewController.h"
#import "BDSKWebIconDatabase.h"
#import "BDSKTask.h"
#import "BDSKRadioTransformer.h"
#import <Sparkle/Sparkle.h>
#import <WebKit/WebKit.h>
#import "NSDate_BDSKExtensions.h"
#import "NSColor_BDSKExtensions.h"
#import "NSWorkspace_BDSKExtensions.h"
#import <FileView/FileView.h>

#define WEB_URL @"https://bibdesk.sourceforge.io/"
#define WIKI_URL @"https://sourceforge.net/p/bibdesk/wiki/Main_Page/"
#define BUG_TRACKER_URL @"https://sourceforge.net/p/bibdesk/bugs/"
#define RFE_TRACKER_URL @"https://sourceforge.net/p/bibdesk/feature-requests/"

#define BDSKHistoryByDateKey @"BDSKHistoryByDate"
#define BDSKIsRelaunchKey @"BDSKIsRelaunch"
#define BDSKDidMigrateLocalUrlFormatDefaultsKey @"BDSKDidMigrateLocalUrlFormatDefaultsKey"

enum {
    BDSKActivateAnyStartup,
    BDSKActivateDefaultLaunch,
    BDSKActivateReopen
};

enum {
    BDSKOpenUntitledFile,
    BDSKOpenNothing,
    BDSKOpenDialog,
    BDSKOpenDefaultFile,
    BDSKOpenLastOpenFiles
};

@implementation BDSKAppController

@synthesize columnsMenu, groupSortMenu, groupFieldMenu, historyMenu, shareMenu;

// remove legacy comparisons of added/created/modified strings in table column code from prefs
static void fixLegacyTableColumnIdentifiers()
{
    NSUserDefaults*sud = [NSUserDefaults standardUserDefaults];
    NSMutableArray *fixedTableColumnIdentifiers = [[sud arrayForKey:BDSKShownColsNamesKey] mutableCopy];

    NSUInteger idx;
    BOOL didFixIdentifier = NO;
    NSDictionary *legacyKeys = @{@"Added":BDSKDateAddedString, @"Created":BDSKDateAddedString, @"Modified":BDSKDateModifiedString, @"Authors Or Editors":BDSKAuthorEditorString, @"Authors":BDSKAuthorString};
    
    for (NSString *key in legacyKeys) {
        if ((idx = [fixedTableColumnIdentifiers indexOfObject:key]) != NSNotFound) {
            didFixIdentifier = YES;
            [fixedTableColumnIdentifiers replaceObjectAtIndex:idx withObject:[legacyKeys objectForKey:key]];
        }
    }
    if (didFixIdentifier)
        [sud setObject:fixedTableColumnIdentifiers forKey:BDSKShownColsNamesKey];
}

- (void)awakeFromNib{
    // Add a Scripts menu; searches in (mainbundle)/Contents/Scripts and (Library domains)/Application Support/BibDesk/Scripts
    [NSApp scriptMenu];
}

- (void)checkFormatStrings {
    NSUserDefaults*sud = [NSUserDefaults standardUserDefaults];
    BDSKTypeManager *btm = [BDSKTypeManager sharedManager];
    NSString *formatString = [sud stringForKey:BDSKCiteKeyFormatKey];
    NSString *error = nil;
    NSInteger button = 0;
    
    if ([BDSKFormatParser validateFormat:&formatString forField:BDSKCiteKeyString error:&error]) {
        [sud setObject:formatString forKey:BDSKCiteKeyFormatKey];
        [btm setRequiredFieldsForCiteKey: [BDSKFormatParser requiredFieldsForFormat:formatString]];
    }else{
        NSAlert *alert = [[NSAlert alloc] init];
        [alert setMessageText:NSLocalizedString(@"The autogeneration format for Cite Key is invalid.", @"Message in alert dialog when detecting invalid cite key format")];
        [alert setInformativeText:error];
        [alert addButtonWithTitle:NSLocalizedString(@"Go to Preferences", @"Button title")];
        [alert addButtonWithTitle:NSLocalizedString(@"Revert to Default", @"Button title")];
        [alert setAlertStyle:NSAlertStyleCritical];
        button = [alert runModal];
        if (button == NSAlertSecondButtonReturn){
            formatString = [[[NSUserDefaultsController sharedUserDefaultsController] initialValues] objectForKey:BDSKCiteKeyFormatKey];
            [sud setObject:formatString forKey:BDSKCiteKeyFormatKey];
            [btm setRequiredFieldsForCiteKey: [BDSKFormatParser requiredFieldsForFormat:formatString]];
        }else{
            [[BDSKPreferenceController sharedPreferenceController] showWindow:nil];
            [[BDSKPreferenceController sharedPreferenceController] selectPaneWithIdentifier:@"edu.ucsd.cs.mmccrack.bibdesk.prefpane.citekey"];
        }
    }
    
    formatString = [sud stringForKey:BDSKLocalFileFormatKey];
    error = nil;
    
    if ([sud boolForKey:BDSKDidMigrateLocalUrlFormatDefaultsKey] == NO) {
        id oldFormatString = [sud objectForKey:@"Local-Url Format"];
        if (oldFormatString) {
            NSInteger formatPresetChoice = [sud objectForKey:@"Local-Url Format Preset"] ? [sud integerForKey:@"Local-Url Format Preset"] : 2;
            id formatLowercase = [sud objectForKey:@"Local-Url Generate Lowercase"];
            id formatCleanOption = [sud objectForKey:@"Local-Url Clean Braces or TeX"];
            formatString = oldFormatString;
            if (formatPresetChoice != 0) {
                formatPresetChoice = MAX(1, formatPresetChoice - 1);
                switch (formatPresetChoice) {
                    case 1: formatString = @"%l%n0%e"; break;
                    case 2: formatString = @"%a1/%Y%u0%e"; break;
                    case 3: formatString = @"%a1/%T5%n0%e"; break;
                }
            }
            [sud setObject:formatString forKey:BDSKLocalFileFormatKey];
            [sud setInteger:0 forKey:BDSKLocalFileFormatPresetKey];
            if (formatLowercase)
                [sud setObject:formatLowercase forKey:BDSKLocalFileLowercaseKey];
            if (formatCleanOption)
                [sud setObject:formatCleanOption forKey:BDSKLocalFileCleanOptionKey];
        }
        [sud setBool:YES forKey:BDSKDidMigrateLocalUrlFormatDefaultsKey];
    }
    
    if ([BDSKFormatParser validateFormat:&formatString forField:BDSKLocalFileString error:&error]) {
        [sud setObject:formatString forKey:BDSKLocalFileFormatKey];
        [btm setRequiredFieldsForLocalFile: [BDSKFormatParser requiredFieldsForFormat:formatString]];
    } else {
        NSString *fixedFormatString = nil;
        NSString *otherButton = nil;
        if ([formatString hasSuffix:@"%e"]) {
            NSUInteger i = [formatString length] - 2;
            fixedFormatString = [[formatString substringToIndex:i] stringByAppendingString:@"%n0%e"];
        } else if ([formatString hasSuffix:@"%L"]) {
            NSUInteger i = [formatString length] - 2;
            fixedFormatString = [[formatString substringToIndex:i] stringByAppendingString:@"%l%n0%e"];
        } else if ([formatString rangeOfString:@"."].length) {
            fixedFormatString = [[[formatString stringByDeletingPathExtension] stringByAppendingString:@"%n0"] stringByAppendingPathExtension:[formatString pathExtension]];
        }
        if (fixedFormatString && [BDSKFormatParser validateFormat:&fixedFormatString forField:BDSKLocalFileString error:NULL]) {
            [sud setObject:fixedFormatString forKey:BDSKLocalFileFormatKey];
            [btm setRequiredFieldsForLocalFile: [BDSKFormatParser requiredFieldsForFormat:fixedFormatString]];
            otherButton = NSLocalizedString(@"Fix", @"Button title");
        }
        NSAlert *alert = [[NSAlert alloc] init];
        [alert setMessageText:NSLocalizedString(@"The autogeneration format for local files is invalid.", @"Message in alert dialog when detecting invalid local file format")];
        [alert setInformativeText:error];
        [alert addButtonWithTitle:NSLocalizedString(@"Go to Preferences", @"Button title")];
        if (otherButton)
            [alert addButtonWithTitle:otherButton];
        [[alert addButtonWithTitle:NSLocalizedString(@"Revert to Default", @"Button title")] setTag:NSAlertThirdButtonReturn];
        [alert setAlertStyle:NSAlertStyleCritical];
        button = [alert runModal];
        if (button == NSAlertFirstButtonReturn) {
            [sud setObject:fixedFormatString forKey:BDSKLocalFileFormatKey];
            [btm setRequiredFieldsForLocalFile: [BDSKFormatParser requiredFieldsForFormat:fixedFormatString]];
            [[BDSKPreferenceController sharedPreferenceController] showWindow:nil];
            [[BDSKPreferenceController sharedPreferenceController] selectPaneWithIdentifier:@"edu.ucsd.cs.mmccrack.bibdesk.prefpane.autofile"];
        } else if (button == NSAlertThirdButtonReturn) {
            formatString = [[[NSUserDefaultsController sharedUserDefaultsController] initialValues] objectForKey:BDSKLocalFileFormatKey];			
            [sud setObject:formatString forKey:BDSKLocalFileFormatKey];
            [btm setRequiredFieldsForLocalFile: [BDSKFormatParser requiredFieldsForFormat:formatString]];
        }
    }

}

- (void)checkFieldTypes {
    NSUserDefaults *sud = [NSUserDefaults standardUserDefaults];
    
    // enforce Author and Editor as person fields
    NSArray *fields = [sud stringArrayForKey:BDSKPersonFieldsKey];
    NSInteger idx = 0;
    BDSKFieldTypeMask changedTypes = 0;
    if ([fields containsObject:BDSKAuthorString] == NO || [fields containsObject:BDSKEditorString] == NO) {
        fields  = [fields mutableCopy];
        if ([fields containsObject:BDSKAuthorString] == NO)
            [(NSMutableArray *)fields insertObject:BDSKAuthorString atIndex:idx++];
        if ([fields containsObject:BDSKEditorString] == NO)
            [(NSMutableArray *)fields insertObject:BDSKEditorString atIndex:idx];
        [sud setObject:fields forKey:BDSKPersonFieldsKey];
        changedTypes |= BDSKFieldTypeMaskPerson;
    }
    if ([sud boolForKey:BDSKUseLocalUrlAndUrlKey]) {
        // enforce Local-Url as local file field and Url as remote URL field
        fields = [sud stringArrayForKey:BDSKLocalFileFieldsKey];
        if ([fields containsObject:BDSKLocalUrlString] == NO) {
            fields  = [fields mutableCopy];
            [(NSMutableArray *)fields insertObject:BDSKLocalUrlString atIndex:0];
            [sud setObject:fields forKey:BDSKLocalFileFieldsKey];
            changedTypes |= BDSKFieldTypeMaskURL;
        }
        if ([fields containsObject:BDSKUrlString]) {
            fields = [fields mutableCopy];
            [(NSMutableArray *)fields removeObject:BDSKUrlString];
            [sud setObject:fields forKey:BDSKLocalFileFieldsKey];
        }
        fields = [sud stringArrayForKey:BDSKRemoteURLFieldsKey];
        if ([fields containsObject:BDSKUrlString] == NO) {
            fields  = [fields mutableCopy];
            [(NSMutableArray *)fields insertObject:BDSKUrlString atIndex:0];
            [sud setObject:fields forKey:BDSKRemoteURLFieldsKey];
            changedTypes |= BDSKFieldTypeMaskURL;
        }
        if ([fields containsObject:BDSKLocalUrlString]) {
            fields = [fields mutableCopy];
            [(NSMutableArray *)fields removeObject:BDSKLocalUrlString];
            [sud setObject:fields forKey:BDSKRemoteURLFieldsKey];
        }
    }
    if (changedTypes)
        [[BDSKTypeManager sharedManager] updateCustomFields:changedTypes];
}

static BOOL fileIsInTrash(NSURL *fileURL)
{
    NSCParameterAssert([fileURL isFileURL]);
    NSURLRelationship relationship;
    if ([[NSFileManager defaultManager] getRelationship:&relationship ofDirectory:NSTrashDirectory inDomain:0 toItemAtURL:fileURL error:NULL])
        return relationship == NSURLRelationshipContains;
    FSRef fileRef;
    Boolean result = false;
#pragma clang diagnostic push
#pragma clang diagnostic ignored "-Wdeprecated-declarations"
    if (CFURLGetFSRef((__bridge CFURLRef)fileURL, &fileRef)) {
        FSDetermineIfRefIsEnclosedByFolder(0, kTrashFolderType, &fileRef, &result);
        if (result == false)
            FSDetermineIfRefIsEnclosedByFolder(0, kSystemTrashFolderType, &fileRef, &result);
    }
    return result;
#pragma clang diagnostic pop
}

- (void)openDefaultFile {
    NSUserDefaults *sud = [NSUserDefaults standardUserDefaults];
    NSURL *fileURL = [NSURL fileURLWithAliasData:[sud objectForKey:BDSKDefaultBibFileAliasKey] bookmarkData:[sud objectForKey:BDSKDefaultBibFileBookmarkKey]];
    if (fileURL && NO == fileIsInTrash(fileURL))
        [[NSDocumentController sharedDocumentController] openDocumentWithContentsOfURL:fileURL display:YES completionHandler:^(NSDocument *document, BOOL documentWasAlreadyOpen, NSError *error){}];
}

- (void)openLastOpenFiles {
    NSArray *files = [[NSUserDefaults standardUserDefaults] objectForKey:BDSKLastOpenFileNamesKey];
    for (NSDictionary *dict in [files reverseObjectEnumerator]){
        NSURL *fileURL = [NSURL fileURLWithAliasData:[dict objectForKey:@"_BDAlias"] bookmarkData:[dict objectForKey:@"bookmark"]] ?: [NSURL fileURLWithPath:[dict objectForKey:@"fileName"] isDirectory:NO];
        if (fileURL && NO == fileIsInTrash(fileURL))
            [[NSDocumentController sharedDocumentController] openDocumentWithContentsOfURL:fileURL display:YES completionHandler:^(NSDocument *document, BOOL documentWasAlreadyOpen, NSError *error){}];
    }
}

- (void)openFilesOnActivation:(NSInteger)activation {
    switch ([[NSUserDefaults standardUserDefaults] integerForKey:BDSKStartupBehaviorKey]) {
        case BDSKOpenUntitledFile:
            if (activation != BDSKActivateAnyStartup)
                [[NSDocumentController sharedDocumentController] openUntitledDocumentAndDisplay:YES error:NULL];
            break;
        case BDSKOpenNothing:
            break;
        case BDSKOpenDialog:
            if (activation == BDSKActivateDefaultLaunch)
                [[NSDocumentController sharedDocumentController] openDocument:nil];
            break;
        case BDSKOpenDefaultFile:
            if (activation != BDSKActivateDefaultLaunch)
                [self openDefaultFile];
            break;
        case BDSKOpenLastOpenFiles:
            if (activation == BDSKActivateAnyStartup)
                [self openLastOpenFiles];
            break;
        default:
            break;
    }
}

#pragma mark Application delegate

- (void)applicationWillFinishLaunching:(NSNotification *)aNotification{
    NSUserDefaults *sud = [NSUserDefaults standardUserDefaults];
    
    // make sure the temporary base directory is created
    // balanced for cleanup in applicationWillTerminate
    [[NSFileManager defaultManager] uniqueTemporaryDirectoryURLWithBasename:nil];
    
    // this makes sure that the defaults are registered
    [BDSKPreferenceController sharedPreferenceController];
    
    if ([sud integerForKey:BDSKAutosaveOptionKey] == 1)
        [[NSDocumentController sharedDocumentController] setAutosavingDelay:[sud integerForKey:BDSKAutosaveTimeIntervalKey]];
    // make sure we use Spotlight's plugins on 10.4 and later
    SKLoadDefaultExtractorPlugIns();

    [NSDateFormatter setDefaultFormatterBehavior:NSDateFormatterBehavior10_4];
    
    [NSString initializeStringConstants];
    
    // eliminate support for some legacy keys
    fixLegacyTableColumnIdentifiers();
    
    // legacy pref key removed prior to release of 1.3.1 (stored path instead of alias)
    NSString *filePath = [sud objectForKey:@"Default Bib File"];
    if (filePath) {
        NSData *data = [[NSURL fileURLWithPath:filePath isDirectory:NO] bookmarkDataWithOptions:0 includingResourceValuesForKeys:nil relativeToURL:nil error:NULL];
        if (data) {
            [sud setObject:data forKey:BDSKDefaultBibFileBookmarkKey];
            [sud removeObjectForKey:@"Default Bib File"];
        }
    }
    
    [self checkFieldTypes];
    
    // make named images to make them available app wide, also in IB
    [NSImage makeNamedImages];
    
    // this registered the value transformers for radio buttons
    [BDSKRadioTransformer class];
    
    if ([sud boolForKey:BDSKIsRelaunchKey])
        [self openLastOpenFiles];
    else
        [self openFilesOnActivation:BDSKActivateAnyStartup];
}

- (void)applicationDidFinishLaunching:(NSNotification *)aNotification{
    NSUserDefaults *sud = [NSUserDefaults standardUserDefaults];
    
    if ([sud boolForKey:BDSKIsRelaunchKey] == NO && [[[aNotification userInfo] objectForKey:NSApplicationLaunchIsDefaultLaunchKey] boolValue])
        [self openFilesOnActivation:BDSKActivateDefaultLaunch];
    else
        [sud removeObjectForKey:BDSKIsRelaunchKey];
    
    // register our help book, so it's available for methods that don't register this, e.g. the web group
    [[NSHelpManager sharedHelpManager] registerBooksInBundle:[NSBundle mainBundle]];
    
    // validate the Cite Key and LocalUrl format strings
    [self checkFormatStrings];
    
    // register services
    [NSApp setServicesProvider:[[BDSKServiceProvider alloc] init]];
    
    // register server for cite key completion
    [BDSKCompletionServer sharedCompletionServer];
    
    NSURL *scriptsURL = [[[NSFileManager defaultManager] applicationSupportDirectoryURL] URLByAppendingPathComponent:@"Scripts" isDirectory:YES];
    if ([scriptsURL checkResourceIsReachableAndReturnError:NULL] == NO)
        [[NSFileManager defaultManager] createDirectoryAtURL:scriptsURL withIntermediateDirectories:NO attributes:nil error:NULL];
    
    NSString *versionString = [[[NSBundle mainBundle] infoDictionary] objectForKey:@"CFBundleShortVersionString"];
    if(![versionString isEqualToString:[[NSUserDefaults standardUserDefaults] stringForKey:BDSKLastVersionLaunchedKey]])
        [self showRelNotes:nil];
    if([[NSUserDefaults standardUserDefaults] stringForKey:BDSKLastVersionLaunchedKey] == nil) // show new users the readme file; others just see the release notes
        [self showReadMeFile:nil];
    [[NSUserDefaults standardUserDefaults] setObject:versionString forKey:BDSKLastVersionLaunchedKey];
    
	if([[NSUserDefaults standardUserDefaults] boolForKey:BDSKShowingPreviewKey])
		[[BDSKPreviewer sharedPreviewer] showWindow:self];
    
    [[WebPreferences standardPreferences] setCacheModel:WebCacheModelDocumentBrowser];
    
    WebHistory *history = [[WebHistory alloc] init];
    NSURL *historyURL = [[[NSFileManager defaultManager] applicationSupportDirectoryURL] URLByAppendingPathComponent:@"History.plist" isDirectory:NO];
    if ([historyURL checkResourceIsReachableAndReturnError:NULL])
        [history loadFromURL:historyURL error:NULL];
    [WebHistory setOptionalSharedHistory:history];
    
    NSString *appName = [[NSBundle mainBundle] objectForInfoDictionaryKey:(__bridge NSString *)kCFBundleNameKey];
    NSUInteger i = 0;
    NSArray *colors = [NSColor labelColors];
    NSArray *names = [NSColor labelNames];
    NSColorList *colorList = [[NSColorList alloc] initWithName:appName];
    for (i = 0; i < 7; i++)
        [colorList setColor:[colors objectAtIndex:i] forKey:[names objectAtIndex:i]];
    [[NSColorPanel sharedColorPanel] attachColorList:colorList];
    [[NSColorPanel sharedColorPanel] setShowsAlpha:YES];
    [[NSColorPanel sharedColorPanel] setContinuous:NO];
    
    [NSApp setAutomaticCustomizeTouchBarMenuItemEnabled:YES];
}

// we don't want to reopen last open files or show an Open dialog when re-activating the app
- (BOOL)applicationShouldHandleReopen:(NSApplication *)theApplication hasVisibleWindows:(BOOL)flag {
    if (flag)
        return YES;
    [self openFilesOnActivation:BDSKActivateReopen];
    return NO;
}

- (BOOL)applicationShouldOpenUntitledFile:(NSApplication *)sender {
    return NO;
}

- (void)application:(NSApplication *)sender openURLs:(NSArray *)urls {
    NSAppleEventDescriptor *errr = [[[NSAppleEventManager sharedAppleEventManager] currentAppleEvent] descriptorForKeyword:'errr'];
    BOOL errorReporting = errr ? [errr booleanValue] : YES;
    
    for (NSURL *theURL in urls) {
        BibDocument *document = nil;
        NSError *error = nil;
        
        if ([[theURL scheme] isEqualToString:BDSKBibItemURLScheme]) {
            
            NSString *citeKey = [[[theURL absoluteString] substringFromIndex:9] stringByRemovingPercentEncoding];
            NSURL *fileURL = [[NSFileManager defaultManager] spotlightCacheFileURLWithCiteKey:citeKey];
            
            if (fileURL) {
                [[NSDocumentController sharedDocumentController] openDocumentWithContentsOfURL:fileURL display:YES completionHandler:^(NSDocument *doc, BOOL wasOpen, NSError *err){
                    if (doc == nil && err && errorReporting && ([[err domain] isEqualToString:NSCocoaErrorDomain] == NO || [err code] != NSUserCancelledError))
                        [NSApp presentError:err];
                }];
            } else {
                error = [NSError localErrorWithCode:kBDSKURLOperationFailed localizedDescription:NSLocalizedString(@"Unable to get item from bdsk:// URL.", @"error when opening bdskURL")];
            }
            
        } else if ([[theURL scheme] isEqualToString:BDSKSearchGroupURLScheme]) {
            
            BDSKSearchGroup *group = [[BDSKSearchGroup alloc] initWithURL:theURL];
            
            if (group) {
                document = [[NSDocumentController sharedDocumentController] currentBibliographyDocumentAndDisplay:YES error:&error];
                [[document groups] addChildGroup:group];
            } else {
                error = [NSError localErrorWithCode:kBDSKURLOperationFailed localizedDescription:NSLocalizedString(@"Unable to get search group from bdsksearch:// URL.", @"error when opening bdsksearch URL")];
            }
            
        } else if ([@"http" isCaseInsensitiveEqual:[theURL scheme]] || [@"https" isCaseInsensitiveEqual:[theURL scheme]] || [@"file" isCaseInsensitiveEqual:[theURL scheme]] || [[theURL absoluteString] hasCaseInsensitivePrefix:@"bibdesk:"]) {
            
            document = [[NSDocumentController sharedDocumentController] currentBibliographyDocumentAndDisplay:YES error:&error];
            [document openURL:theURL];
            
        } else if (theURL) {
            
            [[NSWorkspace sharedWorkspace] openURLWithDefaultApp:theURL];
            
        }
        
        if (error && errorReporting && ([[error domain] isEqualToString:NSCocoaErrorDomain] == NO || [error code] != NSUserCancelledError))
            [NSApp presentError:error];
    }
}

- (void)applicationDidBecomeActive:(NSNotification *)aNotification{
    [[NSNotificationCenter defaultCenter] postNotificationName:BDSKFlagsChangedNotification object:NSApp];
}

- (void)applicationWillTerminate:(NSNotification *)notification {
    NSURL *historyURL = [[[NSFileManager defaultManager] applicationSupportDirectoryURL] URLByAppendingPathComponent:@"History.plist" isDirectory:NO];
    [[WebHistory optionalSharedHistory] saveToURL:historyURL error:NULL];
    // this releases the base temporary directory for removal
    // balances -uniqueTemporaryDirectoryURLWithBasename: in applicationWillFinishLaunching:
    [[NSFileManager defaultManager] cleanupTemporaryDirectoryAtURL:nil];
}

- (void)applicationWillRelaunch:(NSApplication *)sender {
    [[NSUserDefaults standardUserDefaults] setBool:YES forKey:BDSKIsRelaunchKey];
}

#pragma mark Updater

- (void)updaterWillRelaunchApplication:(SPUUpdater *)updater {
    [[NSUserDefaults standardUserDefaults] setBool:YES forKey:BDSKIsRelaunchKey];
}

#pragma mark Menu stuff

- (BOOL) validateMenuItem:(NSMenuItem*)menuItem{
	SEL act = [menuItem action];

	if (act == @selector(toggleShowingPreviewPanel:)){ 
		// menu item for toggling the preview panel
		// set the on/off state according to the panel's visibility
		if ([BDSKPreviewer isSharedPreviewerVisible]) {
			[menuItem setState:NSControlStateValueOn];
		}else {
			[menuItem setState:NSControlStateValueOff];
		}
		return YES;
	}
	else if (act == @selector(toggleShowingErrorPanel:)){ 
		// menu item for toggling the error panel
		// set the on/off state according to the panel's visibility
		if ([[BDSKErrorObjectController sharedErrorObjectController] isWindowVisible]) {
			[menuItem setState:NSControlStateValueOn];
		}else {
			[menuItem setState:NSControlStateValueOff];
		}
		return YES;
	}
    else if (act == @selector(toggleShowingOrphanedFilesPanel:)){ 
                
		// menu item for toggling the orphaned files panel
		// set the on/off state according to the panel's visibility
		if ([[BDSKOrphanedFilesFinder sharedFinder] isWindowVisible]) {
			[menuItem setState:NSControlStateValueOn];
		}else {
			[menuItem setState:NSControlStateValueOff];
		}
		return YES;
    }
    else if (act == @selector(toggleHistoryByDate:)){ 
        if ([[NSUserDefaults standardUserDefaults] boolForKey:BDSKHistoryByDateKey])
            [menuItem setTitle:NSLocalizedString(@"Only Today", @"Menu item title")];
        else
            [menuItem setTitle:NSLocalizedString(@"Organize By Date", @"Menu item title")];
		return YES;
	}
	return YES;
}

- (BOOL) validateToolbarItem: (NSToolbarItem *) toolbarItem {

	if ([toolbarItem action] == @selector(toggleShowingPreviewPanel:)) {
		return ([[NSUserDefaults standardUserDefaults] boolForKey:BDSKUsesTeXKey]);
	}
	
    return [super validateToolbarItem:toolbarItem];
}

// implemented in order to prevent menus from being updated at every key event
- (BOOL)menuHasKeyEquivalent:(NSMenu *)menu forEvent:(NSEvent *)event target:(id *)target action:(SEL *)action {
    return NO;
}

- (void)addMenuItemsForHistoryItems:(NSArray *)historyItems toMenu:(NSMenu *)menu {
    for (WebHistoryItem *historyItem in historyItems) {
        NSString *title = [historyItem title];
        if ([NSString isEmptyString:title]) {
            NSURL *url = [NSURL URLWithString:[historyItem URLString]];
            title = [url isFileURL] ? [url lastPathComponent] : [[url absoluteString] stringByRemovingPercentEncoding];
        }
        NSMenuItem *item = [menu addItemWithTitle:title action:@selector(openBookmark:) keyEquivalent:@""];
        [item setRepresentedObject:[NSURL URLWithString:[historyItem URLString]]];
        [item setImageAndSize:[[BDSKWebIconDatabase sharedDatabase] iconForURLString:[historyItem URLString]] ?: [NSImage imageNamed:@"Bookmark"]];
    }
}

- (void)menuNeedsUpdate:(NSMenu *)menu {
    
    if ([menu isEqual:columnsMenu]) {
        
        // remove all items; then fill it with the items from the current document
        [menu removeAllItems];
        
        BibDocument *document = (BibDocument *)[[NSDocumentController sharedDocumentController] currentDocument];
        if ([document respondsToSelector:@selector(columnsMenu)]) {
            [menu addItemsFromMenu:[document columnsMenu]];
        } else {
            [menu addItemWithTitle:[NSLocalizedString(@"Add Other", @"Menu title") stringByAppendingEllipsis] action:NULL keyEquivalent:@""];
            [menu addItem:[NSMenuItem separatorItem]];
            [menu addItemWithTitle:NSLocalizedString(@"Autosize All Columns", @"Menu title") action:NULL keyEquivalent:@""];
        }
        
    } else if ([menu isEqual:groupFieldMenu]) {
        
        while ([[menu itemAtIndex:0] isSeparatorItem] == NO)
            [menu removeItemAtIndex:0];
        
        NSArray *fields = [[[NSUserDefaults standardUserDefaults] stringArrayForKey:BDSKGroupFieldsKey] mutableCopy];
        BibDocument *document = (BibDocument *)[[NSDocumentController sharedDocumentController] currentDocument];
        if ([document respondsToSelector:@selector(currentGroupFields)]) {
            for (NSString *field in [document currentGroupFields]) {
                if ([fields containsObject:field] == NO)
                    fields = [fields arrayByAddingObject:field];
            }
        }
        
        for (NSString *field in [fields reverseObjectEnumerator]) {
            NSMenuItem *menuItem = [menu insertItemWithTitle:field action:@selector(toggleGroupFieldAction:) keyEquivalent:@"" atIndex:0];
            [menuItem setRepresentedObject:field];
        }
        
    } else if ([menu isEqual:historyMenu]) {
        
        WebHistory *history = [WebHistory optionalSharedHistory];
        [historyMenu removeAllItems];
        if ([[NSUserDefaults standardUserDefaults] boolForKey:BDSKHistoryByDateKey]) {
            NSArray *historyDays = [history orderedLastVisitedDays];
            for (NSDate *date in historyDays) {
                NSArray *historyItems = [history orderedItemsLastVisitedOnDay:(id)date];
                NSMenu *submenu = [[NSMenu alloc] init];
                [historyMenu addItemWithTitle:[date dateDescription] submenu:submenu];
                [self addMenuItemsForHistoryItems:historyItems toMenu:submenu];
            }
        } else {
#pragma clang diagnostic push
#pragma clang diagnostic ignored "-Wdeprecated-declarations"
            NSArray *historyItems = [history orderedItemsLastVisitedOnDay:[NSCalendarDate date]];
#pragma clang diagnostic pop
            [self addMenuItemsForHistoryItems:historyItems toMenu:menu];
        }
        if ([historyMenu numberOfItems] > 0)
            [historyMenu addItem:[NSMenuItem separatorItem]];
        [historyMenu addItemWithTitle:NSLocalizedString(@"Organize By Date", @"Menu item title") action:@selector(toggleHistoryByDate:) keyEquivalent:@""];
        [historyMenu addItemWithTitle:NSLocalizedString(@"Clear", @"Menu item title") action:@selector(clearHistory:) keyEquivalent:@""];
        
    } else if ([menu isEqual:shareMenu]) {
        
        // remove all items; then fill it with the items from the current document
        [menu removeAllItems];

        BibDocument *document = (BibDocument *)[[NSDocumentController sharedDocumentController] currentDocument];
        NSArray *services = nil;
        if ([document respondsToSelector:@selector(sharingServices)])
            services = [document sharingServices];
        if ([services count] > 0) {
            for (NSSharingService *service in services) {
                NSMenuItem *item = [menu addItemWithTitle:[service title] action:@selector(share:) keyEquivalent:@""];
                [item setTarget:document];
                [item setImage:[service image]];
                [item setRepresentedObject:service];
            }
        } else {
            [menu addItemWithTitle:NSLocalizedString(@"Nothing Selected", @"") action:NULL keyEquivalent:@""];
        }
    }
}

#pragma mark Actions

- (IBAction)showReadMeFile:(id)sender{
    [[BDSKReadMeController sharedReadMeController] showWindow:self];
}

- (IBAction)showRelNotes:(id)sender{
    [[BDSKRelNotesController sharedRelNotesController] showWindow:self];
}

- (IBAction)showFindPanel:(id)sender{
    [[BDSKFindController sharedFindController] showWindow:self];
}

- (IBAction)visitWebSite:(id)sender{
    if(![[NSWorkspace sharedWorkspace] openURLWithDefaultApp:
        [NSURL URLWithString:WEB_URL]]){
        NSBeep();
    }
}

- (IBAction)visitWiki:(id)sender{
    if(![[NSWorkspace sharedWorkspace] openURLWithDefaultApp:
        [NSURL URLWithString:WIKI_URL]]){
        NSBeep();
    }
}

- (IBAction)reportBug:(id)sender {
    [[NSWorkspace sharedWorkspace] openURLWithDefaultApp:[NSURL URLWithString:BUG_TRACKER_URL]];
}

- (IBAction)requestFeature:(id)sender {
    [[NSWorkspace sharedWorkspace] openURLWithDefaultApp:[NSURL URLWithString:RFE_TRACKER_URL]];
}

- (IBAction)toggleShowingErrorPanel:(id)sender{
    [[BDSKErrorObjectController sharedErrorObjectController] toggleShowingWindow:sender];
}

- (IBAction)toggleShowingPreviewPanel:(id)sender{
    [[BDSKPreviewer sharedPreviewer] toggleShowingWindow:sender];
}

- (IBAction)toggleShowingOrphanedFilesPanel:(id)sender{
    [[BDSKOrphanedFilesFinder sharedFinder] toggleShowingWindow:sender];
}

- (IBAction)matchFiles:(id)sender{
    [[BDSKFileMatcher sharedFileMatcher] showWindow:sender];
}

- (IBAction)clearHistory:(id)sender {
    [[WebHistory optionalSharedHistory] removeAllItems];
}

- (IBAction)toggleHistoryByDate:(id)sender {
    NSUserDefaults *sud = [NSUserDefaults standardUserDefaults];
    [sud setBool:NO == [sud boolForKey:BDSKHistoryByDateKey] forKey:BDSKHistoryByDateKey];
}

@end
