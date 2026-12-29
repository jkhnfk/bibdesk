//
//  BibPref_Display.h
//  Bibdesk
//
//  Created by Adam Maxwell on 07/25/05.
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
#import "BDSKPreferenceController.h"

NS_ASSUME_NONNULL_BEGIN

@class BDSKFontWell;

@interface BibPref_Display : BDSKPreferencePane {
    NSComboBox *previewMaxNumberComboBox;
    
    BDSKFontWell *publicationsFontWell;
    BDSKFontWell *groupsFontWell;
    BDSKFontWell *personsFontWell;
    BDSKFontWell *abstractFontWell;
    
    NSTextField *ignoredSortTermsField;

    NSButton *displayGroupCountButton;
    
    NSButton *authorFirstNameButton;
    NSButton *authorAbbreviateButton;
    NSButton *authorLastNameFirstButton;
    
    BOOL updatingFont;
}

@property (nonatomic, nullable, strong) IBOutlet NSComboBox *previewMaxNumberComboBox;
@property (nonatomic, nullable, strong) IBOutlet BDSKFontWell *publicationsFontWell;
@property (nonatomic, nullable, strong) IBOutlet BDSKFontWell *groupsFontWell;
@property (nonatomic, nullable, strong) IBOutlet BDSKFontWell *personsFontWell;
@property (nonatomic, nullable, strong) IBOutlet BDSKFontWell *abstractFontWell;
@property (nonatomic, nullable, strong) IBOutlet NSTextField *ignoredSortTermsField;
@property (nonatomic, nullable, strong) IBOutlet NSButton *displayGroupCountButton;
@property (nonatomic, nullable, strong) IBOutlet NSButton *authorFirstNameButton;
@property (nonatomic, nullable, strong) IBOutlet NSButton *authorAbbreviateButton;
@property (nonatomic, nullable, strong) IBOutlet NSButton *authorLastNameFirstButton;

- (IBAction)changePublicationsFont:(nullable id)sender;
- (IBAction)changeGroupsFont:(nullable id)sender;
- (IBAction)changePersonsFont:(nullable id)sender;
- (IBAction)changeAbstractFont:(nullable id)sender;

@end

NS_ASSUME_NONNULL_END
