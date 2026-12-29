//
//  BDSKScrollableTextFieldCell.m
//  Bibdesk
//
//  Created by Christiaan Hofman on 16/8/05.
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

#import "BDSKScrollableTextFieldCell.h"
#import "NSGeometry_BDSKExtensions.h"
#import "NSImage_BDSKExtensions.h"

#define BUTTON_WIDTH  6.0
#define BUTTON_HEIGHT 7.0
#define BUTTON_SPACE  13.0

#define HIGHLIGHT_ALPHA 0.6
#define ENABLED_ALPHA   0.4
#define DISABLED_ALPHA  0.2

@interface BDSKScrollableTextFieldCell ()
- (void)updateScroll;
@end

@implementation BDSKScrollableTextFieldCell

@synthesize scrollAmount;

#pragma mark Init and dealloc

- (instancetype)initTextCell:(NSString *)aString
{
    self = [super initTextCell:aString];
    if (self) {
        scrollStep = 0;
        maxScrollStep = 0;
        scrollAmount = 0.0;
		isLeftButtonHighlighted = NO;
		isRightButtonHighlighted = NO;
		lastSize = NSZeroSize;
	}
	return self;
}

- (instancetype)initWithCoder:(NSCoder *)coder {
    self = [super initWithCoder:coder];
    if (self) {
		scrollStep = 0;
        maxScrollStep = 0;
        scrollAmount = 0.0;
		isLeftButtonHighlighted = NO;
		isRightButtonHighlighted = NO;
		lastSize = NSZeroSize;
    }
    return self;
}

#pragma mark Actions and accessors

- (void)updateScrollAmount {
    CGFloat textWidth = NSWidth([[self controlView] bounds]) - BUTTON_SPACE;
    CGFloat amount = 0.0;
    if (scrollStep > 0) {
        if (scrollStep < maxScrollStep)
            amount = 0.5 * scrollStep * textWidth;
        else
            amount = [self cellSize].width - textWidth;
        if (amount < 0.0)
            amount = 0.0;
    }
    [[(BDSKScrollableTextField *)[self controlView] animator] setScrollAmount:amount];
}

- (void)scrollForButton:(BDSKScrollButton)button {
    if (button == BDSKScrollLeftButton) {
        if (scrollStep > 0) {
            scrollStep--;
            [self updateScrollAmount];
        }
    } else {
        if (scrollStep < maxScrollStep) {
            scrollStep++;
            [self updateScrollAmount];
        }
    }
}

- (BOOL)isButtonEnabled:(BDSKScrollButton)button {
    if (button == BDSKScrollLeftButton)
		return scrollStep > 0;
	else
		return scrollStep < maxScrollStep;
}

- (BOOL)isButtonHighlighted:(BDSKScrollButton)button {
    if (button == BDSKScrollLeftButton)
		return isLeftButtonHighlighted;
	else
		return isRightButtonHighlighted;
}

- (void)setButton:(BDSKScrollButton)button highlighted:(BOOL)highlighted {
    if (button == BDSKScrollLeftButton) {
		if (isLeftButtonHighlighted == highlighted) return;
        isLeftButtonHighlighted = highlighted;
		[(NSControl *)[self controlView] updateCell:self];
    } else {
		if (isRightButtonHighlighted == highlighted) return;
        isRightButtonHighlighted = highlighted;
		[(NSControl *)[self controlView] updateCell:self];
	}
}

#pragma mark Drawing related methods

- (void)drawScrollArrowImageForButton:(BDSKScrollButton)button inFrame:(NSRect)cellFrame {
    NSRect rect = [self buttonRect:button forBounds:cellFrame];
    BOOL highlighted = [self isButtonHighlighted:button];
    BOOL enabled = [self isButtonEnabled:button];
    CGFloat alpha = highlighted ? HIGHLIGHT_ALPHA : enabled ? ENABLED_ALPHA : DISABLED_ALPHA;
    
    NSBezierPath *path = [NSBezierPath bezierPath];
    if (button == BDSKScrollLeftButton) {
        [path moveToPoint:NSMakePoint(NSMinX(rect), NSMidY(rect))];
        [path lineToPoint:NSMakePoint(NSMaxX(rect) - 1.0, NSMinY(rect) + 0.5)];
        [path lineToPoint:NSMakePoint(NSMaxX(rect) - 1.0, NSMaxY(rect) - 0.5)];
        [path closePath];
    } else {
        [path moveToPoint:NSMakePoint(NSMaxX(rect), NSMidY(rect))];
        [path lineToPoint:NSMakePoint(NSMinX(rect) + 1.0, NSMinY(rect) + 0.5)];
        [path lineToPoint:NSMakePoint(NSMinX(rect) + 1.0, NSMaxY(rect) - 0.5)];
        [path closePath];
    }
    
    [NSGraphicsContext saveGraphicsState];
    [[[NSColor controlTextColor] colorWithAlphaComponent:alpha] setFill];
    [path fill];
    [NSGraphicsContext restoreGraphicsState];
}

- (NSRect)buttonRect:(BDSKScrollButton)button forBounds:(NSRect)theRect{
	NSRect buttonRect = NSZeroRect;
	
	if (maxScrollStep > 0) {
        NSSize buttonSize = NSMakeSize(BUTTON_WIDTH, BUTTON_HEIGHT);
        buttonRect = BDSKCenterRect(theRect, buttonSize, NO);
        if (button == BDSKScrollLeftButton)
			buttonRect.origin.x = NSMaxX(theRect) - 2.0 * buttonSize.width;
		else
			buttonRect.origin.x = NSMaxX(theRect) - buttonSize.width;
	}
	return buttonRect;
}

- (void)drawInteriorWithFrame:(NSRect)cellFrame inView:(NSView *)controlView{
    if (NSEqualSizes(lastSize, cellFrame.size) == NO) {
        lastSize = cellFrame.size;
        [self updateScroll];
    }
    
	NSRect textRect = cellFrame;
    NSRect fullTextRect = textRect;
	
	if (maxScrollStep > 0) {
        textRect.size.width -= BUTTON_SPACE;
        fullTextRect.size.width = [self cellSize].width;
		fullTextRect.origin.x -= scrollAmount;
        
        // draw the buttons
        [self drawScrollArrowImageForButton:BDSKScrollLeftButton inFrame:cellFrame];
        [self drawScrollArrowImageForButton:BDSKScrollRightButton inFrame:cellFrame];
	}
	
	// draw the (clipped) text
	
    [NSGraphicsContext saveGraphicsState];
	[[NSBezierPath bezierPathWithRect:textRect] addClip];
	[super drawInteriorWithFrame:fullTextRect inView:controlView];
    [NSGraphicsContext restoreGraphicsState];
}

#pragma mark String widths

- (void)updateScroll {
	CGFloat stringWidth = [self cellSize].width;
	NSRect cellFrame = [[self controlView] bounds];
	
	scrollStep = 0;
    scrollAmount = 0.0;
    if (stringWidth > NSWidth(cellFrame) && NSWidth(cellFrame) > BUTTON_SPACE)
        maxScrollStep = MAX(0, (NSInteger)ceil(2.0 * stringWidth / (NSWidth(cellFrame) - BUTTON_SPACE)) - 2);
    else
        maxScrollStep = 0;
}

- (void)setStringValue:(NSString *)string {
	[super setStringValue:string];
	[self updateScroll];
}

- (void)setObjectValue:(id<NSCopying>)object {
	[super setObjectValue:object];
	[self updateScroll];
}

- (void)setAttributedStringValue:(NSAttributedString *)attribStr {
	[super setAttributedStringValue:attribStr];
	[self updateScroll];
}

@end
