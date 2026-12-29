//
//  BDSKTypeInfoEditor.h
//  BibDesk
//
//  Created by Christiaan Hofman on 5/4/05.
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

@interface BDSKTypeInfoEditor : NSWindowController <NSTableViewDelegate, NSTableViewDataSource, NSSplitViewDelegate, NSTouchBarDelegate> {
    NSTableView *typeTableView;
    NSTableView *requiredTableView;
    NSTableView *optionalTableView;
    NSSegmentedControl *addRemoveTypeButton;
    NSSegmentedControl *addRemoveRequiredButton;
    NSSegmentedControl *addRemoveOptionalButton;
    NSButton *revertCurrentToDefaultButton;
    NSButton *revertAllToDefaultButton;
    NSButton *canEditDefaultTypesButton;
    NSButton *okButton;
    NSButton *cancelButton;
	NSMutableDictionary<NSString *, NSDictionary<NSString *, NSMutableArray<NSString *> *> *> *fieldsForTypesDict;
	NSMutableArray<NSString *> *types;
	NSMutableArray<NSString *> *currentRequiredFields;
	NSMutableArray<NSString *> *currentOptionalFields;
	NSArray<NSString *> *currentDefaultRequiredFields;
	NSArray<NSString *> *currentDefaultOptionalFields;
	NSString *currentType;
    BOOL canEditDefaultTypes;
}

@property (class, nonatomic, readonly) BDSKTypeInfoEditor *sharedTypeInfoEditor;

@property (nonatomic, nullable, strong) IBOutlet NSTableView *typeTableView;
@property (nonatomic, nullable, strong) IBOutlet NSTableView *requiredTableView;
@property (nonatomic, nullable, strong) IBOutlet NSTableView *optionalTableView;
@property (nonatomic, nullable, strong) IBOutlet NSSegmentedControl *addRemoveTypeButton;
@property (nonatomic, nullable, strong) IBOutlet NSSegmentedControl *addRemoveRequiredButton;
@property (nonatomic, nullable, strong) IBOutlet NSSegmentedControl *addRemoveOptionalButton;
@property (nonatomic, nullable, strong) IBOutlet NSButton *revertCurrentToDefaultButton;
@property (nonatomic, nullable, strong) IBOutlet NSButton *revertAllToDefaultButton;
@property (nonatomic, nullable, strong) IBOutlet NSButton *canEditDefaultTypesButton;
@property (nonatomic, nullable, strong) IBOutlet NSButton *okButton;
@property (nonatomic, nullable, strong) IBOutlet NSButton *cancelButton;

- (void)revertTypes;

- (void)addType:(NSString *)newType withFields:(nullable NSDictionary<NSString *, NSArray<NSString *> *> *)fieldsDict;
- (void)insertType:(NSString *)newType withFields:(nullable NSDictionary<NSString *, NSArray<NSString *> *> *)fieldsDict atIndex:(NSUInteger)index;

@property (nonatomic, nullable, strong) NSString *currentType;

- (IBAction)addRemoveType:(nullable id)sender;
- (IBAction)addRemoveRequired:(nullable id)sender;
- (IBAction)addRemoveOptional:(nullable id)sender;
- (IBAction)revertCurrentToDefault:(nullable id)sender;
- (IBAction)revertAllToDefault:(nullable id)sender;
- (IBAction)changeCanEditDefaultTypes:(nullable id)sender;
- (IBAction)changeType:(nullable id)sender;
- (IBAction)changeRequiredField:(nullable id)sender;
- (IBAction)changeOptionalField:(nullable id)sender;

- (BOOL)canEditType:(NSString *)type;
- (BOOL)canEditField:(NSString *)field;
- (void)updateButtons;

@end

NS_ASSUME_NONNULL_END
