//
//  BDSKEditorTextField.m
//  Bibdesk
//
//  Created by Christiaan Hofman on 12/11/07.
/*
 This software is Copyright (c) 2007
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

#import "BDSKEditorTextField.h"
#import "NSImage_BDSKExtensions.h"
#import "NSGeometry_BDSKExtensions.h"
#import "NSView_BDSKExtensions.h"

#define BUTTON_MARGIN_X 2.0
#define BUTTON_MARGIN_Y 4.0

@implementation BDSKEditorTextField

@synthesize buttonAction;
@dynamic representedObject;

+ (Class)cellClass { return [BDSKEditorTextFieldCell class]; }

- (instancetype)initWithCoder:(NSCoder *)decoder {
    self = [super initWithCoder:decoder];
    if (self) {
        NSTextFieldCell *oldCell = [self cell];
        if ([oldCell isKindOfClass:[[self class] cellClass]] == NO) {
            BDSKASSERT_NOT_REACHED("BDSKEditorTextField has wrong cell");
            BDSKComplexStringCell *myCell = [[[[self class] cellClass] alloc] initTextCell:[oldCell stringValue]];
            
            [myCell setFont:[oldCell font]];
            [myCell setControlSize:[oldCell controlSize]];
            [myCell setControlTint:[oldCell controlTint]];
            [myCell setEnabled:[oldCell isEnabled]];
            [myCell setAlignment:[oldCell alignment]];
            [myCell setWraps:[oldCell wraps]];
            [myCell setScrollable:[oldCell isScrollable]];
            [myCell setSelectable:[oldCell isSelectable]];
            [myCell setEditable:[oldCell isEditable]];
            [myCell setBezeled:YES];
            [myCell setBezelStyle:NSTextFieldSquareBezel];
            
            [self setCell:myCell];
        }
        button = [decoder decodeObjectForKey:@"button"];
        buttonAction = NSSelectorFromString([decoder decodeObjectForKey:@"buttonAction"]);
    }
    return self;
}

- (void)encodeWithCoder:(NSCoder *)encoder {
    [super encodeWithCoder:encoder];
    [encoder encodeConditionalObject:button forKey:@"button"];
    [encoder encodeObject:NSStringFromSelector(buttonAction) forKey:@"buttonAction"];
}

- (void)clickButton:(id)sender {
    [self sendAction:[self buttonAction] to:[self target]];
}

- (id)representedObject {
    return [[button cell] representedObject];
}

- (void)setRepresentedObject:(id)object {
    if (object == nil && [button superview]) {
        [button removeFromSuperview];
    } else if (object && [button superview] == nil) {
        NSRect buttonRect = NSInsetRect([self bounds], BUTTON_MARGIN_X, BUTTON_MARGIN_Y);
        buttonRect = BDSKSliceRect(buttonRect, NSHeight(buttonRect), NSRectEdgeMaxX);
        if (button == nil) {
            button = [[BDSKDragButton alloc] initWithFrame:buttonRect];
            [button setButtonType:NSButtonTypeMomentaryChange];
            [button setBordered:NO];
            [button setImagePosition:NSImageOnly];
            [button setImageScaling:NSImageScaleProportionallyDown];
            [button setAutoresizingMask:NSViewMinXMargin | NSViewMaxYMargin];
            [button setTarget:self];
            [button setAction:@selector(clickButton:)];
        } else {
            [button setFrame:buttonRect];
        }
        [self addSubview:button];
    }
    [[button cell] setRepresentedObject:object];
    if ([object isKindOfClass:[NSURL class]]) {
        [button setImage:[NSImage imageForURL:object]];
    } else {
        static NSImage *linkImage = nil;
        if (linkImage == nil) {
            linkImage = [[NSImage imageNamed:NSImageNameFollowLinkFreestandingTemplate] copy];
            [linkImage setAccessibilityDescription:NSLocalizedString(@"crossref", @"Accessibility description")];
        }
        [button setImage:linkImage];
    }
    [(BDSKEditorTextFieldCell *)[self cell] setRightInset:object ? NSWidth([button frame]) + BUTTON_MARGIN_X : 0.0];
    [self setNeedsDisplay:YES];
}

- (BDSKDragButton *)button {
    return [button superview] ? button : nil;
}

- (id)accessibilityHitTest:(NSPoint)point {
    if ([button superview] && NSPointInRect(point, [button convertRectToScreen:[button bounds]]))
        return NSAccessibilityUnignoredAncestor([button cell]);
    return NSAccessibilityUnignoredAncestor(self);
}

@end


@implementation BDSKEditorTextFieldCell

@synthesize rightInset;

- (instancetype)initTextCell:(NSString *)aString {
    self = [super initTextCell:aString];
    if (self) {
        rightInset = 0.0;
    }
    return self;
}

- (instancetype)initWithCoder:(NSCoder *)decoder {
    self = [super initWithCoder:decoder];
    if (self) {
        rightInset = [decoder decodeDoubleForKey:@"rightInset"];
    }
    return self;
}

- (void)encodeWithCoder:(NSCoder *)encoder {
    [super encodeWithCoder:encoder];
    [encoder encodeDouble:rightInset forKey:@"rightInset"];
}

- (NSRect)drawingRectForBounds:(NSRect)theRect {
    NSRect rect = [super drawingRectForBounds:theRect];
    rect.size.width -= rightInset;
    return rect;
}

- (NSSize)cellSizeForBounds:(NSRect)aRect {
    NSSize cellSize = [super cellSizeForBounds:aRect];
    cellSize.width += rightInset;
    return cellSize;
}

- (NSArray *)accessibilityChildren {
    BDSKDragButton *button = [(BDSKEditorTextField *)[self controlView] button];
    if (button)
        return NSAccessibilityUnignoredChildrenForOnlyChild(button);
    return nil;
}

- (id)accessibilityHitTest:(NSPoint)point {
    NSButton *button = [(BDSKEditorTextField *)[self controlView] button];
    if (button && NSPointInRect(point, [button convertRectToScreen:[button bounds]]))
        return [button accessibilityHitTest:point];
    return NSAccessibilityUnignoredAncestor(self);
}

@end


@implementation BDSKDragButton

+ (Class)cellClass { return [BDSKDragButtonCell class]; }

- (BOOL)canBecomeFirstResponder { return NO; }

- (NSDragOperation)draggingSession:(NSDraggingSession *)session sourceOperationMaskForDraggingContext:(NSDraggingContext)context {
    return NSDragOperationGeneric;
}

@end


@implementation BDSKDragButtonCell : NSButtonCell

- (BOOL)trackMouse:(NSEvent *)event inRect:(NSRect)cellFrame ofView:(NSView *)controlView untilMouseUp:(BOOL)flag {
    BOOL didTrack = [super trackMouse:event inRect:cellFrame ofView:controlView untilMouseUp:flag];
    if (didTrack == NO && [[self representedObject] conformsToProtocol:@protocol(NSPasteboardWriting)]) {
        NSSize imageSize = NSMakeSize(32.0, 32.0);
        NSImage *image = [[self image] dragImageWithCount:0];
        NSRect dragFrame = NSMakeRect(NSMidX(cellFrame) - 0.5 * imageSize.width, NSMidY(cellFrame) - 0.5 * imageSize.height, imageSize.width, imageSize.height);
        NSDraggingItem *dragItem = [[NSDraggingItem alloc] initWithPasteboardWriter:[self representedObject]];
        [dragItem setDraggingFrame:dragFrame contents:image];
        
        [controlView beginDraggingSessionWithItems:@[dragItem] event:event source:(id<NSDraggingSource>)controlView];
        didTrack = YES;
    }
    return didTrack;
}

@end
