//
//  BDSKFilterController.h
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
#import "BDSKFilter.h"

NS_ASSUME_NONNULL_BEGIN

@class BDSKConditionController;

@interface BDSKFilterController : NSWindowController <NSTouchBarDelegate> {
    NSView *conditionsView;
    NSLayoutConstraint *widthConstraint;
    NSMutableArray<NSLayoutConstraint *> *verticalConstraints;
    NSButton *okButton;
    NSButton *cancelButton;
	NSMutableArray<BDSKConditionController *> *conditionControllers;
	BDSKConjunction conjunction;
    NSUndoManager *undoManager;
}

- (instancetype)initWithFilter:(BDSKFilter *)aFilter NS_DESIGNATED_INITIALIZER;

- (nullable instancetype)initWithCoder:(NSCoder *)coder NS_UNAVAILABLE;

@property (nonatomic, nullable, strong) IBOutlet NSView *conditionsView;
@property (nonatomic, nullable, strong) IBOutlet NSLayoutConstraint *widthConstraint;
@property (nonatomic, nullable, strong) IBOutlet NSButton *okButton;
@property (nonatomic, nullable, strong) IBOutlet NSButton *cancelButton;

- (void)insertNewConditionAfter:(BDSKConditionController *)aConditionController;
- (void)removeConditionController:(BDSKConditionController *)aConditionController;

@property (nonatomic, readonly) NSArray<BDSKConditionController *> *conditionControllers;
- (void)insertObject:(BDSKConditionController *)newController inConditionControllersAtIndex:(NSUInteger)index;
- (void)removeObjectFromConditionControllersAtIndex:(NSUInteger)index;

@property (nonatomic) BDSKConjunction conjunction;
@property (nonatomic, readonly) NSArray<BDSKCondition *> *conditions;
@property (nonatomic, readonly) BOOL hasMultipleConditions;

- (BOOL)commitEditing;

@property (nonatomic, readonly) NSUndoManager *undoManager;

@end

NS_ASSUME_NONNULL_END
