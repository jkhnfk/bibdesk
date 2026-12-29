// BibPref_TeX.m
// BibDesk
// Created by Michael McCracken, 2002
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

#import "BibPref_TeX.h"
#import "BDSKStringConstants.h"
#import "BDSKAppController.h"
#import "BDSKStringEncodingManager.h"
#import "BDSKPreviewer.h"
#import "NSFileManager_BDSKExtensions.h"
#import "NSWindowController_BDSKExtensions.h"
#import "BDSKStringConstants.h"
#import "BDSKPreferenceController.h"
#import "NSColor_BDSKExtensions.h"

#define BDSK_TEX_DOWNLOAD_URL @"https://tug.org/mactex/"

#define BDSKCommandPathColorTransformerName @"BDSKCommandPathColor"

static NSSet *standardStyles = nil;

static BOOL isValidExecutableCommand(NSString *command, NSString **error) {
    BOOL isDir;
    BOOL isValidPath = NO;
    NSUInteger spaceLoc = [command rangeOfString:@" "].location;
    if (spaceLoc != NSNotFound)
        command = [command substringToIndex:spaceLoc];
    if ([[NSFileManager defaultManager] fileExistsAtPath:command isDirectory:&isDir] && NO == isDir)
        isValidPath = [[NSFileManager defaultManager] isExecutableFileAtPath:command];
    if (isValidPath == NO && error) *error = [NSString stringWithFormat:NSLocalizedString(@"File \"%@\" does not exist or is not executable.", @"Error description"), command];
    return isValidPath;
}

@interface BDSKCommandPathColorTransformer : NSValueTransformer
@end


@implementation BibPref_TeX

@synthesize usesTeXButton, texBinaryPathField, bibtexBinaryPathField, bibTeXStyleField, encodingPopUpButton;

+ (void)initialize{
    BDSKINITIALIZE;
    // contents of /usr/local/gwTeX/texmf.texlive/bibtex/bst/base
    standardStyles = [[NSSet alloc] initWithObjects:@"abbrv", @"acm", @"alpha", @"apalike", @"ieeetr", @"plain", @"siam", @"unsrt", nil];
    [NSValueTransformer setValueTransformer:[[BDSKCommandPathColorTransformer alloc] init] forName:BDSKCommandPathColorTransformerName];
}

- (void)updateUI {
    [bibTeXStyleField addItemsWithObjectValues:@[@"abbrv", @"abbrvnat", @"acm", @"alpha", @"amsalpha", @"amsplain", @"apalike", @"gerabbrv", @"geralpha", @"gerapali", @"gerplain", @"ieeetr", @"jurabib", @"jureco", @"plain", @"plainnat", @"plabbrv", @"plalpha", @"plplain", @"siam", @"unsrt"]];
    [bibTeXStyleField setStringValue:[sud stringForKey:BDSKBibTeXStyleKey]];
    [encodingPopUpButton setEncoding:[sud integerForKey:BDSKTeXPreviewFileEncodingKey]];
}

- (void)viewDidLoad {
    [super viewDidLoad];
    
    [self addObserverForUserDefaultsKey:BDSKTeXBinPathKey];
    [self addObserverForUserDefaultsKey:BDSKBibTeXBinPathKey];
    [self addObserverForUserDefaultsKey:BDSKUsesTeXKey];
    
    [self updateUI];
}

- (void)defaultsDidRevert {
    // reset UI, but only if we loaded the nib
    if ([self isViewLoaded]) {
        [self updateUI];
    }
}

- (BOOL)alertShowHelp:(NSAlert *)alert;
{
    [preferenceController showHelp:nil];
    return YES;
}

- (IBAction)changeStyle:(id)sender{
    NSString *newStyle = [sender stringValue];
    NSString *oldStyle = [sud stringForKey:BDSKBibTeXStyleKey];
    if ([newStyle isEqualToString:oldStyle] == NO) {
        if ([standardStyles containsObject:newStyle]){
            [sud setObject:[sender stringValue] forKey:BDSKBibTeXStyleKey];
        } else {
            NSAlert *alert = [[NSAlert alloc] init];
            [alert setMessageText:NSLocalizedString(@"This is a not a standard BibTeX style", @"Message in alert dialog")];
            [alert setInformativeText:NSLocalizedString(@"This style is not one of the standard 8 BibTeX styles.  As such, it may require editing the TeX template manually to add necessary \\usepackage commands.", @"Informative text in alert dialog")];
            [alert addButtonWithTitle:NSLocalizedString(@"Use Anyway", @"Button title")];
            [alert addButtonWithTitle:NSLocalizedString(@"Edit TeX template", @"Button title")];
            [alert addButtonWithTitle:NSLocalizedString(@"Use Previous", @"Button title")];
            // for the help delegate method
            [alert setShowsHelp:YES];
            [alert setDelegate:self];
            [alert beginSheetModalForWindow:[[self view] window] completionHandler:^(NSModalResponse returnCode){
                if (NSAlertFirstButtonReturn == returnCode) {
                    [sud setObject:newStyle forKey:BDSKBibTeXStyleKey];
                } else if (NSAlertSecondButtonReturn == returnCode) {
                    [sud setObject:newStyle forKey:BDSKBibTeXStyleKey];
                    [self openTeXPreviewFile:self];
                } else {
                    [bibTeXStyleField setStringValue:oldStyle];
                }
            }];
        }
    }
}

- (IBAction)openTeXPreviewFile:(id)sender{
    // Edit the TeX template in the Application Support folder
    NSURL *applicationSupportURL = [[NSFileManager defaultManager] applicationSupportDirectoryURL];
    
    // edit the previewtemplate.tex file, so the bibpreview.tex is only edited by PDFPreviewer
    NSURL *fileURL = [applicationSupportURL URLByAppendingPathComponent:@"previewtemplate.tex" isDirectory:NO];
    
    if([fileURL checkResourceIsReachableAndReturnError:NULL] == NO)
        [[NSFileManager defaultManager] copyFileFromSharedSupportToApplicationSupport:@"previewtemplate.tex" overwrite:NO];
    
    if([[NSWorkspace sharedWorkspace] openURL:fileURL] == NO && [[NSWorkspace sharedWorkspace] openURLs:@[fileURL] withAppBundleIdentifier:@"com.apple.textedit" options:0 additionalEventParamDescriptor:nil launchIdentifiers:NULL] == NO) {
        NSAlert *alert = [[NSAlert alloc] init];
        [alert setMessageText:NSLocalizedString(@"Unable to Open File", @"Message in alert dialog when unable to open file")];
        [alert setInformativeText:NSLocalizedString(@"The system was unable to find an application to open the TeX template file.  Choose \"Reveal\" to show the template in the Finder.", @"Informative text in alert dialog")];
        [alert addButtonWithTitle:NSLocalizedString(@"Reveal", @"Button title")];
        [alert addButtonWithTitle:NSLocalizedString(@"Cancel", @"Button title")];
        [alert beginSheetModalForWindow:[[self view] window] completionHandler:^(NSModalResponse returnCode){
            if(returnCode == NSAlertFirstButtonReturn)
                [[NSWorkspace sharedWorkspace] activateFileViewerSelectingURLs:@[fileURL]];
        }];
    }
}

- (IBAction)resetTeXPreviewFile:(id)sender{
    NSAlert *alert = [[NSAlert alloc] init];
    [alert setMessageText:NSLocalizedString(@"Reset TeX template to its original value?", @"Message in alert dialog when resetting preview TeX template file")];
	[alert setInformativeText:NSLocalizedString(@"Choosing Reset will revert the TeX template file to its original content.", @"Informative text in alert dialog")];
    [alert addButtonWithTitle:NSLocalizedString(@"OK", @"Button title")];
    [alert addButtonWithTitle:NSLocalizedString(@"Cancel", @"Button title")];
    [alert beginSheetModalForWindow:[[self view] window] completionHandler:^(NSModalResponse returnCode){
        if (returnCode == NSAlertFirstButtonReturn)
            // copy previewtemplate.tex file from the bundle
            [[NSFileManager defaultManager] copyFileFromSharedSupportToApplicationSupport:@"previewtemplate.tex" overwrite:YES];
    }];
}

- (IBAction)downloadTeX:(id)sender {
	[[NSWorkspace sharedWorkspace] openURL:[NSURL URLWithString:BDSK_TEX_DOWNLOAD_URL]];
}

- (IBAction)changeDefaultTeXEncoding:(id)sender{
    [sud setInteger:[(BDSKEncodingPopUpButton *)sender encoding] forKey:BDSKTeXPreviewFileEncodingKey];
}

#pragma mark KVO

- (void)observeValueForUserDefaultsKey:(NSString *)key {
    if ([key isEqualToString:BDSKTeXBinPathKey] || [key isEqualToString:BDSKBibTeXBinPathKey]) {
        NSString *error = nil;
        if ([[[self view] window] isVisible] && NO == isValidExecutableCommand([sud stringForKey:key], &error)) {
            NSAlert *alert = [[NSAlert alloc] init];
            [alert setMessageText:NSLocalizedString(@"Invalid Path",@"Message in alert dialog when binary path for TeX preview is invalid")];
            [alert setInformativeText:error];
            [alert beginSheetModalForWindow:[[self view] window] completionHandler:NULL];
        }
    } else if ([key isEqualToString:BDSKUsesTeXKey] && [sud boolForKey:BDSKUsesTeXKey] == NO && [BDSKPreviewer isSharedPreviewerVisible]) {
        // hide preview panel if necessary
        [[BDSKPreviewer sharedPreviewer] hideWindow:self];
    }
}

@end


@implementation BDSKCommandPathColorTransformer

+ (Class)transformedValueClass {
    return [NSColor class];
}

+ (BOOL)allowsReverseTransformation {
    return NO;
}

- (id)transformedValue:(id)value {
    if (isValidExecutableCommand(value, NULL))
        return [NSColor controlTextColor];
    else
        return [NSColor systemRedColor];
}

@end
