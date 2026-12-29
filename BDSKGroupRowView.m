//
//  BDSKGroupRowView.m
//  BibDesk
//
//  Created by Christiaan Hofman on 22/07/2021.
/*
 This software is Copyright (c) 2021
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

#import "BDSKGroupRowView.h"
#import "NSColor_BDSKExtensions.h"
#import "NSBezierPath_BDSKExtensions.h"

@implementation BDSKGroupRowView

@synthesize highlighted;

- (void)updateHighlightMask {
    NSRect rect = [self bounds];
    if (NSIsEmptyRect(rect) == NO) {
        NSImage *mask = [[NSImage alloc] initWithSize:rect.size];
        if (NSWidth(rect) > 22.0) {
            NSRect drawRect = NSInsetRect(rect, 11.0, 1.0);
            [mask lockFocus];
            [NSBezierPath drawHighlightInRect:drawRect radius:4.0 lineWidth:1.0 color:[NSColor blackColor]];
            [mask unlockFocus];
        }
        [highlightView setMaskImage:mask];
    }
}

- (void)updateHighlightView {
    if ([self isSelected] == NO && [self isHighlighted]) {
        if (highlightView == nil) {
            highlightView = [[NSVisualEffectView alloc] initWithFrame:[self bounds]];
            [highlightView setMaterial:NSVisualEffectMaterialSelection];
            [highlightView setAutoresizingMask:NSViewWidthSizable | NSViewHeightSizable];
            [self addSubview:highlightView positioned:NSWindowBelow relativeTo:nil];
        }
        [self updateHighlightMask];
    } else if (highlightView) {
        [highlightView removeFromSuperview];
        highlightView = nil;
    }
}

- (void)resizeSubviewsWithOldSize:(NSSize)oldSize {
    [super resizeSubviewsWithOldSize:oldSize];
    if (highlightView)
        [self updateHighlightMask];
}

- (void)setHighlighted:(BOOL)flag {
    if (flag != highlighted) {
        highlighted = flag;
        if (@available(macOS 11.0, *))
            [self updateHighlightView];
        else
            [self setNeedsDisplay:YES];
    }
}

- (void)setSelected:(BOOL)selected {
    if (selected != [self isSelected]) {
        [super setSelected:selected];
        if (@available(macOS 11.0, *))
            [self updateHighlightView];
    }
}

- (void)drawBackgroundInRect:(NSRect)dirtyRect {
    [super drawBackgroundInRect:dirtyRect];
    
    if (@available(macOS 11.0, *)) {} else {
        if ([self isHighlighted] && [self isSelected] == NO) {
            NSRect drawRect = NSInsetRect([self bounds], 1.0, 1.0);
            BOOL isMain = [[self window] isMainWindow] || [[self window] isKeyWindow];
            NSColor *highlightColor = [[NSColor textColor] colorWithAlphaComponent:isMain ? 0.25 : 0.2];
            [NSBezierPath drawHighlightInRect:drawRect radius:4.0 lineWidth:1.0 color:highlightColor];
        }
    }
}

- (void)handleKeyOrMainStateChangedNotification:(NSNotification *)note {
    if ([self isHighlighted] && [self isSelected] == NO)
        [self setNeedsDisplay:YES];
}

- (void)viewWillMoveToWindow:(NSWindow *)newWindow {
    [super viewWillMoveToWindow:newWindow];
    if (@available(macOS 11.0, *))
        return;
    NSWindow *oldWindow = [self window];
    if (oldWindow) {
        NSNotificationCenter *nc = [NSNotificationCenter defaultCenter];
        [nc removeObserver:self name:NSWindowDidBecomeMainNotification object:oldWindow];
        [nc removeObserver:self name:NSWindowDidResignMainNotification object:oldWindow];
        [nc removeObserver:self name:NSWindowDidBecomeKeyNotification object:oldWindow];
        [nc removeObserver:self name:NSWindowDidResignKeyNotification object:oldWindow];
    }
    if (newWindow) {
        NSNotificationCenter *nc = [NSNotificationCenter defaultCenter];
        [nc addObserver:self selector:@selector(handleKeyOrMainStateChangedNotification:) name:NSWindowDidBecomeMainNotification object:newWindow];
        [nc addObserver:self selector:@selector(handleKeyOrMainStateChangedNotification:) name:NSWindowDidResignMainNotification object:newWindow];
        [nc addObserver:self selector:@selector(handleKeyOrMainStateChangedNotification:) name:NSWindowDidBecomeKeyNotification object:newWindow];
        [nc addObserver:self selector:@selector(handleKeyOrMainStateChangedNotification:) name:NSWindowDidResignKeyNotification object:newWindow];
    }
}

@end

