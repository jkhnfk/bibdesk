//
//  BDSKAddressTextField.m
//  Bibdesk
//
//  Created by Christiaan Hofman on 11/26/11.
/*
 This software is Copyright (c) 2011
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

#import "BDSKAddressTextField.h"
#import "BDSKAddressTextFieldCell.h"
#import "BDSKDragImageView.h"
#import "BDSKEmbeddedButton.h"
#import "NSString_BDSKExtensions.h"
#import "NSView_BDSKExtensions.h"

#define CONTROL_SIZE 16.0
#define CONTROL_MARGIN 3.0

@interface BDSKAddressImageView : BDSKDragImageView
@end


@implementation BDSKAddressTextField

@synthesize imageView, button;
@dynamic URL, subcontrols;

+ (Class)cellClass {
    return [BDSKAddressTextFieldCell class];
}

- (void)commonInit {
    if (imageView == nil) {
        imageView = [[BDSKAddressImageView alloc] init];
        [imageView setImageScaling:NSImageScaleProportionallyUpOrDown];
        [imageView setRefusesFirstResponder:YES];
        [(BDSKDragImageView *)imageView setDraggingSourceOperationMask:NSDragOperationCopy | NSDragOperationLink | NSDragOperationGeneric forLocal:NO];
        [(BDSKDragImageView *)imageView setDraggingSourceOperationMask:NSDragOperationCopy | NSDragOperationLink | NSDragOperationGeneric forLocal:YES];
        [imageView setTranslatesAutoresizingMaskIntoConstraints:NO];
        [NSLayoutConstraint activateConstraints:@[
            [[imageView widthAnchor] constraintEqualToConstant:CONTROL_SIZE],
            [[imageView heightAnchor] constraintEqualToConstant:CONTROL_SIZE]]];
        [self addSubview:imageView];
        [NSLayoutConstraint activateConstraints:@[
            [[imageView leadingAnchor] constraintEqualToAnchor:[self leadingAnchor] constant:CONTROL_MARGIN],
            [[imageView centerYAnchor] constraintEqualToAnchor:[self centerYAnchor]]]];
    }
    if (button == nil) {
        button = [[BDSKEmbeddedButton alloc] init];
        [button setButtonType:NSButtonTypeMomentaryChange];
        [button setBordered:NO];
        [button setImagePosition:NSImageOnly];
        [button setImageScaling:NSImageScaleProportionallyDown];
        [button setRefusesFirstResponder:YES];
        [button setTranslatesAutoresizingMaskIntoConstraints:NO];
        [NSLayoutConstraint activateConstraints:@[
            [[button widthAnchor] constraintEqualToConstant:CONTROL_SIZE],
            [[button heightAnchor] constraintEqualToConstant:CONTROL_SIZE]]];
        [self addSubview:button];
        [NSLayoutConstraint activateConstraints:@[
            [[self trailingAnchor] constraintEqualToAnchor:[button trailingAnchor] constant:CONTROL_MARGIN],
            [[button centerYAnchor] constraintEqualToAnchor:[self centerYAnchor]]]];
    }
}

- (instancetype)initWithFrame:(NSRect)frameRect {
    self = [super initWithFrame:frameRect];
    if (self) {
        [self commonInit];
    }
    return self;
}

- (instancetype)initWithCoder:(NSCoder *)aDecoder {
    self = [super initWithCoder:aDecoder];
    if (self) {
		NSTextFieldCell *oldCell = [self cell];
        if ([oldCell isKindOfClass:[[self class] cellClass]] == NO) {
            BDSKASSERT_NOT_REACHED("BDSKAddressTextField has wrong cell");
            BDSKAddressTextFieldCell *myCell = [[[[self class] cellClass] alloc] initTextCell:[oldCell stringValue]];
            
            [myCell setFont:[oldCell font]];
            [myCell setControlSize:[oldCell controlSize]];
            [myCell setControlTint:[oldCell controlTint]];
            [myCell setEnabled:[oldCell isEnabled]];
            [myCell setAlignment:NSTextAlignmentLeft];
            [myCell setWraps:[oldCell wraps]];
            [myCell setScrollable:[oldCell isScrollable]];
            [myCell setSelectable:[oldCell isSelectable]];
            [myCell setEditable:[oldCell isEditable]];
            [myCell setBezeled:YES];
            [myCell setBezelStyle:NSTextFieldSquareBezel];
            
            [self setCell:myCell];
        }
        imageView = [aDecoder decodeObjectForKey:@"imageView"];
        button = [aDecoder decodeObjectForKey:@"button"];
        [self commonInit];
    }
    return self;
}

- (void)encodeWithCoder:(NSCoder *)aCoder {
    [super encodeWithCoder:aCoder];
    [aCoder encodeConditionalObject:button forKey:@"imageView"];
    [aCoder encodeConditionalObject:button forKey:@"button"];
}

- (NSURL *)URL {
    NSString *string = [self stringValue];
    return [NSString isEmptyString:string] ? nil : [NSURL URLWithString:string];
}

- (void)setURL:(NSURL *)url {
    [self setStringValue:[url absoluteString] ?: @""];
    [[imageView cell] setRepresentedObject:url];
}

- (void)handleKeyOrMainStateChangedNotification:(NSNotification *)note {
    [self setNeedsDisplay:YES];
}

- (void)viewWillMoveToWindow:(NSWindow *)newWindow {
    if ([[self cell] bezelStyle] != NSTextFieldRoundedBezel) {
        NSWindow *oldWindow = [self window];
        if (oldWindow) {
            NSNotificationCenter *nc = [NSNotificationCenter defaultCenter];
            [nc removeObserver:self name:NSWindowDidBecomeMainNotification object:oldWindow];
            [nc removeObserver:self name:NSWindowDidResignMainNotification object:oldWindow];
            [nc removeObserver:self name:NSWindowDidBecomeKeyNotification object:oldWindow];
            [nc removeObserver:self name:NSWindowDidResignKeyNotification object:oldWindow];
        }
        if (newWindow) {
            NSNotificationCenter *nc = [NSNotificationCenter defaultCenter];
            [nc addObserver:self selector:@selector(handleKeyOrMainStateChangedNotification:) name:NSWindowDidBecomeMainNotification object:newWindow];
            [nc addObserver:self selector:@selector(handleKeyOrMainStateChangedNotification:) name:NSWindowDidResignMainNotification object:newWindow];
            [nc addObserver:self selector:@selector(handleKeyOrMainStateChangedNotification:) name:NSWindowDidBecomeKeyNotification object:newWindow];
            [nc addObserver:self selector:@selector(handleKeyOrMainStateChangedNotification:) name:NSWindowDidResignKeyNotification object:newWindow];
        }
    }
    [super viewWillMoveToWindow:newWindow];
}

- (NSArray *)subcontrols {
    return [NSArray arrayWithObjects:imageView, button, nil];
}

- (id)accessibilityHitTest:(NSPoint)point {
    NSArray *subcontrols = [self subcontrols];
    for (NSView *view in subcontrols) {
        if (NSPointInRect(point, [view convertRectToScreen:[view bounds]]))
            return [view accessibilityHitTest:point];
    }
    return NSAccessibilityUnignoredAncestor([self cell]);
}

@end


@implementation BDSKAddressImageView

- (id)accessibilityParent {
    return NSAccessibilityUnignoredAncestor([(NSControl *)[self superview] cell]);
}

@end
