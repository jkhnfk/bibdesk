//
//  BDSKConditionController.h
//  Bibdesk
//
//  Created by Christiaan Hofman on 17/3/05.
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

@class BDSKMutableCondition, BDSKFilterController, BDSKRatingButton;

@interface BDSKConditionController : NSViewController {
    NSComboBox *keyComboBox;
    NSPopUpButton *comparisonPopUp;
    NSPopUpButton *attachmentComparisonPopUp;
    NSPopUpButton *dateComparisonPopUp;
    NSTextField *valueTextField;
    NSTextField *countTextField;
    NSTextField *numberTextField;
    NSTextField *andNumberTextField;
    NSTextField *dateTextField;
    NSTextField *toDateTextField;
    NSTextField *agoText;
    NSPopUpButton *periodPopUp;
    NSButton *booleanButton;
    NSButton *triStateButton;
    BDSKRatingButton *ratingButton;
    NSColorWell *colorWell;
    NSView *comparisonView;
    NSView *valueView;
    NSButton *addButton;
    NSButton *removeButton;
    NSLayoutConstraint *comparisonWidthConstraint;
    NSLayoutConstraint *valueWidthConstraint;
    NSLayoutConstraint *stringvalueWidthConstraint;
    NSArray<NSView *> *retainedViews;
	__weak BDSKFilterController *filterController;
	NSArray<NSString *> *keys;
    BOOL isObserving;
}

@property (nonatomic, nullable, strong) IBOutlet NSComboBox *keyComboBox;
@property (nonatomic, nullable, strong) IBOutlet NSPopUpButton *comparisonPopUp;
@property (nonatomic, nullable, strong) IBOutlet NSPopUpButton *attachmentComparisonPopUp;
@property (nonatomic, nullable, strong) IBOutlet NSPopUpButton *dateComparisonPopUp;
@property (nonatomic, nullable, strong) IBOutlet NSTextField *valueTextField;
@property (nonatomic, nullable, strong) IBOutlet NSTextField *countTextField;
@property (nonatomic, nullable, strong) IBOutlet NSTextField *numberTextField;
@property (nonatomic, nullable, strong) IBOutlet NSTextField *andNumberTextField;
@property (nonatomic, nullable, strong) IBOutlet NSTextField *dateTextField;
@property (nonatomic, nullable, strong) IBOutlet NSTextField *toDateTextField;
@property (nonatomic, nullable, strong) IBOutlet NSTextField *agoText;
@property (nonatomic, nullable, strong) IBOutlet NSPopUpButton *periodPopUp;
@property (nonatomic, nullable, strong) IBOutlet NSButton *booleanButton;
@property (nonatomic, nullable, strong) IBOutlet NSButton *triStateButton;
@property (nonatomic, nullable, strong) IBOutlet BDSKRatingButton *ratingButton;
@property (nonatomic, nullable, strong) IBOutlet NSColorWell *colorWell;
@property (nonatomic, nullable, strong) IBOutlet NSView *comparisonView;
@property (nonatomic, nullable, strong) IBOutlet NSView *valueView;
@property (nonatomic, nullable, strong) IBOutlet NSButton *addButton;
@property (nonatomic, nullable, strong) IBOutlet NSButton *removeButton;
@property (nonatomic, nullable, strong) IBOutlet NSLayoutConstraint *heightConstraint;
@property (nonatomic, nullable, strong) IBOutlet NSLayoutConstraint *comparisonWidthConstraint;
@property (nonatomic, nullable, strong) IBOutlet NSLayoutConstraint *valueWidthConstraint;
@property (nonatomic, nullable, strong) IBOutlet NSLayoutConstraint *stringvalueWidthConstraint;

- (instancetype)initWithCondition:(nullable BDSKMutableCondition *)aCondition NS_DESIGNATED_INITIALIZER;

- (instancetype)initWithNibName:(nullable NSString *)nibName bundle:(nullable NSBundle *)bundle NS_UNAVAILABLE;
- (nullable instancetype)initWithCoder:(NSCoder *)coder NS_UNAVAILABLE;

- (IBAction)changeRating:(nullable id)sender;

@property (nonatomic, nullable, weak) BDSKFilterController *filterController;

@property (nonatomic, nullable, readonly) BDSKMutableCondition *condition;

@property (nonatomic, readonly) NSArray<NSString *> *keys;

@end

NS_ASSUME_NONNULL_END
