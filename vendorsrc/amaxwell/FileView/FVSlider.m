//
//  FVSlider.m
//  FileView
//
//  Created by Adam Maxwell on 2/17/08.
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

#import "FVSlider.h"
#import "FVUtilities.h"
#import <QuartzCore/QuartzCore.h>

@interface FVSliderCell : NSSliderCell
@end

@implementation FVSliderCell

- (NSRect)barRectFlipped:(BOOL)flipped {
    // account for white outline, this is used only on 10.9+
    NSRect barRect = [super barRectFlipped:flipped];
    if (NSHeight(barRect) <= 6.0)
        barRect = NSIntersectionRect(NSInsetRect(barRect, -1.0, -1.0), [[self controlView] bounds]);
    return barRect;
}

- (void)drawBarInside:(NSRect)aRect flipped:(BOOL)flipped
{
    
    [NSGraphicsContext saveGraphicsState];
    
    if (NSHeight(aRect) > 8.0) {
        
        CGFloat radius = NSHeight(aRect) / 2.0;
        NSBezierPath *outerPath = [NSBezierPath bezierPathWithRoundedRect:aRect xRadius:radius yRadius:radius];
        [outerPath setLineWidth:1.5];
        
        CGFloat angle = flipped ? 90.0 : -90.0;
        
        [outerPath addClip];
        
        // border highlight
        [[NSColor colorWithCalibratedWhite:0.4 alpha:0.8] setStroke];
        [outerPath stroke];
        
        // draw a dark background
        NSGradient *gradient = [[NSGradient alloc] initWithStartingColor:[NSColor colorWithCalibratedWhite:0.4 alpha:0.6] endingColor:[NSColor colorWithCalibratedWhite:0.0 alpha:0.6]];
        [gradient drawInBezierPath:outerPath angle:angle];
        
        // draw the track
        NSRect track = NSInsetRect(aRect, 4.0, 4.0);
        radius = NSHeight(track) / 2;
        NSBezierPath *innerPath = [NSBezierPath bezierPathWithRoundedRect:track xRadius:radius yRadius:radius];
        [innerPath addClip];
        gradient = [[NSGradient alloc] initWithStartingColor:[NSColor colorWithCalibratedWhite:0.0 alpha:0.3] endingColor:[NSColor colorWithCalibratedWhite:0.3 alpha:0.3]];
        [gradient drawInBezierPath:innerPath angle:angle];
        
        // draw a dark outline for the track
        [[NSColor colorWithCalibratedWhite:0.0 alpha:0.2] setStroke];
        [innerPath setLineWidth:1.5];
        [innerPath stroke];
        [innerPath setLineWidth:1.0];
        
    } else {
        
        CGFloat radius = NSHeight(aRect) / 2.0;
        CGFloat radius1 = radius - 0.5;
        CGFloat radius2 = radius - 1.0;
        CGFloat knobX = NSMidX([self knobRectFlipped:flipped]);
        
        NSBezierPath *outerPath = [NSBezierPath bezierPathWithRoundedRect:NSInsetRect(aRect, 0.5, 0.5) xRadius:radius1 yRadius:radius1];
        
        NSBezierPath *innerPath = [NSBezierPath bezierPathWithRoundedRect:NSInsetRect(aRect, 1.0, 1.0) xRadius:radius2 yRadius:radius2];
        
        NSBezierPath *leftOuterPath = [NSBezierPath bezierPath];
        [leftOuterPath moveToPoint:NSMakePoint(knobX, NSMaxY(aRect) - 0.5)];
        [leftOuterPath appendBezierPathWithArcWithCenter:NSMakePoint(NSMinX(aRect) + radius, NSMinY(aRect) + radius) radius:radius1 startAngle:90.0 endAngle:270.0];
        [leftOuterPath lineToPoint:NSMakePoint(knobX, NSMinY(aRect) + 0.5)];
        
        NSBezierPath *leftInnerPath = [NSBezierPath bezierPath];
        [leftInnerPath moveToPoint:NSMakePoint(knobX, NSMaxY(aRect) - 1.0)];
        [leftInnerPath appendBezierPathWithArcWithCenter:NSMakePoint(NSMinX(aRect) + radius, NSMinY(aRect) + radius) radius:radius2 startAngle:90.0 endAngle:270.0];
        [leftInnerPath lineToPoint:NSMakePoint(knobX, NSMinY(aRect) + 1.0)];
        [leftInnerPath closePath];
        
        [[NSColor colorWithCalibratedWhite:1.0 alpha:0.25] setStroke];
        [outerPath stroke];
        [leftOuterPath stroke];
        
        [[NSColor colorWithCalibratedWhite:0.0 alpha:0.25] setFill];
        [innerPath fill];
        [leftInnerPath fill];
    }
    
    // if we don't save/restore, the knob gets clipped
    [NSGraphicsContext restoreGraphicsState];
}

- (id)init
{
    self = [super init];
#if defined(MAC_OS_X_VERSION_10_12) && MAC_OS_X_VERSION_MAX_ALLOWED >= MAC_OS_X_VERSION_10_12
    [self setControlSize:NSControlSizeMini];
#else
    [self setControlSize:NSMiniControlSize];
#endif
    return self;
}

@end

@implementation FVSlider

+ (Class)cellClass { return [FVSliderCell self]; }

@end

@implementation FVSliderWindow

@synthesize slider=_slider;

- (id)init
{
#if defined(MAC_OS_X_VERSION_10_12) && MAC_OS_X_VERSION_MAX_ALLOWED >= MAC_OS_X_VERSION_10_12
    self = [super initWithContentRect:NSMakeRect(0,0,50,10) styleMask:NSWindowStyleMaskBorderless backing:NSBackingStoreBuffered defer:YES];
#else
    self = [super initWithContentRect:NSMakeRect(0,0,50,10) styleMask:NSBorderlessWindowMask backing:NSBackingStoreBuffered defer:YES];
#endif
    if (self) {
        [self setReleasedWhenClosed:NO];
        [self setBackgroundColor:[NSColor clearColor]];
        [self setOpaque:NO];
        [self setHasShadow:floor(NSAppKitVersionNumber) <= NSAppKitVersionNumber10_9];
        _slider = [[FVSlider alloc] initWithFrame:NSMakeRect(0,0,50,10)];
        [_slider setAutoresizingMask:NSViewWidthSizable|NSViewHeightSizable];
        [[self contentView] addSubview:_slider];
        NSTrackingArea *area = [[NSTrackingArea alloc] initWithRect:[_slider bounds] options:NSTrackingMouseEnteredAndExited | NSTrackingInVisibleRect | NSTrackingActiveAlways owner:self userInfo:nil];
        [_slider addTrackingArea:area];

    }
    return self;
}

- (void)mouseExited:(NSEvent *)event
{
    [super mouseExited:event];
    [[self parentWindow] removeChildWindow:self];
    [self fadeOut:self];
}

- (void)fadeIn:(id)sender {
    if ([self isVisible] == NO && [self respondsToSelector:@selector(animator)]) {
        [self setAlphaValue:0.0];
        [self orderFront:sender];
        [[self animator] setAlphaValue:1.0];
    } else {
        [self orderFront:sender];
    }
}

- (void)fadeOut:(id)sender {
    if ([self isVisible] && [self respondsToSelector:@selector(animator)]) {
        [[self animator] setAlphaValue:0.0];
        [self performSelector:@selector(orderOut:) withObject:nil afterDelay:[[NSAnimationContext currentContext] duration]];
    } else {
        [self orderOut:sender];
    }
}

- (void)orderOut:(id)sender {
    id view = NSAccessibilityUnignoredAncestor([_slider target]);
    [[self parentWindow] removeChildWindow:self];
    [super orderOut:self];
#if defined(MAC_OS_X_VERSION_10_9) && MAC_OS_X_VERSION_MAX_ALLOWED >= MAC_OS_X_VERSION_10_9
    if (floor(NSAppKitVersionNumber) > NSAppKitVersionNumber10_8 && view)
        NSAccessibilityPostNotificationWithUserInfo(view, NSAccessibilityLayoutChangedNotification, nil);
#endif
}

@end
