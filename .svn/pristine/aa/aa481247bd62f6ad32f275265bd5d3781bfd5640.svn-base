//  BibPref_General.m

//  Created by Michael McCracken on Sat Jun 01 2002.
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

#import "BibPref_General.h"
#import "NSString_BDSKExtensions.h"
#import "BDSKStringConstants.h"
#import "BDSKAppController.h"
#import "BDSKTemplate.h"
#import "NSURL_BDSKExtensions.h"
#import "BDSKStringConstants.h"
#import "BDSKPreferenceController.h"
#import <Sparkle/Sparkle.h>


@interface BibPref_General ()
@property (nonatomic, readonly) SPUUpdater *updater;
- (void)updateUpdaterUI;
- (void)updateEmailTemplateUI;
- (void)updateDefaultBibFileUI;
- (void)handleExportTemplatesChanged:(NSNotification *)notification;
@end


@implementation BibPref_General

@synthesize emptyStartupRadioButton, nothingStartupRadioButton, openStartupRadioButton, fileStartupRadioButton, savedStartupRadioButton, emailTemplatePopup, editOnPasteButton, downloadImportedURLsButton, downloadedTypesTextField, replaceDownloadedURLsButton, checkForUpdatesButton, warnOnDeleteButton, warnOnRemovalFromGroupButton, warnOnRenameGroupButton, warnOnGenerateCiteKeysButton, askToTrashFilesButton, defaultBibFileTextField, defaultBibFileButton;
@dynamic updater;

- (void)viewDidLoad {
    [super viewDidLoad];
    
    [self addObserverForUserDefaultsKey:BDSKStartupBehaviorKey];
    [self updateEmailTemplateUI];
    [self updateDefaultBibFileUI];
	[self updateUpdaterUI];
    [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(handleExportTemplatesChanged:) name:BDSKExportTemplatesChangedNotification object:nil];
}

- (SPUUpdater *)updater {
    return [[preferenceController updaterController] updater];
}

- (NSString *)defaultBibFile {
    NSURL *fileURL = [NSURL fileURLWithAliasData:[sud objectForKey:BDSKDefaultBibFileAliasKey] bookmarkData:[sud objectForKey:BDSKDefaultBibFileBookmarkKey]];
    return [[fileURL path] stringByAbbreviatingWithTildeInPath] ?: @"";
}

- (void)updateDefaultBibFileUI {
    [defaultBibFileTextField setStringValue:[self defaultBibFile]];
}

- (void)updateUpdaterUI {
    NSInteger interval = 0;
    if ([[self updater] automaticallyChecksForUpdates])
        interval = [[self updater] updateCheckInterval];
    if (NO == [checkForUpdatesButton selectItemWithTag:interval]) {
        NSInteger i, iMax = [checkForUpdatesButton numberOfItems];
        for (i = 1; i < iMax; i++) {
            if (interval > [[checkForUpdatesButton itemAtIndex:i] tag] / 2) {
                [checkForUpdatesButton selectItemAtIndex:i];
                break;
            }
        }
        if (i == iMax)
            [checkForUpdatesButton selectItemAtIndex:iMax - 1];
        [self changeUpdateInterval:checkForUpdatesButton];
    }
}

- (void)defaultsDidRevert {
    NSTimeInterval interval = [[[NSBundle mainBundle] objectForInfoDictionaryKey:@"SUScheduledCheckInterval"] doubleValue];
    [[self updater] setUpdateCheckInterval:interval];
    [[self updater] setAutomaticallyChecksForUpdates:interval > 0.0];
    [sud removeObjectForKey:BDSKDefaultBibFileBookmarkKey];
    [sud removeObjectForKey:BDSKDefaultBibFileAliasKey];
    if ([self isViewLoaded]) {
        [self updateEmailTemplateUI];
        [self updateDefaultBibFileUI];
        [self updateUpdaterUI];
    }
}


- (IBAction)changeUpdateInterval:(id)sender{
    NSInteger interval = [[sender selectedItem] tag];
    if (interval > 0)
        [[self updater] setUpdateCheckInterval:interval];
    [[self updater] setAutomaticallyChecksForUpdates:interval > 0];
}

- (IBAction)setAutoOpenFilePath:(id)sender{
    NSString *path = [[sender stringValue] stringByStandardizingPath];
    if (path) {
        NSData *data = [[NSURL fileURLWithPath:path isDirectory:NO] bookmarkDataWithOptions:0 includingResourceValuesForKeys:nil relativeToURL:nil error:NULL];
        if (data) {
            [sud setObject:data forKey:BDSKDefaultBibFileBookmarkKey];
            [sud removeObjectForKey:BDSKDefaultBibFileAliasKey];
        }
    }
    [self updateDefaultBibFileUI];
}

- (IBAction)chooseAutoOpenFile:(id) sender {
    NSOpenPanel * openPanel = [NSOpenPanel openPanel];
    [openPanel setPrompt:NSLocalizedString(@"Choose", @"Prompt for Choose panel")];
    [openPanel setCanChooseDirectories:NO];
    [openPanel setAllowsMultipleSelection:NO];
    [openPanel setAllowedFileTypes:@[@"bib"]];
    [openPanel beginSheetModalForWindow:[[self view] window] completionHandler:^(NSModalResponse result){
        if (result == NSModalResponseOK) {
            NSData *data = [[openPanel URL] bookmarkDataWithOptions:0 includingResourceValuesForKeys:nil relativeToURL:nil error:NULL];
            if (data) {
                [sud setObject:data forKey:BDSKDefaultBibFileBookmarkKey];
                [sud removeObjectForKey:BDSKDefaultBibFileAliasKey];
                [sud setInteger:3 forKey:BDSKStartupBehaviorKey];
                [self updateDefaultBibFileUI];
            }
        }
    }];
}

- (IBAction)changeEmailTemplate:(id)sender{
    NSInteger idx = [sender indexOfSelectedItem];
    NSString *style = idx == 0 ? @"" : [sender titleOfSelectedItem];
    if ([style isEqualToString:[sud stringForKey:BDSKEmailTemplateKey]] == NO) {
        [sud setObject:style forKey:BDSKEmailTemplateKey];
    }
}

- (void)updateEmailTemplateUI {
    NSString *currentStyle = [sud stringForKey:BDSKEmailTemplateKey];
    NSArray *styles = [BDSKTemplate allStyleNames];
    [emailTemplatePopup removeAllItems];
    [emailTemplatePopup addItemWithTitle:NSLocalizedString(@"Default BibTeX Format", @"Popup menu title for email format")];
    [emailTemplatePopup addItemsWithTitles:styles];
    if ([NSString isEmptyString:currentStyle]) {
        [emailTemplatePopup selectItemAtIndex:0];
    } else if ([styles containsObject:currentStyle]) {
        [emailTemplatePopup selectItemWithTitle:currentStyle];
    } else {
        [emailTemplatePopup selectItemAtIndex:0];
        [sud setObject:[styles objectAtIndex:0] forKey:BDSKEmailTemplateKey];
    }
}

- (void)handleExportTemplatesChanged:(NSNotification *)notification {
    [self updateEmailTemplateUI];
}

#pragma mark KVO

- (void)observeValueForUserDefaultsKey:(NSString *)key {
    if ([sud integerForKey:BDSKStartupBehaviorKey] == 3 && [[self defaultBibFile] isEqualToString:@""])
        [self chooseAutoOpenFile:nil];
}

@end
