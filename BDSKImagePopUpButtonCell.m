//
//  BDSKImagePopUpButtonCell.m
//  Bibdesk
//
//  Created by Christiaan Hofman on 3/22/05.
//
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

#import "BDSKImagePopUpButtonCell.h"
#import "BDSKImagePopUpButton.h"
#import "NSGeometry_BDSKExtensions.h"


@implementation BDSKImagePopUpButtonCell

- (void)makeButtonCell {
    buttonCell = [[NSButtonCell alloc] initTextCell:@""];
    [buttonCell setBordered: NO];
    [buttonCell setHighlightsBy:NSContentsCellMask];
    [buttonCell setImagePosition:NSImageOnly];
    [buttonCell setImageScaling:NSImageScaleProportionallyDown];
    [buttonCell setEnabled:[self isEnabled]];
    [buttonCell setShowsFirstResponder:[self showsFirstResponder]];
}

// we should always be unbordered and pulldown
- (instancetype)initTextCell:(NSString *)stringValue pullsDown:(BOOL)pullsDown{
    self = [super initTextCell:stringValue pullsDown:YES];
    if (self) {
        [self setBordered:NO];
        [self makeButtonCell];
    }
    return self;
}

- (instancetype)initWithCoder:(NSCoder *)coder{
    self = [super initWithCoder:coder];
    if (self) {
        buttonCell = [coder decodeObjectForKey:@"buttonCell"];
        [self setBordered:NO];
        if (buttonCell == nil)
            [self makeButtonCell];
	}
	return self;
}

- (void)encodeWithCoder:(NSCoder *)coder {
    [super encodeWithCoder:coder];
    [coder encodeObject:buttonCell forKey:@"buttonCell"];
}

- (id)copyWithZone:(NSZone *)aZone {
    BDSKImagePopUpButtonCell *copy = [super copy];
    [copy makeButtonCell];
    return copy;
}

- (BOOL)_needRedrawOnWindowChangedKeyState { return YES; }

- (void)setEnabled:(BOOL)flag {
    [super setEnabled:flag];
    [buttonCell setEnabled:flag];
}

- (void)setShowsFirstResponder:(BOOL)flag{
    [super setShowsFirstResponder:flag];
    [buttonCell setShowsFirstResponder:flag];
}

- (void)setBackgroundStyle:(NSBackgroundStyle)style {
    [super setBackgroundStyle:style];
    [buttonCell setBackgroundStyle:style];
}

- (BOOL)isBordered {
    return NO;
}

- (void)highlight:(BOOL)flag withFrame:(NSRect)cellFrame inView:(NSView *)controlView{
    [buttonCell highlight:flag withFrame:cellFrame inView:controlView];
    [super highlight:flag withFrame:cellFrame inView:controlView];
}

#pragma mark Drawing and highlighting

- (NSSize)cellSizeForBounds:(NSRect)aRect {
    NSSize cellSize = [[self image] size];
    if ([self arrowPosition] != NSPopUpNoArrow)
        cellSize.width +=  [self controlSize] == NSControlSizeRegular ? 7.0 : 5.0;
    return cellSize;
}

- (NSRect)imageRectForBounds:(NSRect)rect {
    if ([self arrowPosition] != NSPopUpNoArrow)
        return BDSKShrinkRect(rect, [self controlSize] == NSControlSizeRegular ? 7.0 : 5.0, NSRectEdgeMaxX);
    return rect;
}

- (void)drawWithFrame:(NSRect)cellFrame inView:(NSView *)controlView {
    [buttonCell setImage:[self numberOfItems] ? [[self itemAtIndex:0] image] : nil];
    [buttonCell drawWithFrame:[self imageRectForBounds:cellFrame] inView:controlView];
    if ([self arrowPosition] != NSPopUpNoArrow)
        [self drawBorderAndBackgroundWithFrame:NSOffsetRect(BDSKSliceRect(cellFrame, 10.0, NSRectEdgeMaxY), [self controlSize] == NSControlSizeRegular ? 3.0 : 2.0, 0.0) inView:controlView];
}

- (NSRect)focusRingMaskBoundsForFrame:(NSRect)cellFrame inView:(NSView *)controlView {
    return cellFrame;
}

- (void)drawFocusRingMaskWithFrame:(NSRect)cellFrame inView:(NSView *)controlView {
    [self drawWithFrame:cellFrame inView:controlView];
}

@end
