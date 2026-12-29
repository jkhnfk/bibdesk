// BibPref_Cite.h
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
#import <Cocoa/Cocoa.h>
#import "BDSKPreferencePane.h"

NS_ASSUME_NONNULL_BEGIN

@interface BibPref_Cite : BDSKPreferencePane <NSTextFieldDelegate>
{
    NSPopUpButton *defaultDragCopyPopup;
    NSPopUpButton *defaultDragCopyTemplatePopup;
    NSPopUpButton *alternateDragCopyPopup;
    NSPopUpButton *alternateDragCopyTemplatePopup;
    
    NSTextField *citeBehaviorLine;
    NSTextField *citeStringField;
    NSButton *singleRadioButton;
    NSButton *separateRadioButton;
    NSButton *multipleRadioButton;
    NSButton *prependTildeCheckButton;
    NSButton *texBracketRadioButton;
    NSButton *contextBracketRadioButton;
}

@property (nonatomic, nullable, strong) IBOutlet NSPopUpButton *defaultDragCopyPopup;
@property (nonatomic, nullable, strong) IBOutlet NSPopUpButton *defaultDragCopyTemplatePopup;
@property (nonatomic, nullable, strong) IBOutlet NSPopUpButton *alternateDragCopyPopup;
@property (nonatomic, nullable, strong) IBOutlet NSPopUpButton *alternateDragCopyTemplatePopup;
@property (nonatomic, nullable, strong) IBOutlet NSTextField *citeBehaviorLine;
@property (nonatomic, nullable, strong) IBOutlet NSTextField *citeStringField;
@property (nonatomic, nullable, strong) IBOutlet NSButton *singleRadioButton;
@property (nonatomic, nullable, strong) IBOutlet NSButton *separateRadioButton;
@property (nonatomic, nullable, strong) IBOutlet NSButton *multipleRadioButton;
@property (nonatomic, nullable, strong) IBOutlet NSButton *prependTildeCheckButton;
@property (nonatomic, nullable, strong) IBOutlet NSButton *texBracketRadioButton;
@property (nonatomic, nullable, strong) IBOutlet NSButton *contextBracketRadioButton;

@property (nonatomic) NSInteger bracketType;
@property (nonatomic, readonly) NSString *commandPrefix;

- (IBAction)changeDefaultDragCopyTemplate:(nullable id)sender;
- (IBAction)changeAlternateDragCopyTemplate:(nullable id)sender;

@end

@interface BDSKDragCopyCiteKeyFormatter : NSFormatter
@end

NS_ASSUME_NONNULL_END
