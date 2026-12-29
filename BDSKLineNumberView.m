//
//  BDSKLineNumberView.m
//  Bibdesk
//
//  Created by Christiaan Hofman on 1/5/12.
/*
 This software is Copyright (c) 2012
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

#import "BDSKLineNumberView.h"
#import "BDSKErrorObject.h"
#import "NSColor_BDSKExtensions.h"

#define DEFAULT_THICKNESS   22.0
#define MARKER_THICKNESS    12.0
#define RULER_MARGIN        4.0

@implementation BDSKLineNumberView

@dynamic requiredRuleThickness;

static NSDictionary *lineNumberAttributes = nil;

+ (void)initialize {
    BDSKINITIALIZE;
    NSFont *font = [NSFont userFixedPitchFontOfSize:[NSFont systemFontSizeForControlSize:NSControlSizeMini]];
    NSColor *color = [NSColor secondaryLabelColor];
    lineNumberAttributes = @{NSFontAttributeName: font, NSForegroundColorAttributeName: color};
}

- (void)viewFrameDidChange:(NSNotification *)notification {
    [self setNeedsDisplay:YES];
}

- (instancetype)initWithScrollView:(NSScrollView *)scrollView orientation:(NSRulerOrientation)orientation {
    self = [super initWithScrollView:scrollView orientation:orientation];
    if (self) {
        [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(viewFrameDidChange:) name:NSViewBoundsDidChangeNotification object:[scrollView contentView]];
    }
    return self;
}

- (void)textDidChange:(NSNotification *)notification {
	lineCharacterIndexes = nil;
    [self setNeedsDisplay:YES];
}

- (void)setClientView:(NSView *)aView {
	id oldClientView = [self clientView];
    NSNotificationCenter *nc = [NSNotificationCenter defaultCenter];
	
    if ([oldClientView isKindOfClass:[NSTextView class]]) {
		[nc removeObserver:self name:NSTextStorageDidProcessEditingNotification object:[(NSTextView *)oldClientView textStorage]];
		[nc removeObserver:self name:NSViewFrameDidChangeNotification object:oldClientView ];
    }
    
    [super setClientView:aView];
    
    if ([aView isKindOfClass:[NSTextView class]]) {
		[nc addObserver:self selector:@selector(textDidChange:) name:NSTextStorageDidProcessEditingNotification object:[(NSTextView *)aView textStorage]];
		[nc addObserver:self selector:@selector(viewFrameDidChange:) name:NSViewFrameDidChangeNotification object:aView];
    }
    lineCharacterIndexes = nil;
}

- (void)setMarkers:(NSArray *)markers {
    [super setMarkers:markers];
    if (errorMarkers)
        [errorMarkers removeAllObjects];
    else
        errorMarkers = [[NSMapTable alloc] initWithKeyOptions:NSPointerFunctionsOpaqueMemory | NSPointerFunctionsIntegerPersonality valueOptions:NSPointerFunctionsStrongMemory | NSPointerFunctionsObjectPersonality capacity:0];
    for (NSRulerMarker *marker in markers) {
        id object = [marker representedObject];
        if ([object isKindOfClass:[BDSKErrorObject class]]) {
            NSInteger line = [object lineNumber];
            if (line > 0)
                NSMapInsert(errorMarkers, (const void *)(line - 1), (__bridge void *)marker);
        }
    }
}

- (void)addMarker:(NSRulerMarker *)marker {
    [super addMarker:marker];
    id object = [marker representedObject];
    if ([object isKindOfClass:[BDSKErrorObject class]]) {
        NSInteger line = [object lineNumber];
        if (line > 0) {
            if (errorMarkers == nil)
                errorMarkers = [[NSMapTable alloc] initWithKeyOptions:NSPointerFunctionsOpaqueMemory | NSPointerFunctionsIntegerPersonality valueOptions:NSPointerFunctionsStrongMemory | NSPointerFunctionsObjectPersonality capacity:0];
            NSMapInsert(errorMarkers, (const void *)(line - 1), (__bridge void *)marker);
        }
    }
}

- (void)removeMarker:(NSRulerMarker *)marker {
    [super removeMarker:marker];
    id object = [marker representedObject];
    if (errorMarkers && [object isKindOfClass:[BDSKErrorObject class]]) {
        NSInteger line = [object lineNumber];
        if (line > 0)
            NSMapRemove(errorMarkers, (const void *)(line - 1));
    }
}

static NSPointerArray *createLineCharacterIndexesForString(NSString *string) {
    NSUInteger idx = 0, stringLength = [string length], lineEnd, contentsEnd;
    NSPointerArray *lineCharacterIndexes = [[NSPointerArray alloc] initWithOptions:NSPointerFunctionsOpaqueMemory | NSPointerFunctionsIntegerPersonality];
    
    do {
        [lineCharacterIndexes addPointer:(void *)idx];
        idx = NSMaxRange([string lineRangeForRange:NSMakeRange(idx, 0)]);
    } while (idx < stringLength);

    [string getLineStart:NULL end:&lineEnd contentsEnd:&contentsEnd forRange:NSMakeRange((NSUInteger)[lineCharacterIndexes pointerAtIndex:[lineCharacterIndexes count] - 1], 0)];
    if (contentsEnd < lineEnd)
        [lineCharacterIndexes addPointer:(void *)idx];
    
    return lineCharacterIndexes;
}

- (NSPointerArray *)lineCharacterIndexes {
	if (lineCharacterIndexes == nil) {
        id view = [self clientView];
        
        if ([view isKindOfClass:[NSTextView class]]) {
            lineCharacterIndexes = createLineCharacterIndexesForString([view string]);
            
            CGFloat oldThickness = [self ruleThickness];
            CGFloat newThickness = [self requiredRuleThickness];
            if (fabs(oldThickness - newThickness) >= 1.0) {
                dispatch_async(dispatch_get_main_queue(), ^{
                    [self setRuleThickness:newThickness];
                });
            }
        }
    }
	return lineCharacterIndexes;
}

- (NSUInteger)lineForCharacterIndex:(NSUInteger)anIndex {
	NSPointerArray *lines = [self lineCharacterIndexes];
    NSUInteger left = 0, right = [lines count], mid, lineStart;

    while (right - left > 1) {
        mid = (right + left) / 2;
        lineStart = (NSUInteger)[lines pointerAtIndex:mid];
        if (anIndex < lineStart)
            right = mid;
        else if (anIndex > lineStart)
            left = mid;
        else
            return mid;
    }
    return left;
}

- (CGFloat)requiredRuleThickness {
    NSUInteger i = (NSUInteger)log10([[self lineCharacterIndexes] count]) + 1;
    NSMutableString *string = [NSMutableString string];
    while (i-- > 0) [string appendString:@"0"];
    return ceilf(fmax(DEFAULT_THICKNESS, [string sizeWithAttributes:lineNumberAttributes].width + RULER_MARGIN + MARKER_THICKNESS));
}

- (void)drawHashMarksAndLabelsInRect:(NSRect)aRect {
    id view = [self clientView];
	
    if ([view isKindOfClass:[NSTextView class]]) {
        NSLayoutManager *lm = [view layoutManager];
        NSTextContainer *container = [view textContainer];
        NSRect visibleRect = [[[self scrollView] contentView] bounds];
        NSRange range = [lm characterRangeForGlyphRange:[lm glyphRangeForBoundingRect:visibleRect inTextContainer:container] actualGlyphRange:NULL];
        NSRange nullRange = NSMakeRange(NSNotFound, 0);
        NSString *label;
        NSRectArray rects;
        CGFloat offsetX = NSMaxX([self bounds]) - RULER_MARGIN;
        CGFloat offsetY = [view textContainerInset].height - NSMinY(visibleRect);
        NSSize labelSize;
		NSPointerArray *lines = [self lineCharacterIndexes];
        NSUInteger rectCount, i, line, count = [lines count];
        NSRulerMarker *marker;
        NSRect rect, markerRect = NSMakeRect(1.0, 0.0, MARKER_THICKNESS, MARKER_THICKNESS);
        
        // one extra for any newline at the end, which doesn't have a glyph
        range.length++;
        
        [self removeAllToolTips];
        
        for (line = [self lineForCharacterIndex:range.location]; line < count; line++) {
            i = (NSUInteger)[lines pointerAtIndex:line];
            
            if (NSLocationInRange(i, range)) {
                rects = [lm rectArrayForCharacterRange:NSMakeRange(i, 0) withinSelectedCharacterRange:nullRange inTextContainer:container rectCount:&rectCount];
                if (rectCount > 0) {
                    if (errorMarkers && (marker = (__bridge id)NSMapGet(errorMarkers, (const void *)line))) {
                        markerRect.origin.y = offsetY + NSMidY(rects[0]) - 0.5 * MARKER_THICKNESS;
                        [[marker image] drawInRect:markerRect fromRect:NSZeroRect operation:NSCompositingOperationSourceOver fraction:1.0 respectFlipped:YES hints:nil];
                        [self addToolTipRect:markerRect owner:self userData:(void *)line];
                    }
                    label = [NSString stringWithFormat:@"%lu", (unsigned long)(line + 1)];
                    labelSize = [label sizeWithAttributes:lineNumberAttributes];
                    rect = NSMakeRect(offsetX - labelSize.width, offsetY + NSMidY(rects[0]) - 0.5 * labelSize.height, labelSize.width, labelSize.height);
                    [label drawInRect:rect withAttributes:lineNumberAttributes];
                }
            }
			if (i > NSMaxRange(range))
				break;
        }
    }
}

- (void)drawMarkersInRect:(NSRect)aRect {}

- (void)mouseDown:(NSEvent *)theEvent {}

- (NSString *)view:(NSView *)view stringForToolTip:(NSToolTipTag)tag point:(NSPoint)point userData:(void *)userData {
    NSRulerMarker *marker = (__bridge id)NSMapGet(errorMarkers, userData);
    BDSKErrorObject *error = (BDSKErrorObject *)[marker representedObject];
    return [NSString stringWithFormat:@"%@: %@", [error errorClassName], [error errorMessage]];
}

@end
