//
//  BDSKLevelIndicatorCell.m
//  Bibdesk
//
//  Created by Adam Maxwell on 04/05/07.
/*
 This software is Copyright (c) 2007
 Adam Maxwell. All rights reserved.
 
 Redistribution and use in source and binary forms, with or without
 modification, are permitted provided that the following conditions
 are met:
 
 - Redistributions of source code must retain the above copyright
 notice, this list of conditions and the following disclaimer.
 
 - Redistributions in binary form must reproduce the above copyright
 notice, this list of conditions and the following disclaimer in
 the documentation and/or other materials provided with the
 distribution.
 
 - Neither the name of Adam Maxwell nor the names of any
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

#import "BDSKLevelIndicatorCell.h"
#import "NSGeometry_BDSKExtensions.h"

/* Subclass of NSLevelIndicatorCell.  The default relevancy cell draws bars the entire vertical height of the table row, which looks bad.  Using setControlSize: seems to have no effect.
*/

@implementation BDSKLevelIndicator

+ (Class)cellClass { return [BDSKLevelIndicatorCell class]; }

// don't steal the mouse down from the enclosing table
- (NSView *)hitTest:(NSPoint)point {
    return nil;
}

@end

@implementation BDSKLevelIndicatorCell

- (NSSize)cellSizeForBounds1:(NSRect)aRect {
    // this is used for column auto-resizing, and NSLevelIndicatorCell seems to return an insanely large size
    NSSize cellSize = [super cellSizeForBounds:aRect];
    cellSize.width = fmin(100.0, cellSize.width);
    return cellSize;
}

- (void)setBackgroundStyle:(NSBackgroundStyle)backgroundStyle {
    [super setBackgroundStyle:backgroundStyle];
    if (@available(macOS 10.14, *)) {
        if ([[self controlView] isKindOfClass:[NSLevelIndicator class]]) {
            if (backgroundStyle == NSBackgroundStyleDark)
                [[self controlView] setAppearance:[NSAppearance appearanceNamed:NSAppearanceNameDarkAqua]];
            else
                [[self controlView] setAppearance:nil];
        }
    }
}

- (void)drawWithFrame:(NSRect)cellFrame inView:(NSView *)controlView {
    CGFloat height = [self cellSize].height;
    if (NSHeight(cellFrame) > height)
        cellFrame = NSInsetRect(cellFrame, 0.0, 0.5 * (NSHeight(cellFrame) - height));
    [super drawWithFrame:cellFrame inView:controlView];
}

@end
