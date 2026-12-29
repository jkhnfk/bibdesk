//
//  BDSKSecureTextField.m
//  BibDesk
//
//  Created by Christiaan Hofman on 03/10/2022.
/*
 This software is Copyright (c) 2022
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

#import "BDSKSecureTextField.h"
#import "NSGeometry_BDSKExtensions.h"
#import "NSView_BDSKExtensions.h"
#import "BDSKEmbeddedButton.h"


@interface BDSKSecureTextField ()
@property (nonatomic, readonly) NSButton *button;
@end

@implementation BDSKSecureTextField

@synthesize showsText, button;

+ (Class)cellClass { return [BDSKSecureTextFieldCell class]; }

+ (NSImage *)showTextImage {
    static NSImage *image = nil;
    if (image == nil) {
        image = [[NSImage alloc] initWithSize:NSMakeSize(19.0, 19.0)];
        [image lockFocus];
        [[NSImage imageNamed:NSImageNameQuickLookTemplate] drawInRect:NSMakeRect(-1.0, 3.0, 21.0, 13.0)];
        [image unlockFocus];
        [image setTemplate:YES];
        [image setAccessibilityDescription:NSLocalizedString(@"Show password", @"")];
    }
    return image;
}

+ (NSImage *)hideTextImage {
    static NSImage *image = nil;
    if (image == nil) {
        image = [[NSImage alloc] initWithSize:NSMakeSize(19.0, 19.0)];
        [image lockFocus];
        [[NSImage imageNamed:NSImageNameQuickLookTemplate] drawInRect:NSMakeRect(-1.0, 3.0, 21.0, 13.0)];
        NSBezierPath *path = [NSBezierPath bezierPath];
        [path moveToPoint:NSMakePoint(3.175, 3.435)];
        [path relativeLineToPoint:NSMakePoint(12.0, 12.0)];
        [NSGraphicsContext saveGraphicsState];
        [[NSGraphicsContext currentContext] setCompositingOperation:NSCompositingOperationClear];
        [path setLineWidth:3.0];
        [path stroke];
        [NSGraphicsContext restoreGraphicsState];
        [path setLineWidth:1.1];
        [path stroke];
        [image unlockFocus];
        [image setTemplate:YES];
        [image setAccessibilityDescription:NSLocalizedString(@"Hide password", @"")];
   }
    return image;
}

- (void)toggleShowsText:(id)sender {
    [self setShowsText:[sender state] == NSControlStateValueOn];
}

- (void)makeButton {
    button = [[BDSKEmbeddedButton alloc] init];
    [button setButtonType:NSButtonTypeToggle];
    [button setBordered:NO];
    [button setImagePosition:NSImageOnly];
    [button setImageScaling:NSImageScaleProportionallyUpOrDown];
    [button setImage:[[self class] showTextImage]];
    [button setAlternateImage:[[self class] hideTextImage]];
    [button setRefusesFirstResponder:YES];
    [button setTarget:self];
    [button setAction:@selector(toggleShowsText:)];
    [button setToolTip:showsText ? NSLocalizedString(@"Hide password", @"Tool tip message") : NSLocalizedString(@"Show password", @"Tool tip message")];
    [button setTranslatesAutoresizingMaskIntoConstraints:NO];
    [button setContentCompressionResistancePriority:1.0 forOrientation:NSLayoutConstraintOrientationHorizontal];
    [button setContentCompressionResistancePriority:1.0 forOrientation:NSLayoutConstraintOrientationVertical];
    [[[button widthAnchor] constraintEqualToAnchor:[button heightAnchor]] setActive:YES];
    [self addSubview:button];
    CGFloat margin = [self isBordered] || [self isBezeled] ? 1.0 : -1.0;
    [NSLayoutConstraint activateConstraints:@[
        [[self trailingAnchor] constraintEqualToAnchor:[button trailingAnchor] constant:2.0 - [self alignmentRectInsets].right],
        [[button topAnchor] constraintEqualToAnchor:[self topAnchor] constant:margin],
        [[self bottomAnchor] constraintEqualToAnchor:[button bottomAnchor] constant:margin]]];
}

- (Class)cellClass {
    return showsText ? [BDSKUnsecureTextFieldCell class] : [BDSKSecureTextFieldCell  class];
}

- (NSTextFieldCell *)newCellOfClass:(Class)cellClass {
    NSTextFieldCell *newCell = [[cellClass alloc] initTextCell:@""];
    NSTextFieldCell *oldCell = [self cell];
    [newCell setFont:[oldCell font]];
    [newCell setControlSize:[oldCell controlSize]];
    [newCell setControlTint:[oldCell controlTint]];
    [newCell setEnabled:[oldCell isEnabled]];
    [newCell setAlignment:[oldCell alignment]];
    [newCell setWraps:[oldCell wraps]];
    [newCell setScrollable:[oldCell isScrollable]];
    [newCell setSelectable:[oldCell isSelectable]];
    [newCell setEditable:[oldCell isEditable]];
    [newCell setDrawsBackground:[oldCell drawsBackground]];
    if ([oldCell isBordered]) {
        [newCell setBordered:YES];
    } else if ([oldCell isBezeled]) {
        [newCell setBezeled:YES];
        [newCell setBezelStyle:[oldCell bezelStyle]];
    }
    return newCell;
}

- (instancetype)initWithFrame:(NSRect)frameRect {
    self = [super initWithFrame:frameRect];
    if (self) {
        [self makeButton];
    }
    return self;
}

- (instancetype)initWithCoder:(NSCoder *)coder {
    self = [super initWithCoder:coder];
    if (self) {
        button = [coder decodeObjectForKey:@"button"];
        showsText = [coder decodeBoolForKey:@"showsText"];
        
        Class cellClass = [self cellClass];
        if ([[self cell] isKindOfClass:cellClass] == NO)
            [self setCell:[self newCellOfClass:cellClass]];
        if (button == nil)
            [self makeButton];
    }
    return self;
}

- (void)encodeWithCoder:(NSCoder *)coder {
    [super encodeWithCoder:coder];
    [coder encodeConditionalObject:button forKey:@"button"];
    [coder encodeBool:showsText forKey:@"showsText"];
}

- (void)setShowsText:(BOOL)flag {
    if (showsText == flag)
        return;
    showsText = flag;
    
    [button setState:showsText ? NSControlStateValueOn : NSControlStateValueOff];
    [button setToolTip:showsText ? NSLocalizedString(@"Hide password", @"Tool tip message") : NSLocalizedString(@"Show password", @"Tool tip message")];
    
    NSTextFieldCell *oldCell = [self cell];
    
    if (alternateCell == nil)
        alternateCell = [self newCellOfClass:[self cellClass]];
    
    NSRange selectedRange = NSMakeRange(NSNotFound, 0);
    if ([self currentEditor]) {
        selectedRange = [[self currentEditor] selectedRange];
        [[self window] makeFirstResponder:[self window]];
    }
    
    [alternateCell setEnabled:[oldCell isEnabled]];
    [alternateCell setEditable:[oldCell isEditable]];
    [alternateCell setStringValue:[oldCell stringValue] ?: @""];
    [alternateCell setPlaceholderString:[oldCell placeholderString]];

    [self setCell:alternateCell];
    
    alternateCell = oldCell;
    
    if (selectedRange.location != NSNotFound) {
        [[self window] makeFirstResponder:self];
        [[self currentEditor] setSelectedRange:selectedRange];
    }
}

- (id)accessibilityHitTest:(NSPoint)point {
    if ([button superview] && NSPointInRect(point, [button convertRectToScreen:[button bounds]]))
        return NSAccessibilityUnignoredAncestor([button cell]);
    return NSAccessibilityUnignoredAncestor(self);
}

@end

#pragma mark -

@implementation BDSKSecureTextFieldCell

- (NSRect)drawingRectForBounds:(NSRect)rect {
    CGFloat margin = [self isBordered] || [self isBezeled] ? 1.0 : 5.0;
    return [super drawingRectForBounds:BDSKShrinkRect(rect, NSHeight(rect) + margin, NSRectEdgeMaxX)];
}

- (NSArray *)accessibilityChildren {
    NSButton *button = [(BDSKSecureTextField *)[self controlView] button];
    if (button)
        return NSAccessibilityUnignoredChildrenForOnlyChild(button);
    return nil;
}

- (id)accessibilityHitTest:(NSPoint)point {
    NSButton *button = [(BDSKSecureTextField *)[self controlView] button];
    if (button && NSPointInRect(point, [button convertRectToScreen:[button bounds]]))
        return [button accessibilityHitTest:point];
    return NSAccessibilityUnignoredAncestor(self);
}

@end

#pragma mark -

@implementation BDSKUnsecureTextFieldCell

- (NSRect)drawingRectForBounds:(NSRect)rect {
    CGFloat margin = [self isBordered] || [self isBezeled] ? 1.0 : 5.0;
   return [super drawingRectForBounds:BDSKShrinkRect(rect, NSHeight(rect) + margin, NSRectEdgeMaxX)];
}

- (NSArray *)accessibilityChildren {
    NSButton *button = [(BDSKSecureTextField *)[self controlView] button];
    if (button)
        return NSAccessibilityUnignoredChildrenForOnlyChild(button);
    return nil;
}

- (id)accessibilityHitTest:(NSPoint)point {
    NSButton *button = [(BDSKSecureTextField *)[self controlView] button];
    if (button && NSPointInRect(point, [button convertRectToScreen:[button bounds]]))
        return [button accessibilityHitTest:point];
    return NSAccessibilityUnignoredAncestor(self);
}

@end
