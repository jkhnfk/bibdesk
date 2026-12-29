//
//  BDSKFontWell.m
//  Bibdesk
//
//  Created by Christiaan Hofman on 3/17/10.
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

#import "BDSKFontWell.h"
#import "NSFont_BDSKExtensions.h"
#import "NSImage_BDSKExtensions.h"

#define BDSKNSFontPanelDescriptorsPboardType    @"NSFontPanelDescriptorsPboardType"
#define BDSKNSFontPanelFamiliesPboardType       @"NSFontPanelFamiliesPboardType"
#define UTIForNSPboardType(type) CFBridgingRelease(UTTypeCreatePreferredIdentifierForTag(kUTTagClassNSPboardType, (__bridge CFStringRef)type, NULL))
#define BDSKNSFontCollectionFontDescriptors     @"NSFontCollectionFontDescriptors"

#define BDSKFontWellWillBecomeActiveNotification @"BDSKFontWellWillBecomeActiveNotification"

#define FONTNAME_KEY     @"fontName"
#define FONTSIZE_KEY     @"fontSize"
#define TEXTCOLOR_KEY    @"textColor"
#define HASTEXTCOLOR_KEY @"hasTextColor"

#define FONT_KEY         @"font"
#define ACTION_KEY       @"action"
#define TARGET_KEY       @"target"


@interface BDSKFontWell ()
- (void)changeActive:(id)sender;
@end


@implementation BDSKFontWell

@dynamic active, fontName, fontSize;

+ (Class)cellClass {
    return [BDSKFontWellCell class];
}

- (void)commonInit {
    if ([self font] == nil)
        [self setFont:[NSFont systemFontOfSize:0.0]];
    [self setTitle:[NSString stringWithFormat:@"%@ %ld", [[self font] localizedFontName], (long)[self fontSize]]];
    [[self cell] setAction:@selector(changeActive:)];
    [[self cell] setTarget:self];
    [self registerForDraggedTypes:@[BDSKNSFontPanelDescriptorsPboardType, BDSKNSFontPanelFamiliesPboardType]];
}

- (instancetype)initWithFrame:(NSRect)frame {
    self = [super initWithFrame:frame];
    if (self) {
        [self commonInit];
    }
    return self;
}

- (instancetype)initWithCoder:(NSCoder *)decoder {
    self = [super initWithCoder:decoder];
    if (self) {
		NSButtonCell *oldCell = [self cell];
		if (NO == [oldCell isKindOfClass:[[self class] cellClass]]) {
            BDSKASSERT_NOT_REACHED("BDSKFontWell has wrong cell");
			BDSKFontWellCell *newCell = [[[[self class] cellClass] alloc] init];
			[newCell setAlignment:[oldCell alignment]];
			[newCell setEditable:[oldCell isEditable]];
			[newCell setTarget:[oldCell target]];
			[newCell setAction:[oldCell action]];
			[self setCell:newCell];
		}
        action = NSSelectorFromString([decoder decodeObjectForKey:ACTION_KEY]);
        target = [decoder decodeObjectForKey:TARGET_KEY];
        [self commonInit];
    }
    return self;
}

- (void)encodeWithCoder:(NSCoder *)coder {
    [super encodeWithCoder:coder];
    [coder encodeObject:NSStringFromSelector(action) forKey:ACTION_KEY];
    [coder encodeConditionalObject:target forKey:TARGET_KEY];
}

- (void)viewWillMoveToWindow:(NSWindow *)newWindow {
    [self deactivate];
    [super viewWillMoveToWindow:newWindow];
}

- (void)fontWellWillBecomeActive:(NSNotification *)notification {
    id sender = [notification object];
    if (sender != self && [self isActive]) {
        [self deactivate];
    }
}

- (void)fontPanelWillClose:(NSNotification *)notification {
    [self deactivate];
}

- (void)changeFontFromFontManager:(id)sender {
    if ([self isActive]) {
        [self setFont:[sender convertFont:[self font]]];
        [self sendAction:[self action] to:[self target]];
    }
}

- (void)changeActive:(id)sender {
    if ([self isEnabled]) {
        if ([self isActive])
            [self activate];
        else
            [self deactivate];
    }
}

- (void)activate {
    NSNotificationCenter *nc = [NSNotificationCenter defaultCenter];
    NSFontManager *fm = [NSFontManager sharedFontManager];
    
    [nc postNotificationName:BDSKFontWellWillBecomeActiveNotification object:self];
    
    [fm setSelectedFont:[self font] isMultiple:NO];
    [fm orderFrontFontPanel:self];
    
    [nc addObserver:self selector:@selector(fontWellWillBecomeActive:)
               name:BDSKFontWellWillBecomeActiveNotification object:nil];
    [nc addObserver:self selector:@selector(fontPanelWillClose:)
               name:NSWindowWillCloseNotification object:[fm fontPanel:YES]];
    
    [self setState:NSControlStateValueOn];
    [self setNeedsDisplay:YES];
}

- (void)deactivate {
    [[NSNotificationCenter defaultCenter] removeObserver:self];
    [self setState:NSControlStateValueOff];
    [self setNeedsDisplay:YES];
}

- (void)fontChanged {
    if ([self isActive])
        [[NSFontManager sharedFontManager] setSelectedFont:[self font] isMultiple:NO];
    [self setTitle:[NSString stringWithFormat:@"%@ %ld", [[self font] localizedFontName], (long)[self fontSize]]];
    [self setNeedsDisplay:YES];
}

#pragma mark Accessors

- (SEL)action {
    return action;
}

- (void)setAction:(SEL)selector {
    if (selector != action) {
        action = selector;
    }
}

- (id)target {
    return target;
}

- (void)setTarget:(id)newTarget {
    if (target != newTarget) {
        target = newTarget;
    }
}

- (BOOL)isActive {
    return [self state] == NSControlStateValueOn;
}

- (void)setFont:(NSFont *)newFont {
    BOOL didChange = [[self font] isEqual:newFont] == NO;
    [super setFont:newFont];
    if (didChange)
        [self fontChanged];
}

- (NSString *)fontName {
    return [[self font] fontName];
}

- (void)setFontName:(NSString *)fontName {
    NSFont *newFont = [NSFont fontWithName:fontName size:[[self font] pointSize]];
    if (newFont)
        [self setFont:newFont];
}

- (CGFloat)fontSize {
    return [[self font] pointSize];
}

- (void)setFontSize:(CGFloat)pointSize {
    NSFont *newFont = [NSFont fontWithName:[[self font] fontName] size:pointSize];
    if (newFont)
        [self setFont:newFont];
}

- (void)mouseDown:(NSEvent *)theEvent {
    [[self cell] setHighlighted:YES];
    [self setNeedsDisplay:YES];
    
    if (NSEventTypeLeftMouseDragged == [[NSApp nextEventMatchingMask:(NSEventMaskLeftMouseUp | NSEventMaskLeftMouseDragged) untilDate:[NSDate distantFuture] inMode:NSEventTrackingRunLoopMode dequeue:NO] type]) {
        [[self cell] setHighlighted:NO];
        [self setNeedsDisplay:YES];
        
        NSRect bounds = [self bounds];
        
        NSImage *dragImage = [[NSImage alloc] initBitmapWithSize:bounds.size scale:[[self window] backingScaleFactor] drawingHandler:^(NSRect rect){
            if (@available(macOS 11.0, *)) {
                [[self effectiveAppearance] performAsCurrentDrawingAppearance:^{
                    [[self cell] drawInteriorWithFrame:rect inView:self];
                }];
            } else if (@available(macOS 10.14, *)) {
                NSAppearance *appearance = [NSAppearance currentAppearance];
                [NSAppearance setCurrentAppearance:[self effectiveAppearance]];
                [[self cell] drawInteriorWithFrame:rect inView:self];
                [NSAppearance setCurrentAppearance:appearance];
            } else {
                [[self cell] drawInteriorWithFrame:rect inView:self];
            }
        }];
        
        NSDictionary *dict = @{BDSKNSFontCollectionFontDescriptors: @[[[self font] fontDescriptor]], NSFontSizeAttribute: [NSNumber numberWithDouble:[[self font] pointSize]]};
        NSData *data = [NSKeyedArchiver archivedDataWithRootObject:dict requiringSecureCoding:YES error:NULL];
        NSPasteboardItem *item = [[NSPasteboardItem alloc] init];
        [item setData:data forType:UTIForNSPboardType(BDSKNSFontPanelDescriptorsPboardType)];
        
        NSDraggingItem *dragItem = [[NSDraggingItem alloc] initWithPasteboardWriter:item];
        [dragItem setDraggingFrame:bounds contents:dragImage];
        
        [self beginDraggingSessionWithItems:@[dragItem] event:theEvent source:self];
    } else {
        [super mouseDown:theEvent];
    }
}

#pragma mark NSDraggingSource protocol

- (NSDragOperation)draggingSession:(NSDraggingSession *)session sourceOperationMaskForDraggingContext:(NSDraggingContext)context {
    return NSDragOperationGeneric;
}

#pragma mark NSDraggingDestination protocol

- (NSDragOperation)draggingEntered:(id <NSDraggingInfo>)sender {
    if ([self isEnabled] && [sender draggingSource] != self && [[sender draggingPasteboard] availableTypeFromArray:@[BDSKNSFontPanelDescriptorsPboardType, BDSKNSFontPanelFamiliesPboardType]]) {
        [[self cell] setHighlighted:YES];
        [self setNeedsDisplay:YES];
        return NSDragOperationGeneric;
    } else
        return NSDragOperationNone;
}

- (void)draggingExited:(id <NSDraggingInfo>)sender {
    if ([self isEnabled] && [sender draggingSource] != self && [[sender draggingPasteboard] availableTypeFromArray:@[BDSKNSFontPanelDescriptorsPboardType, BDSKNSFontPanelFamiliesPboardType]]) {
        [[self cell] setHighlighted:NO];
        [self setNeedsDisplay:YES];
    }
}

- (BOOL)prepareForDragOperation:(id <NSDraggingInfo>)sender {
    return [self isEnabled] && [sender draggingSource] != self && [[sender draggingPasteboard] availableTypeFromArray:@[BDSKNSFontPanelDescriptorsPboardType, BDSKNSFontPanelFamiliesPboardType]];
} 

- (BOOL)performDragOperation:(id <NSDraggingInfo>)sender{
    NSPasteboard *pboard = [sender draggingPasteboard];
    NSString *type = [pboard availableTypeFromArray:@[BDSKNSFontPanelDescriptorsPboardType, BDSKNSFontPanelFamiliesPboardType]];
    NSFont *droppedFont = nil;
    
    @try {
        if ([type isEqualToString:BDSKNSFontPanelDescriptorsPboardType]) {
            NSData *data = [pboard dataForType:type];
            NSDictionary *dict = [data isKindOfClass:[NSData class]] ? [NSKeyedUnarchiver unarchivedObjectOfClasses:[NSSet setWithObjects:[NSDictionary class], [NSString class], [NSNumber class], [NSArray class], [NSFontDescriptor class], nil] fromData:data error:NULL] : nil;
            if ([dict isKindOfClass:[NSDictionary class]]) {
                NSArray *fontDescriptors = [dict objectForKey:BDSKNSFontCollectionFontDescriptors];
                NSFontDescriptor *fontDescriptor = ([fontDescriptors isKindOfClass:[NSArray class]] && [fontDescriptors count]) ? [fontDescriptors objectAtIndex:0] : nil;
                if ([fontDescriptor isKindOfClass:[NSFontDescriptor class]]) {
                    NSNumber *size = [[fontDescriptor fontAttributes] objectForKey:NSFontSizeAttribute] ?: [dict objectForKey:NSFontSizeAttribute];
                    CGFloat fontSize = [size respondsToSelector:@selector(doubleValue)] ? [size doubleValue] : [self fontSize];
                    droppedFont = [NSFont fontWithDescriptor:fontDescriptor size:fontSize];
                }
            }
        } else if ([type isEqualToString:BDSKNSFontPanelFamiliesPboardType]) {
            NSArray *families = [pboard propertyListForType:type];
            NSString *family = ([families isKindOfClass:[NSArray class]] && [families count]) ? [families objectAtIndex:0] : nil;
            if ([family isKindOfClass:[NSString class]])
                droppedFont = [[NSFontManager sharedFontManager] convertFont:[self font] toFamily:family];
        }
    }
    @catch (id exception) {
        NSLog(@"Ignoring exception %@ when dropping on SKFontWell failed", exception);
    }
    
    if (droppedFont) {
        [self setFont:droppedFont];
        [self sendAction:[self action] to:[self target]];
    }
    
    [[self cell] setHighlighted:NO];
    [self setNeedsDisplay:YES];
    
	return droppedFont != nil;
}

@end

#pragma mark -

@implementation BDSKFontWellCell

- (void)commonInit {
    [self setBezelStyle:NSBezelStyleShadowlessSquare]; // this is mainly to make it selectable
    [self setButtonType:NSButtonTypePushOnPushOff];
    [self setState:NSControlStateValueOff];
}
 
- (instancetype)initTextCell:(NSString *)aString {
    self = [super initTextCell:aString];
    if (self) {
        [self commonInit];
    }
    return self;
}

- (instancetype)initImageCell:(NSImage *)anImage {
    self = [super initImageCell:anImage];
    if (self) {
        [self commonInit];
    }
    return self;
}

- (instancetype)initWithCoder:(NSCoder *)decoder {
    self = [super initWithCoder:decoder];
    if (self) {
        [self commonInit];
	}
	return self;
}

- (void)drawBezelWithFrame:(NSRect)frame inView:(NSView *)controlView {
    static NSTextFieldCell *bgCell = nil;
    if (bgCell == nil) {
        bgCell = [[NSTextFieldCell alloc] initTextCell:@""];
        [bgCell setBezeled:YES];
    }
    [bgCell drawWithFrame:frame inView:controlView];
    [bgCell setControlView:nil];
    
    if ([self state] == NSControlStateValueOn) {
        [NSGraphicsContext saveGraphicsState];
        [[NSGraphicsContext currentContext] setCompositingOperation:NSCompositingOperationMultiply];
        [[NSColor selectedControlColor] setFill];
        [NSBezierPath fillRect:NSInsetRect(frame, 1.0, 1.0)];
        [NSGraphicsContext restoreGraphicsState];
    }
    if ([self isHighlighted]) {
        [NSGraphicsContext saveGraphicsState];
        [[[NSColor textColor] colorWithAlphaComponent:0.3] setStroke];
        [NSBezierPath strokeRect:NSInsetRect(frame, 0.5, 0.5)];
        [NSGraphicsContext restoreGraphicsState];
    }
}

- (NSString *)accessibilitySubrole {
    return @"AXFontWell";
}

- (NSString *)accessibilityRoleDescription {
    return NSLocalizedString(@"font well", @"Accessibility description");
}

- (id)accessibilityValue {
    return [self title];
}

- (NSString *)accessibilityLabel {
    return nil;
}

- (NSString *)accessibilityTitle {
    return nil;
}

@end
