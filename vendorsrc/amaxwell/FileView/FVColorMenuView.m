//
//  FVColorMenuView.m
//  colormenu
//
//  Created by Adam Maxwell on 02/20/08.
/*
 This software is Copyright (c) 2008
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

#import "FVColorMenuView.h"
#import "FVUtilities.h"
#import "FVFinderLabel.h"

static NSString * const FVColorNameUpdateNotification = @"FVColorNameUpdateNotification";

@interface NSColor (FVYosemiteDeclarations2)
- (NSColor *)systemGrayColor;
@end

@interface FVColorMenuButton : NSButton
@property (nonatomic, readonly) NSString *hoveredLabelName;
@end

@interface FVColorMenuCell : NSButtonCell
{
    BOOL _hovered;
}
@property (nonatomic, getter=isHovered) BOOL hovered;
@end

@interface FVColorMenuView (FVPrivate)
- (void)_handleColorNameUpdate:(NSNotification *)note;
- (void)fvLabelColorAction:(id)sender;
@end

@implementation FVColorMenuView

@synthesize target=_target;
@synthesize action=_action;

#define DEFAULT_FRAME        ((NSRect) { 0.0, 0.0, 188.0, 68.0 })
#define DEFAULT_SIZE         ((NSSize) { 188.0, 68.0 })
#define DEFAULT_HEIGHT       ((CGFloat) 68.0)
#define DEFAULT_BUTTON_FRAME ((NSRect) { 20.0, 28.0, 18.0, 18.0 })
#define DEFAULT_BUTTON_SEP   ((CGFloat) 20.0)
#define LABEL_MARGIN         ((CGFloat) 20.0)

#define FINDER_LABELS { 0, 6, 7, 5, 2, 4, 3, 1 }

+ (FVColorMenuView *)menuView;
{
    return [[self alloc] initWithFrame:DEFAULT_FRAME];
}

- (void)_createButtons
{
    NSMutableArray *buttons = [NSMutableArray array];
    NSRect rect = DEFAULT_BUTTON_FRAME;
    NSInteger tags[8] = FINDER_LABELS;
    for (NSUInteger i = 0; i < 8; i++) {
        NSButton *button = [[FVColorMenuButton alloc] initWithFrame:rect];
        [button setTag:tags[i]];
        [[button cell] setTag:tags[i]];
        [button setTarget:self];
        [button setAction:@selector(fvLabelColorAction:)];
        [self addSubview:button];
        [buttons addObject:button];
        rect.origin.x += DEFAULT_BUTTON_SEP;
    }
    _buttons = [buttons copy];
}

- (id)initWithFrame:(NSRect)aRect
{
    self = [super initWithFrame:aRect];
    if (self) {
        NSBundle *bundle = [NSBundle bundleForClass:[FVColorMenuView self]];
        _labelCell = [[NSTextFieldCell alloc] initTextCell:NSLocalizedStringFromTableInBundle(@"Label:", @"FileView", bundle, @"Finder label menu item title")];
        [_labelCell setFont:[NSFont menuBarFontOfSize:0.0]];
        
        _labelNameCell = [[NSTextFieldCell alloc] initTextCell:@""];
#if defined(MAC_OS_X_VERSION_10_12) && MAC_OS_X_VERSION_MAX_ALLOWED >= MAC_OS_X_VERSION_10_12
        [_labelNameCell setAlignment:NSTextAlignmentCenter];
#else
        [_labelNameCell setAlignment:NSCenterTextAlignment];
#endif
#if !defined(MAC_OS_X_VERSION_10_10) || MAC_OS_X_VERSION_MIN_REQUIRED < MAC_OS_X_VERSION_10_10
        if (floor(NSAppKitVersionNumber) < NSAppKitVersionNumber10_10) {
            [_labelNameCell setFont:[NSFont boldSystemFontOfSize:[NSFont smallSystemFontSize]]];
            [_labelNameCell setTextColor:[NSColor disabledControlTextColor]];
        } else
#endif
        [_labelNameCell setTextColor:[NSColor systemGrayColor]];
        
        [self _createButtons];
        
        _target = nil;
        _action = nil;
        
        if ([_buttons count])
            [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(_handleColorNameUpdate:) name:FVColorNameUpdateNotification object:nil];
        
        [self setAutoresizesSubviews:NO];
    }
    return self;
}

- (void)encodeWithCoder:(NSCoder *)coder
{
    [super encodeWithCoder:coder];
    [coder encodeObject:_labelCell forKey:@"_labelCell"];
    [coder encodeObject:_labelNameCell forKey:@"_labelNameCell"];
    [coder encodeConditionalObject:_target forKey:@"_target"];
    [coder encodeObject:NSStringFromSelector(_action) forKey:@"_action"];
    [_buttons enumerateObjectsUsingBlock:^(NSButton *button, NSUInteger i, BOOL *stop){
        [coder encodeConditionalObject:button forKey:[NSString stringWithFormat:@"_button%lu", (unsigned long)i]];
    }];
}

- (id)initWithCoder:(NSCoder *)coder
{
    self = [super initWithCoder:coder];
    if (self) {
        _labelCell = [coder decodeObjectForKey:@"_labelCell"];
        _labelNameCell = [coder decodeObjectForKey:@"_labelNameCell"];
        _target = [coder decodeObjectForKey:@"_target"];
        _action = NSSelectorFromString([coder decodeObjectForKey:@"_action"]);
        
        NSMutableArray *buttons = [NSMutableArray array];
        NSButton *button;
        for (NSUInteger i = 0; i < 8; i++) {
            if ((button = [coder decodeObjectForKey:[NSString stringWithFormat:@"_button%lu", (unsigned long)i]]))
                [buttons addObject:button];
        }
        _buttons = [buttons copy];
        
        [_labelNameCell setStringValue:@""];
        
        if ([_buttons count] == 0)
            [self _createButtons];
        if ([_buttons count])
            [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(_handleColorNameUpdate:) name:FVColorNameUpdateNotification object:nil];
        
        [self setAutoresizesSubviews:NO];
    }
    return self;
}

- (BOOL)isFlipped { return YES; }

- (BOOL)acceptsFirstResponder { return NO; }

- (void)sizeToFit
{
    [self setFrameSize:DEFAULT_SIZE];
}

- (void)selectLabel:(NSUInteger)label;
{
    NSParameterAssert(0 != [_buttons count]);
    for (NSButton *button in _buttons)
        [button setState:[button tag] == (NSInteger)label ? NSOnState : NSOffState];
}

- (NSInteger)selectedTag;
{
    for (NSButton *button in _buttons) {
        if ([button state] == NSOnState)
            return [button tag];
    }
    return 0;
}

// called by the action receiver
- (NSInteger)tag
{
    return [self selectedTag];
}

- (void)drawRect:(NSRect)aRect {
    NSRect bounds = [self bounds];
    NSRect labelRect = NSZeroRect;
    
    // draw the label
    labelRect.size = [_labelCell cellSize];
    labelRect.origin.x = LABEL_MARGIN;
    labelRect.origin.y = LABEL_MARGIN - NSHeight(labelRect);
    [_labelCell drawWithFrame:labelRect inView:self];
    
    // draw the label name
    labelRect.size.width = NSWidth(bounds) - 2 * LABEL_MARGIN;
    labelRect.size.height = [_labelNameCell cellSize].height;
    labelRect.origin.y = DEFAULT_HEIGHT - NSHeight(labelRect);
    [_labelNameCell drawWithFrame:labelRect inView:self];
}


// notification posted in response to a mouseover so we can update the label name
- (void)_handleColorNameUpdate:(NSNotification *)note
{
    FVColorMenuButton *button = [note object];
    if ([_buttons containsObject:button]) {
        [_labelNameCell setStringValue:[button hoveredLabelName]];
        [self setNeedsDisplay:YES];
    }
}

- (void)fvLabelColorAction:(id)sender
{
#if !defined(MAC_OS_X_VERSION_10_8) || MAC_OS_X_VERSION_MIN_REQUIRED < MAC_OS_X_VERSION_10_8
    if (floor(NSAppKitVersionNumber) < NSAppKitVersionNumber10_8) {
        for (NSButton *button in _buttons) {
            if (button != sender)
                [button setState:NSOffState];
        }
    }
#endif
    
    [self sendAction:[self action] to:[self target]];
    
    // we have to close the menu manually
    [[[self enclosingMenuItem] menu] cancelTracking];
}

@end

@implementation FVColorMenuButton

@dynamic hoveredLabelName;

+ (Class)cellClass
{
    return [FVColorMenuCell class];
}

- (void)_createTrackingArea
{
    NSTrackingAreaOptions options = NSTrackingMouseEnteredAndExited | NSTrackingActiveInKeyWindow | NSTrackingInVisibleRect;
    NSTrackingArea *area = [[NSTrackingArea alloc] initWithRect:[self bounds] options:options owner:self userInfo:nil];
    [self addTrackingArea:area];
}

- (id)initWithFrame:(NSRect)frameRect
{
    self = [super initWithFrame:frameRect];
    if (self) {
        [self setButtonType:NSRadioButton];
        [self setBordered:NO];
        [self _createTrackingArea];
    }
    return self;
}

- (id)initWithCoder:(NSCoder *)coder
{
    self = [super initWithCoder:coder];
    if (self) {
        [self _createTrackingArea];
    }
    return self;
}

- (BOOL)acceptsFirstResponder { return NO; }

- (void)mouseEntered:(NSEvent *)event
{
    [(FVColorMenuCell *)[self cell] setHovered:YES];
    [self setNeedsDisplay:YES];
    [[NSNotificationCenter defaultCenter] postNotificationName:FVColorNameUpdateNotification object:self];
    [super mouseEntered:event];
}

- (void)mouseExited:(NSEvent *)event
{
    [(FVColorMenuCell *)[self cell] setHovered:NO];
    [self setNeedsDisplay:YES];
    [[NSNotificationCenter defaultCenter] postNotificationName:FVColorNameUpdateNotification object:self];
    [super mouseExited:event];
}

- (NSString *)hoveredLabelName
{
    FVColorMenuCell *cell = [self cell];
    if ([cell isHovered] == NO)
        return @"";
    // Finder uses curly quotes around the name, and displays nothing for the X item
    return 0 == [cell tag] ? @"" : [NSString stringWithFormat:@"%C%@%C", (unichar)0x201C, [FVFinderLabel localizedNameForLabel:[cell tag]], (unichar)0x201D];
}

@end

@implementation FVColorMenuCell

@synthesize hovered=_hovered;

#define CELL_SIZE ((NSSize) { 18.0, 18.0 })

- (NSSize)cellSize
{
    return CELL_SIZE;
}

static NSRect __FVSquareRectCenteredInRect(const NSRect iconRect)
{
    // determine aspect ratio (copy paste from FVIcon)
    const NSSize s = (NSSize){ 128.0, 128.0 };
    
    CGFloat ratio = MIN(NSWidth(iconRect) / s.width, NSHeight(iconRect) / s.height);
    NSRect dstRect = iconRect;
    dstRect.size.width = ratio * s.width;
    dstRect.size.height = ratio * s.height;
    
    CGFloat dx = (NSHeight(iconRect) - NSHeight(dstRect)) / 2.0;
    CGFloat dy = (NSHeight(iconRect) - NSHeight(dstRect)) / 2.0;
    dstRect.origin.x += dx;
    dstRect.origin.y += dy;
    
    return dstRect;
}

#define BOX_WIDTH 1.5
#define BOX_RADIUS 2

- (void)drawInteriorWithFrame:(NSRect)frame inView:(NSView *)controlView
{
    frame = __FVSquareRectCenteredInRect(frame);
    NSRect interiorFrame = NSInsetRect(frame, 3.0, 3.0);
    NSInteger tag = [self tag];
    BOOL isLegacy = floor(NSAppKitVersionNumber) < NSAppKitVersionNumber10_10;
    
    [NSGraphicsContext saveGraphicsState];

    // the X doesn't show as selected
    if ([self state] == NSOnState && 0 != tag) {
        [[NSColor lightGrayColor] setStroke];
        NSRect boxRect = [controlView centerScanRect:NSInsetRect(frame, 1.0, 1.0)];
        NSBezierPath *boxPath = nil;
        if (isLegacy)
            boxPath = [NSBezierPath bezierPathWithRoundedRect:boxRect xRadius:BOX_RADIUS yRadius:BOX_RADIUS];
        else
            boxPath = [NSBezierPath bezierPathWithOvalInRect:boxRect];
        [boxPath setLineWidth:BOX_WIDTH];
        [boxPath stroke];
    }
    // draw a box around the moused-over cell (unless it's selected); the X cell always gets highlighted, since it's never drawn as selected
    else if ([self isHovered]) {
        if (isLegacy)
        {
            [[NSColor lightGrayColor] setStroke];
            NSRect boxRect = [controlView centerScanRect:NSInsetRect(frame, 1.0, 1.0)];
            NSBezierPath *boxPath = [NSBezierPath bezierPathWithRoundedRect:boxRect xRadius:BOX_RADIUS yRadius:BOX_RADIUS];
            [[NSColor colorWithCalibratedWhite:0.5 alpha:0.3] setFill];
            [boxPath fill];
            [boxPath setLineWidth:BOX_WIDTH];
            [boxPath stroke];
        }
        else {
            interiorFrame = [controlView centerScanRect:NSInsetRect(frame, 0.5, 0.5)];
        }
    }
    
    [FVFinderLabel drawFinderLabel:tag inRect:interiorFrame];
    
    [NSGraphicsContext restoreGraphicsState];
}

- (id)accessibilityAttributeValue:(NSString *)attribute {
    if ([attribute isEqualToString:NSAccessibilityTitleAttribute])
        return 0 == [self tag] ? nil : [FVFinderLabel localizedNameForLabel:[self tag]];
    else
        return [super accessibilityAttributeValue:attribute];
}

- (NSString *)accessibilityLabel {
    return 0 == [self tag] ? nil : [FVFinderLabel localizedNameForLabel:[self tag]];
}

@end
