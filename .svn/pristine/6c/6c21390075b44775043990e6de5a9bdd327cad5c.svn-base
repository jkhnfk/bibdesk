//
//  BibPref_Files.h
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

#import <Cocoa/Cocoa.h>
#import "BDSKPreferencePane.h"

NS_ASSUME_NONNULL_BEGIN

@class BDSKEncodingPopUpButton;

@interface BibPref_Files : BDSKPreferencePane {
    NSButton *showErrorsCheckButton;
    BDSKEncodingPopUpButton *encodingPopUp;
    NSButton *shouldTeXifyCheckButton;
    NSButton *saveAnnoteAndAbstractAtEndButton;
    NSButton *useNormalizedNamesButton;
    NSButton *useTemplateFileButton;
    NSButton *outputTemplateFileButton;
    NSButton *autosaveInPlaceRadioButton;
    NSButton *autosaveBackupRadioButton;
    NSButton *neverAutosaveRadioButton;
    NSStepper *autosaveTimeStepper;
    NSTextField *autosaveTimeField;
}

@property (nonatomic, nullable, strong) IBOutlet NSButton *showErrorsCheckButton;
@property (nonatomic, nullable, strong) IBOutlet BDSKEncodingPopUpButton *encodingPopUp;
@property (nonatomic, nullable, strong) IBOutlet NSButton *shouldTeXifyCheckButton;
@property (nonatomic, nullable, strong) IBOutlet NSButton *saveAnnoteAndAbstractAtEndButton;
@property (nonatomic, nullable, strong) IBOutlet NSButton *useNormalizedNamesButton;
@property (nonatomic, nullable, strong) IBOutlet NSButton *useTemplateFileButton;
@property (nonatomic, nullable, strong) IBOutlet NSButton *outputTemplateFileButton;
@property (nonatomic, nullable, strong) IBOutlet NSButton *autosaveInPlaceRadioButton;
@property (nonatomic, nullable, strong) IBOutlet NSButton *autosaveBackupRadioButton;
@property (nonatomic, nullable, strong) IBOutlet NSButton *neverAutosaveRadioButton;
@property (nonatomic, nullable, strong) IBOutlet NSStepper *autosaveTimeStepper;
@property (nonatomic, nullable, strong) IBOutlet NSTextField *autosaveTimeField;

- (IBAction)setDefaultStringEncoding:(nullable id)sender;
- (IBAction)editTemplateFile:(nullable id)sender;
- (IBAction)resetTemplateFile:(nullable id)sender;
- (IBAction)showConversionEditor:(nullable id)sender;
- (IBAction)resetConversions:(nullable id)sender;

@end

NS_ASSUME_NONNULL_END
