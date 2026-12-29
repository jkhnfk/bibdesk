//  BDSKCharacterConversion.m
//  BibDesk
//
//  Created by Christiaan Hofman on 5/4/05.
/*
 This software is Copyright (c) 2005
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

#import "BDSKCharacterConversion.h"
#import "BDSKAppController.h"
#import "BDSKConverter.h"
#import "NSFileManager_BDSKExtensions.h"
#import "NSWindowController_BDSKExtensions.h"
#import "BDSKTouchBarButtonGroup.h"

#define BDSKCharacterConversionFrameAutosaveName @"BDSKCharacterConversion"

#define BDSKTouchBarItemIdentifierButtons @"edu.ucsd.mmccrack.bibdesk.touchbar-item.buttons"

@implementation BDSKCharacterConversion

@synthesize listButton, tableView, addRemoveButton, okButton, cancelButton;
@dynamic listType, oneWayDict, twoWayDict;

static BDSKCharacterConversion *sharedConversionEditor;

+ (BDSKCharacterConversion *)sharedConversionEditor{
    if (sharedConversionEditor == nil)
        sharedConversionEditor = [[BDSKCharacterConversion alloc] init];
    return sharedConversionEditor;
}

- (instancetype)initWithWindow:(NSWindow *)window
{
    BDSKPRECONDITION(sharedConversionEditor == nil);
    self = [super initWithWindow:nil];
    if (self) {  
		
        NSDictionary *tmpDict = [NSDictionary dictionaryWithContentsOfURL:[[NSBundle mainBundle] URLForResource:CHARACTER_CONVERSION_FILENAME withExtension:nil] error:NULL];
        
        defaultRomanSet = [[NSSet alloc] initWithArray:[[tmpDict objectForKey:ROMAN_TO_TEX_KEY] allKeys]];
        defaultTexSet = [[NSSet alloc] initWithArray:[[tmpDict objectForKey:TEX_TO_ROMAN_KEY] allKeys]];
        defaultOneWayRomanSet = [[NSSet alloc] initWithArray:[[tmpDict objectForKey:ONE_WAY_CONVERSION_KEY] allKeys]];
		oneWayDict = [[NSMutableDictionary alloc] initWithCapacity:1];
		twoWayDict = [[NSMutableDictionary alloc] initWithCapacity:1];
		romanSet = [[NSMutableSet alloc] initWithCapacity:1];
		texSet = [[NSMutableSet alloc] initWithCapacity:1];
		currentDict = twoWayDict;
        texFormatter = [[BDSKTeXFormatter alloc] init];
        romanFormatter = [[BDSKRomanCharacterFormatter alloc] init];
        
		[self updateDicts];
		
	}
    return self;
}

- (NSString *)windowNibName {
    return BDSKCharacterConversionFrameAutosaveName;
}

- (void)windowDidLoad {
	[self updateButtons];
}

- (void)updateDicts {
	// try to read the user file in the Application Support directory
	NSFileManager *fm = [NSFileManager defaultManager];
	NSURL *charConvURL = [[fm applicationSupportDirectoryURL] URLByAppendingPathComponent:CHARACTER_CONVERSION_FILENAME isDirectory:NO];
    
	[oneWayDict removeAllObjects];
	[twoWayDict removeAllObjects];
	[romanSet removeAllObjects];
	[texSet removeAllObjects];
	
	if ([charConvURL checkResourceIsReachableAndReturnError:NULL]) {
		NSDictionary *tmpDict = [NSDictionary dictionaryWithContentsOfURL:charConvURL error:NULL];
		
		[oneWayDict addEntriesFromDictionary:[tmpDict objectForKey:ONE_WAY_CONVERSION_KEY]];
		[twoWayDict addEntriesFromDictionary:[tmpDict objectForKey:ROMAN_TO_TEX_KEY]];
		
		[romanSet addObjectsFromArray:[oneWayDict allKeys]];
		[romanSet addObjectsFromArray:[twoWayDict allKeys]];
		[texSet addObjectsFromArray:[twoWayDict allValues]];
	}
	
	currentArray = [[currentDict allKeys] mutableCopy];
	
	validRoman = YES;
	validTex = YES;
	
	[self setDocumentEdited:NO];
}

#pragma mark Acessors

- (BDSKListType)listType {
    return (currentDict == oneWayDict)? BDSKListTypeOneWay : BDSKListTypeTwoWay;
}

- (void)setListType:(BDSKListType)listType {
	if ([self listType] == listType)
		return;
	if (!validRoman || !validTex) {
        // NSAlert does not work here for some reason
        NSAlert *alert = [[NSAlert alloc] init];
        [alert setMessageText:NSLocalizedString(@"Invalid Conversion", @"Message in alert dialog when entering invalid TeX conversion")];
        [alert setInformativeText:NSLocalizedString(@"The last item you entered is invalid or a duplicate. Please first edit it.", @"Informative text in alert dialog")];
        [alert beginSheetModalForWindow:[self window] completionHandler:NULL];
		[listButton selectItemAtIndex:[listButton indexOfItemWithTag:[self listType]]];
		return;
	}
	
	currentDict = (listType == BDSKListTypeOneWay)? oneWayDict : twoWayDict;
	currentArray = [[currentDict allKeys] mutableCopy];
	
	validRoman = YES;
	validTex = YES;
	
	[tableView reloadData];
}

- (NSDictionary *)oneWayDict {
    return [oneWayDict copy];
}

- (void)setOneWayDict:(NSDictionary *)newOneWayDict {
    if (oneWayDict != newOneWayDict) {
        oneWayDict = [newOneWayDict mutableCopy];
    }
}

- (NSDictionary *)twoWayDict {
    return [twoWayDict copy];
}

- (void)setTwoWayDict:(NSDictionary *)newTwoWayDict {
    if (twoWayDict != newTwoWayDict) {
        twoWayDict = [newTwoWayDict mutableCopy];
    }
}

#pragma mark Actions

- (BOOL)shouldDismissSheetWithReturnCode:(NSModalResponse)returnCode {
    // commit edit before saving
    if ([super shouldDismissSheetWithReturnCode:returnCode] == NO)
        return NO;
    
    if (returnCode == NSModalResponseOK) {
        if (!validRoman || !validTex) {
            NSAlert *alert = [[NSAlert alloc] init];
            [alert setMessageText:NSLocalizedString(@"Invalid Conversion", @"Message in alert dialog when entering invalid TeX conversion")];
            [alert setInformativeText:NSLocalizedString(@"The last item you entered is invalid or a duplicate. Please first edit it.", @"Informative text in alert dialog")];
            [alert beginSheetModalForWindow:[self window] completionHandler:NULL];
            return NO;
        }
        
        NSError *error = nil;
        NSPropertyListFormat format = NSPropertyListXMLFormat_v1_0;
        
        NSMutableDictionary *reverseDict = [NSMutableDictionary dictionaryWithCapacity:[twoWayDict count]];
        for (NSString *roman in twoWayDict)
            [reverseDict setObject:roman forKey:[twoWayDict objectForKey:roman]];
        NSDictionary *dict = @{ONE_WAY_CONVERSION_KEY:oneWayDict, ROMAN_TO_TEX_KEY:twoWayDict, TEX_TO_ROMAN_KEY:reverseDict};
        
        NSData *data = [NSPropertyListSerialization dataWithPropertyList:dict
                                                                  format:format 
                                                                 options:0 
                                                                   error:&error];
        if (error) {
            NSLog(@"Error writing: %@", error);
        } else {
            NSURL *applicationSupportURL = [[NSFileManager defaultManager] applicationSupportDirectoryURL];
            NSURL *charConvURL = [applicationSupportURL URLByAppendingPathComponent:CHARACTER_CONVERSION_FILENAME isDirectory:NO];
            [data writeToURL:charConvURL atomically:YES];
        }
        
        // tell the converter to reload its dictionaries
        [[BDSKConverter sharedConverter] loadDict];
        
        [self setDocumentEdited:NO];
	} else {
        [self updateDicts];
        [tableView reloadData];
    }
    
    return YES;
}

- (IBAction)changeList:(id)sender {
    // commit edit before switching
    if ([self commitEditing])
        [self setListType:[[sender selectedItem] tag]];
    else
        NSBeep();
}

- (IBAction)addRemove:(id)sender {
    if ([sender selectedSegment] == 0) { // add
        
        // make sure we are not editing
        if (NO == [self commitEditing])
            return;
        
        unichar ch = (unichar)0x00E4;
        NSString *newRoman = [NSString stringWithCharacters:&ch length:1];
        NSString *newTex = @"{\\\"a}";
        
        [currentArray addObject:newRoman];
        [currentDict setObject:newTex forKey:newRoman];
        
        validRoman = NO;
        validTex = ([self listType] == BDSKListTypeOneWay);
        
        [tableView reloadData];
        
        NSInteger row = [currentArray indexOfObject:newRoman];
        [tableView selectRowIndexes:[NSIndexSet indexSetWithIndex:row] byExtendingSelection:NO];
        [tableView editColumn:0 row:row withEvent:nil select:YES];
        
        [self setDocumentEdited:YES];
        
        [self updateButtons];
        
    } else { // remove
        
        // make sure we are not editing
        [self discardEditing];
        
        NSInteger row = [tableView selectedRow];
        if (row == -1) return;
        NSString *oldRoman = [currentArray objectAtIndex:row];
        NSString *oldTex = [currentDict objectForKey:oldRoman];
        [currentArray removeObject:oldRoman];
        [currentDict removeObjectForKey:oldRoman];
        if (validRoman)
            [romanSet removeObject:oldRoman];
        if ([self listType] == BDSKListTypeTwoWay && validTex)
            [texSet removeObject:oldTex];
        
        validRoman = YES;
        validTex = YES;
        
        [tableView reloadData];
        
        [tableView deselectAll:nil];
        
        [self setDocumentEdited:YES];
        
        [self updateButtons];
    }
}

- (IBAction)changeRoman:(id)sender {
    NSInteger row = [tableView rowForView:sender];
    if (row == -1) {
        NSBeep();
        return;
    }
    
    NSString *roman = [currentArray objectAtIndex:row];
    NSString *tex = [currentDict objectForKey:roman];
    NSString *newRoman = [sender stringValue];
    BOOL shouldCommit = NO == [newRoman isEqualToString:roman];
    
    if (shouldCommit == NO && validRoman == NO)
        // when the initial value is not edited, the control does not validate
        shouldCommit = [self control:sender isValidObject:newRoman];
    
    if (shouldCommit) {
        [currentArray replaceObjectAtIndex:row withObject:newRoman];
        [currentDict setObject:tex forKey:newRoman];
        [currentDict removeObjectForKey:roman];
        if (validRoman)
            [romanSet removeObject:roman];
        [romanSet addObject:newRoman];
        
        validRoman = YES;
        
        [self setDocumentEdited:YES];
        [self updateButtons];
    }
}

- (IBAction)changeTex:(id)sender {
    NSInteger row = [tableView rowForView:sender];
    if (row == -1) {
        NSBeep();
        return;
    }
    
    NSString *roman = [currentArray objectAtIndex:row];
    NSString *tex = [currentDict objectForKey:roman];
    NSString *newTex = [sender stringValue];
    BOOL shouldCommit = NO == [newTex isEqualToString:tex];
    
    if (shouldCommit == NO && validRoman == NO)
        // when the initial value is not edited, the control does not validate
        shouldCommit = [self control:sender isValidObject:newTex];

    if (shouldCommit) {
        [currentDict setObject:newTex forKey:roman];
        if ([self listType] == BDSKListTypeTwoWay) {
            if (validTex)
                [texSet removeObject:tex];
            [texSet addObject:newTex];
        }
        
        validTex = YES;
        
        [self setDocumentEdited:YES];
        [self updateButtons];
    }
}

#pragma mark UI methods

- (void)updateButtons {
	[addRemoveButton setEnabled:(validRoman && validTex) forSegment:0];
	[addRemoveButton setEnabled:[tableView selectedRow] != -1 forSegment:1];
}

- (BOOL)commitEditing {
    id firstResponder = [[self window] firstResponder];
    if ([firstResponder isKindOfClass:[NSText class]])
        return [[self window] makeFirstResponder:[self window]];
    else
        return YES;
}

- (void)discardEditing {
    id firstResponder = [[self window] firstResponder];
    if ([firstResponder isKindOfClass:[NSText class]]) {
        if ([[firstResponder delegate] respondsToSelector:@selector(abortEditing)])
            [[firstResponder delegate] abortEditing];
        else
            [[self window] endEditingFor:nil];
    }
}

#pragma mark NSTableview Datasource

- (NSInteger)numberOfRowsInTableView:(NSTableView *)tv {
	return [currentArray count];
}

#pragma mark NSTableView delegate methods

- (NSView *)tableView:(NSTableView *)tv viewForTableColumn:(NSTableColumn *)tableColumn row:(NSInteger)row{
    NSTableCellView *view = [tv makeViewWithIdentifier:[tableColumn identifier] owner:self];
    NSString *value = [currentArray objectAtIndex:row];
    NSFormatter *formatter = nil;
    if ([[tableColumn identifier] isEqualToString:@"tex"]) {
        value = [currentDict objectForKey:value];
        if ([self listType] == BDSKListTypeTwoWay)
            formatter = texFormatter;
    } else {
        formatter = romanFormatter;
    }
    [[view textField] setFormatter:formatter];
    [[view textField] setObjectValue:value];
    return view;
}

- (BOOL)selectionShouldChangeInTableView:(NSTableView *)tv {
    // we force selection of an invalid row
	return (validRoman  && validTex);
}

- (void)tableViewSelectionDidChange:(NSNotification *)aNotification {
	[self updateButtons];
}

- (void)control:(NSControl *)control didFailToValidatePartialString:(NSString *)string errorDescription:(NSString *)error{
    if(error != nil){
        NSAlert *alert = [[NSAlert alloc] init];
        [alert setMessageText:NSLocalizedString(@"Invalid Entry", @"Message in alert dialog when entering invalid entry")];
        [alert setInformativeText:error];
        [alert beginSheetModalForWindow:[self window] completionHandler:NULL];
    }
}

- (BOOL)control:(NSControl *)control isValidObject:(id)object {
    NSInteger row = [tableView rowForView:control];
    NSInteger column = [tableView columnForView:control];
    
    if (row == -1 || column == -1) {
        return YES;
    }
    
    NSString *roman = [currentArray objectAtIndex:row];
    NSString *tex = [currentDict objectForKey:roman];
    
    if (column == 0) {
        if (NO == validRoman || NO == [object isEqualToString:roman]) {
            if ([romanSet containsObject:object]) {
                NSAlert *alert = [[NSAlert alloc] init];
                [alert setMessageText:NSLocalizedString(@"Duplicate Unicode Character", @"Message in alert dialog when trying to add duplicate character for TeX conversion")];
                [alert setInformativeText:[NSString stringWithFormat:NSLocalizedString(@"The character %@ you entered already has a TeX equivalent.", @"Informative text in alert dialog"), object]];
                [alert beginSheetModalForWindow:[self window] completionHandler:NULL];
                
                return NO;
            } else {
                NSInteger rv = NSAlertFirstButtonReturn;
                if ([defaultOneWayRomanSet containsObject:object]) {
                    NSAlert *alert = [[NSAlert alloc] init];
                    [alert setMessageText:NSLocalizedString(@"Duplicate Unicode Character", @"Message in alert dialog when trying to add duplicate character for TeX conversion")];
                    [alert setInformativeText:[NSString stringWithFormat:NSLocalizedString(@"The character %@ you entered already has a one-way TeX equivalent defined internally by BibDesk. Do you want to overwrite this?", @"Informative text in alert dialog"), object]];
                    [alert addButtonWithTitle:NSLocalizedString(@"OK", @"Button title")];
                    [alert addButtonWithTitle:NSLocalizedString(@"Cancel", @"Button title")];
                    rv = [alert runModal];
                } else if ([defaultRomanSet containsObject:object]) {
                    NSAlert *alert = [[NSAlert alloc] init];
                    [alert setMessageText:NSLocalizedString(@"Duplicate Unicode Character", @"Message in alert dialog when trying to add duplicate character for TeX conversion")];
                    [alert setInformativeText:[NSString stringWithFormat:NSLocalizedString(@"The character %@ you entered already has a two-way TeX equivalent defined internally by BibDesk. Do you want to overwrite this?", @"Informative text in alert dialog"), object]];
                    [alert addButtonWithTitle:NSLocalizedString(@"OK", @"Button title")];
                    [alert addButtonWithTitle:NSLocalizedString(@"Cancel", @"Button title")];
                    rv = [alert runModal];
                }
                return (rv == NSAlertFirstButtonReturn);
            }
        }
    }
    else {
        if (NO == validTex || NO == [object isEqualToString:tex]) {
            if ([self listType] == BDSKListTypeTwoWay && [texSet containsObject:object]) {
                NSAlert *alert = [[NSAlert alloc] init];
                [alert setMessageText:NSLocalizedString(@"Duplicate TeX Conversion", @"Message in alert dialog when entering duplicate TeX conversion")];
                [alert setInformativeText:[NSString stringWithFormat:NSLocalizedString(@"The TeX conversion %@ you entered already has a Unicode character.", @"Informative text in alert dialog"), object]];
                [alert beginSheetModalForWindow:[self window] completionHandler:NULL];
                
                return NO;
            } else {
                NSInteger rv = NSAlertFirstButtonReturn;
                if ([defaultTexSet containsObject:object]) {
                    NSAlert *alert = [[NSAlert alloc] init];
                    [alert setMessageText:NSLocalizedString(@"Duplicate TeX Conversion", @"Message in alert dialog when trying to add duplicate TeX conversion")];
                    [alert setInformativeText:[NSString stringWithFormat:NSLocalizedString(@"The TeX equivalent %@ you entered already is a two-way TeX conversion defined internally by BibDesk. Do you want to overwrite this?", @"Informative text in alert dialog"), object]];
                    [alert addButtonWithTitle:NSLocalizedString(@"OK", @"Button title")];
                    [alert addButtonWithTitle:NSLocalizedString(@"Cancel", @"Button title")];
                    rv = [alert runModal];
                }
                return (rv == NSAlertFirstButtonReturn);
            }
        }
    }
    return YES;
}

#pragma mark Touch Bar

- (NSTouchBar *)makeTouchBar {
    NSTouchBar *touchBar = [[NSTouchBar alloc] init];
    [touchBar setDelegate:self];
    [touchBar setDefaultItemIdentifiers:@[NSTouchBarItemIdentifierFlexibleSpace, BDSKTouchBarItemIdentifierButtons, NSTouchBarItemIdentifierFixedSpaceLarge]];
    return touchBar;
}

- (NSTouchBarItem *)touchBar:(NSTouchBar *)aTouchBar makeItemForIdentifier:(NSString *)identifier {
    NSCustomTouchBarItem *item = nil;
    if ([identifier isEqualToString:BDSKTouchBarItemIdentifierButtons]) {
        item = [[NSCustomTouchBarItem alloc] initWithIdentifier:identifier];
        [(NSCustomTouchBarItem *)item setViewController:[[BDSKTouchBarButtonGroup alloc] initByReferencingButtons:@[okButton, cancelButton]]];
    }
    return item;
}


@end


@implementation BDSKRomanCharacterFormatter

- (NSString *)stringForObjectValue:(id)obj{
    return obj;
}

- (BOOL)getObjectValue:(id *)obj forString:(NSString *)string errorDescription:(NSString **)error{
    *obj = string;
    return YES;
}

- (BOOL)isPartialStringValid:(NSString **)partialStringPtr proposedSelectedRange:(NSRangePointer)proposedSelRangePtr originalString:(NSString *)origString originalSelectedRange:(NSRange)origSelRange errorDescription:(NSString **)error{
	NSString *partialString = *partialStringPtr;
	
    partialString = [partialString precomposedStringWithCanonicalMapping];
    if([partialString length] > 1){
        if([partialString length] > 1)
            if(error) *error = NSLocalizedString(@"Only single characters are allowed", @"Error description");
        else
            *partialStringPtr = partialString;
        return NO;
    }
    return YES;
}

@end


@implementation BDSKTeXFormatter

- (NSString *)stringForObjectValue:(id)obj{
    return obj;
}

- (BOOL)getObjectValue:(id *)obj forString:(NSString *)string errorDescription:(NSString **)error{
    *obj = string;
    return YES;
}

- (BOOL)isPartialStringValid:(NSString **)partialStringPtr proposedSelectedRange:(NSRangePointer)proposedSelRangePtr originalString:(NSString *)origString originalSelectedRange:(NSRange)origSelRange errorDescription:(NSString **)error{
	NSString *partialString = *partialStringPtr;
	
	if ([partialString length] >= 3 &&
		[[partialString substringToIndex:2] isEqualToString:@"{\\"] &&
		[partialString characterAtIndex:[partialString length] - 1] == '}') {
		
		return YES;
	}
	
	if ([origString length] >= 3 &&
		[[origString substringToIndex:2] isEqualToString:@"{\\"] &&
		[origString characterAtIndex:[origString length] - 1] == '}') {
		
		*partialStringPtr = [origString copy]; // don't know why I need to do this, seems a bug
	} else {
		*partialStringPtr = @"{\\}";
	}
	
	*proposedSelRangePtr = NSMakeRange(2, [*partialStringPtr length] - 3);
	return NO;
}

@end
