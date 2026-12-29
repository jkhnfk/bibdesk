//
//  BDSKErrorObjectController.m
//  Bibdesk
//
//  Created by Adam Maxwell on 08/12/05.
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

#import "BDSKErrorObjectController.h"
#import "BDSKErrorObject.h"
#import "BDSKErrorManager.h"
#import "BDSKErrorEditor.h"
#import "BDSKStringConstants.h"
#import "BDSKOwnerProtocol.h"
#import "BibDocument.h"
#import "BibDocument_Actions.h"
#import "BibItem.h"
#import "BDSKEditor.h"
#import "NSWindowController_BDSKExtensions.h"
#import "BDSKPublicationsArray.h"
#import "BDSKTableView.h"
#import "NSError_BDSKExtensions.h"

#define BDSKLineNumberTransformerName @"BDSKLineNumber"

#define BDSKErrorPanelFrameAutosaveName @"BDSKErrorPanel"

// put it here because IB chokes on it
@interface BDSKLineNumberTransformer : NSValueTransformer @end

#pragma mark -

@implementation BDSKErrorObjectController

@synthesize errorTableView, errorsController, filterManager, hideWarnings;

static BDSKErrorObjectController *sharedErrorObjectController = nil;

+ (void)initialize;
{
    BDSKINITIALIZE;
	[NSValueTransformer setValueTransformer:[[BDSKLineNumberTransformer alloc] init] forName:BDSKLineNumberTransformerName];
}

+ (BDSKErrorObjectController *)sharedErrorObjectController;
{
    if (sharedErrorObjectController == nil)
        sharedErrorObjectController = [[BDSKErrorObjectController alloc] init];
    return sharedErrorObjectController;
}

- (instancetype)initWithWindow:(NSWindow *)window;
{
    BDSKPRECONDITION(sharedErrorObjectController == nil);
    self = [super initWithWindow:nil];
    if (self) {
        errors = [[NSMutableArray alloc] init];
        allItemsManager = [[BDSKErrorManager alloc] init];
        managers = [[NSMutableArray alloc] initWithObjects:allItemsManager, nil];
        lastIndex = 0;
        filterManager = allItemsManager;
        hideWarnings = NO;
        
        [[NSNotificationCenter defaultCenter] addObserver:self
                                                 selector:@selector(handleRemoveDocumentNotification:)
                                                     name:BDSKDocumentControllerRemoveDocumentNotification
                                                   object:nil];
        [[NSNotificationCenter defaultCenter] addObserver:self
                                                 selector:@selector(handleRemovePublicationNotification:)
                                                     name:BDSKDocumentDidRemoveItemNotification
                                                   object:nil];
    }
    
    return self;
}

- (NSString *)windowNibName {
    return @"BDSKErrorPanel";
}

- (void)windowDidLoad;
{
    [self setWindowFrameAutosaveName:BDSKErrorPanelFrameAutosaveName];
    
    [errorTableView setDoubleAction:@selector(gotoError:)];
    
    [errorTableView setDraggingSourceOperationMask:NSDragOperationEvery forLocal:YES];
    [errorTableView setDraggingSourceOperationMask:NSDragOperationEvery forLocal:NO];
}

- (void)updateFilter {
    NSPredicate *predicate = nil;
    NSPredicate *warningsPredicate = nil;
    NSPredicate *managerPredicate = nil;
    if (hideWarnings)
        warningsPredicate = [NSPredicate predicateWithFormat:@"isIgnorableWarning == FALSE"];
    if (filterManager && filterManager != allItemsManager)
        managerPredicate = [NSPredicate predicateWithFormat:@"editor.manager == %@", filterManager];
    if (warningsPredicate) {
        if (managerPredicate)
            predicate = [NSCompoundPredicate andPredicateWithSubpredicates:@[warningsPredicate, managerPredicate]];
        else
            predicate = warningsPredicate;
    } else {
        predicate = managerPredicate;
    }
    [errorsController setFilterPredicate:predicate];
}

#pragma mark Accessors

#pragma mark | errors

- (NSArray *)errors {
    return errors;
}

- (NSUInteger)countOfErrors {
    return [errors count];
}

- (BDSKErrorObject *)objectInErrorsAtIndex:(NSUInteger)idx {
    return [errors objectAtIndex:idx];
}

- (void)insertObject:(BDSKErrorObject *)obj inErrorsAtIndex:(NSUInteger)idx {
    [errors insertObject:obj atIndex:idx];
}

- (void)insertErrors:(NSArray *)objs atIndexes:(NSIndexSet *)indexes {
    [errors insertObjects:objs atIndexes:indexes];
}

- (void)removeObjectFromErrorsAtIndex:(NSUInteger)idx {
    [errors removeObjectAtIndex:idx];
}

- (void)removeErrorsAtIndexes:(NSIndexSet *)indexes  {
    [errors removeObjectsAtIndexes:indexes];
}

#pragma mark | managers

- (NSArray *)managers {
    return managers;
}

- (NSUInteger)countOfManagers {
    return [managers count];
}

- (BDSKErrorManager *)objectInManagersAtIndex:(NSUInteger)theIndex {
    return [managers objectAtIndex:theIndex];
}

- (void)insertObject:(BDSKErrorManager *)obj inManagersAtIndex:(NSUInteger)theIndex {
    [managers insertObject:obj atIndex:theIndex];
}

- (void)removeObjectFromManagersAtIndex:(NSUInteger)theIndex {
    [managers removeObjectAtIndex:theIndex];
}

- (void)addManager:(BDSKErrorManager *)manager{
    [manager setErrorController:self];
    [self insertObject:manager inManagersAtIndex:[self countOfManagers]];
}

- (void)removeManager:(BDSKErrorManager *)manager{
    if ([self filterManager] == manager)
        [self setFilterManager:allItemsManager];
    [manager setErrorController:nil];
    [self removeObjectFromManagersAtIndex:[managers indexOfObject:manager]];
}

#pragma mark | filters

- (void)setFilterManager:(BDSKErrorManager *)manager {
    if (filterManager != manager) {
        filterManager = manager;
		[self updateFilter];
    }
}

- (void)setHideWarnings:(BOOL)flag {
    if(hideWarnings != flag) {
        hideWarnings = flag;
		[self updateFilter];
    }
}

#pragma mark Getting editors

- (BDSKErrorEditor *)editorForDocument:(BibDocument *)document pasteDragData:(NSData *)data{
    BDSKASSERT(document != nil);
    
    BDSKErrorEditor *editor = nil;
    BDSKErrorManager *manager = nil;
    
    for (manager in managers) {
        if(document == [manager sourceDocument])
            break;
    }
    
    if (manager == nil) {
        manager = [(BDSKErrorManager *)[BDSKErrorManager alloc] initWithDocument:document];
        [self addManager:manager];
    }
    
    if (data) {
        editor = [[BDSKErrorEditor alloc] initWithPasteDragData:data];
        [manager addEditor:editor];
    } else {
        editor = [manager mainEditor];
        if (editor == nil) {
            editor = [(BDSKErrorEditor *)[BDSKErrorEditor alloc] initWithFileURL:[document fileURL]];
            [manager addEditor:editor];
        }
    }
    
    return editor;
}

// double click in the error tableview
- (void)showEditorForErrorObject:(BDSKErrorObject *)errObj{
    NSString *fileName = [errObj fileName];
    BDSKErrorEditor *editor = [errObj editor];
    BibItem *pub = [errObj publication];

    // fileName is nil for paste/drag and author parsing errors; check for a pub first, since that's the best way to edit
    if (pub) {
        // if we have an error for a pub, it should be from a BibDocument. Otherwise we would have ignored it, see endObservingErrorsForDocument:...
        [[(BibDocument *)[pub owner] editPub:pub] setKeyField:[errObj field] ?: BDSKAuthorString];
    } else if (nil == fileName || [[NSFileManager defaultManager] fileExistsAtPath:fileName]) {
        [editor showWindow:self];
        [editor gotoLine:[errObj lineNumber]];
    } else NSBeep();
}

#pragma mark Managing managers, editors and errors

// failed load of a document
- (void)documentFailedLoad:(BibDocument *)document shouldEdit:(BOOL)shouldEdit{
    // remove any earlier failed load editors unless we're editing them
    NSUInteger idx = [managers count];
    BDSKErrorManager *manager;
    
    while (idx--) {
        manager = [managers objectAtIndex:idx];
        if([manager sourceDocument] == document){
            [manager setSourceDocument:nil];
            if(shouldEdit)
                [[manager mainEditor] showWindow:self];
        }else if([manager sourceDocument] == nil && manager != allItemsManager){
            [manager removeClosedEditors];
        }
    }
    
    // there shouldn't be any at this point, but just make sure
    [self removeErrorsForPublications:[document publications]];
}

- (void)pasteDragOrRevertFailedAndShouldEdit:(BOOL)shouldEdit{
    BDSKErrorObject *errObj = (lastIndex < [self countOfErrors]) ? [self objectInErrorsAtIndex:lastIndex] : nil;
    if (errObj == nil)
        return;
    
    BDSKErrorEditor *editor = [errObj editor];
    if([editor isPasteDrag] == NO && [editor isWindowLoaded] && [editor isWindowVisible] == NO)
        [editor loadFile:self];
    
    if(shouldEdit){
        [editor showWindow:self];
        [editor gotoLine:[errObj lineNumber]];
        NSIndexSet *indexes = [NSIndexSet indexSetWithIndexesInRange:NSMakeRange(lastIndex, [self countOfErrors] - lastIndex)];
        [errorTableView selectRowIndexes:indexes byExtendingSelection:NO];
    }
}

// remove a document
- (void)handleRemoveDocumentNotification:(NSNotification *)notification{
    BibDocument *document = [notification object];
    // clear reference to document in its editors and close it when it is not editing
    NSUInteger idx = [managers count];
    BDSKErrorManager *manager;
    
    while (idx--) {
        manager = [managers objectAtIndex:idx];
        if([[manager sourceDocument] isEqual:document]){
            [manager setSourceDocument:nil];
            [manager removeClosedEditors];
        }
    }
    
    if ([document respondsToSelector:@selector(publications)])
    [self removeErrorsForPublications:[document publications]];
}

// remove a publication
- (void)handleRemovePublicationNotification:(NSNotification *)notification{
    NSArray *pubs = [[notification userInfo] objectForKey:BDSKDocumentPublicationsKey];
    [self removeErrorsForPublications:pubs];
}

- (void)removeErrorsForPublications:(NSArray *)pubs{
    NSIndexSet *indexesToRemove = [errors indexesOfObjectsPassingTest:^BOOL (BDSKErrorObject *errObj, NSUInteger i, BOOL *stop){
            BibItem *pub = [errObj publication];
            return pub != nil && [pubs containsObject:pub];
        }];
    
    // batch changes
    if ([indexesToRemove count])
        [self removeErrorsAtIndexes:indexesToRemove];
}

- (void)removeErrorsForEditor:(BDSKErrorEditor *)editor{
    NSIndexSet *indexesToRemove = [errors indexesOfObjectsPassingTest:^(BDSKErrorObject *errObj, NSUInteger i, BOOL *stop){
            return [[errObj editor] isEqual:editor];
        }];
    
    // batch these; this method is particularly slow (order of minutes) with a large number of errors, when closing the associated document, since using [self removeObjectFromErrorsAtIndex:index] in the loop causes KVO notifications to reload the tableview (although the tooltip rebuild appears to be what kills performance)
    [self removeErrorsAtIndexes:indexesToRemove];
}

#pragma mark Actions

// copy error messages
- (IBAction)copy:(id)sender{
    if ([errorTableView canCopy])
        [errorTableView copy:nil];
    else
        NSBeep();
}

- (IBAction)gotoError:(id)sender{
    NSInteger clickedRow = [sender clickedRow];
    if(clickedRow != -1)
        [self showEditorForErrorObject:[[errorsController arrangedObjects] objectAtIndex:clickedRow]];
}

#pragma mark Error notification handling

- (void)startObservingErrors{
    if(currentErrors == nil){
        currentErrors = [[NSMutableArray alloc] initWithCapacity:10];
    } else {
        BDSKASSERT([currentErrors count] == 0);
        [currentErrors removeAllObjects];
    }
    lastIndex = [self countOfErrors];
}

- (void)endObservingErrorsForDocument:(BibDocument *)document pasteDragData:(NSData *)data {
    if([currentErrors count]){
        if(document != nil){ // this should happen only for temporary author objects, which we ignore as they don't belong to any document
            BDSKErrorEditor *editor = [self editorForDocument:document pasteDragData:data];
            NSArray *oldErrors = [editor errors];
            if ([oldErrors count] == 0) {
                [editor setErrors:currentErrors];
            } else if ([[currentErrors firstObject] publication]) {
                [editor setErrors:[oldErrors arrayByAddingObjectsFromArray:currentErrors]];
            } else { // remove errors from previous failed load when reverting
                [self removeErrorsForEditor:editor];
                [editor setErrors:currentErrors];
            }
            [currentErrors setValue:editor forKey:@"editor"];
            [self insertErrors:currentErrors atIndexes:[NSIndexSet indexSetWithIndexesInRange:NSMakeRange([errors count], [currentErrors count])]];
            if([self isWindowVisible] == NO && ([[NSUserDefaults standardUserDefaults] boolForKey:BDSKShowWarningsKey] || NSNotFound != [currentErrors indexOfObjectPassingTest:^BOOL(BDSKErrorObject *errObj, NSUInteger i, BOOL *stop){ return [errObj isIgnorableWarning] == NO; }]))
                [self showWindow:self];
        }
        [currentErrors removeAllObjects];
    }
}

- (void)endObservingErrorsForPublication:(BibItem *)pub field:(NSString *)field{
    if([currentErrors count]){
        id document = [pub owner];
        // we can't and shouldn't manage errors from external groups
        if ([document isDocument] == NO)
            document = nil;
        [currentErrors setValue:pub forKey:@"publication"];
        [currentErrors setValue:field forKey:@"field"];
        [self endObservingErrorsForDocument:document pasteDragData:nil];
    }
}

- (void)reportError:(BDSKErrorObject *)obj{
    [currentErrors addObject:obj];
}

#pragma mark NSErrorRecoveryAttempting protocol

// Error recovery for bibtex parser errors, see BibDocument and BDSKStringParser for the errors
// The options are (cancel, keep going, edit)
- (BOOL)attemptRecoveryFromError:(NSError *)error optionIndex:(NSUInteger)recoveryOptionIndex {
    // this is set when the document failed to load
    BibDocument *doc = [[error userInfo] objectForKey:BDSKFailedDocumentErrorKey];
    BOOL shouldKeepGoing = recoveryOptionIndex == 1;
    BOOL shouldEdit = recoveryOptionIndex == 2;
    if(shouldEdit)
        [self showWindow:self];
    if (doc == nil)
        // paste/drag or revert failed
        [self pasteDragOrRevertFailedAndShouldEdit:shouldEdit];
    else if (shouldKeepGoing == NO)
        // the document failed to load, the user chose not to keep going, register failure
        [self documentFailedLoad:doc shouldEdit:shouldEdit];
    // return YES to accept for Keep Going, otherwise return NO
    return shouldKeepGoing;
}

#pragma mark TableView delegate

- (NSView *)tableView:(NSTableView *)tv viewForTableColumn:(NSTableColumn *)tableColumn row:(NSInteger)row {
    return [tv makeViewWithIdentifier:[tableColumn identifier] owner:self];
}

#pragma mark TableView dataSource

// dummy, we use bindings
- (NSInteger)numberOfRowsInTableView:(NSTableView *)tv { return 0; }
- (id)tableView:(NSTableView *)tv objectValueForTableColumn:(NSTableColumn *)aTableColumn row:(NSInteger)row { return nil; }

- (BOOL)tableView:(NSTableView *)tv writeRowsWithIndexes:(NSIndexSet *)rowIndexes toPasteboard:(NSPasteboard *)pboard {
    NSMutableString *s = [NSMutableString string];
    NSInteger lineNumber;
    
    for (BDSKErrorObject *errObj in [[errorsController arrangedObjects] objectsAtIndexes:rowIndexes]) {
        [s appendString:[[errObj editor] displayName]];
        [s appendString:@"\t\t"];
        
        lineNumber = [errObj lineNumber];
        if(lineNumber == -1)
            [s appendString:NSLocalizedString(@"Unknown line number", @"Error message for error window")];
        else
            [s appendFormat:@"%ld", (long)lineNumber];
        [s appendString:@"\t\t"];
        
        [s appendString:[errObj errorClassName]];
        [s appendString:@"\t\t"];
        
        [s appendString:[errObj errorMessage]];
        [s appendString:@"\n\n"];
    }
    [pboard clearContents];
    [pboard writeObjects:@[s]];
    return YES;
}

@end

#pragma mark -
#pragma mark Line number transformer

@implementation BDSKLineNumberTransformer

+ (Class)transformedValueClass {
    return [NSString class];
}

+ (BOOL)allowsReverseTransformation {
    return NO;
}

- (id)transformedValue:(id)number {
	return ([number integerValue] == -1) ? @"?" : [number stringValue];
}

@end
