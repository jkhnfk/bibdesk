//
//  BDSKPersonController.m
//  BibDesk
//
//  Created by Michael McCracken on Thu Mar 18 2004.
/*
 This software is Copyright (c) 2004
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

#import "BDSKPersonController.h"
#import "BDSKTypeManager.h"
#import "BibDocument.h"
#import "BibDocument_Actions.h"
#import "BibAuthor.h"
#import "BibItem.h"
#import "BDSKBibTeXParser.h"
#import "BDSKPublicationsArray.h"
#import "BDSKStringConstants.h"
#import "NSString_BDSKExtensions.h"
#import "NSWindowController_BDSKExtensions.h"
#import "NSImage_BDSKExtensions.h"
#import "BDSKTableView.h"
#import "BDSKGroupsArray.h"
#import "BDSKExternalGroup.h"
#import "NSObject_BDSKExtensions.h"
#import "NSFileManager_BDSKExtensions.h"
#import "BDSKOwnerProtocol.h"
#import "NSPointerFunctions_BDSKExtensions.h"

@implementation BDSKPersonController

@synthesize nameTextField, imageView, publicationTableView, nameTableView, fieldTableView, splitView, fieldNameSplitView, publicationArrayController, fieldArrayController, nameArrayController, editButton, editSheet, editField, editMessageField, person, names, fields, personOwner=owner;
@dynamic publicationItems, image;

+ (NSSet *)keyPathsForValuesAffectingValueForKey:(NSString *)key {
    NSSet *keyPaths = [super keyPathsForValuesAffectingValueForKey:key];
    if ([key isEqualToString:@"image"])
        keyPaths = [keyPaths setByAddingObjectsFromSet:[NSSet setWithObjects:@"person", nil]];
    return keyPaths;
}

- (NSString *)windowNibName{ return @"BDSKPersonWindow"; }

- (instancetype)initWithPerson:(BibAuthor *)aPerson{

    self = [super initWithWindow:nil];
	if(self){
        // get this first and save it, as the person may become invalid later
        owner = [[aPerson publication] owner];
        publicationItems = nil;
        names = nil;
        fields = [[[BDSKTypeManager sharedManager] personFieldsSet] copy];
        isEditable = [owner isDocument];
        [self setPerson:aPerson];
	}
	return self;

}

- (void)dealloc{
    [publicationTableView setDelegate:nil];
    [publicationTableView setDataSource:nil];
    [nameTableView setDelegate:nil];
    [nameTableView setDataSource:nil];
    [fieldTableView setDelegate:nil];
    [fieldTableView setDataSource:nil];
    [splitView setDelegate:nil];
    [fieldNameSplitView setDelegate:nil];
    [imageView setDelegate:nil];
}

- (void)windowDidLoad{
    [publicationTableView setFontNamePreferenceKey:BDSKPersonTableViewFontNameKey];
    [publicationTableView setFontSizePreferenceKey:BDSKPersonTableViewFontSizeKey];
	
    [publicationTableView sizeToFit];
    [nameTextField sizeToFit];
    [fieldTableView sizeToFit];
    
    [imageView setDraggingSourceOperationMask:NSDragOperationCopy forLocal:NO];
	[imageView setDelegate:self];
	[splitView setAutosaveName:@"BibPersonView"];

    if (isEditable) {
        [[NSNotificationCenter defaultCenter] addObserver:self
                                                 selector:@selector(handleBibItemAddDel:)
                                                     name:BDSKDocumentDidAddItemNotification
                                                   object:owner];
        [[NSNotificationCenter defaultCenter] addObserver:self
                                                 selector:@selector(handleBibItemAddDel:)
                                                     name:BDSKDocumentDidRemoveItemNotification
                                                   object:owner];
    } else {
        [[NSNotificationCenter defaultCenter] addObserver:self
                                                 selector:@selector(handleGroupWillBeRemoved:)
                                                     name:BDSKWillRemoveExternalGroupsNotification
                                                   object:[self document]];
        [[NSNotificationCenter defaultCenter] addObserver:self
                                                 selector:@selector(handleBibItemAddDel:)
                                                     name:BDSKExternalGroupUpdatedNotification
                                                   object:owner];
    }
    [[NSNotificationCenter defaultCenter] addObserver:self
                                             selector:@selector(handleBibItemChanged:)
                                                 name:BDSKBibItemChangedNotification
                                               object:nil];
    
	[self updateUI];
    [publicationTableView setDoubleAction:@selector(openSelectedPub:)];
    
    
    if (isEditable) {
        [nameTableView setDoubleAction:@selector(edit:)];
        [imageView registerForDraggedTypes:@[(__bridge NSString *)kUTTypeVCard]];
    }
    
    [editButton setEnabled:isEditable];
    
    NSSortDescriptor *sortDescriptor = [[NSSortDescriptor alloc] initWithKey:@"publication.title" ascending:YES selector:@selector(caseInsensitiveCompare:)];
    [publicationArrayController setSortDescriptors:@[sortDescriptor]];
    sortDescriptor = [[NSSortDescriptor alloc] initWithKey:@"self" ascending:YES selector:@selector(caseInsensitiveCompare:)];
    [fieldArrayController setSortDescriptors:@[sortDescriptor]];
    sortDescriptor = [[NSSortDescriptor alloc] initWithKey:@"length" ascending:NO selector:@selector(compare:)];
    [nameArrayController setSortDescriptors:@[sortDescriptor]];
    
    [nameTableView selectAll:self];
    [fieldTableView selectAll:self];
}

- (NSString *)windowTitleForDocumentDisplayName:(NSString *)displayName{
    NSString *title = [person name];
    NSString *subtitle = displayName;
    if ([owner isDocument] == NO)
        subtitle = [(BDSKGroup *)owner displayName];
    if ([NSString isEmptyString:subtitle] == NO) {
        if (@available(macOS 11.0, *))
            [[self window] setSubtitle:subtitle];
        else
            title = [NSString stringWithFormat:@"%@ %@ %@", title, [NSString emdashString], subtitle];
    }
    return title;
}

- (void)synchronizeWindowTitleWithDocumentName {
    [super synchronizeWindowTitleWithDocumentName];
    // clearing the proxy icon when this does not belong to the document
    if ([owner isDocument] == NO)
        [[self window] setRepresentedURL:nil];
}

- (void)windowWillClose:(NSNotification *)note {
    [[self undoManager] removeAllActionsWithTarget:self];
    [publicationTableView setDelegate:nil];
    [publicationTableView setDataSource:nil];
    [publicationTableView setFontNamePreferenceKey:nil];
    [publicationTableView setFontSizePreferenceKey:nil];
    [[NSNotificationCenter defaultCenter] removeObserver:self];
    // make sure we won't try to access this, e.g. in a delayed setPublicationItems:
    owner = nil;
    [[self class] cancelPreviousPerformRequestsWithTarget:self selector:@selector(setPublicationItems:) object:nil];
}

- (void)updateFilter {
    NSSet *fieldSet = [NSSet setWithArray:[fieldArrayController selectedObjects]];
    NSSet *nameSet = [NSSet setWithArray:[nameArrayController selectedObjects]];
    
    NSExpression *lhs, *rhs;
    NSPredicate *fieldPredicate, *namePredicate, *predicate;
    
    lhs = [NSExpression expressionForKeyPath:@"fields"];
    rhs = [NSExpression expressionForConstantValue:fieldSet];
    fieldPredicate = [NSComparisonPredicate predicateWithLeftExpression:lhs rightExpression:rhs customSelector:@selector(intersectsSet:)];
    lhs = [NSExpression expressionForKeyPath:@"names"];
    rhs = [NSExpression expressionForConstantValue:nameSet];
    namePredicate = [NSComparisonPredicate predicateWithLeftExpression:lhs rightExpression:rhs customSelector:@selector(intersectsSet:)];
    predicate = [NSCompoundPredicate andPredicateWithSubpredicates:@[fieldPredicate, namePredicate]];
    
    [publicationArrayController setFilterPredicate:predicate];
}

- (void)updatePublicationItems{
    publicationItems = [[NSMutableArray alloc] init];
    
    NSMutableSet *theNames = [NSMutableSet set];
    NSHashTable *peopleSet = [[NSHashTable alloc] initWithPointerFunctions:[NSPointerFunctions equivalencePointerFunctions] capacity:0];;
    NSArray *pubs = [owner publications];
    
    for (BibItem *pub in pubs) {
        NSDictionary *info = nil;
        NSMutableSet *fieldSet = nil;
        NSMutableSet *nameSet = nil;
        
        for (NSString *field in fields) {
            NSArray *people = [pub peopleArrayForField:field];
            
            for (BibAuthor *author in people)
                [peopleSet addObject:author];
            
            if ([peopleSet containsObject:person]) {
                NSString *name;
                
                for (BibAuthor *aPerson in people) {
                    if ([aPerson isEquivalent:person]) {
                        if (info == nil) {
                            fieldSet = [[NSMutableSet alloc] init];
                            nameSet = [[NSMutableSet alloc] init];
                            info = [[NSDictionary alloc] initWithObjectsAndKeys:pub, @"publication", nameSet, @"names", fieldSet, @"fields", nil];
                            [publicationItems addObject:info];
                        }
                        
                        name = [aPerson originalName];
                        [nameSet addObject:name];
                        [fieldSet addObject:field];
                        [theNames addObject:name];
                    }
                }
                
            }
            [peopleSet removeAllObjects];
        }
    }
    
    // @@ probably want to try to preserve selection
    [self setNames:theNames];
}

#pragma mark accessors

- (NSArray *)publicationItems{
    if (publicationItems == nil)
        [self updatePublicationItems];
    return publicationItems;
}

- (void)setPublicationItems:(NSArray *)items{
    if(publicationItems != items){
        publicationItems = [items mutableCopy];
    }
}

- (void)setPerson:(BibAuthor *)newPerson {
    if(newPerson != person){        
        if (nil != person) {
            [[[self undoManager] prepareWithInvocationTarget:self] setPerson:person];
        }
        person = [newPerson copy];
        [self synchronizeWindowTitleWithDocumentName];
    }
}

- (NSImage *)image{
    NSImage *image = nil;
    NSData *data = [person imageData];
    if (data)
        image = [[NSImage alloc] initWithData:data];
    return image ?: [[NSWorkspace sharedWorkspace] iconForFileType:@"vcf"];
}

#pragma mark actions

- (IBAction)edit:(id)sender {
    NSString *selFields = [[fieldArrayController selectedObjects] valueForKeyPath:@"quotedStringIfNotEmpty.@componentsJoinedByCommaAndAnd"];
    NSString *selNames = [[nameArrayController selectedObjects] valueForKeyPath:@"quotedStringIfNotEmpty.@componentsJoinedByCommaAndAnd"];
	NSString *message = [NSString stringWithFormat:NSLocalizedString(@"This will change every occurrence of %@ in any %@ field of the displayed publications.", @"Informative text in alert dialog"), selNames, selFields];
    
    // @@ nameArrayController can be empty after undo; should edit be disabled in that case?
    if ([[nameArrayController selectedObjects] count]) {
        [editMessageField setStringValue:message];
        [editField setStringValue:[[nameArrayController selectedObjects] objectAtIndex:0]];
        [editField selectText:self];
        
        [[self window] beginSheet:editSheet completionHandler:^(NSModalResponse result){
            if (result == NSModalResponseOK) {
                NSString *newName = [editField stringValue];
                if ([NSString isEmptyString:newName] == NO)
                    [self changeNameToString:newName];
            }
        }];
    }
}

- (IBAction)dismissEditSheet:(id)sender {
    [NSApp endSheet:editSheet returnCode:[sender tag]];
    [editSheet orderOut:self];
}

- (void)updateUI{
	[nameTextField setStringValue:[person name]];
	[publicationTableView reloadData];
}

- (void)handleBibItemChanged:(NSNotification *)note{
    NSString *key = [[note userInfo] valueForKey:BDSKBibItemKeyKey];
    if (([key isPersonField] || key == nil) && owner) {
        [self performSelectorOnce:@selector(setPublicationItems:) withObject:nil afterDelay:0.0];
    }
}

- (void)handleBibItemAddDel:(NSNotification *)note{
    // we may be adding or removing items, so we can't check publications for containment
    // BDSKExternalGroupPublicationsKey is the same, so we don't care
    if (owner && [[note userInfo] objectForKey:BDSKDocumentPublicationsKey]) {
        [self performSelectorOnce:@selector(setPublicationItems:) withObject:nil afterDelay:0.0];
    }
}

- (void)handleGroupWillBeRemoved:(NSNotification *)note{
    NSArray *groups = [[note userInfo] objectForKey:BDSKDocumentGroupsKey];
    
    if ([groups containsObject:owner])
        [self close];
}

- (void)customFieldsDidChange:(NSNotification *)note{
    BDSKFieldTypeMask change = [[[note userInfo] objectForKey:BDSKChangedFieldTypesKey] unsignedIntegerValue];
    if ((change & BDSKFieldTypeMaskPerson)) {
        fields = [[[BDSKTypeManager sharedManager] personFieldsSet] copy];
        [self setPublicationItems:nil];
    }
}

- (void)openSelectedPub:(id)sender{
    NSInteger row = [publicationTableView selectedRow];
    if (row != -1)
        [(BibDocument *)[self document] editPub:[[[publicationArrayController arrangedObjects] objectAtIndex:row] valueForKey:@"publication"]];
}

- (void)changeNameToString:(NSString *)newNameString{
    // keep copies as they may change during iteration, depending on NSArrayControllers implementation which we do not know
    NSArray *pubs = [[publicationArrayController arrangedObjects] copy];
    NSSet *selFields = [NSSet setWithArray:[fieldArrayController selectedObjects]];
    NSSet *selNames = [NSSet setWithArray:[nameArrayController selectedObjects]];
    
    BibItem *pub;
    BibAuthor *aPerson;
    
    NSMutableArray *people;
    CFIndex idx;
    BOOL found;
    
    // this is only used as a placeholder for the name, so we don't care about its pub or field
    BibAuthor *newPerson = [BibAuthor authorWithName:newNameString];
    
    for (NSDictionary *item in pubs) {
        
        pub = [item objectForKey:@"publication"];
        
        for (NSString *field in [item objectForKey:@"fields"]) {
            // we only replace in the selected fields
            if ([selFields containsObject:field]) {
                
                // get the array of BibAuthor objects from a person field
                people = [[pub peopleArrayForField:field inherit:NO] mutableCopy];
                idx = [people count];
                found = NO;
                
                while (idx--) {
                    aPerson = [people objectAtIndex:idx];
                    // we only replace the selected names
                    if ([selNames containsObject:[aPerson originalName]]) {
                        [people replaceObjectAtIndex:idx withObject:newPerson];
                        found = YES;
                    }
                }
                
                if (found)
                    [pub setField:field toValue:[[people valueForKey:@"originalName"] componentsJoinedByString:@" and "]];
                
            }
        }
    }
    
    [self setPerson:newPerson];
    
	[[self  undoManager] setActionName:NSLocalizedString(@"Change Author Name", @"Undo action name")];
    
    // needed to update our tableview with the new publications list after setting a new person
    [self handleBibItemChanged:nil];

	[self updateUI];
}

#pragma mark TableView delegate

- (NSView *)tableView:(NSTableView *)tableView viewForTableColumn:(NSTableColumn *)tableColumn row:(NSInteger)row {
    return [tableView makeViewWithIdentifier:[tableColumn identifier] owner:self];
}

- (void)tableViewSelectionDidChange:(NSNotification *)notification {
    if ([notification object] == nameTableView || [notification object] == fieldTableView) {
        [self updateFilter];
    }
}

#pragma mark Dragging delegate methods

- (NSDragOperation)dragImageView:(BDSKDragImageView *)view validateDrop:(id <NSDraggingInfo>)sender {
    if(isEditable == NO)
        return NO;
    
    if ([[sender draggingSource] isEqual:view])
		return NSDragOperationNone;
	
	NSPasteboard *pboard = [sender draggingPasteboard];
    
    if([pboard canReadItemWithDataConformingToTypes:@[(__bridge NSString *)kUTTypeVCard]])
        return NSDragOperationCopy;

    return NSDragOperationNone;
}

- (BOOL)dragImageView:(BDSKDragImageView *)view acceptDrop:(id <NSDraggingInfo>)sender {
    NSPasteboard *pboard = [sender draggingPasteboard];
    
    if([pboard canReadItemWithDataConformingToTypes:@[(__bridge NSString *)kUTTypeVCard]] == NO)
        return NO;
	
	BibAuthor *newAuthor = [BibAuthor authorWithVCardRepresentation:[pboard dataForType:(__bridge NSString *)kUTTypeVCard]];
	
	if([newAuthor isEqual:[BibAuthor emptyAuthor]])
		return NO;
    
    NSString *selFields = [[fieldArrayController selectedObjects] valueForKeyPath:@"quotedStringIfNotEmpty.@componentsJoinedByCommaAndAnd"];
    NSString *selNames = [[nameArrayController selectedObjects] valueForKeyPath:@"quotedStringIfNotEmpty.@componentsJoinedByCommaAndAnd"];
	NSString *message = [NSString stringWithFormat:NSLocalizedString(@"This will change every occurrence of %@ in any %@ field of the displayed publications.", @"Informative text in alert dialog"), selNames, selFields];
    
    [editMessageField setStringValue:message];
    [editField setStringValue:[newAuthor name]];
    [editField selectText:self];
    
    [[self window] beginSheet:editSheet completionHandler:^(NSModalResponse result){
        if (result == NSModalResponseOK) {
            NSString *newName = [editField stringValue];
            if ([NSString isEmptyString:newName] == NO)
                [self changeNameToString:newName];
        }
    }];
    
    return YES;
}

- (NSArray *)draggedItemsForDragImageView:(BDSKDragImageView *)view {
	// if we don't have a match in the address book, this will create a new person record
	NSData *data = [person vCardRepresentation];
	BDSKPOSTCONDITION(data);

	if(data == nil)
		return nil;
    
    id item = [[NSFilePromiseProvider alloc] initWithFileType:(__bridge NSString *)kUTTypeVCard delegate:self];
    
    return @[item];
}
 
- (NSImage *)dragImageForDragImageView:(BDSKDragImageView *)view {
	return [[[NSWorkspace sharedWorkspace] iconForFileType:@"vcf"] dragImageWithCount:1];
}

- (void)pasteboard:(NSPasteboard *)pboard item:(NSPasteboardItem *)item provideDataForType:(NSString *)type {
    if ([type isEqualToString:(__bridge NSString *)kUTTypeVCard]) {
        [item setData:[person vCardRepresentation] forType:type];
    }
}

- (NSString *)filePromiseProvider:(NSFilePromiseProvider *)filePromiseProvider fileNameForType:(NSString *)fileType {
    return [[person name] stringByAppendingPathExtension:@"vcf"];
}

- (void)filePromiseProvider:(NSFilePromiseProvider *)filePromiseProvider writePromiseToURL:(NSURL *)fileURL completionHandler:(void (^)(NSError *))completionHandler {
    NSError *error = nil;
    [[person vCardRepresentation] writeToURL:fileURL options:NSDataWritingAtomic error:&error];
    completionHandler(error);
}

#pragma mark Splitview delegate methods

- (BOOL)splitView:(NSSplitView *)sender canCollapseSubview:(NSView *)subview {
    return [sender isEqual:splitView] && [subview isEqual:[[sender subviews] firstObject]];
}

- (BOOL)splitView:(NSSplitView *)sender doubleClickedOnDividerAtIndex:(NSInteger)dividerIndex {
    if ([sender isEqual:splitView]) {
        NSView *subview = [[sender subviews] firstObject];
        CGFloat position = [sender minPossiblePositionOfDividerAtIndex:0];
        if ([sender isSubviewCollapsed:subview])
            position += 80.0;
        [sender setPosition:position ofDividerAtIndex:0];
    }
    return NO;
}

- (BOOL)splitView:(NSSplitView *)sender shouldCollapseSubview:(NSView *)subview forDoubleClickOnDividerAtIndex:(NSInteger)dividerIndex {
    return [sender isEqual:splitView] && [subview isEqual:[[sender subviews] firstObject]];
}

- (CGFloat)splitView:(NSSplitView *)sender constrainMinCoordinate:(CGFloat)proposedMin ofSubviewAt:(NSInteger)dividerIndex {
    if ([sender isEqual:splitView])
        return proposedMin + 20.0;
    return proposedMin;
}

#pragma mark Undo Manager

- (NSUndoManager *)undoManager {
	return [owner undoManager];
}
    
// we want to have the same undoManager as our document, so we use this 
// NSWindow delegate method to return the doc's undomanager ...
- (NSUndoManager *)windowWillReturnUndoManager:(NSWindow *)sender{
	return [self undoManager];
}

@end
