//
//  BDSKFilerErrorController.m
//  Bibdesk
//
//  Created by Christiaan Hofman on 1/23/10.
/*
 This software is Copyright (c) 2010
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
 
 - Neither the name of Michael McCracken nor the names of any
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

#import "BDSKFilerErrorController.h"
#import "BDSKFiler.h"
#import "NSString_BDSKExtensions.h"
#import "NSFileManager_BDSKExtensions.h"
#import "BibItem.h"
#import "BibDocument.h"
#import "BibDocument_Actions.h"
#import "NSWindowController_BDSKExtensions.h"
#import "BDSKPathColorTransformer.h"
#import "BDSKFileImageTransformer.h"
#import "BDSKFilePathTransformer.h"
#import "BDSKTouchBarButtonGroup.h"

#define BDSKOldPathColorTransformerName @"BDSKOldPathColor"
#define BDSKNewPathColorTransformerName @"BDSKNewPathColor"

#define BDSKFilerSelectKey @"select"

#define BDSKTouchBarItemIdentifierButtons @"edu.ucsd.mmccrack.bibdesk.touchbar-item.buttons"

@implementation BDSKFilerErrorController

@synthesize tv, infoTextField, iconView, forceCheckButton, contextMenu, doneButton, tryAgainButton, dumpButton;

+ (void)initialize {
    BDSKINITIALIZE;
	// register transformer class
	[NSValueTransformer setValueTransformer:[[BDSKOldPathColorTransformer alloc] init]
									forName:BDSKOldPathColorTransformerName];
	[NSValueTransformer setValueTransformer:[[BDSKNewPathColorTransformer alloc] init]
									forName:BDSKNewPathColorTransformerName];
    [BDSKFileImageTransformer class];
    [BDSKFilePathTransformer class];
}

- (instancetype)initWithErrors:(NSArray *)infoDicts forField:(NSString *)field options:(NSInteger)mask actionName:(NSString *)action {
    self = [super initWithWindow:nil];
    if (self) {
        fieldName = field;
        options = mask;
        actionName = action;
        
        NSMutableArray *tmpArray = [[NSMutableArray alloc] initWithCapacity:[infoDicts count]];
        for (NSDictionary *infoDict in infoDicts)
            [tmpArray addObject:[infoDict mutableCopy]];
        errorInfoDicts = [tmpArray copy];
    }
    return self;
}

- (void)dealloc {
    [tv setDelegate:nil];
    [tv setDataSource:nil];
}

- (NSString *)windowNibName {
    return @"AutoFile";
}

- (void)windowDidLoad {
    [self setWindowFrameAutosaveNameOrCascade:@"AutoFileWindow"];
    
    if (options & BDSKAutoFileOptionGenerate)
        [infoTextField setStringValue:NSLocalizedString(@"There were problems moving the following files to the location generated using the format string. You can retry to move items selected in the first column.",@"description string")];
    else
        [infoTextField setStringValue:NSLocalizedString(@"There were problems moving the following files to the target location. You can retry to move items selected in the first column.",@"description string")];
	
    [tv setDoubleAction:@selector(showFile:)];
	[tv setTarget:self];
}

#pragma mark Actions

- (IBAction)done:(id)sender{
    [self close];
}

- (IBAction)tryAgain:(id)sender{
    NSArray *fileInfoDicts = [[self errorInfoDicts] filteredArrayUsingPredicate:[NSPredicate predicateWithFormat:@"select == YES"]];
    
    if ([fileInfoDicts count] == 0) {
        NSAlert *alert = [[NSAlert alloc] init];
        [alert setMessageText:NSLocalizedString(@"Nothing Selected", @"Message in alert dialog when retrying to autofile without selection")];
        [alert setInformativeText:NSLocalizedString(@"Please select the items you want to auto file again or press Done.", @"Informative text in alert dialog")];
        [alert beginSheetModalForWindow:[self window] completionHandler:NULL];
        return;
    }
    
    NSString *field = fieldName;
    BDSKFilerOptions mask = [forceCheckButton state] ? options | BDSKAutoFileOptionForce : options & ~BDSKAutoFileOptionForce;
    
    [self close];
    
    [[BDSKFiler sharedFiler] movePapers:fileInfoDicts forField:field fromDocument:[self document] options:mask actionName:actionName];
}

- (IBAction)dump:(id)sender{
    NSMutableString *string = [NSMutableString string];
    
    for (NSDictionary *info in errorInfoDicts) {
        [string appendStrings:NSLocalizedString(@"Publication key: ", @"Label for autofile dump"),
                              [[info objectForKey:BDSKFilerPublicationKey] citeKey], @"\n", 
                              NSLocalizedString(@"Original path: ", @"Label for autofile dump"),
                              [info objectForKey:BDSKFilerOldPathKey], @"\n",
                              NSLocalizedString(@"New path: ", @"Label for autofile dump"),
                              [info objectForKey:BDSKFilerNewPathKey], @"\n", 
                              NSLocalizedString(@"Status: ",@"Label for autofile dump"),
                              [info objectForKey:BDSKFilerStatusKey], @"\n", 
                              NSLocalizedString(@"Fix: ", @"Label for autofile dump"),
                              [info objectForKey:BDSKFilerFixKey] ?: NSLocalizedString(@"Cannot fix.", @"Cannot fix AutoFile error"),
                              @"\n\n", nil];
    }
    
    NSString *fileName = NSLocalizedString(@"BibDesk AutoFile Errors", @"Filename for dumped autofile errors.");
    NSURL *fileURL = [[NSFileManager defaultManager] desktopFileURLWithBasename:[fileName stringByAppendingPathExtension:@"txt"]];
    
    [string writeToURL:fileURL atomically:YES encoding:NSUTF8StringEncoding error:NULL];
}

- (IBAction)selectAll:(id)sender{
    [errorInfoDicts setValue:[NSNumber numberWithBool:(BOOL)[sender tag]] forKey:BDSKFilerSelectKey];
}

- (IBAction)showFile:(id)sender{
    NSInteger row = [tv clickedRow];
    if (row == -1)
        return;
    NSDictionary *dict = [self objectInErrorInfoDictsAtIndex:row];
    NSInteger statusFlag = [[dict objectForKey:BDSKFilerFlagKey] integerValue];
    NSString *tcid = nil;
    NSString *path = nil;
    BibItem *pub = nil;
    NSInteger type = -1;

    if(sender == tv){
        NSInteger column = [tv clickedColumn];
        if(column == -1)
            return;
        tcid = [[[tv tableColumns] objectAtIndex:column] identifier];
        if([tcid isEqualToString:BDSKFilerOldPathKey])
            type = 0;
        else if([tcid isEqualToString:BDSKFilerNewPathKey])
            type = 1;
        else if([tcid isEqualToString:BDSKFilerStatusKey] || [tcid isEqualToString:BDSKFilerFixKey])
            type = 2;
    }else if([sender isKindOfClass:[NSMenuItem class]]){
        type = [sender tag];
    }
    
    switch(type){
        case 0:
            if(statusFlag & BDSKFilerErrorSourceFileDoesNotExist)
                return;
            path = [dict objectForKey:BDSKFilerOldPathKey];
            [[NSWorkspace sharedWorkspace]  selectFile:path inFileViewerRootedAtPath:@""];
            break;
        case 1:
            if(!(statusFlag & BDSKFilerErrorTargetFileExists))
                return;
            path = [dict objectForKey:BDSKFilerNewPathKey];
            [[NSWorkspace sharedWorkspace]  selectFile:path inFileViewerRootedAtPath:@""];
            break;
        case 2:
            pub = [dict objectForKey:BDSKFilerPublicationKey];
            // at this moment we have the document set
            [[self document] editPub:pub];
            break;
	}
}

#pragma mark Accessors

- (NSArray *)errorInfoDicts {
    return errorInfoDicts;
}

- (NSUInteger)countOfErrorInfoDicts {
    return [errorInfoDicts count];
}

- (NSDictionary *)objectInErrorInfoDictsAtIndex:(NSUInteger)idx {
    return [errorInfoDicts objectAtIndex:idx];
}

#pragma mark table view stuff

// dummy dataSource implementation
- (NSInteger)numberOfRowsInTableView:(NSTableView *)tableView { return 0; }

- (id)tableView:(NSTableView *)tableView objectValueForTableColumn:(NSTableColumn *)tableColumn row:(NSInteger)row { return nil; }

- (NSView *)tableView:(NSTableView *)tableView viewForTableColumn:(NSTableColumn *)tableColumn row:(NSInteger)row {
    return [tableView makeViewWithIdentifier:[tableColumn identifier] owner:self];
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
        [(NSCustomTouchBarItem *)item setViewController:[[BDSKTouchBarButtonGroup alloc] initByReferencingButtons:@[doneButton, tryAgainButton, dumpButton]]];
    }
    return item;
}


@end
