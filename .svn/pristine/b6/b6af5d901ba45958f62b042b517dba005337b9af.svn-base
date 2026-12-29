//  BibPref_General.h
//  BibDesk 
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

#import <Cocoa/Cocoa.h>
#import "BDSKPreferencePane.h"

NS_ASSUME_NONNULL_BEGIN

@interface BibPref_General : BDSKPreferencePane {
    NSButton *emptyStartupRadioButton;
    NSButton *nothingStartupRadioButton;
    NSButton *openStartupRadioButton;
    NSButton *fileStartupRadioButton;
    NSButton *savedStartupRadioButton;
    NSPopUpButton *emailTemplatePopup;
    NSButton *editOnPasteButton;
    NSButton *downloadImportedURLsButton;
    NSTextField *downloadedTypesTextField;
    NSButton *replaceDownloadedURLsButton;
    NSPopUpButton *checkForUpdatesButton;
    NSButton *warnOnDeleteButton;
    NSButton *warnOnRemovalFromGroupButton;
    NSButton *warnOnRenameGroupButton;
    NSButton *warnOnGenerateCiteKeysButton;
    NSButton *askToTrashFilesButton;
    NSTextField *defaultBibFileTextField;
    NSButton *defaultBibFileButton;
}

@property (nonatomic, nullable, strong) IBOutlet NSButton *emptyStartupRadioButton;
@property (nonatomic, nullable, strong) IBOutlet NSButton *nothingStartupRadioButton;
@property (nonatomic, nullable, strong) IBOutlet NSButton *openStartupRadioButton;
@property (nonatomic, nullable, strong) IBOutlet NSButton *fileStartupRadioButton;
@property (nonatomic, nullable, strong) IBOutlet NSButton *savedStartupRadioButton;
@property (nonatomic, nullable, strong) IBOutlet NSPopUpButton *emailTemplatePopup;
@property (nonatomic, nullable, strong) IBOutlet NSButton *editOnPasteButton;
@property (nonatomic, nullable, strong) IBOutlet NSButton *downloadImportedURLsButton;
@property (nonatomic, nullable, strong) IBOutlet NSTextField *downloadedTypesTextField;
@property (nonatomic, nullable, strong) IBOutlet NSButton *replaceDownloadedURLsButton;
@property (nonatomic, nullable, strong) IBOutlet NSPopUpButton *checkForUpdatesButton;
@property (nonatomic, nullable, strong) IBOutlet NSButton *warnOnDeleteButton;
@property (nonatomic, nullable, strong) IBOutlet NSButton *warnOnRemovalFromGroupButton;
@property (nonatomic, nullable, strong) IBOutlet NSButton *warnOnRenameGroupButton;
@property (nonatomic, nullable, strong) IBOutlet NSButton *warnOnGenerateCiteKeysButton;
@property (nonatomic, nullable, strong) IBOutlet NSButton *askToTrashFilesButton;
@property (nonatomic, nullable, strong) IBOutlet NSTextField *defaultBibFileTextField;
@property (nonatomic, nullable, strong) IBOutlet NSButton *defaultBibFileButton;

- (IBAction)setAutoOpenFilePath:(nullable id)sender;
- (IBAction)changeEmailTemplate:(nullable id)sender;
- (IBAction)chooseAutoOpenFile:(nullable id) sender;
- (IBAction)changeUpdateInterval:(nullable id)sender;

@end

NS_ASSUME_NONNULL_END
