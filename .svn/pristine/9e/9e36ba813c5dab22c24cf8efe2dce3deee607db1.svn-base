//
//  BDSKNotesOutlineView.m
//  Bibdesk
//
//  Created by Christiaan Hofman on 5/6/10.
/*
 This software is Copyright (c) 2010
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

#import "BDSKNotesOutlineView.h"
#import "NSGeometry_BDSKExtensions.h"

#define RESIZE_EDGE_HEIGHT 5.0

@implementation BDSKNotesOutlineView

@dynamic delegate;

- (void)resizeRow:(NSInteger)row withEvent:(NSEvent *)theEvent {
    id item = [self itemAtRow:row];
    NSPoint startPoint = [self convertPoint:[theEvent locationInWindow] fromView:nil];
    CGFloat startHeight = NSHeight([self rectOfRow:row]) - [self intercellSpacing].width;
	BOOL keepGoing = YES;
	
    [[NSCursor resizeUpDownCursor] push];
    
	while (keepGoing) {
		theEvent = [[self window] nextEventMatchingMask: NSEventMaskLeftMouseUp | NSEventMaskLeftMouseDragged];
		switch ([theEvent type]) {
			case NSEventTypeLeftMouseDragged:
            {
                NSPoint currentPoint = [self convertPoint:[theEvent locationInWindow] fromView:nil];
                CGFloat currentHeight = fmax([self rowHeight], round(startHeight + currentPoint.y - startPoint.y));
                
                [[self delegate] outlineView:self setHeightOfRow:currentHeight byItem:item];
                [NSAnimationContext beginGrouping];
                [[NSAnimationContext currentContext] setDuration:0.0];
                [self noteHeightOfRowsWithIndexesChanged:[NSIndexSet indexSetWithIndex:row]];
                [NSAnimationContext endGrouping];
                
                break;
			}
            
            case NSEventTypeLeftMouseUp:
                keepGoing = NO;
                break;
			
            default:
                break;
        }
    }
    [NSCursor pop];
}

- (void)mouseDown:(NSEvent *)theEvent {
    if ([theEvent clickCount] == 1 && [[self delegate] respondsToSelector:@selector(outlineView:setHeightOfRow:byItem:)]) {
        NSPoint mouseLoc = [self convertPoint:[theEvent locationInWindow] fromView:nil];
        NSInteger row = [self rowAtPoint:mouseLoc];
        
        if (row != -1) {
            NSRect rect = BDSKSliceRect([self rectOfRow:row], RESIZE_EDGE_HEIGHT, [self isFlipped] ? NSRectEdgeMaxY : NSRectEdgeMinY);
            if (NSMouseInRect(mouseLoc, rect, [self isFlipped]) && NSEventTypeLeftMouseDragged == [[NSApp nextEventMatchingMask:(NSEventMaskLeftMouseUp | NSEventMaskLeftMouseDragged) untilDate:[NSDate distantFuture] inMode:NSEventTrackingRunLoopMode dequeue:NO] type]) {
                [self resizeRow:row withEvent:theEvent];
                return;
            }
        }
    }
    [super mouseDown:theEvent];
}

static inline BOOL tableColumnIsFirst(NSTableColumn *tableColumn, NSArray *tableColumns) {
    for (NSTableColumn *tc in tableColumns) {
        if ([tc isHidden] == NO)
            return tc == tableColumn;
    }
    return NO;
}

- (NSRect)frameOfCellAtColumn:(NSInteger)column row:(NSInteger)row {
    if (column == -1 || ([self levelForRow:row] > 0 && [[self tableColumns] objectAtIndex:column] == [self outlineTableColumn])) {
        NSRect frame = NSZeroRect;
        NSInteger numColumns = [self numberOfColumns];
        NSArray *tcs = [self tableColumns];
        for (column = 0; column < numColumns; column++) {
            if ([[tcs objectAtIndex:column] isHidden] == NO)
                frame = NSUnionRect(frame, [super frameOfCellAtColumn:column row:row]);
        }
        NSInteger level = [self levelForRow:row];
        if (level > 0 && tableColumnIsFirst([self outlineTableColumn], [self tableColumns]))
            frame = BDSKShrinkRect(frame, -[self indentationPerLevel] * level, NSRectEdgeMinX);
        return frame;
    }
    return [super frameOfCellAtColumn:column row:row];
}

@end


@implementation BDSKNoteTableRowView

- (void)drawRect:(NSRect)dirtyRect {
    [super drawRect:dirtyRect];
    
    if (resizeIndicatorCell == nil) {
        NSImage *image = [[NSImage alloc] initWithSize:NSMakeSize(7.0, 5.0)];
        [image lockFocus];
        [[NSColor colorWithGenericGamma22White:0.0 alpha:0.7] setStroke];
        [NSBezierPath strokeLineFromPoint:NSMakePoint(1.0, 3.5) toPoint:NSMakePoint(7.0, 3.5)];
        [NSBezierPath strokeLineFromPoint:NSMakePoint(3.0, 1.5) toPoint:NSMakePoint(5.0, 1.5)];
        [image unlockFocus];
        [image setTemplate:YES];
        
        resizeIndicatorCell = [[NSImageCell alloc] initImageCell:image];
        [resizeIndicatorCell setImageScaling:NSImageScaleNone];
        [resizeIndicatorCell setImageAlignment:NSImageAlignBottom];
    }
    
    [resizeIndicatorCell setBackgroundStyle:[self interiorBackgroundStyle]];
    [resizeIndicatorCell drawWithFrame:[self bounds] inView:self];
}

- (void)resetCursorRects {
    [super resetCursorRects];
    
    NSCursor *cursor = [NSCursor resizeUpDownCursor];
    NSTableView *ov = (id)[self superview];
    if ([ov isKindOfClass:[NSTableView class]] && [ov rowHeight] + [ov intercellSpacing].height >= NSHeight([self frame]))
            cursor = [NSCursor resizeDownCursor];
    
    [self addCursorRect:BDSKSliceRect([self bounds], RESIZE_EDGE_HEIGHT, [self isFlipped] ? NSRectEdgeMaxY : NSRectEdgeMinY) cursor:cursor];
}

@end
