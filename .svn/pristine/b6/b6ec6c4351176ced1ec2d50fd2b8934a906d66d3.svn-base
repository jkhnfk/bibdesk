// BDSKComplexStringEditor.m
// Created by Michael McCracken, January 2005

/*
 This software is Copyright (c) 2005
 Michael O. McCracken. All rights reserved.

 Redistribution and use in source and binary forms, with or without
 modification, are permitted provided that the following conditions
 are met:

 - Redistributions of source code must retain the above copyright
   notice, this list of conditions and the following disclaimer.

 - Redistributions in binary form must reproduce the above copyright
    notice, this list of conditions and the following disclaimer in
    the documentation and/or other materials provided with the
    distribution.

 - Neither the name of Michael O. McCracken nor the names of any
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

#import "BDSKComplexStringEditor.h"
#import "BDSKComplexString.h"
#import "NSWindowController_BDSKExtensions.h"
#import "NSGeometry_BDSKExtensions.h"
#import "NSView_BDSKExtensions.h"
#import "BDSKComplexStringFormatter.h"

#define EDITOR_MARGIN_X 1.0
#define EDITOR_MARGIN_Y 2.0
#define WINDOW_MARGIN 4.0
#define MIN_WINDOW_WIDTH 16.0

@interface BDSKComplexStringEditor ()

- (BOOL)getEnclosingView:(NSView **)view scrollingView:(NSView **)contentView;

- (void)editorFrameDidChange:(NSNotification *)notification;
- (void)editorWindowDidChangeKey:(NSNotification *)notification;
- (void)editorWindowWillClose:(NSNotification *)notification;
- (void)editorTextDidEndEditing:(NSNotification *)notification;
- (void)editorTextDidChange:(NSNotification *)notification;

@end


@implementation BDSKComplexStringEditor

@synthesize expandedValueTextField, focusRingView, box;
@dynamic attached;

- (instancetype)initWithFormatter:(NSFormatter *)aFormatter {
    self = [super initWithWindow:nil];
    if (self) {
        // don't retain as it owns us
        formatter = aFormatter;
    }
    return self;
}

- (NSString *)windowNibName {
    return @"ComplexStringEditor";
}

- (void)windowDidLoad {
    [super windowDidLoad];
    
    [[self window] setOpaque:NO];
    [[self window] setBackgroundColor:[NSColor clearColor]];
    [[self window] setAlphaValue:0.9];
}

#pragma mark API

- (void)attachToEditor:(NSText *)textObj {
    if ([self isAttached]) {
        if (editor == textObj) {
            [self editorTextDidChange:nil];
            return;
        }
		[self remove];
    }
    
    editor = textObj;
    
    // make sure we loaded the nib
	[self window];
	
	// update the value
    [self editorTextDidChange:nil];
    // reset the frame and show the window
    [self editorFrameDidChange:nil];
    
    // the editor may be wrapped in a clipview, and perhaps a scrollview
    NSView *view = nil;
    NSView *contentView = nil;
    if (NO == [self getEnclosingView:&view scrollingView:&contentView])
        return;
    
    // track changes in the text, the frame and the window's key status of the editor
    NSNotificationCenter *nc = [NSNotificationCenter defaultCenter];
    NSWindow *editorWindow = [editor window];
    [nc addObserver:self
           selector:@selector(editorTextDidChange:)
               name:NSTextDidChangeNotification
             object:editor];
    [nc addObserver:self
           selector:@selector(editorTextDidEndEditing:)
               name:NSTextDidEndEditingNotification
             object:editor];
    // observe future changes in the frame and the key status of the window
    // if the target tableView has a scrollview, we should observe its content view, or we won't notice scrolling
    if (contentView)
        [nc addObserver:self
               selector:@selector(editorFrameDidChange:)
                   name:NSViewBoundsDidChangeNotification
                 object:contentView];
    [nc addObserver:self
           selector:@selector(editorFrameDidChange:)
               name:NSViewFrameDidChangeNotification
             object:view];
    if ([editor isEditable]) {
        [nc addObserver:self
               selector:@selector(editorWindowDidChangeKey:)
                   name:NSWindowDidBecomeKeyNotification
                 object:editorWindow];
        [nc addObserver:self
               selector:@selector(editorWindowDidChangeKey:)
                   name:NSWindowDidResignKeyNotification
                 object:editorWindow];
    }
    if ([editorWindow isSheet])
        [nc addObserver:self
               selector:@selector(editorWindowWillClose:)
                   name:NSWindowDidEndSheetNotification
                 object:[editorWindow sheetParent]];
    else
        [nc addObserver:self
               selector:@selector(editorWindowWillClose:)
                   name:NSWindowWillCloseNotification
                 object:editorWindow];
}

- (BOOL)isAttached {
	return (editor != nil);
}

- (void)remove {
    if ([self isAttached] == NO)
        return;
    
    // we're going away now, so we can unregister for the notifications we registered for earlier
    NSNotificationCenter *nc = [NSNotificationCenter defaultCenter];
    [nc removeObserver:self name:NSTextDidChangeNotification object:nil];
    [nc removeObserver:self name:NSTextDidEndEditingNotification object:nil];
    [nc removeObserver:self name:NSViewFrameDidChangeNotification object:nil];
    [nc removeObserver:self name:NSViewBoundsDidChangeNotification object:nil];
    [nc removeObserver:self name:NSWindowDidBecomeKeyNotification object:nil];
    [nc removeObserver:self name:NSWindowDidResignKeyNotification object:nil];
    [nc removeObserver:self name:NSWindowWillCloseNotification object:nil];
    [nc removeObserver:self name:NSWindowDidEndSheetNotification object:nil];
    
    // release the temporary objects
    editor = nil; // we should set this to nil, as we use this as a flag that we are editing
    
    // close window after removing control to avoid a loop, see windowWillClose:
    [[[self window] parentWindow] removeChildWindow:[self window]];
    [[self window] orderOut:nil];
}

#pragma mark -
#pragma mark Private

- (void)updateFocusRing {
    NSImage *image = nil;
    if ([editor isEditable] && [[editor window] isKeyWindow]) {
        NSRect rect = NSZeroRect;
        NSRect bounds = [focusRingView bounds];
        NSControl *control = (id)[editor delegate];
        if ([control isKindOfClass:[NSControl class]]) {
            rect = [focusRingView convertRectFromScreen:[control convertRectToScreen:[control focusRingMaskBounds]]];
        } else {
            rect = NSInsetRect(bounds, WINDOW_MARGIN, 0.0);
            rect.origin.y += NSHeight(rect);
        }
        image = [NSImage imageWithSize:NSMakeSize(NSWidth(bounds), NSHeight(bounds) + 4.0) flipped:NO drawingHandler:^(NSRect dstRect){
            NSSetFocusRingStyle(NSFocusRingOnly);
            NSRectFill(rect);
            return YES;
        }];
    }
    [focusRingView setImage:image];
}

- (BOOL)getEnclosingView:(NSView **)view scrollingView:(NSView **)contentView {
    *view = [editor superview];
    *contentView = [[*view enclosingScrollView] contentView];
    if (*view == nil) {
        // editor is not editing, should never happen
        [self remove];
        return NO;
    } else if ([*view isKindOfClass:[NSClipView class]] == NO) {
        // editor not wrapped in a clipview
        *view = editor;
    } else if (*contentView == *view) {
        // editor wrapped in a scrollview
        *view = [*view enclosingScrollView];
        *contentView = [[*view enclosingScrollView] contentView];
    }
    return YES;
}

#pragma mark Frame change and keywindow notification handlers

- (void)editorFrameDidChange:(NSNotification *)notification {
    // the editor may be wrapped in a clipview and perhaps a scrollview
    NSView *view = nil;
    NSView *contentView = nil;
    if (NO == [self getEnclosingView:&view scrollingView:&contentView])
        return;
    
	NSRect lowerEdgeRect = BDSKSliceRect(NSInsetRect([view bounds], -EDITOR_MARGIN_X, -EDITOR_MARGIN_Y), 1.0, [view isFlipped] ? NSRectEdgeMaxY : NSRectEdgeMinY);
    if (contentView)
        lowerEdgeRect = NSIntersectionRect(lowerEdgeRect, [view convertRect:[contentView visibleRect] fromView:contentView]);
	// see if the cell's lower edge is scrolled out of sight
	if (NSIsEmptyRect(lowerEdgeRect)) {
		if ([self isWindowVisible]) {
            [[[self window] parentWindow] removeChildWindow:[self window]];
            [[self window] orderOut:self];
        }
		return;
	}
	lowerEdgeRect = [view convertRectToScreen:lowerEdgeRect]; // takes into account isFlipped
    
    NSRect winFrame = [[self window] frame];
    winFrame.origin.x = NSMinX(lowerEdgeRect) - WINDOW_MARGIN;
	winFrame.origin.y = NSMinY(lowerEdgeRect) - NSHeight(winFrame);
	winFrame.size.width = fmax(NSWidth(lowerEdgeRect) + 2.0 * WINDOW_MARGIN, MIN_WINDOW_WIDTH);
	[[self window] setFrame:winFrame display:YES];
    
	if ([self isWindowVisible] == NO) {
    	[[editor window] addChildWindow:[self window] ordered:NSWindowAbove];
        [[self window] orderFront:self];
    }
    
    [self updateFocusRing];
}

- (void)editorWindowDidChangeKey:(NSNotification *)notification {
    [self updateFocusRing];
}

- (void)editorWindowWillClose:(NSNotification *)notification {
    [self remove];
}

#pragma mark Window close delegate method

- (void)windowWillClose:(NSNotification *)notification {
    // this should never happen, we should only close when removed
    if ([self isAttached]){
        //BDSKASSERT_NOT_REACHED("macro textfield window closed while editing");
        [self remove];
    }
}

#pragma mark NSText notification handlers

- (void)editorTextDidEndEditing:(NSNotification *)notification {
    [self remove];
}

- (void)editorTextDidChange:(NSNotification *)notification {
	NSString *string = [editor string];
    NSString *error = nil;
    if ([formatter getObjectValue:&string forString:string errorDescription:&error]) {
        [expandedValueTextField setObjectValue:string];
        [expandedValueTextField setTextColor:[NSColor controlTextColor]];
        [expandedValueTextField setToolTip:NSLocalizedString(@"This field contains macros and is being edited as it would appear in a BibTeX file. This is the expanded value.", @"Tool tip message")];
    } else {
        [expandedValueTextField setObjectValue:error];
        [expandedValueTextField setTextColor:[NSColor systemRedColor]];
        [expandedValueTextField setToolTip:[NSString stringWithFormat:NSLocalizedString(@"Invalid BibTeX string: %@. This change will not be recorded.", @"Tool tip message"), string]];
    }
    [expandedValueTextField setNeedsDisplay:YES];
}

@end
