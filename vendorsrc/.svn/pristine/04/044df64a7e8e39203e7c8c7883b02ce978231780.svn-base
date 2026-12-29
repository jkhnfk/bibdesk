//
//  FVAccessibilityIconElement.m
//  FileView
//
//  Created by Christiaan Hofman on 4/25/08.
/*
 This software is Copyright (c) 2008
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

#import "FVAccessibilityIconElement.h"


@implementation FVAccessibilityIconElement

@synthesize index=_index;

- (id)initWithIndex:(NSUInteger)anIndex parent:(id)aParent;
{
    if (self = [super init]) {
        _index = anIndex;
        _parent = aParent;
    }
    return self;
}

- (NSArray *)accessibilityAttributeNames {
    static NSArray *attributes = nil;
    if (attributes == nil) {
        attributes = [[NSArray alloc] initWithObjects:
            NSAccessibilityRoleAttribute,
            NSAccessibilityRoleDescriptionAttribute,
            NSAccessibilityTitleAttribute,
            NSAccessibilityURLAttribute,
            NSAccessibilityParentAttribute,
            NSAccessibilityWindowAttribute,
            NSAccessibilityTopLevelUIElementAttribute,
            NSAccessibilityFocusedAttribute,
            NSAccessibilitySelectedAttribute,
            NSAccessibilityEnabledAttribute,
            NSAccessibilityPositionAttribute,
            NSAccessibilitySizeAttribute,
            nil];
    }
    return attributes;
}

- (id)accessibilityAttributeValue:(NSString *)attribute {
    if ([attribute isEqualToString:NSAccessibilityRoleAttribute]) {
        return NSAccessibilityLinkRole;
    } else if ([attribute isEqualToString:NSAccessibilityRoleDescriptionAttribute]) {
        return NSAccessibilityRoleDescription(NSAccessibilityLinkRole, nil);
    } else if ([attribute isEqualToString:NSAccessibilityParentAttribute]) {
        return NSAccessibilityUnignoredAncestor(_parent);
    } else if ([attribute isEqualToString:NSAccessibilityWindowAttribute]) {
        // We're in the same window as our parent.
        return [NSAccessibilityUnignoredAncestor(_parent) accessibilityAttributeValue:NSAccessibilityWindowAttribute];
    } else if ([attribute isEqualToString:NSAccessibilityTopLevelUIElementAttribute]) {
        // We're in the same top level element as our parent.
        return [NSAccessibilityUnignoredAncestor(_parent) accessibilityAttributeValue:NSAccessibilityTopLevelUIElementAttribute];
    } else if ([attribute isEqualToString:NSAccessibilityPositionAttribute]) {
        return [NSValue valueWithPoint:[_parent screenRectForIconElement:self].origin];
    } else if ([attribute isEqualToString:NSAccessibilitySizeAttribute]) {
        return [NSValue valueWithSize:[_parent screenRectForIconElement:self].size];
    } else if ([attribute isEqualToString:NSAccessibilityTitleAttribute]) {
        NSString *title = nil;
        NSURL *aURL = [_parent URLForIconElement:self];
        if ([aURL isFileURL]) {
            [aURL getResourceValue:&title forKey:NSURLLocalizedNameKey error:NULL];
            if (title == nil)
                title = [aURL lastPathComponent];
        } else {
            title = [[aURL absoluteString] stringByReplacingPercentEscapesUsingEncoding:NSUTF8StringEncoding];
        }
        return title;
    } else if ([attribute isEqualToString:NSAccessibilityURLAttribute]) {
        return [_parent URLForIconElement:self];
    } else if ([attribute isEqualToString:NSAccessibilityEnabledAttribute]) {
        return [NSNumber numberWithBool:YES];
    } else if ([attribute isEqualToString:NSAccessibilityFocusedAttribute]) {
        return [NSNumber numberWithBool:[[_parent window] firstResponder] == _parent && [_parent isIconElementSelected:self]];
    } else if ([attribute isEqualToString:NSAccessibilitySelectedAttribute]) {
        return [NSNumber numberWithBool:[_parent isIconElementSelected:self]];
    } else {
        return nil;
    }
}

- (BOOL)accessibilityIsAttributeSettable:(NSString *)attribute {
    return [attribute isEqualToString:NSAccessibilityFocusedAttribute] || [attribute isEqualToString:NSAccessibilitySelectedAttribute];
}

- (void)accessibilitySetValue:(id)value forAttribute:(NSString *)attribute {
    if ([attribute isEqualToString:NSAccessibilityFocusedAttribute]) {
        [[_parent window] makeFirstResponder:_parent];
        [_parent setSelected:[value boolValue] forIconElement:self];
    } else if ([attribute isEqualToString:NSAccessibilityFocusedAttribute]) {
        [_parent setSelected:[value boolValue] forIconElement:self];
    }
}

- (BOOL)accessibilityIsIgnored {
    return NO;
}

- (id)accessibilityHitTest:(NSPoint)point {
    return NSAccessibilityUnignoredAncestor(self);
}

- (id)accessibilityFocusedUIElement {
    return NSAccessibilityUnignoredAncestor(self);
}

- (NSArray *)accessibilityActionNames {
    return [NSArray arrayWithObjects:NSAccessibilityPressAction, NSAccessibilityShowMenuAction, NSAccessibilityIncrementAction, NSAccessibilityDecrementAction, nil];
}

- (NSString *)accessibilityActionDescription:(NSString *)anAction {
    return NSAccessibilityActionDescription(anAction);
}

- (void)accessibilityPerformAction:(NSString *)anAction {
    if ([anAction isEqualToString:NSAccessibilityPressAction])
        [_parent openIconElement:self];
    else if ([anAction isEqualToString:NSAccessibilityShowMenuAction])
        [_parent showMenuForIconElement:self];
    else if ([anAction isEqualToString:NSAccessibilityIncrementAction])
        [_parent incrementIconElement:self];
    else if ([anAction isEqualToString:NSAccessibilityDecrementAction])
        [_parent decrementIconElement:self];
}

- (BOOL)isAccessibilityElement {
    return YES;
}

- (NSString *)accessibilityRole {
    return NSAccessibilityLinkRole;
}

- (NSString *)accessibilityRoleDescription {
    return NSAccessibilityRoleDescription(NSAccessibilityLinkRole, nil);
}

- (id)accessibilityParent {
    return NSAccessibilityUnignoredAncestor(_parent);
}

- (id)accessibilityWindow {
    // We're in the same window as our parent.
    id parent = NSAccessibilityUnignoredAncestor([self accessibilityParent]);
    if ([parent respondsToSelector:_cmd])
        return [_parent accessibilityWindow];
    return nil;
}

- (id)accessibilityTopLevelUIElement {
    // We're in the same top level element as our parent.
    id parent = NSAccessibilityUnignoredAncestor([self accessibilityParent]);
    if ([parent respondsToSelector:_cmd])
        return [_parent accessibilityTopLevelUIElement];
    return nil;
}

- (NSRect)accessibilityFrame {
    return [_parent screenRectForIconElement:self];
}

- (NSString *)accessibilityTitle {
    NSString *title = nil;
    NSURL *aURL = [_parent URLForIconElement:self];
    if ([aURL isFileURL]) {
        [aURL getResourceValue:&title forKey:NSURLLocalizedNameKey error:NULL];
        if (title == nil)
            title = [aURL lastPathComponent];
    } else {
#if defined(MAC_OS_X_VERSION_10_9) && MAC_OS_X_VERSION_MIN_REQUIRED >= MAC_OS_X_VERSION_10_9
        title = [[aURL absoluteString] stringByRemovingPercentEncoding];
#else
        title = [[aURL absoluteString] stringByReplacingPercentEscapesUsingEncoding:NSUTF8StringEncoding];
#endif
    }
    return title;
}

- (NSString *)accessibilityLabel {
    return [self accessibilityTitle];
}

- (NSURL *)accessibilityURL {
    return [_parent URLForIconElement:self];
}

- (BOOL)isAccessibilityEnabled {
    return YES;
}

- (BOOL)isAccessibilityFocused {
    return [[_parent window] firstResponder] == _parent && [_parent isIconElementSelected:self];
}

- (void)setAccessibilityFocused:(BOOL)focused {
    [[_parent window] makeFirstResponder:_parent];
    [_parent setSelected:focused forIconElement:self];
}

- (BOOL)isAccessibilitySelected {
    return [_parent isIconElementSelected:self];
}

- (void)setAccessibilitySelected:(BOOL)selected {
    [_parent setSelected:selected forIconElement:self];
}

- (BOOL)accessibilityPerformPress {
    [_parent openIconElement:self];
    return YES;
}

- (BOOL)accessibilityPerformShowMenu {
    [_parent showMenuForIconElement:self];
    return YES;
}

- (BOOL)accessibilityPerformIncrement {
    [_parent incrementIconElement:self];
    return YES;
}

- (BOOL)accessibilityPerformDecrement {
    [_parent decrementIconElement:self];
    return YES;
}

@end
