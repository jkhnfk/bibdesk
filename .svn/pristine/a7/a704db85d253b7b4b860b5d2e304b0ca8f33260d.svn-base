//  BibDocument_DataSource.m

//  Created by Michael McCracken on Tue Mar 26 2002.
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

#import "BibDocument_DataSource.h"
#import <SkimNotesBase/SkimNotesBase.h>
#import "BibDocument.h"
#import "BibDocument_UI.h"
#import "BibDocument_Actions.h"
#import "BibItem.h"
#import "BibAuthor.h"
#import "BDSKStringConstants.h"
#import "NSImage_BDSKExtensions.h"
#import "BDSKGroup.h"
#import "BDSKStaticGroup.h"
#import "BDSKWebGroup.h"
#import "BDSKWebGroupViewController.h"
#import "BibDocument_Groups.h"
#import "NSBezierPath_BDSKExtensions.h"
#import "BDSKPreviewer.h"
#import "BDSKMainTableView.h"
#import "BDSKGroupOutlineView.h"
#import "BDSKTypeManager.h"
#import "NSURL_BDSKExtensions.h"
#import "NSFileManager_BDSKExtensions.h"
#import "BDSKEditor.h"
#import "NSGeometry_BDSKExtensions.h"
#import "BDSKTemplateParser.h"
#import "BDSKTemplate.h"
#import "BDSKTemplateObjectProxy.h"
#import "BDSKTypeSelectHelper.h"
#import "NSWindowController_BDSKExtensions.h"
#import "NSTableView_BDSKExtensions.h"
#import "BDSKPublicationsArray.h"
#import "BDSKStringParser.h"
#import "BDSKGroupsArray.h"
#import "NSMenu_BDSKExtensions.h"
#import "BDSKCategoryGroup.h"
#import "BDSKSearchGroup.h"
#import "BDSKURLGroup.h"
#import "BDSKLinkedFile.h"
#import "NSArray_BDSKExtensions.h"
#import "NSWorkspace_BDSKExtensions.h"
#import "BDSKAppController.h"
#import "BDSKFileContentSearchController.h"
#import "NSEvent_BDSKExtensions.h"
#import "NSString_BDSKExtensions.h"
#import "BDSKServerInfo.h"
#import "NSPasteboard_BDSKExtensions.h"
#import "NSView_BDSKExtensions.h"
#import "BDSKParentGroup.h"
#import "BDSKColorRowView.h"
#import "BDSKGroupCellView.h"
#import "BDSKGroupRowView.h"
#import "BDSKGroupTextFieldCell.h"
#import "BDSKCategoryFormatter.h"
#import "BDSKControlTableCellView.h"
#import "NSPointerFunctions_BDSKExtensions.h"
#import "BDSKCustomCiteDrawerController.h"
#import "BDSKZoomablePDFView.h"
#import "BDSKDocumentPreviewController.h"

#define MAX_DRAG_IMAGE_WIDTH 700.0

#define BDSKValidDropTargetGroupType (BDSKLibraryGroupType | BDSKStaticGroupType | BDSKCategoryGroupType | BDSKStaticParentGroupType)
#define BDSKNonImportableGroupType ~(BDSKLibraryGroupType | BDSKStaticGroupType)

@implementation BibDocument (DataSource)

#pragma mark TableView data source

- (NSInteger)numberOfRowsInTableView:(NSTableView *)tv{
    if(tv == (NSTableView *)tableView) {
        return [shownPublications count];
    }
    // should raise an exception or something
    return 0;
}

#pragma mark TableView delegate

- (void)updateView:(NSTableCellView *)view forField:(NSString *)field ofItem:(BibItem *)pub {
    id value = [pub displayValueOfField:field];
    NSTextField *textField = [view textField];
    NSImageView *imageView = [view imageView];
    if (textField == nil && imageView == nil) {
        // special field types displayed using a button or level indicator
        BDSKASSERT([view isKindOfClass:[BDSKControlTableCellView class]]);
        BDSKASSERT(value == nil || [value isKindOfClass:[NSNumber class]] || [value isKindOfClass:[NSColor class]]);
        NSControl *control = [(BDSKControlTableCellView *)view control];
        if ([field isEqualToString:BDSKImportOrderString]) {
            if ([pub isImported]) {
                [control setEnabled:NO];
                [control setToolTip:nil];
            } else {
                [control setEnabled:YES];
                [control setToolTip:NSLocalizedString(@"Click to import this item", @"Tool tip message")];
            }
        } else if ([field isEqualToString:BDSKCrossrefString]) {
            BibItem *parent = [pub crossrefParent];
            if (parent) {
                [control setEnabled:YES];
                [(NSButton *)control setImage:[NSImage imageNamed:NSImageNameFollowLinkFreestandingTemplate]];
            } else {
                [control setEnabled:NO];
                [(NSButton *)control setImage:nil];
            }
            [control setToolTip:[parent citeKey]];
        } else if ([field isBooleanField] || [field isTriStateField]) {
            [control setEnabled:[self hasGroupTypeSelected:BDSKExternalGroupType] == NO];
            [control setTarget:self];
        }
        [control setObjectValue:value];
    } else if (imageView == nil) {
        // generic text field
        // value can be an NSNumber for Item Number
        // possibly reset red color from invalid cite key, can be reused for any text field
        if ([field isEqualToString:BDSKCiteKeyString] && [pub isValidCiteKey:[pub citeKey]] == NO)
            [textField setTextColor:[NSColor systemRedColor]];
        else
            [textField setTextColor:[NSColor labelColor]];
        [textField setObjectValue:value];
    } else if (textField == nil) {
        NSImage *image = nil;
        if ([value isNotEmpty]) {
            image = [tableView cellImageForField:field];
            BDSKASSERT(image != nil || [value isKindOfClass:[NSURL class]]);
            if ([value isKindOfClass:[NSURL class]]) {
                // URL field
                [imageView setToolTip:[value isFileURL] ? [[value path] stringByAbbreviatingWithTildeInPath] : [value absoluteString]];
                if (image == nil) {
                    if ([value isFileURL] == NO) {
                        image =  [NSImage imageForURL:value];
                    } else if ((value = [value fileURLByStrictlyResolvingAliases])) {
                        NSWorkspace *ws = [NSWorkspace sharedWorkspace];
                        NSString *type = [ws typeOfFile:[value path] error:NULL];
                        image = [ws iconForFileType:type ?: [value pathExtension]];
                        [image setAccessibilityDescription:[ws localizedDescriptionForType:type] ?: NSLocalizedString(@"file", @"Accessibility description")];
                    } else {
                        image = [NSImage missingFileImage];
                    }
                }
            } else {
                // field with custom cell image, e.g. a note field
                [imageView setToolTip:[value isKindOfClass:[NSString class]] ? value : [value isKindOfClass:[NSDictionary class]] ? [value objectForKey:@"toolTip"] : nil];
            }
        } else {
            [imageView setToolTip:nil];
        }
        [imageView setObjectValue:image];
    } else {
        // linked files and URLs
        BDSKASSERT(value == nil || [value isKindOfClass:[NSDictionary class]]);
        [view setToolTip:[value valueForKey:@"toolTip"]];
        [textField setObjectValue:[value valueForKey:@"string"]];
        [imageView setObjectValue:[value valueForKey:@"image"]];
    }
}

- (NSView *)tableView:(NSTableView *)tv viewForTableColumn:(NSTableColumn *)tableColumn row:(NSInteger)row {
    if (tv == tableView) {
        NSTableCellView *view = [tableView makeViewForTableColumn:tableColumn owner:self];
        [self updateView:view forField:[tableColumn identifier] ofItem:[[self shownPublications] objectAtIndex:row]];
        return view;
    } else {
        return [tv makeViewWithIdentifier:[tableColumn identifier] owner:self];
    }
}

- (NSTableRowView *)tableView:(NSTableView *)tv rowViewForRow:(NSInteger)row {
    if (tv == tableView) {
        BDSKColorRowView *rowView = [tv makeViewWithIdentifier:NSTableViewRowViewKey owner:self];
        [rowView setColor:[[[self shownPublications] objectAtIndex:row] color]];
        return rowView;
    }
    return nil;
}

- (void)tableViewSelectionDidChange:(NSNotification *)aNotification{
    if (docFlags.ignoreSelectionChange)
        return;
    BOOL displaysFileSearch = [self displaysControlView:BDSKControlViewFileSearch];
    if([aNotification object] == (displaysFileSearch ? [fileSearchController tableView] : tableView)){
        NSNotification *note = [NSNotification notificationWithName:BDSKTableSelectionChangedNotification object:self];
        [[NSNotificationQueue defaultQueue] enqueueNotification:note postingStyle:NSPostWhenIdle coalesceMask:NSNotificationCoalescingOnName forModes:nil];
    }
}

- (CGFloat)tableView:(NSTableView *)tv sizeToFitWidthOfColumn:(NSInteger)column {
    if (tv == tableView) {
        NSInteger row, numRows = [tv numberOfRows];
        NSTableColumn *tableColumn = [[tv tableColumns] objectAtIndex:column];
        NSTableCellView *tmpView = nil;
        CGFloat width = 0.0;
        for (row = 0; row < numRows; row++) {
            NSTableCellView *view = [tv viewAtColumn:column row:row makeIfNecessary:NO];
            if (view == nil) {
                if (tmpView == nil)
                    tmpView = [tableView makeViewForTableColumn:tableColumn owner:self];
                if ([tmpView textField]) {
                    NSString *tcID = [tableColumn identifier];
                    BibItem *pub = [[self shownPublications] objectAtIndex:row];
                    id value = [pub displayValueOfField:tcID];
                    if ([value respondsToSelector:@selector(objectForKey:)])
                        value = [value objectForKey:@"string"];
                    [[tmpView textField] setObjectValue:value];
                }
                view = tmpView;
            }
            // BDSKLineTextField never has an intrinsic width, so we use its cell
            if ([view imageView] == nil && [view textField])
                width = fmax(width, ceil([[[view textField] cell] cellSize].width));
            else if ([view imageView] && [view textField] == nil)
                width = fmax(width, [tv rowHeight]);
            else
                width = fmax(width, [view fittingSize].width);
            if ([view textField] == nil)
                break;
        }
        return width;
    }
    return [[[tv tableColumns] objectAtIndex:column] width];
}

- (NSDictionary *)defaultColumnWidthsForTableView:(NSTableView *)aTableView{
    NSMutableDictionary *defaultTableColumnWidths = [NSMutableDictionary dictionaryWithDictionary:[[NSUserDefaults standardUserDefaults] objectForKey:BDSKColumnWidthsKey]];
    [defaultTableColumnWidths addEntriesFromDictionary:tableColumnWidths];
    return defaultTableColumnWidths;
}

- (NSDictionary *)currentTableColumnWidthsAndIdentifiers {
    NSMutableDictionary *columns = [NSMutableDictionary dictionaryWithCapacity:5];
    
    for (NSTableColumn *tc in [tableView tableColumns]) {
        [columns setObject:[NSNumber numberWithDouble:[tc width]]
                    forKey:[tc identifier]];
    }
    return columns;
}    

- (void)tableViewColumnDidResize:(NSNotification *)notification{
	if ([notification object] == tableView) {
        // current setting will override those already in the prefs; we may not be displaying all the columns in prefs right now, but we want to preserve their widths
        NSMutableDictionary *defaultWidths = [[[NSUserDefaults standardUserDefaults] objectForKey:BDSKColumnWidthsKey] mutableCopy];
        tableColumnWidths = [self currentTableColumnWidthsAndIdentifiers];
        [defaultWidths addEntriesFromDictionary:tableColumnWidths];
        [[NSUserDefaults standardUserDefaults] setObject:defaultWidths forKey:BDSKColumnWidthsKey];
    }
}

- (void)tableView:(NSTableView *)tv didClickTableColumn:(NSTableColumn *)tableColumn{
	// check whether this is the right kind of table view and don't re-sort when we have a contextual menu click
    if (tableView == tv && [[NSApp currentEvent] type] != NSEventTypeRightMouseDown) {
        [self sortPubsByKey:[tableColumn identifier]];
	}

}

- (NSColor *)tableView:(NSTableView *)tv highlightColorForRow:(NSInteger)row {
    if (tv == tableView) {
        return [[[self shownPublications] objectAtIndex:row] color];
    }
    return nil;
}

#pragma mark TableView dragging source

- (BOOL)tableView:(NSTableView *)tv writeRowsWithIndexes:(NSIndexSet *)rowIndexes toPasteboard:(NSPasteboard *)pboard{
    if (tv != tableView) 
        return NO;
    
    BOOL success = NO;
    NSArray *pubs = nil;
    
    NSMutableArray *theURLs = nil;
    NSMutableArray *theNames = nil;

	BDSKPRECONDITION(pboard == [NSPasteboard pasteboardWithName:NSPasteboardNameDrag] || pboard == [NSPasteboard pasteboardWithName:NSPasteboardNameGeneral]);

    docFlags.dragFromExternalGroups = NO;
	
    // drag from the main table
    pubs = [shownPublications objectsAtIndexes:rowIndexes];
    
    docFlags.dragFromExternalGroups = [self hasGroupTypeSelected:BDSKExternalGroupType];

    if(pboard == [NSPasteboard pasteboardWithName:NSPasteboardNameDrag]){
        // see where we clicked in the table
        // if we clicked on a local file column that has a file, we'll copy that file
        // if we clicked on a remote URL column that has a URL, we'll copy that URL
        // but only if we were passed a single row for now
        
        // we want the drag to occur for the row that is dragged, not the row that is selected
        if([rowIndexes count]){
            NSInteger dragColumn = [tableView lastMouseDownColumn];
            NSString *dragColumnId = nil;
                    
            if (dragColumn >= 0)
                dragColumnId = [[[tv tableColumns] objectAtIndex:dragColumn] identifier];
            
            if([dragColumnId isLocalFileField]){

                // if we have more than one row, we can't put file contents on the pasteboard, but most apps seem to handle file names just fine
                
                theURLs = [NSMutableArray arrayWithCapacity:[rowIndexes count]];

                [rowIndexes enumerateIndexesUsingBlock:^(NSUInteger row, BOOL *stop){
                    BibItem *pub = [shownPublications objectAtIndex:row];
                    NSURL *fileURL = [pub localFileURLForField:dragColumnId];
                    if (fileURL){
                        [theURLs addObject:fileURL];
                        NSError *xerror = nil;
                        // we can always write xattrs; this doesn't alter the original file's content in any way, but fails if you have a really long abstract/annote
                        if([[SKNExtendedAttributeManager sharedNoSplitManager] setExtendedAttributeNamed:BDSK_BUNDLE_IDENTIFIER @".bibtexstring" toValue:[[pub bibTeXString] dataUsingEncoding:NSUTF8StringEncoding] atPath:[fileURL path] options:0 error:&xerror] == NO)
                            NSLog(@"%@ line %d: adding xattrs failed with error %@", __FILENAMEASNSSTRING__, __LINE__, xerror);
                    }
                }];
                
            }else if([dragColumnId isRemoteURLField]){
                
                // if we have more than one row, we can't put file contents on the pasteboard, but most apps seem to handle file names just fine
                
                theURLs = [NSMutableArray arrayWithCapacity:[rowIndexes count]];
                theNames = [NSMutableArray arrayWithCapacity:[rowIndexes count]];

                [rowIndexes enumerateIndexesUsingBlock:^(NSUInteger row, BOOL *stop){
                    BibItem *pub = [shownPublications objectAtIndex:row];
                    NSURL *theURL = [pub remoteURLForField:dragColumnId];
                    if (theURL != nil && [theURLs containsObject:theURL] == NO) {
                        [theURLs addObject:theURL];
                        [theNames addObject:[pub displayTitle]];
                    }
                }];
            
            }else if([dragColumnId isEqualToString:BDSKLocalFileString]){

                // if we have more than one files, we can't put file contents on the pasteboard, but most apps seem to handle file names just fine
                
                theURLs = [NSMutableArray arrayWithCapacity:[rowIndexes count]];

                [rowIndexes enumerateIndexesUsingBlock:^(NSUInteger row, BOOL *stop){
                    BibItem *pub = [shownPublications objectAtIndex:row];
                    
                    for (BDSKLinkedFile *file in [pub localFiles]) {
                        NSURL *fileURL = [file URL];
                        if (fileURL) {
                            [theURLs addObject:fileURL];
                            NSError *xerror = nil;
                            // we can always write xattrs; this doesn't alter the original file's content in any way, but fails if you have a really long abstract/annote
                            if([[SKNExtendedAttributeManager sharedNoSplitManager] setExtendedAttributeNamed:BDSK_BUNDLE_IDENTIFIER @".bibtexstring" toValue:[[pub bibTeXString] dataUsingEncoding:NSUTF8StringEncoding] atPath:[fileURL path] options:0 error:&xerror] == NO)
                                NSLog(@"%@ line %d: adding xattrs failed with error %@", __FILENAMEASNSSTRING__, __LINE__, xerror);
                        }
                    }
                }];
                
            }else if([dragColumnId isEqualToString:BDSKRemoteURLString]){
                
                theNames = [NSMutableArray arrayWithCapacity:[rowIndexes count]];
                theURLs = [NSMutableArray arrayWithCapacity:[rowIndexes count]];

                [rowIndexes enumerateIndexesUsingBlock:^(NSUInteger row, BOOL *stop){
                    BibItem *pub = [shownPublications objectAtIndex:row];
                    NSString *theName = [pub displayTitle];
                    NSInteger i = 0;
                    
                    for (BDSKLinkedFile *file in [pub remoteURLs]) {
                        NSURL *theURL = [file URL];
                        if (theURL && [theURLs containsObject:theURL] == NO) {
                            [theNames addObject:theName];
                            [theURLs addObject:theURL];
                            i++;
                        }
                    }
                }];
            }
        }
    }
    
    if ([theURLs count]) {
        [pboard clearContents];
        success = [pboard writeURLs:theURLs names:theNames];
    } else {
        success = [self writePublications:pubs forDragCopyType:BDSKDragCopyDefault toPasteboard:pboard];
    }
    
    return success;
}
	
- (BOOL)writePublications:(NSArray *)pubs forDragCopyType:(BDSKDragCopyType)dragCopyType toPasteboard:(NSPasteboard*)pboard{
    return [self writePublications:pubs forDragCopyType:dragCopyType citeString:nil toPasteboard:pboard];
}

- (BOOL)writePublications:(NSArray *)pubs forDragCopyType:(BDSKDragCopyType)dragCopyType citeString:(NSString *)citeString toPasteboard:(NSPasteboard*)pboard{
    
    id text = nil;
    
    if (dragCopyType == BDSKDragCopyDefault) {
        NSUserDefaults *sud = [NSUserDefaults standardUserDefaults];
        NSString *dragCopyTypeKey = ([NSEvent standardModifierFlags] & NSEventModifierFlagOption) ? BDSKAlternateDragCopyTypeKey : BDSKDragCopyDefaultKey;
        dragCopyType = [sud integerForKey:dragCopyTypeKey];
        if (dragCopyType == BDSKDragCopyTemplate) {
            NSString *dragCopyTemplateKey = ([NSEvent standardModifierFlags] & NSEventModifierFlagOption) ? BDSKAlternateDragCopyTemplateKey : BDSKDefaultDragCopyTemplateKey;
            NSString *template = [sud stringForKey:dragCopyTemplateKey];
            NSInteger templateIdx = [[BDSKTemplate allStyleNames] indexOfObject:template];
            if (templateIdx != NSNotFound)
                dragCopyType += templateIdx;
        }
    }
	
	switch(dragCopyType){
		case BDSKDragCopyBibTeX:
            text = [self bibTeXStringDroppingInternal:NO forPublications:pubs];
			break;
		case BDSKDragCopyCite:
			text = [NSString stringWithCiteString:citeString citeKeys:[pubs valueForKey:@"citeKey"]];
			break;
        case BDSKDragCopyMinimalBibTeX:
            text = [self bibTeXStringDroppingInternal:YES forPublications:pubs];
            break;
        case BDSKDragCopyRIS:
            text = [[pubs valueForKey:@"RISStringValue"] componentsJoinedByString:@"\n\n"];
            break;
		case BDSKDragCopyPDF:
		case BDSKDragCopyRTF:
		case BDSKDragCopyLaTeX:
		case BDSKDragCopyLTB:
        case BDSKDragCopyURL:
			break;
        default:
            if (dragCopyType >= BDSKDragCopyTemplate ) {
                NSString *style = [[BDSKTemplate allStyleNames] objectAtIndex:dragCopyType - BDSKDragCopyTemplate];
                BDSKTemplate *template = [BDSKTemplate templateForStyle:style];
                BDSKTemplateFormat format = [template templateFormat];
                id anOwner = [[pubs firstObject] owner] ?: self;
                if (format & BDSKTemplateFormatPlainText) {
                    text = [BDSKTemplateObjectProxy stringByParsingTemplate:template withObject:anOwner publications:pubs];
                } else if (format & BDSKTemplateFormatRichText) {
                    text = [BDSKTemplateObjectProxy attributedStringByParsingTemplate:template withObject:anOwner publications:pubs documentAttributes:NULL];
                }
            }
	}
    
    if (pboardHelper == nil) {
        pboardHelper = [[BDSKItemPasteboardHelper alloc] init];
        [pboardHelper setDelegate:self];
    }
    [pboardHelper writeItems:pubs textRepresentation:text forDragCopyType:dragCopyType toPasteboard:pboard];
    
    return YES;
}

- (void)tableView:(NSTableView *)tv concludeDragOperation:(NSDragOperation)operation{
    if (tv == tableView) {
        [[NSPasteboard pasteboardWithName:NSPasteboardNameDrag] clearContents];
    }
}

- (NSImage *)tableView:(NSTableView *)tv dragImageForRowsWithIndexes:(NSIndexSet *)dragRows{
    if (tv == tableView) {
        return [self dragImageForPromisedItemsUsingCiteString:nil];
    }
    return nil;
}

- (NSImage *)dragImageForPromisedItemsUsingCiteString:(NSString *)citeString{
    NSImage *image = nil;
    
    NSPasteboard *pb = [NSPasteboard pasteboardWithName:NSPasteboardNameDrag];
	NSInteger count = 0;
    BOOL inside = NO;
    BOOL isIcon = NO;
    
    if ([pb availableTypeFromArray:@[(__bridge NSString *)kPasteboardTypeFilePromiseContent]]) {
        // dragging a search group
		NSString *fileUTI = [pb stringForType:(__bridge NSString *)kPasteboardTypeFilePromiseContent];
        count = 1;
        image = [[NSWorkspace sharedWorkspace] iconForFileType:fileUTI];
        isIcon = YES;
    } else if ([pb canReadFileURLOfTypes:nil]) {
		NSArray *fileURLs = [pb readFileURLsOfTypes:nil];
        count = [fileURLs count];
		image = [[NSWorkspace sharedWorkspace] iconForFiles:[fileURLs valueForKey:@"path"]];
        isIcon = YES;
    } else if ([pb canReadURL]) {
        NSArray *URLs = [pb readURLs];
        count = MAX(1, (NSInteger)[URLs count]);
        image = [NSImage imageForURL:[URLs firstObject]] ?: [[NSWorkspace sharedWorkspace] iconForFileType:NSFileTypeForHFSTypeCode(kInternetLocationGenericIcon)];
        isIcon = YES;
    } else {
		NSMutableString *s = [NSMutableString string];
        BDSKDragCopyType dragCopyType = BDSKDragCopyDefault;
        NSArray *promisedDraggedItems = [pboardHelper promisedItemsForPasteboard:pb];
        
        if (citeString)
            dragCopyType = BDSKDragCopyCite;
        else
            dragCopyType = [[NSUserDefaults standardUserDefaults] integerForKey:([NSEvent standardModifierFlags] & NSEventModifierFlagOption) ? BDSKAlternateDragCopyTypeKey : BDSKDragCopyDefaultKey];
        
		// don't depend on this being non-zero; this method gets called for drags where promisedDraggedItems is nil
		count = [promisedDraggedItems count];
		
		// we draw only the first item and indicate other items using ellipsis
        if (count) {
            BibItem *firstItem = [promisedDraggedItems objectAtIndex:0];

            switch (dragCopyType) {
                case BDSKDragCopyBibTeX:
                case BDSKDragCopyMinimalBibTeX:
                    [s appendString:[firstItem bibTeXStringWithOptions:BDSKBibTeXOptionDropInternal]];
                    if (count > 1)
                        [s appendString:@"\n"];
                    inside = YES;
                    break;
                case BDSKDragCopyCite:
                    // Are we using a custom citeString (from the drawer?)
                    [s appendString:[NSString stringWithCiteString:citeString citeKeys:@[[firstItem citeKey]]]];
                    break;
                case BDSKDragCopyLaTeX:
                    [s appendString:@"\\bibitem{"];
                    [s appendString:[firstItem citeKey]];
                    [s appendString:@"}"];
                    break;
                case BDSKDragCopyLTB:
                    [s appendString:@"\\bib{"];
                    [s appendString:[firstItem citeKey]];
                    [s appendString:@"}{"];
                    [s appendString:[firstItem pubType]];
                    [s appendString:@"}"];
                    break;
                case BDSKDragCopyRIS:
                    [s appendString:[firstItem RISStringValue]];
                    inside = YES;
                    break;
                case BDSKDragCopyURL:
                    // in fact, this should already be handled above
                    count = 1;
                    image = [[NSWorkspace sharedWorkspace] iconForFileType:NSFileTypeForHFSTypeCode(kInternetLocationGenericIcon)];
                    isIcon = YES;
                    if ([pb canReadItemWithDataConformingToTypes:@[BDSKPasteboardTypePublications]])
                        count = MAX(1, (NSInteger)[promisedDraggedItems count]);
                    break;
                default:
                    [s appendString:@"["];
                    [s appendString:[firstItem citeKey]]; 
                    [s appendString:@"]"];
                    break;
            }
		}
        
        if (image == nil) {
            NSDictionary *attrs = @{NSForegroundColorAttributeName:[NSColor controlTextColor]};
            NSString *str = count > 1 ? [s stringByAppendingEllipsis] : s;
            NSAttributedString *attrString = [[NSAttributedString alloc] initWithString:str attributes:attrs];
            NSSize size = [attrString size];
            NSRect rect = NSZeroRect;
            NSPoint point = NSMakePoint(3.0, 2.0); // offset of the string
            NSColor *color = [NSColor secondarySelectedControlColor];
            
            if (size.width <= 0 || size.height <= 0) {
                NSLog(@"string size was zero");
                size = NSMakeSize(30.0,20.0); // work around bug in NSAttributedString
            }
            if (size.width > MAX_DRAG_IMAGE_WIDTH)
                size.width = MAX_DRAG_IMAGE_WIDTH;
            
            size.width = ceil(size.width + 2.0 * point.x);
            size.height = ceil(size.height + 2.0 * point.y);
            rect.size = size;
            
            image = [[NSImage alloc] initWithSize:size];
            
            [image lockFocus];
            if (@available(macOS 11.0, *)) {
                [[tableView effectiveAppearance] performAsCurrentDrawingAppearance:^{
                    [NSBezierPath drawHighlightInRect:rect radius:4.0 lineWidth:2.0 color:color];
                    NSRectClip(NSInsetRect(rect, 3.0, 3.0));
                    [attrString drawAtPoint:point];
                }];
            } else if (@available(macOS 10.14, *)) {
                NSAppearance *appearance = [NSAppearance currentAppearance];
                [NSAppearance setCurrentAppearance:[tableView effectiveAppearance]];
                [NSBezierPath drawHighlightInRect:rect radius:4.0 lineWidth:2.0 color:color];
                NSRectClip(NSInsetRect(rect, 3.0, 3.0));
                [attrString drawAtPoint:point];
                [NSAppearance setCurrentAppearance:appearance];
            } else {
                [NSBezierPath drawHighlightInRect:rect radius:4.0 lineWidth:2.0 color:color];
                NSRectClip(NSInsetRect(rect, 3.0, 3.0));
                [attrString drawAtPoint:point];
            }
            [image unlockFocus];
        }
	}
	
    return [image dragImageWithCount:count inside:inside size:(isIcon ? NSMakeSize(32.0, 32.0) : NSZeroSize)];
}

#pragma mark TableView dragging destination

- (NSDragOperation)tableView:(NSTableView*)tv validateDrop:(id <NSDraggingInfo>)info proposedRow:(NSInteger)row proposedDropOperation:(NSTableViewDropOperation)op{
    if (tv != tableView || [self hasGroupTypeSelected:BDSKExternalGroupType])
        return NSDragOperationNone;
    
    NSPasteboard *pboard = [info draggingPasteboard];
    BOOL hasURL = [pboard canReadURL];
    id source = [info draggingSource];
    BOOL isDragFromMainTable = [source isEqual:tableView];
    
    // can't copy onto same table
    if (isDragFromMainTable)
        return NSDragOperationNone;

    if (row != -1 && op == NSTableViewDropOn && 
        (hasURL || [pboard canReadObjectForClasses:@[[NSColor class]] options:@{}]))
        return NSDragOperationEvery;
    
    if ([self hasGroupTypeSelected:BDSKNonImportableGroupType])
        return NSDragOperationNone;
    
    BOOL hasPub = [pboard canReadItemWithDataConformingToTypes:@[BDSKPasteboardTypePublications]];
    BOOL hasString = [pboard canReadObjectForClasses:@[[NSString class]] options:@{}];
    
    if (hasPub == NO && hasURL == NO && hasString == NO)
        return NSDragOperationNone;
    
    // set drop row to -1 and NSTableViewDropOperation to NSTableViewDropOn, when we don't target specific rows http://www.corbinstreehouse.com/blog/?p=123
    // We were checking -containsUnparseableFile here as well, but I think it makes sense to allow the user to target a specific row with any file type (including BibTeX).  Further, checking -containsUnparseableFile can be unacceptably slow (see bug #1799630), which ruins the dragging experience.
    [tv setDropRow:-1 dropOperation:NSTableViewDropOn];
    
    BOOL isDragFromGroupTable = [source isEqual:groupOutlineView];
    BOOL isDragFromDrawer = [source isEqual:[customCiteController tableView]];
    
    if (isDragFromGroupTable && docFlags.dragFromExternalGroups && [self hasGroupTypeSelected:BDSKLibraryGroupType])
        return NSDragOperationCopy;
    
    if (isDragFromGroupTable || isDragFromDrawer)
        return NSDragOperationNone;
    
    return hasPub ? NSDragOperationCopy : NSDragOperationEvery;
}

- (BOOL)selectItemsInAuxFileURL:(NSURL *)auxURL {
    NSString *auxString = [NSString stringWithContentsOfURL:auxURL guessedEncoding:[self documentStringEncoding]];
    NSString *command = @"\\bibcite{"; // we used to get the command by looking at the line after \bibdata, but that's unreliable as there can be other stuff in between the \bibcite commands
    
    if (auxString == nil)
        return NO;
    
    BOOL isBiblatex = NO;
    
    if ([auxString rangeOfString:command].length == 0) {
        // if there are no \bibcite commands we'll use the cite's, which are usualy added as \citation commands to the .aux file
        command = @"\\citation{";
        if ([auxString rangeOfString:command].length == 0) {
            // biblatex uses the following comman
            command = @"\\abx@aux@cite{";
            if ([auxString rangeOfString:command].length == 0 && [auxString rangeOfString:@"\\abx@aux@cite["].length == 0)
                return NO;
            isBiblatex = YES;
        }
    }
    
    NSScanner *scanner = [NSScanner scannerWithString:auxString];
    NSString *keys = nil;
    NSArray *items = nil;
    NSMutableArray *selItems = [NSMutableArray array];
    
    [scanner setCharactersToBeSkipped:nil];
    
    do {
        if ([scanner scanString:command intoString:NULL] &&
            (isBiblatex == NO || (([scanner scanUpToString:@"}" intoString:NULL] || YES) && [scanner scanString:@"}{" intoString:NULL])) &&
            [scanner scanUpToString:@"}" intoString:&keys]) {
            for (NSString *key in [keys componentsSeparatedByString:@","]) {
                if ((items = [publications itemsForCiteKey:key]))
                    [selItems addObjectsFromArray:[publications itemsForCiteKey:key]];
            }
        }
        [scanner scanUpToCharactersFromSet:[NSCharacterSet newlineCharacterSet] intoString:NULL];
        [scanner scanCharactersFromSet:[NSCharacterSet newlineCharacterSet] intoString:NULL];
    } while ([scanner isAtEnd] == NO);
    
    if ([selItems count])
        [self selectPublications:selItems];
    
    return YES;
}

- (BOOL)tableView:(NSTableView*)tv acceptDrop:(id <NSDraggingInfo>)info row:(NSInteger)row dropOperation:(NSTableViewDropOperation)op{
    if (tv == tableView) {
        NSPasteboard *pboard = [info draggingPasteboard];
        
        if ([self hasGroupTypeSelected:BDSKExternalGroupType])
            return NO;
		
        if (row != -1) {
            
            BibItem *pub = [shownPublications objectAtIndex:row];
            NSArray *colors = [pboard readObjectsForClasses:@[[NSColor class]] options:@{}];
            
            if ([colors count] > 0) {
                [pub setColor:[colors objectAtIndex:0]];
                [[pub undoManager] setActionName:NSLocalizedString(@"Edit Publication", @"Undo action name")];
                return YES;
            } else {
                NSArray *urlsToAdd = [pboard readURLs];
                if ([urlsToAdd count] > 0) {
                    if ([[NSUserDefaults standardUserDefaults] boolForKey:BDSKUseLocalUrlAndUrlKey]) {
                        NSURL *theURL = [urlsToAdd firstObject];
                        NSString *field = [theURL isFileURL] ? BDSKLocalUrlString : BDSKUrlString;
                        NSString *oldValue = [pub valueOfField:field inherit:NO];
                        [pub setField:field toURLValue:theURL];
                        [self userChangedField:field ofPublication:pub from:oldValue to:[pub valueOfField:field inherit:NO]];
                        if ([theURL isFileURL])
                            [pub autoFileLocalUrl];
                    } else {
                        for (NSURL *theURL in urlsToAdd) {
                            NSURL *theFileURL = theURL;
                            if ([theFileURL isFileReferenceURL])
                                theFileURL = [theFileURL filePathURL];
                            [pub addFileForURL:theFileURL autoFile:YES runScriptHook:YES];
                        }
                    }
                    [self selectPublication:pub];
                    [[pub undoManager] setActionName:NSLocalizedString(@"Edit Publication", @"Undo action name")];
                    return YES;
                } else {
                    return NO;
                }
            }
            
        } else if (NO == [self hasGroupTypeSelected:BDSKNonImportableGroupType]) {
            
            NSArray *fileURLs = [pboard readFileURLsOfTypes:nil];
            if ([fileURLs count] == 1) {
                NSURL *fileURL = [fileURLs lastObject];
                if([[fileURL pathExtension] isCaseInsensitiveEqual:@"aux"]){
                    [self selectLibraryGroup:nil];
                    return [self selectItemsInAuxFileURL:fileURL];
                }
            }
            
            if ([pboard canReadItemWithDataConformingToTypes:@[BDSKPasteboardTypePublications, NSPasteboardTypeString]] ||
                [pboard canReadURL]) {
                
                NSArray *newPubs = [self importPublicationsFromPasteboard:pboard options:0];
                
                if ([newPubs count] == 0)
                    return NO;
                
                if ([self hasGroupTypeSelected:BDSKStaticGroupType]) {
                    [[self selectedGroups] makeObjectsPerformSelector:@selector(addPublicationsFromArray:) withObject:newPubs];
                    [self selectPublications:newPubs];
                }
                
                return YES;
                
            } else {
            
                return NO;
                
            }
        }
    }
      
    return NO;
}

#pragma mark TypeSelectHelper delegate

// used for status bar
- (void)tableView:(NSTableView *)tv typeSelectHelper:(BDSKTypeSelectHelper *)typeSelectHelper updateSearchString:(NSString *)searchString{
    if(searchString == nil || (sortKey == nil && tmpSortKey == nil))
        [self updateStatus]; // resets the status line to its default value
    else if([tv isEqual:tableView]) 
        [self setStatus:[NSString stringWithFormat:NSLocalizedString(@"Finding item with %@: \"%@\"", @"Status message:Finding item with [sorting field]: \"[search string]\""), [sortKey localizedFieldName], searchString]];
}

- (void)tableView:(NSTableView *)tv typeSelectHelper:(BDSKTypeSelectHelper *)typeSelectHelper didFailToFindMatchForSearchString:(NSString *)searchString{
    if(sortKey == nil && tmpSortKey == nil)
        [self updateStatus]; // resets the status line to its default value
    else if([tv isEqual:tableView]) 
        [self setStatus:[NSString stringWithFormat:NSLocalizedString(@"No item with %@: \"%@\"", @"Status message:No item with [sorting field]: \"[search string]\""), [sortKey localizedFieldName], searchString]];
}

// This is where we build the list of possible items which the user can select by typing the first few letters. You should return an array of NSStrings.
- (NSArray *)tableView:(NSTableView *)tv typeSelectHelperSelectionStrings:(BDSKTypeSelectHelper *)typeSelectHelper{
    if([tv isEqual:tableView]){    
        
        // Some users seem to expect that the currently sorted table column is used for typeahead;
        // since the datasource method already knows how to convert columns to BibItem values, we
        // can it almost directly.  It might be possible to cache this in the datasource method itself
        // to avoid calling it twice on -reloadData, but that will only work if -reloadData reloads
        // all rows instead of just visible rows.
        
        static NSSet *ignoredFields = nil;
        if (ignoredFields == nil)
            ignoredFields = [[NSSet alloc] initWithObjects:BDSKCrossrefString, BDSKImportOrderString, BDSKRelevanceString, BDSKColorLabelString, BDSKColorString, nil];
        NSString *key = sortKey;
        // table datasource returns an NSImage for URL fields, and NSNumber for various buttons, so we'll ignore those columns
        if (nil == sortKey || [sortKey isGeneralURLField] || [sortKey isIntegerField] || [ignoredFields containsObject:sortKey])
            key = BDSKTitleString;
        
        NSUInteger i, count = [shownPublications count];
        NSMutableArray *a = [NSMutableArray arrayWithCapacity:count];
        
        for (i = 0; i < count; i++){
            BibItem *pub = [shownPublications objectAtIndex:i];
            id value = [pub displayValueOfField:sortKey];
            // use @"" for nil values; ensure typeahead index matches shownPublications index
            [a addObject:[value description] ?: @""];
        }
        
        return a;
        
    }
    return @[];
}

#pragma mark TableView actions

// the next 3 are called from tableview actions defined in BDSKTableView

- (void)tableViewInsertNewline:(NSTableView *)tv {
	if (tv == tableView || tv == [fileSearchController tableView]) {
		[self editPubCmd:nil];
	}
}

- (void)tableViewInsertNewlineIgnoringFieldEditor:(NSTableView *)tv {
    if (tv == tableView || tv == [fileSearchController tableView]) {
        [self openLinkedFile:nil];
    }
}

- (void)tableViewInsertSpace:(NSTableView *)tv {
	if (tv == tableView || tv == [fileSearchController tableView]) {
        NSScrollView *scrollView = [bottomPreviewController currentScrollView];
        
        NSPoint p = [[scrollView documentView] scrollPositionAsPercentage];
        
        if (scrollView && p.y <= 0.99 && NSHeight([scrollView documentVisibleRect]) < NSHeight([[scrollView documentView] bounds])) {
            [scrollView pageDown:nil];
        } else if ([tv numberOfRows]) {
            // select next row if the last scroll put us at the end
            NSInteger i = [[tv selectedRowIndexes] lastIndex];
            if (i == NSNotFound)
                i = 0;
            else if (i < [tv numberOfRows])
                i++;
            [tv selectRowIndexes:[NSIndexSet indexSetWithIndex:i] byExtendingSelection:NO];
            [tv scrollRowToVisible:i];
        }
	}
}

- (void)tableViewInsertShiftSpace:(NSTableView *)tv {
	if (tv == tableView || tv == [fileSearchController tableView]) {
        NSScrollView *scrollView = [bottomPreviewController currentScrollView];
        
        NSPoint p = [[scrollView documentView] scrollPositionAsPercentage];
        
        if (scrollView && p.y >= 0.01) {
            [scrollView pageUp:nil];
        } else if ([tv numberOfRows]) {
            // select previous row if we're already at the top
            NSInteger i = [[tv selectedRowIndexes] firstIndex];
            if (i == NSNotFound)
                i = 0;
            else if (i > 0)
                i--;
            [tv selectRowIndexes:[NSIndexSet indexSetWithIndex:i] byExtendingSelection:NO];
            [tv scrollRowToVisible:i];
        }
	}
}

- (void)tableView:(NSTableView *)tv deleteRowsWithIndexes:(NSIndexSet *)rowIndexes {
	if (tv == tableView) {
		[self removePublicationsFromSelectedGroups:[shownPublications objectsAtIndexes:rowIndexes]];
	} else if (tv == [fileSearchController tableView]) {
        [self removePublicationsFromSelectedGroups:[publications itemsForIdentifierURLs:[fileSearchController identifierURLsAtIndexes:rowIndexes]]];
	}
}

- (BOOL)tableView:(NSTableView *)tv canDeleteRowsWithIndexes:(NSIndexSet *)rowIndexes {
	if (tv == tableView || tv == [fileSearchController tableView]) {
        return NSNotFound == [[self selectedGroups] indexOfObjectPassingTest:^BOOL(id obj, NSUInteger idx, BOOL *stop){ return [obj allowsRemoval] == NO; }];
	}
    return NO;
}

- (void)tableView:(NSTableView *)tv alternateDeleteRowsWithIndexes:(NSIndexSet *)rowIndexes {
	if (tv == tableView) {
		[self deletePublications:[shownPublications objectsAtIndexes:rowIndexes]];
	} else if (tv == [fileSearchController tableView]) {
        [self deletePublications:[publications itemsForIdentifierURLs:[fileSearchController identifierURLsAtIndexes:rowIndexes]]];
	}
}

- (BOOL)tableView:(NSTableView *)tv canAlternateDeleteRowsWithIndexes:(NSIndexSet *)rowIndexes {
	if (tv == tableView || tv == [fileSearchController tableView]) {
		return [self hasGroupTypeSelected:BDSKExternalGroupType] == NO && [rowIndexes count] > 0;
	}
    return NO;
}

- (void)tableView:(NSTableView *)tv pasteFromPasteboard:(NSPasteboard *)pboard{
	if (tv == tableView) {
        NSArray *newPubs = [self importPublicationsFromPasteboard:pboard options:0];
        if ([newPubs count] && [self hasGroupTypeSelected:BDSKStaticGroupType]) {
            [[self selectedGroups] makeObjectsPerformSelector:@selector(addPublicationsFromArray:) withObject:newPubs];
            [self selectPublications:newPubs];
        }
    } else {
		NSBeep();
	}
}

- (BOOL)tableViewCanPasteFromPasteboard:(NSTableView *)tv {
    if (tv == tableView) {
        return NO == [self hasGroupTypeSelected:BDSKNonImportableGroupType];
    }
    return NO;
}

// Don't use the default copy+paste here, as it uses another pasteboard and some more overhead
- (void)tableView:(NSTableView *)tv duplicateRowsWithIndexes:(NSIndexSet *)rowIndexes {
	// the rows are always the clicked or selected rows
	if (tv == tableView) {
        NSArray *newPubs = [[NSArray alloc] initWithArray:[self clickedOrSelectedPublications] copyItems:YES];
        
        [self addPublications:newPubs]; // notification will take care of clearing the search/sorting
        [self selectPublications:newPubs];
        
        if([[NSUserDefaults standardUserDefaults] boolForKey:BDSKEditOnPasteKey])
            [self editPubCmd:nil]; // this will aske the user when there are many pubs
    } else {
        NSBeep();
    }
}

- (BOOL)tableView:(NSTableView *)tv canDuplicateRowsWithIndexes:(NSIndexSet *)rowIndexes {
    if (tv == tableView) {
		return [self hasGroupTypeSelected:BDSKExternalGroupType] == NO && [rowIndexes count] > 0;
    }
    return NO;
}

- (void)tableView:(NSTableView *)tv openParentForItemAtRow:(NSInteger)row{
    if (tv == tableView) {
        BibItem *parent = [[shownPublications objectAtIndex:row] crossrefParent];
        if (parent)
            [self editPub:parent];
    }
}

#pragma mark-
#pragma mark OutlineView data source

- (NSInteger)outlineView:(NSOutlineView *)outlineView numberOfChildrenOfItem:(id)item {
    return item ? [item numberOfChildren] : [groups count];
}

- (id)outlineView:(NSOutlineView *)outlineView child:(NSInteger)idx ofItem:(id)item {
    return item ? [item childAtIndex:idx] : [groups objectAtIndex:idx];
}

- (BOOL)outlineView:(NSOutlineView *)outlineView isItemExpandable:(id)item {
    return 0 != ([item groupType] & BDSKParentGroupType);
}

#pragma mark OutlineView delegate

- (NSView *)outlineView:(NSOutlineView *)outlineView viewForTableColumn:(NSTableColumn *)tableColumn item:(id)item {
    if (0 != ([item groupType] & BDSKParentGroupType)) {
        NSTableCellView *view = [outlineView makeViewWithIdentifier:@"parent" owner:self];
        [view setObjectValue:item];
        return view;
    } else {
        BDSKGroupCellView *view = [outlineView makeViewWithIdentifier:[tableColumn identifier] owner:self];
        
        NSTextField *textField = [view nameField];
        if ([item groupType] == BDSKCategoryGroupType)
            [textField setFormatter:[[BDSKCategoryFormatter alloc] initWithKey:[item key]]];
        else
            [textField setFormatter:nil];
        [(BDSKGroupTextFieldCell *)[textField cell] setDisplayAsColor:[item displayAsColor]];
        [textField setObjectValue:[(BDSKGroup *)item name]];
        [textField setTarget:self];
        
        [self updateCountBubbleForGroup:item inView:view];
        
        [view setObjectValue:item];
        
        return view;
    }
    return nil;
}

- (NSTableRowView *)outlineView:(NSOutlineView *)outlineView rowViewForItem:(id)item {
    if (0 == ([item groupType] & (BDSKParentGroupType | BDSKExternalGroupType))) {
        NSTableRowView *rowView = [outlineView makeViewWithIdentifier:@"rowView" owner:self];
        BOOL highlighted = [[NSUserDefaults standardUserDefaults] boolForKey:BDSKHideGroupHighlightsKey] == NO &&
            [self numberOfSelectedPubs] > 0 &&
            [self hasGroupTypeSelected:BDSKExternalGroupType] == NO &&
            [self isGroupHighlighted:item forSelection:[self selectedPublications]];
        [(BDSKGroupRowView *)rowView setHighlighted:highlighted];
        return rowView;
    }
    return nil;
}

- (void)outlineView:(NSOutlineView *)outlineView didRemoveRowView:(NSTableRowView *)rowView forRow:(NSInteger)row {
    id view = [rowView viewAtColumn:0];
    if ([view isKindOfClass:[BDSKGroupCellView class]])
        [self removeSpinnerFromView:view];
}

- (BOOL)outlineView:(NSOutlineView *)outlineView shouldShowOutlineCellForItem:(id)item {
    return 0 != ([item groupType] & BDSKParentGroupType) && [item groupType] != BDSKLibraryParentGroupType;
}

- (BOOL)outlineView:(NSOutlineView *)outlineView shouldCollapseItem:(id)item {
    return [item isEqual:[groups libraryParent]] == NO;
}

- (BOOL)outlineView:(NSOutlineView *)outlineView shouldSelectItem:(id)item {
    return 0 == ([item groupType] & BDSKParentGroupType);
}

- (BOOL)outlineView:(NSOutlineView *)outlineView isGroupItem:(id)item {
    return 0 != ([item groupType] & BDSKParentGroupType);
}

- (void)outlineViewItemWillExpand:(NSNotification *)notification {
    if (docFlags.ignoreGroupUIChange == NO) {
        BDSKParentGroup *parentGroup = [[notification userInfo] objectForKey:@"NSObject"];
        [parentGroup sortUsingDescriptors:[self groupSortDescriptors]];
    }
}

- (void)outlineViewItemDidCollapse:(NSNotification *)notification {
    if (docFlags.ignoreGroupUIChange == NO) {
        BDSKParentGroup *parentGroup = [[notification userInfo] objectForKey:@"NSObject"];
        [parentGroup sortUsingDescriptors:nil];
        if ([[groupOutlineView selectedRowIndexes] count] == 0)
            [self selectLibraryGroup:nil];
    }
}

- (void)outlineViewSelectionDidChange:(NSNotification *)notification {
    if (docFlags.ignoreGroupUIChange)
        return;
    NSNotification *note = [NSNotification notificationWithName:BDSKGroupTableSelectionChangedNotification object:self];
    [[NSNotificationQueue defaultQueue] enqueueNotification:note postingStyle:NSPostWhenIdle coalesceMask:NSNotificationCoalescingOnName forModes:nil];
    docFlags.aggregateImport = NO;
}

- (CGFloat)outlineView:(NSOutlineView *)ov heightOfRowByItem:(id)item {
    if (ov == groupOutlineView && [item label])
        return [groupOutlineView alternateRowHeight];
    return [ov rowHeight];
}

- (BOOL)outlineView:(BDSKGroupOutlineView *)ov isSingleSelectionItem:(id)item {
    return 0 != ([item groupType] & (BDSKLibraryGroupType | BDSKExternalGroupType));
}

#pragma mark OutlineView dragging source

- (BOOL)outlineView:(NSOutlineView *)outlineView writeItems:(NSArray *)items toPasteboard:(NSPasteboard *)pboard {
    BOOL success = NO;
    NSArray *pubs = nil;
    BDSKSearchGroup *searchGroup = nil;
    
	BDSKPRECONDITION(pboard == [NSPasteboard pasteboardWithName:NSPasteboardNameDrag] || pboard == [NSPasteboard pasteboardWithName:NSPasteboardNameGeneral]);
    
    docFlags.dragFromExternalGroups = NO;
	
    if ([items count] > 1) {
        // multiple dragged rows always are the selected rows
        pubs = groupedPublications;
    } else if ([items count] == 1) {
        // a single row, not necessarily the selected one
        BDSKGroup *group = [items firstObject];
        if (0 == ([group groupType] & BDSKParentGroupType)) {
            if (0 != ([group groupType] & BDSKExternalGroupType)) {
                docFlags.dragFromExternalGroups = YES;
                if ([group groupType] == BDSKSearchGroupType)
                    searchGroup = (BDSKSearchGroup *)group;
                [(BDSKExternalGroup *)group wantsPublicationsImmediately:YES];
            }
            pubs = [group publications];
        }
    }
    if ([pubs count] > 0) {
        // we copy the publication array because we don't want any mutable array of pubs that may change later
        success = [self writePublications:[NSArray arrayWithArray:pubs] forDragCopyType:BDSKDragCopyDefault toPasteboard:pboard];
    } else if (searchGroup) {
        success = [pboard clearContents];
    }
    
    if (success && searchGroup) {
        id item = [[NSFilePromiseProvider alloc] initWithFileType:@"net.sourceforge.bibdesk.bdsksearch" delegate:searchGroup];
            if (([NSEvent standardModifierFlags] & NSEventModifierFlagOption) != 0)
                [item setUserInfo:@"BDSKIncludePassword"];
        if (nil == item || NO == [pboard writeObjects:@[item]])
            success = [pubs count] > 0;
    }
    
    return success;
}

- (void)outlineView:(NSOutlineView *)ov concludeDragOperation:(NSDragOperation)operation {
    [[NSPasteboard pasteboardWithName:NSPasteboardNameDrag] clearContents];
}

- (NSImage *)outlineView:(NSOutlineView *)ov dragImageForItems:(NSArray *)items{ 
    return [self dragImageForPromisedItemsUsingCiteString:nil];
}

#pragma mark OutlineView dragging destination

- (NSDragOperation)outlineView:(NSOutlineView *)outlineView validateDrop:(id <NSDraggingInfo>)info proposedItem:(id)item proposedChildIndex:(NSInteger)idx {
    NSPasteboard *pboard = [info draggingPasteboard];
    id source = [info draggingSource];
    BOOL isDragFromMainTable = [source isEqual:tableView];
    BOOL isDragFromGroupTable = [source isEqual:groupOutlineView];
    BOOL isDragFromDrawer = [source isEqual:[customCiteController tableView]];
    
    // we don't allow local drags from the drawer or on the whole table
    if (isDragFromDrawer || item == nil)
        return NSDragOperationNone;
    
    // drop a file or URL on external groups
    if (0 != ([item groupType] & (BDSKExternalGroupType | BDSKExternalParentGroupType))) {
        if (isDragFromGroupTable ||  [pboard canReadURL] == NO) {
            return NSDragOperationNone;
        } else if ([item groupType] == BDSKWebGroupType && [pboard canReadFileURLOfTypes:nil] == NO){
            return NSDragOperationEvery;
        } else {
            [outlineView setDropItem:[groups externalParent] dropChildIndex:NSOutlineViewDropOnItemIndex];
            return NSDragOperationLink;
        }
    }
    
    BOOL hasPub = [pboard canReadItemWithDataConformingToTypes:@[BDSKPasteboardTypePublications]];
    
    // bail out if no recognizable types
    if (hasPub == NO &&  [pboard canReadURL] == NO && [pboard canReadObjectForClasses:@[[NSString class]] options:@{}] == NO)
        return NSDragOperationNone;
    
    // we don't insert in a particular location
    if (idx != NSOutlineViewDropOnItemIndex) {
        if ([(BDSKParentGroup *)item numberOfChildren] == 0) {
            // here we actually target the parent
            [outlineView setDropItem:item dropChildIndex:NSOutlineViewDropOnItemIndex];
        } else {
            // redirect to a drop on the closest child
            item = [(BDSKParentGroup *)item childAtIndex:MIN((NSInteger)[(BDSKParentGroup *)item numberOfChildren] - 1, idx)];
            [outlineView setDropItem:item dropChildIndex:NSOutlineViewDropOnItemIndex];
        }
    }
    
    if (0 == ([item groupType] & BDSKValidDropTargetGroupType))
        return NSDragOperationNone;
    
    if (isDragFromGroupTable) {
        if (hasPub && docFlags.dragFromExternalGroups)
            return NSDragOperationCopy;
        return NSDragOperationNone;
    }
    
    if (isDragFromMainTable) {
        if (hasPub == NO || [item isEqual:[groups libraryGroup]])
            return NSDragOperationNone;
        else if (docFlags.dragFromExternalGroups)
            return NSDragOperationCopy;
        return NSDragOperationLink;
    }
    
    if (hasPub)
        return NSDragOperationCopy;
    else
        return NSDragOperationEvery;
}

- (BOOL)outlineView:(NSOutlineView *)outlineView acceptDrop:(id <NSDraggingInfo>)info item:(id)item childIndex:(NSInteger)idx {
	
    NSPasteboard *pboard = [info draggingPasteboard];
    
    if (0 != ([item groupType] & (BDSKExternalGroupType | BDSKExternalParentGroupType))) {
        if ([pboard canReadURL] == NO) {
            
            return NO;
            
        } else if ([item groupType] == BDSKWebGroupType && [pboard canReadFileURLOfTypes:nil] == NO) {
            
            NSArray *urls = [pboard readURLs];
            
            for (NSURL *url in urls) {
                if ([url isFileURL] == NO) {
                    [(BDSKWebGroup *)item setURL:url];
                    return YES;
                }
            }
            return NO;
            
        } else {
            
            NSArray *urls = [pboard readURLs];
            
            BDSKGroup *group = nil;
            BDSKGroup *lastGroup = nil;
            BOOL undoable = NO;
            
            for (NSURL *aURL in urls) {
                NSURL *url = aURL;
                if ([url isFileReferenceURL])
                    url = [url filePathURL];
                if ([[url scheme] isEqualToString:BDSKSearchGroupURLScheme] ||
                    ([url isFileURL] && [[url pathExtension] isEqualToString:@"bdsksearch"])) {
                    if ((group = [[BDSKSearchGroup alloc] initWithURL:url])) {
                        [groups addChildGroup:group];
                        lastGroup = group;
                    }
                } else {
                    if ((group = [[BDSKURLGroup alloc] initWithURL:url])) {
                        [groups addChildGroup:group];
                        lastGroup = group;
                        undoable = YES;
                    }
                }
            }
            if (lastGroup) {
                [self selectGroup:lastGroup];
                if (undoable)
                    [[self undoManager] setActionName:NSLocalizedString(@"Add Group", @"Undo action name")];
                return YES;
            } else {
                return NO;
            }
            
        }
    }
    
    if (idx != NSOutlineViewDropOnItemIndex || 0 == ([item groupType] & BDSKValidDropTargetGroupType)) {
        // shouldn't get here at this point
        return NO;
    }
    
    NSArray *pubs = nil;
    id source = [info draggingSource];
    BOOL isDragFromMainTable = [source isEqual:tableView];
    BOOL isDragFromGroupTable = [source isEqual:groupOutlineView];
    BOOL isDragFromDrawer = [source isEqual:[customCiteController tableView]];
    
    if ((isDragFromGroupTable || isDragFromMainTable) && docFlags.dragFromExternalGroups) {
        pubs = [self importPublicationsFromPasteboard:pboard options:BDSKImportAggregate];
    } else if (isDragFromMainTable) {
        // we already have these publications, so we just want to add them to the group, not the document
        pubs = [pboardHelper promisedItemsForPasteboard:pboard];
    } else if (isDragFromGroupTable == NO && isDragFromDrawer == NO) {
        BDSKImportOptions options = (0 == ([item groupType] & BDSKParentGroupType) && [[self selectedGroups] containsObject:item] == NO) ? BDSKImportSelectLibrary : 0;
        pubs = [self importPublicationsFromPasteboard:pboard options:options];
    }
    
    if ([pubs count] == 0)
        return NO;
    
    BDSKGroupType groupType = [item groupType];
    // if dropping on the static group parent, create a new static groups using a common author name or keyword if available
    if (groupType == BDSKStaticParentGroupType) {
        BibItem *aPub = [pubs lastObject];
        NSHashTable *auths = [[NSHashTable alloc] initWithPointerFunctions:[NSPointerFunctions equivalencePointerFunctions] capacity:0];
        NSHashTable *keywords = [[aPub groupsForField:BDSKKeywordsString] copy];
        
        for (NSArray *array in [[aPub people] allValues]) {
            for (BibAuthor *author in array)
                [auths addObject:author];
        }
        for (BibItem *pub in pubs) {
            if ([auths count]) {
                NSHashTable *pubAuths = [[NSHashTable alloc] initWithPointerFunctions:[NSPointerFunctions equivalencePointerFunctions] capacity:0];
                for (NSArray *array in [[pub people] allValues]) {
                    for (BibAuthor *author in array)
                        [pubAuths addObject:author];
                }
                [auths intersectHashTable:pubAuths];
            }
            [keywords intersectHashTable:[pub groupsForField:BDSKKeywordsString]];
        }
        
        NSString *name = NSLocalizedString(@"Group", @"Default group name");
        if ([auths count] > 0)
            name = [[auths anyObject] displayName];
        else if ([keywords count] > 0)
            name = [keywords anyObject];
        BDSKStaticGroup *group = [[BDSKStaticGroup alloc] initWithName:name publications:pubs];
        [groups addChildGroup:group];
        [[self undoManager] setActionName:NSLocalizedString(@"Add Group", @"Undo action name")];
        [self selectGroup:group];
    }  else if (groupType == BDSKStaticGroupType) {
        // add to the group we're dropping on, /not/ the currently selected group
        [(BDSKStaticGroup *)item addPublicationsFromArray:pubs];
        [[self undoManager] setActionName:NSLocalizedString(@"Add To Group", @"Undo action name")];
    }  else if (groupType == BDSKCategoryGroupType) {
        // add to the group we're dropping on, /not/ the currently selected group
        [self addPublications:pubs toGroup:item];
    }
    
    if (isDragFromMainTable == NO && isDragFromGroupTable == NO && isDragFromDrawer == NO && [self hasGroupTypeSelected:BDSKLibraryGroupType] == NO)
        [self selectPublications:pubs];
    
    return YES;
}

#pragma mark TypeSelectHelper delegate

// used for status bar
- (void)outlineView:(NSOutlineView *)ov typeSelectHelper:(BDSKTypeSelectHelper *)typeSelectHelper updateSearchString:(NSString *)searchString{
    if (searchString == nil || (sortKey == nil && tmpSortKey == nil))
        [self updateStatus]; // resets the status line to its default value
    else if ([ov isEqual:groupOutlineView]) 
        [self setStatus:[NSString stringWithFormat:NSLocalizedString(@"Finding group: \"%@\"", @"Status message:Finding group: \"[search string]\""), searchString]];
}

- (void)outlineView:(NSOutlineView *)ov typeSelectHelper:(BDSKTypeSelectHelper *)typeSelectHelper didFailToFindMatchForSearchString:(NSString *)searchString{
    if (sortKey == nil && tmpSortKey == nil)
        [self updateStatus]; // resets the status line to its default value
    else if ([ov isEqual:groupOutlineView]) 
        [self setStatus:[NSString stringWithFormat:NSLocalizedString(@"No group: \"%@\"", @"Status message:No group: \"[search string]\""), searchString]];
}

// This is where we build the list of possible items which the user can select by typing the first few letters. You should return an array of NSStrings.
- (NSArray *)outlineView:(NSOutlineView *)ov typeSelectHelperSelectionStrings:(BDSKTypeSelectHelper *)typeSelectHelper{
    if ([ov isEqual:groupOutlineView]) {
        
        NSInteger i;
		NSInteger groupCount = [ov numberOfRows];
        NSMutableArray *array = [NSMutableArray arrayWithCapacity:groupCount];
        BDSKGroup *group;
        
		BDSKPRECONDITION(groupCount);
        for(i = 0; i < groupCount; i++){
			group = [ov itemAtRow:i];
            [array addObject:0 != ([group groupType] & BDSKParentGroupType) ? @"" : [group displayName]];
		}
        return array;
        
    } else return @[];
}

#pragma mark OutlineView actions

- (void)outlineViewInsertNewline:(NSOutlineView *)ov {
	if (ov == groupOutlineView) {
		[self renameGroupAction:nil];
	}
}

- (void)outlineView:(NSOutlineView *)ov deleteItems:(NSArray *)items {
	if (ov == groupOutlineView) {
		[self removeGroups:items];
	}
}

- (BOOL)outlineView:(NSOutlineView *)ov canDeleteItems:(NSArray *)items {
	if (ov == groupOutlineView) {
        return NSNotFound != [items indexOfObjectPassingTest:^BOOL(id obj, NSUInteger idx, BOOL *stop){
            return 0 != ([obj groupType] & BDSKRemovableGroupType);
        }];
	}
    return NO;
}

- (void)outlineView:(NSOutlineView *)ov duplicateItems:(NSArray *)items {
	// the items are always the selected groups
	if (ov == groupOutlineView) {
        NSArray *newGroups = [[NSArray alloc] initWithArray:[self selectedGroups] copyItems:YES];
        for (id group in newGroups) {
            if (([group groupType] & BDSKRemovableGroupType) != 0)
                [groups addChildGroup:group];
        }
        [self selectGroups:newGroups];
    } else {
        NSBeep();
    }
}

- (BOOL)outlineView:(NSOutlineView *)ov canDuplicateItems:(NSArray *)items {
	if (ov == groupOutlineView)
		return [self hasGroupTypeSelected:~BDSKRemovableGroupType] == NO;
    return NO;
}

#pragma mark -
#pragma mark NSControlTextEditingDelegate

- (BOOL)control:(NSControl *)control textShouldBeginEditing:(NSText *)fieldEditor {
    NSInteger row = [groupOutlineView rowForView:control];
    if (row == -1)
        return YES;
    
    BDSKGroup *group = [groupOutlineView itemAtRow:row];
    if ([group isNameEditable] == NO)
        return NO;
    else if ([[NSUserDefaults standardUserDefaults] boolForKey:BDSKWarnOnRenameGroupKey] == NO || [group groupType] != BDSKCategoryGroupType)
        return YES;
    
    NSAlert *alert = [[NSAlert alloc] init];
    [alert setMessageText:NSLocalizedString(@"Warning", @"Message in alert dialog")];
    [alert setInformativeText:[NSString stringWithFormat:NSLocalizedString(@"This action will change the %@ field in %ld items. Do you want to proceed?", @"Informative text in alert dialog"), [[(BDSKCategoryGroup *)group key] localizedFieldName], (long)[groupedPublications count]]];
    [alert addButtonWithTitle:NSLocalizedString(@"OK", @"Button title")];
    [alert addButtonWithTitle:NSLocalizedString(@"Cancel", @"Button title")];
    [alert setShowsSuppressionButton:YES];
    
    NSInteger rv = [alert runModal];
    if ([[alert suppressionButton] state] == NSControlStateValueOn)
        [[NSUserDefaults standardUserDefaults] setBool:NO forKey:BDSKWarnOnRenameGroupKey];
    return (rv == NSAlertFirstButtonReturn);
}

#pragma mark -
#pragma mark BDSKItemPasteboardHelper delegate

- (void)pasteboardHelperWillBeginGenerating:(BDSKItemPasteboardHelper *)helper{
    [self setStatus:[NSLocalizedString(@"Generating data. Please wait", @"Status message when generating drag/paste data") stringByAppendingEllipsis]];
    [statusBar setProgressIndicatorStyle:BDSKProgressIndicatorStyleIndeterminate];
}

- (void)pasteboardHelperDidEndGenerating:(BDSKItemPasteboardHelper *)helper{
    [statusBar setProgressIndicatorStyle:BDSKProgressIndicatorStyleNone];
    [self updateStatus];
}

- (NSString *)pasteboardHelper:(BDSKItemPasteboardHelper *)pboardHelper bibTeXStringForItems:(NSArray *)items{
    return [self previewBibTeXStringForPublications:items];
}

#pragma mark -
#pragma mark FVFileView data source and delegate

- (NSString *)fileView:(FVFileView *)aFileView subtitleAtIndex:(NSUInteger)anIndex {
    return [[[self shownFiles] objectAtIndex:anIndex] valueForKey:@"string"];
}

- (NSUInteger)numberOfURLsInFileView:(FVFileView *)aFileView {
    return [[self shownFiles] count];
}

- (NSURL *)fileView:(FVFileView *)aFileView URLAtIndex:(NSUInteger)anIndex {
    return [[[self shownFiles] objectAtIndex:anIndex] valueForKey:@"URL"];
}

- (BOOL)fileView:(FVFileView *)aFileView shouldOpenURL:(NSURL *)aURL {
    NSString *searchString = nil;
    if ([self displaysControlView:BDSKControlViewFileSearch] && [aURL isFileURL])
        searchString = [self searchString];
    if ([NSString isEmptyString:searchString])
        return NO == [[NSWorkspace sharedWorkspace] openURLWithDefaultApp:aURL];
    else
        return NO == [[NSWorkspace sharedWorkspace] openURLs:@[aURL] withSearchString:searchString];
}

- (void)fileView:(FVFileView *)aFileView willPopUpMenu:(NSMenu *)menu onIconAtIndex:(NSUInteger)anIndex {
    NSURL *theURL = anIndex == NSNotFound ? nil : [[[self shownFiles] objectAtIndex:anIndex] valueForKey:@"URL"];
    NSInteger i;
    NSMenuItem *item;
    
    if (theURL && [[aFileView selectionIndexes] count] <= 1) {
        NSString *searchString = [theURL isFileURL] && [self displaysControlView:BDSKControlViewFileSearch] ? [self searchString] : nil;
        i = [menu indexOfItemWithTag:FVOpenMenuItemTag];
        if (i != -1) {
            [menu insertItemWithTitle:NSLocalizedString(@"Open With", @"Menu item title")
       andSubmenuOfApplicationsForURL:theURL searchString:searchString atIndex:++i];
            
            if ([theURL isFileURL]) {
                i = [menu indexOfItemWithTag:FVRevealMenuItemTag];
                item = [menu insertItemWithTitle:[NSLocalizedString(@"Skim Notes",@"Menu item title: Skim Note...") stringByAppendingEllipsis]
                                          action:@selector(showNotesForLinkedFile:)
                                   keyEquivalent:@""
                                         atIndex:++i];
                [item setRepresentedObject:@[theURL]];
                
                item = [menu insertItemWithTitle:[NSLocalizedString(@"Copy Skim Notes",@"Menu item title: Copy Skim Notes...") stringByAppendingEllipsis]
                                          action:@selector(copyNotesForLinkedFile:)
                                   keyEquivalent:@""
                                         atIndex:++i];
                [item setRepresentedObject:@[theURL]];
            }
        }
    }
    
    if ([self singleSelectedPublication] && docFlags.showingURLFields == NO) {
        i = [menu indexOfItemWithTag:FVRemoveMenuItemTag];
        if (i != NSNotFound && theURL && [[aFileView selectionIndexes] count] == 1) {
            if ([theURL isFileURL]) {
                item = [menu insertItemWithTitle:NSLocalizedString(@"Move To Trash", @"Menu item title")
                                          action:@selector(trashLinkedFile:)
                                   keyEquivalent:@""
                                         atIndex:++i];
                [item setRepresentedObject:[NSNumber numberWithUnsignedInteger:anIndex]];
                
                item = [menu insertItemWithTitle:[NSLocalizedString(@"Replace File", @"Menu item title") stringByAppendingEllipsis]
                                          action:@selector(chooseLinkedFile:)
                                   keyEquivalent:@""
                                         atIndex:++i];
                [item setRepresentedObject:[NSNumber numberWithUnsignedInteger:anIndex]];
            } else {
                item = [menu insertItemWithTitle:[NSLocalizedString(@"Replace URL", @"Menu item title") stringByAppendingEllipsis]
                                          action:@selector(chooseLinkedURL:)
                                   keyEquivalent:@""
                                         atIndex:++i];
                [item setRepresentedObject:[NSNumber numberWithUnsignedInteger:anIndex]];
            }
        }
        
        [menu addItem:[NSMenuItem separatorItem]];
        
        [menu addItemWithTitle:[NSLocalizedString(@"Choose File", @"Menu item title") stringByAppendingEllipsis]
                        action:@selector(chooseLinkedFile:)
                 keyEquivalent:@""];
        
        [menu addItemWithTitle:[NSLocalizedString(@"Choose URL", @"Menu item title") stringByAppendingEllipsis]
                        action:@selector(chooseLinkedURL:)
                 keyEquivalent:@""];
    }
}

- (BOOL)fileView:(FVFileView *)aFileView moveURLsAtIndexes:(NSIndexSet *)aSet toIndex:(NSUInteger)anIndex forDrop:(id <NSDraggingInfo>)info dropOperation:(FVDropOperation)operation {
    BDSKASSERT(anIndex != NSNotFound);
    BibItem *publication = [self singleSelectedPublication];
    if (publication) {
        anIndex -= [aSet countOfIndexesInRange:NSMakeRange(0, anIndex)];
        [publication moveFilesAtIndexes:aSet toIndexes:[NSIndexSet indexSetWithIndexesInRange:NSMakeRange(anIndex, [aSet count])]];
        return YES;
    }
    return NO;
}

- (BOOL)fileView:(FVFileView *)aFileView replaceURLAtIndex:(NSUInteger)anIndex withURL:(NSURL *)newURL forDrop:(id <NSDraggingInfo>)info dropOperation:(FVDropOperation)operation {
    BibItem *publication = [self singleSelectedPublication];
    if (publication == nil)
        return NO;
    
    BDSKLinkedFile *aFile = [BDSKLinkedFile linkedFileWithURL:newURL delegate:publication];
    if (aFile == nil)
        return NO;
    
    NSURL *oldURL = [[publication objectInFilesAtIndex:anIndex] URL];
    
    [publication replaceObjectInFilesAtIndex:anIndex withObject:aFile];
    if (oldURL)
        [self userRemovedURL:oldURL forPublication:publication];
    [self userAddedURL:newURL forPublication:publication];
    if ((info == nil || ([NSEvent standardModifierFlags] & NSEventModifierFlagCommand) == 0) && [aFile isFile])
        [publication autoFileLinkedFile:aFile];
    
    return YES;
}

- (BOOL)fileView:(FVFileView *)aFileView insertURLs:(NSArray *)absoluteURLs atIndexes:(NSIndexSet *)aSet forDrop:(id <NSDraggingInfo>)info dropOperation:(FVDropOperation)operation {
    BibItem *publication = [self singleSelectedPublication];
    if (publication == nil)
        return NO;
    
    NSMutableArray *files = [NSMutableArray array];
    
    for (NSURL *aURL in absoluteURLs) {
        BDSKLinkedFile *aFile = [BDSKLinkedFile linkedFileWithURL:aURL delegate:publication];
        if (aFile == nil) {
            NSBeep();
            return NO;
        }
        [files addObject:aFile];
    }
    
    [publication insertFiles:files atIndexes:aSet];
    
    for (NSURL *aURL in absoluteURLs)
        [self userAddedURL:aURL forPublication:publication];
    
    if (info == nil || ([NSEvent standardModifierFlags] & NSEventModifierFlagCommand) == 0) {
        for (BDSKLinkedFile *aFile in files) {
            if ([aFile isFile])
                [publication autoFileLinkedFile:aFile];
        }
    }
    
    return YES;
}

- (void)trashFiles:(NSArray *)fileURLs {
    [[NSWorkspace sharedWorkspace] recycleURLs:fileURLs completionHandler:nil];
}

- (void)publication:(BibItem *)publication deleteURLsAtIndexes:(NSIndexSet *)indexSet moveToTrash:(BDSKMoveToTrashOption)moveToTrash{
    NSMutableArray *URLs = [NSMutableArray array];
    NSMutableArray *fileURLs = moveToTrash == BDSKMoveToTrashNo ? nil : [NSMutableArray array];
    [indexSet enumerateIndexesUsingBlock:^(NSUInteger idx, BOOL *stop){
        NSURL *aURL = [[publication objectInFilesAtIndex:idx] URL];
        if (aURL)
            [URLs addObject:aURL];
        if ([aURL isFileURL])
            [fileURLs addObject:aURL];
    }];
    [publication removeFilesAtIndexes:indexSet];
    for (NSURL *aURL in URLs)
        [self userRemovedURL:aURL forPublication:publication];
    if ([fileURLs count]) {
        if (moveToTrash == BDSKMoveToTrashYes) {
            [self trashFiles:fileURLs];
        } else if (moveToTrash == BDSKMoveToTrashAsk) {
            NSAlert *alert = [[NSAlert alloc] init];
            [alert setMessageText:NSLocalizedString(@"Move Files to Trash?", @"Message in alert dialog when deleting a file")];
            [alert setInformativeText:NSLocalizedString(@"Do you want to move the removed files to the trash?", @"Informative text in alert dialog")];
            [alert addButtonWithTitle:NSLocalizedString(@"No", @"Button title")];
            [alert addButtonWithTitle:NSLocalizedString(@"Yes", @"Button title")];
            [alert setShowsSuppressionButton:YES];
            [alert beginSheetModalForWindow:documentWindow completionHandler:^(NSModalResponse returnCode){
                if ([[alert suppressionButton] state] == NSControlStateValueOn)
                    [[NSUserDefaults standardUserDefaults] setBool:NO forKey:BDSKAskToTrashFilesKey];
                if (returnCode == NSAlertSecondButtonReturn)
                    [self trashFiles:fileURLs];
            }];
        }
    }
}

- (BOOL)fileView:(FVFileView *)aFileView deleteURLsAtIndexes:(NSIndexSet *)indexSet {
    BibItem *publication = [self singleSelectedPublication];
    if (publication == nil)
        return NO;
    
    NSInteger moveToTrash = [[NSUserDefaults standardUserDefaults] boolForKey:BDSKAskToTrashFilesKey] ? BDSKMoveToTrashAsk : BDSKMoveToTrashNo;
    [self publication:publication deleteURLsAtIndexes:indexSet moveToTrash:moveToTrash];
    return YES;
}

- (NSDragOperation)fileView:(FVFileView *)aFileView validateDrop:(id <NSDraggingInfo>)info proposedIndex:(NSUInteger)anIndex proposedDropOperation:(FVDropOperation)dropOperation proposedDragOperation:(NSDragOperation)dragOperation {
    BibItem *publication = [self singleSelectedPublication];
    if (publication == nil)
        return NSDragOperationNone;
    
    NSDragOperation dragOp = dragOperation;
    if ([[info draggingSource] isEqual:aFileView] && dropOperation == FVDropOn && dragOperation != NSDragOperationCopy) {
        // redirect local drop on icon and drop on view
        NSIndexSet *dragIndexes = [aFileView selectionIndexes];
        NSUInteger firstIndex = [dragIndexes firstIndex], endIndex = [dragIndexes lastIndex] + 1, count = [publication countOfFiles];
        if (anIndex == NSNotFound)
            anIndex = count;
        // if we're dragging a continuous range, don't move when we drop on that range
        if ([dragIndexes count] != endIndex - firstIndex || anIndex < firstIndex || anIndex > endIndex) {
            dragOp = NSDragOperationMove;
            if (anIndex == count) // note that the count must be > 0, or we wouldn't have a local drag
                [aFileView setDropIndex:count - 1 dropOperation:FVDropAfter];
            else
                [aFileView setDropIndex:anIndex dropOperation:FVDropBefore];
        }
    } else if (dragOperation == NSDragOperationLink && ([NSEvent standardModifierFlags] & NSEventModifierFlagCommand) == 0) {
        dragOp = NSDragOperationGeneric;
    }
    return dragOp;
}

- (BOOL)fileView:(FVFileView *)aFileView shouldDownloadURL:(NSURL *)aURL atIndex:(NSUInteger)anIndex replace:(BOOL)replace {
    // there should only be a single item selected when we get this
    BibItem *publication = [self singleSelectedPublication];
    if (publication) {
        BDSKLinkedFile *linkedFile = [publication objectInFilesAtIndex:anIndex];
        [publication downloadLinkedFile:linkedFile options:replace ? BDSKDownloadReplace : BDSKDownloadDefault];
    }
    return NO;
}

@end
