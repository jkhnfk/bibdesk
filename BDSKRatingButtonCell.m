//
//  BDSKRatingButtonCell.m
//  Bibdesk
//
//  Created by Christiaan Hofman on 8/9/05.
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

#import "BDSKRatingButtonCell.h"
#import "NSBezierPath_BDSKExtensions.h"
#import "NSColor_BDSKExtensions.h"

#define MARKER_SIZE			    12
#define MARKER_SIZE_SMALL       10
#define MARKER_SIZE_MINI        8
#define MARKER_INSET            0
#define PLACEHOLDER_SIZE	    2
#define BUTTON_TEXT_SEP	        6
#define EXTRA_TEXT_MARGIN       2
#define EXTRA_BORDER_SIZE	    4
#define EXTRA_BORDER_MARGIN_X   2
#define EXTRA_BORDER_MARGIN_Y   1


@implementation BDSKRatingButtonCell

@synthesize rating, maxRating;

// designated initializer
- (instancetype)initWithMaxRating:(NSUInteger)aRating {
    self = [super initTextCell:@""];
    if (self) {
		rating = 0;
		maxRating = aRating;
		[self setImagePosition:NSImageOnly];
		[self setBezelStyle:NSBezelStyleShadowlessSquare]; // this is mainly to make it selectable
	}
	return self;
}

// super's designated initializer
- (instancetype)initTextCell:(NSString *)aString {
    self = [self initWithMaxRating:5];
    [self setTitle:aString];
    return self;
}

// super's designated initializer
- (instancetype)initImageCell:(NSImage *)anImage {
    self = [self initWithMaxRating:5];
    return self;
}

// super's designated initializer
- (instancetype)initWithCoder:(NSCoder *)coder {
    self = [super initWithCoder:coder];
    if (self) {
		rating = 0;
		maxRating = 5;
	}
	return self;
}

- (id)copyWithZone:(NSZone *)zone {
    id cellCopy = [super copy];
    [cellCopy setMaxRating:[self maxRating]];
    [cellCopy setRating:[self rating]];
    return cellCopy;
}

- (void)setRating:(NSUInteger)newRating {
	if (newRating > maxRating)
		newRating = maxRating;
	if (rating != newRating) {
        rating = newRating;
        [(NSControl *)[self controlView] updateCellInside:self];
    }
}

- (void)setMaxRating:(NSUInteger)newRating {
    if (maxRating != newRating) {
        maxRating = newRating;
        [(NSControl *)[self controlView] updateCell:self];
    }
}

- (void)setObjectValue:(id)object {
	[self setRating:[object integerValue]];
}

- (id)objectValue {
	return [NSNumber numberWithUnsignedInteger:rating];
}

- (int)intValue {
	return rating;
}

- (void)setIntValue:(int)anInt {
	[self setRating:anInt];
}

- (NSInteger)integerValue {
	return rating;
}

- (void)setIntegerValue:(NSInteger)anInt {
	[self setRating:anInt];
}

- (void)setNextState {
	[self setRating:[self nextState]];
}

- (NSInteger)nextState {
	if (rating < maxRating)
		return rating + 1;
	else
		return 0;
}

- (BOOL)trackMouse:(NSEvent *)theEvent inRect:(NSRect)cellFrame ofView:(NSView *)controlView untilMouseUp:(BOOL)untilMouseUp {
    if ([self isEnabled] == NO)
        return NO;

	NSPoint mouseLoc = [controlView convertPoint:[theEvent locationInWindow] fromView:nil];

	BOOL keepOn = YES;
    CGFloat outerSize = [self controlSize] == NSControlSizeMini ? MARKER_SIZE_MINI : [self controlSize] == NSControlSizeSmall ? MARKER_SIZE_SMALL : MARKER_SIZE;
	CGFloat border = ([self isBordered] ? 1 : 0);
	CGFloat margin = 0;
	CGFloat offset;
	NSUInteger newRating;

	CGFloat innerWidth = outerSize * maxRating;
	NSSize buttonSize = NSMakeSize(innerWidth, outerSize);
	NSRect buttonRect = cellFrame;
	
	if ([self isBordered]) {
		buttonSize.width += EXTRA_BORDER_SIZE;
		buttonSize.height += EXTRA_BORDER_SIZE;
		buttonRect = NSInsetRect(buttonRect, EXTRA_BORDER_MARGIN_X,  EXTRA_BORDER_MARGIN_Y);
	}
	
	switch ([self imagePosition]) {
		case NSImageOnly:
		default:
			break;
		case NSImageRight:
			buttonRect.origin.x = NSMaxX(cellFrame) - buttonSize.width;
		case NSImageLeft:
			buttonRect.size.width = buttonSize.width;
			break;
	}
	
	margin = 0.5 * (NSWidth(buttonRect) - innerWidth);
	if (margin < border)
		margin = border;
	
	if (!NSMouseInRect(mouseLoc, buttonRect, [controlView isFlipped]))
		return NO;
	
	offset = mouseLoc.x - buttonRect.origin.x - margin;
	newRating = (offset < 2) ? 0 : ceil(offset / outerSize);
	if (newRating > maxRating)
		newRating = maxRating;
	if (rating != newRating) {
		rating = newRating;
		[(NSControl *)controlView updateCellInside:self];
	}
	
	while (keepOn) {
		theEvent = [[controlView window] nextEventMatchingMask: NSEventMaskLeftMouseUp | NSEventMaskLeftMouseDragged];
        mouseLoc = [controlView convertPoint:[theEvent locationInWindow] fromView:nil];
		offset = mouseLoc.x - buttonRect.origin.x - margin;
		if (offset < border)
			offset = border;
        switch ([theEvent type]) {
            case NSEventTypeLeftMouseUp:
                keepOn = NO;
            case NSEventTypeLeftMouseDragged:
                newRating = (offset < 2) ? 0 : ceil(offset / outerSize);
                if (newRating > maxRating)
                    newRating = maxRating;
                if (rating != newRating) {
                    rating = newRating;
                    [(NSControl *)controlView updateCellInside:self];
                }
                if (keepOn == NO)
                    [(NSControl *)controlView sendAction:[self action] to:[self target]];
                break;
            default:
                break;
        }
    }
	return YES;
}

- (NSSize)cellSizeForBounds:(NSRect)aRect {
    CGFloat outerSize = [self controlSize] == NSControlSizeMini ? MARKER_SIZE_MINI : [self controlSize] == NSControlSizeSmall ? MARKER_SIZE_SMALL : MARKER_SIZE;
	NSSize titleSize = [[self attributedTitle] size];
	NSSize buttonSize = NSMakeSize(outerSize * maxRating, outerSize);
	NSSize size = NSZeroSize;
	
	if ([self isBordered]) {
		buttonSize.width += EXTRA_BORDER_SIZE + 2 * EXTRA_BORDER_MARGIN_X;
		buttonSize.height += EXTRA_BORDER_SIZE + 2 * EXTRA_BORDER_MARGIN_Y;
	}
	
	switch ([self imagePosition]) {
		case NSImageOnly:
		default:
			size = buttonSize;
			break;
		case NSImageLeft:
		case NSImageRight:
			size.width = buttonSize.width + titleSize.width + BUTTON_TEXT_SEP + EXTRA_TEXT_MARGIN;
			size.height = fmax(buttonSize.height, titleSize.height);
			if ([self isBordered])
				size.width -= EXTRA_BORDER_MARGIN_X;
			break;
	}
    
    size.width = fmin(size.width, NSWidth(aRect));
    size.height = fmin(size.height, NSHeight(aRect));
    
	return size;
}

- (NSRect)focusRingMaskBoundsForFrame:(NSRect)cellFrame inView:(NSView *)controlView {
    CGFloat outerSize = [self controlSize] == NSControlSizeMini ? MARKER_SIZE_MINI : [self controlSize] == NSControlSizeSmall ? MARKER_SIZE_SMALL : MARKER_SIZE;
    NSSize buttonSize = NSMakeSize(outerSize * maxRating, outerSize);
    NSRect buttonRect = cellFrame;
    
    if ([self isBordered]) {
        buttonSize.width += EXTRA_BORDER_SIZE;
        buttonSize.height += EXTRA_BORDER_SIZE;
        buttonRect = NSInsetRect(buttonRect, EXTRA_BORDER_MARGIN_X, 0.5 * (NSHeight(buttonRect) - buttonSize.height));
    }
    
    switch ([self imagePosition]) {
        case NSImageOnly:
        default:
            buttonRect.origin.x = NSMidX(buttonRect) - 0.5 * buttonSize.width;
            buttonRect.size.width = buttonSize.width;
            break;
        case NSImageLeft:
            buttonRect.size.width = buttonSize.width;
            break;
        case NSImageRight:
            buttonRect.origin.x = NSMaxX(cellFrame) - buttonSize.width;
            buttonRect.size.width = buttonSize.width;
            break;
    }
    return buttonRect;
}

- (void)drawFocusRingMaskWithFrame:(NSRect)cellFrame inView:(NSView *)controlView {
    [NSBezierPath fillRect:[self focusRingMaskBoundsForFrame:cellFrame inView:controlView]];
}

- (void)drawWithFrame:(NSRect)cellFrame inView:(NSView *)controlView {
    [self drawInteriorWithFrame:cellFrame inView:controlView];
}

- (void)drawInteriorWithFrame:(NSRect)cellFrame inView:(NSView *)controlView {
    CGFloat outerSize = [self controlSize] == NSControlSizeMini ? MARKER_SIZE_MINI : [self controlSize] == NSControlSizeSmall ? MARKER_SIZE_SMALL : MARKER_SIZE;
	CGFloat margin = 0;
	CGFloat border = ([self isBordered] ? 1 : 0);
	CGFloat innerWidth = outerSize * maxRating;

	NSAttributedString *titleToDisplay = [self attributedTitle];
	NSSize titleSize = [titleToDisplay size];
	NSSize buttonSize = NSMakeSize(innerWidth, outerSize);
	NSRect buttonRect = cellFrame;
	NSRect titleRect = cellFrame;
	
	if ([self isBordered]) {
		buttonSize.width += EXTRA_BORDER_SIZE;
		buttonSize.height += EXTRA_BORDER_SIZE;
		buttonRect = NSInsetRect(buttonRect, EXTRA_BORDER_MARGIN_X, 0.5 * (NSHeight(buttonRect) - buttonSize.height));
	}
	
	switch ([self imagePosition]) {
		case NSImageOnly:
		default:
            buttonRect.origin.x = NSMidX(buttonRect) - 0.5 * buttonSize.width;
            buttonRect.size.width = buttonSize.width;
			titleToDisplay = nil;
			break;
		case NSImageLeft:
			buttonRect.size.width = buttonSize.width;
			titleRect.origin.x = NSMaxX(buttonRect) + BUTTON_TEXT_SEP;
			titleRect.size.width = NSMaxX(cellFrame) - titleRect.origin.x - EXTRA_TEXT_MARGIN;
			break;
		case NSImageRight:
			buttonRect.origin.x = NSMaxX(cellFrame) - buttonSize.width;
			buttonRect.size.width = buttonSize.width;
            titleRect.origin.x = EXTRA_TEXT_MARGIN;
			titleRect.size.width = buttonRect.origin.x - titleRect.origin.x - BUTTON_TEXT_SEP;
			break;
	}
	
	margin = 0.5 * (NSWidth(buttonRect) - innerWidth);
	if (margin < border)
		margin = border;
	
	NSRect rect = NSMakeRect(NSMinX(buttonRect) + margin + MARKER_INSET, NSMinY(buttonRect) + 0.5 * (NSHeight(buttonRect) - outerSize) + MARKER_INSET, outerSize - 2.0 * MARKER_INSET, outerSize - 2.0 * MARKER_INSET);
	NSColor *color = nil;
    NSColor *borderColor = nil;
	BOOL showPlaceholders = [self isEnabled];
	NSUInteger i = 0;
	
	[NSGraphicsContext saveGraphicsState];
	
	if ([self isBordered]) {
        color = [NSColor systemGrayColor];
        if ([self isEnabled] == NO)
            color = [color colorWithAlphaComponent:0.5];
        if (BDSKHasDarkAppearance(nil)) {
            borderColor = [NSColor colorWithGenericGamma22White:0.4 alpha:1.0];
            [[NSColor colorWithGenericGamma22White:0.25 alpha:1.0] setFill];
        } else {
            borderColor = [NSColor colorWithGenericGamma22White:0.7 alpha:1.0];
            [[NSColor colorWithGenericGamma22White:1.0 alpha:1.0] setFill];
        }
        if ([[NSWorkspace sharedWorkspace] accessibilityDisplayShouldIncreaseContrast])
            borderColor = [NSColor controlTextColor];
		[NSBezierPath fillRect:buttonRect];
		[borderColor setStroke];
		[NSBezierPath setDefaultLineWidth:1.0];
		[NSBezierPath strokeRect:NSInsetRect(buttonRect, 0.5, 0.5)];
		NSRectClip(NSInsetRect(buttonRect, 2.0, 2.0));
    } else if ([self backgroundStyle] == NSBackgroundStyleDark) {
        color = [NSColor alternateSelectedControlTextColor];
    } else {
        color = [NSColor systemGrayColor];
        showPlaceholders = NO;
    }
    
	[color setFill];
	
	while (i++ < rating) {
		[NSBezierPath fillStarInRect:rect flipped:[controlView isFlipped]];
		rect.origin.x += outerSize;
	}
	
	if (showPlaceholders && rating < maxRating) {
        rect.origin.x = NSMidX(rect) - 0.5 * PLACEHOLDER_SIZE;
        rect.origin.y = NSMidY(rect) - 0.5 * PLACEHOLDER_SIZE;
        rect.size.width = rect.size.height = PLACEHOLDER_SIZE;
		[borderColor setFill];
		while (i++ <= maxRating) {
			[[NSBezierPath bezierPathWithOvalInRect:rect] fill];
			rect.origin.x += outerSize;
		}
	}
	
	[NSGraphicsContext restoreGraphicsState];
	
	if (titleToDisplay) {
		titleRect.origin.y = NSMidY(titleRect) - 0.5 * titleSize.height;
		titleRect.size.height = titleSize.height;
		[titleToDisplay drawInRect:titleRect];
	}
}

- (NSCellHitResult)hitTestForEvent:(NSEvent *)event inRect:(NSRect)cellFrame ofView:(NSView *)controlView {
    return NSCellHitContentArea | NSCellHitTrackableArea;
}

#pragma mark Accessibility

- (NSString *)accessibilityRole {
    return NSAccessibilitySliderRole;
}

- (NSString *)accessibilitySubrole {
    return NSAccessibilityRatingIndicatorSubrole;
}

- (NSString *)accessibilityRoleDescription {
    return NSAccessibilityRoleDescription(NSAccessibilitySliderRole, NSAccessibilityRatingIndicatorSubrole);
}

- (id)accessibilityValue {
    return [NSNumber numberWithUnsignedInteger:rating];
}

- (id)accessibilityTitle {
    return [self title];
}

- (void)setAccessibilityValue:(id)value {
    [self setRating:MIN([value unsignedIntegerValue], maxRating)];
    [(NSControl *)[self controlView] updateCellInside:self];
    [(NSControl *)[self controlView] sendAction:[self action] to:[self target]];
}

- (id)accessibilityMinValue {
    return [NSNumber numberWithUnsignedInteger:0];
}

- (id)accessibilityMaxValue {
    return [NSNumber numberWithUnsignedInteger:maxRating];
}

- (NSArray *)accessibilityAllowedValues {
    NSMutableArray *values = [NSMutableArray array];
    NSUInteger i;
    for (i = 0; i <= maxRating; i++)
        [values addObject:[NSNumber numberWithUnsignedInteger:i]];
    return values;
}

- (BOOL)accessibilityPerformIncrement {
    if (rating < maxRating) {
        [self setRating:rating + 1];
        [(NSControl *)[self controlView] updateCellInside:self];
        [(NSControl *)[self controlView] sendAction:[self action] to:[self target]];
        return YES;
    }
    return NO;
}

- (BOOL)accessibilityPerformDecrement {
    if (rating > 0) {
        [self setRating:rating - 1];
        [(NSControl *)[self controlView] updateCellInside:self];
        [(NSControl *)[self controlView] sendAction:[self action] to:[self target]];
        return YES;
    }
    return NO;
}

@end
