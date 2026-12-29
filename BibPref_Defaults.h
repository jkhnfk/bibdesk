// BibPref_Defaults 
// Created Michael McCracken, 2002 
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

@class BDSKMacroWindowController, BDSKTableView;

@interface BibPref_Defaults : BDSKPreferencePane <NSTableViewDelegate, NSTableViewDataSource>
{
    NSButton *useLocalUrlButton;
    NSButton *convertURLFieldsButton;
    NSButton *removeLocalFileFieldsButton;
    NSButton *removeRemoteURLFieldsButton;
    NSSegmentedControl *addRemoveDefaultFieldButton;
    NSWindow *globalMacroFileSheet;
    BDSKTableView *globalMacroFilesTableView;
    NSTableView *defaultFieldsTableView;
    NSButton *editGlobalMacroDefsButton;
    NSPopUpButton *localFileOptionPopup;
    NSPopUpButton *pdfViewerPopup;
    NSPopUpButton *downloadsFolderPopUp;
    NSMutableArray<NSMutableDictionary<NSString *, id> *> *customFieldsArray;
    NSMutableSet<NSString *> *customFieldsSet;
    NSMutableArray<NSString *> *globalMacroFiles;
    BDSKMacroWindowController *macroWC;
}

@property (nonatomic, nullable, strong) IBOutlet NSButton *useLocalUrlButton;
@property (nonatomic, nullable, strong) IBOutlet NSButton *convertURLFieldsButton;
@property (nonatomic, nullable, strong) IBOutlet NSButton *removeLocalFileFieldsButton;
@property (nonatomic, nullable, strong) IBOutlet NSButton *removeRemoteURLFieldsButton;
@property (nonatomic, nullable, strong) IBOutlet NSSegmentedControl *addRemoveDefaultFieldButton;
@property (nonatomic, nullable, strong) IBOutlet NSWindow *globalMacroFileSheet;
@property (nonatomic, nullable, strong) IBOutlet BDSKTableView *globalMacroFilesTableView;
@property (nonatomic, nullable, strong) IBOutlet NSTableView *defaultFieldsTableView;
@property (nonatomic, nullable, strong) IBOutlet NSButton *editGlobalMacroDefsButton;
@property (nonatomic, nullable, strong) IBOutlet NSPopUpButton *localFileOptionPopup;
@property (nonatomic, nullable, strong) IBOutlet NSPopUpButton *pdfViewerPopup;
@property (nonatomic, nullable, strong) IBOutlet NSPopUpButton *downloadsFolderPopUp;

@property (nonatomic) BOOL convertURLFields;

- (IBAction)changeFieldName:(nullable id)sender;
- (IBAction)changeFieldType:(nullable id)sender;
- (IBAction)changeFieldIsDefault:(nullable id)sender;
- (IBAction)changeGlobalMacroFile:(nullable id)sender;

- (IBAction)addRemoveDefaultField:(nullable id)sender;
- (IBAction)showTypeInfoEditor:(nullable id)sender;

- (IBAction)showMacrosWindow:(nullable id)sender;
- (IBAction)showMacroFileWindow:(nullable id)sender;
- (IBAction)closeMacroFileWindow:(nullable id)sender;
- (IBAction)addRemoveGlobalMacroFile:(nullable id)sender;
- (IBAction)changeDefaultPDFViewer:(nullable id)sender;
- (IBAction)chooseDownloadsFolder:(nullable id)sender;

@end

NS_ASSUME_NONNULL_END
