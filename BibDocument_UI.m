//
//  BibDocument_UI.m
//  Bibdesk
//
//  Created by Christiaan Hofman on 5/26/09.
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

#import "BibDocument_UI.h"
#import "BibDocument_Groups.h"
#import "BibDocument_Search.h"
#import "BibDocument_Actions.h"
#import "BibDocument_DataSource.h"
#import "BibItem.h"
#import "BDSKGroup.h"
#import "BDSKSearchGroup.h"
#import "BDSKParentGroup.h"
#import "BDSKLinkedFile.h"
#import "BDSKStringConstants.h"
#import "BDSKTypeManager.h"
#import "BDSKPublicationsArray.h"
#import <Quartz/Quartz.h>
#import <FileView/FileView.h>
#import "BDSKGroupOutlineView.h"
#import "BDSKMainTableView.h"
#import "BDSKEdgeView.h"
#import "BDSKPreviewer.h"
#import "BDSKTeXTask.h"
#import "BDSKTemplate.h"
#import "BDSKDocumentPreviewController.h"
#import "BDSKFileContentSearchController.h"
#import "NSArray_BDSKExtensions.h"
#import "NSWindowController_BDSKExtensions.h"
#import "NSImage_BDSKExtensions.h"
#import "NSEvent_BDSKExtensions.h"
#import "BDSKButtonBar.h"
#import "NSMenu_BDSKExtensions.h"
#import "BDSKGroupsArray.h"
#import "NSTableView_BDSKExtensions.h"
#import "BDSKMacroResolver.h"
#import "NSString_BDSKExtensions.h"
#import "BDSKServerInfo.h"
#import "NSColor_BDSKExtensions.h"
#import "NSGeometry_BDSKExtensions.h"
#import "BDSKRatingButton.h"
#import "NSObject_BDSKExtensions.h"
#import "BDSKSmartGroup.h"
#import "BDSKColorLabelWell.h"
#import "BDSKSearchGroupViewController.h"
#import "BDSKWebGroupViewController.h"
#import "BDSKCustomCiteDrawerController.h"
#import "NSAnimationContext_BDSKExtensions.h"
#import "NSView_BDSKExtensions.h"
#import "BDSKGroupCellView.h"
#import "BDSKStatusBar.h"
#import "BDSKEditor.h"
#import "BDSKDocumentController.h"

static char BDSKDocumentFileViewObservationContext;
static char BDSKDocumentOutlineViewObservationContext;
static char BDSKDocumentDefaultsObservationContext;

enum {
    BDSKItemChangedGroupFieldMask = 1 << 0,
    BDSKItemChangedSmartGroupMask = 1 << 1,
    BDSKItemChangedSearchKeyMask  = 1 << 2,
    BDSKItemChangedSortKeyMask    = 1 << 3,
    BDSKItemChangedFilesMask      = 1 << 4,
    BDSKItemChangedFieldMask      = 1 << 5
};

#define BDSKGroupPaneWidthKey   @"BDSKGroupPaneWidth"
#define BDSKSidebarWidthKey     @"BDSKSidebarWidth"
#define BDSKMainTableSplitViewFractionKey @"BDSKMainTableSplitViewFractionKey"

#pragma mark -

@interface BDSKFileViewObject : NSObject {
    NSURL *URL;
    NSString *string;
}
- (instancetype)initWithURL:(NSURL *)aURL string:(NSString *)aString;
@property(nonatomic, readonly) NSURL *URL;
@property(nonatomic, readonly) NSString *string;
@end

#pragma mark -

@implementation BibDocument (UI)

#pragma mark Preview updating

- (void)updateSharedPreviewerIfNeeded {
    if ([[NSUserDefaults standardUserDefaults] boolForKey:BDSKUsesTeXKey] &&
        [BDSKPreviewer isSharedPreviewerVisible] &&
        [[[NSDocumentController sharedDocumentController] mainDocument] isEqual:self])
        [self updatePreviewer:[BDSKPreviewer sharedPreviewer]];
}

- (void)doUpdatePreviews{
    // we can be called from a queue after the document was closed
    if (docFlags.isDocumentClosed)
        return;

    BDSKASSERT([NSThread isMainThread]);
    
    //take care of the preview field (NSTextView below the pub table); if the enumerator is nil, the view will get cleared out
    [bottomPreviewController updatePreview];
    [sidePreviewController updatePreview];
    
    [self updateSharedPreviewerIfNeeded];
}

- (void)updatePreviews{
    // Coalesce these messages here, since something like select all -> generate cite keys will force a preview update for every
    // changed key, so we have to update all the previews each time.  This should be safer than using cancelPrevious... since those
    // don't get performed on the main thread (apparently), and can lead to problems.
    if (docFlags.isDocumentClosed == NO && [documentWindow isVisible]) {
        [self performSelectorOnce:@selector(doUpdatePreviews) withObject:nil afterDelay:0.0];
    }
}

- (void)updatePreviewer:(BDSKPreviewer *)previewer{
    NSArray *items = [self selectedPublications];
    if ([items count])
        [previewer updateWithBibTeXString:[self previewBibTeXStringForPublications:items] citeKeys:[items valueForKey:@"citeKey"]];
    else
        [previewer updateWithoutBibTeXString];
}

#pragma mark FVFileView

- (NSArray *)shownFiles {
    if (shownFiles == nil) {
        if ([self displaysControlView:BDSKControlViewFileSearch]) {
            shownFiles = [[fileSearchController selectedResults] mutableCopy];
        } else {
            NSArray *selPubs = [self selectedPublications];
            if (selPubs) {
                shownFiles = [[NSMutableArray alloc] initWithCapacity:[selPubs count]];
                if (docFlags.showingURLFields) {
                    BibItem *pub = [selPubs firstObject];
                    NSURL *url;
                    if ((url = [pub localFileURLForField:BDSKLocalUrlString])) {
                        BDSKFileViewObject *obj = [[BDSKFileViewObject alloc] initWithURL:url string:[pub displayTitle]];
                        [shownFiles addObject:obj];
                    }
                    if ((url = [pub remoteURLForField:BDSKUrlString])) {
                        BDSKFileViewObject *obj = [[BDSKFileViewObject alloc] initWithURL:url string:[pub displayTitle]];
                        [shownFiles addObject:obj];
                    }
                } else {
                    for (BibItem *pub in selPubs) {
                        NSString *title = [pub displayTitle];
                        for (BDSKLinkedFile *file in [pub files]) {
                            BDSKFileViewObject *obj = [[BDSKFileViewObject alloc] initWithURL:[file displayURL] string:title];
                            [shownFiles addObject:obj];
                        }
                    }
                }
            }
        }
    }
    return shownFiles;
}

- (void)updateFileViews {
    shownFiles = nil;
    
    [[sidePreviewController fileView] reloadIcons];
    [[bottomPreviewController fileView] reloadIcons];
}

#pragma mark Search string

- (NSString *)searchString {
    return [searchField stringValue];
}

- (void)setSearchString:(NSString *)searchString {
    NSParameterAssert(searchString != nil);
    if([[searchField stringValue] isEqualToString:searchString] == NO){
        [searchField setStringValue:searchString];
        [self search:nil];
    }
}

#pragma mark Status bar

- (void)setStatus:(NSString *)status {
	[statusBar setStringValue:status];
}

- (void)updateStatus{
	NSMutableString *statusStr = [[NSMutableString alloc] init];
	NSString *ofStr = NSLocalizedString(@"of", @"partial status message: [number] of [number] publications");
    
    if ([self displaysControlView:BDSKControlViewFileSearch]) {
        
        NSInteger shownItemsCount = [[fileSearchController filteredResults] count];
        NSInteger totalItemsCount = [[fileSearchController results] count];
        
        [statusStr appendFormat:@"%ld %@", (long)shownItemsCount, (shownItemsCount == 1) ? NSLocalizedString(@"item", @"item, in status message") : NSLocalizedString(@"items", @"items, in status message")];
        
        if (shownItemsCount != totalItemsCount) {
            NSString *groupStr = ([groupOutlineView numberOfSelectedRows] == 1) ?
                [NSString stringWithFormat:@"%@ \"%@\"", NSLocalizedString(@"in group", @"Partial status message"), [[[self selectedGroups] lastObject] displayName]] :
                NSLocalizedString(@"in multiple groups", @"Partial status message");
            [statusStr appendFormat:@" %@ (%@ %ld)", groupStr, ofStr, (long)totalItemsCount];
        }
        
    } else if ([[[self selectedGroups] firstObject] failedDownload]) {
        
        [statusStr setString:[[[self selectedGroups] firstObject] errorMessage] ?: @""];
        
    } else {
        
        NSInteger shownPubsCount = [shownPublications count];
        NSInteger groupPubsCount = [groupedPublications count];
        NSInteger totalPubsCount = [publications count];
        
        if (shownPubsCount != groupPubsCount) { 
            [statusStr appendFormat:@"%ld %@ ", (long)shownPubsCount, ofStr];
        }
        [statusStr appendFormat:@"%ld %@", (long)groupPubsCount, (groupPubsCount == 1) ? NSLocalizedString(@"publication", @"publication, in status message") : NSLocalizedString(@"publications", @"publications, in status message")];
        // we can have only a single external group selected at a time
        if ([self hasGroupTypeSelected:BDSKWebGroupType]) {
            [statusStr appendFormat:@" %@", NSLocalizedString(@"in web group", @"Partial status message")];
        } else if ([self hasGroupTypeSelected:BDSKSharedGroupType]) {
            [statusStr appendFormat:@" %@ \"%@\"", NSLocalizedString(@"in shared group", @"Partial status message"), [[[self selectedGroups] lastObject] displayName]];
        } else if ([self hasGroupTypeSelected:BDSKURLGroupType]) {
            [statusStr appendFormat:@" %@ \"%@\"", NSLocalizedString(@"in external file group", @"Partial status message"), [[[self selectedGroups] lastObject] displayName]];
        } else if ([self hasGroupTypeSelected:BDSKScriptGroupType]) {
            [statusStr appendFormat:@" %@ \"%@\"", NSLocalizedString(@"in script group", @"Partial status message"), [[[self selectedGroups] lastObject] displayName]];
        } else if ([self hasGroupTypeSelected:BDSKSearchGroupType]) {
            BDSKSearchGroup *group = [[self selectedGroups] firstObject];
            [statusStr appendFormat:NSLocalizedString(@" in \"%@\" search group.", @"Partial status message"), [[group serverInfo] name]];
            NSInteger matchCount = [group numberOfAvailableResults];
            if (matchCount != 0)
                [statusStr appendString:@" "];
            if (matchCount == 1)
                [statusStr appendString:NSLocalizedString(@"There was 1 match.", @"Partial status message")];
            else if (matchCount > 1)
                [statusStr appendFormat:NSLocalizedString(@"There were %ld matches.", @"Partial status message"), (long)matchCount];
            if ([group hasMoreResults])
                [statusStr appendFormat:@" %@", NSLocalizedString(@"Hit \"Search\" to load more.", @"Partial status message")];
            else if (groupPubsCount < matchCount)
                [statusStr appendFormat:@" %@", NSLocalizedString(@"Some results could not be parsed.", @"Partial status message")];
        } else if (groupPubsCount != totalPubsCount) {
            NSString *groupStr = ([groupOutlineView numberOfSelectedRows] == 1) ?
                [NSString stringWithFormat:@"%@ \"%@\"", NSLocalizedString(@"in group", @"Partial status message"), [[[self selectedGroups] lastObject] displayName]] :
                NSLocalizedString(@"in multiple groups", @"Partial status message");
            [statusStr appendFormat:@" %@ (%@ %ld)", groupStr, ofStr, (long)totalPubsCount];
        }
        
    }
    
	[self setStatus:statusStr];
}

#pragma mark Control view animation

- (NSView *)controlView:(BDSKControlView)controlViewMask {
    switch (controlViewMask) {
        case BDSKControlViewSearch:      return searchButtonEdgeView;
        case BDSKControlViewFileIndex:   return [fileSearchController controlView];
        case BDSKControlViewSearchGroup: return [searchGroupViewController view];
        case BDSKControlViewWebGroup:    return [webGroupViewController view];
        case BDSKControlViewFileSearch:  return [[fileSearchController tableView] enclosingScrollView];
        default: return nil;
    }
}

- (void)updateControlViews {
    [[self class] cancelPreviousPerformRequestsWithTarget:self selector:_cmd object:nil];
    if (docFlags.isAnimating)
        return;
    
    BDSKControlView currentMask = 0;
    BDSKControlView control;
    for (control = BDSKControlViewSearch; control <= BDSKControlViewFileSearch; control <<= 1) {
        if ([[self controlView:control] window])
            currentMask |= control;
    }
    if (currentMask == controlViewDisplay)
        return;
     
    NSInteger addMask = ~currentMask & controlViewDisplay;
    NSInteger removeMask = currentMask & ~controlViewDisplay;
    NSMutableArray *oldViews = [[controlContentView subviews] mutableCopy];
    NSMutableArray *topViews = [NSMutableArray array];
    NSMutableArray *bottomViews = [NSMutableArray array];
    BOOL isRemove = NO;
    BOOL isAdd = NO;
    
    if ((removeMask & ~BDSKControlViewFileSearch)) {
        for (NSView *view in oldViews) {
            if (([view tag] & removeMask))
                [topViews insertObject:view atIndex:0];
            else
                break;
        }
        if ([topViews count] < [oldViews count]) {
            for (NSView *view in [oldViews reverseObjectEnumerator]) {
                if (([view tag] & removeMask))
                    [bottomViews insertObject:view atIndex:0];
                else
                    break;
            }
        }
        isRemove = ([topViews count] + [bottomViews count] > 0);
        if (isRemove == NO) {
            // the control view to remove is in the middle
            // this should never happen as we should have at most 2 control views
            NSInteger i = [oldViews count] - 1;
            while (i-- > 1) {
                BDSKEdgeView *view = [oldViews objectAtIndex:i];
                if (([view tag] & removeMask) == 0) continue;
                if (@available(macOS 10.14, *))
                    [view reflectScrollView:nil animate:NO];
                [view removeFromSuperview];
                [oldViews removeObjectAtIndex:i];
                [[[[oldViews objectAtIndex:i] topAnchor] constraintEqualToAnchor:[[oldViews objectAtIndex:i - 1] bottomAnchor]] setActive:YES];
            }
            [self updateControlViews];
            return;
        }
    } else if ((addMask & ~BDSKControlViewFileSearch)) {
        for (control = BDSKControlViewSearch; control < BDSKControlViewFileSearch; control <<= 1) {
            if ((addMask & control) == 0) continue;
            NSView *view = [self controlView:control];
            [(BDSKEdgeView *)view setTag:control];
            if ((control == BDSKControlViewSearch) || [oldViews count] == 0)
                [topViews insertObject:view atIndex:0];
            else
                [bottomViews addObject:view];

        }
        isAdd = ([topViews count] + [bottomViews count] > 0);
    }
    
    NSScrollView *oldView = nil;
    NSScrollView *newView = nil;
    NSView *contentView = nil;
    NSArray *viewConstraints = nil;
    
    if ((addMask & BDSKControlViewFileSearch)) {
        oldView = [tableView enclosingScrollView];
        newView = [[fileSearchController tableView] enclosingScrollView];
    } else if ((removeMask & BDSKControlViewFileSearch)) {
        oldView = [[fileSearchController tableView] enclosingScrollView];
        newView = [tableView enclosingScrollView];
    }
    if (newView) {
        contentView = [oldView superview];
        viewConstraints = @[
            [[newView leadingAnchor] constraintEqualToAnchor:[contentView leadingAnchor]],
            [[contentView trailingAnchor] constraintEqualToAnchor:[newView trailingAnchor]],
            [[newView topAnchor] constraintEqualToAnchor:[contentView topAnchor] constant:-1],
            [[contentView bottomAnchor] constraintEqualToAnchor:[newView bottomAnchor]]];
    }
    
    NSTimeInterval duration = [NSAnimationContext defaultAnimationTimeInterval];
    
    NSLayoutConstraint *topConstraint = nil;
    NSLayoutConstraint *bottomConstraint = nil;
    CGFloat topOffset = 0.0;
    CGFloat bottomOffset = 0.0;
    NSMutableArray *newConstraints = [NSMutableArray array];
    
    if ([topViews count]) {
        if ([oldViews count]) {
            BDSKASSERT([controlContentViewTopOrHeightConstraint firstAttribute] == NSLayoutAttributeTop);
            topConstraint = controlContentViewTopOrHeightConstraint;
        }
        if (duration > 0.0) {
            for (NSView *view in topViews)
                topOffset += [view fittingSize].height;
        }
    }
    if ([bottomViews count]) {
        if ([oldViews count])
            bottomConstraint = controlContentViewBottomConstraint;
        if (duration > 0.0) {
            for (NSView *view in bottomViews)
                bottomOffset += [view fittingSize].height;
        }
    }
    
    if (isAdd) {
        
        NSScrollView *reflectedView = nil;
        if (@available(macOS 10.14, *))
            reflectedView = [(controlViewDisplay & BDSKControlViewFileSearch) ? [fileSearchController tableView] : tableView enclosingScrollView];
        if ([oldViews count] == 0) {
            BDSKASSERT([controlContentViewTopOrHeightConstraint firstAttribute] == NSLayoutAttributeHeight);
            [controlContentViewTopOrHeightConstraint setActive:NO];
            controlContentViewTopOrHeightConstraint = nil;
        }
        
        if ([topViews count]) {
            NSView *prevView = [oldViews firstObject];
            for (NSView *view in topViews) {
                [view setTranslatesAutoresizingMaskIntoConstraints:NO];
                [controlContentView addSubview:view positioned:NSWindowBelow relativeTo:nil];
                [newConstraints addObject:[[view leadingAnchor] constraintEqualToAnchor:[controlContentView leadingAnchor]]];
                [newConstraints addObject:[[controlContentView trailingAnchor] constraintEqualToAnchor:[view trailingAnchor]]];
                if (prevView) {
                    [newConstraints addObject:[[prevView topAnchor] constraintEqualToAnchor:[view bottomAnchor]]];
                } else if ([bottomViews count] == 0) {
                    controlContentViewBottomConstraint = [[controlContentView bottomAnchor] constraintEqualToAnchor:[view bottomAnchor]];
                    [newConstraints addObject:controlContentViewBottomConstraint];
                }
                prevView = view;
                if (reflectedView)
                    [(BDSKEdgeView *)view reflectScrollView:reflectedView animate:NO];
            }
            if (topConstraint)
                [topConstraint setActive:NO];
            topConstraint = controlContentViewTopOrHeightConstraint = [[prevView topAnchor] constraintEqualToAnchor:[controlContentView topAnchor] constant:-topOffset];
            [newConstraints addObject:topConstraint];
        }
        
        if ([bottomViews count]) {
            NSView *prevView = [oldViews lastObject] ?: [topViews firstObject];
            for (NSView *view in bottomViews) {
                [view setTranslatesAutoresizingMaskIntoConstraints:NO];
                [controlContentView addSubview:view positioned:NSWindowAbove relativeTo:nil];
                [newConstraints addObject:[[view leadingAnchor] constraintEqualToAnchor:[controlContentView leadingAnchor]]];
                [newConstraints addObject:[[controlContentView trailingAnchor] constraintEqualToAnchor:[view trailingAnchor]]];
                if (prevView) {
                    [newConstraints addObject:[[view topAnchor] constraintEqualToAnchor:[prevView bottomAnchor]]];
                } else {
                    controlContentViewTopOrHeightConstraint = [[view topAnchor] constraintEqualToAnchor:[controlContentView topAnchor]];
                    [newConstraints addObject:controlContentViewTopOrHeightConstraint];
                }
                prevView = view;
                if (reflectedView)
                    [(BDSKEdgeView *)view reflectScrollView:reflectedView animate:NO];
            }
            if (bottomConstraint)
                [bottomConstraint setActive:NO];
            bottomConstraint = controlContentViewBottomConstraint = [[controlContentView bottomAnchor] constraintEqualToAnchor:[prevView bottomAnchor] constant:-bottomOffset];
            [newConstraints addObject:bottomConstraint];
        }
        [NSLayoutConstraint activateConstraints:newConstraints];
        
        topOffset = bottomOffset = 0.0;
        
    } else if (isRemove) {
        
        if ([topViews count] + [bottomViews count] == [oldViews count]) {
            controlContentViewTopOrHeightConstraint = [[controlContentView heightAnchor] constraintEqualToConstant:0.0];
            controlContentViewBottomConstraint = nil;
            [newConstraints addObject:controlContentViewTopOrHeightConstraint];
        } else {
            if ([topViews count]) {
                NSView *view = [oldViews objectAtIndex:[topViews count]];
                controlContentViewTopOrHeightConstraint = [[view topAnchor] constraintEqualToAnchor:[controlContentView topAnchor]];
                [newConstraints addObject:controlContentViewTopOrHeightConstraint];
            }
            if ([bottomViews count]) {
                NSView *view = [oldViews objectAtIndex:[oldViews count] - [bottomViews count] - 1];
                controlContentViewBottomConstraint = [[controlContentView bottomAnchor] constraintEqualToAnchor:[view bottomAnchor]];
                [newConstraints addObject:controlContentViewBottomConstraint];
            }
        }
        
        [oldViews removeObjectsInArray:topViews];
        [oldViews removeObjectsInArray:bottomViews];
    }
    
    if (duration > 0.0) {
        
        docFlags.isAnimating = YES;
        
        [NSAnimationContext runAnimationGroup:^(NSAnimationContext *context){
            [context setDuration:duration];

            if (newView) {
                [[contentView animator] replaceSubview:oldView with:newView];
                [NSLayoutConstraint activateConstraints:viewConstraints];
                
                if (@available(macOS 10.14, *)) {
                    for (BDSKEdgeView *view in oldViews)
                        [view reflectScrollView:newView animate:YES];
                }
            }
            
            [[topConstraint animator] setConstant:-topOffset];
            [[bottomConstraint animator] setConstant:-bottomOffset];
            
        } completionHandler:^{
            if (isRemove) {
                [topViews addObjectsFromArray:bottomViews];
                for (BDSKEdgeView *view in topViews) {
                    if (@available(macOS 10.14, *))
                        [view reflectScrollView:nil animate:NO];
                    [view removeFromSuperview];
                }
                if ([newConstraints count])
                    [NSLayoutConstraint activateConstraints:newConstraints];
            }
            
            docFlags.isAnimating = NO;
            
            [self updateControlViews];
        }];
        
    } else {
        
        if (newView) {
            [contentView replaceSubview:oldView with:newView];
            [NSLayoutConstraint activateConstraints:viewConstraints];
            
            if (@available(macOS 10.14, *)) {
                for (BDSKEdgeView *view in oldViews)
                    [view reflectScrollView:newView animate:NO];
            }
        }
        
        if (isRemove) {
            [topViews addObjectsFromArray:bottomViews];
            for (BDSKEdgeView *view in topViews) {
                if (@available(macOS 10.14, *))
                    [view reflectScrollView:nil animate:NO];
                [view removeFromSuperview];
            }
            if ([newConstraints count])
                [NSLayoutConstraint activateConstraints:newConstraints];
        }
        
        [self updateControlViews];
    }
    
}

- (void)addControlView:(BDSKControlView)control {
    if ((~controlViewDisplay & control) == 0)
        return;
    controlViewDisplay |= control;
    if (docFlags.isAnimating == NO)
        [self performSelectorOnce:@selector(updateControlViews) withObject:nil afterDelay:0.0];
}

- (void)removeControlView:(BDSKControlView)control {
    if ((controlViewDisplay & control) == 0)
        return;
    controlViewDisplay &= ~control;
    if (docFlags.isAnimating == NO)
        [self performSelectorOnce:@selector(updateControlViews) withObject:nil afterDelay:0.0];
}

- (BOOL)displaysControlView:(BDSKControlView)control {
    return (controlViewDisplay & control) != 0;
}

- (NSControlStateValue)displaysFileSearch {
    BOOL displays = [self displaysControlView:BDSKControlViewFileSearch];
    BOOL currentlyDisplays = [[self controlView:BDSKControlViewFileSearch] window] != nil;
    return displays != currentlyDisplays ? NSControlStateValueMixed : displays ? NSControlStateValueOn : NSControlStateValueOff;
}

#pragma mark Columns Menu

- (NSMenu *)columnsMenu{
    return [tableView columnsMenu];
}

#pragma mark Menu updating

static void removeInvalidItemsFromMenu(id validator, NSMenu *menu) {
    // kick out every item we won't need:
    NSInteger i = [menu numberOfItems];
    BOOL wasSeparator = YES;
    BOOL wasAlternate = NO;
    
    while (--i >= 0) {
        NSMenuItem *item = [menu itemAtIndex:i];
        if (wasAlternate == NO && (([item isSeparatorItem] == NO && [item submenu] == nil && [item view] == nil && [validator validateMenuItem:item] == NO) || ((wasSeparator || i == 0) && [item isSeparatorItem]) || ([item view] && [[item view] respondsToSelector:@selector(isEnabled)] && [(NSControl *)[item view] isEnabled] == NO))) {
            [menu removeItem:item];
        } else {
            wasSeparator = [item isSeparatorItem];
            wasAlternate = [item isAlternate];
        }
    }
    while ([menu numberOfItems] > 0 && [(NSMenuItem*)[menu itemAtIndex:0] isSeparatorItem])	
        [menu removeItemAtIndex:0];
}

static void addSubmenuForURLsToItem(NSArray *urls, NSMenuItem *anItem) {
    NSMenu *submenu = [[NSMenu alloc] init];
    for (NSURL *url in urls) {
        NSString *title = [url isFileURL] ? [[NSFileManager defaultManager] displayNameAtPath:[url path]] : [url absoluteString];
        NSMenuItem *item = [submenu addItemWithTitle:title action:[anItem action] keyEquivalent:@""];
        [item setTarget:[anItem target]];
        [item setRepresentedObject:@[url]];
    }
    [anItem setSubmenu:submenu];
}

- (void)updateActionMenu:(NSMenu *)menu {
    NSColor *color = nil;
    if ([self hasGroupTypeSelected:BDSKExternalGroupType] == NO && [self displaysFileSearch] == NSControlStateValueOff && [[self clickedOrSelectedPublications] count]) {
        for (BibItem *pub in [self clickedOrSelectedPublications]) {
            NSColor *aColor = [pub color] ?: [NSColor clearSRGBColor];
            if (color == nil) {
                color = aColor;
            } else if ([color isEqual:aColor] == NO) {
                color = nil;
                break;
            }
        }
        [colorLabelWell setEnabled:YES];
    } else {
        [colorLabelWell setEnabled:NO];
    }
    [colorLabelWell setColor:color];
}

- (void)updateSharingMenu:(NSMenu *)menu {
    // remove all items; then fill it with the items from the current document
    [menu removeAllItems];
    
    NSArray *services = [self sharingServices];
    if ([services count] > 0) {
        for (NSSharingService *service in services) {
            NSMenuItem *item = [menu addItemWithTitle:[service title] action:@selector(share:) keyEquivalent:@""];
            [item setTarget:self];
            [item setImage:[service image]];
            [item setRepresentedObject:service];
        }
    } else {
        [menu addItemWithTitle:NSLocalizedString(@"Nothing Selected", @"") action:NULL keyEquivalent:@""];
    }
}

- (void)changeRating:(id)sender {
    BibItem *pub = [[self clickedOrSelectedPublications] firstObject];
    NSString *field = [[sender cell] representedObject];
    NSInteger oldRating = [pub ratingValueOfField:field];
    NSInteger newRating = [sender rating];
    if (newRating != oldRating) {
        [pub setField:field toRatingValue:newRating];
        [[pub undoManager] setActionName:NSLocalizedString(@"Change Rating", @"Undo action name")];
        [self userChangedField:field ofPublication:pub from:[NSString stringWithFormat:@"%ld", (long)oldRating] to:[NSString stringWithFormat:@"%ld", (long)newRating]];
    }
    [[[sender enclosingMenuItem] menu] cancelTracking];
}

- (void)updateMainTableMenu:(NSMenu *)menu {
    NSInteger row = [tableView clickedRow];
    NSInteger column = [tableView clickedColumn];
    
    [menu removeAllItems];
    if (row != -1 && column != -1) {
        NSMenuItem *item = nil;
        NSString *tcId = [[[tableView tableColumns] objectAtIndex:column] identifier];
        NSArray *linkedURLs = nil;
        NSURL *theURL;
        
        [self updateActionMenu:actionMenu];
        
        if([tcId isCitationField]){
            NSMutableArray *linkedPubs = [NSMutableArray array];
            for (BibItem *pub in [self clickedOrSelectedPublications])
                [linkedPubs addObjectsFromArray:[pub citationValueOfField:tcId]];
            if([linkedPubs count]){
                for (BibItem *pub in linkedPubs) {
                    item = [menu addItemWithTitle:[pub citeKey] action:@selector(editRepresentedPub:) keyEquivalent:@""];
                    [item setTarget:self];
                    [item setRepresentedObject:pub];
                }
                [menu addItem:[NSMenuItem separatorItem]];
            }
            NSUInteger i, count = [actionMenu numberOfItems];
            for (i = 1; i < count; i++) {
                item = [actionMenu itemAtIndex:i];
                if ([item isSeparatorItem]) break;
                [menu addItem:[item copy]];
            }
        }else if([tcId isGeneralURLField]){
            if([tcId isEqualToString:BDSKLocalFileString])
                linkedURLs = [self clickedOrSelectedFileURLs];
            else if([tcId isEqualToString:BDSKRemoteURLString])
                linkedURLs = [self clickedOrSelectedRemoteURLs];
            else if([tcId isURLField])
                linkedURLs = [self clickedOrSelectedURLsForField:tcId];
            
            if ([linkedURLs count]){
                BOOL isSingle = [linkedURLs count] == 1;
                if([tcId isEqualToString:BDSKLocalFileString] || [tcId isLocalFileField]){
                    item = [menu addItemWithTitle:NSLocalizedString(@"Quick Look", @"Menu item title") action:@selector(previewAction:) keyEquivalent:@""];
                    [item setTarget:self];
                    [item setRepresentedObject:linkedURLs];
                    if (isSingle == NO)
                        addSubmenuForURLsToItem(linkedURLs, item);
                    item = [menu addItemWithTitle:isSingle ? NSLocalizedString(@"Open Linked File", @"Menu item title") : NSLocalizedString(@"Open Linked Files", @"Menu item title") action:@selector(openLinkedFile:) keyEquivalent:@""];
                    [item setTarget:self];
                    [item setRepresentedObject:linkedURLs];
                    if (isSingle == NO)
                        addSubmenuForURLsToItem(linkedURLs, item);
                    item = [menu addItemWithTitle:isSingle ? NSLocalizedString(@"Reveal Linked File in Finder", @"Menu item title") : NSLocalizedString(@"Reveal Linked Files in Finder", @"Menu item title") action:@selector(revealLinkedFile:) keyEquivalent:@""];
                    [item setTarget:self];
                    [item setRepresentedObject:linkedURLs];
                    if (isSingle == NO)
                        addSubmenuForURLsToItem(linkedURLs, item);
                    item = [menu addItemWithTitle:isSingle ? NSLocalizedString(@"Show Skim Notes For Linked File", @"Menu item title") : NSLocalizedString(@"Show Skim Notes For Linked Files", @"Menu item title") action:@selector(showNotesForLinkedFile:) keyEquivalent:@""];
                    [item setTarget:self];
                    [item setRepresentedObject:linkedURLs];
                    if (isSingle == NO)
                        addSubmenuForURLsToItem(linkedURLs, item);
                    item = [menu addItemWithTitle:isSingle ? NSLocalizedString(@"Copy Skim Notes For Linked File", @"Menu item title") : NSLocalizedString(@"Copy Skim Notes For Linked Files", @"Menu item title") action:@selector(copyNotesForLinkedFile:) keyEquivalent:@""];
                    [item setTarget:self];
                    [item setRepresentedObject:linkedURLs];
                    if (isSingle == NO)
                        addSubmenuForURLsToItem(linkedURLs, item);
                    if(isSingle && (theURL = [linkedURLs lastObject]) && [theURL isEqual:[NSNull null]] == NO){
                        [menu insertItemWithTitle:NSLocalizedString(@"Open With", @"Menu item title")
                                            andSubmenuOfApplicationsForURL:theURL atIndex:1];
                    }
                }else{
                    item = [menu addItemWithTitle:NSLocalizedString(@"Quick Look", @"Menu item title") action:@selector(previewAction:) keyEquivalent:@""];
                    [item setTarget:self];
                    [item setRepresentedObject:linkedURLs];
                    if (isSingle == NO)
                        addSubmenuForURLsToItem(linkedURLs, item);
                    item = [menu addItemWithTitle:isSingle ? NSLocalizedString(@"Open URL in Browser", @"Menu item title") : NSLocalizedString(@"Open URLs in Browser", @"Menu item title") action:@selector(openLinkedURL:) keyEquivalent:@""];
                    [item setTarget:self];
                    [item setRepresentedObject:linkedURLs];
                    if (isSingle == NO)
                        addSubmenuForURLsToItem(linkedURLs, item);
                    if(isSingle && (theURL = [linkedURLs lastObject]) && [theURL isEqual:[NSNull null]] == NO){
                        [menu insertItemWithTitle:NSLocalizedString(@"Open With", @"Menu item title")
                                            andSubmenuOfApplicationsForURL:theURL atIndex:1];
                    }
                }
                [menu addItem:[NSMenuItem separatorItem]];
            }
            NSUInteger i, count = [actionMenu numberOfItems];
            for (i = 1; i < count; i++) {
                item = [actionMenu itemAtIndex:i];
                if ([item isSeparatorItem]) break;
                [menu addItem:[item copy]];
            }
        }else{
            [menu addItemsFromMenu:actionMenu];
            [menu removeItemAtIndex:0];
            if ([tcId isRatingField] && [tableView numberOfClickedOrSelectedRows] == 1 && [self hasGroupTypeSelected:BDSKExternalGroupType] == NO){
                CGFloat margin = 20.0;
                if (@available(macOS 11.0, *))
                    margin = 12.0;
                BDSKRatingButton *ratingButton = [[BDSKRatingButton alloc] init];
                [ratingButton setImagePosition:NSImageRight];
                [ratingButton setAlignment:NSTextAlignmentLeft];
                [ratingButton setTarget:self];
                [ratingButton setAction:@selector(changeRating:)];
                [ratingButton setFont:[menu font]];
                [ratingButton setTitle:[tcId localizedFieldName]];
                [ratingButton setMaxRating:5];
                [ratingButton setRating:[[shownPublications objectAtIndex:row] ratingValueOfField:tcId]];
                [[ratingButton cell] setRepresentedObject:tcId];
                [ratingButton sizeToFit];
                NSView *view = [[NSView alloc] initWithFrame:BDSKShrinkRect([ratingButton frame], -2.0 * margin, NSRectEdgeMaxX)];
                [ratingButton setFrameOrigin:NSMakePoint(margin, 0.0)];
                [view addSubview:ratingButton];
                [menu insertItem:[NSMenuItem separatorItem] atIndex:0];
                item = [menu insertItemWithTitle:@"" action:NULL keyEquivalent:@"" atIndex:0];
                [item setView:view];
            }
        }
        
        removeInvalidItemsFromMenu(self, menu);
    }
}

- (void)updateFileSearchTableMenu:(NSMenu *)menu {
    [menu removeAllItems];
    
    if ([self numberOfClickedOrSelectedPubs] > 0) {
        NSMenuItem *item = nil;
        NSArray *linkedURLs = [self clickedOrSelectedFileURLs];
        NSURL *theURL;
        BOOL isSingle = [linkedURLs count] == 1;
        
        item = [menu addItemWithTitle:NSLocalizedString(@"Get Info", @"Menu item title") action:@selector(editPubCmd:) keyEquivalent:@""];
        [item setTarget:self];
        [menu addItem:[NSMenuItem separatorItem]];
        item = [menu addItemWithTitle:NSLocalizedString(@"Quick Look", @"Menu item title") action:@selector(previewAction:) keyEquivalent:@""];
        [item setTarget:self];
        [item setRepresentedObject:linkedURLs];
        if (isSingle == NO)
            addSubmenuForURLsToItem(linkedURLs, item);
        item = [menu addItemWithTitle:isSingle ? NSLocalizedString(@"Open Linked File", @"Menu item title") : NSLocalizedString(@"Open Linked Files", @"Menu item title") action:@selector(openLinkedFile:) keyEquivalent:@""];
        [item setTarget:self];
        [item setRepresentedObject:linkedURLs];
        if (isSingle == NO)
            addSubmenuForURLsToItem(linkedURLs, item);
        item = [menu addItemWithTitle:isSingle ? NSLocalizedString(@"Reveal Linked File in Finder", @"Menu item title") : NSLocalizedString(@"Reveal Linked Files in Finder", @"Menu item title") action:@selector(revealLinkedFile:) keyEquivalent:@""];
        [item setTarget:self];
        [item setRepresentedObject:linkedURLs];
        if (isSingle == NO)
            addSubmenuForURLsToItem(linkedURLs, item);
        item = [menu addItemWithTitle:isSingle ? NSLocalizedString(@"Show Skim Notes For Linked File", @"Menu item title") : NSLocalizedString(@"Show Skim Notes For Linked Files", @"Menu item title") action:@selector(showNotesForLinkedFile:) keyEquivalent:@""];
        [item setTarget:self];
        [item setRepresentedObject:linkedURLs];
        if (isSingle == NO)
            addSubmenuForURLsToItem(linkedURLs, item);
        item = [menu addItemWithTitle:isSingle ? NSLocalizedString(@"Copy Skim Notes For Linked File", @"Menu item title") : NSLocalizedString(@"Copy Skim Notes For Linked Files", @"Menu item title") action:@selector(copyNotesForLinkedFile:) keyEquivalent:@""];
        [item setTarget:self];
        [item setRepresentedObject:linkedURLs];
        if (isSingle == NO)
            addSubmenuForURLsToItem(linkedURLs, item);
        if(isSingle && (theURL = [linkedURLs lastObject]) && [theURL isEqual:[NSNull null]] == NO){
            [menu insertItemWithTitle:NSLocalizedString(@"Open With", @"Menu item title")
       andSubmenuOfApplicationsForURL:theURL searchString:[self searchString] atIndex:3];
        }
    }
}

- (void)updateGroupTableMenu:(NSMenu *)menu {
    NSInteger row = [groupOutlineView clickedRow];
    
    [menu removeAllItems];
    if (row != -1) {
        id item = [groupOutlineView itemAtRow:row];
        
        if ([item groupType] == BDSKCategoryParentGroupType) {
            [menu addItemsFromMenu:groupFieldMenu];
            NSString *key = [item key];
            NSArray *fields = [[NSUserDefaults standardUserDefaults] stringArrayForKey:BDSKGroupFieldsKey];
            if ([fields containsObject:key] == NO)
                fields = [fields arrayByAddingObject:key];
            for (NSString *field in [fields reverseObjectEnumerator]) {
                if ([key isEqualToString:field] == NO && [[self currentGroupFields] containsObject:field]) continue;
                NSMenuItem *menuItem = [menu insertItemWithTitle:field action:@selector(changeGroupFieldAction:) keyEquivalent:@"" atIndex:0];
                [menuItem setTarget:self];
                [menuItem setRepresentedObject:field];
                if ([[item key] isEqualToString:field])
                    [menuItem setState:NSControlStateValueOn];
            }
        } else {
            [menu addItemsFromMenu:groupMenu];
            [menu removeItemAtIndex:0];
            
            removeInvalidItemsFromMenu(self, menu);
        }
    }
}

- (void)menuNeedsUpdate:(NSMenu *)menu {
    if (menu == actionMenu)
        [self updateActionMenu:menu];
    else if (menu == [tableView menu])
        [self updateMainTableMenu:menu];
    else if (menu == [[fileSearchController tableView] menu])
        [self updateFileSearchTableMenu:menu];
    else if (menu == [groupOutlineView menu])
        [self updateGroupTableMenu:menu];
    else if ([[menu title] isEqualToString:[sharingMenu title]])
        [self updateSharingMenu:menu]; 
}

#pragma mark Quick Look support

- (NSArray *)previewURLs {
    if (previewURLs)
        return previewURLs;
    NSArray *theURLs = nil;
    if ([[NSUserDefaults standardUserDefaults] boolForKey:BDSKUseLocalUrlAndUrlKey]) {
        theURLs = [self selectedURLsForField:BDSKLocalUrlString];
        if ([theURLs count] == 0)
            theURLs = [self selectedURLsForField:BDSKUrlString];
    } else {
        theURLs = [self selectedFileURLs];
            if ([theURLs count] == 0)
                theURLs = [self selectedRemoteURLs];
    }
    return [theURLs count] == 0 ? nil : theURLs;
}

- (void)previewURLs:(NSArray *)theURLs {
    previewURLs = [theURLs copy];
    // the QL preview panel uses the responder chain, so make sure a file view does not steal it from us
    if (docFlags.controllingQLPreviewPanel) {
        [[QLPreviewPanel sharedPreviewPanel] reloadData];
    } else {
        if ([[documentWindow firstResponder] isEqual:[bottomPreviewController fileView]] || [[documentWindow firstResponder] isEqual:[sidePreviewController fileView]]) {
            [documentWindow makeFirstResponder:[self displaysControlView:BDSKControlViewFileSearch] ? [fileSearchController tableView] : tableView];
            if ([[QLPreviewPanel sharedPreviewPanel] isVisible])
                [[QLPreviewPanel sharedPreviewPanel] updateController];
        }
        [[QLPreviewPanel sharedPreviewPanel] makeKeyAndOrderFront:nil];
    }
}

- (void)stopPreviewing {
    if (docFlags.controllingQLPreviewPanel) {
        [[QLPreviewPanel sharedPreviewPanel] orderOut:nil];
        [[QLPreviewPanel sharedPreviewPanel] setDataSource:nil];
        [[QLPreviewPanel sharedPreviewPanel] setDelegate:nil];
        previewURLs = nil;
    }
}

- (BOOL)acceptsPreviewPanelControl:(QLPreviewPanel *)panel {
    return YES;
}

- (void)beginPreviewPanelControl:(QLPreviewPanel *)panel {
    docFlags.controllingQLPreviewPanel = YES;
    [[QLPreviewPanel sharedPreviewPanel] setDataSource:self];
    [[QLPreviewPanel sharedPreviewPanel] setDelegate:self];
    [[QLPreviewPanel sharedPreviewPanel] reloadData];    
}

- (void)endPreviewPanelControl:(QLPreviewPanel *)panel {
    docFlags.controllingQLPreviewPanel = NO;
    [[QLPreviewPanel sharedPreviewPanel] setDataSource:nil];
    [[QLPreviewPanel sharedPreviewPanel] setDelegate:nil];
    previewURLs = nil;
}

- (NSInteger)numberOfPreviewItemsInPreviewPanel:(QLPreviewPanel *)panel {
    return [[self previewURLs] count];
}

- (id <QLPreviewItem>)previewPanel:(QLPreviewPanel *)panel previewItemAtIndex:(NSInteger)idx {
    return [[self previewURLs] objectAtIndex:idx];
}

- (NSRect)previewPanel:(QLPreviewPanel *)panel sourceFrameOnScreenForPreviewItem:(id <QLPreviewItem>)item {
    NSRect rect = NSZeroRect;
    NSTableView *tv = tableView;
    if ([self displaysControlView:BDSKControlViewFileSearch])
        tv = [fileSearchController tableView];
    if ([tv numberOfSelectedRows] == 1) {
        NSInteger row = [tv selectedRow];
        rect = NSIntersectionRect([tv visibleRect], [tv rectOfRow:row]);
        if (NSIsEmptyRect(rect) == NO) {
            rect = NSInsetRect(rect, 0.5 * (NSWidth(rect) - NSHeight(rect)), 0.0);
            rect = [tv convertRectToScreen:rect];
        }
    }
    return rect;
}

- (BOOL)previewPanel:(QLPreviewPanel *)panel handleEvent:(NSEvent *)event {
    if ([event type] == NSEventTypeKeyDown && [[documentWindow firstResponder] respondsToSelector:@selector(keyDown:)]) {
        [[documentWindow firstResponder] keyDown:event];
        return YES;
    }
    return NO;
}

#pragma mark -
#pragma mark Notification handlers

- (void)handleBibItemAddDelNotification:(NSNotification *)notification{
	BOOL isDelete = [[notification name] isEqualToString:BDSKDocumentDidRemoveItemNotification];
    if(isDelete == NO && [self hasGroupTypeSelected:BDSKLibraryGroupType])
		[self setSearchString:@""]; // clear the search when adding

    // this handles the remaining UI updates necessary (tableView and previews)
	[self updateFilteringGroups];
    
    NSArray *pubs = [[notification userInfo] objectForKey:BDSKDocumentPublicationsKey];
    [self setImported:isDelete == NO forDuplicatesOfPublications:pubs];
}

static BOOL sortKeyDependsOnKey(NSString *aSortKey, NSString *key) {
    if (key == nil || [aSortKey isEqualToString:BDSKDateModifiedString])
        return YES;
    else if([aSortKey isEqualToString:BDSKTitleString])
        return [key isTitleField];
    else if([aSortKey isEqualToString:BDSKContainerString])
        return [key isContainerField];
    else if([aSortKey isEqualToString:BDSKPubDateString])
        return [key isEqualToString:BDSKYearString] || [key isEqualToString:BDSKMonthString];
    else if([aSortKey isEqualToString:BDSKFirstAuthorString] || [aSortKey isEqualToString:BDSKSecondAuthorString] || [aSortKey isEqualToString:BDSKThirdAuthorString] || [aSortKey isEqualToString:BDSKLastAuthorString])
        return [key isEqualToString:BDSKAuthorString];
    else if([aSortKey isEqualToString:BDSKFirstAuthorEditorString] || [aSortKey isEqualToString:BDSKSecondAuthorEditorString] || [aSortKey isEqualToString:BDSKThirdAuthorEditorString] || [aSortKey isEqualToString:BDSKLastAuthorEditorString])
        return [key isEqualToString:BDSKAuthorString] || [key isEqualToString:BDSKEditorString];
    else if([aSortKey isEqualToString:BDSKColorString] || [aSortKey isEqualToString:BDSKColorLabelString])
        return [key isEqualToString:BDSKColorString] || [key isEqualToString:BDSKColorLabelString];
    else
        return [aSortKey isEqualToString:key];
}

static BOOL searchKeyDependsOnKey(NSString *searchKey, NSString *key) {
    if ([searchKey isEqualToString:BDSKSkimNotesString] || [searchKey isEqualToString:BDSKFileContentSearchString])
        return [key isEqualToString:BDSKLocalFileString];
    else if (key == nil)
        return YES;
    else if ([searchKey isEqualToString:BDSKAllFieldsString])
        return [key isIntegerField] == NO && [key isGeneralURLField] == NO && [key isEqualToString:BDSKPubTypeString] == NO;
    else if ([searchKey isEqualToString:BDSKPersonString])
        return [key isPersonField];
    else if ([searchKey isEqualToString:BDSKTitleString])
        return [key isTitleField];
    else if ([searchKey isEqualToString:BDSKContainerString])
        return [key isContainerField];
    else
        return [key isEqualToString:searchKey];
}

static BOOL groupFieldsDependOnKey(NSArray *groupFields, NSString *key) {
    if ([groupFields count] == 0)
        return NO;
    else if (key == nil || [groupFields containsObject:key])
        return YES;
    else if ([key isEqualToString:BDSKColorString])
        return [groupFields containsObject:BDSKColorLabelString];
    else
        return NO;
}

static BOOL smartGroupsDependOnKey(NSArray *smartGroupKeys, NSString *key) {
    if ([smartGroupKeys count] == 0)
        return NO;
    else if (key == nil || [smartGroupKeys containsObject:key] || [smartGroupKeys containsObject:BDSKDateModifiedString])
        return YES;
    else if ([smartGroupKeys containsObject:BDSKAllFieldsString] && [key isIntegerField] == NO && [key isGeneralURLField] == NO && [key isEqualToString:BDSKCiteKeyString] && [key isEqualToString:BDSKPubTypeString] == NO)
        return YES;
    else if ([key isEqualToString:BDSKColorString])
        return [smartGroupKeys containsObject:BDSKColorLabelString];
    else
        return NO;
}

- (void)coalescedBibItemChanged {
    // we can be called from a queue after the document was closed
    if (docFlags.isDocumentClosed)
        return;
    
    BOOL displayingLocal = NO == [self hasGroupTypeSelected:BDSKExternalGroupType];
    BOOL changedIsSelected = displayingLocal && [[NSSet setWithArray:[self selectedPublications]] intersectsSet:changedPublications];
        
    if ((docFlags.itemChangeMask & BDSKItemChangedFilesMask) != 0 && changedIsSelected) {
        [self updateFileViews];
        if (docFlags.controllingQLPreviewPanel && previewURLs == nil)
            [self previewURLs:nil];
    }
    
    BOOL didReload = [self updateCategoryGroups:(docFlags.itemChangeMask & BDSKItemChangedGroupFieldMask) != 0 smartGroups:(docFlags.itemChangeMask & BDSKItemChangedSmartGroupMask) != 0];
    
    if (didReload == NO && displayingLocal) {
        if ((docFlags.itemChangeMask & BDSKItemChangedSearchKeyMask) != 0) {
            // this handles all UI updates if we call it, so don't bother with any others
            [self search:nil];
        } else if ((docFlags.itemChangeMask & BDSKItemChangedSortKeyMask) != 0) {
            // groups and quicksearch won't update for us
            [self sortPubsByKey:nil];
        } else {
            NSArray *colIDs = [tableView tableColumnIdentifiers];
            for (BibItem *aPub in changedPublications) {
                NSUInteger row = [shownPublications indexOfObject:aPub];
                if (row == NSNotFound) continue;
                [[tableView rowViewAtRow:row makeIfNecessary:NO] setColor:[aPub color]];
                [colIDs enumerateObjectsUsingBlock:^(NSString *colID, NSUInteger column, BOOL *stop){
                    NSTableCellView *view = [tableView viewAtColumn:column row:row makeIfNecessary:NO];
                    if (view)
                        [self updateView:view forField:colID ofItem:aPub];
                }];
            }
        }
        if (changedIsSelected)
            [self updatePreviews];
    }
    
    [changedPublications removeAllObjects];
    docFlags.itemChangeMask = 0;
}

#define SET_ITEMCHANGEMASK_BIT(maskbit, condition) if ((docFlags.itemChangeMask & BDSKItemChanged##maskbit##Mask) == 0 && (condition)) docFlags.itemChangeMask |= BDSKItemChanged##maskbit##Mask

- (void)handleBibItemChangedNotification:(NSNotification *)notification{

    BibItem *pub = [notification object];
    
    // see if it's ours
	if([pub owner] != self)
        return;
    
    if (docFlags.isDocumentClosed == NO) {
        if (changedPublications == nil)
            changedPublications = [[NSMutableSet alloc] init];
        [changedPublications addObject:pub];
    }
    
    // note: userInfo is nil if -[BibItem setPubFields:] is called
    NSDictionary *userInfo = [notification userInfo];
	NSString *changedKey = [userInfo objectForKey:BDSKBibItemKeyKey];
    NSString *key = [pub citeKey];
    NSString *oldKey = nil;
    BOOL isEdit = [userInfo count] == 1 && [changedKey isNoteField];
    
    // when the crossref changes, all ionherited fields can change
    if ([changedKey isEqualToString:BDSKCrossrefString]) {
        [publications changeCrossref:[userInfo objectForKey:BDSKBibItemOldValueKey] forItem:pub];
        changedKey = nil;
    }
    // need to handle cite keys and crossrefs if a cite key changed
    else if([changedKey isEqualToString:BDSKCiteKeyString]){
        oldKey = [userInfo objectForKey:BDSKBibItemOldValueKey];
        BOOL shadowedKeyItem = [publications itemForCiteKey:oldKey] != pub;
        [publications changeCiteKey:oldKey forItem:pub];
        if([NSString isEmptyString:oldKey] || [oldKey isEqualToString:[BibItem defaultCiteKey]] || [NSString isEmptyString:key] || [key isEqualToString:[BibItem defaultCiteKey]] || [[self undoManager] isUndoing] || [[self undoManager] isRedoing] || shadowedKeyItem)
            oldKey = nil;
    }
    else if ([changedKey isEqualToString:BDSKLocalFileString]) {
        NSDictionary *notifInfo = @{BDSKDocumentPublicationsKey:@[pub]};
        [[NSNotificationCenter defaultCenter] postNotificationName:BDSKDocumentDidChangeLinkedFilesNotification
                                                            object:self
                                                          userInfo:notifInfo];
    }
    
    // All Fields contains all dependencies of any search field
    BOOL shouldReindex = isEdit == NO && searchKeyDependsOnKey(BDSKAllFieldsString, changedKey);
    if (shouldReindex)
        [publications reindexPublications:@[pub]];
    
    if ([changedKey isNoteField] == NO && [changedKey isGeneralURLField] == NO && [changedKey isIntegerField] == NO && [changedKey isCitationField] == NO && [changedKey isEqualToString:BDSKPubTypeString] == NO && [changedKey isEqualToString:BDSKCrossrefString] == NO && [changedKey isEqualToString:BDSKColorString] == NO) {
        NSArray *crossrefChildren = [publications itemsForCrossref:key];
        if ([crossrefChildren count]) {
            // all inherited fields could change when parent is created, needs full UI update
            if ([changedKey isEqualToString:BDSKCiteKeyString])
                changedKey = nil;
            // invalidate groups that depend on inherited values
            [crossrefChildren makeObjectsPerformSelector:@selector(resetGroups)];
            if (shouldReindex || changedKey == nil)
                [publications reindexPublications:crossrefChildren];
            [changedPublications addObjectsFromArray:crossrefChildren];
        }
        if (oldKey) {
            // change the crossrefs if we change the parent cite key
            crossrefChildren = [publications itemsForCrossref:oldKey];
            if ([crossrefChildren count]) {
                for (BibItem *aPub in [crossrefChildren copy])
                    [aPub setField:BDSKCrossrefString toValue:key];
            }
            
            // access type manager outside the enumerator, since it's @synchronized...
            BDSKTypeManager *typeManager = [BDSKTypeManager sharedManager];
            NSCharacterSet *invalidSet = [typeManager invalidCharactersForField:BDSKCiteKeyString];
            NSSet *citeFields = [typeManager citationFieldsSet];
            // change the key in the citation fields
            for (BibItem *aPub in publications) {
                for (NSString *field in citeFields) {
                    NSString *value = [aPub valueOfField:field inherit:NO];
                    // value may be nil, so check before calling rangeOfString:
                    if ([value length] >= [oldKey length]) {
                        NSRange range = [value rangeOfWord:oldKey nonWordCharacters:invalidSet options:NSCaseInsensitiveSearch];
                        if (range.location != NSNotFound)
                            [aPub setField:field toValue:[value stringByReplacingCharactersInRange:range withString:key]];
                    }
                }
            }
        }
    }
    
    if (docFlags.isDocumentClosed == NO) {
        if (isEdit == NO) {
            SET_ITEMCHANGEMASK_BIT(GroupField, groupFieldsDependOnKey([self currentGroupFields], changedKey));
            SET_ITEMCHANGEMASK_BIT(SmartGroup, smartGroupsDependOnKey([[groups smartGroups] valueForKeyPath:@"@distinctUnionOfArrays.filter.conditions.key"], changedKey));
            SET_ITEMCHANGEMASK_BIT(SortKey, sortKeyDependsOnKey(sortKey, changedKey) || sortKeyDependsOnKey(previousSortKey, changedKey));
            SET_ITEMCHANGEMASK_BIT(SearchKey, [self displaysControlView:BDSKControlViewSearch] && searchKeyDependsOnKey([searchButtonBar selectedIdentifier], changedKey));
            SET_ITEMCHANGEMASK_BIT(Files, [changedKey isEqualToString:BDSKLocalFileString] || [changedKey isEqualToString:BDSKRemoteURLString] || (docFlags.showingURLFields && ([changedKey isEqualToString:BDSKLocalUrlString] || [changedKey isEqualToString:BDSKUrlString])));
            SET_ITEMCHANGEMASK_BIT(Field, YES);
            
            // queue for UI updating, in case the item is changed as part of a batch process such as Find & Replace or AutoFile
            [self performSelectorOnce:@selector(coalescedBibItemChanged) withObject:nil afterDelay:0.0];
        } else if (docFlags.itemChangeMask == 0) {
            [self performSelectorOnce:@selector(coalescedBibItemChanged) withObject:nil afterDelay:0.5];
        }
    }
}

- (void)handleMacroChangedNotification:(NSNotification *)aNotification{
	id changedOwner = [[aNotification object] owner];
	if(changedOwner && changedOwner != self)
		return; // only macro changes for ourselves or the global macros
	if ([[[aNotification userInfo] objectForKey:BDSKMacroResolverTypeKey] isEqualToString:BDSKMacroResolverSetType])
        return; // this will be handled after loading finished
    
    [publications makeObjectsPerformSelector:@selector(resetGroups)];
    
    // current group field may have changed its type (string->person)
    [self updateFilteringGroups];
}

- (void)handleTableSelectionChangedNotification:(NSNotification *)notification{
    [self updateFileViews];
    [self updatePreviews];
    if ([[NSUserDefaults standardUserDefaults] boolForKey:BDSKHideGroupHighlightsKey] == NO)
        [self updateGroupHighlights];
    BibItem *singlePub = [self singleSelectedPublication];
    BOOL fileViewEditable = singlePub != nil;
    if (fileViewEditable && [[NSUserDefaults standardUserDefaults] boolForKey:BDSKUseLocalUrlAndUrlKey] && [[singlePub files] count] == 0) {
        docFlags.showingURLFields = YES;
        fileViewEditable = NO;
    } else {
        docFlags.showingURLFields = NO;
    }
    FVFileView *sideFileView = [sidePreviewController fileView];
    FVFileView *bottomFileView = [bottomPreviewController fileView];
    [sideFileView resetProgressIndicators];
    [sideFileView setEditable:fileViewEditable];
    [sideFileView setAllowsDownloading:fileViewEditable];
    [bottomFileView resetProgressIndicators];
    [bottomFileView setEditable:fileViewEditable];
    [bottomFileView setAllowsDownloading:fileViewEditable];
    if (fileViewEditable) {
        for (BDSKItemDownload *download in [singlePub downloads]) {
            [sideFileView updateProgressIndicator:[download progress] forURL:[download URL] atIndex:[download index]];
            [bottomFileView updateProgressIndicator:[download progress] forURL:[download URL] atIndex:[download index]];
        }
    }
    if (docFlags.controllingQLPreviewPanel)
        [self previewURLs:nil];
}

- (void)handleFlagsChangedNotification:(NSNotification *)notification{
    BOOL isOptionKeyState = ([NSEvent standardModifierFlags] & NSEventModifierFlagOption) != 0;
    
    if (docFlags.inOptionKeyState != isOptionKeyState) {
        docFlags.inOptionKeyState = isOptionKeyState;
        
        NSToolbarItem *toolbarItem = [toolbarItems objectForKey:@"BibDocumentToolbarNewItemIdentifier"];
        
        if (isOptionKeyState) {
            static NSImage *alternateNewToolbarImage = nil;
            if (alternateNewToolbarImage == nil) {
                alternateNewToolbarImage = [[NSImage alloc] initWithSize:NSMakeSize(32.0, 32.0)];
                [alternateNewToolbarImage lockFocus];
                NSImage *srcImage = [NSImage imageNamed:@"ToolbarNewPublication"];
                [srcImage drawInRect:NSMakeRect(0.0, 0.0, 32.0, 32.0) fromRect:NSMakeRect(0.0, 0.0, [srcImage size].width, [srcImage size].height) operation:NSCompositingOperationSourceOver fraction:1.0];
                [[[NSWorkspace sharedWorkspace] iconForFileType:NSFileTypeForHFSTypeCode(kAliasBadgeIcon)] drawInRect:NSMakeRect(24.0, 0.0, 32.0, 32.0) fromRect:NSZeroRect operation:NSCompositingOperationSourceOver fraction:1.0];
                [alternateNewToolbarImage unlockFocus];
            }
            
            [toolbarItem setLabel:NSLocalizedString(@"New with Crossref", @"Toolbar item label")];
            [toolbarItem setToolTip:NSLocalizedString(@"Create new publication with crossref", @"Tool tip message")];
            [toolbarItem setImage:alternateNewToolbarImage];
            [toolbarItem setAction:@selector(createNewPubUsingCrossrefAction:)];
        } else {
            [toolbarItem setLabel:NSLocalizedString(@"New", @"Toolbar item label")];
            [toolbarItem setToolTip:NSLocalizedString(@"Create new publication", @"Tool tip message")];
            [toolbarItem setImage:[NSImage imageNamed: @"ToolbarNewPublication"]];
            [toolbarItem setAction:@selector(newPub:)];
        }
    }
}

- (void)handleApplicationDidBecomeActiveNotification:(NSNotification *)notification{
    // resolve all the shown URLs, when a file was renamed on disk this will trigger an update notification
    [self selectedFileURLs];
}

- (void)handleCustomFieldsDidChangeNotification:(NSNotification *)notification{
    // we notify the publications and editors rather than let them observe this
    // so the publications are updated before the UI
    [publications makeObjectsPerformSelector:@selector(customFieldsDidChange:) withObject:notification];
    [[self windowControllers] makeObjectsPerformSelector:@selector(customFieldsDidChange:) withObject:notification];
    [tableView updateTableColumnTypes];
    // current group field may have changed its type (string->person)
    [self updateFilteringGroups];
}

- (void)handleSkimFileDidSaveNotification:(NSNotification *)notification{
    NSString *path = [notification object];
    
    for (BibItem *pub in publications) {
        for (BDSKLinkedFile *file in [pub localFiles]) {
            if ([[file path] isEqualToString:path])
                // this will send a BDSKBibItemChangedNotification
                [file updateHasSkimNotes];
        }
    }
}

- (void)handleItemDownloadUpdatedNotification:(NSNotification *)notification{
    if ([[sidePreviewController fileView] allowsDownloading] == NO)
        return;
    NSArray *selPubs = [self selectedPublications];
    if ([selPubs count] == 1 && [selPubs firstObject] == [notification object]) {
        BDSKItemDownload *download = [[notification userInfo] objectForKey:BDSKItemDownloadKey];
        [[sidePreviewController fileView] updateProgressIndicator:[download progress] forURL:[download URL] atIndex:[download index]];
        [[bottomPreviewController fileView] updateProgressIndicator:[download progress] forURL:[download URL] atIndex:[download index]];
    }
}

- (void)handleItemDownloadFinishedNotification:(NSNotification *)notification{
    if ([[sidePreviewController fileView] allowsDownloading] == NO)
        return;
    NSArray *selPubs = [self selectedPublications];
    if ([selPubs count] == 1 && [selPubs firstObject] == [notification object]) {
        BDSKItemDownload *download = [[notification userInfo] objectForKey:BDSKItemDownloadKey];
        [[sidePreviewController fileView] removeProgressIndicatorForURL:[download URL] atIndex:[download index]];
        [[bottomPreviewController fileView] removeProgressIndicatorForURL:[download URL] atIndex:[download index]];
    }
}

- (void)handleCenterPaneFrameChangedDelayed {
    NSSplitViewItem *item = [[splitViewController splitViewItems] firstObject];
    CGFloat width = [item isCollapsed] ? 0.0 : NSWidth([[[item viewController] view] frame]);
    [[NSUserDefaults standardUserDefaults] setDouble:width forKey:BDSKGroupPaneWidthKey];
    item = [[splitViewController splitViewItems] lastObject];
    width = [item isCollapsed] ? 0.0 : NSWidth([[[item viewController] view] frame]);
    [[NSUserDefaults standardUserDefaults] setDouble:width forKey:BDSKSidebarWidthKey];
}

- (void)handleCenterPaneFrameChanged:(NSNotification *)notification {
    NSView *view = [[centerSplitViewController view] superview];
    NSView *contentView = [documentWindow contentView];
    NSRect rect = [view convertRect:[view bounds] toView:contentView];
    NSRect contentRect = [contentView bounds];
    CGFloat leftWidth = NSMinX(rect) - NSMinX(contentRect);
    CGFloat rightWidth = NSMaxX(contentRect) - NSMaxX(rect);
    CGFloat divWidth = [[splitViewController splitView] dividerThickness];
    if (leftWidth > 0.0)
        leftWidth -= divWidth;
    if (rightWidth > 0.0)
        rightWidth -= divWidth;
    [groupButtonView setHidden:leftWidth <= 0.0];
    [sidePreviewButtonView setHidden:rightWidth <= 0.0];
    leftWidth = fmax(7.0, leftWidth);
    rightWidth = fmax(7.0, rightWidth);
    [groupButtonViewWidthConstraint setConstant:leftWidth];
    [statusBar setLeftMargin:leftWidth + [bottomPreviewButton fittingSize].width + 8.0];
    [sidePreviewButtonViewWidthConstraint setConstant:rightWidth];
    [statusBar setRightMargin:rightWidth + 8.0];
    
    if (notification && [NSString isEmptyString:[documentWindow frameAutosaveName]] == NO)
        [self performSelectorOnce:@selector(handleCenterPaneFrameChangedDelayed) withObject:nil afterDelay:0.0];
}

- (void)handleSplitViewDidResizeSubviewsDelayed {
    if ([self displaysControlView:BDSKControlViewWebGroup])
        return;
    NSSplitViewItem *item = [[centerSplitViewController splitViewItems] lastObject];
    CGFloat fraction = 0.0;
    if ([item isCollapsed] == NO) {
        NSSplitView *splitView = [centerSplitViewController splitView];
        fraction = NSHeight([[[item viewController] view] frame]) / fmax(1.0, NSHeight([splitView frame]) - [splitView dividerThickness]);
    }
    [[NSUserDefaults standardUserDefaults] setDouble:fraction forKey:BDSKMainTableSplitViewFractionKey];
}

- (void)handleSplitViewDidResizeSubviews:(NSNotification *)notification {
    if ([self displaysControlView:BDSKControlViewWebGroup] == NO)
        [self performSelectorOnce:@selector(handleSplitViewDidResizeSubviewsDelayed) withObject:nil afterDelay:0.0];
}

- (void)registerForNotifications{
    NSNotificationCenter *nc = [NSNotificationCenter defaultCenter];
    
    [nc addObserver:self
           selector:@selector(handleTableSelectionChangedNotification:)
               name:BDSKTableSelectionChangedNotification
             object:self];
    [nc addObserver:self
           selector:@selector(handleGroupTableSelectionChangedNotification:)
               name:BDSKGroupTableSelectionChangedNotification
             object:self];
    [nc addObserver:self
           selector:@selector(handleBibItemChangedNotification:)
               name:BDSKBibItemChangedNotification
             object:nil];
    [nc addObserver:self
           selector:@selector(handleItemDownloadUpdatedNotification:)
               name:BDSKItemDownloadUpdatedNotification
             object:nil];
    [nc addObserver:self
           selector:@selector(handleItemDownloadFinishedNotification:)
               name:BDSKItemDownloadFinishedNotification
             object:nil];
    [nc addObserver:self
           selector:@selector(handleBibItemAddDelNotification:)
               name:BDSKDocumentDidAddItemNotification
             object:self];
    [nc addObserver:self
           selector:@selector(handleBibItemAddDelNotification:)
               name:BDSKDocumentDidRemoveItemNotification
             object:self];
    [nc addObserver:self
           selector:@selector(handleMacroChangedNotification:)
               name:BDSKMacroDefinitionChangedNotification
             object:nil];
    [nc addObserver:self
           selector:@selector(handleSharedGroupsChangedNotification:)
               name:BDSKSharingClientsChangedNotification
             object:nil];
    [nc addObserver:self
           selector:@selector(handleFlagsChangedNotification:)
               name:BDSKFlagsChangedNotification
             object:nil];
    [nc addObserver:self
           selector:@selector(handleApplicationDidBecomeActiveNotification:)
               name:NSApplicationDidBecomeActiveNotification
             object:nil];
    // observe this on behalf of our BibItems, or else all BibItems register for these notifications and -[BibItem dealloc] gets expensive when unregistering; this means that (shared) items without a document won't get these notifications
    [nc addObserver:self
           selector:@selector(handleCustomFieldsDidChangeNotification:)
               name:BDSKCustomFieldsChangedNotification
             object:nil];
    // observe frame change of center pane rather than splitview change, as the latter is not always send
    [nc addObserver:self
           selector:@selector(handleCenterPaneFrameChanged:)
               name:NSViewFrameDidChangeNotification
             object:[controlContentView superview]];
    if ([NSString isEmptyString:[documentWindow frameAutosaveName]] == NO)
        [nc addObserver:self
               selector:@selector(handleSplitViewDidResizeSubviews:)
                   name:NSSplitViewDidResizeSubviewsNotification
                 object:[centerSplitViewController splitView]];
    // Header says NSNotificationSuspensionBehaviorCoalesce is the default if suspensionBehavior isn't specified, but at least on 10.5 it appears to be NSNotificationSuspensionBehaviorDeliverImmediately.
    [[NSDistributedNotificationCenter defaultCenter] 
        addObserver:self
           selector:@selector(handleSkimFileDidSaveNotification:)
               name:@"SKSkimFileDidSaveNotification"
             object:nil
    suspensionBehavior:NSNotificationSuspensionBehaviorCoalesce];
}           

#pragma mark KVO

- (void)startObserving {
    NSUserDefaults *sud = [NSUserDefaults standardUserDefaults];
    
    [sud addObserver:self
          forKeyPath:BDSKIgnoredSortTermsKey
             options:0
             context:&BDSKDocumentDefaultsObservationContext];
    [sud addObserver:self
          forKeyPath:BDSKAuthorNameDisplayKey
             options:0
             context:&BDSKDocumentDefaultsObservationContext];
    [sud addObserver:self
          forKeyPath:BDSKBibTeXStyleKey
             options:0
             context:&BDSKDocumentDefaultsObservationContext];
    [sud addObserver:self
          forKeyPath:BDSKUsesTeXKey
             options:0
             context:&BDSKDocumentDefaultsObservationContext];
    [sud addObserver:self
          forKeyPath:BDSKHideGroupCountKey
             options:0
             context:&BDSKDocumentDefaultsObservationContext];
    [sud addObserver:self
          forKeyPath:BDSKHideGroupHighlightsKey
             options:0
             context:&BDSKDocumentDefaultsObservationContext];
    [sud addObserver:self
          forKeyPath:BDSKQuickSearchFieldsKey
             options:0
             context:&BDSKDocumentDefaultsObservationContext];
    [sud addObserver:self
          forKeyPath:BDSKUseLocalUrlAndUrlKey
             options:0
             context:&BDSKDocumentDefaultsObservationContext];
    
    [[sidePreviewController fileView] addObserver:self forKeyPath:@"iconScale" options:0 context:&BDSKDocumentFileViewObservationContext];
    [[sidePreviewController fileView] addObserver:self forKeyPath:@"displayMode" options:0 context:&BDSKDocumentFileViewObservationContext];
    [[bottomPreviewController fileView] addObserver:self forKeyPath:@"iconScale" options:0 context:&BDSKDocumentFileViewObservationContext];
    [[bottomPreviewController fileView] addObserver:self forKeyPath:@"displayMode" options:0 context:&BDSKDocumentFileViewObservationContext];
    
    [groupOutlineView addObserver:self forKeyPath:@"font" options:0 context:&BDSKDocumentOutlineViewObservationContext];
}

- (void)endObserving {
    @try {
        [[sidePreviewController fileView] removeObserver:self forKeyPath:@"iconScale" context:&BDSKDocumentFileViewObservationContext];
        [[sidePreviewController fileView] removeObserver:self forKeyPath:@"displayMode" context:&BDSKDocumentFileViewObservationContext];
    }
    @catch(id e) {}
    @try {
        [[bottomPreviewController fileView] removeObserver:self forKeyPath:@"iconScale" context:&BDSKDocumentFileViewObservationContext];
        [[bottomPreviewController fileView] removeObserver:self forKeyPath:@"displayMode" context:&BDSKDocumentFileViewObservationContext];
    }
    @catch(id e) {}
    @try {
        [groupOutlineView removeObserver:self forKeyPath:@"font" context:&BDSKDocumentOutlineViewObservationContext];
    }
    @catch(id e) {}
    @try {
        NSUserDefaults *sud = [NSUserDefaults standardUserDefaults];
        [sud removeObserver:self forKeyPath:BDSKIgnoredSortTermsKey context:&BDSKDocumentDefaultsObservationContext];
        [sud removeObserver:self forKeyPath:BDSKAuthorNameDisplayKey context:&BDSKDocumentDefaultsObservationContext];
        [sud removeObserver:self forKeyPath:BDSKBibTeXStyleKey context:&BDSKDocumentDefaultsObservationContext];
        [sud removeObserver:self forKeyPath:BDSKUsesTeXKey context:&BDSKDocumentDefaultsObservationContext];
        [sud removeObserver:self forKeyPath:BDSKHideGroupCountKey context:&BDSKDocumentDefaultsObservationContext];
        [sud removeObserver:self forKeyPath:BDSKHideGroupHighlightsKey context:&BDSKDocumentDefaultsObservationContext];
        [sud removeObserver:self forKeyPath:BDSKQuickSearchFieldsKey context:&BDSKDocumentDefaultsObservationContext];
        [sud removeObserver:self forKeyPath:BDSKUseLocalUrlAndUrlKey context:&BDSKDocumentDefaultsObservationContext];
    }
    @catch(id e) {}
}

- (void)observeValueForKeyPath:(NSString *)keyPath ofObject:(id)object change:(NSDictionary *)change context:(void *)context {
    if (context == &BDSKDocumentFileViewObservationContext) {
        if (object == [sidePreviewController fileView]) {
            FVDisplayMode displayMode = [object displayMode];
            CGFloat iconScale = displayMode == FVDisplayModeGrid ? [object iconScale] : 0.0;
            [[NSUserDefaults standardUserDefaults] setDouble:iconScale forKey:BDSKSideFileViewIconScaleKey];
            [[NSUserDefaults standardUserDefaults] setInteger:displayMode forKey:BDSKSideFileViewDisplayModeKey];
        } else if (object == [bottomPreviewController fileView]) {
            FVDisplayMode displayMode = [object displayMode];
            CGFloat iconScale = displayMode == FVDisplayModeGrid ? [object iconScale] : 0.0;
            [[NSUserDefaults standardUserDefaults] setDouble:iconScale forKey:BDSKBottomFileViewIconScaleKey];
            [[NSUserDefaults standardUserDefaults] setInteger:displayMode forKey:BDSKBottomFileViewDisplayModeKey];
        }
    } else if (context == &BDSKDocumentOutlineViewObservationContext) {
        for (BDSKGroup *group in [groups allChildren])
            [self updateCountBubbleForGroup:group inView:nil];
    } else if (context == &BDSKDocumentDefaultsObservationContext) {
        if ([keyPath isEqualToString:BDSKIgnoredSortTermsKey]) {
            [self sortPubsByKey:nil];
        } else if ([keyPath isEqualToString:BDSKAuthorNameDisplayKey]) {
            static NSSet *authorColumns = nil;
            if (authorColumns == nil)
                authorColumns = [[NSSet alloc] initWithObjects:BDSKFirstAuthorString, BDSKSecondAuthorString, BDSKThirdAuthorString, BDSKLastAuthorString, BDSKAuthorEditorString, BDSKFirstAuthorEditorString, BDSKSecondAuthorEditorString, BDSKThirdAuthorEditorString, BDSKLastAuthorEditorString, nil];
            [[tableView tableColumnIdentifiers] enumerateObjectsUsingBlock:^(NSString *tcID, NSUInteger column, BOOL *stop){
                if ([tcID isPersonField] || [authorColumns containsObject:tcID]) {
                    [shownPublications enumerateObjectsUsingBlock:^(BibItem *item, NSUInteger row, BOOL *stop1){
                        NSTableCellView *view = [tableView viewAtColumn:column row:row makeIfNecessary:NO];
                        if (view)
                            [self updateView:view forField:tcID ofItem:item];
                    }];
                }
            }];
            for (BDSKCategoryParentGroup *group in [groups categoryParents]) {
                if ([[group key] isPersonField] && [groupOutlineView isItemExpanded:group]) {
                    for (BDSKGroup *catGroup in [group categoryGroups])
                        [[[self viewForGroup:catGroup] nameField] setNeedsDisplay:YES];
                }
            }
        } else if ([keyPath isEqualToString:BDSKBibTeXStyleKey]) {
            if ([bottomPreviewController previewDisplay] == BDSKPreviewDisplayTeX)
                [self updatePreviews];
            else
                [self updateSharedPreviewerIfNeeded];
        } else if ([keyPath isEqualToString:BDSKUsesTeXKey]) {
            BOOL usesTeX = [[NSUserDefaults standardUserDefaults] boolForKey:BDSKUsesTeXKey];
            [bottomPreviewButton setEnabled:usesTeX forSegment:BDSKPreviewDisplayTeX];
            if (usesTeX == NO && [bottomPreviewController previewDisplay] == BDSKPreviewDisplayTeX) {
                [bottomPreviewButton selectSegmentWithTag:BDSKPreviewDisplayText];
                [bottomPreviewController setPreviewDisplay:BDSKPreviewDisplayText];
                [bottomPreviewController updatePreview];
            }
        } else if ([keyPath isEqualToString:BDSKHideGroupCountKey]) {
            for (BDSKGroup *group in [groups allChildren])
                [self updateCountBubbleForGroup:group inView:nil];
        } else if ([keyPath isEqualToString:BDSKHideGroupHighlightsKey]) {
            [self updateGroupHighlights];
        } else if ([keyPath isEqualToString:BDSKQuickSearchFieldsKey]) {
            [self searchFieldsChanged];
        } else if ([keyPath isEqualToString:BDSKUseLocalUrlAndUrlKey]) {
            [self addOrRemoveNotesSearchIndex];
        }
    } else {
        [super observeValueForKeyPath:keyPath ofObject:object change:change context:context];
    }
}

#pragma mark Sharing

- (NSArray *)sharingServices {
    NSArray *pubs = [self clickedOrSelectedPublications];
    if ([pubs count] == 0)
        return nil;
        
    NSURL *fileURL = nil;
    for (BibItem *pub in pubs) {
        for (BDSKLinkedFile *file in [pub files]) {
            if ([file isFile] && [file path]) {
                fileURL = [file URL];
                break;
            }
        }
        if (fileURL)
            break;
    }
    return [NSSharingService sharingServicesForItems:[NSArray arrayWithObjects:@"", fileURL, nil]];
}

@end

#pragma mark -

@implementation BDSKFileViewObject

@synthesize URL, string;

- (instancetype)initWithURL:(NSURL *)aURL string:(NSString *)aString {
    self = [super init];
    if (self) {
        URL = [aURL copy];
        string = [aString copy];
    }
    return self;
}

@end
