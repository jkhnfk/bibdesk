//
//  BDSKButtonBar.m
//  Bibdesk
//
//  Created by Christiaan Hofman on 12/2/09.
/*
 This software is Copyright (c) 2009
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

#import "BDSKButtonBar.h"
#import "BDSKImagePopUpButton.h"
#import "NSColor_BDSKExtensions.h"
#import "NSImage_BDSKExtensions.h"

#define BUTTON_MARGIN 8.0
#define BUTTON_SEPARATION 2.0


@interface BDSKButtonBar ()
- (void)clickButton:(id)sender;
- (void)tile;
@end

@implementation BDSKButtonBar

@synthesize target, action, buttons, hasAddButton, hasRemoveButton;
@dynamic selectedIdentifier, addButton, removeButton;

- (instancetype)initWithFrame:(NSRect)frame {
    self = [super initWithFrame:frame];
    if (self) {
        buttons = [[NSMutableArray alloc] init];
        cachededButtons = nil;
        target = nil;
        action = NULL;
        hasAddButton = YES;
        hasRemoveButton = NO;
        needsTile = NO;
    }
    return self;
}

- (void)resizeSubviewsWithOldSize:(NSSize)oldBoundsSize {
    [super resizeSubviewsWithOldSize:oldBoundsSize];
    needsTile = YES;
    if ([self window])
        [self tile];
}

- (void)viewWillMoveToWindow:(NSWindow *)newWindow {
    [super viewWillMoveToWindow:newWindow];
    if (newWindow)
        [self tile];
}

- (NSButton *)newButtonWithImageName:(NSString *)imageName {
    NSButton *button = [[NSButton alloc] init];
    [button setBezelStyle:NSBezelStyleRoundRect];
    [button setControlSize:NSControlSizeSmall];
    [button setImagePosition:NSImageOnly];
    [button setImage:[NSImage imageNamed:imageName]];
    CGFloat height = [button fittingSize].height;
    [button setFrameSize:NSMakeSize(height, height)];
    return button;
}

- (NSButton *)newButtonWithIdentifier:(NSString *)identifier title:(NSString *)title {
    NSButton *button = [[NSButton alloc] init];
    [button setBezelStyle:NSBezelStyleRecessed];
    [button setShowsBorderOnlyWhileMouseInside:YES];
    [button setButtonType:NSButtonTypePushOnPushOff];
    [button setControlSize:NSControlSizeSmall];
    [button setFont:[NSFont boldSystemFontOfSize:[NSFont smallSystemFontSize]]];
    [button setTitle:title];
    [button setIdentifier:identifier];
    [button sizeToFit];
    return button;
}

- (void)addButtonWithIdentifier:(NSString *)identifier title:(NSString *)title {
    NSButton *button = nil;
    for (button in buttons) {
        if ([[button identifier] isEqual:identifier])
            return;
    }
    for (button in cachededButtons) {
        if ([[button identifier] isEqual:identifier]) {
            [cachededButtons removeObject:button];
            break;
        }
    }
    if (button == nil)
        button = [self newButtonWithIdentifier:identifier title:title];
    [button setTarget:self];
    [button setAction:@selector(clickButton:)];
    [button setState:NSControlStateValueOff];
    [buttons addObject:button];
    needsTile = YES;
}

- (void)removeButtonWithIdentifier:(NSString *)identifier reuse:(BOOL)reuse{
    for (NSButton *button in buttons) {
        if ([[button identifier] isEqual:identifier]) {
            if (reuse) {
                if (cachededButtons == nil)
                    cachededButtons = [[NSMutableArray alloc] init];
                [cachededButtons addObject:button];
            }
            [button setTarget:nil];
            [button removeFromSuperviewWithoutNeedingDisplay];
            [buttons removeObject:button];
            needsTile = YES;
            break;
        }
    }
}

- (NSString *)selectedIdentifier {
	for (NSButton *button in buttons) {
		if ([button state] == NSControlStateValueOn)
			return [button identifier];
	}
	return nil;
}

- (void)setSelectedIdentifier:(NSString *)identifier {
	for (NSButton *button in buttons) {
        if ([[button identifier] isEqual:identifier]) {
            if ([button state] == NSControlStateValueOff)
                [button setState:NSControlStateValueOn];
        } else if ([button state] == NSControlStateValueOn) {
            [button setState:NSControlStateValueOff];
        }
    }
}

- (void)clickButton:(id)sender {
    if ([sender isKindOfClass:[NSMenuItem class]])
        sender = [sender representedObject];
    BOOL didChangeSelection = NO;
    for (NSButton *button in buttons) {
        if ([button isEqual:sender]) {
            // the button click already swaps the state
            if ([button state] == NSControlStateValueOn)
                didChangeSelection = YES;
            else
                [button setState:NSControlStateValueOn];
        } else if ([button state] == NSControlStateValueOn) {
            [button setState:NSControlStateValueOff];
            didChangeSelection = YES;
        }
    }
    if ([overflowButton superview]) {
        for (NSMenuItem *item in [overflowButton itemArray])
            [item setState:[[item representedObject] state]];
    }
    if (didChangeSelection && [self target] && [self action])
        [NSApp sendAction:[self action] to:[self target] from:self];
}

- (NSButton *)addButton {
    if (addButton == nil)
        addButton = [self newButtonWithImageName:NSImageNameAddTemplate];
    return addButton;
}

- (NSButton *)removeButton {
    if (removeButton == nil)
        removeButton = [self newButtonWithImageName:NSImageNameRemoveTemplate];
    return removeButton;
}

- (void)setHasAddButton:(BOOL)flag {
    if (flag != hasAddButton) {
        hasAddButton = flag;
        needsTile = YES;
    }
}

- (void)setHasRemoveButton:(BOOL)flag {
    if (flag != hasRemoveButton) {
        hasRemoveButton = flag;
        needsTile = YES;
    }
}

- (void)addOverflowButtonInFrame:(NSRect)bounds {
    if (overflowButton == nil) {
        overflowButton = [[BDSKImagePopUpButton alloc] initWithFrame:NSZeroRect pullsDown:YES];
        [[overflowButton cell] setArrowPosition:NSPopUpNoArrow];
        [[overflowButton cell] setAltersStateOfSelectedItem:NO];
        [overflowButton addItemWithTitle:@""];
        [[overflowButton itemAtIndex:0] setImage:[NSImage overflowImage]];
        [overflowButton sizeToFit];
    } else {
        while ([overflowButton numberOfItems] > 1)
            [overflowButton removeItemAtIndex:1];
    }
    [overflowButton setFrameOrigin:NSMakePoint(NSMaxX(bounds) - NSWidth([overflowButton frame]) - BUTTON_MARGIN, floor(0.5 * (NSHeight([self frame]) - NSHeight([overflowButton frame]))))];
    if ([overflowButton superview] == nil)
        [self addSubview:overflowButton];
}

- (void)removeOverflowButton {
    if ([overflowButton superview]) {
        while ([overflowButton numberOfItems] > 1)
            [overflowButton removeItemAtIndex:1];
        [overflowButton removeFromSuperview];
    }
}

- (void)addOverflowItemForButton:(NSButton *)button {
    NSMenuItem *item = [[NSMenuItem alloc] initWithTitle:[button title] action:@selector(clickButton:) keyEquivalent:@""];
    [item setTarget:self];
    [item setRepresentedObject:button];
    [item setState:[button state]];
    [[overflowButton menu] addItem:item];
}

- (void)tile {
    if (needsTile == NO)
        return;
	NSPoint origin = NSZeroPoint;
    NSRect bounds = [self bounds];
    NSButton *previousButton = nil;
    BOOL wantsOverflowButton = NO;
    if ([self hasAddButton]) {
        if (addButton == nil)
            addButton = [self newButtonWithImageName:NSImageNameAddTemplate];
        origin.x = NSMaxX(bounds) - NSWidth([addButton frame]) - BUTTON_MARGIN;
        origin.y = floor(0.5 * (NSHeight(bounds) - NSHeight([addButton frame])));
        [addButton setFrameOrigin:origin];
        if ([addButton superview] == nil)
            [self addSubview:addButton];
        bounds.size.width = origin.x;
    } else if ([addButton superview]) {
        [addButton removeFromSuperview];
    }
    if ([self hasRemoveButton]) {
        if (removeButton == nil)
            removeButton = [self newButtonWithImageName:NSImageNameRemoveTemplate];
        if ([self hasAddButton])
            origin.x -= NSWidth([removeButton frame]) + BUTTON_SEPARATION;
        else
            origin.x = NSMaxX(bounds) - NSWidth([removeButton frame]) - BUTTON_MARGIN;
        origin.y = floor(0.5 * (NSHeight(bounds) - NSHeight([removeButton frame])));
        [removeButton setFrameOrigin:origin];
        if ([removeButton superview] == nil)
            [self addSubview:removeButton];
        bounds.size.width = origin.x;
    } else if ([removeButton superview]) {
        [removeButton removeFromSuperview];
    }
    origin.x = BUTTON_MARGIN;
	for (NSButton *button in buttons) {
        origin.y = floor(0.5 * (NSHeight(bounds) - NSHeight([button frame])));
		[button setFrameOrigin:origin];
        if (NSMaxX([button frame]) > NSMaxX(bounds) - BUTTON_MARGIN) {
            if (wantsOverflowButton == NO) {
                wantsOverflowButton = YES;
                [self addOverflowButtonInFrame:bounds];
                if (previousButton && NSMaxX([previousButton frame]) > NSMinX([overflowButton frame]) - BUTTON_SEPARATION) {
                    [previousButton removeFromSuperview];
                    [self addOverflowItemForButton:previousButton];
                }
            }
            [button removeFromSuperview];
            [self addOverflowItemForButton:button];
        } else if ([button superview] == nil) {
            [self addSubview:button];
        }
        if (wantsOverflowButton == NO)
            [self removeOverflowButton];
		origin.x += NSWidth([button frame]) + BUTTON_SEPARATION;
        previousButton = button;
	}
    needsTile = NO;
}

@end
