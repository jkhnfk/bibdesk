//
//  BDSKFontManager.m
//  BibDesk
//
//  Created by Christiaan Hofman on 05/01/2019.
/*
 This software is Copyright (c) 2019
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

#import "BDSKFontManager.h"
#import "NSFont_BDSKExtensions.h"

@implementation BDSKFontManager

- (void)chooseSystemFont:(id)sender {
    systemFontAction = YES;
    systemFontName = [sender respondsToSelector:@selector(representedObject)] ? [sender representedObject] : nil;
    NSFont *font = [self convertFont:[self selectedFont]] ?: [NSFont systemFontOfSize:0.0];
    [self setSelectedFont:font isMultiple:NO];
    [self sendAction];
    systemFontAction = NO;
    systemFontName = nil;
}

- (NSFont *)convertFont:(NSFont *)font {
    // convertFont:toFamily: gives a different system font, or at least with a different name
    if (systemFontAction == NO)
        return  [super convertFont:font];
    else if (font == nil)
        return nil;
    else if (systemFontName)
        return [NSFont fontWithName:systemFontName size:[font pointSize]];
    else
        return [self convertFont:font toFamily:[[NSFont systemFontOfSize:0.0] familyName]];
}

- (void)orderFrontFontPanel:(id)sender {
    [super orderFrontFontPanel:sender];
    if (accessoryView == nil) {
        if ([[self availableFontFamilies] containsObject:[[NSFont systemFontOfSize:0.0] familyName]]) {
            accessoryView = [[NSView alloc] init];
        } else {
            SEL action = @selector(chooseSystemFont:);
            NSSegmentedControl *button = [[NSSegmentedControl alloc] init];
            [button setSegmentCount:1];
            [button setWidth:0.0 forSegment:0];
            [button setTrackingMode:NSSegmentSwitchTrackingMomentary];
            [button setSegmentStyle:NSSegmentStyleTexturedSquare];
            [button setControlSize:NSControlSizeSmall];
            [button setFont:[NSFont systemFontOfSize:[NSFont systemFontSizeForControlSize:NSControlSizeSmall]]];
            [button setLabel:NSLocalizedString(@"System Font", @"font name") forSegment:0];
            [button sizeToFit];
            [button setFrameOrigin:NSZeroPoint];
            [button setTarget:self];
            [button setAction:action];
            [button setTranslatesAutoresizingMaskIntoConstraints:NO];
            [button setShowsMenuIndicator:YES forSegment:0];
            NSMenu *menu = [[NSMenu alloc] init];
            for (NSArray *fontInfo in [self availableMembersOfFontFamily:[[NSFont systemFontOfSize:0.0] familyName]]) {
                NSString *fontName = [fontInfo firstObject];
                NSFont *font = [NSFont fontWithName:fontName size:0.0];
                NSMenuItem *item = [menu addItemWithTitle:[font localizedFontName] action:action keyEquivalent:@""];
                [item setTarget:self];
                [item setRepresentedObject:fontName];
            }
            [button setMenu:menu forSegment:0];
            accessoryView = [[NSView alloc] initWithFrame:[button frame]];
            [accessoryView addSubview:button];
            [NSLayoutConstraint activateConstraints:@[
                [[button leadingAnchor] constraintEqualToAnchor:[accessoryView leadingAnchor]],
                [[button topAnchor] constraintEqualToAnchor:[accessoryView topAnchor]],
                [[accessoryView bottomAnchor] constraintEqualToAnchor:[button bottomAnchor]]]];
            [[NSFontPanel sharedFontPanel] setAccessoryView:accessoryView];
        }
    }
}

- (BOOL)validateMenuItem:(NSMenuItem *)menuItem {
    if ([menuItem action] == @selector(chooseSystemFont:)) {
        [menuItem setState:[[[self selectedFont] fontName] isEqual:[menuItem representedObject]] ? NSControlStateValueOn : NSControlStateValueOff];
        return YES;
    } else if ([[BDSKFontManager superclass] instancesRespondToSelector:_cmd]) {
        return [super validateMenuItem:menuItem];
    }
    return YES;
}

@end
