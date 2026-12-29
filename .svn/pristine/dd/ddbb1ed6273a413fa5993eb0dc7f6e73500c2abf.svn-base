//
//  BDSKDragImageView.m
//  Bibdesk
//
//  Created by Christiaan Hofman on 28/11/05.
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

#import "BDSKDragImageView.h"
#import "NSBezierPath_BDSKExtensions.h"
#import "BDSKStringConstants.h"

@interface BDSKDragImageView () <NSDraggingSource>
@end

@implementation BDSKDragImageView

@synthesize delegate;

- (void)setDraggingSourceOperationMask:(NSDragOperation)mask forLocal:(BOOL)isLocal {
    if (isLocal)
        localDraggingsourceOperationMask = mask;
    else
        draggingsourceOperationMask = mask;
}

- (NSDragOperation)draggingEntered:(id <NSDraggingInfo>)sender{
    NSDragOperation dragOp = NSDragOperationNone;
	if ([delegate respondsToSelector:@selector(dragImageView:validateDrop:)])
		dragOp = [delegate dragImageView:self validateDrop:sender];
    if (dragOp != NSDragOperationNone) {
        highlighted = YES;
        [self setKeyboardFocusRingNeedsDisplayInRect:[self bounds]];
        [self setNeedsDisplay:YES];
    }
	return dragOp;
}

- (void)draggingExited:(id <NSDraggingInfo>)sender{
    highlighted = NO;
    [self setKeyboardFocusRingNeedsDisplayInRect:[self bounds]];
    [self setNeedsDisplay:YES];
}

- (BOOL)performDragOperation:(id <NSDraggingInfo>)sender {
    highlighted = NO;
    [self setKeyboardFocusRingNeedsDisplayInRect:[self bounds]];
    [self setNeedsDisplay:YES];
    if ([delegate respondsToSelector:@selector(dragImageView:acceptDrop:)])
		return [delegate dragImageView:self acceptDrop:sender];
    return NO;
}

- (void)concludeDragOperation:(id <NSDraggingInfo>)sender {
}

- (void)drawRect:(NSRect)aRect {
    [super drawRect:aRect];
    
    if (highlighted) {
        [[NSColor alternateSelectedControlColor] set];
        [NSBezierPath setDefaultLineWidth:2.0];
        [[NSBezierPath bezierPathWithRoundedRect:NSInsetRect(aRect, 2.0, 2.0) xRadius:5.0 yRadius:5.0] stroke];
    }
}

- (NSDragOperation)draggingSession:(NSDraggingSession *)session sourceOperationMaskForDraggingContext:(NSDraggingContext)context {
    return context == NSDraggingContextWithinApplication ? localDraggingsourceOperationMask : draggingsourceOperationMask;
}

// flag changes during a drag are not forwarded to the application, so we fix that at the end of the drag
- (void)draggingSession:(NSDraggingSession *)session endedAtPoint:(NSPoint)screenPoint operation:(NSDragOperation)operation {
    [[session draggingPasteboard] clearContents];
    [[NSNotificationCenter defaultCenter] postNotificationName:BDSKFlagsChangedNotification object:NSApp];
}

- (void)mouseDown:(NSEvent *)theEvent
{
    BOOL keepOn = YES;
    BOOL isInside = YES;
    NSPoint mouseLoc;
    while(keepOn){
        theEvent = [[self window] nextEventMatchingMask: NSEventMaskLeftMouseUp | NSEventMaskLeftMouseDragged];
        mouseLoc = [self convertPoint:[theEvent locationInWindow] fromView:nil];
        isInside = [self mouse:mouseLoc inRect:[self bounds]];
        switch ([theEvent type]) {
            case NSEventTypeLeftMouseDragged:
                if(isInside){
                    NSArray *items = nil;
                    if ([delegate respondsToSelector:@selector(draggedItemsForDragImageView:)])
                        items = [delegate draggedItemsForDragImageView:self];
                    if (items == nil) {
                        id object = [[self cell] representedObject];
                        if ([[[self cell] representedObject] conformsToProtocol:@protocol(NSPasteboardWriting)])
                            items = @[object];
                    }
                    if ([items count] > 0) {
                        NSImage *dragImage = nil;
                        NSRect imageRect = NSZeroRect;
                        
                        if ([delegate respondsToSelector:@selector(dragImageForDragImageView:)])
                            dragImage = [delegate dragImageForDragImageView:self];
                        if (dragImage == nil) {
                            if ([self imageFrameStyle] == NSImageFrameNone) {
                                dragImage = [[NSImage alloc] initWithSize:[self bounds].size];
                                NSBitmapImageRep *imageRep = [self bitmapImageRepForCachingDisplayInRect:[self bounds]];
                                [self cacheDisplayInRect:[self bounds] toBitmapImageRep:imageRep];
                                [dragImage addRepresentation:imageRep];
                            } else {
                                dragImage = [self image];
                            }
                        }
                        
                        imageRect.size = [dragImage size];
                        imageRect.origin = NSMakePoint(NSMidX([self bounds]) - 0.5 * NSWidth(imageRect), NSMidY([self bounds]) - 0.5 * NSHeight(imageRect));
                        
                        NSMutableArray *dragItems = [NSMutableArray array];
                        
                        for (id<NSPasteboardWriting> item in items) {
                            NSDraggingItem *dragItem = [[NSDraggingItem alloc] initWithPasteboardWriter:item];
                            [dragItem setDraggingFrame:imageRect contents:dragImage];
                            [dragItems addObject:dragItem];
                        }
                        
                        [self beginDraggingSessionWithItems:dragItems event:theEvent source:self];
                    }
					keepOn = NO;
                    break;
                }
            case NSEventTypeLeftMouseUp:
                keepOn = NO;
                break;
            default:
                keepOn = NO;
                break;
        }
    }
}

@end
