//
//  BDSKConditionController.m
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

#import "BDSKConditionController.h"
#import "BDSKCondition.h"
#import "BDSKFilterController.h"
#import "BibItem.h"
#import "BDSKBooleanValueTransformer.h"
#import "BDSKRatingButton.h"
#import "NSInvocation_BDSKExtensions.h"
#import "BDSKFieldNameFormatter.h"
#import "NSColor_BDSKExtensions.h"
#import "NSDate_BDSKExtensions.h"

#define BDSKBooleanValueTransformerName @"BDSKBooleanFromString"
#define BDSKTriStateValueTransformerName @"BDSKTriStateFromString"
#define BDSKColorFromStringValueTransformerName @"BDSKColorFromString"

static char BDSKConditionControllerObservationContext;

@interface BDSKConditionController ()
- (void)startObserving;
- (void)stopObserving;
- (void)layoutValueControls;
- (void)layoutComparisonControls;
@end

@implementation BDSKConditionController

@synthesize keyComboBox, comparisonPopUp, attachmentComparisonPopUp, dateComparisonPopUp, valueTextField, countTextField, numberTextField, andNumberTextField, dateTextField, toDateTextField, agoText, periodPopUp, booleanButton, triStateButton, ratingButton, colorWell, comparisonView, valueView, addButton, removeButton, heightConstraint, comparisonWidthConstraint, valueWidthConstraint, stringvalueWidthConstraint, filterController, keys;
@dynamic condition;

+ (void)initialize
{
    BDSKINITIALIZE;
    [NSValueTransformer setValueTransformer:[[BDSKBooleanValueTransformer alloc] init] forName:BDSKBooleanValueTransformerName];
    [NSValueTransformer setValueTransformer:[[BDSKTriStateValueTransformer alloc] init] forName:BDSKTriStateValueTransformerName];
    [NSValueTransformer setValueTransformer:[[BDSKColorFromStringValueTransformer alloc] init] forName:BDSKColorFromStringValueTransformerName];
}

- (instancetype)init
{
    return [self initWithCondition:[[BDSKMutableCondition alloc] init]];
}

- (instancetype)initWithCondition:(BDSKMutableCondition *)aCondition
{
    self = [super initWithNibName:@"BDSKCondition" bundle:nil];
    if (self) {
        filterController = nil;
        [self setRepresentedObject:aCondition];
		
        BDSKTypeManager *typeMan = [BDSKTypeManager sharedManager];
        keys = [[typeMan allFieldNamesIncluding:@[BDSKDateAddedString, BDSKDateModifiedString, BDSKAllFieldsString, BDSKPubTypeString, BDSKAbstractString, BDSKAnnoteString, BDSKRssDescriptionString, BDSKLocalFileString, BDSKRemoteURLString, BDSKCrossrefString, BDSKColorLabelString]
                                      excluding:nil] copy];
    }
    return self;
}

- (void)dealloc
{
    //NSLog(@"dealloc conditionController");
    if (isObserving)
        BDSKENSURE_MAIN_THREAD(
            [self stopObserving];
        );
}

- (void)viewDidLoad {
    [super viewDidLoad];
    
    retainedViews = @[
        [dateComparisonPopUp superview],
        [attachmentComparisonPopUp superview],
        [comparisonPopUp superview],
        [valueTextField superview],
        [countTextField superview],
        [numberTextField superview],
        [andNumberTextField superview],
        [periodPopUp superview],
        [agoText superview],
        [dateTextField superview],
        [toDateTextField superview],
        [booleanButton superview],
        [triStateButton superview],
        [ratingButton superview],
        [colorWell superview]];
    
    // cannot set the controlSize of an NSColorWell in IB
    [colorWell setControlSize:NSControlSizeSmall];
    
    [ratingButton setRating:[[[self condition] stringValue] integerValue]];
    
    BDSKFieldNameFormatter *fieldFormatter = [[BDSKFieldNameFormatter alloc] init];
    [fieldFormatter setKnownFieldNames:keys];
	[keyComboBox setFormatter:fieldFormatter];
    
    CGFloat width = [[[comparisonPopUp superview] superview] fittingSize].width;
    [comparisonWidthConstraint setConstant:width];
    width = [[[valueTextField superview] superview] fittingSize].width;
    [valueWidthConstraint setConstant:width];
    [stringvalueWidthConstraint setConstant:width];
    
    NSDate *date = [[NSDate date] middleOfDay];
    [(NSDateFormatter *)[dateTextField formatter] setDefaultDate:date];
    [(NSDateFormatter *)[toDateTextField formatter] setDefaultDate:date];
    
    [self layoutComparisonControls];
    [self layoutValueControls];
}

// we could implement binding in BDSKRatingButton, but that's a lot of hassle and exposes us to the binding-to-owner bug
- (IBAction)changeRating:(id)sender {
    [[self condition] setStringValue:[NSString stringWithFormat:@"%ld", (long)[sender rating]]];
}

- (BDSKMutableCondition *)condition {
    return [self representedObject];
}

- (void)setFilterController:(BDSKFilterController *)controller {
    if (controller != filterController) {
        if (filterController)
            [self stopObserving];
        filterController = controller;
        if (filterController)
            [self startObserving];
    }
}

- (void)layoutValueControls {
    NSArray *controls = nil;
    switch ([[self condition] keyType]) {
        case BDSKConditionKeyDate:
            switch ([[self condition] dateComparison]) {
                case BDSKExactly: 
                    controls = @[numberTextField, periodPopUp, agoText];
                    break;
                case BDSKInLast: 
                case BDSKNotInLast: 
                    controls = @[numberTextField, periodPopUp];
                    break;
                case BDSKBetween: 
                    controls = @[numberTextField, andNumberTextField, periodPopUp, agoText];
                    break;
                case BDSKDate: 
                case BDSKAfterDate: 
                case BDSKBeforeDate: 
                    controls = @[dateTextField];
                    break;
                case BDSKInDateRange:
                    controls = @[dateTextField, toDateTextField];
                    break;
                default:
                    break;
            }
        break;
        case BDSKConditionKeyAttachment:
            switch ([[self condition] attachmentComparison]) {
                case BDSKCountEqual: 
                case BDSKCountNotEqual: 
                case BDSKCountLarger: 
                case BDSKCountSmaller: 
                    controls = @[countTextField];
                    break;
                case BDSKAttachmentContain: 
                case BDSKAttachmentNotContain: 
                case BDSKAttachmentStartWith: 
                case BDSKAttachmentEndWith: 
                    controls = @[valueTextField];
                    break;
                default:
                    break;
            }
        break;
        case BDSKConditionKeyBoolean:
            controls = @[booleanButton];
        break;
        case BDSKConditionKeyTriState:
            controls = @[triStateButton];
        break;
        case BDSKConditionKeyRating:
            controls = @[ratingButton];
            break;
        case BDSKConditionKeyColor:
            controls = @[colorWell];
        break;
        default:
            controls = @[valueTextField];
    }
    
    controls = [controls valueForKey:@"superview"];
    
    NSArray *currentControls = [valueView subviews];
    
    if ([controls isEqualToArray:currentControls] == NO) {
    
        currentControls = [currentControls copy];
        [currentControls makeObjectsPerformSelector:@selector(removeFromSuperview)];
        
        NSView *prevView = nil;
        
        for (NSView *aView in controls) {
            [valueView addSubview:aView];
            [NSLayoutConstraint activateConstraints:@[
                [[aView leadingAnchor] constraintEqualToAnchor:prevView ? [prevView trailingAnchor] : [valueView leadingAnchor]],
                [[aView topAnchor] constraintEqualToAnchor:[valueView topAnchor]],
                [[valueView bottomAnchor] constraintEqualToAnchor:[aView bottomAnchor]]
            ]];
            prevView = aView;
        }
    }
}

- (void)layoutComparisonControls {
    NSView *currentView = [[comparisonView subviews] firstObject];
    NSView *view = nil;
    switch ([[self condition] keyType]) {
        case BDSKConditionKeyDate:
            view = dateComparisonPopUp;
            break;
        case BDSKConditionKeyAttachment:
            view = attachmentComparisonPopUp;
            break;
        default:
            view = comparisonPopUp;
            break;
    }
    view = [view superview];
    if (view != currentView) {
        [currentView removeFromSuperview];
        [comparisonView addSubview:view];
        [NSLayoutConstraint activateConstraints:@[
            [[view leadingAnchor] constraintEqualToAnchor:[comparisonView leadingAnchor]],
            [[comparisonView trailingAnchor] constraintEqualToAnchor:[view trailingAnchor]],
            [[view topAnchor] constraintEqualToAnchor:[comparisonView topAnchor]],
            [[comparisonView bottomAnchor] constraintEqualToAnchor:[view bottomAnchor]]]];
    }
}

- (void)observeValueForKeyPath:(NSString *)keyPath ofObject:(id)object change:(NSDictionary *)change context:(void *)context {
    if (context == &BDSKConditionControllerObservationContext) {
        BDSKASSERT(object == [self condition]);
        if(object == [self condition]) {
            NSUndoManager *undoManager = [filterController undoManager];
            BDSKMutableCondition *condition = [self condition];
            id oldValue = [change objectForKey:NSKeyValueChangeOldKey];
            if (oldValue == [NSNull null])
                oldValue = nil;
            if ([keyPath isEqualToString:@"key"]){
                NSString *newValue = [change objectForKey:NSKeyValueChangeNewKey];
                if ((id)newValue == [NSNull null])
                    newValue = nil;
                BDSKConditionKeyType oldFieldType = BDSKKeyType(oldValue);
                BDSKConditionKeyType newFieldType = [object keyType];
                if(MIN(oldFieldType, BDSKConditionKeyString) != MIN(newFieldType, BDSKConditionKeyString))
                    [self layoutComparisonControls];
                if(oldFieldType != newFieldType) {
                    [self layoutValueControls];
                    if ([undoManager isUndoing] == NO && [undoManager isRedoing] == NO) {
                        [object setDefaultComparison];
                        [object setDefaultValue];
                    }
                }
                [[undoManager prepareWithInvocationTarget:condition] setKey:oldValue];
            } else if ([keyPath isEqualToString:@"dateComparison"]) {
                [self layoutValueControls];
                [[undoManager prepareWithInvocationTarget:condition] setDateComparison:[oldValue integerValue]];
            } else if ([keyPath isEqualToString:@"attachmentComparison"]) {
                [self layoutValueControls];
                [[undoManager prepareWithInvocationTarget:condition] setAttachmentComparison:[oldValue integerValue]];
            } else if ([keyPath isEqualToString:@"stringComparison"]) {
                [[undoManager prepareWithInvocationTarget:condition] setStringComparison:[oldValue integerValue]];
            } else if ([keyPath isEqualToString:@"stringValue"]) {
                [[undoManager prepareWithInvocationTarget:condition] setStringValue:oldValue];
                [ratingButton setRating:[[condition stringValue] integerValue]];
            } else if ([keyPath isEqualToString:@"countValue"]) {
                [[undoManager prepareWithInvocationTarget:condition] setCountValue:[oldValue integerValue]];
            } else if ([keyPath isEqualToString:@"numberValue"]) {
                [[undoManager prepareWithInvocationTarget:condition] setNumberValue:[oldValue integerValue]];
            } else if ([keyPath isEqualToString:@"andNumberValue"]) {
                [[undoManager prepareWithInvocationTarget:condition] setAndNumberValue:[oldValue integerValue]];
            } else if ([keyPath isEqualToString:@"periodValue"]) {
                [[undoManager prepareWithInvocationTarget:condition] setPeriodValue:[oldValue integerValue]];
            } else if ([keyPath isEqualToString:@"dateValue"]) {
                [[undoManager prepareWithInvocationTarget:condition] setDateValue:oldValue];
            } else if ([keyPath isEqualToString:@"toDateValue"]) {
                [[undoManager prepareWithInvocationTarget:condition] setToDateValue:oldValue];
            }
        }
    } else {
        [super observeValueForKeyPath:keyPath ofObject:object change:change context:context];
    }
}

- (void)startObserving {
    if (isObserving == NO) {
        BDSKCondition *condition = [self condition];
        if (condition) {
            [condition addObserver:self forKeyPath:@"key" options:NSKeyValueObservingOptionNew | NSKeyValueObservingOptionOld  context:&BDSKConditionControllerObservationContext];
            for (NSString *key in @[@"dateComparison", @"attachmentComparison", @"stringComparison", @"stringValue", @"countValue", @"numberValue", @"andNumberValue", @"periodValue", @"dateValue", @"toDateValue"])
                [condition addObserver:self forKeyPath:key options: NSKeyValueObservingOptionOld  context:&BDSKConditionControllerObservationContext];
            isObserving = YES;
        }
    }
}

- (void)stopObserving {
    if (isObserving) {
        BDSKCondition *condition = [self condition];
        for (NSString *key in @[@"key", @"dateComparison", @"attachmentComparison", @"stringComparison", @"stringValue", @"countValue", @"numberValue", @"andNumberValue", @"periodValue", @"dateValue", @"toDateValue"])
            [condition removeObserver:self forKeyPath:key context:&BDSKConditionControllerObservationContext];
        isObserving = NO;
    }
}

@end
