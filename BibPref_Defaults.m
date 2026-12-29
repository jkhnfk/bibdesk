// BibPref_Defaults.m
// Created by Michael McCracken, 2002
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

#import "BibPref_Defaults.h"
#import "BDSKTypeInfoEditor.h"
#import "BDSKBibTeXParser.h"
#import "NSArray_BDSKExtensions.h"
#import "NSWorkspace_BDSKExtensions.h"
#import "NSFileManager_BDSKExtensions.h"
#import "NSMenu_BDSKExtensions.h"
#import "BDSKStringConstants.h"
#import "BDSKFieldNameFormatter.h"
#import "BDSKMacroWindowController.h"
#import "BDSKPreferenceRecord.h"
#import "BDSKTableView.h"
#import "BDSKControlTableCellView.h"
#import "NSWindowController_BDSKExtensions.h"
#import "NSString_BDSKExtensions.h"
#import "NSPasteboard_BDSKExtensions.h"
#import "NSTableView_BDSKExtensions.h"
#import "BDSKControlTableCellView.h"

// this corresponds with the menu item order in the nib
enum {
    BDSKStringType = 0,
    BDSKLocalFileType,
    BDSKRemoteURLType,
    BDSKBooleanType,
    BDSKTriStateType,
    BDSKRatingType,
    BDSKCitationType,
    BDSKPersonType
};

static NSSet *alwaysDisabledFields = nil;

#define FIELD_KEY   @"field"
#define TYPE_KEY    @"type"
#define DEFAULT_KEY @"default"

@implementation BibPref_Defaults

@synthesize useLocalUrlButton, convertURLFieldsButton, removeLocalFileFieldsButton, removeRemoteURLFieldsButton, addRemoveDefaultFieldButton, globalMacroFileSheet, globalMacroFilesTableView, defaultFieldsTableView, editGlobalMacroDefsButton, localFileOptionPopup, pdfViewerPopup, downloadsFolderPopUp;
@dynamic convertURLFields;

+ (void)initialize {
    BDSKINITIALIZE;
    alwaysDisabledFields = [[NSSet alloc] initWithObjects:BDSKAuthorString, BDSKEditorString, nil];
}

- (BDSKFieldTypeMask)resetCustomFields {
    NSArray *defaultFields = [sud stringArrayForKey:BDSKDefaultFieldsKey];
    NSArray *localFileFields = [sud stringArrayForKey:BDSKLocalFileFieldsKey];
    NSArray *remoteURLFields = [sud stringArrayForKey:BDSKRemoteURLFieldsKey];
    NSArray *ratingFields = [sud stringArrayForKey:BDSKRatingFieldsKey];
    NSArray *booleanFields = [sud stringArrayForKey:BDSKBooleanFieldsKey];
    NSArray *triStateFields = [sud stringArrayForKey:BDSKTriStateFieldsKey];
    NSArray *citationFields = [sud stringArrayForKey:BDSKCitationFieldsKey];
    NSArray *personFields = [sud stringArrayForKey:BDSKPersonFieldsKey];
    
    BDSKFieldTypeMask changedTypes = 0;
    
    if (customFieldsArray) {
        NSMutableArray *oldDefaultFields = [[NSMutableArray alloc] init];
        NSMutableArray *oldLocalFileFields = [[NSMutableArray alloc] init];
        NSMutableArray *oldRemoteURLFields = [[NSMutableArray alloc] init];
        NSMutableArray *oldRatingFields = [[NSMutableArray alloc] init];
        NSMutableArray *oldBooleanFields = [[NSMutableArray alloc] init];
        NSMutableArray *oldTriStateFields = [[NSMutableArray alloc] init];
        NSMutableArray *oldCitationFields = [[NSMutableArray alloc] init];
        NSMutableArray *oldPersonFields = [[NSMutableArray alloc] init];
        
        for (NSDictionary *dict in customFieldsArray) {
            NSString *field = [dict objectForKey:FIELD_KEY];
            if([[dict objectForKey:DEFAULT_KEY] boolValue])
                [oldDefaultFields addObject:field];
            switch([[dict objectForKey:TYPE_KEY] integerValue]){
                case BDSKLocalFileType:
                    [oldLocalFileFields addObject:field];
                    break;
                case BDSKRemoteURLType:
                    [oldRemoteURLFields addObject:field];
                    break;
                case BDSKBooleanType:
                    [oldBooleanFields addObject:field];
                    break;
                case BDSKRatingType:
                    [oldRatingFields addObject:field];
                    break;
                case BDSKTriStateType:
                    [oldTriStateFields addObject:field];
                    break;
                case BDSKCitationType:
                    [oldCitationFields addObject:field];
                    break;
                case BDSKPersonType:
                    [oldPersonFields addObject:field];
                    break;
                default:
                    break;
            }
        }
        
        if ([defaultFields isEqualToArray:oldDefaultFields] == NO)
            changedTypes |= BDSKFieldTypeMaskDefault;
        if ([localFileFields isEqualToArray:oldLocalFileFields] == NO || [remoteURLFields isEqualToArray:oldRemoteURLFields] == NO)
            changedTypes |= BDSKFieldTypeMaskURL;
        if ([ratingFields isEqualToArray:oldRatingFields] == NO || [booleanFields isEqualToArray:oldBooleanFields] == NO || [triStateFields isEqualToArray:oldTriStateFields] == NO)
            changedTypes |= BDSKFieldTypeMaskInteger;
        if ([citationFields isEqualToArray:oldCitationFields] == NO)
            changedTypes |= BDSKFieldTypeMaskCitation;
        if ([personFields isEqualToArray:oldPersonFields] == NO)
            changedTypes |= BDSKFieldTypeMaskPerson;
        
        [customFieldsArray removeAllObjects];
        [customFieldsSet removeAllObjects];
    } else {
        customFieldsArray = [[NSMutableArray alloc] initWithCapacity:6];
        customFieldsSet = [[NSMutableSet alloc] initWithCapacity:6];
    }
    
    NSNumber *type;
    NSNumber *isDefault;
    
    // Add Local File fields
    type = [NSNumber numberWithInteger:BDSKLocalFileType];
    for (NSString *field in localFileFields) {
        isDefault = [NSNumber numberWithBool:[defaultFields containsObject:field]];
        NSMutableDictionary *dict = [NSMutableDictionary dictionaryWithObjectsAndKeys:field, FIELD_KEY, type, TYPE_KEY, isDefault, DEFAULT_KEY, nil];
        [customFieldsArray addObject:dict];
        [customFieldsSet addObject:field];
    }
    
    // Add Remote URL fields
    type = [NSNumber numberWithInteger:BDSKRemoteURLType];
    for (NSString *field in remoteURLFields) {
        isDefault = [NSNumber numberWithBool:[defaultFields containsObject:field]];
        NSMutableDictionary *dict = [NSMutableDictionary dictionaryWithObjectsAndKeys:field, FIELD_KEY, type, TYPE_KEY, isDefault, DEFAULT_KEY, nil];
        [customFieldsArray addObject:dict];
        [customFieldsSet addObject:field];
    }
    
    // Add Boolean fields
    type = [NSNumber numberWithInteger:BDSKBooleanType];
    for (NSString *field in booleanFields) {
        isDefault = [NSNumber numberWithBool:[defaultFields containsObject:field]];
        NSMutableDictionary *dict = [NSMutableDictionary dictionaryWithObjectsAndKeys:field, FIELD_KEY, type, TYPE_KEY, isDefault, DEFAULT_KEY, nil];
        [customFieldsArray addObject:dict];
        [customFieldsSet addObject:field];
    }
    
    // Add Tri-State fields
    type = [NSNumber numberWithInteger:BDSKTriStateType];
    for (NSString *field in triStateFields) {
        isDefault = [NSNumber numberWithBool:[defaultFields containsObject:field]];
        NSMutableDictionary *dict = [NSMutableDictionary dictionaryWithObjectsAndKeys:field, FIELD_KEY, type, TYPE_KEY, isDefault, DEFAULT_KEY, nil];
        [customFieldsArray addObject:dict];
        [customFieldsSet addObject:field];
    }
    
    // Add Rating fields
    type = [NSNumber numberWithInteger:BDSKRatingType];
    for (NSString *field in ratingFields){
        isDefault = [NSNumber numberWithBool:[defaultFields containsObject:field]];
        NSMutableDictionary *dict = [NSMutableDictionary dictionaryWithObjectsAndKeys:field, FIELD_KEY, type, TYPE_KEY, isDefault, DEFAULT_KEY, nil];
        [customFieldsArray addObject:dict];
        [customFieldsSet addObject:field];
    }
    
    // Add Citation fields
    type = [NSNumber numberWithInteger:BDSKCitationType];
    for (NSString *field in citationFields) {
        isDefault = [NSNumber numberWithBool:[defaultFields containsObject:field]];
        NSMutableDictionary *dict = [NSMutableDictionary dictionaryWithObjectsAndKeys:field, FIELD_KEY, type, TYPE_KEY, isDefault, DEFAULT_KEY, nil];
        [customFieldsArray addObject:dict];
        [customFieldsSet addObject:field];
    }
    
    // Add Person fields
    type = [NSNumber numberWithInteger:BDSKPersonType];
    for (NSString *field in personFields) {
        isDefault = [NSNumber numberWithBool:[defaultFields containsObject:field]];
        NSMutableDictionary *dict = [NSMutableDictionary dictionaryWithObjectsAndKeys:field, FIELD_KEY, type, TYPE_KEY, isDefault, DEFAULT_KEY, nil];
        [customFieldsArray addObject:dict];
        [customFieldsSet addObject:field];
    }        
    
    // Add any remaining Textual default fields at the beginning
    type = [NSNumber numberWithInteger:BDSKStringType];
    isDefault = @YES;
    for (NSString *field in [defaultFields reverseObjectEnumerator]){
        if([customFieldsSet containsObject:field])
            continue;
        NSMutableDictionary *dict = [NSMutableDictionary dictionaryWithObjectsAndKeys:field, FIELD_KEY, type, TYPE_KEY, isDefault, DEFAULT_KEY, nil];
        [customFieldsArray insertObject:dict atIndex:0];
        [customFieldsSet addObject:field];
    }
    
    return changedTypes;
}

- (instancetype)initWithRecord:(BDSKPreferenceRecord *)aRecord forPreferenceController:(BDSKPreferenceController *)aController {
	if(self = [super initWithRecord:aRecord forPreferenceController:aController]){
        globalMacroFiles = [[NSMutableArray alloc] initWithArray:[sud stringArrayForKey:BDSKGlobalMacroFilesKey]];
       
        customFieldsArray = nil;
		customFieldsSet = nil;
		
		// initialize the default fields from the prefs
        [self resetCustomFields];
	}
	return self;
}

- (void)updateDeleteButton{	
	BOOL shouldEnable = NO;
    NSInteger row = [defaultFieldsTableView selectedRow];
    if(row >= 0)
        shouldEnable = NO == [alwaysDisabledFields containsObject:[[customFieldsArray objectAtIndex:row] objectForKey:FIELD_KEY]];
    [addRemoveDefaultFieldButton setEnabled:shouldEnable forSegment:1];
}

- (void)updateDownloadsFolderPopUp {
    NSString *downloadsFolder = [[[NSUserDefaults standardUserDefaults] stringForKey:BDSKDownloadsDirectoryKey] stringByExpandingTildeInPath];
    if (downloadsFolder == nil)
        downloadsFolder = [[[NSFileManager defaultManager] downloadFolderURL] path];
    NSMenuItem *menuItem = [downloadsFolderPopUp itemAtIndex:0];
    [menuItem setImageAndSize:[[NSWorkspace sharedWorkspace] iconForFile:downloadsFolder]];
    [menuItem setTitle:[[NSFileManager defaultManager] displayNameAtPath:downloadsFolder]];
    [downloadsFolderPopUp selectItemAtIndex:0];
}

- (void)viewDidLoad {
    [super viewDidLoad];
    
    [defaultFieldsTableView sizeToFit];
    
    [globalMacroFilesTableView sizeToFit];

    [globalMacroFilesTableView registerForDraggedTypes:[NSArray arrayWithObjects:NSPasteboardTypeFileURL, NSFilenamesPboardType, nil]];
    
    NSWorkspace *sws = [NSWorkspace sharedWorkspace];
    NSArray *pdfViewers = [sws editorAndViewerNamesAndBundleIDsForType:NSPasteboardTypePDF];
    NSString *pdfViewerID = [[sud dictionaryForKey:BDSKDefaultViewersKey] objectForKey:@"pdf"];
    NSInteger i, iMax = [pdfViewers count];
    NSInteger idx = 0;
    
    while ([pdfViewerPopup numberOfItems] > 4)
        [pdfViewerPopup removeItemAtIndex:2];
    
    [self updateDownloadsFolderPopUp];
    
    for(i = 0; i < iMax; i++){
        NSDictionary *dict = [pdfViewers objectAtIndex:i];
        NSString *bundleID = [dict objectForKey:@"bundleID"];
        [pdfViewerPopup insertItemWithTitle:[dict objectForKey:@"name"] atIndex:i + 2];
        [[pdfViewerPopup itemAtIndex:i + 2] setRepresentedObject:bundleID];
        [(NSMenuItem *)[pdfViewerPopup itemAtIndex:i + 2] setImageAndSize:[dict objectForKey:@"icon"]];
        if([pdfViewerID isEqualToString:bundleID])
            idx = i + 2;
    }
    if(idx == 0 && [pdfViewerID length]){
        NSString *name = [[[NSFileManager defaultManager] displayNameAtPath:[[sws URLForApplicationWithBundleIdentifier:pdfViewerID] path]] stringByDeletingPathExtension];
        [pdfViewerPopup insertItemWithTitle:name atIndex:2];
        [[pdfViewerPopup itemAtIndex:2] setRepresentedObject:pdfViewerID];
        idx = 2;
    }
    
    [pdfViewerPopup selectItemAtIndex:idx];
    
    [self updateDeleteButton];
    
    [defaultFieldsTableView reloadData];
    
    [self addObserverForUserDefaultsKey:BDSKUseLocalUrlAndUrlKey dependentKeys:@[@"convertURLFields"]];
    
    NSTableColumn *tc = [defaultFieldsTableView tableColumnWithIdentifier:DEFAULT_KEY];
    CGFloat width = ceil([[tc headerCell] cellSize].width);
    [tc setWidth:width];
    [tc setMinWidth:width];
    [tc setMaxWidth:width];
    tc = [defaultFieldsTableView tableColumnWithIdentifier:TYPE_KEY];
    BDSKControlTableCellView *view = [defaultFieldsTableView makeViewWithIdentifier:[tc identifier] owner:self];
    NSPopUpButton *popup = (NSPopUpButton *)[view control];
    width = 0.0;
    iMax = [popup numberOfItems];
    for (i = 0; i < iMax; i++) {
        [popup selectItemAtIndex:i];
        width = fmax(width, [view fittingSize].width);
    }
    [tc setWidth:width];
    [tc setMinWidth:width];
    [tc setMaxWidth:width];
    [defaultFieldsTableView sizeToFit];
}

- (void)defaultsDidRevert {
    // these should always be reset, becaus eth prefs may have changed
    [globalMacroFiles setArray:[sud stringArrayForKey:BDSKGlobalMacroFilesKey]];
    BDSKFieldTypeMask changedTypes = [self resetCustomFields];
    if (changedTypes)
        // the field types have changed, so notify the type manager
        [[BDSKTypeManager sharedManager] updateCustomFields:changedTypes];
    [sud removeObjectForKey:BDSKDownloadsDirectoryKey];
    // reset UI, but only if we loaded the nib
    if ([self isViewLoaded]) {
        [self updateDeleteButton];
        // we should use the default viewer by default
        [pdfViewerPopup selectItemAtIndex:0];
        [globalMacroFilesTableView reloadData];
        [defaultFieldsTableView reloadData];
        [self updateDownloadsFolderPopUp];
    }
}

- (void)updatePrefs{
	// we have to make sure that Local-Url and Url are the first in the list
	NSMutableArray *defaultFields = [[NSMutableArray alloc] init];
	NSMutableArray *localFileFields = [[NSMutableArray alloc] init];
	NSMutableArray *remoteURLFields = [[NSMutableArray alloc] init];
    NSMutableArray *ratingFields = [[NSMutableArray alloc] init];
    NSMutableArray *booleanFields = [[NSMutableArray alloc] init];
    NSMutableArray *triStateFields = [[NSMutableArray alloc] init];
    NSMutableArray *citationFields = [[NSMutableArray alloc] init];
    NSMutableArray *personFields = [[NSMutableArray alloc] init];

    NSArray *oldDefaultFields = [sud stringArrayForKey:BDSKDefaultFieldsKey];
    NSArray *oldLocalFileFields = [sud stringArrayForKey:BDSKLocalFileFieldsKey];
    NSArray *oldRemoteURLFields = [sud stringArrayForKey:BDSKRemoteURLFieldsKey];
    NSArray *oldRatingFields = [sud stringArrayForKey:BDSKRatingFieldsKey];
    NSArray *oldBooleanFields = [sud stringArrayForKey:BDSKBooleanFieldsKey];
    NSArray *oldTriStateFields = [sud stringArrayForKey:BDSKTriStateFieldsKey];
    NSArray *oldCitationFields = [sud stringArrayForKey:BDSKCitationFieldsKey];
    NSArray *oldPersonFields = [sud stringArrayForKey:BDSKPersonFieldsKey];
    BDSKFieldTypeMask changedTypes = 0;

	for (NSDictionary *dict in customFieldsArray) {
        NSString *field = [dict objectForKey:FIELD_KEY];
        NSInteger type = [[dict objectForKey:TYPE_KEY] integerValue];
		if([[dict objectForKey:DEFAULT_KEY] boolValue])
			[defaultFields addObject:field];
        switch(type){
            case BDSKStringType:
                break;
            case BDSKLocalFileType:
                [localFileFields addObject:field];
                break;
            case BDSKRemoteURLType:
                [remoteURLFields addObject:field];
                break;
            case BDSKBooleanType:
                [booleanFields addObject:field];
                break;
            case BDSKRatingType:
                [ratingFields addObject:field];
                break;
            case BDSKTriStateType:
                [triStateFields addObject:field];
                break;
            case BDSKCitationType:
                [citationFields addObject:field];
                break;
            case BDSKPersonType:
                [personFields addObject:field];
                break;
            default:
                [NSException raise:NSInvalidArgumentException format:@"Attempt to set unrecognized type"];
        }
	}
    
    if ([defaultFields isEqualToArray:oldDefaultFields] == NO) {
        changedTypes |= BDSKFieldTypeMaskDefault;
        [sud setObject:defaultFields forKey:BDSKDefaultFieldsKey];
    }
    if ([localFileFields isEqualToArray:oldLocalFileFields] == NO) {
        changedTypes |= BDSKFieldTypeMaskURL;
        [sud setObject:localFileFields forKey:BDSKLocalFileFieldsKey];
    }
    if ([remoteURLFields isEqualToArray:oldRemoteURLFields] == NO) {
        changedTypes |= BDSKFieldTypeMaskURL;
        [sud setObject:remoteURLFields forKey:BDSKRemoteURLFieldsKey];
    }
    if ([ratingFields isEqualToArray:oldRatingFields] == NO) {
        changedTypes |= BDSKFieldTypeMaskInteger;
        [sud setObject:ratingFields forKey:BDSKRatingFieldsKey];
    }
    if ([booleanFields isEqualToArray:oldBooleanFields] == NO) {
        changedTypes |= BDSKFieldTypeMaskInteger;
        [sud setObject:booleanFields forKey:BDSKBooleanFieldsKey];
    }
    if ([triStateFields isEqualToArray:oldTriStateFields] == NO) {
        changedTypes |= BDSKFieldTypeMaskInteger;
        [sud setObject:triStateFields forKey:BDSKTriStateFieldsKey];
    }
    if ([citationFields isEqualToArray:oldCitationFields] == NO) {
        changedTypes |= BDSKFieldTypeMaskCitation;
        [sud setObject:citationFields forKey:BDSKCitationFieldsKey];
    }
    if ([personFields isEqualToArray:oldPersonFields] == NO) {
        changedTypes |= BDSKFieldTypeMaskPerson;
        [sud setObject:personFields forKey:BDSKPersonFieldsKey];
    }
    
    [[BDSKTypeManager sharedManager] updateCustomFields:changedTypes];
    // notification of these changes is posted by the type manager; this ensures that the type manager is updated first, so notification observers don't get stale data
    
	[defaultFieldsTableView reloadData];
	[self updateDeleteButton];
}

#pragma mark URL field conversion

- (BOOL)convertURLFields {
    return [sud boolForKey:BDSKUseLocalUrlAndUrlKey] == NO && [sud boolForKey:BDSKAutomaticallyConvertURLFieldsKey];
}

- (void)setConvertURLFields:(BOOL)flag {
    [sud setBool:flag forKey:BDSKAutomaticallyConvertURLFieldsKey];
}

#pragma mark TableView DataSource methods

- (NSInteger)numberOfRowsInTableView:(NSTableView *)tableView{
    if (tableView == defaultFieldsTableView)
        return [customFieldsArray count];
    else if (tableView == globalMacroFilesTableView)
        return [globalMacroFiles count];
    return 0;
}

#pragma mark | TableView Dragging

- (NSDragOperation)tableView:(NSTableView*)tableView validateDrop:(id <NSDraggingInfo>)info proposedRow:(NSInteger)row proposedDropOperation:(NSTableViewDropOperation)op{
    if (tableView != globalMacroFilesTableView) 
        return NSDragOperationNone;
    return NSDragOperationEvery;
}

- (BOOL)tableView:(NSTableView *)tableView acceptDrop:(id <NSDraggingInfo> )info row:(NSInteger)row dropOperation:(NSTableViewDropOperation)op{
    if (tableView != globalMacroFilesTableView) 
        return NO;
    
    NSPasteboard *pboard = [info draggingPasteboard];
    NSArray *fileURLs = [pboard readFileURLsOfTypes:nil];
    
    if ([fileURLs count] > 0) {
        NSFileManager *fm = [NSFileManager defaultManager];
        
        for (NSURL *fileURL in fileURLs) {
            NSString *file = [fileURL path];
            NSString *extension = [file pathExtension];
            if ([fm fileExistsAtPath:[file stringByStandardizingPath]] == NO ||
                ([extension isCaseInsensitiveEqual:@"bib"] == NO && [extension isCaseInsensitiveEqual:@"bst"] == NO))
                continue;
            [globalMacroFiles addObject:file];
        }
        [sud setObject:globalMacroFiles forKey:BDSKGlobalMacroFilesKey];
        
        [globalMacroFilesTableView reloadData];
        
        return YES;
    } else {
        return NO;
    }
}

#pragma mark TableView Delegate methods

- (NSView *)tableView:(NSTableView *)tableView viewForTableColumn:(NSTableColumn *)tableColumn row:(NSInteger)row {
    NSTableCellView *view = [tableView makeViewWithIdentifier:[tableColumn identifier] owner:self];
    if (tableView == defaultFieldsTableView) {
        NSString *identifier = [tableColumn identifier];
        NSDictionary *dict = [customFieldsArray objectAtIndex:row];
        id value = [dict objectForKey:identifier];
        NSString *field = nil;
        NSControl *control = nil;
        if ([identifier isEqualToString:FIELD_KEY]) {
            control = [view textField];
            field = value;
        } else {
            control = [(BDSKControlTableCellView *)view control];
            field = [dict objectForKey:FIELD_KEY];
        }
        [control setObjectValue:value];
        [control setEnabled:NO == [alwaysDisabledFields containsObject:field] || [identifier isEqualToString:DEFAULT_KEY]];
    } else if (tableView == globalMacroFilesTableView) {
        NSString *path = [globalMacroFiles objectAtIndex:row];
        [[view textField] setObjectValue:[path stringByAbbreviatingWithTildeInPath]];
        NSImage *image = nil;
        path = [path stringByStandardizingPath];
        if (path && [[NSFileManager defaultManager] fileExistsAtPath:path])
            image = [[NSWorkspace sharedWorkspace] iconForFile:path];
        [[view imageView] setObjectValue:image];
    }
    return view;
}

- (void)tableViewSelectionDidChange:(NSNotification *)aNotification{
    if ([[aNotification object] isEqual:defaultFieldsTableView]) {
        NSInteger row = [defaultFieldsTableView selectedRow];
        if(row == -1){
            [addRemoveDefaultFieldButton setEnabled:NO forSegment:1];
            return;
        }
        NSString *field = [[customFieldsArray objectAtIndex:row] objectForKey:FIELD_KEY];
        if([alwaysDisabledFields containsObject:field])
            [addRemoveDefaultFieldButton setEnabled:NO forSegment:1];
        else
            [addRemoveDefaultFieldButton setEnabled:YES forSegment:1];
    }
}

- (void)tableViewInsertNewline:(NSTableView *)tv {
    if (tv == globalMacroFilesTableView && [globalMacroFilesTableView numberOfSelectedRows] == 1)
        [globalMacroFilesTableView editColumn:0 row:[globalMacroFilesTableView selectedRow] withEvent:nil select:YES];
    else
        NSBeep();
}

#pragma mark TableView Extended DataSource

- (void)tableView:(NSTableView *)tv deleteRowsWithIndexes:(NSIndexSet *)rowIndexes {
    if (tv == globalMacroFilesTableView) {
        [globalMacroFiles removeObjectsAtIndexes:rowIndexes];
        
        [globalMacroFilesTableView reloadData];
        [sud setObject:globalMacroFiles forKey:BDSKGlobalMacroFilesKey];
    }
}

- (BOOL)tableView:(NSTableView *)tv canDeleteRowsWithIndexes:(NSIndexSet *)rowIndexes {
    return tv == globalMacroFilesTableView;
}

#pragma mark Control Text Editing Delegate

- (BOOL)control:(NSControl *)control isValidObject:(id)object {
    if ([globalMacroFilesTableView rowForView:control] != -1) {
        NSString *pathString = [object stringByStandardizingPath];
        NSString *extension = [object pathExtension];
        BOOL isDir = NO;
        NSString *error = nil;
        
        if([[NSFileManager defaultManager] fileExistsAtPath:pathString isDirectory:&isDir] == NO){
            error = [NSString stringWithFormat:NSLocalizedString(@"The file \"%@\" does not exist.", @"Informative text in alert dialog"), object];
        } else if (isDir) {
            error = [NSString stringWithFormat:NSLocalizedString(@"\"%@\" is not a file.", @"Informative text in alert dialog"), object];
        } else if ([extension isCaseInsensitiveEqual:@"bib"] == NO && [extension isCaseInsensitiveEqual:@"bst"] == NO) {
            error = [NSString stringWithFormat:NSLocalizedString(@"The file \"%@\" is neither a BibTeX bibliography file nor a BibTeX style file.", @"Informative text in alert dialog"), object];
        }
        if (error) {
            NSAlert *alert = [[NSAlert alloc] init];
            [alert setMessageText:NSLocalizedString(@"Invalid Macro File", @"Message in alert dialog when adding an invalid global macros file")];
            [alert setInformativeText:error];
            [alert beginSheetModalForWindow:globalMacroFileSheet completionHandler:NULL];
            return NO;
        }
    } else if ([defaultFieldsTableView rowForView:control] != -1) {
        // don't add duplicate fields
        if ([customFieldsSet containsObject:object])
            return NO;
    }
    return YES;
}

#pragma mark TableView Cell Editing

- (IBAction)changeFieldName:(id)sender {
    NSInteger row = [defaultFieldsTableView rowForView:sender];
    if (row == -1)
        return;
    
    NSString *field = [sender objectValue];
    NSString *oldField = [[customFieldsArray objectAtIndex:row] objectForKey:FIELD_KEY];
    
    if ([field isEqualToString:oldField])
        return;
    
    [customFieldsSet removeObject:oldField];
    if ([field isEqualToString:@""]) {
        [customFieldsArray removeObjectAtIndex:row];
    } else {
        [[customFieldsArray objectAtIndex:row] setObject:field forKey:FIELD_KEY];
        [customFieldsSet addObject:field];
    }
    [self updatePrefs];
}

- (IBAction)changeFieldType:(id)sender {
    NSInteger row = [defaultFieldsTableView rowForView:sender];
    NSNumber *fieldType = [sender objectValue];
    NSNumber *oldFieldType = [[customFieldsArray objectAtIndex:row] objectForKey:TYPE_KEY];
    
    if ([fieldType isEqualToNumber:oldFieldType])
        return;
    
    [[customFieldsArray objectAtIndex:row] setObject:fieldType forKey:TYPE_KEY];
    [self updatePrefs];
}

- (IBAction)changeFieldIsDefault:(id)sender {
    NSInteger row = [defaultFieldsTableView rowForView:sender];
    if (row == -1)
        return;
    
    NSNumber *isDefault = [sender objectValue];
    NSNumber *oldIsDefault = [[customFieldsArray objectAtIndex:row] objectForKey:DEFAULT_KEY];
    
    if ([isDefault isEqualToNumber:oldIsDefault])
        return;
    
    [[customFieldsArray objectAtIndex:row] setObject:isDefault forKey:DEFAULT_KEY];
    [self updatePrefs];
}

- (IBAction)changeGlobalMacroFile:(id)sender {
    NSInteger row = [globalMacroFilesTableView rowForView:sender];
    if (row == -1)
        return;
    
    NSString *path = [sender objectValue];
    NSString *oldPath = [globalMacroFiles objectAtIndex:row];

    if ([oldPath isEqualToString:path])
        return;
    
    if (row != -1 && [NSString isEmptyString:path] == NO) {
        [globalMacroFiles replaceObjectAtIndex:row withObject:path];
        [sud setObject:globalMacroFiles forKey:BDSKGlobalMacroFilesKey];
    }
    [globalMacroFilesTableView reloadData];
}

#pragma mark Add and Del fields buttons

- (IBAction)addRemoveDefaultField:(id)sender {
    if ([sender selectedSegment] == 0) { // add
        
        NSInteger row = [customFieldsArray count];
        NSMutableDictionary *newDict = [NSMutableDictionary dictionaryWithObjectsAndKeys: @"Field", FIELD_KEY, [NSNumber numberWithInteger:BDSKStringType], TYPE_KEY, @NO, DEFAULT_KEY, nil]; // do not localize
        [customFieldsArray addObject:newDict];
        [defaultFieldsTableView reloadData];
        [defaultFieldsTableView selectRowIndexes:[NSIndexSet indexSetWithIndex:row] byExtendingSelection:NO];
        [defaultFieldsTableView editColumn:0 row:row withEvent:nil select:YES];
        // don't update the prefs yet, as the user should first set the field name
        
    } else { // remove
        
        NSInteger row = [defaultFieldsTableView selectedRow];
        if(row != -1){
            if ([defaultFieldsTableView editedTextRow] != -1)
                [[defaultFieldsTableView window] makeFirstResponder:nil];
            [customFieldsSet removeObject:[[customFieldsArray objectAtIndex:row] objectForKey:FIELD_KEY]];
            [customFieldsArray removeObjectAtIndex:row];
            [self updatePrefs];
        }
        
    }
}

- (IBAction)showTypeInfoEditor:(id)sender{
	[[BDSKTypeInfoEditor sharedTypeInfoEditor] beginSheetModalForWindow:[[self view] window] completionHandler:nil];
}

#pragma mark default viewer

- (IBAction)changeDefaultPDFViewer:(id)sender{
    if([sender indexOfSelectedItem] == [sender numberOfItems] - 1){
        NSOpenPanel *openPanel = [NSOpenPanel openPanel];
        [openPanel setCanChooseDirectories:NO];
        [openPanel setAllowsMultipleSelection:NO];
        [openPanel setPrompt:NSLocalizedString(@"Choose Viewer", @"Prompt for Choose panel")];
        [openPanel setDirectoryURL:[[NSFileManager defaultManager] applicationsDirectoryURL]];
        [openPanel setAllowedFileTypes:@[(__bridge NSString *)kUTTypeApplicationBundle]];
        [openPanel beginSheetModalForWindow:[[self view] window] completionHandler:^(NSModalResponse result){
            NSString *bundleID;
            if (result == NSModalResponseOK)
                bundleID = [[NSBundle bundleWithURL:[openPanel URL]] bundleIdentifier];
            else
                bundleID = [[sud dictionaryForKey:BDSKDefaultViewersKey] objectForKey:@"pdf"];
            
            if([bundleID length]){
                NSInteger i, iMax = [pdfViewerPopup numberOfItems] - 2;
                
                for(i = 2; i < iMax; i++){
                    if([[[pdfViewerPopup itemAtIndex:i] representedObject] isEqualToString:bundleID]){
                        [pdfViewerPopup selectItemAtIndex:i];
                        break;
                    }
                }
                if(i == iMax){
                    NSString *appPath = [[NSWorkspace sharedWorkspace] absolutePathForAppBundleWithIdentifier:bundleID];
                    NSString *name = [[appPath lastPathComponent] stringByDeletingPathExtension];
                    [pdfViewerPopup insertItemWithTitle:name atIndex:2];
                    [[pdfViewerPopup itemAtIndex:2] setRepresentedObject:bundleID];
                    [(NSMenuItem *)[pdfViewerPopup itemAtIndex:2] setImageAndSize:[[NSWorkspace sharedWorkspace] iconForFile:appPath]];
                    [pdfViewerPopup selectItemAtIndex:2];
                }
            }else{
                [pdfViewerPopup selectItemAtIndex:0];
            }
            NSMutableDictionary *defaultViewers = [[sud dictionaryForKey:BDSKDefaultViewersKey] mutableCopy];
            if ([bundleID length])
                [defaultViewers setObject:bundleID forKey:@"pdf"];
            else
                [defaultViewers removeObjectForKey:@"pdf"];
            [sud setObject:defaultViewers forKey:BDSKDefaultViewersKey];
        }];
    }else{
        NSString *bundleID = [[sender selectedItem] representedObject];
        NSMutableDictionary *defaultViewers = [[sud dictionaryForKey:BDSKDefaultViewersKey] mutableCopy];
        if ([bundleID length])
            [defaultViewers setObject:bundleID forKey:@"pdf"];
        else
            [defaultViewers removeObjectForKey:@"pdf"];
        [sud setObject:defaultViewers forKey:BDSKDefaultViewersKey];
    }
}

#pragma mark Downloads folder

- (IBAction)chooseDownloadsFolder:(id)sender {
    if ([sender selectedItem] == [sender lastItem]) {
        [sender selectItemAtIndex:0];
        
        NSString *downloadsFolder = [[[NSUserDefaults standardUserDefaults] stringForKey:BDSKDownloadsDirectoryKey] stringByExpandingTildeInPath];
        NSString *defaultDownloadsFolder = [[[NSFileManager defaultManager] downloadFolderURL] path];
        if (downloadsFolder == nil)
            downloadsFolder = defaultDownloadsFolder;
        
        NSOpenPanel *openPanel = [NSOpenPanel openPanel];
        [openPanel setCanChooseDirectories:YES];
        [openPanel setCanChooseFiles:NO];
        [openPanel setPrompt:NSLocalizedString(@"Select", @"Button title")];
        [openPanel setDirectoryURL:[NSURL fileURLWithPath:downloadsFolder isDirectory:YES]];
        [openPanel beginSheetModalForWindow:[[self view] window] completionHandler:^(NSModalResponse result){
                if (result == NSModalResponseOK) {
                    if([[[openPanel URL] path] isEqualToString:defaultDownloadsFolder])
                        [[NSUserDefaults standardUserDefaults] removeObjectForKey:BDSKDownloadsDirectoryKey];
                    else
                        [[NSUserDefaults standardUserDefaults] setObject:[[[openPanel URL] path] stringByAbbreviatingWithTildeInPath] forKey:BDSKDownloadsDirectoryKey];
                    [self updateDownloadsFolderPopUp];
                }
            }];
    }
}

#pragma mark BST macro methods

- (IBAction)showMacrosWindow:(id)sender{
	if (!macroWC){
		macroWC = [[BDSKMacroWindowController alloc] init];
	}
	[macroWC beginSheetModalForWindow:[[self view] window] completionHandler:nil];
}

- (IBAction)showMacroFileWindow:(id)sender{
    [[[self view] window] beginSheet:globalMacroFileSheet completionHandler:nil];
}

- (IBAction)closeMacroFileWindow:(id)sender{
    [globalMacroFileSheet orderOut:sender];
    [NSApp endSheet:globalMacroFileSheet];
}

- (IBAction)addRemoveGlobalMacroFile:(id)sender{
    if ([sender selectedSegment] == 0) { // add
        
        NSOpenPanel *openPanel = [NSOpenPanel openPanel];
        [openPanel setAllowsMultipleSelection:YES];
        [openPanel setResolvesAliases:NO];
        [openPanel setCanChooseDirectories:NO];
        [openPanel setPrompt:NSLocalizedString(@"Choose", @"Prompt for Choose panel")];
        [openPanel setDirectoryURL:[NSURL fileURLWithPath:@"/usr" isDirectory:YES]];
        [openPanel setAllowedFileTypes:@[@"bib", @"bst"]];
        
        [openPanel beginSheetModalForWindow:globalMacroFileSheet completionHandler:^(NSModalResponse result){
            if(result == NSModalResponseCancel)
                return;
            
            [globalMacroFiles addNonDuplicateObjectsFromArray:[[openPanel URLs] valueForKey:@"path"]];
            [globalMacroFilesTableView reloadData];
            [sud setObject:globalMacroFiles forKey:BDSKGlobalMacroFilesKey];
        }];
        
    } else { // remove
        
        if ([globalMacroFilesTableView canDelete])
            [globalMacroFilesTableView delete:sender];
        
    }
}

#pragma mark KVO

- (void)observeValueForUserDefaultsKey:(NSString *)key {
    // make sure Local-Url and Url are defined as Local File and remote URL fields
    if ([sud boolForKey:BDSKUseLocalUrlAndUrlKey]) {
        BOOL needsUpdate = NO;
        if ([customFieldsSet containsObject:BDSKLocalUrlString] == NO) {
            NSMutableDictionary *dict = [NSMutableDictionary dictionaryWithObjectsAndKeys: BDSKLocalUrlString, FIELD_KEY, [NSNumber numberWithInteger:BDSKLocalFileType], TYPE_KEY, @NO, DEFAULT_KEY, nil];
            [customFieldsArray addObject:dict];
            [customFieldsSet addObject:BDSKLocalUrlString];
            needsUpdate = YES;
        }
        if ([customFieldsSet containsObject:BDSKUrlString] == NO) {
            NSMutableDictionary *dict = [NSMutableDictionary dictionaryWithObjectsAndKeys: BDSKUrlString, FIELD_KEY, [NSNumber numberWithInteger:BDSKRemoteURLType], TYPE_KEY, @NO, DEFAULT_KEY, nil];
            [customFieldsArray addObject:dict];
            [customFieldsSet addObject:BDSKUrlString];
            needsUpdate = YES;
        }
        if (needsUpdate)
            [self updatePrefs];
    }
}

@end
