// BDSKMainTableView.m

/*
 This software is Copyright (c) 2002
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

#import "BDSKMainTableView.h"
#import "BDSKStringConstants.h"
#import "BibDocument.h"
#import "BibDocument_Actions.h"
#import "BDSKTypeSelectHelper.h"
#import "NSTableView_BDSKExtensions.h"
#import "NSString_BDSKExtensions.h"
#import "BDSKFieldSheetController.h"
#import "BDSKTypeManager.h"
#import "NSBezierPath_BDSKExtensions.h"
#import "BDSKLevelIndicatorCell.h"
#import <QuartzCore/QuartzCore.h>
#import "NSImage_BDSKExtensions.h"
#import "NSParagraphStyle_BDSKExtensions.h"
#import "NSMenu_BDSKExtensions.h"
#import "NSArray_BDSKExtensions.h"
#import "NSWindowController_BDSKExtensions.h"
#import "NSGeometry_BDSKExtensions.h"


@interface BDSKMainTableView ()

- (NSImage *)headerImageForField:(NSString *)field;
- (NSString *)headerTitleForField:(NSString *)field;
- (void)updateTableColumnDefaults;
- (void)columnsMenuSelectTableColumn:(id)sender;
- (void)columnsMenuAddTableColumn:(id)sender;
- (void)updateColumnsMenu;
- (void)tableColumnDidMove:(NSNotification *)note;
- (void)autosizeColumn:(id)sender;
- (void)autosizeAllColumns:(id)sender;
@end

@implementation BDSKMainTableView

@synthesize lastMouseDownRow, lastMouseDownColumn;
@dynamic columnsMenu, tableColumnIdentifiers, canAlternateDelete, canAlternateCut, delegate, dataSource;

+ (BOOL)shouldQueueTypeSelectHelper { return YES; }

- (void)commonInit{
    lastMouseDownRow = -1;
    lastMouseDownColumn = -1;
    
    [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(tableColumnDidMove:) name:NSTableViewColumnDidMoveNotification object:self];
}

- (instancetype)initWithCoder:(NSCoder *)decoder {
    self = [super initWithCoder:decoder];
    if (self) {
        [self commonInit];
    }
    return self;
}

- (instancetype)initWithFrame:(NSRect)frameRect {
    self = [super initWithFrame:frameRect];
    if (self) {
        [self commonInit];
    }
    return self;
}

- (void)awakeFromNib {
    [super awakeFromNib];
    // Setting up the main table without auto layout always leads to problems
    // no idea why, IB is unable to deal with scroll views
    [self setTranslatesAutoresizingMaskIntoConstraints:YES];
}

- (void)mouseDown:(NSEvent *)theEvent {
    NSPoint point = [self convertPoint:[theEvent locationInWindow] fromView:nil];
    lastMouseDownRow = [self rowAtPoint:point];
    lastMouseDownColumn = [self columnAtPoint:point];
    [super mouseDown:theEvent];
}

- (BOOL)canAlternateDelete {
    if ([self numberOfClickedOrSelectedRows] == 0 || [[self dataSource] respondsToSelector:@selector(tableView:alternateDeleteRowsWithIndexes:)] == NO)
        return NO;
    else if ([[self dataSource] respondsToSelector:@selector(tableView:canAlternateDeleteRowsWithIndexes:)])
        return [[self dataSource] tableView:self canAlternateDeleteRowsWithIndexes:[self clickedOrSelectedRowIndexes]];
    else
        return YES;
}

- (void)alternateDelete:(id)sender {
    if ([self canAlternateDelete])
        [[self dataSource] tableView:self alternateDeleteRowsWithIndexes:[self clickedOrSelectedRowIndexes]];
    else
        NSBeep();
}

- (BOOL)canAlternateCut {
    return [self canAlternateDelete] && [self canCopy];
}

- (void)alternateCut:(id)sender {
    if ([self canAlternateCut] && [[self dataSource] tableView:self writeRowsWithIndexes:[self clickedOrSelectedRowIndexes] toPasteboard:[NSPasteboard generalPasteboard]])
        [self alternateDelete:sender];
    else
        NSBeep();
}

#pragma mark TableColumn setup

- (BDSKColumnType)columnTypeForField:(NSString *)colName {
    BDSKColumnType type = 0;
    if([colName isURLField] || [self cellImageForField:colName])
        type = BDSKColumnTypeImage;
    else if([colName isEqualToString:BDSKLocalFileString] || [colName isEqualToString:BDSKRemoteURLString])
        type = BDSKColumnTypeLinkedFile;
    else if([colName isRatingField])
        type = BDSKColumnTypeRating;
    else if([colName isBooleanField])
        type = BDSKColumnTypeBoolean;
    else if([colName isTriStateField])
        type = BDSKColumnTypeTriState;
    else if ([colName isEqualToString:BDSKCrossrefString]) 
        type = BDSKColumnTypeCrossref;
    else if ([colName isEqualToString:BDSKImportOrderString])
        type = BDSKColumnTypeImportOrder;
    else if ([colName isEqualToString:BDSKRelevanceString])
        type = BDSKColumnTypeRelevance;
    else if ([colName isEqualToString:BDSKColorString] || [colName isEqualToString:BDSKColorLabelString])
        type = BDSKColumnTypeColor;
    else
        type = BDSKColumnTypeText;
    return type;
}

- (NSTableCellView *)makeViewForTableColumn:(NSTableColumn *)tableColumn owner:(id)owner {
    // these correspond to the identifiers of the table cell views in the NIB
    static NSString *columnTypeIdentifiers[] = {
        @"text",
        @"image",
        @"linkedFile",
        @"rating",
        @"boolean",
        @"triState",
        @"crossref",
        @"importOrder",
        @"relevance",
        @"color"
    };
    BDSKColumnType columnType = [tableColumn respondsToSelector:@selector(columnType)] ? [(BDSKTableColumn *)tableColumn columnType] : BDSKColumnTypeText;
    return [self makeViewWithIdentifier:columnTypeIdentifiers[columnType] owner:owner];
}

- (NSTableColumn *)newConfiguredTableColumnForField:(NSString *)identifier {
    BDSKTableColumn *tc = [[BDSKTableColumn alloc] initWithIdentifier:identifier];
    BDSKColumnType columnType = [self columnTypeForField:identifier];
    
    [tc setResizingMask:(NSTableColumnAutoresizingMask | NSTableColumnUserResizingMask)];
    [tc setEditable:NO];
    [tc setMinWidth:16.0];
    [tc setMaxWidth:1000.0];
    [tc setColumnType:columnType];
    
    NSTableHeaderCell *headerCell = [tc headerCell];
    NSImage *image = [self headerImageForField:identifier];
    [headerCell setStringValue:[self headerTitleForField:identifier]];
    if (image) {
        [headerCell setImage:image];
        [tc setHeaderToolTip:identifier];
    } else if ([[headerCell stringValue] length] < 2) {
        [tc setHeaderToolTip:identifier];
    }

    if (columnType == BDSKColumnTypeImage) {
        [tc setWidth:fmax(16.0, fmax([self rowHeight], ceil([headerCell cellSize].width)))];
    } else if (columnType == BDSKColumnTypeText || columnType == BDSKColumnTypeRelevance) {
        [tc setWidth:fmax(100.0, ceil([headerCell cellSize].width))];
    } else {
        NSTableCellView *view = [self makeViewForTableColumn:tc owner:[self delegate]];
        if (columnType == BDSKColumnTypeLinkedFile)
            [[view textField] setObjectValue:[NSString stringWithFormat:NSLocalizedString(@"%ld items", @""), 2L]];
        [tc setWidth:fmax(16.0, fmax([view fittingSize].width, ceil([headerCell cellSize].width)))];
    }

    return tc;
}

- (void)setupTableColumnsWithIdentifiers:(NSArray *)identifiers {
    NSDictionary *defaultTableColumnWidths = nil;
    if ([[self delegate] respondsToSelector:@selector(defaultColumnWidthsForTableView:)])
        defaultTableColumnWidths = [[self delegate] defaultColumnWidthsForTableView:self];
    
    while ([self numberOfColumns] > 0)
        [self removeTableColumn:[[self tableColumns] objectAtIndex:0]];
	
	for (NSString *identifier in identifiers) {
		NSTableColumn *tc = [self newConfiguredTableColumnForField:identifier];
        NSNumber *tcWidth;
        
        if ([identifier isEqualToString:BDSKImportOrderString] == NO &&
            (tcWidth = [defaultTableColumnWidths objectForKey:identifier]))
            [tc setWidth:[tcWidth doubleValue]];
		
		[self addTableColumn:tc];
	}
    
    [self updateColumnsMenu];
}

- (void)updateTableColumnTypes {
    NSMutableIndexSet *columnIndexes = [NSMutableIndexSet indexSet];
    NSInteger column = 0;
    for (BDSKTableColumn *tc in [self tableColumns]) {
        BDSKColumnType columnType = [self columnTypeForField:[tc identifier]];
        if ([tc columnType] != columnType) {
            [tc setColumnType:columnType];
            [columnIndexes addIndex:column];
        }
        column++;
    }
    if ([columnIndexes count]) {
        NSIndexSet *rowIndexes = [NSIndexSet indexSetWithIndexesInRange:NSMakeRange(0, [self numberOfRows])];
        [self reloadDataForRowIndexes:rowIndexes columnIndexes:columnIndexes];
    }
}

- (void)addTableColumnWithIdentifier:(NSString *)identifier {
    // we don't want duplicate columns, so don't add when it's already present
    if ([self tableColumnWithIdentifier:identifier] == nil) {
        NSTableColumn *tc = [self newConfiguredTableColumnForField:identifier];
        NSNumber *tcWidth;
        
        if ([identifier isEqualToString:BDSKImportOrderString] == NO &&
            [[self delegate] respondsToSelector:@selector(defaultColumnWidthsForTableView:)] &&
            (tcWidth = [[[self delegate] defaultColumnWidthsForTableView:self] objectForKey:identifier]))
            [tc setWidth:[tcWidth doubleValue]];
        
        [self addTableColumn:tc];
    }
    
    // Import Order and Relevance columns should be inserted as the first column
    if ([identifier isEqualToString:BDSKImportOrderString] || [identifier isEqualToString:BDSKRelevanceString]) {
        NSInteger i = [self columnWithIdentifier:identifier];
        if (i > 0) {
            ignoreMovedColumn = YES;
            [self moveColumn:i toColumn:0];
            ignoreMovedColumn = NO;
        }
    }
    
    [self updateColumnsMenu];
}

- (void)removeTableColumnWithIdentifier:(NSString *)identifier {
    NSTableColumn *tc = [self tableColumnWithIdentifier:identifier];
    if (tc) {
        [self removeTableColumn:tc];
        [self updateColumnsMenu];
    }
}

- (NSMenu *)columnsMenu{
    NSMenu *menu = [[[self headerView] menu] copy];
    if(menu == nil){
        [self updateColumnsMenu];
        menu = [[[self headerView] menu] copy];
    }
    [menu removeItem:[menu itemWithAction:@selector(autosizeColumn:)]];
    return menu;
}

- (NSImage *)cellImageForField:(NSString *)field {
    static NSDictionary *cellImageCache = nil;
    
    if (cellImageCache == nil) {
        NSImage *text = [[NSWorkspace sharedWorkspace] iconForFileType:NSFileTypeForHFSTypeCode(kClippingTextTypeIcon)];
        [text setAccessibilityDescription:NSLocalizedString(@"text", @"Accessibility description")];
        NSMutableDictionary *tmpDict = [[NSMutableDictionary alloc] initWithObjectsAndKeys:text, BDSKAbstractString, text, BDSKAnnoteString, text, BDSKRssDescriptionString, nil];
        NSDictionary *imagePaths = [[NSUserDefaults standardUserDefaults] objectForKey:BDSKTableCellImagesKey];
        [imagePaths enumerateKeysAndObjectsUsingBlock:^(NSString *key, NSString *imagePath, BOOL *stop){
            if ([imagePath isKindOfClass:[NSString class]]) {
                NSImage *image;
                if ([imagePath isEqualToString:@""]) {
                    [tmpDict removeObjectForKey:key];
                } else if ([[NSFileManager defaultManager] fileExistsAtPath:imagePath] &&
                    (image = [[NSImage alloc] initWithContentsOfFile:imagePath])) {
                    if ([[[imagePath lastPathComponent] stringByDeletingPathExtension] hasSuffix:@"Template"])
                        [image setTemplate:YES];
                    [tmpDict setObject:image forKey:key];
                }
            }
        }];
        cellImageCache = [tmpDict copy];
    }
    
    return [cellImageCache objectForKey:field];
}

#pragma mark Convenience methods

- (NSArray *)tableColumnIdentifiers { return [[self tableColumns] valueForKey:@"identifier"]; }

// copied from -[NSTableView (OAExtensions) scrollSelectedRowsToVisibility:]
- (void)scrollRowToCenter:(NSUInteger)row;
{
    NSRect rowRect = [self rectOfRow:row];
    
    if (NSEqualRects(rowRect, NSZeroRect))
        return;
    
    NSRect visibleRect;
    CGFloat heightDifference;
    
    visibleRect = [self visibleRect];
    
    // don't change the scroll position if it's already in view, since that would be unexpected
    if (NSContainsRect(visibleRect, rowRect))
        return;
    
    heightDifference = NSHeight(visibleRect) - NSHeight(rowRect);
    if (heightDifference > 0) {
        // scroll to a rect equal in height to the visible rect but centered on the selected rect
        rowRect = NSInsetRect(rowRect, 0.0, -(heightDifference / 2.0));
    } else {
        // force the top of the selectionRect to the top of the view
        rowRect.size.height = NSHeight(visibleRect);
    }
    [self scrollRectToVisible:rowRect];
}

#pragma mark Private

- (NSImage *)headerImageForField:(NSString *)field {
	static NSDictionary *headerImageCache = nil;
	
	if (headerImageCache == nil) {
        CGFloat width = 13.0;
        if (@available(macOS 11.0, *))
            width = 16.0;
        NSSize size = NSMakeSize(width, width);
        CGFloat x = (width - 1.0) / 3.0;

        NSAffineTransform *t = [NSAffineTransform transform];
        [t rotateByDegrees:-45.0];
        [t scaleBy:width / 16.0];
        NSBezierPath *path = [NSBezierPath bezierPath];
        [path moveToPoint:NSMakePoint(3.0, 15.0)];
        [path appendBezierPathWithArcWithCenter:NSMakePoint(0.0, 6.0) radius:3.0 startAngle:0.0 endAngle:180.0 clockwise:YES];
        [path appendBezierPathWithArcWithCenter:NSMakePoint(-1.0, 17.0) radius:2.0 startAngle:180.0 endAngle:0.0 clockwise:YES];
        [path appendBezierPathWithArcWithCenter:NSMakePoint(0.0, 8.0) radius:1.0 startAngle:0.0 endAngle:180.0 clockwise:YES];
        [path lineToPoint:NSMakePoint(-1.0, 15.0)];
        [path transformUsingAffineTransform:t];
        NSImage *paperclip = [[NSImage alloc] initBitmapWithSize:size drawingHandler:^(NSRect rect){
            [path stroke];
        }];
        [paperclip setTemplate:YES];
        
        NSImage *url = [[NSImage alloc] initBitmapWithSize:size drawingHandler:^(NSRect rect){
            [[[NSWorkspace sharedWorkspace] iconForFileType:NSFileTypeForHFSTypeCode(kGenericURLIcon)] drawInRect:rect];
        }];
        
        NSImage *color = [[NSImage alloc] initBitmapWithSize:size drawingHandler:^(NSRect rect){
            [[NSImage imageNamed:NSImageNameColorPanel] drawInRect:rect];
        }];
        
        NSImage *crossref = [[NSImage alloc] initBitmapWithSize:size drawingHandler:^(NSRect rect){
            [[NSImage imageNamed:NSImageNameFollowLinkFreestandingTemplate] drawInRect:rect];
        }];
        [crossref setTemplate:YES];
        
        path = [NSBezierPath bezierPath];
        [path moveToPoint:NSMakePoint(x - 1.0, width)];
        [path lineToPoint:NSMakePoint(width - x + 1.0, width)];
        [path lineToPoint:NSMakePoint(width - x + 1.0, 0.5 * width + 0.5)];
        [path lineToPoint:NSMakePoint(width, 0.5 * width + 0.5)];
        [path lineToPoint:NSMakePoint(0.5 * width, 0.5)];
        [path lineToPoint:NSMakePoint(0.0, 0.5 * width + 0.5)];
        [path lineToPoint:NSMakePoint(x - 1.0, 0.5 * width + 0.5)];
        [path closePath];
        NSImage *import = [[NSImage alloc] initBitmapWithSize:size drawingHandler:^(NSRect rect){
            [path fill];
        }];
        [import setTemplate:YES];
        
        path = [NSBezierPath bezierPath];
        [path moveToPoint:NSMakePoint(2.5, 2.5)];
        [path lineToPoint:NSMakePoint(2.5, 1.5)];
        [path lineToPoint:NSMakePoint(width - 2.5, 1.5)];
        [path lineToPoint:NSMakePoint(width - 2.5, 2.0 * x + 1.0)];
        [path lineToPoint:NSMakePoint(2.0 * x, width - 1.5)];
        [path lineToPoint:NSMakePoint(2.5, width - 1.5)];
        [path closePath];
        [path moveToPoint:NSMakePoint(width - 2.5, 2.0 * x + 0.5)];
        [path lineToPoint:NSMakePoint(2.0 * x - 0.5, 2.0 * x + 0.5)];
        [path lineToPoint:NSMakePoint(2.0 * x - 0.5, width - 1.5)];
        NSImage *file = [[NSImage alloc] initBitmapWithSize:size drawingHandler:^(NSRect rect){
            [path stroke];
        }];
        [file setTemplate:YES];
        
        path = [NSBezierPath bezierPath];
        [path moveToPoint:NSMakePoint(1.5, 2.5)];
        [path appendBezierPathWithArcFromPoint:NSMakePoint(1.5, 1.5) toPoint:NSMakePoint(width - 1.5, 1.5) radius:1.0];
        [path appendBezierPathWithArcFromPoint:NSMakePoint(width - 1.5, 1.5) toPoint:NSMakePoint(width - 1.5, 2.0 * x + 0.5) radius:1.0];
        [path lineToPoint:NSMakePoint(width - 1.5, 2.0 * x + 1.0)];
        [path lineToPoint:NSMakePoint(2.0 * x + 1.0, width - 1.5)];
        [path appendBezierPathWithArcFromPoint:NSMakePoint(1.5, width - 1.5) toPoint:NSMakePoint(1.5, 1.5) radius:1.0];
        [path closePath];
        [path moveToPoint:NSMakePoint(width - 1.5, 2.0 * x + 0.5)];
        [path appendBezierPathWithArcFromPoint:NSMakePoint(2.0 * x + 0.5, 2.0 * x + 0.5) toPoint:NSMakePoint(2.0 * x + 0.5, width - 1.5) radius:1.0];
        [path lineToPoint:NSMakePoint(2.0 * x + 0.5, width - 1.5)];
        [path moveToPoint:NSMakePoint(4.0, x + 3.5)];
        [path lineToPoint:NSMakePoint(width - 4.0, x + 3.5)];
        [path moveToPoint:NSMakePoint(4.0, x + 1.5)];
        [path lineToPoint:NSMakePoint(width - 4.0, x + 1.5)];
        [path moveToPoint:NSMakePoint(4.0, x - 0.5)];
        [path lineToPoint:NSMakePoint(width - 4.0, x - 0.5)];
        NSImage *abstract = [[NSImage alloc] initBitmapWithSize:size drawingHandler:^(NSRect rect){
            [path stroke];
        }];
        [abstract setTemplate:YES];
        
        path = [NSBezierPath bezierPath];
        [path moveToPoint:NSMakePoint(x, x - 0.5)];
        [path lineToPoint:NSMakePoint(x, 1.5)];
        [path lineToPoint:NSMakePoint(2 * x - 2.0, x - 0.5)];
        [path appendBezierPathWithArcFromPoint:NSMakePoint(width - 1.5, x - 0.5) toPoint:NSMakePoint(width - 1.5, width - 1.5) radius:2.0];
        [path appendBezierPathWithArcFromPoint:NSMakePoint(width - 1.5, width - 1.5) toPoint:NSMakePoint(1.5, width - 1.5) radius:2.0];
        [path appendBezierPathWithArcFromPoint:NSMakePoint(1.5, width - 1.5) toPoint:NSMakePoint(1.5, x - 0.5) radius:2.0];
        [path appendBezierPathWithArcFromPoint:NSMakePoint(1.5, x - 0.5) toPoint:NSMakePoint(width - 1.5, x - 0.5) radius:2.0];
        [path closePath];
        [path moveToPoint:NSMakePoint(4.0, 2.0 * x + 1.5)];
        [path lineToPoint:NSMakePoint(width - 4.0, 2.0 * x + 1.5)];
        [path moveToPoint:NSMakePoint(4.0, 2.0 * x - 0.5)];
        [path lineToPoint:NSMakePoint(width - 4.0, 2.0 * x - 0.5)];
        [path moveToPoint:NSMakePoint(4.0, 2.0 * x - 2.5)];
        [path lineToPoint:NSMakePoint(width - 4.0, 2.0 * x - 2.5)];
        NSImage *annote = [[NSImage alloc] initBitmapWithSize:size drawingHandler:^(NSRect rect){
            [path stroke];
        }];
        [annote setTemplate:YES];
        
        path = [NSBezierPath bezierPathWithOvalInRect:NSMakeRect(x - 3.0, x - 3.0, x - 1.0, x - 1.0)];
        [path moveToPoint:NSMakePoint(2.0 * x, x - 3.0)];
        [path appendBezierPathWithArcWithCenter:NSMakePoint(x - 3.0, x - 3.0) radius:x + 3.0 startAngle:0.0 endAngle:90.0];
        [path appendBezierPathWithArcWithCenter:NSMakePoint(x - 3.0, x - 3.0) radius:x + 1.0 startAngle:90.0 endAngle:0.0 clockwise:YES];
        [path closePath];
        [path moveToPoint:NSMakePoint(2.0 * x + 4.0, x - 3.0)];
        [path appendBezierPathWithArcWithCenter:NSMakePoint(x - 3.0, x - 3.0) radius:x + 7.0 startAngle:0.0 endAngle:90.0];
        [path appendBezierPathWithArcWithCenter:NSMakePoint(x - 3.0, x - 3.0) radius:x + 5.0 startAngle:90.0 endAngle:0.0 clockwise:YES];
        NSImage *rss = [[NSImage alloc] initBitmapWithSize:size drawingHandler:^(NSRect rect){
            [path fill];
        }];
        [rss setTemplate:YES];
        
        NSImage *doi = [[NSImage alloc] initBitmapWithSize:size drawingHandler:^(NSRect rect){
            [[NSColor colorWithSRGBRed:1.0 green:0.7 blue:0.0 alpha:1.0] setFill];
            [NSBezierPath setDefaultLineWidth:0.3 * x];
            [[NSBezierPath bezierPathWithOvalInRect:NSMakeRect(0, 0, width, width)] fill];
            NSBezierPath *p = [NSBezierPath bezierPathWithOvalInRect:NSMakeRect(0.5 + 0.1 * x, 0.975 * x + 0.5, 0.9 * x, 1.05 * x)];
            [p appendBezierPathWithOvalInRect:NSMakeRect(0.5 + 0.4 * x, 1.275 * x + 0.5, 0.45 * x, 0.45 * x)];
            [p setWindingRule:NSEvenOddWindingRule];
            [[NSColor blackColor] set];
            [p fill];
            p = [NSBezierPath bezierPath];
            [p moveToPoint:NSMakePoint(x + 0.5, x + 0.5)];
            [p lineToPoint:NSMakePoint(x + 0.5, 2.5 * x + 0.5)];
            [p stroke];
            p = [NSBezierPath bezierPathWithOvalInRect:NSMakeRect(1.375 * x + 0.5, 1.125 * x + 0.5, 0.75 * x, 0.75 * x)];
            [p moveToPoint:NSMakePoint(2.5 * x + 0.5, x + 0.5)];
            [p lineToPoint:NSMakePoint(2.5 * x + 0.5, 2.0 * x + 0.5)];
            [[NSColor whiteColor] set];
            [p stroke];
            p = [NSBezierPath bezierPathWithOvalInRect:NSMakeRect(2.3 * x + 0.5, 2.1 * x + 0.5, 0.4 * x, 0.4 * x)];
            [p fill];
            [NSBezierPath setDefaultLineWidth:1.0];
        }];
        
        NSDictionary *attrs = @{NSFontAttributeName:[NSFont fontWithName:@"Helvetica" size:x + 1.0], NSForegroundColorAttributeName:[NSColor colorWithSRGBRed:0.0 green:0.471 blue:0.643 alpha:1.0]};
        NSArray *strings = @[@"Cite", @"Seer", @"X"];
        NSImage *citeseer = [[NSImage alloc] initBitmapWithSize:size drawingHandler:^(NSRect rect){
            NSRect r = NSMakeRect(1.0, width - x, width, x + 1.0);
            for (NSString *string in strings) {
                [[[NSAttributedString alloc] initWithString:string attributes:attrs] drawInRect:r];
                r.origin.y -= x;
            }
        }];
        
		NSMutableDictionary *tmpDict = [[NSMutableDictionary alloc] initWithObjectsAndKeys:file, BDSKLocalUrlString, paperclip, BDSKLocalFileString, url, BDSKRemoteURLString, crossref, BDSKCrossrefString, color, BDSKColorString, color, BDSKColorLabelString, import, BDSKImportOrderString, doi, BDSKDoiString, citeseer, BDSKCiteseerUrlString, abstract, BDSKAbstractString, annote, BDSKAnnoteString, rss, BDSKRssDescriptionString, nil];
        NSDictionary *imagePaths = [[NSUserDefaults standardUserDefaults] objectForKey:BDSKTableHeaderImagesKey];
        [imagePaths enumerateKeysAndObjectsUsingBlock:^(NSString *key, NSString *imagePath, BOOL *stop){
            if ([imagePath isKindOfClass:[NSString class]]) {
                NSImage *image;
                if ([imagePath isEqualToString:@""]) {
                    [tmpDict removeObjectForKey:key];
                } else if ([[NSFileManager defaultManager] fileExistsAtPath:imagePath] &&
                    (image = [[NSImage alloc] initWithContentsOfFile:imagePath])) {
                    if ([[[imagePath lastPathComponent] stringByDeletingPathExtension] hasSuffix:@"Template"])
                        [image setTemplate:YES];
                    [tmpDict setObject:image forKey:key];
                }
            }
        }];
        headerImageCache = [tmpDict copy];
	}
	
	return [headerImageCache objectForKey:field];
}

- (NSString *)headerTitleForField:(NSString *)field {
	static NSDictionary *headerTitleCache = nil;
	
	if (headerTitleCache == nil) {
        NSMutableDictionary *tmpDict = [[NSMutableDictionary alloc] initWithObjectsAndKeys:@"@", BDSKUrlString, @"#", BDSKItemNumberString, nil];
		[tmpDict addEntriesFromDictionary:[[NSUserDefaults standardUserDefaults] objectForKey:BDSKTableHeaderTitlesKey]];
        headerTitleCache = [tmpDict copy];
	}
	
    return [headerTitleCache objectForKey:field] ?: [[NSBundle mainBundle] localizedStringForKey:field value:@"" table:@"BibTeXKeys"];
}

- (void)updateTableColumnDefaults {
    NSArray *shownColumnIdentifiers = [[[self tableColumnIdentifiers] arrayByRemovingObject:BDSKImportOrderString] arrayByRemovingObject:BDSKRelevanceString];
    [[NSUserDefaults standardUserDefaults] setObject:shownColumnIdentifiers forKey:BDSKShownColsNamesKey];
}

- (void)columnsMenuSelectTableColumn:(id)sender{
    if ([sender state] == NSControlStateValueOn)
        [self removeTableColumnWithIdentifier:[sender representedObject]];
    else
        [self addTableColumnWithIdentifier:[sender representedObject]];
    [self updateTableColumnDefaults];
}

- (void)columnsMenuAddTableColumn:(id)sender{
    // first we fill the popup
	BDSKTypeManager *typeMan = [BDSKTypeManager sharedManager];
    NSArray *colNames = [typeMan allFieldNamesIncluding:@[BDSKPubTypeString, BDSKCiteKeyString, BDSKPubDateString, BDSKDateAddedString, BDSKDateModifiedString, BDSKFirstAuthorString, BDSKSecondAuthorString, BDSKThirdAuthorString, BDSKLastAuthorString, BDSKFirstAuthorEditorString, BDSKSecondAuthorEditorString, BDSKThirdAuthorEditorString, BDSKAuthorEditorString, BDSKLastAuthorEditorString, BDSKItemNumberString, BDSKContainerString, BDSKCrossrefString, BDSKLocalFileString, BDSKRemoteURLString, BDSKColorLabelString,
        BDSKAbstractString, BDSKAnnoteString, BDSKRssDescriptionString]
                                              excluding:[self tableColumnIdentifiers]];
    
    BDSKFieldSheetController *addFieldController = [BDSKFieldSheetController fieldSheetControllerWithChoosableFields:colNames
                                                                             label:NSLocalizedString(@"Name of column to add:", @"Label for adding column")];
	[addFieldController beginSheetModalForWindow:[self window] completionHandler:^(NSModalResponse result){
        NSString *newColumnName = [addFieldController chosenField];
        if (result == NSModalResponseOK && newColumnName && [[self tableColumnIdentifiers] containsObject:newColumnName] == NO) {
            [self addTableColumnWithIdentifier:newColumnName];
            [self updateTableColumnDefaults];
        }
    }];
}

- (void)updateColumnsMenu {
    NSArray *shownColumns = [self tableColumnIdentifiers];
	NSMenuItem *item = nil;
    NSMenu *menu = [[self headerView] menu];
    
    if (menu == nil) {
        menu = [[NSMenu alloc] init];
        [menu addItem:[NSMenuItem separatorItem]];
        item = [menu addItemWithTitle:[NSLocalizedString(@"Add Other", @"Menu title") stringByAppendingEllipsis]
                               action:@selector(columnsMenuAddTableColumn:)
                        keyEquivalent:@""];
		[item setTarget:self];
        [menu addItem:[NSMenuItem separatorItem]];
        item = [menu addItemWithTitle:NSLocalizedString(@"Autosize Column", @"Menu title")
                               action:@selector(autosizeColumn:)
                        keyEquivalent:@""];
		[item setTarget:self];
        item = [menu addItemWithTitle:NSLocalizedString(@"Autosize All Columns", @"Menu title")
                               action:@selector(autosizeAllColumns:)
                        keyEquivalent:@""];
		[item setTarget:self];
        [[self headerView] setMenu:menu];
    }
	
    while ([[menu itemAtIndex:0] isSeparatorItem] == NO)
        [menu removeItemAtIndex:0];
    
	// next add all the shown columns in the order they are shown
	for (NSString *colName in [shownColumns reverseObjectEnumerator]) {
        item = [menu insertItemWithTitle:[colName localizedFieldName]
                                  action:@selector(columnsMenuSelectTableColumn:)
                           keyEquivalent:@""
                                 atIndex:0];
		[item setRepresentedObject:colName];
		[item setTarget:self];
		[item setState:NSControlStateValueOn];
	}
}

- (void)tableColumnDidMove:(NSNotification *)note {
    if (ignoreMovedColumn == NO) {
        [self updateColumnsMenu];
        [self updateTableColumnDefaults];
    }
}

- (BOOL)validateUserInterfaceItem:(id<NSValidatedUserInterfaceItem>)item {
	SEL action = [item action];
    if (action == @selector(alternateDelete:))
        return [self canAlternateDelete];
    else if (action == @selector(alternateCut:))
        return [self canAlternateCut];
	else if (action == @selector(columnsMenuAddTableColumn:))
        return YES;
	else
        return [super validateUserInterfaceItem:item];
}

- (BOOL)validateMenuItem:(NSMenuItem *)menuItem {
    if ([menuItem action] == @selector(columnsMenuSelectTableColumn:))
        return ([[menuItem representedObject] isEqualToString:BDSKImportOrderString] == NO && [[menuItem representedObject] isEqualToString:BDSKRelevanceString] == NO && [self numberOfColumns] > 1);
    else if ([[BDSKMainTableView superclass] instancesRespondToSelector:_cmd])
        return [super validateMenuItem:menuItem];
    else
        return [self validateUserInterfaceItem:menuItem];
}

// override private method from OmniAppKit/NSTableView-OAColumnConfigurationExtensions
- (BOOL)_allowsAutoresizing{
    return YES;
}

- (void)doAutosizeColumn:(NSUInteger)column {
    NSInteger row, numRows = [self numberOfRows];
    NSTableColumn *tableColumn = [[self tableColumns] objectAtIndex:column];
    id view;
    CGFloat width = 0.0;
    if ([[self delegate] respondsToSelector:@selector(tableView:sizeToFitWidthOfColumn:)]) {
        width = [[self delegate] tableView:self sizeToFitWidthOfColumn:column];
    } else {
        for (row = 0; row < numRows; row++) {
            view = [self viewAtColumn:column row:row makeIfNecessary:YES];
            width = fmax(width, [view fittingSize].width);
        }
    }
    width = fmin([tableColumn maxWidth], fmax([tableColumn minWidth], ceil(width)));
    [tableColumn setWidth:width];
}

- (void)autosizeColumn:(id)sender {
    NSInteger clickedColumn = [sender tag];
    if (clickedColumn >= 0)
        [self doAutosizeColumn:clickedColumn];
}

- (void)autosizeAllColumns:(id)sender {
    NSUInteger column, numColumns = [self numberOfColumns];
    for (column = 0; column < numColumns; column++)
        [self doAutosizeColumn:column];
}

@end

#pragma mark -

@implementation BDSKTableColumn

@synthesize columnType;

@end

#pragma mark -

@implementation BDSKMainTableHeaderView 

- (NSMenu *)menuForEvent:(NSEvent *)theEvent {
    NSMenu *menu = [super menuForEvent:theEvent];
    NSPoint clickPoint = [self convertPoint:[theEvent locationInWindow] fromView:nil];
    [[menu itemWithAction:@selector(autosizeColumn:)] setTag:[self columnAtPoint:clickPoint]];
    return menu;
}

@end
