//
//  BDSKGroupOutlineView.m
//  Bibdesk
//
//  Created by Adam Maxwell on 10/19/05.
/*
 This software is Copyright (c) 2005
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

#import "BDSKGroupOutlineView.h"
#import "BDSKStringConstants.h"
#import "NSBezierPath_BDSKExtensions.h"
#import "BDSKTypeSelectHelper.h"
#import "NSParagraphStyle_BDSKExtensions.h"
#import "BDSKGroupImageView.h"
#import "NSFont_BDSKExtensions.h"


@implementation BDSKGroupOutlineView

@synthesize alternateRowHeight;
@dynamic delegate;

- (void)commonInit {
    // the source list style sets the vertical spacing to 0, but using the default spacing gives the same result as Mail
    [self setIntercellSpacing:NSMakeSize(3.0, 2.0)];
    NSFont *countFont = [NSFont fontWithName:@"Helvetica-Bold" size:11.0] ?: [NSFont boldSystemFontOfSize:11.0];
    NSDictionary *countAttrs = @{NSFontAttributeName:countFont, NSParagraphStyleAttributeName:[NSParagraphStyle defaultCenteredParagraphStyle]};
    countString = [[NSMutableAttributedString alloc] initWithString:@"0" attributes:countAttrs];
    alternateRowHeight = [self rowHeight] + [[NSFont systemFontOfSize:9.0] defaultViewLineHeight];
}

- (instancetype)initWithCoder:(NSCoder *)decoder {
    self = [super initWithCoder:decoder];
    if (self) {
        [self commonInit];
    }
    return self;
}

- (instancetype)initWithFrame:(NSRect)frameRect {
    self = [super initWithFrame:frameRect];
    if (self) {
        [self commonInit];
    }
    return self;
}

- (void)setFont:(NSFont *)newFont {
    CGFloat size = [newFont pointSize];
    if ([self font] == nil || fabs([[self font] pointSize] - size) > 0.0) {
        [countString addAttribute:NSFontAttributeName value:[NSFont fontWithName:@"Helvetica-Bold" size:size] ?: [NSFont boldSystemFontOfSize:size] range:NSMakeRange(0, [countString length])];
        if (countImages) [countImages removeAllObjects];
    }
    [super setFont:newFont];
    [self setAlternateRowHeight:[self rowHeight] + [[newFont smallerFont] defaultViewLineHeight]];
}

- (BOOL)validateProposedFirstResponder:(NSResponder *)responder forEvent:(NSEvent *)event {
    if ([responder isKindOfClass:[BDSKGroupImageView class]])
        return YES;
    return [super validateProposedFirstResponder:responder forEvent:event];
}

// make sure that certain rows are only selected as a single selection
- (void)selectRowIndexes:(NSIndexSet *)indexes byExtendingSelection:(BOOL)shouldExtend{
    if ([[self delegate] respondsToSelector:@selector(outlineView:isSingleSelectionItem:)]) {
        // don't extend rows that should be in single selection
        if (shouldExtend && [[self selectedRowIndexes] count] == 1 && 
            [[self delegate] outlineView:self isSingleSelectionItem:[self itemAtRow:[[self selectedRowIndexes] firstIndex]]])
            return;
        // remove single selection rows from multiple selections
        if (shouldExtend || [indexes count] > 1) {
            NSMutableIndexSet *mutableIndexes = [NSMutableIndexSet indexSet];
            [indexes enumerateIndexesUsingBlock:^(NSUInteger row, BOOL *stop){
                if ([[self delegate] outlineView:self isSingleSelectionItem:[self itemAtRow:row]] == NO)
                    [mutableIndexes addIndex:row];
            }];
            indexes = mutableIndexes;
        }
    }
    if ([indexes count]) 
        [super selectRowIndexes:indexes byExtendingSelection:shouldExtend];
}

// the default implementation would be meaningless anyway as we don't allow empty selection
- (IBAction)deselectAll:(id)sender {
	[self selectRowIndexes:[NSIndexSet indexSetWithIndex:1] byExtendingSelection:NO];
	[self scrollRowToVisible:0];
}

- (BOOL)validateUserInterfaceItem:(id<NSValidatedUserInterfaceItem>)item {
    if ([item action] == @selector(deselectAll:))
        return YES;
    else
        return [super validateUserInterfaceItem:item];
}

- (NSImage *)makeBubbleImageWithCount:(NSInteger)count {
    NSImage *countImage = countImages ? (__bridge NSImage *)NSMapGet(countImages, (const void *)count) : nil;
    if (countImage == nil) {
        [countString replaceCharactersInRange:NSMakeRange(0, [countString length]) withString:[NSString stringWithFormat:@"%ld", (long)count]];
        NSSize size = [countString boundingRectWithSize:NSMakeSize(CGFLOAT_MAX, CGFLOAT_MAX) options:0].size;
        if (count == -1)
            size.width = size.height + 2.0;
        else if (count == 0)
            size.width = 0.0;
        else
            size.width = ceil(size.width + M_SQRT1_2 * size.height - 0.1) + 2.0;
        countImage = [[NSImage alloc] initWithSize:size];
        if (count > 0) {
            [countImage lockFocus];
            NSRect rect = NSMakeRect(1.0, 0.0, size.width - 2.0, size.height);
            if (@available(macOS 11.0, *))
                [[NSColor colorWithGenericGamma22White:0.0 alpha:1.0] setFill];
            else
                [[NSColor colorWithGenericGamma22White:0.0 alpha:0.9] setFill];
            [NSBezierPath fillHorizontalOvalInRect:rect];
            [[NSGraphicsContext currentContext] setCompositingOperation:NSCompositingOperationClear];
            [countString drawWithRect:rect options:NSStringDrawingUsesLineFragmentOrigin];
            [countImage unlockFocus];
            [countImage setAccessibilityDescription:[NSString stringWithFormat:@"%ld", count]];
        } else if (count == -1) {
            [countImage lockFocus];
            CGFloat u = size.height / 14.0;
            CGFloat x = 0.5 * size.width;
            NSBezierPath *path = [NSBezierPath bezierPathWithOvalInRect:NSMakeRect(1.0, 0.0, size.width - 2.0, size.height)];
            [path moveToPoint:NSMakePoint(x + 2.6 * u, 8.5 * u)];
            [path appendBezierPathWithArcFromPoint:NSMakePoint(x, 13.0 * u) toPoint:NSMakePoint(x - 5.2 * u, 4.0 * u) radius:0.5 * u];
            [path appendBezierPathWithArcFromPoint:NSMakePoint(x - 5.2 * u, 4.0 * u) toPoint:NSMakePoint(x + 5.2 * u, 4.0 * u) radius:0.5 * u];
            [path appendBezierPathWithArcFromPoint:NSMakePoint(x + 5.2 * u, 4.0 * u) toPoint:NSMakePoint(x, 13.0 * u) radius:0.5 * u];
            [path closePath];
            [path appendBezierPathWithRoundedRect:NSMakeRect(x - 0.8 * u, 7.0 * u, 1.6 * u, 4.0 * u) xRadius:0.8 * u yRadius:0.8 * u];
            [path appendBezierPathWithOvalInRect:NSMakeRect(x - 0.8 * u, 4.8 * u, 1.6 * u, 1.6 * u)];
            [path setWindingRule:NSEvenOddWindingRule];
            if (@available(macOS 11.0, *))
                [[NSColor colorWithGenericGamma22White:0.0 alpha:1.0] setFill];
            else
                [[NSColor colorWithGenericGamma22White:0.0 alpha:0.9] setFill];
            [path fill];
            [countImage unlockFocus];
            [countImage setAccessibilityDescription:[NSString stringWithFormat:NSLocalizedString(@"error", @""), count]];
        }
        [countImage setTemplate:YES];
        if (countImages == nil)
            countImages = [[NSMapTable alloc] initWithKeyOptions:NSPointerFunctionsOpaqueMemory | NSPointerFunctionsIntegerPersonality valueOptions:NSPointerFunctionsStrongMemory | NSPointerFunctionsObjectPersonality capacity:0];
        NSMapInsert(countImages, (const void *)count, (__bridge void *)countImage);
    }
    return countImage;
}

@end
