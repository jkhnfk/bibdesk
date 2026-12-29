//
//  BDSKFieldSheetController.h
//  BibDesk
//
//  Created by Christiaan Hofman on 3/18/06.
/*
 This software is Copyright (c) 2005
 Christiaan Hofman. All rights reserved.

 Redistribution and use in source and binary forms, with or without
 modification, are permitted provided that the following conditions
 are met:

 - Redistributions of source code must retain the above copyright
   notice, this list of conditions and the following disclaimer.

 - Redistributions in binary form must reproduce the above copyright
    notice, this list of conditions and the following disclaimer in
    the documentation and/or other materials provided with the
    distribution.

 - Neither the name of Christiaan Hofman nor the names of any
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

NS_ASSUME_NONNULL_BEGIN

@interface BDSKFieldSheetController : NSWindowController <NSTouchBarDelegate>
{
    NSObjectController *objectController;
    NSPopUpButton *selectedFieldPopUpButton;
    NSComboBox *chosenFieldComboBox;
    NSTextField *selectedFieldLabelField;
    NSTextField *chosenFieldLabelField;
    NSButton *defaultButton;
    NSButton *cancelButton;
    NSString *selectedField;
    NSString *selectedFieldLabel;
    NSArray<NSString *> *selectableFields;
    NSString *chosenField;
    NSString *chosenFieldLabel;
    NSArray<NSString *> *choosableFields;
    NSString *defaultButtonTitle;
    NSString *cancelButtonTitle;
}

+ (instancetype)fieldSheetControllerWithSelectableFields:(nullable NSArray<NSString *> *)selectableFields label:(nullable NSString *)selectedFieldLabel choosableFields:(nullable NSArray<NSString *> *)choosableFields label:(nullable NSString *)chosenFieldLabel;
+ (instancetype)fieldSheetControllerWithSelectableFields:(NSArray<NSString *> *)selectableFields label:(NSString *)selectedFieldLabel;
+ (instancetype)fieldSheetControllerWithChoosableFields:(NSArray <NSString *>*)choosableFields label:(NSString *)chosenFieldLabel;

@property (nonatomic, nullable, strong) IBOutlet NSObjectController *objectController;
@property (nonatomic, nullable, strong) IBOutlet NSPopUpButton *selectedFieldPopUpButton;
@property (nonatomic, nullable, strong) IBOutlet NSComboBox *chosenFieldComboBox;
@property (nonatomic, nullable, strong) IBOutlet NSTextField *selectedFieldLabelField;
@property (nonatomic, nullable, strong) IBOutlet NSTextField *chosenFieldLabelField;
@property (nonatomic, nullable, strong) IBOutlet NSButton *defaultButton;
@property (nonatomic, nullable, strong) IBOutlet NSButton *cancelButton;

@property (nonatomic, nullable, strong) NSString *selectedField;
@property (nonatomic, nullable, strong) NSString *selectedFieldLabel;
@property (nonatomic, nullable, copy) NSArray<NSString *> *selectableFields;

@property (nonatomic, nullable, strong) NSString *chosenField;
@property (nonatomic, nullable, strong) NSString *chosenFieldLabel;
@property (nonatomic, nullable, copy) NSArray<NSString *> *choosableFields;

@property (nonatomic, strong) NSString *defaultButtonTitle;
@property (nonatomic, strong) NSString *cancelButtonTitle;

@end

NS_ASSUME_NONNULL_END
