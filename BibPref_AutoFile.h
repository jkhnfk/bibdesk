//
//  BibPref_AutoFile.h
//  BibDesk
//
//  Created by Michael McCracken on Wed Oct 08 2003.

/*
 This software is Copyright (c) 2003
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

@interface BibPref_AutoFile : BDSKPreferencePane <NSControlTextEditingDelegate> {
    NSTextField *papersFolderLocationTextField;
    NSButton *choosePapersFolderLocationButton;
    NSButton *fixedPapersFolderRadioButton;
    NSButton *relativesPapersFolderRadioButton;
    NSButton *filePapersAutomaticallyCheckButton;
    NSButton *warnOnMoveFolderCheckButton;
    NSTextField *formatField;
    NSPopUpButton *formatPresetPopUp;
    NSPopUpButton *formatRepositoryPopUp;
    NSButton *formatWarningButton;
    NSButton *formatLowercaseCheckButton;
    NSTextField *previewTextField;
    NSButton *cleanNothingRadioButton;
    NSButton *cleanBracesRadioButton;
    NSButton *cleanTeXRadioButton;
    NSButton *cleanWindowsRadioButton;
    NSButton *cleanNonASCIIRadioButton;
    NSTextField *previewDisplay;
    
    NSString *lastPapersFolderPath;
}

@property (nonatomic, nullable, strong) IBOutlet NSTextField *papersFolderLocationTextField;
@property (nonatomic, nullable, strong) IBOutlet NSButton *choosePapersFolderLocationButton;
@property (nonatomic, nullable, strong) IBOutlet NSButton *fixedPapersFolderRadioButton;
@property (nonatomic, nullable, strong) IBOutlet NSButton *relativePapersFolderRadioButton;
@property (nonatomic, nullable, strong) IBOutlet NSButton *filePapersAutomaticallyCheckButton;
@property (nonatomic, nullable, strong) IBOutlet NSButton *warnOnMoveFolderCheckButton;
@property (nonatomic, nullable, strong) IBOutlet NSTextField *formatField;
@property (nonatomic, nullable, strong) IBOutlet NSPopUpButton *formatPresetPopUp;
@property (nonatomic, nullable, strong) IBOutlet NSPopUpButton *formatRepositoryPopUp;
@property (nonatomic, nullable, strong) IBOutlet NSButton *formatWarningButton;
@property (nonatomic, nullable, strong) IBOutlet NSButton *formatLowercaseCheckButton;
@property (nonatomic, nullable, strong) IBOutlet NSTextField *previewTextField;
@property (nonatomic, nullable, strong) IBOutlet NSButton *cleanNothingRadioButton;
@property (nonatomic, nullable, strong) IBOutlet NSButton *cleanBracesRadioButton;
@property (nonatomic, nullable, strong) IBOutlet NSButton *cleanTeXRadioButton;
@property (nonatomic, nullable, strong) IBOutlet NSButton *cleanWindowsRadioButton;
@property (nonatomic, nullable, strong) IBOutlet NSButton *cleanNonASCIIRadioButton;
@property (nonatomic, nullable, strong) IBOutlet NSTextField *previewDisplay;

@property (nonatomic) BOOL hasPapersFolder;

- (IBAction)choosePapersFolderLocationAction:(nullable id)sender;
- (IBAction)localUrlFormatChanged:(nullable id)sender;
- (IBAction)localUrlFormatAdd:(nullable id)sender;
- (IBAction)localUrlHelp:(nullable id)sender;
- (IBAction)formatHelp:(nullable id)sender;
- (IBAction)showLocalUrlFormatWarning:(nullable id)sender;

@end


@interface BDSKFolderPathFormatter : NSFormatter @end

NS_ASSUME_NONNULL_END
