//
//  BDSKGroupTextFieldCell.m
//  BibDesk
//
//  Created by Christiaan Hofman on 22/07/2021.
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

#import "BDSKGroupTextFieldCell.h"
#import "NSColor_BDSKExtensions.h"
#import "NSFont_BDSKExtensions.h"


@implementation BDSKGroupTextFieldCell

@synthesize displayAsColor;

- (NSSize)cellSizeForBounds:(NSRect)rect {
    NSSize size = [super cellSizeForBounds:rect];
    if ([self displayAsColor])
        size.width = size.height + 4.0;
    return size;
}

- (void)drawInteriorWithFrame:(NSRect)cellFrame inView:(NSView *)controlView {
    if ([self displayAsColor]) {
        NSColor *color = [NSColor colorWithFourByteString:[self stringValue]];
        NSRect rect = cellFrame;
        rect.size.width = NSHeight(cellFrame);
        rect.origin.x += 2.0;
        [NSGraphicsContext saveGraphicsState];
        [[NSBezierPath bezierPathWithOvalInRect:rect] addClip];
        [color drawSwatchInRect:rect];
        [NSGraphicsContext restoreGraphicsState];
    } else {
        [super drawInteriorWithFrame:cellFrame inView:controlView];
    }
}

@end
