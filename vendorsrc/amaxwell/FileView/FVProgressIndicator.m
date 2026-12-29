//
//  FVProgressIndicator.m
//  FileView
//
//  Created by Adam Maxwell on 2/15/08.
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

#import "FVProgressIndicator.h"
#import <QuartzCore/QuartzCore.h>
#import "FVUtilities.h"


@interface FVProgressIndicator ()
- (void)_startProgressTimer;
- (void)_invalidateProgressTimer;
@end

@implementation FVProgressIndicator

@synthesize currentProgress=_currentProgress;
@synthesize style=_style;
@synthesize indexInView=_indexInView;
@synthesize movedIndexInView=_movedIndexInView;

+ (id)defaultAnimationForKey:(NSString *)key {
    if ([key isEqualToString:@"currentProgress"])
        return [CABasicAnimation animation];
    return [super defaultAnimationForKey:key];
}

static NSInteger _numSteps = 8;
static CGFloat _progressTimeInterval = 0.1;

+ (void)initialize {
    FVINITIALIZE(FVProgressIndicator);
    
    if (floor(NSAppKitVersionNumber) <= NSAppKitVersionNumber10_15) {
        _numSteps = 12;
        _progressTimeInterval = 1.0/24.0;
    }
}

- (id)init {
    self = [super init];
    if (self) {
        _currentProgress = 0;
        _currentStep = 0;
        _style = FVProgressIndicatorDeterminate;
        _indexInView = 0;
        _movedIndexInView = NSNotFound;
    }
    return self;
}

- (void)dealloc {
    [self _invalidateProgressTimer];
}

- (NSView *)hitTest:(NSPoint)point { return nil; }

- (void)setStyle:(FVProgressIndicatorStyle)style {
    if (style != _style) {
        _style = style;
        [self setNeedsDisplay:YES];
        if (_style == FVProgressIndicatorIndeterminate)
            [self _startProgressTimer];
        else
            [self _invalidateProgressTimer];
    }
}

- (void)setCurrentProgress:(CGFloat)currentProgress {
    _currentProgress = currentProgress;
    [self setNeedsDisplay:YES];
}

- (void)_progressTimerFired:(CFRunLoopTimerRef)timer {
    if (_style == FVProgressIndicatorIndeterminate) {
        _currentStep = (_currentStep + 1) % _numSteps;
        [self setNeedsDisplay:YES];
    }
}

- (void)_startProgressTimer {
    if (_progressTimer == NULL && [self window]) {
        // runloop will retain this timer, but we'll retain it too and release in -dealloc
        _progressTimer = FVCreateWeakTimerWithTimeInterval(_progressTimeInterval, _progressTimeInterval * floor(CFAbsoluteTimeGetCurrent() / _progressTimeInterval + 1.0), self, @selector(_progressTimerFired:));
        CFRunLoopAddTimer(CFRunLoopGetCurrent(), _progressTimer, kCFRunLoopDefaultMode);
    }
}

- (void)_invalidateProgressTimer {
    if (_progressTimer) {
        CFRunLoopTimerInvalidate(_progressTimer);
        CFRelease(_progressTimer);
        _progressTimer = NULL;
    }
}

- (void)drawRect:(NSRect)dirtyRect {
    CGContextRef context = [[NSGraphicsContext currentContext] graphicsPort];
    CGContextSaveGState(context);
    CGRect progressRect = NSRectToCGRect([self bounds]);
    CGPoint ctr = CGPointMake(CGRectGetMidX(progressRect), CGRectGetMidY(progressRect));
    CGFloat h = CGRectGetHeight(progressRect) / 64.0;
    
    if (_style == FVProgressIndicatorIndeterminate) {
        // indeterminate download length
        CGFloat angle = M_PI * 2.0 / _numSteps;
        CGContextTranslateCTM(context, ctr.x, ctr.y);
        CGContextRotateCTM(context, _currentStep * angle);
        CGContextTranslateCTM(context, -ctr.x, -ctr.y);
        NSInteger i;
        for (i = 0; i < _numSteps; i++) {
            CGColorRef strokeColor = CGColorCreateGenericGray(0.0, (1.0 - (CGFloat)i / _numSteps) * (_numSteps - 4.0) / 8.0);
            CGContextSetStrokeColorWithColor(context, strokeColor);
            CGColorRelease(strokeColor);
            CGContextSetLineWidth(context, (12.0 - _numSteps / 2.0) * h);
            CGContextSetLineCap(context, kCGLineCapRound);
            CGContextBeginPath(context);
            CGContextMoveToPoint(context, ctr.x, ctr.y - (14.0 + _numSteps / 4.0) * h);
            CGContextAddLineToPoint(context, ctr.x, ctr.y - (26.0 + _numSteps / 4.0) * h);
            CGContextStrokePath(context);
            CGContextTranslateCTM(context, ctr.x, ctr.y);
            CGContextRotateCTM(context, -angle);
            CGContextTranslateCTM(context, -ctr.x, -ctr.y);
        }
    } else {
        // determinate download length
        CGFloat angle = 2.0 * M_PI * fmax(fmin(_currentProgress, 1.0), 0.0) - M_PI_2;
        CGContextTranslateCTM(context, ctr.x, ctr.y);
        CGContextTranslateCTM(context, -ctr.x, -ctr.y);
        if (floor(NSAppKitVersionNumber) <= NSAppKitVersionNumber10_15) {
            CGColorRef fillColor = CGColorCreateGenericGray(0, 0.5);
            CGColorRef strokeColor = CGColorCreateGenericGray(0, 0.33333);
            CGContextSetFillColorWithColor(context, fillColor);
            CGContextSetStrokeColorWithColor(context, strokeColor);
            CGColorRelease(fillColor);
            CGColorRelease(strokeColor);
            CGContextBeginPath(context);
            CGContextAddEllipseInRect(context, CGRectInset(progressRect, 0.5, 0.5));
            CGContextStrokePath(context);
            CGContextMoveToPoint(context, ctr.x, ctr.y);
            CGContextAddArc(context, ctr.x, ctr.y, 32.0 * h, -M_PI_2, angle, false);
            CGContextClosePath(context);
            CGContextFillPath(context);
        } else {
            CGColorRef bgStrokeColor = CGColorCreateGenericGray(0, 0.05);
            CGColorRef strokeColor = CGColorCreateGenericGray(0, 0.4);
            CGContextSetLineWidth(context, 10.0 * h);
            CGContextSetStrokeColorWithColor(context, bgStrokeColor);
            CGColorRelease(bgStrokeColor);
            CGContextBeginPath(context);
            CGContextAddEllipseInRect(context, CGRectInset(progressRect, 5.0 * h, 5.0 * h));
            CGContextStrokePath(context);
            CGContextSetStrokeColorWithColor(context, strokeColor);
            CGColorRelease(strokeColor);
            CGContextSetLineCap(context, kCGLineCapRound);
            CGContextBeginPath(context);
            CGContextAddArc(context, ctr.x, ctr.y, 27.0 * h, -M_PI_2, angle, false);
            CGContextStrokePath(context);
        }
    }
    CGContextRestoreGState(context);
}

- (void)viewWillMoveToWindow:(NSWindow *)newWindow {
    [super viewWillMoveToWindow:newWindow];
    if (newWindow == nil)
        [self _invalidateProgressTimer];
}

- (void)viewDidMoveToWindow {
    [super viewDidMoveToWindow];
    if (_style == FVProgressIndicatorIndeterminate)
        [self _startProgressTimer];
}

@end
