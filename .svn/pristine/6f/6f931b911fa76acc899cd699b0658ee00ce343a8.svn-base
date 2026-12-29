//
//  BDSKAddressTextFieldCell.m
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

#import "BDSKAddressTextFieldCell.h"
#import "BDSKAddressTextField.h"
#import "NSGeometry_BDSKExtensions.h"
#import "NSView_BDSKExtensions.h"

#define MARGIN 17.0
#define MARGIN_ROUNDED 9.0

@implementation BDSKAddressTextFieldCell

- (NSSize)cellSizeForBounds:(NSRect)aRect {
    NSSize cellSize = [super cellSizeForBounds:aRect];
    if ([self bezelStyle] == NSTextFieldRoundedBezel)
        cellSize.width += 2.0 * MARGIN_ROUNDED;
    else
        cellSize.width += 2.0 * MARGIN;
    cellSize.width = fmin(cellSize.width, NSWidth(aRect));
    cellSize.height = fmin(cellSize.height, NSHeight(aRect));
    return cellSize;
}

- (NSRect)drawingRectForBounds:(NSRect)aRect {
    if ([self bezelStyle] == NSTextFieldRoundedBezel)
        aRect = NSInsetRect(aRect, MARGIN_ROUNDED, 0.0);
    else
        aRect = NSInsetRect(aRect, MARGIN, 0.0);
    return [super drawingRectForBounds:aRect];
}

- (void)selectWithFrame:(NSRect)aRect inView:(NSView *)controlView editor:(NSText *)textObj delegate:(id)anObject start:(NSInteger)selStart length:(NSInteger)selLength {
    [super selectWithFrame:aRect inView:controlView editor:textObj delegate:anObject start:selStart length:selLength];
    if ([[self stringValue] length])
        dispatch_async(dispatch_get_main_queue(), ^{
            if ([textObj selectedRange].length == 0)
                [textObj setSelectedRange:NSMakeRange(0, [[textObj string] length])];
        });
}

- (NSArray *)accessibilityChildren {
    return NSAccessibilityUnignoredChildren([(BDSKAddressTextField *)[self controlView] subcontrols]);
}

- (id)accessibilityHitTest:(NSPoint)point {
    NSArray *subcontrols = [(BDSKAddressTextField *)[self controlView] subcontrols];
    for (NSView *view in subcontrols) {
        if (NSPointInRect(point, [view convertRectToScreen:[view bounds]]))
            return [view accessibilityHitTest:point];
    }
    return NSAccessibilityUnignoredAncestor(self);
}

@end
