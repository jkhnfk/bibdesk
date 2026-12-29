//
//  BDSKStatusBar.m
//  Bibdesk
//
//  Created by Christiaan Hofman on 3/11/05.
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

#import "BDSKStatusBar.h"
#import "NSString_BDSKExtensions.h"
#import "NSGeometry_BDSKExtensions.h"
#import "NSAnimationContext_BDSKExtensions.h"
#import "NSView_BDSKExtensions.h"
#import <Quartz/Quartz.h>

#define LEFT_MARGIN				5.0
#define RIGHT_MARGIN            15.0
#define TEXT_INSET              2.0
#define MARGIN_BETWEEN_ITEMS	2.0
#define ICON_INSET              6.0

@interface BDSKStatusBarIcon : NSObject {
    NSImage *image;
    NSString *identifier;
    NSString *toolTip;
    __weak id parent;
}
- (instancetype)initWithIdentifier:(NSString *)anIdentnfier image:(NSImage *)anImage toolTip:(NSString *)aToolTip parent:(id)aParent NS_DESIGNATED_INITIALIZER;
- (instancetype)init NS_UNAVAILABLE;
@property (nonatomic, readonly) NSImage *image;
@property (nonatomic, readonly) NSString *identifier;
@property (nonatomic, readonly) NSString *toolTip;
@end

#pragma mark -

@implementation BDSKStatusBar

@synthesize leftMargin, rightMargin, progressIndicator, delegate, bottomConstraint;
@dynamic visible, stringValue, font, progressIndicatorStyle, progressIndicatorValue, iconIdentifiers;

+ (id)defaultAnimationForKey:(NSString *)key {
    if ([key isEqualToString:@"offset"])
        return [CABasicAnimation animation];
    return [super defaultAnimationForKey:key];
}

- (instancetype)initWithFrame:(NSRect)frame {
    self = [super initWithFrame:frame];
    if (self) {
        textField = [[NSTextField alloc] init];
        [textField setBezeled:NO];
        [textField setBordered:NO];
        [textField setDrawsBackground:NO];
        [textField setEditable:NO];
        [textField setSelectable:NO];
        [[textField cell] setWraps:NO];
        [textField setAllowsExpansionToolTips:YES];
        [textField setFont:[NSFont systemFontOfSize:[NSFont smallSystemFontSize]]];
        [textField setTextColor:[NSColor labelColor]];
        [textField setTranslatesAutoresizingMaskIntoConstraints:NO];
        [textField setContentCompressionResistancePriority:NSLayoutPriorityDefaultLow forOrientation:NSLayoutConstraintOrientationHorizontal];
        [self addSubview:textField];
        leadingConstraint = [[textField leadingAnchor] constraintEqualToAnchor:[self leadingAnchor] constant:LEFT_MARGIN + TEXT_INSET];
        trailingConstraint = [[self trailingAnchor] constraintEqualToAnchor:[textField trailingAnchor] constant:RIGHT_MARGIN + TEXT_INSET];
        [trailingConstraint setPriority:499.0];
        NSLayoutConstraint *centerYConstraint = [[textField centerYAnchor] constraintEqualToAnchor:[self centerYAnchor]];
        [NSLayoutConstraint activateConstraints:@[leadingConstraint, trailingConstraint, centerYConstraint]];
        
        iconCell = [[NSImageCell alloc] init];
		
		progressIndicator = nil;
		
		icons = [[NSMutableArray alloc] initWithCapacity:2];
		
		delegate = nil;
        
        leftMargin = LEFT_MARGIN;
        rightMargin = RIGHT_MARGIN;
        
        animating = NO;
    }
    return self;
}

- (NSSize)cellSizeForIcon:(NSImage *)icon {
    NSSize iconSize = [icon size];
    CGFloat cellHeight = NSHeight([self bounds]) - ICON_INSET;
    CGFloat cellWidth = cellHeight * (iconSize.height > 0.0 ? iconSize.width / iconSize.height : 1.0);
	return NSMakeSize(cellWidth, cellHeight);
}

- (void)drawRect:(NSRect)dirtyRect {
    if ([icons count] == 0)
        return;
    
    CGFloat fullRightMargin = rightMargin;
    if (progressIndicator)
        fullRightMargin += NSWidth([progressIndicator frame]) + MARGIN_BETWEEN_ITEMS;
	NSRect rect = BDSKShrinkRect([self bounds], fullRightMargin, NSRectEdgeMaxX);
	NSImage *image;
	NSRect iconRect;    
	NSSize size;
	
	for (BDSKStatusBarIcon *icon in icons) {
		image = [icon image];
        size = [self cellSizeForIcon:image];
        NSDivideRect(rect, &iconRect, &rect, size.width, NSRectEdgeMaxX);
        rect = BDSKShrinkRect(rect, MARGIN_BETWEEN_ITEMS, NSRectEdgeMaxX);
        iconRect = BDSKCenterRectVertically(iconRect, size.height, NO);
		[iconCell setImage:image];
		[iconCell drawWithFrame:iconRect inView:self];
	}
}

- (CGFloat)fullLeftMargin {
    return leftMargin + TEXT_INSET;
}

- (CGFloat)fullRightMargin {
    CGFloat fullRightMargin = rightMargin + TEXT_INSET;
    
    if (progressIndicator)
        fullRightMargin += NSWidth([progressIndicator frame]) + MARGIN_BETWEEN_ITEMS;
    
    for (BDSKStatusBarIcon *icon in icons)
        fullRightMargin += [self cellSizeForIcon:[icon image]].width + MARGIN_BETWEEN_ITEMS;
    
    return fullRightMargin;
}

- (BOOL)isVisible {
	return [self superview]  && [self isHidden] == NO;
}

- (CGFloat)offset {
    return [bottomConstraint constant];
}

- (void)setOffset:(CGFloat)offset {
    [bottomConstraint setConstant:offset];
    [[self window] setContentBorderThickness:NSHeight([self frame]) + offset forEdge:NSRectEdgeMinY];
}

- (void)toggleBelowView:(NSView *)view animate:(BOOL)animate {
    if (animating)
        return;
    
    CGFloat duration = animate ? [NSAnimationContext defaultAnimationTimeInterval] : 0.0;
    NSView *contentView = [view superview];
    BOOL visible = (nil == [self superview]);
    CGFloat statusHeight = NSHeight([self frame]);
    NSMutableArray *constraints = [NSMutableArray array];
    
    if (visible) {
        [contentView addSubview:self];
        [constraints addObject:[[self leadingAnchor] constraintEqualToAnchor:[contentView leadingAnchor]]];
        [constraints addObject:[[contentView trailingAnchor] constraintEqualToAnchor:[self trailingAnchor]]];
        [constraints addObject:[[contentView bottomAnchor] constraintEqualToAnchor:[self bottomAnchor] constant:duration > 0.0 ? -statusHeight : 0.0]];
        [constraints addObject:[[self topAnchor] constraintEqualToAnchor:[view bottomAnchor]]];
        [bottomConstraint setActive:NO];
        [NSLayoutConstraint activateConstraints:constraints];
        [contentView layoutSubtreeIfNeeded];
        bottomConstraint = [constraints objectAtIndex:2];
    } else {
        [constraints addObject:[[contentView bottomAnchor] constraintEqualToAnchor:[view bottomAnchor]]];
    }
    
    if (duration > 0.0) {
        animating = YES;
        [NSAnimationContext runAnimationGroup:^(NSAnimationContext *context){
                [context setDuration:duration];
                [[self animator] setOffset:visible ? 0.0 : -statusHeight];
            }
            completionHandler:^{
                if (visible == NO) {
                    [self removeFromSuperview];
                    [NSLayoutConstraint activateConstraints:constraints];
                    bottomConstraint = [constraints lastObject];
                } else {
                    // this fixes an AppKit bug, the window does not notice that its draggable areas change
                    [[self window] setMovableByWindowBackground:YES];
                    [[self window] setMovableByWindowBackground:NO];
                }
                animating = NO;
            }];
    } else if (visible == NO) {
        [[self window] setContentBorderThickness:0.0 forEdge:NSRectEdgeMinY];
        [self removeFromSuperview];
        [NSLayoutConstraint activateConstraints:constraints];
        [contentView layoutSubtreeIfNeeded];
        bottomConstraint = [constraints lastObject];
    } else {
        [[self window] setContentBorderThickness:statusHeight forEdge:NSRectEdgeMinY];
    }
}

#pragma mark Text cell accessors

- (NSString *)stringValue {
	return [textField stringValue];
}

- (void)setStringValue:(NSString *)aString {
	[textField setStringValue:aString];
    // this seems to be necessary to get the expansion tool tip working
    if ([NSString isEmptyString:aString] == NO)
        [[self window] invalidateCursorRectsForView:textField];
}

- (NSFont *)font {
	return [textField font];
}

- (void)setFont:(NSFont *)fontObject {
	[textField setFont:fontObject];
}

- (NSTextAlignment)alignment {
    return [textField alignment];
}

- (void)setAlignment:(NSTextAlignment)newAlignment {
    [textField setAlignment:newAlignment];
}

- (void)setLeftMargin:(CGFloat)margin {
    leftMargin = margin;
    [leadingConstraint setConstant:[self fullLeftMargin]];
    [self setNeedsDisplay:YES];
}

- (void)setRightMargin:(CGFloat)margin {
    rightMargin = margin;
    [trailingConstraint setConstant:[self fullRightMargin]];
    if (progressIndicator)
        [progressTrailingConstraint setConstant:rightMargin + [progressIndicator alignmentRectInsets].right];
}

#pragma mark Icons

- (NSArray *)iconIdentifiers {
	return [icons valueForKey:@"identifier"];
}

- (void)addIcon:(NSImage *)icon withIdentifier:(NSString *)identifier{
	[self addIcon:icon withIdentifier:identifier toolTip:nil];
    
}

- (void)addIcon:(NSImage *)icon withIdentifier:(NSString *)identifier toolTip:(NSString *)toolTip {
    if (icon == nil || identifier == nil)
        return;
	[icons addObject:[[BDSKStatusBarIcon alloc] initWithIdentifier:identifier image:icon toolTip:toolTip parent:self]];
	[self rebuildToolTips];
	[self setNeedsDisplay:YES];
    [trailingConstraint setConstant:[self fullRightMargin]];
}

- (void)removeIconWithIdentifier:(NSString *)identifier {
	NSUInteger i = [icons count];
	while (i--) {
		if ([[[icons objectAtIndex:i] identifier] isEqualToString:identifier]) {
			[icons removeObjectAtIndex:i];
			[self rebuildToolTips];
			[self setNeedsDisplay:YES];
            [trailingConstraint setConstant:[self fullRightMargin]];
			break;
		}
	}
}

- (NSString *)view:(NSView *)view stringForToolTip:(NSToolTipTag)tag point:(NSPoint)point userData:(void *)userData {
	if (userData == NULL)
        return [textField stringValue];
    
    if ([delegate respondsToSelector:@selector(statusBar:toolTipForIdentifier:)])
		return [delegate statusBar:self toolTipForIdentifier:(__bridge NSString *)userData];
	
	for (BDSKStatusBarIcon *icon in icons) {
		if ([[icon identifier] isEqualToString:(__bridge NSString *)userData]) {
			return [icon toolTip];
		}
	}
	return nil;
}

- (void)rebuildToolTips {
    CGFloat fullRightMargin = rightMargin;
    if (progressIndicator)
        fullRightMargin += NSWidth([progressIndicator frame]) + MARGIN_BETWEEN_ITEMS;
    NSRect rect = BDSKShrinkRect([self bounds], fullRightMargin, NSRectEdgeMaxX);
	NSRect iconRect;
    NSSize size;
	
	[self removeAllToolTips];
	
	for (BDSKStatusBarIcon *icon in icons) {
        size = [self cellSizeForIcon:[icon image]];
        NSDivideRect(rect, &iconRect, &rect, size.width, NSRectEdgeMaxX);
        rect = BDSKShrinkRect(rect, MARGIN_BETWEEN_ITEMS, NSRectEdgeMaxX);
        iconRect = BDSKCenterRectVertically(iconRect, size.height, NO);
		[self addToolTipRect:iconRect owner:self userData:(__bridge void *)[icon identifier]];
	}
}

- (void)resetCursorRects {
	// CMH: I am not sure if this is the right place, but toolTip rects need to be reset when the view resizes
    [super resetCursorRects];
	[self rebuildToolTips];
}

#pragma mark Progress indicator

- (BDSKProgressIndicatorStyle)progressIndicatorStyle {
	if (progressIndicator == nil)
		return BDSKProgressIndicatorStyleNone;
	else
        return [progressIndicator isIndeterminate] ? BDSKProgressIndicatorStyleIndeterminate : BDSKProgressIndicatorStyleDeterminate;
}

- (void)setProgressIndicatorStyle:(BDSKProgressIndicatorStyle)style {
	if (style == BDSKProgressIndicatorStyleNone) {
		if (progressIndicator == nil)
			return;
        [progressIndicator stopAnimation:nil];
		[progressIndicator removeFromSuperview];
		progressIndicator = nil;
        progressTrailingConstraint = nil;
        
        [trailingConstraint setConstant:[self fullRightMargin]];
	} else {
		if ((NSInteger)[progressIndicator style] == style)
			return;
		if(progressIndicator == nil) {
            progressIndicator = [[NSProgressIndicator alloc] init];
            [progressIndicator setStyle:NSProgressIndicatorSpinningStyle];
            [progressIndicator setControlSize:NSControlSizeSmall];
            [progressIndicator setDisplayedWhenStopped:NO];
            [progressIndicator setMaxValue:1.0];
            [progressIndicator setTranslatesAutoresizingMaskIntoConstraints:NO];
        } else {
            [progressIndicator removeFromSuperview];
		}
        [progressIndicator setIndeterminate:style == BDSKProgressIndicatorStyleIndeterminate];
		
        [self addSubview:progressIndicator];
        progressTrailingConstraint = [[self trailingAnchor] constraintEqualToAnchor:[progressIndicator trailingAnchor] constant:rightMargin + [progressIndicator alignmentRectInsets].right];
        NSLayoutConstraint *centerYConstraint = [[progressIndicator centerYAnchor] constraintEqualToAnchor:[self centerYAnchor]];
        [NSLayoutConstraint activateConstraints:@[progressTrailingConstraint, centerYConstraint]];
        
        [trailingConstraint setConstant:[self fullRightMargin]];

        [progressIndicator startAnimation:nil];
	}
	[[self superview] setNeedsDisplayInRect:[self frame]];
}

- (double)progressIndicatorValue {
    return progressIndicator ? [progressIndicator doubleValue] : 0.0;
}

- (void)setProgressIndicatorValue:(double)value {
    [progressIndicator setDoubleValue:value];
}

#pragma mark Accessibility

- (BOOL)isAccessibilityElement {
    return YES;
}

- (NSString *)accessibilityRole {
    return NSAccessibilityGroupRole;
}

- (NSString *)accessibilityRoleDescription {
    return NSAccessibilityRoleDescription(NSAccessibilityGroupRole, nil);
}

- (NSRect)accessibilityFrame {
    return [self convertRectToScreen:[self bounds]];
}

- (id)accessibilityParent {
    return NSAccessibilityUnignoredAncestor([self superview]);
}

- (NSArray *)accessibilityChildren {
    return NSAccessibilityUnignoredChildren([(NSArray *)[self subviews] arrayByAddingObjectsFromArray:icons]);
}

- (NSString *)accessibilityLabel {
    return NSLocalizedString(@"status bar", @"Accessibility description");
}

- (id)accessibilityHitTest:(NSPoint)point {
    for (BDSKStatusBarIcon *icon in icons) {
        if (NSPointInRect(point, [self screenRectForIcon:icon]))
            return icon;
    }
    return [super accessibilityHitTest:point];
}

- (NSRect)screenRectForIcon:(BDSKStatusBarIcon *)icon {
    CGFloat fullRightMargin = rightMargin;
    if (progressIndicator)
        fullRightMargin += NSWidth([progressIndicator frame]) + MARGIN_BETWEEN_ITEMS;
    NSRect rect = BDSKShrinkRect([self bounds], fullRightMargin, NSRectEdgeMaxX);
    NSRect iconRect;
    NSSize size;
    
    for (BDSKStatusBarIcon *anIcon in icons) {
        size = [self cellSizeForIcon:[anIcon image]];
        NSDivideRect(rect, &iconRect, &rect, size.width, NSRectEdgeMaxX);
        rect = BDSKShrinkRect(rect, MARGIN_BETWEEN_ITEMS, NSRectEdgeMaxX);
        if (anIcon == icon)
            return [self convertRectToScreen:BDSKCenterRectVertically(iconRect, size.height, NO)];
    }
    return [self convertRectToScreen:NSZeroRect];
}

- (NSString *)toolTipForIcon:(BDSKStatusBarIcon *)icon {
    if ([delegate respondsToSelector:@selector(statusBar:toolTipForIdentifier:)])
        return [delegate statusBar:self toolTipForIdentifier:[icon identifier]];
    return [icon toolTip];
}

@end

#pragma mark -

@implementation BDSKStatusBarIcon

@synthesize image, identifier, toolTip;

- (instancetype)initWithIdentifier:(NSString *)anIdentnfier image:(NSImage *)anImage toolTip:(NSString *)aToolTip parent:(id)aParent {
    self = [super init];
    if (self) {
        identifier = anIdentnfier;
        image = anImage;
        toolTip = aToolTip;
        parent = aParent;
    }
    return self;
}

#pragma mark Accessibility

- (BOOL)isAccessibilityElement {
    return YES;
}

- (NSString *)accessibilityRole {
    return NSAccessibilityImageRole;
}

- (NSString *)accessibilityRoleDescription {
    return NSAccessibilityRoleDescription(NSAccessibilityImageRole, nil);
}

- (NSRect)accessibilityFrame {
    return [parent screenRectForIcon:self];
}

- (id)accessibilityParent {
    return NSAccessibilityUnignoredAncestor(parent);
}

- (NSString *)accessibilityLabel {
    return [self toolTip];
}

- (NSString *)accessibilityHelp {
    return [parent toolTipForIcon:self];
}

@end
