//
//  BDSKEdgeView.m
//  Bibdesk
//
//  Created by Christiaan Hofman on 1/11/05.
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

#import "BDSKEdgeView.h"
#import "NSColor_BDSKExtensions.h"
#import "NSView_BDSKExtensions.h"
#import <Quartz/Quartz.h>

#define BORDER_SIZE 1.0

#pragma mark -

@interface BDSKReflectionView : NSView {
    NSScrollView *reflectedScrollView;
}
@property (nonatomic, strong) NSScrollView *reflectedScrollView;
@end

#pragma mark -

@implementation BDSKEdgeView

@synthesize contentView, edges, edgeColors, backgroundColors, backgroundView, tag, reflectViewEnabled;
@dynamic contentRect;

- (instancetype)initWithFrame:(NSRect)frame {
    wantsSubviews = YES;
    self = [super initWithFrame:frame];
    if (self) {
        contentView = [[NSView alloc] initWithFrame:[self contentRect]];
        [super addSubview:contentView];
        wantsSubviews = NO;
        NSColor *color;
        NSColor *topColor;
        edges = BDSKRectEdgesNone; // we start with no edge, so we can use this in IB without getting weird offsets
        if (@available(macOS 10.14, *)) {
            color = topColor = [NSColor separatorColor];
            backgroundColors = nil;
            backgroundView = [[BDSKReflectionView alloc] initWithFrame:[self contentRect]];
            wantsSubviews = YES;
            [self addSubview:backgroundView positioned:NSWindowBelow relativeTo:nil];
            wantsSubviews = NO;
        } else {
            color = [NSColor colorWithCalibratedWhite:0.75 alpha:1.0];
            topColor = [NSColor colorWithCalibratedWhite:0.55 alpha:1.0];
            backgroundColors = [[NSArray alloc] initWithObjects:[NSColor colorWithCalibratedWhite:0.65 alpha:1.0], [NSColor colorWithCalibratedWhite:0.8 alpha:1.0], nil];
            backgroundView = nil;
        }
	    edgeColors = [[NSMutableArray alloc] initWithObjects:color, color, color, topColor, nil];
        if (@available(macOS 10.14, *))
            reflectViewEnabled = YES;
        else
            reflectViewEnabled = NO;
    }
    return self;
}

- (instancetype)initWithCoder:(NSCoder *)decoder {
    wantsSubviews = YES;
    self = [super initWithCoder:decoder];
    if (self) {
        // this decodes only the reference, the actual view should already be decoded as a subview
        contentView = [decoder decodeObjectForKey:@"contentView"];
        wantsSubviews = NO;
        edgeColors = [[decoder decodeObjectForKey:@"edgeColors"] mutableCopy];
		edges = [decoder decodeIntegerForKey:@"edges"];
        backgroundColors = [decoder decodeObjectForKey:@"backgroundColors"];
        backgroundView = [decoder decodeObjectForKey:@"backgroundView"];
        if (@available(macOS 10.14, *))
            reflectViewEnabled = YES;
        else
            reflectViewEnabled = NO;
	}
	return self;
}

- (void)encodeWithCoder:(NSCoder *)coder {
    [super encodeWithCoder:coder];
    // this encodes only a reference, the actual contentView should already be encoded because it's a subview
    [coder encodeConditionalObject:contentView forKey:@"contentView"];
    [coder encodeObject:edgeColors forKey:@"edgeColors"];
    [coder encodeInteger:edges forKey:@"edges"];
    [coder encodeObject:backgroundColors forKey:@"backgroundColors"];
    [coder encodeConditionalObject:backgroundView forKey:@"backgroundView"];
}

- (void)drawRect:(NSRect)aRect {
	NSRect rect = [self bounds];
	NSRect edgeRect;
	NSInteger edge = 4;
	
	while (--edge >= 0) {
		if ((edges & (1 << edge)) == 0)
			continue;
		NSDivideRect(rect, &edgeRect, &rect, BORDER_SIZE, edge);
		[(NSColor *)[edgeColors objectAtIndex:edge] set];
		NSRectFill(edgeRect);
	}
    
    if ([self backgroundColors] && NSIsEmptyRect(rect) == NO) {
        NSGradient *gradient = [[NSGradient alloc] initWithColors:[self backgroundColors]];
        [gradient drawInRect:rect angle:90.0];
    }
}


// required in order for redisplay to work properly with the controls
//- (BOOL)isOpaque{  return [self backgroundColors] != nil; }

- (void)resizeSubviewsWithOldSize:(NSSize)oldSize {
    [super resizeSubviewsWithOldSize:oldSize];
    [contentView setFrame:[self contentRect]];
    [backgroundView setFrame:[self contentRect]];
}

- (void)addSubview:(NSView *)aView {
    if (wantsSubviews)
        [super addSubview:aView];
    else
        [contentView addSubview:aView];
}

- (void)addSubview:(NSView *)aView positioned:(NSWindowOrderingMode)place relativeTo:(NSView *)otherView {
    if (wantsSubviews)
        [super addSubview:aView positioned:place relativeTo:otherView];
    else
        [contentView addSubview:aView positioned:place relativeTo:otherView];
}

- (void)replaceSubview:(NSView *)aView with:(NSView *)newView {
    if (wantsSubviews)
        [super replaceSubview:aView with:newView];
    else
        [contentView replaceSubview:aView with:newView];

}

- (void)setContentView:(NSView *)aView {
    if (aView != contentView) {
        [aView setFrame:[self contentRect]];
        wantsSubviews = YES;
        [super replaceSubview:contentView with:aView];
        wantsSubviews = NO;
        contentView = aView;
        [self setNeedsDisplay:YES];
    }
}

- (void)setBackgroundView:(NSView *)aView {
    if (aView != backgroundView) {
        [backgroundView removeFromSuperview];
        if (aView) {
            [aView setFrame:[self contentRect]];
            wantsSubviews = YES;
            [super addSubview:aView positioned:NSWindowBelow relativeTo:nil];
            wantsSubviews = NO;
        }
        backgroundView = aView;
    }
}

- (void)setEdges:(BDSKRectEdges)mask {
	if (mask != edges) {
		edges = mask;
        [contentView setFrame:[self contentRect]];
        [backgroundView setFrame:[self contentRect]];
		[self setNeedsDisplay:YES];
	}
}

- (void)setEdgeColors:(NSArray *)colors {
	if (colors != edgeColors) {
		edgeColors = [colors mutableCopy];
		[self setNeedsDisplay:YES];
	}
}

- (void)setEdgeColor:(NSColor *)aColor {
	NSInteger count = 4;
	[edgeColors removeAllObjects];
	while (count--) 
		[edgeColors addObject:aColor];
	[self setNeedsDisplay:YES];
}

- (NSColor *)colorForEdge:(NSRectEdge)edge {
	return [edgeColors objectAtIndex:edge];
}

- (void)setColor:(NSColor *)aColor forEdge:(NSRectEdge)edge {
	if ([edgeColors objectAtIndex:edge] != aColor) {
		[edgeColors replaceObjectAtIndex:edge withObject:aColor];
		[self setNeedsDisplay:YES];
	}
}

- (NSRect)contentRect {
    NSRect rect = [self bounds];
    NSRect edgeRect;
    NSInteger edge = 4;
    
    while (--edge >= 0) {
        if (edges & (1 << edge))
            NSDivideRect(rect, &edgeRect, &rect, BORDER_SIZE, edge);
    }
    
    if (NSWidth(rect) < 0.0) {
        if ((edges & (BDSKRectEdgesMaxX | BDSKRectEdgesMinX)) == BDSKRectEdgesMinX)
            rect.origin.x = BORDER_SIZE;
        else
            rect.origin.x = 0.0;
        rect.size.width = 0.0;
    }
    if (NSHeight(rect) < 0.0) {
        if ((edges & (BDSKRectEdgesMaxY | BDSKRectEdgesMinY)) == BDSKRectEdgesMinY)
            rect.origin.y = BORDER_SIZE;
        else
            rect.origin.y = 0.0;
        rect.size.height = 0.0;
    }
    
    return rect;
}

- (void)reflectScrollView:(NSScrollView *)scrollView animate:(BOOL)animate {
    if ([self isReflectViewEnabled] == NO || [backgroundView respondsToSelector:@selector(setReflectedScrollView:)] == NO)
        return;
    if (scrollView == [(BDSKReflectionView *)backgroundView reflectedScrollView])
        return;
    if (animate)
        [[backgroundView layer] addAnimation:[CATransition animation] forKey:@"animation"];
    [(BDSKReflectionView *)backgroundView setReflectedScrollView:scrollView];
}

- (BOOL)isAccessibilityElement {
    return backgroundView != nil || backgroundColors != nil;
}

- (NSString *)accessibilityRole {
    return NSAccessibilityGroupRole;
}

- (NSString *)accessibilityRoleDescription {
    return NSAccessibilityRoleDescription(NSAccessibilityGroupRole, nil);
}

- (NSArray *)accessibilityChildren {
    return NSAccessibilityUnignoredChildren([contentView subviews]);
}

@end

#pragma mark -

@implementation BDSKReflectionView

@synthesize reflectedScrollView;

- (instancetype)initWithFrame:(NSRect)frameRect {
    self = [super initWithFrame:frameRect];
    if (self) {
        NSVisualEffectView *view = [[NSVisualEffectView alloc] initWithFrame:[self bounds]];
        [view setMaterial:10];
        [view setBlendingMode:NSVisualEffectBlendingModeWithinWindow];
        [view setAutoresizingMask:NSViewWidthSizable | NSViewHeightSizable];
        [self addSubview:view];
        [self setWantsLayer:YES];
    }
    return self;
}

- (void)drawRect:(NSRect)dirtyRect {
    if ([reflectedScrollView window] == nil || [reflectedScrollView window] != [self window])
        return;
    NSView *view = [[self reflectedScrollView] documentView];
    if (view == nil)
        return;
    NSRect rect = NSIntersectionRect([self convertRect:[self bounds] toView:view], [view bounds]);
    if (NSIsEmptyRect(rect))
        return;
    NSBitmapImageRep *imageRep = [view bitmapImageRepForCachingDisplayInRect:rect];
    [view cacheDisplayInRect:rect toBitmapImageRep:imageRep];
    rect = [self convertRect:rect fromView:view];
    [imageRep drawInRect:rect fromRect:NSZeroRect operation:NSCompositingOperationCopy fraction:1.0 respectFlipped:YES hints:@{NSImageHintInterpolation:[NSNumber numberWithInteger:NSImageInterpolationNone]}];
}

- (void)reflectedSscrollBoundsChanged:(NSNotification *)notification {
    [self setNeedsDisplay:YES];
    [[[self subviews] firstObject] setNeedsDisplay:YES];
}

- (void)setReflectedScrollView:(NSScrollView *)view {
    if (view != reflectedScrollView) {
        if (reflectedScrollView)
             [[NSNotificationCenter defaultCenter] removeObserver:self name:NSViewBoundsDidChangeNotification object:[reflectedScrollView contentView]];
        reflectedScrollView = view;
        if (reflectedScrollView)
            [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(reflectedSscrollBoundsChanged:) name:NSViewBoundsDidChangeNotification object:[reflectedScrollView contentView]];
        [self setNeedsDisplay:YES];
    }
}

@end
