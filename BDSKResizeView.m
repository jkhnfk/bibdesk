//
//  BDSKResizeView.m
//  BibDesk
//
//  Created by Christiaan Hofman on 26/05/2021.
/*
 This software is Copyright (c) 2021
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

#import "BDSKResizeView.h"


@implementation BDSKResizeView

@synthesize constraint, minValue, maxValue;

- (instancetype)initWithFrame:(NSRect)frameRect {
    self = [super initWithFrame:frameRect];
    if (self) {
        constraint = nil;
        minValue = 0.0;
        maxValue = 10000.0;
        [self setDividerStyle:NSSplitViewDividerStyleThick];
    }
    return self;
}

- (instancetype)initWithCoder:(NSCoder *)coder {
    self = [super initWithCoder:coder];
    if (self) {
        constraint = nil;
        minValue = 0.0;
        maxValue = 10000.0;
        [self setDividerStyle:NSSplitViewDividerStyleThick];
    }
    return self;
}

- (void)drawRect:(NSRect)dirtyRect {
    [self drawDividerInRect:[self bounds]];
}

- (NSSize)intrinsicContentSize {
    return NSMakeSize([self dividerThickness], [self dividerThickness]);
}

- (void)setConstraint:(NSLayoutConstraint *)newConstraint {
    if (newConstraint != constraint) {
        constraint = newConstraint;
        if (constraint && [constraint secondItem] == nil) {
            [self setVertical:[constraint firstAttribute] == NSLayoutAttributeWidth];
            for (NSLayoutConstraint *aConstraint in [[constraint firstItem] constraints]) {
                if (aConstraint != constraint && [aConstraint secondItem] == nil) {
                    if ([aConstraint relation] == NSLayoutRelationGreaterThanOrEqual)
                        minValue = [aConstraint constant];
                    else if ([aConstraint relation] == NSLayoutRelationLessThanOrEqual)
                        maxValue = [aConstraint constant];
                }
            }
        }
    }
}

- (void)resetCursorRects {
    [self addCursorRect:[self bounds] cursor:[self isVertical] ? [NSCursor resizeLeftRightCursor] : [NSCursor resizeUpDownCursor]];
}

- (void)mouseDown:(NSEvent *)theEvent {
    CGFloat dimension = [constraint constant];
    if ([constraint secondItem] == nil) {
        if ([constraint firstAttribute] == NSLayoutAttributeWidth)
            dimension = NSWidth([[constraint firstItem] frame]);
        else if ([constraint firstAttribute] == NSLayoutAttributeHeight)
            dimension = NSHeight([[constraint firstItem] frame]);
    }
    while (YES) {
        theEvent = [[self window] nextEventMatchingMask: NSEventMaskLeftMouseUp | NSEventMaskLeftMouseDragged];
        if ([theEvent type] == NSEventTypeLeftMouseUp)
            break;
        dimension += [self isVertical] ? [theEvent deltaX] : [theEvent deltaY];
        [constraint setConstant:fmin(maxValue, fmax(minValue, dimension))];
    }
}

- (NSString *)accessibilityRole {
    return NSAccessibilitySplitterRole;
}

- (NSString *)accessibilityRoleDescription {
    return NSAccessibilityRoleDescription(NSAccessibilitySplitterRole, nil);
}

- (NSAccessibilityOrientation)accessibilityOrientation {
    return [self isVertical] ? NSAccessibilityOrientationVertical : NSAccessibilityOrientationHorizontal;
}

- (id)accessibilityValue {
    return [NSNumber numberWithDouble:[constraint constant]];
}

- (void)setAccessibilityValue:(id)accessibilityValue {
    [constraint setConstant:fmin(maxValue, fmax(minValue, [accessibilityValue doubleValue]))];
}

- (id)accessibilityMinValue {
    return [NSNumber numberWithDouble:minValue];
}

- (id)accessibilityMaxValue {
    return [NSNumber numberWithDouble:maxValue];
}

- (BOOL)isAccessibilitySelectorAllowed:(SEL)selector {
    if (selector == @selector(accessibilityChildren) || selector == @selector(accessibilityChildrenInNavigationOrder))
        return NO;
    else
        return [super isAccessibilitySelectorAllowed:selector];
}

@end
