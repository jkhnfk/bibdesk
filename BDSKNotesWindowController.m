//
//  BDSKNotesWindowController.m
//  Bibdesk
//
//  Created by Christiaan Hofman on 2/25/07.
/*
 This software is Copyright (c) 2007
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

#import "BDSKNotesWindowController.h"
#import "BDSKAppController.h"
#import "NSString_BDSKExtensions.h"
#import "NSURL_BDSKExtensions.h"
#import "NSWindowController_BDSKExtensions.h"
#import "NSAttributedString_BDSKExtensions.h"
#import "BDSKTouchBarButtonGroup.h"
#import "NSFont_BDSKExtensions.h"
#import "NSImage_BDSKExtensions.h"
#import "NSBezierPath_BDSKExtensions.h"

#define BDSKNotesWindowAutosaveName @"BDSKNotesWindow"

#define BDSKTouchBarItemIdentifierButtons @"edu.ucsd.mmccrack.bibdesk.touchbar-item.buttons"

#define BDSKImageFromNameTransformerName @"BDSKImageFromName"

#define TYPE_KEY @"type"
#define TEXT_KEY @"text"
#define CONTENTS_KEY @"contents"
#define PAGEINDEX_KEY @"pageIndex"
#define PAGE_KEY @"page"
#define CHILD_KEY @"child"
#define ROWHEIGHT_KEY @"rowHeight"

@interface BDSKImageFromNameTransformer : NSValueTransformer
@end

#pragma mark -

@interface BDSKNotesWindowController ()
+ (void)makeNoteTypeImages;
- (void)reloadNotes;
@end

@implementation BDSKNotesWindowController

@synthesize outlineView, tokenField, splitView, ownerController, refreshButton, openInSkimButton, tags, rating;

+ (void)initialize;
{
    BDSKINITIALIZE;
    [NSValueTransformer setValueTransformer:[[BDSKImageFromNameTransformer alloc] init] forName:BDSKImageFromNameTransformerName];
    [self makeNoteTypeImages];
}

- (instancetype)initWithURL:(NSURL *)aURL {
    self = [super initWithWindow:nil];
    if (self) {
        if (aURL == nil) {
            self = nil;
            return nil;
        }
        
        url = aURL;
        notes = [[NSMutableArray alloc] init];
        tags = nil;
        rating = 0.0;
        
        [self refresh:nil];
    }
    return self;
}

- (void)dealloc {
    [outlineView setDelegate:nil];
    [outlineView setDataSource:nil];
    [tokenField setDelegate:nil];
}

- (NSString *)windowNibName { return @"NotesWindow"; }

- (void)windowWillClose:(NSNotification *)notification {
    [ownerController commitEditing];
    [ownerController setContent:nil];
}

- (void)windowDidLoad {
    [self setWindowFrameAutosaveNameOrCascade:@"NotesWindow"];
    
    if (@available(macOS 11.0, *))
        [[self window] setSubtitle:NSLocalizedString(@"Notes", @"Partial window title")];
    
    [splitView setAutosaveName:BDSKNotesWindowAutosaveName];
    if ([NSString isEmptyString:[[self window] frameAutosaveName]]) {
        // Only autosave the frames when the window's autosavename is set to avoid inconsistencies
        [splitView setAutosaveName:nil];
    }
    
    [outlineView sizeToFit];
    
    [outlineView setDraggingSourceOperationMask:NSDragOperationEvery forLocal:YES];
    [outlineView setDraggingSourceOperationMask:NSDragOperationCopy forLocal:NO];
    
    [outlineView setStronglyReferencesItems:YES];
    
    [tokenField setTokenizingCharacterSet:[NSCharacterSet whitespaceCharacterSet]];
}

- (NSString *)windowTitleForDocumentDisplayName:(NSString *)displayName{
    if (@available(macOS 11.0, *))
        return [url lastPathComponent];
    else
        return [NSString stringWithFormat:@"%@ %@ %@", [url lastPathComponent], [NSString emdashString], NSLocalizedString(@"Notes", @"Partial window title")];
}

- (void)synchronizeWindowTitleWithDocumentName {
    [super synchronizeWindowTitleWithDocumentName];
    // replace the proxy icon with the url
    [[self window] setRepresentedURL:url];
}

- (void)reloadNotes {
    [notes removeAllObjects];
    CGFloat rowHeight = [[NSFont systemFontOfSize:12.0] defaultViewLineHeight] + 2.0;
    for (NSDictionary *dict in [url SkimNotes]) {
        NSMutableDictionary *note = [dict mutableCopy];
        
        [note setObject:[NSNumber numberWithDouble:rowHeight] forKey:ROWHEIGHT_KEY];
        if ([[dict valueForKey:TYPE_KEY] isEqualToString:@"Note"])
            [note setObject:[NSMutableDictionary dictionaryWithObjectsAndKeys:[NSNumber numberWithDouble:85.0], ROWHEIGHT_KEY, [[dict valueForKey:TEXT_KEY] attributedStringByAddingControlTextColorAttribute], CONTENTS_KEY, nil] forKey:CHILD_KEY];
        NSNumber *pageNumber = [note valueForKey:PAGEINDEX_KEY];
        if (pageNumber)
            [note setObject:[NSString stringWithFormat:@"%ld", (long)[pageNumber integerValue] + 1] forKey:PAGE_KEY];
        
        [notes addObject:note];
    }
    
    [notes sortUsingDescriptors:@[[[NSSortDescriptor alloc] initWithKey:PAGE_KEY ascending:YES]]];
    
    [outlineView reloadData];
}

#pragma mark Actions

- (IBAction)refresh:(id)sender {
    [self reloadNotes];
    [self setTags:[url openMetaTags]];
    [self setRating:[url openMetaRating]];
}

- (IBAction)openInSkim:(id)sender {
    [[NSWorkspace sharedWorkspace] openURLs:@[url] withAppBundleIdentifier:@"net.sourceforge.skim-app.skim" options:NSWorkspaceLaunchDefault additionalEventParamDescriptor:nil launchIdentifiers:NULL];
}

#pragma mark NSOutlineView datasource and delegate methods

- (NSInteger)outlineView:(NSOutlineView *)ov numberOfChildrenOfItem:(id)item {
    if (item == nil)
        return [notes count];
    else if ([item valueForKey:CHILD_KEY] != nil)
        return 1;
    return 0;
}

- (BOOL)outlineView:(NSOutlineView *)ov isItemExpandable:(id)item {
    return [item valueForKey:CHILD_KEY] != nil;
}

- (id)outlineView:(NSOutlineView *)ov child:(NSInteger)idx ofItem:(id)item {
    if (item == nil) {
        return [notes objectAtIndex:idx];
    } else {
        return [item valueForKey:CHILD_KEY];
    }
}

- (id)outlineView:(NSOutlineView *)ov objectValueForTableColumn:(NSTableColumn *)tableColumn byItem:(id)item {
    return item;
}

- (NSView *)outlineView:(NSOutlineView *)ov viewForTableColumn:(NSTableColumn *)tableColumn item:(id)item {
    if ([item objectForKey:TYPE_KEY] || tableColumn == [ov outlineTableColumn])
        return [ov makeViewWithIdentifier:[tableColumn identifier] owner:self];
    return nil;
}

- (CGFloat)outlineView:(NSOutlineView *)ov heightOfRowByItem:(id)item {
    NSNumber *heightNumber = [item valueForKey:ROWHEIGHT_KEY];
    return heightNumber ? [heightNumber doubleValue] : [ov rowHeight];
}

- (void)outlineView:(NSOutlineView *)ov setHeightOfRow:(NSInteger)newHeight byItem:(id)item {
    [item setObject:[NSNumber numberWithDouble:newHeight] forKey:ROWHEIGHT_KEY];
}

- (BOOL)outlineView:(NSOutlineView *)tv writeItems:(NSArray *)items toPasteboard:(NSPasteboard *)pboard {
    id lastItem = nil;
    NSMutableString *string = [NSMutableString string];
    
    for (id item in items) {
        if ([lastItem objectForKey:CHILD_KEY] == item)
            continue;
        lastItem = item;
        NSString *contents = [item valueForKey:TYPE_KEY] ? [item valueForKey:CONTENTS_KEY] : [[item valueForKey:CONTENTS_KEY] string];
        
        if ([contents length]) {
            if ([string length])
                [string appendString:@"\n\n"];
            [string appendString:contents];
            contents = [[item valueForKey:TEXT_KEY] string];
            if ([contents length]) {
                [string appendString:@"\n\n"];
                [string appendString:contents];
            }
        }
    }
    
    [pboard clearContents];
    [pboard writeObjects:@[string]];
    
    return YES;
}

#pragma mark NSTokenField deldegate methods

- (BOOL)tokenField:(NSTokenField *)tokenField writeRepresentedObjects:(NSArray *)objects toPasteboard:(NSPasteboard *)pboard {
    if (objects) {
        [pboard clearContents];
        [pboard writeObjects:@[[objects componentsJoinedByString:@" "]]];
        return YES;
    }
    return NO;
}

#pragma mark NSSplitView deldegate methods

- (BOOL)splitView:(NSSplitView *)sender canCollapseSubview:(NSView *)subview {
    return [subview isEqual:tokenField];
}

- (BOOL)splitView:(NSSplitView *)sender doubleClickedOnDividerAtIndex:(NSInteger)dividerIndex {
    CGFloat position = [sender maxPossiblePositionOfDividerAtIndex:0];
    if ([sender isSubviewCollapsed:tokenField])
        position -= [tokenField fittingSize].height;
    [sender setPosition:position ofDividerAtIndex:0];
    return NO;
}

- (BOOL)splitView:(NSSplitView *)sender shouldCollapseSubview:(NSView *)subview forDoubleClickOnDividerAtIndex:(NSInteger)dividerIndex {
    return [subview isEqual:tokenField];
}

#pragma mark Touch Bar

- (NSTouchBar *)makeTouchBar {
    NSTouchBar *touchBar = [[NSTouchBar alloc] init];
    [touchBar setDelegate:self];
    [touchBar setDefaultItemIdentifiers:@[BDSKTouchBarItemIdentifierButtons]];
    return touchBar;
}

- (NSTouchBarItem *)touchBar:(NSTouchBar *)aTouchBar makeItemForIdentifier:(NSString *)identifier {
    NSCustomTouchBarItem *item = nil;
    if ([identifier isEqualToString:BDSKTouchBarItemIdentifierButtons]) {
        item = [[NSCustomTouchBarItem alloc] initWithIdentifier:identifier];
        [(NSCustomTouchBarItem *)item setViewController:[[BDSKTouchBarButtonGroup alloc] initByReferencingButtons:@[refreshButton, openInSkimButton]]];
    }
    return item;
}

#pragma mark Images

+ (void)makeNoteTypeImages {
    {
        static NSImage *image = nil;
        image = [[NSImage alloc] initBitmapWithSize:NSMakeSize(17.0, 16.0) drawingHandler:^(NSRect rect){
            [[NSColor blackColor] setStroke];
            NSBezierPath *path = [NSBezierPath bezierPath];
            [path moveToPoint:NSMakePoint(10.0, 4.5)];
            [path appendBezierPathWithArcFromPoint:NSMakePoint(14.5, 4.5) toPoint:NSMakePoint(14.5, 13.5) radius:4.5];
            [path halfEllipseFromPoint:NSMakePoint(8.0, 13.5) toPoint:NSMakePoint(1.5, 9.0)];
            [path appendBezierPathWithArcFromPoint:NSMakePoint(1.5, 4.5) toPoint:NSMakePoint(14.5, 4.5) radius:4.5];
            [path lineToPoint:NSMakePoint(6.5, 2.5)];
            [path closePath];
            [path stroke];
            [[NSColor colorWithGenericGamma22White:0.0 alpha:0.333] setStroke];
            path = [NSBezierPath bezierPath];
            [path moveToPoint:NSMakePoint(6.0, 9.5)];
            [path lineToPoint:NSMakePoint(10.0, 9.5)];
            [path moveToPoint:NSMakePoint(6.0, 8.5)];
            [path lineToPoint:NSMakePoint(9.0, 8.5)];
            [path stroke];
        }];
        [image setTemplate:YES];
        [image setName:@"Note"];
    }
    {
        static NSImage *image = nil;
        image = [[NSImage alloc] initBitmapWithSize:NSMakeSize(17.0, 16.0) drawingHandler:^(NSRect rect){
            [[NSColor colorWithGenericGamma22White:0.0 alpha:0.75] setFill];
            NSBezierPath *path = [NSBezierPath bezierPath];
            [path moveToPoint:NSMakePoint(3.0, 3.0)];
            [path lineToPoint:NSMakePoint(7.0, 4.5)];
            [path halfEllipseFromPoint:NSMakePoint(6.25, 6.25) toPoint:NSMakePoint(4.5, 7.0)];
            [path closePath];
            [path moveToPoint:NSMakePoint(14.0, 11.0)];
            [path halfEllipseFromPoint:NSMakePoint(13.1, 13.1) toPoint:NSMakePoint(11.0, 14.0)];
            [path lineToPoint:NSMakePoint(5.0, 8.0)];
            [path halfEllipseFromPoint:NSMakePoint(7.1, 7.1) toPoint:NSMakePoint(8.0, 5.0)];
            [path closePath];
            [path fill];
        }];
        [image setTemplate:YES];
        [image setName:@"FreeText"];
    }
    {
        static NSImage *image = nil;
        image = [[NSImage alloc] initBitmapWithSize:NSMakeSize(17.0, 16.0) drawingHandler:^(NSRect rect){
            [[NSColor blackColor] setStroke];
            NSBezierPath *path = [NSBezierPath bezierPathWithOvalInRect:NSMakeRect(2.5, 2.5, 12.0, 11.0)];
            [path stroke];
        }];
        [image setTemplate:YES];
        [image setName:@"Circle"];
    }
    {
        static NSImage *image = nil;
        image = [[NSImage alloc] initBitmapWithSize:NSMakeSize(15.0, 16.0) drawingHandler:^(NSRect rect){
            [[NSColor blackColor] setStroke];
            NSBezierPath *path = [NSBezierPath bezierPathWithRect:NSMakeRect(2.5, 2.5, 12.0, 11.0)];
            [path stroke];
        }];
        [image setTemplate:YES];
        [image setName:@"Square"];
    }
    {
        static NSImage *image = nil;
        image = [[NSImage alloc] initBitmapWithSize:NSMakeSize(17.0, 16.0) drawingHandler:^(NSRect rect){
            NSFont *font = [NSFont fontWithName:@"Helvetica" size:14.0] ?: [NSFont systemFontOfSize:14.0];
            NSGlyph glyph = [font glyphWithName:@"H"];
            [[NSColor colorWithGenericGamma22White:0.0 alpha:0.25] setFill];
            NSBezierPath *path = [NSBezierPath bezierPathWithRect:NSMakeRect(1.0, 0.0, 15.0, 16.0)];
            [path fill];
            [[NSColor colorWithGenericGamma22White:0.0 alpha:0.75] setFill];
            path = [NSBezierPath bezierPath];
            [path moveToPoint:NSMakePoint(8.5 - NSMidX([font boundingRectForGlyph:glyph]), 3.0)];
            [path appendBezierPathWithGlyph:glyph inFont:font];
            [path fill];
        }];
        [image setTemplate:YES];
        [image setName:@"Highlight"];
    }
    {
        static NSImage *image = nil;
        image = [[NSImage alloc] initBitmapWithSize:NSMakeSize(17.0, 16.0) drawingHandler:^(NSRect rect){
            NSFont *font = [NSFont fontWithName:@"Helvetica" size:14.0] ?: [NSFont systemFontOfSize:14.0];
            NSGlyph glyph = [font glyphWithName:@"U"];
            [[NSColor colorWithGenericGamma22White:0.0 alpha:0.75] setFill];
            NSBezierPath *path = [NSBezierPath bezierPath];
            [path moveToPoint:NSMakePoint(8.5 - NSMidX([font boundingRectForGlyph:glyph]), 4.0)];
            [path appendBezierPathWithGlyph:glyph inFont:font];
            [path fill];
            [[NSColor blackColor] setStroke];
            path = [NSBezierPath bezierPath];
            [path moveToPoint:NSMakePoint(0.0, 2.5)];
            [path lineToPoint:NSMakePoint(17.0, 2.5)];
            [path stroke];
        }];
        [image setTemplate:YES];
        [image setName:@"Underline"];
    }
    {
        static NSImage *image = nil;
        image = [[NSImage alloc] initBitmapWithSize:NSMakeSize(17.0, 16.0) drawingHandler:^(NSRect rect){
            NSFont *font = [NSFont fontWithName:@"Helvetica" size:14.0] ?: [NSFont systemFontOfSize:14.0];
            NSGlyph glyph = [font glyphWithName:@"S"];
            [[NSColor colorWithGenericGamma22White:0.0 alpha:0.75] setFill];
            NSBezierPath *path = [NSBezierPath bezierPath];
            [path moveToPoint:NSMakePoint(8.5 - NSMidX([font boundingRectForGlyph:glyph]), 3.0)];
            [path appendBezierPathWithGlyph:glyph inFont:font];
            [path fill];
            [[NSColor blackColor] setStroke];
            path = [NSBezierPath bezierPath];
            [path moveToPoint:NSMakePoint(0.0, 7.5)];
            [path lineToPoint:NSMakePoint(17.0, 7.5)];
            [path stroke];
        }];
        [image setTemplate:YES];
        [image setName:@"StrikeOut"];
    }
    {
        static NSImage *image = nil;
        image = [[NSImage alloc] initBitmapWithSize:NSMakeSize(17.0, 16.0) drawingHandler:^(NSRect rect){
            [[NSColor blackColor] setFill];
            NSBezierPath *path = [NSBezierPath bezierPath];
            [path moveToPoint:NSMakePoint(1.0, 8.0)];
            [path lineToPoint:NSMakePoint(13.0, 8.0)];
            [path lineToPoint:NSMakePoint(13.0, 5.5)];
            [path lineToPoint:NSMakePoint(16.5, 8.5)];
            [path lineToPoint:NSMakePoint(13.0, 11.5)];
            [path lineToPoint:NSMakePoint(13.0, 9.0)];
            [path lineToPoint:NSMakePoint(1.0, 9.0)];
            [path closePath];
            [path fill];
        }];
        [image setTemplate:YES];
        [image setName:@"Line"];
    }
    {
        static NSImage *image = nil;
        image = [[NSImage alloc] initBitmapWithSize:NSMakeSize(17.0, 16.0) drawingHandler:^(NSRect rect){
            [[NSColor blackColor] setStroke];
            NSBezierPath *path = [NSBezierPath bezierPath];
            [path moveToPoint:NSMakePoint(2.0, 7.0)];
            [path curveToPoint:NSMakePoint(8.5, 8.0) controlPoint1:NSMakePoint(8.0, 3.0) controlPoint2:NSMakePoint(11.0, 3.0)];
            [path curveToPoint:NSMakePoint(15.0, 9.0) controlPoint1:NSMakePoint(6.0, 13.0) controlPoint2:NSMakePoint(9.0, 13.0)];
            [path stroke];
        }];
        [image setTemplate:YES];
        [image setName:@"Ink"];
    }
    {
        static NSImage *image = nil;
        image = [[NSImage alloc] initBitmapWithSize:NSMakeSize(17.0, 16.0) drawingHandler:^(NSRect rect){
            [NSBezierPath strokeRect:NSMakeRect(0.5, 0.5, 16.0, 10.0)];
            [[NSColor colorWithGenericGamma22White:0.0 alpha:0.75] setFill];
            [[NSGraphicsContext currentContext] setCompositingOperation:NSCompositingOperationCopy];
            [[NSColor colorWithGenericGamma22White:0.0 alpha:0.75] setFill];
            NSBezierPath *path = [NSBezierPath bezierPath];
            [path moveToPoint:NSMakePoint(3.0, 3.0)];
            [path lineToPoint:NSMakePoint(7.0, 4.5)];
            [path halfEllipseFromPoint:NSMakePoint(6.25, 6.25) toPoint:NSMakePoint(4.5, 7.0)];
            [path closePath];
            [path moveToPoint:NSMakePoint(14.0, 11.0)];
            [path halfEllipseFromPoint:NSMakePoint(13.1, 13.1) toPoint:NSMakePoint(11.0, 14.0)];
            [path lineToPoint:NSMakePoint(5.0, 8.0)];
            [path halfEllipseFromPoint:NSMakePoint(7.1, 7.1) toPoint:NSMakePoint(8.0, 5.0)];
            [path closePath];
            [path fill];
        }];
        [image setTemplate:YES];
        [image setName:@"Widget"];
    }
}

@end

#pragma mark -

@implementation BDSKImageFromNameTransformer

+ (Class)transformedValueClass {
    return [NSImage class];
}

+ (BOOL)allowsReverseTransformation {
    return NO;
}

- (id)transformedValue:(id)name {
    return name ? [NSImage imageNamed:name] : nil;
}

@end
