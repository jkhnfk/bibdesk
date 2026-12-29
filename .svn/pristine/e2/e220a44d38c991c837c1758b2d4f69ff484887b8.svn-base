//
//  BDSKFilterController.m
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

#import "BDSKFilterController.h"
#import "BDSKConditionController.h"
#import "NSWindowController_BDSKExtensions.h"
#import "BDSKCondition.h"
#import "NSInvocation_BDSKExtensions.h"
#import "BDSKTouchBarButtonGroup.h"
#import "NSAnimationContext_BDSKExtensions.h"

#define SCROLLVIEW_MARGIN 8.0

#define BDSKTouchBarItemIdentifierButtons @"edu.ucsd.mmccrack.bibdesk.touchbar-item.buttons"

@interface BDSKFilterController ()
- (void)insertConditionView:(BDSKConditionController *)aConditionController atIndex:(NSUInteger)idx;
- (void)addConditionViews:(NSArray *)views;
- (void)removeConditionView:(BDSKConditionController *)aConditionController;
@end

@implementation BDSKFilterController

@synthesize conditionsView, widthConstraint, okButton, cancelButton, conjunction, conditionControllers;
@dynamic conditions, hasMultipleConditions;

+ (NSSet *)keyPathsForValuesAffectingValueForKey:(NSString *)key {
    NSSet *keyPaths = [super keyPathsForValuesAffectingValueForKey:key];
    if ([key isEqualToString:@"hasMultipleConditions"])
        keyPaths = [keyPaths setByAddingObjectsFromSet:[NSSet setWithObjects:@"conditionControllers", nil]];
    return keyPaths;
}

- (instancetype)initWithWindow:(NSWindow *)window
{
	return [self initWithFilter:[[BDSKFilter alloc] init]];
}

- (instancetype)initWithFilter:(BDSKFilter *)filter
{
    self = [super initWithWindow:nil];
    if (self) {
		conditionControllers = [[NSMutableArray alloc] initWithCapacity:[[filter conditions] count]];
		conjunction = [filter conjunction];
        undoManager = nil;
        
        BDSKConditionController *controller;
        if ([[filter conditions] count]) {
            for (BDSKCondition *condition in [filter conditions]) {
                controller = [[BDSKConditionController alloc] initWithCondition:[condition mutableCopy]];
                [conditionControllers addObject:controller];
            }
        } else {
            // add a dummy controller when there's no condition, so we have an add button
            controller = [[BDSKConditionController alloc] initWithCondition:nil];
            [conditionControllers addObject:controller];
        }
    }
    return self;
}

- (NSString *)windowNibName {
	return @"BDSKFilter";
}

- (void)updateScrollerMargin:(NSNotification *)notification {
    [widthConstraint setConstant:[NSScroller preferredScrollerStyle] == NSScrollerStyleLegacy && [conditionControllers count] > 10 ? [NSScroller scrollerWidthForControlSize:NSControlSizeRegular scrollerStyle:NSScrollerStyleLegacy] : SCROLLVIEW_MARGIN];
}

- (void)windowDidLoad {
    [self addConditionViews:[conditionControllers valueForKey:@"view"]];
    [conditionControllers setValue:self forKey:@"filterController"];
    [self updateScrollerMargin:nil];
    [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(updateScrollerMargin:) name:NSPreferredScrollerStyleDidChangeNotification object:nil];
}

- (void)didDismissSheet {
    [conditionControllers setValue:nil forKey:@"filterController"];
}

- (void)insertNewConditionAfter:(BDSKConditionController *)aConditionController {
	// remove this one if it's a dummy controller
    NSUInteger idx = NSNotFound;
    if ([aConditionController condition] == nil)
        [self removeConditionController:aConditionController];
    else
        idx = [conditionControllers indexOfObject:aConditionController];
	if (idx == NSNotFound)
		idx = [conditionControllers count];
    else
        ++idx;
    BDSKConditionController *newController = [[BDSKConditionController alloc] init];
    [self insertObject:newController inConditionControllersAtIndex:idx];
    [[newController keyComboBox] performSelector:@selector(selectText:) withObject:nil afterDelay:[NSAnimationContext defaultAnimationTimeInterval]];
}

- (void)insertObject:(BDSKConditionController *)newController inConditionControllersAtIndex:(NSUInteger)idx {
    [[[self undoManager] prepareWithInvocationTarget:self] removeObjectFromConditionControllersAtIndex:idx];
	
    [conditionControllers insertObject:newController atIndex:idx];
    [newController setFilterController:self];
    [self insertConditionView:newController atIndex:idx];
    [self updateScrollerMargin:nil];
}

- (void)removeConditionController:(BDSKConditionController *)aConditionController {
	NSUInteger idx = [conditionControllers indexOfObject:aConditionController];
    [self removeObjectFromConditionControllersAtIndex:idx];
}

- (void)removeObjectFromConditionControllersAtIndex:(NSUInteger)idx {
    BDSKConditionController *aConditionController = [conditionControllers objectAtIndex:idx];
    
    [[[self undoManager] prepareWithInvocationTarget:self] insertObject:aConditionController inConditionControllersAtIndex:idx];
    
    id firstResponder = [[self window] firstResponder];
    if ([firstResponder respondsToSelector:@selector(isDescendantOf:)] && [firstResponder isDescendantOf:[aConditionController view]] && [self hasMultipleConditions])
        [[[conditionControllers objectAtIndex:idx + 1 < [conditionControllers count] ? idx + 1 : idx - 1] keyComboBox] selectText:nil];
    
    [aConditionController setFilterController:nil];
    [self removeConditionView:aConditionController];
	[conditionControllers removeObject:aConditionController];
    [self updateScrollerMargin:nil];
}

- (void)setConjunction:(BDSKConjunction)newConjunction {
    [[[self undoManager] prepareWithInvocationTarget:self] setConjunction:conjunction];
	conjunction = newConjunction;
}

- (NSArray *)conditions {
    NSMutableArray *conditions = [NSMutableArray array];
    for (BDSKConditionController *controller in conditionControllers) {
        BDSKMutableCondition *condition = [controller condition];
        if (condition)
            [conditions addObject:[condition copy]];
    }
    return conditions;
}

- (BOOL)hasMultipleConditions {
    return [conditionControllers count] > 1;
}

#pragma mark ConditionsView layout

- (void)insertConditionView:(BDSKConditionController *)aConditionController atIndex:(NSUInteger)idx{
    NSView *view = [aConditionController view];
    NSArray *subviews = [conditionsView subviews];
    NSView *prevView = idx == 0 ? nil : [subviews objectAtIndex:idx - 1];
    NSView *nextView = idx == [subviews count] ? nil : [subviews objectAtIndex:idx];
    NSTimeInterval duration = [NSAnimationContext defaultAnimationTimeInterval];
    
    NSLayoutConstraint *heightConstraint = [aConditionController heightConstraint];
    CGFloat height = [heightConstraint constant];
    if (duration > 0.0)
        [heightConstraint setConstant:0.0];
    
    [conditionsView addSubview:view positioned:prevView ? NSWindowAbove : NSWindowBelow relativeTo:prevView];
    if (nextView || prevView) {
        [[verticalConstraints objectAtIndex:idx] setActive:NO];
        [verticalConstraints removeObjectAtIndex:idx];
    }
    NSLayoutConstraint *constraint = nil;
    [[[view leadingAnchor] constraintEqualToAnchor:[conditionsView leadingAnchor]] setActive:YES];
    [[[conditionsView trailingAnchor] constraintEqualToAnchor:[view trailingAnchor]] setActive:YES];
    if (nextView)
        constraint = [[nextView topAnchor] constraintEqualToAnchor:[view bottomAnchor]];
    else
        constraint = [[conditionsView bottomAnchor] constraintEqualToAnchor:[view bottomAnchor]];
    [constraint setActive:YES];
    [verticalConstraints insertObject:constraint atIndex:idx];
    if (prevView)
        constraint = [[view topAnchor] constraintEqualToAnchor:[prevView bottomAnchor]];
    else
        constraint = [[view topAnchor] constraintEqualToAnchor:[conditionsView topAnchor]];
    [constraint setActive:YES];
    [verticalConstraints insertObject:constraint atIndex:idx];
    
    if (duration > 0.0) {
        [NSAnimationContext runAnimationGroup:^(NSAnimationContext *context){
            [context setDuration:duration];
            [[heightConstraint animator] setConstant:height];
        } completionHandler:^{
            [conditionsView scrollRectToVisible:[view frame]];
        }];
    } else {
        [conditionsView scrollRectToVisible:[view frame]];
    }
}

- (void)addConditionViews:(NSArray *)views {
    verticalConstraints = [[NSMutableArray alloc] init];
    NSView *prevView = nil;
    NSLayoutConstraint *constraint;
    for (NSView *view in views) {
        [conditionsView addSubview:view];
        [[[view leadingAnchor] constraintEqualToAnchor:[conditionsView leadingAnchor]] setActive:YES];
        [[[conditionsView trailingAnchor] constraintEqualToAnchor:[view trailingAnchor]] setActive:YES];
        
        if (prevView)
            constraint = [[view topAnchor] constraintEqualToAnchor:[prevView bottomAnchor]];
        else
            constraint = [[view topAnchor] constraintEqualToAnchor:[conditionsView topAnchor]];
        [constraint setActive:YES];
        [verticalConstraints addObject:constraint];
        prevView = view;
    }
    if (prevView) {
        constraint = [[conditionsView bottomAnchor] constraintEqualToAnchor:[prevView bottomAnchor]];
        [constraint setActive:YES];
        [verticalConstraints addObject:constraint];
    }
}

- (void)removeConditionView:(BDSKConditionController *)aConditionController {
    NSView *view = [aConditionController view];
    NSArray *subviews = [conditionsView subviews];
    NSUInteger idx = [subviews indexOfObjectIdenticalTo:view];
    NSTimeInterval duration = [NSAnimationContext defaultAnimationTimeInterval];
    
    if (idx != NSNotFound) {
        NSView *prevView = idx == 0 ? nil : [subviews objectAtIndex:idx - 1];
        NSView *nextView = idx + 1 == [subviews count] ? nil : [subviews objectAtIndex:idx + 1];
        
        if (duration > 0.0) {
            NSLayoutConstraint *heightConstraint = [aConditionController heightConstraint];
            CGFloat height = [heightConstraint constant];
            [NSAnimationContext runAnimationGroup:^(NSAnimationContext *context){
                [context setDuration:duration];
                [[heightConstraint animator] setConstant:0.0];
            } completionHandler:^{
                [heightConstraint setConstant:height];
                [view removeFromSuperview];
                [verticalConstraints removeObjectAtIndex:idx];
                [verticalConstraints removeObjectAtIndex:idx];
                if (prevView || nextView) {
                    NSLayoutConstraint *constraint = [(nextView ? [nextView topAnchor] : [conditionsView bottomAnchor]) constraintEqualToAnchor:(prevView ? [prevView bottomAnchor] : [conditionsView topAnchor])];
                    [constraint setActive:YES];
                    [verticalConstraints insertObject:constraint atIndex:idx];
                }
            }];
        } else {
            [view removeFromSuperview];
            [verticalConstraints removeObjectAtIndex:idx];
            [verticalConstraints removeObjectAtIndex:idx];
            if (prevView || nextView) {
                NSLayoutConstraint *constraint = [(nextView ? [nextView topAnchor] : [conditionsView bottomAnchor]) constraintEqualToAnchor:(prevView ? [prevView bottomAnchor] : [conditionsView topAnchor])];
                [constraint setActive:YES];
                [verticalConstraints insertObject:constraint atIndex:idx];
            }
        }
    }
}

#pragma mark NSEditor

- (BOOL)commitEditing {
    // don't use commitEditing on the conditionControllers, as that does not fail when it should
    if ([[[self window] firstResponder] isKindOfClass:[NSText class]] == NO)
        return YES;
    return [[self window] makeFirstResponder:nil];
}

- (void)discardEditing {
    [conditionControllers makeObjectsPerformSelector:_cmd];
}

#pragma mark Undo support

- (NSUndoManager *)undoManager{
    if(undoManager == nil)
        undoManager = [[NSUndoManager alloc] init];
    return undoManager;
}

- (NSUndoManager *)windowWillReturnUndoManager:(NSWindow *)sender{
    return [self undoManager];
}

#pragma mark Touch Bar

- (NSTouchBar *)makeTouchBar {
    NSTouchBar *touchBar = [[NSTouchBar alloc] init];
    [touchBar setDelegate:self];
    [touchBar setDefaultItemIdentifiers:@[NSTouchBarItemIdentifierFlexibleSpace, BDSKTouchBarItemIdentifierButtons, NSTouchBarItemIdentifierFixedSpaceLarge]];
    return touchBar;
}

- (NSTouchBarItem *)touchBar:(NSTouchBar *)aTouchBar makeItemForIdentifier:(NSString *)identifier {
    NSCustomTouchBarItem *item = nil;
    if ([identifier isEqualToString:BDSKTouchBarItemIdentifierButtons]) {
        item = [[NSCustomTouchBarItem alloc] initWithIdentifier:identifier];
        [(NSCustomTouchBarItem *)item setViewController:[[BDSKTouchBarButtonGroup alloc] initByReferencingButtons:@[okButton, cancelButton]]];
    }
    return item;
}

@end
