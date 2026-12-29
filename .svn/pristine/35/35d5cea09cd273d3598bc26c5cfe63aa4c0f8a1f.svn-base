//
//  BibPref_Files.m
//  BibDesk
//
//  Created by Adam Maxwell on 01/02/05.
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

#import "BibPref_Files.h"
#import "BDSKStringConstants.h"
#import "BDSKStringEncodingManager.h"
#import "BDSKAppController.h"
#import "BDSKCharacterConversion.h"
#import "BDSKConverter.h"
#import "BDSKErrorObjectController.h"
#import "NSFileManager_BDSKExtensions.h"
#import "NSWindowController_BDSKExtensions.h"
#import "BDSKDocumentController.h"
#import "BDSKApplication.h"

#define BDSKDivideBySixtyTransformerName @"BDSKDivideBySixty"


@interface BDSKDivideBySixtyTransformer : NSValueTransformer
@end


@implementation BibPref_Files

@synthesize showErrorsCheckButton, encodingPopUp, shouldTeXifyCheckButton, saveAnnoteAndAbstractAtEndButton, useNormalizedNamesButton, useTemplateFileButton, outputTemplateFileButton, autosaveInPlaceRadioButton, autosaveBackupRadioButton, neverAutosaveRadioButton, autosaveTimeStepper, autosaveTimeField;

+ (void)initialize {
    BDSKINITIALIZE;
    [NSValueTransformer setValueTransformer:[[BDSKDivideBySixtyTransformer alloc] init] forName:BDSKDivideBySixtyTransformerName];
}

- (void)viewDidLoad {
    [super viewDidLoad];
    
    [encodingPopUp setEncoding:[sud integerForKey:BDSKDefaultStringEncodingKey]];
    
    [self addObserverForUserDefaultsKey:BDSKAutosaveTimeIntervalKey];
    [self addObserverForUserDefaultsKey:BDSKAutosaveOptionKey];
}

- (void)defaultsDidRevert {
    // reset UI, but only if we loaded the nib
    if ([self isViewLoaded]) {
        [encodingPopUp setEncoding:[sud integerForKey:BDSKDefaultStringEncodingKey]];
    }
}

- (IBAction)setDefaultStringEncoding:(id)sender{    
    [sud setInteger:[(BDSKEncodingPopUpButton *)sender encoding] forKey:BDSKDefaultStringEncodingKey];
}

- (IBAction)editTemplateFile:(id)sender{
    NSURL *templateURL = [[[NSFileManager defaultManager] applicationSupportDirectoryURL] URLByAppendingPathComponent:@"template.txt" isDirectory:NO];
    if (NO == [[NSWorkspace sharedWorkspace] openURL:templateURL] &&
        NO == [[NSWorkspace sharedWorkspace] openURLs:@[templateURL] withAppBundleIdentifier:@"com.apple.TextEdit" options:NSWorkspaceLaunchDefault additionalEventParamDescriptor:nil launchIdentifiers:NULL])
        NSBeep();
}

- (IBAction)resetTemplateFile:(id)sender{
    NSAlert *alert = [[NSAlert alloc] init];
    [alert setMessageText:NSLocalizedString(@"Reset the default template file to its original value?", @"Message in alert dialog when resetting bibtex template files")];
	[alert setInformativeText:NSLocalizedString(@"Choosing Reset will restore the original content of the template file.", @"Informative text in alert dialog")];
    [alert addButtonWithTitle:NSLocalizedString(@"OK", @"Button title")];
    [alert addButtonWithTitle:NSLocalizedString(@"Cancel", @"Button title")];
    [alert beginSheetModalForWindow:[[self view] window] completionHandler:^(NSModalResponse returnCode){
        if (returnCode == NSAlertFirstButtonReturn)
            // copy template.txt file from the bundle
            [[NSFileManager defaultManager] copyFileFromSharedSupportToApplicationSupport :@"template.txt" overwrite:YES];
    }];
}

- (IBAction)showConversionEditor:(id)sender{
	[[BDSKCharacterConversion sharedConversionEditor] beginSheetModalForWindow:[[self view] window] completionHandler:nil];
}

- (IBAction)resetConversions:(id)sender{
    NSAlert *alert = [[NSAlert alloc] init];
    [alert setMessageText:NSLocalizedString(@"Reset character conversions to their original value?", @"Message in alert dialog when resetting custom character conversions")];
	[alert setInformativeText:NSLocalizedString(@"Choosing Reset will erase all custom character conversions.", @"Informative text in alert dialog")];
    [alert addButtonWithTitle:NSLocalizedString(@"OK", @"Button title")];
    [alert addButtonWithTitle:NSLocalizedString(@"Cancel", @"Button title")];
    [alert beginSheetModalForWindow:[[self view] window] completionHandler:^(NSModalResponse returnCode){
        if (returnCode == NSAlertFirstButtonReturn) {
            NSFileManager *fileManager = [NSFileManager defaultManager];
            NSURL *conversionsFileURL = [[fileManager applicationSupportDirectoryURL] URLByAppendingPathComponent:CHARACTER_CONVERSION_FILENAME isDirectory:NO];
            if([conversionsFileURL checkResourceIsReachableAndReturnError:NULL])
                [fileManager removeItemAtURL:conversionsFileURL error:NULL];
            // tell the converter to reload its dictionaries
            [[BDSKConverter sharedConverter] loadDict];
        }
    }];
}

- (void)observeValueForUserDefaultsKey:(NSString *)key {
    if ([key isEqualToString:BDSKAutosaveTimeIntervalKey]) {
        BDSKDocumentController *sdc = [NSDocumentController sharedDocumentController];
        if ([sdc autosavesInPlace] == NO)
            [sdc setAutosavingDelay:[sud integerForKey:BDSKAutosaveTimeIntervalKey]];
    } else if ([key isEqualToString:BDSKAutosaveOptionKey]) {
        NSInteger autosaveOption = [sud integerForKey:BDSKAutosaveOptionKey];
        BDSKDocumentController *sdc = [NSDocumentController sharedDocumentController];
        BOOL autosavesInPlace = [sdc autosavesInPlace];
        
        if (autosavesInPlace != (autosaveOption == 0)) {
            NSAlert *alert = [[NSAlert alloc] init];
            [alert setMessageText:NSLocalizedString(@"Changes to autosaving take effect after restarting BibDesk", @"Message in alert dialog")];
            [alert setInformativeText:NSLocalizedString(@"Do you want to restart BibDesk now, or continue with the old settings?", @"Informative text in alert dialog")];
            [alert addButtonWithTitle:NSLocalizedString(@"Restart", @"Button title")];
            [alert addButtonWithTitle:NSLocalizedString(@"Continue", @"Button title")];
            if ([[[self view] window] isVisible]) {
                [alert beginSheetModalForWindow:[[self view] window] completionHandler:^(NSModalResponse returnCode){
                    if (returnCode == NSAlertFirstButtonReturn)
                        [NSApp relaunch];
                }];
            } else if ([alert runModal] == NSAlertFirstButtonReturn) {
                [NSApp relaunch];
            }
        } else if (autosavesInPlace == NO) {
            [sdc setAutosavingDelay:autosaveOption == 1 ? (NSTimeInterval)[sud integerForKey:BDSKAutosaveTimeIntervalKey] : 0.0];
        }
    }
}

@end


@implementation BDSKDivideBySixtyTransformer

+ (Class)transformedValueClass { return [NSNumber class]; }

+ (BOOL)allowsReverseTransformation { return YES; }

- (id)transformedValue:(id)value {
    return [NSNumber numberWithDouble:[value doubleValue] / 60.0];
}

- (id)reverseTransformedValue:(id)value {
    return [NSNumber numberWithDouble:[value doubleValue] * 60.0];
}

@end
