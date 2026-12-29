//
//  BDSKZoomableTextView.m
//  Bibdesk
//
//  Created by Christiaan Hofman on 11/1/06.
/*
 This software is Copyright (c) 2006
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

#import "BDSKZoomableTextView.h"
#import "NSView_BDSKExtensions.h"
#import "NSPrintOperation_BDSKExtensions.h"
#import "NSObject_BDSKExtensions.h"


@interface BDSKZoomableTextView ()

- (void)makeScalePopUpButton;
- (void)scalePopUpAction:(id)sender;
- (void)setScaleFactor:(CGFloat)factor adjustPopup:(BOOL)flag;

@end

@implementation BDSKZoomableTextView

@synthesize scaleFactor;
@dynamic canZoomIn, canZoomOut, canZoomToActualSize;

static NSString *BDSKDefaultScaleMenuLabels[] = {@"10%", @"20%", @"25%", @"35%", @"50%", @"60%", @"70%", @"85%", @"100%", @"120%", @"140%", @"170%", @"200%", @"300%", @"400%", @"600%", @"800%"};
static CGFloat BDSKDefaultScaleMenuFactors[] = {0.1, 0.2, 0.25, 0.35, 0.5, 0.6, 0.7, 0.85, 1.0, 1.2, 1.4, 1.7, 2.0, 3.0, 4.0, 6.0, 8.0};

#define BDSKMinDefaultScaleMenuFactor (BDSKDefaultScaleMenuFactors[1])
#define BDSKDefaultScaleMenuFactorsCount (sizeof(BDSKDefaultScaleMenuFactors) / sizeof(CGFloat))

#pragma mark Instance methods

- (instancetype)initWithFrame:(NSRect)frameRect textContainer:(NSTextContainer *)aTextContainer {
    self = [super initWithFrame:frameRect textContainer:aTextContainer];
    if (self) {
		scaleFactor = 1.0;
        pinchZoomFactor = 1.0;
    }
    return self;
}

- (instancetype)initWithCoder:(NSCoder *)coder {
    self = [super initWithCoder:coder];
    if (self) {
		scaleFactor = 1.0;
        pinchZoomFactor = 1.0;
        [self setTextColor:[NSColor textColor]];
    }
    return self;
}

- (IBAction)printSelection:(id)sender {
    NSPrintInfo *printInfo = [[[[self window] windowController] document] printInfo];
    if (printInfo == nil)
        printInfo = [NSPrintInfo sharedPrintInfo];
    NSPrintOperation *printOp = [NSPrintOperation printOperationWithAttributedString:[self textStorage] printInfo:printInfo settings:nil];
    [printOp runOperationModalForWindow:[self window] delegate:nil didRunSelector:NULL contextInfo:NULL];
}

- (void)awakeFromNib {
    [self makeScalePopUpButton];
}

#pragma mark Instance methods - scaling related

- (void)makeScalePopUpButton {
    if (scalePopUpButton == nil) {
        NSScrollView *scrollView = [self enclosingScrollView];
        
        // create it
        scalePopUpButton = [[NSPopUpButton alloc] initWithFrame:NSMakeRect(0.0, 0.0, 1.0, 1.0) pullsDown:NO];
        [scalePopUpButton setControlSize:NSControlSizeSmall];
		[scalePopUpButton setBordered:NO];
		[scalePopUpButton setEnabled:YES];
		[scalePopUpButton setRefusesFirstResponder:YES];
		[[scalePopUpButton cell] setUsesItemFromMenu:YES];
        
        // set a suitable font, the control size is 0, 1 or 2
        [scalePopUpButton setFont:[NSFont labelFontOfSize:[NSFont labelFontSize]]];
		
        NSUInteger cnt, numberOfDefaultItems = BDSKDefaultScaleMenuFactorsCount;
        id curItem;
        NSString *label;
        
        // fill it
        for (cnt = 0; cnt < numberOfDefaultItems; cnt++) {
            label = [[NSBundle mainBundle] localizedStringForKey:BDSKDefaultScaleMenuLabels[cnt] value:@"" table:@"ZoomValues"];
            [scalePopUpButton addItemWithTitle:label];
            curItem = [scalePopUpButton itemAtIndex:cnt];
            [curItem setRepresentedObject:(BDSKDefaultScaleMenuFactors[cnt] > 0.0 ? [NSNumber numberWithDouble:BDSKDefaultScaleMenuFactors[cnt]] : nil)];
        }
        
        // select the appropriate item, adjusting the scaleFactor if necessary
		[self setScaleFactor:scaleFactor adjustPopup:YES];
        
        // hook it up
        [scalePopUpButton setTarget:self];
        [scalePopUpButton setAction:@selector(scalePopUpAction:)];
        
		// don't let it become first responder
		[scalePopUpButton setRefusesFirstResponder:YES];
        

        NSBox *containerView = [[NSBox alloc] initWithFrame:[scrollView frame]];
        [containerView setBoxType:NSBoxCustom];
        [containerView setBorderType:NSNoBorder];
        [containerView setTitlePosition:NSNoTitle];
        [containerView setBorderWidth:0.0];
        [containerView setContentViewMargins:NSZeroSize];
        [containerView setFillColor:[self backgroundColor]];
        [containerView setAutoresizingMask:NSViewWidthSizable | NSViewHeightSizable];
        [[scrollView superview] addSubview:containerView];
        
        [scrollView setTranslatesAutoresizingMaskIntoConstraints:NO];
        [containerView addSubview:scrollView];
        
        NSBox *backgroundView = [[NSBox alloc] initWithFrame:[scalePopUpButton frame]];
        [backgroundView setBoxType:NSBoxCustom];
        [backgroundView setBorderType:NSNoBorder];
        [backgroundView setTitlePosition:NSNoTitle];
        [backgroundView setBorderWidth:0.0];
        [backgroundView setContentViewMargins:NSZeroSize];
        [backgroundView setFillColor:[self backgroundColor]];
        [backgroundView setTranslatesAutoresizingMaskIntoConstraints:NO];
        [containerView addSubview:backgroundView];
        
        [scalePopUpButton setTranslatesAutoresizingMaskIntoConstraints:NO];
        [backgroundView addSubview:scalePopUpButton];
        
        NSView *contentView = [backgroundView contentView];
        NSArray *constraints = @[
            [[scalePopUpButton leadingAnchor] constraintEqualToAnchor:[contentView leadingAnchor] constant:2.0],
            [[contentView trailingAnchor] constraintEqualToAnchor:[scalePopUpButton trailingAnchor] constant:1.0],
            [[contentView bottomAnchor] constraintEqualToAnchor:[scalePopUpButton bottomAnchor] constant:1.0],
            [[scalePopUpButton topAnchor] constraintEqualToAnchor:[contentView topAnchor] constant:1.0]];
        [NSLayoutConstraint activateConstraints:constraints];
        
        contentView = [containerView contentView];
        constraints = @[
            [[backgroundView leadingAnchor] constraintEqualToAnchor:[contentView leadingAnchor]],
            [[scrollView leadingAnchor] constraintEqualToAnchor:[contentView leadingAnchor]],
            [[contentView trailingAnchor] constraintEqualToAnchor:[scrollView trailingAnchor]],
            [[contentView bottomAnchor] constraintEqualToAnchor:[backgroundView bottomAnchor]],
            [[scrollView topAnchor] constraintEqualToAnchor:[contentView topAnchor]],
            [[contentView bottomAnchor] constraintEqualToAnchor:[scrollView bottomAnchor]]];
        [NSLayoutConstraint activateConstraints:constraints];
        
        [scrollView setAutomaticallyAdjustsContentInsets:NO];
        [scrollView setContentInsets:NSEdgeInsetsMake(0.0, 0.0, [scalePopUpButton intrinsicContentSize].height + 2.0, 0.0)];
        
        if (@available(macOS 10.15, *)) {
            [scrollView setDrawsBackground:NO];
            [self setDrawsBackground:NO];
        }
    }
}

- (void)setBackgroundColor:(NSColor *)backgroundColor {
    [super setBackgroundColor:backgroundColor];
    NSView *containerView = [[[self enclosingScrollView] superview] superview];
    if ([containerView respondsToSelector:@selector(setFillColor:)])
        [(NSBox *)containerView setFillColor:backgroundColor];
    containerView = [[scalePopUpButton superview] superview];
    if ([containerView respondsToSelector:@selector(setFillColor:)])
        [(NSBox *)containerView setFillColor:backgroundColor];
}

- (void)scalePopUpAction:(id)sender {
    NSNumber *selectedFactorObject = [[sender selectedCell] representedObject];
    
    if (selectedFactorObject == nil) {
        NSLog(@"Scale popup action: setting arbitrary zoom factors is not yet supported.");
        return;
    } else {
        [self setScaleFactor:[selectedFactorObject doubleValue] adjustPopup:NO];
    }
}

- (NSUInteger)lowerIndexForScaleFactor:(CGFloat)scale {
    NSUInteger i, count = BDSKDefaultScaleMenuFactorsCount;
    for (i = count - 1; i > 0; i--) {
        if (scale * 1.01 > BDSKDefaultScaleMenuFactors[i])
            return i;
    }
    return 1;
}

- (NSUInteger)upperIndexForScaleFactor:(CGFloat)scale {
    NSUInteger i, count = BDSKDefaultScaleMenuFactorsCount;
    for (i = 1; i < count; i++) {
        if (scale * 0.99 < BDSKDefaultScaleMenuFactors[i])
            return i;
    }
    return count - 1;
}

- (NSUInteger)indexForScaleFactor:(CGFloat)scale {
    NSUInteger lower = [self lowerIndexForScaleFactor:scaleFactor], upper = [self upperIndexForScaleFactor:scale];
    if (upper > lower && scale < 0.5 * (BDSKDefaultScaleMenuFactors[lower] + BDSKDefaultScaleMenuFactors[upper]))
        return lower;
    return upper;
}

- (void)setScaleFactor:(CGFloat)newScaleFactor {
	[self setScaleFactor:newScaleFactor adjustPopup:YES];
}

- (void)setScaleFactor:(CGFloat)newScaleFactor adjustPopup:(BOOL)flag {
	if (flag) {
            NSUInteger i = [self indexForScaleFactor:newScaleFactor];
            [scalePopUpButton selectItemAtIndex:i];
            newScaleFactor = BDSKDefaultScaleMenuFactors[i];
    }
	
	if (fabs(scaleFactor - newScaleFactor) > 0.01) {
        NSPoint scrollPoint = [self scrollPositionAsPercentage];
		
		scaleFactor = newScaleFactor;
		
        [self scaleUnitSquareToSize:[self convertSize:NSMakeSize(scaleFactor, scaleFactor) fromView:nil]];
        [self sizeToFit];
        [[NSNotificationCenter defaultCenter] postNotificationName:NSViewFrameDidChangeNotification object:self];
        [self setScrollPositionAsPercentage:scrollPoint]; // maintain approximate scroll position
        [[self superview] setNeedsDisplay:YES];
    }
}

- (IBAction)zoomToActualSize:(id)sender{
    [self setScaleFactor:1.0];
}

- (IBAction)zoomIn:(id)sender{
    NSUInteger numberOfDefaultItems = BDSKDefaultScaleMenuFactorsCount;
    NSUInteger i = [self lowerIndexForScaleFactor:[self scaleFactor]];
    if (i < numberOfDefaultItems - 1) i++;
    [self setScaleFactor:BDSKDefaultScaleMenuFactors[i]];
}

- (IBAction)zoomOut:(id)sender{
    NSUInteger i = [self upperIndexForScaleFactor:[self scaleFactor]];
    if (i > 1) i--;
    [self setScaleFactor:BDSKDefaultScaleMenuFactors[i]];
}

- (BOOL)canZoomToActualSize{
    return fabs(scaleFactor - 1.0) > 0.01;
}

- (BOOL)canZoomIn{
    NSUInteger numberOfDefaultItems = BDSKDefaultScaleMenuFactorsCount;
    NSUInteger i = [self lowerIndexForScaleFactor:[self scaleFactor]];
    return i < numberOfDefaultItems - 1;
}

- (BOOL)canZoomOut{
    NSUInteger i = [self upperIndexForScaleFactor:[self scaleFactor]];
    return i > 1;
}

- (void)changeFont:(id)sender {
    switch ([sender currentFontAction]) {
        case NSSizeUpFontAction:
            if ([self canZoomIn])
                [self zoomIn:sender];
            else
                NSBeep();
            break;
        case NSSizeDownFontAction:
            if ([self canZoomOut])
                [self zoomOut:sender];
            else
                NSBeep();
            break;
        default:
            [super changeFont:sender];
            break;
    }
}

- (BOOL)validateMenuItem:(NSMenuItem *)menuItem{
    if([menuItem action] == @selector(zoomIn:))
        return [self canZoomIn];
    else if([menuItem action] == @selector(zoomOut:))
        return [self canZoomOut];
    else if([menuItem action] == @selector(zoomToActualSize:))
        return [self canZoomToActualSize];
    else if ([NSScrollView instancesRespondToSelector:_cmd])
        return [super validateMenuItem:menuItem];
    return YES;
}

- (NSMenu *)menuForEvent:(NSEvent *)event{
    NSMenu *menu = [super menuForEvent:event];
    
    [menu insertItem:[NSMenuItem separatorItem] atIndex:0];
    [menu insertItemWithTitle:NSLocalizedString(@"Zoom Out", @"Menu item title") action:@selector(zoomOut:) keyEquivalent:@"" atIndex:0];
    [menu insertItemWithTitle:NSLocalizedString(@"Zoom In", @"Menu item title") action:@selector(zoomIn:) keyEquivalent:@"" atIndex:0];
    [menu insertItemWithTitle:NSLocalizedString(@"Actual Size", @"Menu item title") action:@selector(zoomToActualSize:) keyEquivalent:@"" atIndex:0];
    
    return menu;
}

- (void)beginGestureWithEvent:(NSEvent *)theEvent {
    if ([[BDSKZoomableTextView superclass] instancesRespondToSelector:_cmd])
        [super beginGestureWithEvent:theEvent];
    pinchZoomFactor = 1.0;
}

- (void)endGestureWithEvent:(NSEvent *)theEvent {
    if (pinchZoomFactor > 1.1 || pinchZoomFactor < 0.9)
        [self setScaleFactor:fmax(pinchZoomFactor * [self scaleFactor], BDSKMinDefaultScaleMenuFactor)];
    pinchZoomFactor = 1.0;
    if ([[BDSKZoomableTextView superclass] instancesRespondToSelector:_cmd])
        [super endGestureWithEvent:theEvent];
}

- (void)magnifyWithEvent:(NSEvent *)theEvent {
    pinchZoomFactor *= 1.0 + fmax(-0.5, fmin(1.0 , [theEvent magnification]));
    CGFloat scale = pinchZoomFactor * [self scaleFactor];
    NSUInteger i = [self indexForScaleFactor:fmax(scale, BDSKMinDefaultScaleMenuFactor)];
    if (i != [self indexForScaleFactor:[self scaleFactor]]) {
        [self setScaleFactor:BDSKDefaultScaleMenuFactors[i]];
        pinchZoomFactor = scale / [self scaleFactor];
    }
}

@end
