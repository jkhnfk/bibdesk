//
//  BDSKColorLabelWell.m
//  BibDesk
//
//  Created by Christiaan Hofman on 27/09/2019.
/*
 This software is Copyright (c) 2019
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

#import "BDSKColorLabelWell.h"
#import "NSString_BDSKExtensions.h"
#import "NSColor_BDSKExtensions.h"
#import "NSEvent_BDSKExtensions.h"


@interface BDSKColorLabelButton : NSButton
@end

#pragma mark -

@interface BDSKColorLabelCell : NSButtonCell {
    BOOL hovered;
}
@property (nonatomic, getter=isHovered) BOOL hovered;
@end

#pragma mark -

@interface BDSKColorLabelWell ()
@property (nonatomic, copy) NSString *label;
- (void)colorLabelAction:(id)sender;
- (void)updateColorSelection;
@end

static inline CGFloat buttonWidth(NSControlSize controlSize) {
    switch (controlSize) {
        case NSControlSizeRegular: return 18.0;
        case NSControlSizeSmall: return 16.0;
        case NSControlSizeMini: return 14.0;
        default: return 20.0;
    }
}

@implementation BDSKColorLabelWell

@dynamic margin, title, label, showLabel;

static BOOL updatingColorPanel = NO;

+ (BOOL)isUpdatingColorPanel {
    return updatingColorPanel;
}

+ (void)setUpdatingColorPanel:(BOOL)flag {
    updatingColorPanel = flag;
}

- (void)makeButtons {
    NSMutableArray *array = [NSMutableArray array];
    CGFloat width = buttonWidth([self controlSize]);
    NSRect rect = NSMakeRect(0.0, 2.0, width, width);
    NSArray *colors = [NSColor labelColors];
    if (labelCell)
        rect.origin.y += [labelCell cellSize].height;
    for (NSUInteger i = 0; i < 9; i++) {
        NSButton *button = [[BDSKColorLabelButton alloc] initWithFrame:rect];
        [button setButtonType:NSButtonTypeRadio];
        [button setBordered:NO];
        [button setTarget:self];
        [button setAction:@selector(colorLabelAction:)];
        [button setAutoresizingMask:NSViewMaxXMargin | NSViewMaxYMargin];
        [button setTag:i];
        [[button cell] setTag:i];
        if (i > 0 && i < 8)
            [[button cell] setRepresentedObject:[colors objectAtIndex:i - 1]];
        [self addSubview:button];
        [array addObject:button];
        rect.origin.x += width + 2.0;
    }
    buttons = [array copy];
}

- (instancetype)initWithFrame:(NSRect)frameRect {
    self = [super initWithFrame:frameRect];
    if (self) {
        [self makeButtons];
        [self updateColorSelection];
    }
    return self;
}

- (instancetype)initWithCoder:(NSCoder *)coder {
    self = [super initWithCoder:coder];
    if (self) {
        NSMutableArray *array = [NSMutableArray array];
        for (NSUInteger i = 0; i < 9; i++) {
            NSButton *button = [coder decodeObjectForKey:[NSString stringWithFormat:@"button%lu", i]];
            if (button)
                [array addObject:button];
        }
        buttons = [array copy];
        suppressSelection = [coder decodeBoolForKey:@"suppressSelection"];
        titleCell = [coder decodeObjectForKey:@"titleCell"];
        labelCell = [coder decodeObjectForKey:@"labelCell"];
        [labelCell setStringValue:@""];
        if ([buttons count] == 0)
            [self makeButtons];
        [self updateColorSelection];
    }
    return self;
}

- (void)encodeWithCoder:(NSCoder *)aCoder {
    [super encodeWithCoder:aCoder];
    for (NSUInteger i = 0; i < 9; i++)
        [aCoder encodeConditionalObject:[buttons objectAtIndex:i] forKey:[NSString stringWithFormat:@"button%lu", i]];
    [aCoder encodeBool:suppressSelection forKey:@"suppressSelection"];
    [aCoder encodeObject:titleCell forKey:@"titleCell"];
    [aCoder encodeObject:labelCell forKey:@"labelCell"];
}

- (void)setControlSize:(NSControlSize)controlSize {
    [super setControlSize:controlSize];
    [buttons setValue:[NSNumber numberWithInteger:controlSize] forKey:@"controlSize"];
    if (titleCell)
        [titleCell setFont:[NSFont menuBarFontOfSize:[NSFont systemFontSizeForControlSize:[self controlSize]]]];
    CGFloat width = buttonWidth(controlSize);
    NSRect rect = NSMakeRect(0.0, 2.0, width, width);
    if (labelCell) {
        [labelCell setFont:[NSFont boldSystemFontOfSize:[self controlSize] == NSControlSizeMini ? [NSFont systemFontSizeForControlSize:NSControlSizeMini] : [NSFont smallSystemFontSize]]];
        rect.origin.y += [labelCell cellSize].height;
    }
    for (NSButton *button in buttons) {
        [button setFrame:rect];
        rect.origin.x += width + 2.0;
    }
}

- (void)setFrame:(NSRect)frame {
    [super setFrame:frame];
}

- (void)sizeToFit {
    NSRect frame = NSUnionRect([[buttons firstObject] frame], [[buttons lastObject] frame]);
    if (titleCell) {
        NSSize titleSize = [titleCell cellSize];
        frame.size.width = fmax(NSWidth(frame), ceil(titleSize.width));
        frame.size.height += titleSize.height + 2.0;
    }
    [self setFrameSize:NSMakeSize(NSMaxX(frame), NSMaxY(frame) + 2.0)];
}

- (NSSize)intrinsicContentSize {
    NSRect frame = NSUnionRect([[buttons firstObject] frame], [[buttons lastObject] frame]);
    NSSize size = frame.size;
    if (titleCell) {
        NSSize titleSize = [titleCell cellSize];
        size.width = fmax(size.width, ceil(titleSize.width));
        size.height += titleSize.height + 4.0;
    }
    if (labelCell) {
        size.height += [labelCell cellSize].height + 2.0;
    }
    return size;
}

- (NSEdgeInsets)alignmentRectInsets {
    NSEdgeInsets insets = NSEdgeInsetsMake(0.0, [self margin], 0.0, 0.0);
    if (labelCell == nil)
        insets.bottom = 2.0;
    if (titleCell == nil)
        insets.top = 2.0;
    return insets;
}

- (CGFloat)margin {
    return NSMinX([[buttons firstObject] frame]);
}

- (void)setMargin:(CGFloat)margin {
    CGFloat offset = 2.0 + buttonWidth([self controlSize]);
    for (NSButton *button in buttons) {
        [button setFrameOrigin:NSMakePoint(margin, NSMinY([button frame]))];
        margin += offset;
    }
}

- (NSString *)title {
    return [titleCell stringValue];
}

- (void)setTitle:(NSString *)title {
    if ([NSString isEmptyString:title]) {
        title = nil;
    } else {
        if (titleCell == nil) {
            titleCell = [[NSTextFieldCell alloc] initTextCell:title];
            [titleCell setFont:[NSFont menuBarFontOfSize:[NSFont systemFontSizeForControlSize:[self controlSize]]]];
        } else {
            [titleCell setStringValue:title];
        }
    }
    [self setNeedsDisplay:YES];
}

- (NSString *)label {
    return [labelCell stringValue];
}

- (void)setLabel:(NSString *)label {
    if (labelCell) {
        [labelCell setStringValue:label ?: @""];
        [self setNeedsDisplay:YES];
    }
}

- (BOOL)showLabel {
    return labelCell != nil;
}

- (void)setShowLabel:(BOOL)flag {
    if (flag && labelCell == nil) {
        labelCell = [[NSTextFieldCell alloc] initTextCell:@""];
        [labelCell setFont:[NSFont boldSystemFontOfSize:[self controlSize] == NSControlSizeMini ? [NSFont systemFontSizeForControlSize:NSControlSizeMini] : [NSFont smallSystemFontSize]]];
        [labelCell setTextColor:[NSColor systemGrayColor]];
        [labelCell setAlignment:NSTextAlignmentCenter];
        for (NSButton *button in buttons)
            [button setFrameOrigin:NSMakePoint(NSMinX([button frame]), [labelCell cellSize].height + 2.0)];
    } else if (flag == NO && labelCell) {
        labelCell = nil;
        for (NSButton *button in buttons)
            [button setFrameOrigin:NSMakePoint(NSMinX([button frame]), 2.0)];
    }
}

- (void)setEnabled:(BOOL)enabled {
    [super setEnabled:enabled];
    [buttons setValue:[NSNumber numberWithBool:enabled] forKey:@"enabled"];
}

- (BOOL)isOpaque {
    return NO;
}

- (void)updateColorSelection {
    NSColor *color = [self color];
    NSUInteger idx = [[NSColor labelColors] indexOfObject:color];
    if ([[color colorUsingColorSpaceName:NSCalibratedRGBColorSpace] alphaComponent] <= 0.0)
        idx = 0;
    else if (idx != NSNotFound)
        idx++;
    else
        idx = 8;
    [[[buttons lastObject] cell] setRepresentedObject:idx == 8 ? color : nil];
    [[buttons lastObject] setNeedsDisplay:YES];
    [buttons enumerateObjectsUsingBlock:^(NSButton *button, NSUInteger i, BOOL *stop){
        [button setState:suppressSelection == NO && i == idx ? NSControlStateValueOn : NSControlStateValueOff];
    }];
}

- (NSColor *)color {
    return suppressColor ? nil : [super color];
}

- (void)setColor:(NSColor *)color {
    [super setColor:color ?: [NSColor clearSRGBColor]];
    suppressSelection = (color == nil);
    [self updateColorSelection];
}

- (void)deactivate {
    [super deactivate];
    [self updateColorSelection];
}

- (void)drawRect:(NSRect)dirtyRect {
    if (titleCell) {
        NSRect rect = [[buttons firstObject] frame];
        rect.size = [titleCell cellSize];
        rect.origin.y = NSMaxY([self bounds]) - NSHeight(rect);
        [titleCell drawWithFrame:rect inView:self];
    }
    if ([NSString isEmptyString:[labelCell stringValue]] == NO) {
        NSRect rect = NSUnionRect([[buttons firstObject] frame], [[buttons lastObject] frame]);
        rect.size.height = [labelCell cellSize].height;
        rect.origin.y = 0.0;
        [labelCell drawWithFrame:rect inView:self];
    }
    if ([self isActive]) {
        NSButton *lastButton = [buttons lastObject];
        NSRect rect = [lastButton convertRect:[lastButton frame] toView:self];
        [NSGraphicsContext saveGraphicsState];
        [[NSColor colorWithGenericGamma22White:0.7 alpha:0.75] setFill];
        [[NSBezierPath bezierPathWithOvalInRect:rect] fill];
        [NSGraphicsContext restoreGraphicsState];
    }
}

- (BOOL)acceptsFirstResponder {
    return NO;
}

- (void)mouseDown:(NSEvent *)event {
    [[self nextResponder] mouseDown:event];
}

- (void)keyDown:(NSEvent *)event {
    unichar ch = [event firstCharacter];
    if (ch == NSRightArrowFunctionKey) {
        NSUInteger i = [buttons indexOfObject:(id)[[self window] firstResponder] ?: (id)[NSNull null]];
        if (i == NSNotFound)
            i = 0;
        else if (i < 8)
            ++i;
        else
            return;
        [[self window] makeFirstResponder:[buttons objectAtIndex:i]];
    } else if (ch == NSLeftArrowFunctionKey) {
        NSUInteger i = [buttons indexOfObject:(id)[[self window] firstResponder] ?: (id)[NSNull null]];
        if (i == NSNotFound)
            i = 8;
        else if (i > 0)
            --i;
        else
            return;
        [[self window] makeFirstResponder:[buttons objectAtIndex:i]];
    } else {
        [super keyDown:event];
    }
}

- (void)changeColor:(id)sender {}

- (void)colorLabelAction:(id)sender {
    NSColor *color = nil;
    NSInteger tag = [sender tag];
    if (tag < 0) {
        [self updateColorSelection];
        return;
    } else if (tag == 0) {
        color = [NSColor clearSRGBColor];
    } else if (tag < 8) {
        color = [[NSColor labelColors] objectAtIndex:tag - 1];
    }
    if (color) {
        if ([self isActive])
            [self deactivate];
        [self setColor:color];
        NSDictionary *info = [self infoForBinding:NSValueBinding];
        id observedObject = [info objectForKey:NSObservedObjectKey];
        NSString *observedKeyPath = [info objectForKey:NSObservedKeyPathKey];
        if (observedObject && observedKeyPath) {
            id value = color;
            NSValueTransformer *valueTransformer = [info objectForKey:NSValueTransformerBindingOption];
            if (valueTransformer == nil || [valueTransformer isEqual:[NSNull null]]) {
                NSString *transformerName = [[info objectForKey:NSOptionsKey] objectForKey:NSValueTransformerNameBindingOption];
                if (transformerName && [transformerName isEqual:[NSNull null]] == NO)
                    valueTransformer = [NSValueTransformer valueTransformerForName:transformerName];
            }
            if (valueTransformer && [valueTransformer isEqual:[NSNull null]] == NO)
                value = [valueTransformer reverseTransformedValue:value];
            [observedObject setValue:value forKeyPath:observedKeyPath];
        }
        if ([self action])
            [self sendAction:[self action] to:[self target]];
    } else if ([self isActive]) {
        [self deactivate];
    } else {
        [BDSKColorLabelWell setUpdatingColorPanel:YES];
        [self activate:YES];
        [BDSKColorLabelWell setUpdatingColorPanel:NO];
        if ([self action]) {
            suppressColor = YES;
            [self sendAction:[self action] to:[self target]];
            suppressColor = NO;
        }
    }
    [[[self enclosingMenuItem] menu] cancelTracking];
}

- (void)viewWillMoveToWindow:(NSWindow *)window {
    [super viewWillMoveToWindow:window];
    [labelCell setStringValue:@""];
}

- (BOOL)isAccessibilityElement {
    return NO;
}

@end

#pragma mark -

@implementation BDSKColorLabelButton

+ (Class)cellClass {
    return [BDSKColorLabelCell class];
}

- (void)commonInit {
    NSTrackingAreaOptions options = NSTrackingMouseEnteredAndExited | NSTrackingActiveInKeyWindow | NSTrackingEnabledDuringMouseDrag | NSTrackingInVisibleRect;
    NSTrackingArea *area = [[NSTrackingArea alloc] initWithRect:[self bounds] options:options owner:self userInfo:nil];
    [self addTrackingArea:area];
}

- (instancetype)initWithFrame:(NSRect)frameRect {
    self = [super initWithFrame:frameRect];
    if (self) {
        [self commonInit];
    }
    return self;
}

- (instancetype)initWithCoder:(NSCoder *)coder {
    self = [super initWithCoder:coder];
    if (self) {
        [self commonInit];
    }
    return self;
}

- (BOOL)acceptsFirstResponder {
    return [self enclosingMenuItem] == nil && [super acceptsFirstResponder];
}

- (void)mouseEntered:(NSEvent *)event {
    if ([self isEnabled]) {
        [(BDSKColorLabelCell *)[self cell] setHovered:YES];
        [self setNeedsDisplay:YES];
        if ([[self superview] respondsToSelector:@selector(setLabel:)]) {
            NSString *label = @"";
            NSInteger tag = [self tag];
            if (tag == 0)
                label = NSLocalizedString(@"Clear", @"");
            else if (tag < 8)
                label = [[NSColor labelNames] objectAtIndex:tag - 1];
            else if (tag == 8)
                label = [NSLocalizedString(@"Other", @"") stringByAppendingEllipsis];
            [(BDSKColorLabelWell *)[self superview] setLabel:label];
        }
    }
    [super mouseEntered:event];
}

- (void)mouseExited:(NSEvent *)event {
    if ([self isEnabled]) {
        [(BDSKColorLabelCell *)[self cell] setHovered:NO];
        [self setNeedsDisplay:YES];
        if ([[self superview] respondsToSelector:@selector(setLabel:)])
            [(BDSKColorLabelWell *)[self superview] setLabel:nil];
    }
    [super mouseExited:event];
}

- (void)viewWillMoveToWindow:(NSWindow *)window {
    [(BDSKColorLabelCell *)[self cell] setHovered:NO];
    [super viewWillMoveToWindow:window];
}

@end

#pragma mark -

@implementation BDSKColorLabelCell

@synthesize hovered;

- (void)drawWithFrame:(NSRect)cellFrame inView:(NSView *)controlView {
    NSInteger tag = [self tag];
    NSColor *color = [self representedObject];
    CGFloat inset = [self isHovered] ? 1.0 : 3.0;
    NSRect rect = NSInsetRect(cellFrame, inset, inset);
    [NSGraphicsContext saveGraphicsState];
    if ([self state] == NSControlStateValueOn) {
        NSRect r = NSInsetRect(cellFrame, 1.0, 1.0);
        NSBezierPath *path = [NSBezierPath bezierPathWithOvalInRect:r];
        [path setLineWidth:1.5];
        [[NSColor lightGrayColor] setStroke];
        [path stroke];
    }
    if (tag == 0) {
        rect = NSInsetRect(rect, 0.5, 0.5);
        NSBezierPath *path = [NSBezierPath bezierPathWithOvalInRect:rect];
        NSPoint c = NSMakePoint(NSMidX(rect), NSMidY(rect));
        CGFloat r = 0.5 * M_SQRT1_2 * NSWidth(rect);
        [path moveToPoint:NSMakePoint(c.x + r, c.x + r)];
        [path lineToPoint:NSMakePoint(c.x - r, c.x - r)];
        [path moveToPoint:NSMakePoint(c.x - r, c.x + r)];
        [path lineToPoint:NSMakePoint(c.x + r, c.x - r)];
        [[NSColor controlTextColor] setStroke];
        [path setLineWidth:1.0];
        [path stroke];
    } else if (tag < 8) {
        [color setFill];
        [[NSBezierPath bezierPathWithOvalInRect:rect] fill];
        [[NSColor colorWithGenericGamma22White:1.0 alpha:0.2] setFill];
        [[NSBezierPath bezierPathWithOvalInRect:NSInsetRect(rect, 1.0, 1.0)] fill];
    } else if (color) {
        [[NSBezierPath bezierPathWithOvalInRect:rect] addClip];
        [color drawSwatchInRect:rect];
    } else {
        NSImage *image = [NSImage imageNamed:NSImageNameColorPanel];
        [[NSBezierPath bezierPathWithOvalInRect:rect] addClip];
        [image drawInRect:rect fromRect:NSMakeRect(3.0, 3.0, 26.0, 26.0) operation:NSCompositingOperationSourceOver fraction:1.0 respectFlipped:YES hints:nil];
    }
    [NSGraphicsContext restoreGraphicsState];
}

- (NSRect)focusRingMaskBoundsForFrame:(NSRect)cellFrame inView:(NSView *)controlView {
    return NSInsetRect(cellFrame, 2.0, 2.0);
}

- (void)drawFocusRingMaskWithFrame:(NSRect)cellFrame inView:(NSView *)controlView {
    [[NSBezierPath bezierPathWithOvalInRect:NSInsetRect(cellFrame, 2.0, 2.0)] fill];
}

- (NSString *)accessibilityLabel {
    NSInteger i = [self tag];
    if (i == 0)
        return NSLocalizedString(@"Clear", @"");
    else if (i < 8)
        return [[NSColor labelNames] objectAtIndex:i - 1];
    else if (i == 8)
        return NSLocalizedString(@"Other", @"");
    else
        return nil;
}

@end
