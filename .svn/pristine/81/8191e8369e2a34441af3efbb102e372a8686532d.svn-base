//
//  BDSKZoomablePDFView.m
//  Bibdesk
//
//  Created by Adam Maxwell on 07/23/05.
/*
 This software is Copyright (c) 2005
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

#import "BDSKZoomablePDFView.h"
#import "NSString_BDSKExtensions.h"
#import "NSURL_BDSKExtensions.h"
#import "NSView_BDSKExtensions.h"
#import "NSColor_BDSKExtensions.h"
#import "NSGeometry_BDSKExtensions.h"
#import "NSObject_BDSKExtensions.h"


@interface BDSKBackgroundView : NSView
@end


@interface BDSKZoomablePDFView ()

- (void)makeScalePopUpButton;
- (void)scalePopUpAction:(id)sender;
- (void)setScaleFactor:(CGFloat)factor adjustPopup:(BOOL)flag;
- (void)updateScrollerInsets;

@end

@implementation BDSKZoomablePDFView

@dynamic scrollView;

static NSString *BDSKDefaultScaleMenuLabels[] = {@"Auto", @"10%", @"20%", @"25%", @"35%", @"50%", @"60%", @"70%", @"85%", @"100%", @"120%", @"140%", @"170%", @"200%", @"300%", @"400%", @"600%", @"800%"};
static CGFloat BDSKDefaultScaleMenuFactors[] = {0.0, 0.1, 0.2, 0.25, 0.35, 0.5, 0.6, 0.7, 0.85, 1.0, 1.2, 1.4, 1.7, 2.0, 3.0, 4.0, 6.0, 8.0};

#define BDSKMinDefaultScaleMenuFactor (BDSKDefaultScaleMenuFactors[1])
#define BDSKDefaultScaleMenuFactorsCount (sizeof(BDSKDefaultScaleMenuFactors) / sizeof(CGFloat))

#pragma mark Instance methods

- (void)awakeFromNib {
    [self makeScalePopUpButton];
}

- (IBAction)printSelection:(id)sender {
    NSPrintInfo *printInfo = [[[[self window] windowController] document] printInfo];
    if (printInfo == nil)
        printInfo = [NSPrintInfo sharedPrintInfo];
    [self printWithInfo:printInfo autoRotate:YES];
}

// we don't want to steal the printDocument: action from the responder chain
- (void)printDocument:(id)sender{}

- (BOOL)respondsToSelector:(SEL)aSelector {
    return aSelector != @selector(printDocument:) && [super respondsToSelector:aSelector];
}

#pragma mark Copying

// override so we can put the entire document on the pasteboard if there is no selection
- (void)copy:(id)sender;
{
    PDFSelection *theSelection = [self currentSelection] ?: [[self document] selectionForEntireDocument];
    NSAttributedString *attrString = [theSelection attributedString];
    NSPasteboard *pboard = [NSPasteboard generalPasteboard];
    NSPasteboardItem *item = [[NSPasteboardItem alloc] init];
    [item setData:[[self document] dataRepresentation] forType:NSPasteboardTypePDF];
    [pboard clearContents];
    [pboard writeObjects:[NSArray arrayWithObjects:attrString, item, nil]];
}

- (void)copyAsPDF:(id)sender;
{
    NSPasteboard *pboard = [NSPasteboard generalPasteboard];
    [pboard clearContents];
    [pboard setData:[[self document] dataRepresentation] forType:NSPasteboardTypePDF];
}

- (void)copyAsText:(id)sender;
{
    PDFSelection *theSelection = [self currentSelection] ?: [[self document] selectionForEntireDocument];
    NSAttributedString *attrString = [theSelection attributedString];
    NSPasteboard *pboard = [NSPasteboard generalPasteboard];
    [pboard clearContents];
    [pboard writeObjects:[NSArray arrayWithObjects:attrString, nil]];
}

- (void)copyPDFPage:(id)sender;
{
    NSPasteboard *pboard = [NSPasteboard generalPasteboard];
    [pboard clearContents];
    [pboard setData:[[self currentPage] dataRepresentation] forType:NSPasteboardTypePDF];
}

- (void)savePDFAs:(id)sender;
{
    NSString *name = [[[self document] documentURL] lastPathComponent];
    NSSavePanel *savePanel = [NSSavePanel savePanel];
    [savePanel setNameFieldStringValue:name ?: NSLocalizedString(@"Untitled.pdf", @"Default file name for saved PDF")];
    [savePanel beginSheetModalForWindow:[self window] completionHandler:^(NSModalResponse result){
        if(result == NSModalResponseOK){
            // -[PDFDocument writeToURL:] returns YES even if you don't have write permission, so we'll use NSData rdar://problem/4475062
            NSError *error = nil;
            NSData *data = [[self document] dataRepresentation];
            
            if([data writeToURL:[savePanel URL] options:NSDataWritingAtomic error:&error] == NO){
                [savePanel orderOut:nil];
                [self presentError:error];
            }
        }
    }];
}

- (void)doActualSize:(id)sender;
{
    [self setScaleFactor:1.0];
}

- (NSMenu *)menuForEvent:(NSEvent *)theEvent;
{
    NSMenu *menu = [super menuForEvent:theEvent];
    
    [menu addItem:[NSMenuItem separatorItem]];
    NSMenuItem *item = [[NSMenuItem alloc] initWithTitle:NSLocalizedString(@"Show Log", @"Menu item title") action:@selector(selectLastTabViewItem:) keyEquivalent:@""];
    [menu addItem:item];
    
    [menu addItem:[NSMenuItem separatorItem]];
    item = [[NSMenuItem alloc] initWithTitle:NSLocalizedString(@"Copy Document as PDF", @"Menu item title") action:@selector(copyAsPDF:) keyEquivalent:@""];
    [menu addItem:item];
    
    item = [[NSMenuItem alloc] initWithTitle:NSLocalizedString(@"Copy Page as PDF", @"Menu item title") action:@selector(copyPDFPage:) keyEquivalent:@""];
    [menu addItem:item];

    NSString *title = (0 == [[[self currentSelection] string] length]) ? NSLocalizedString(@"Copy All Text", @"Menu item title") : NSLocalizedString(@"Copy Selected Text", @"Menu item title");
    
    item = [[NSMenuItem alloc] initWithTitle:title action:@selector(copyAsText:) keyEquivalent:@""];
    [menu addItem:item];
    
    [menu addItem:[NSMenuItem separatorItem]];
    
    item = [[NSMenuItem alloc] initWithTitle:[NSLocalizedString(@"Save PDF As", @"Menu item title") stringByAppendingEllipsis] action:@selector(savePDFAs:) keyEquivalent:@""];
    [menu addItem:item];
    
    NSInteger i = [menu indexOfItemWithTarget:self andAction:NSSelectorFromString(@"_setActualSize:")];
    if (i != -1)
        [[menu itemAtIndex:i] setAction:@selector(doActualSize:)];

    return menu;
}
- (BOOL)validateMenuItem:(NSMenuItem *)menuItem {
    if ([menuItem action] == @selector(doActualSize:)) {
        [menuItem setState:fabs([self scaleFactor] - 1.0) < 0.1 ? NSControlStateValueOn : NSControlStateValueOff];
        return YES;
    } else if ([[BDSKZoomablePDFView superclass] instancesRespondToSelector:_cmd]) {
        return [super validateMenuItem:menuItem];
    }
    return YES;
}

// Fix a bug in Tiger's PDFKit, tooltips lead to a crash when you reload a PDFDocument in a PDFView
// see http://www.cocoabuilder.com/archive/message/cocoa/2007/3/12/180190
- (void)scheduleAddingToolips {}
    
#pragma mark Popup button

#define LR 0.2126 * 1.987
#define LG 0.7152 * 1.987
#define LB 0.0722 * 1.987

- (void)updateColorFilters {
    if (BDSKHasDarkAppearance(NSApp)) {
        [[self scrollView] setContentFilters:[NSArray arrayWithObjects: [CIFilter filterWithName:@"CIColorMatrix" keysAndValues:@"inputRVector", [CIVector vectorWithX:1.0-LR Y:-LG Z:-LB W:0.0], @"inputGVector", [CIVector vectorWithX:-LR Y:1.0-LG Z:-LB W:0.0], @"inputBVector", [CIVector vectorWithX:-LR Y:-LG Z:1.0-LB W:0.0], @"inputBiasVector", [CIVector vectorWithX:1.0 Y:1.0 Z:1.0 W:0.0], nil], nil]];
    } else {
        [[self scrollView] setContentFilters:@[]];
    }
}

- (void)viewDidChangeEffectiveAppearance {
    if (@available(macOS 10.14, *))
        [super viewDidChangeEffectiveAppearance];
    [self updateColorFilters];
}

- (void)updateScrollerInsets {
    [[self scrollView] setScrollerInsets:NSEdgeInsetsMake(0.0, [scalePopUpButton intrinsicContentSize].width + 3.0, 0.0, 0.0)];
}

- (void)handlePDFViewScaleChangedNotification:(NSNotification *)notification {
    if ([self autoScales] == NO && switching == NO)
        [self setScaleFactor:fmax([self scaleFactor], BDSKMinDefaultScaleMenuFactor) adjustPopup:YES];
}

- (void)makeScalePopUpButton {
    
    if (scalePopUpButton == nil) {
        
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
        if([self autoScales])
            [self setScaleFactor:0.0 adjustPopup:YES];
        else
            [self setScaleFactor:[self scaleFactor] adjustPopup:YES];
        
		// don't let it become first responder
		[scalePopUpButton setRefusesFirstResponder:YES];
        
        // hook it up
        [scalePopUpButton setTarget:self];
        [scalePopUpButton setAction:@selector(scalePopUpAction:)];
        
        NSView *backgroundView = [[BDSKBackgroundView alloc] initWithFrame:[scalePopUpButton frame]];
        [backgroundView setTranslatesAutoresizingMaskIntoConstraints:NO];
        [self addSubview:backgroundView];
        [scalePopUpButton setTranslatesAutoresizingMaskIntoConstraints:NO];
        [backgroundView addSubview:scalePopUpButton];
        
        [NSLayoutConstraint activateConstraints:@[
            [[backgroundView leadingAnchor] constraintEqualToAnchor:[self leadingAnchor]],
            [[self bottomAnchor] constraintEqualToAnchor:[backgroundView bottomAnchor]]]];
        [NSLayoutConstraint activateConstraints:@[
            [[scalePopUpButton leadingAnchor] constraintEqualToAnchor:[backgroundView leadingAnchor] constant:2.0],
            [[backgroundView trailingAnchor] constraintEqualToAnchor:[scalePopUpButton trailingAnchor] constant:1.0],
            [[scalePopUpButton topAnchor] constraintEqualToAnchor:[backgroundView topAnchor]],
            [[backgroundView bottomAnchor] constraintEqualToAnchor:[scalePopUpButton bottomAnchor] constant:1.0]]];
        
        [self updateScrollerInsets];
        
        if (@available(macOS 10.14, *)) {
            [self setAppearance:nil];
            [[self scrollView] setAppearance:[NSAppearance appearanceNamed:NSAppearanceNameAqua]];
        }
        
        [self updateColorFilters];
        
        [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(handlePDFViewScaleChangedNotification:) name:PDFViewScaleChangedNotification object:self];
    }
}

- (void)scalePopUpAction:(id)sender {
    NSNumber *selectedFactorObject = [[sender selectedCell] representedObject];
    if(!selectedFactorObject)
        [super setAutoScales:YES];
    else
        [self setScaleFactor:[selectedFactorObject doubleValue] adjustPopup:NO];
    [self updateScrollerInsets];
}

- (NSUInteger)lowerIndexForScaleFactor:(CGFloat)scaleFactor {
    NSUInteger i, count = BDSKDefaultScaleMenuFactorsCount;
    for (i = count - 1; i > 0; i--) {
        if (scaleFactor * 1.01 > BDSKDefaultScaleMenuFactors[i])
            return i;
    }
    return 1;
}

- (NSUInteger)upperIndexForScaleFactor:(CGFloat)scaleFactor {
    NSUInteger i, count = BDSKDefaultScaleMenuFactorsCount;
    for (i = 1; i < count; i++) {
        if (scaleFactor * 0.99 < BDSKDefaultScaleMenuFactors[i])
            return i;
    }
    return count - 1;
}

- (NSUInteger)indexForScaleFactor:(CGFloat)scaleFactor {
    NSUInteger lower = [self lowerIndexForScaleFactor:scaleFactor], upper = [self upperIndexForScaleFactor:scaleFactor];
    if (upper > lower && scaleFactor < 0.5 * (BDSKDefaultScaleMenuFactors[lower] + BDSKDefaultScaleMenuFactors[upper]))
        return lower;
    return upper;
}

- (void)setScaleFactor:(CGFloat)newScaleFactor {
    if (switching) {
        [super setScaleFactor:newScaleFactor];
    } else {
        NSView *docView = [[[self documentView] enclosingScrollView] documentView];
        NSPoint scrollPoint = [docView scrollPositionAsPercentage];
        [self setScaleFactor:newScaleFactor adjustPopup:YES];
        [docView setScrollPositionAsPercentage:scrollPoint];
    }
}

- (void)setScaleFactor:(CGFloat)newScaleFactor adjustPopup:(BOOL)flag {
    BOOL savedSwitching = switching;
    switching = YES;
	if (flag) {
		if (newScaleFactor < 0.01) {
            newScaleFactor = 0.0;
        } else {
            NSUInteger i = [self indexForScaleFactor:newScaleFactor];
            [scalePopUpButton selectItemAtIndex:i];
            [self updateScrollerInsets];
            newScaleFactor = BDSKDefaultScaleMenuFactors[i];
        }
    }
    if(newScaleFactor < 0.01)
        [self setAutoScales:YES];
    else
        [super setScaleFactor:newScaleFactor];
    switching = savedSwitching;
}

- (void)setAutoScales:(BOOL)newAuto {
    [super setAutoScales:newAuto];
    
    if(newAuto) {
		[scalePopUpButton selectItemAtIndex:0];
        [self updateScrollerInsets];
    }
}

- (IBAction)zoomIn:(id)sender{
    if([self autoScales]){
        [super zoomIn:sender];
    }else{
        NSUInteger numberOfDefaultItems = BDSKDefaultScaleMenuFactorsCount;
        NSUInteger i = [self lowerIndexForScaleFactor:[self scaleFactor]];
        if (i < numberOfDefaultItems - 1) i++;
        [self setScaleFactor:BDSKDefaultScaleMenuFactors[i]];
    }
}

- (IBAction)zoomOut:(id)sender{
    if([self autoScales]){
        [super zoomOut:sender];
    }else{
        NSUInteger i = [self upperIndexForScaleFactor:[self scaleFactor]];
        if (i > 1) i--;
        [self setScaleFactor:BDSKDefaultScaleMenuFactors[i]];
    }
}

- (BOOL)canZoomIn{
    if ([super canZoomIn] == NO)
        return NO;
    if([self autoScales])   
        return YES;
    NSUInteger numberOfDefaultItems = BDSKDefaultScaleMenuFactorsCount;
    NSUInteger i = [self lowerIndexForScaleFactor:[self scaleFactor]];
    return i < numberOfDefaultItems - 1;
}

- (BOOL)canZoomOut{
    if ([super canZoomOut] == NO)
        return NO;
    if([self autoScales])   
        return YES;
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
            break;
    }
}

// PDFView steals key equivalents like Cmd-+/-, which it shouldn't do
- (BOOL)performKeyEquivalent:(NSEvent *)theEvent { return NO; }

#pragma mark Scrollview

- (NSScrollView *)scrollView;
{
    for (NSView *view in [self subviews]) {
        if ([view isKindOfClass:[NSScrollView class]])
            return (NSScrollView *)view;
    }
    return nil;
}

#pragma mark Gestures

- (void)beginGestureWithEvent:(NSEvent *)theEvent {
    if ([[BDSKZoomablePDFView superclass] instancesRespondToSelector:_cmd])
        [super beginGestureWithEvent:theEvent];
    startScale = [self scaleFactor];
}

- (void)endGestureWithEvent:(NSEvent *)theEvent {
    if (fabs(startScale - [self scaleFactor]) > 0.001)
        [self setScaleFactor:fmax([self scaleFactor], BDSKMinDefaultScaleMenuFactor)];
    if ([[BDSKZoomablePDFView superclass] instancesRespondToSelector:_cmd])
        [super endGestureWithEvent:theEvent];
}

- (void)magnifyWithEvent:(NSEvent *)theEvent {
    CGFloat magnifyFactor = (1.0 + fmax(-0.5, fmin(1.0 , [theEvent magnification])));
    [super setScaleFactor:magnifyFactor * [self scaleFactor]];
}

@end


@implementation BDSKBackgroundView

- (void)handleScrollerStyleDidChange:(NSNotification *)notification {
    [self setNeedsDisplay:YES];
}

- (instancetype)initWithFrame:(NSRect)frame {
    self = [super initWithFrame:frame];
    if (self) {
        [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(handleScrollerStyleDidChange:) name:NSPreferredScrollerStyleDidChangeNotification object:nil];
    }
    return self;
}

- (void)drawRect:(NSRect)rect {
    BOOL isDark = BDSKHasDarkAppearance(nil);
    rect = [self bounds];
    [NSGraphicsContext saveGraphicsState];
    if ([NSScroller preferredScrollerStyle] == NSScrollerStyleLegacy) {
        BOOL isHighContrast = [[NSWorkspace sharedWorkspace] accessibilityDisplayShouldIncreaseContrast];
        [[NSColor colorWithGenericGamma22White:isDark ? 0.262 : 0.981 alpha:1.0] setFill];
        [NSBezierPath fillRect:rect];
        [[NSColor colorWithGenericGamma22White:isHighContrast ? (isDark ? 0.686 : 0.785) : (isDark ? 0.499 : 0.905) alpha:1.0] setFill];
        [NSBezierPath fillRect:BDSKSliceRect(rect, 1.0, NSRectEdgeMaxY)];
        [[NSColor colorWithGenericGamma22White:isHighContrast ? (isDark ? 0.686 : 0.785) : (isDark ? 0.445 : 0.928) alpha:1.0] setFill];
        [NSBezierPath fillRect:BDSKSliceRect(rect, 1.0, NSRectEdgeMinY)];
    } else {
        [[NSColor colorWithGenericGamma22White:isDark ? 0.118 : 1.0 alpha:1.0] setFill];
        [NSBezierPath fillRect:rect];
    }
    [NSGraphicsContext restoreGraphicsState];
}

@end

