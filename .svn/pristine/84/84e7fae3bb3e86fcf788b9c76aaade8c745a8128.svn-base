//
//  BDSKFieldSheetController.m
//  BibDesk
//
//  Created by Christiaan Hofman on 3/18/06.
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

#import "BDSKFieldSheetController.h"
#import "NSWindowController_BDSKExtensions.h"
#import "BDSKFieldNameFormatter.h"
#import "BDSKTouchBarButtonGroup.h"
#import "NSString_BDSKExtensions.h"

#define BDSKTouchBarItemIdentifierButtons @"edu.ucsd.mmccrack.bibdesk.touchbar-item.buttons"

@implementation BDSKFieldSheetController

@synthesize objectController, selectedFieldPopUpButton, chosenFieldComboBox, selectedFieldLabelField, chosenFieldLabelField, defaultButton, cancelButton, selectedField, selectedFieldLabel, selectableFields, chosenField, chosenFieldLabel, choosableFields, defaultButtonTitle, cancelButtonTitle;

+ (instancetype)fieldSheetControllerWithSelectableFields:(NSArray *)selectableFields label:(NSString *)selectedFieldLabel choosableFields:(NSArray *)choosableFields label:(NSString *)chosenFieldLabel {
    BDSKFieldSheetController *controller = [[self alloc] init];
    [controller setSelectableFields:selectableFields];
    [controller setSelectedFieldLabel:selectedFieldLabel];
    [controller setChoosableFields:choosableFields];
    [controller setChosenFieldLabel:chosenFieldLabel];
    if (selectableFields == nil)
        [controller setDefaultButtonTitle:NSLocalizedString(@"Add", @"Button title")];
    else if (choosableFields == nil)
        [controller setDefaultButtonTitle:NSLocalizedString(@"Remove", @"Button title")];
    else
        [controller setDefaultButtonTitle:NSLocalizedString(@"Change", @"Button title")];
    return controller;
}

+ (instancetype)fieldSheetControllerWithSelectableFields:(NSArray *)selectableFields label:(NSString *)selectedFieldLabel {
    return [self fieldSheetControllerWithSelectableFields:selectableFields label:selectedFieldLabel choosableFields:nil label:nil];
}

+ (instancetype)fieldSheetControllerWithChoosableFields:(NSArray *)choosableFields label:(NSString *)chosenFieldLabel {
    return [self fieldSheetControllerWithSelectableFields:nil label:nil choosableFields:choosableFields label:chosenFieldLabel];
}

- (instancetype)initWithWindow:(NSWindow *)window {
    self = [super initWithWindow:nil];
    if (self) {
        [self setCancelButtonTitle:NSLocalizedString(@"Cancel", @"Button title")];
        [self setDefaultButtonTitle:NSLocalizedString(@"OK", @"Button title")];
    }
    return self;
}

- (NSString *)windowNibName {
    return @"FieldSheet";
}

- (void)windowDidLoad {
    [[chosenFieldComboBox formatter] setKnownFieldNames:choosableFields];
}

- (void)setSelectableFields:(NSArray *)array {
    if (selectableFields != array) {
        selectableFields = [array copy];
        if ([selectableFields count] > 0 && selectedField == nil)
            [self setSelectedField:[selectableFields objectAtIndex:0]];
    }
}

- (void)setChoosableFields:(NSArray *)array {
    if (choosableFields != array) {
        choosableFields = [array copy];
        [[chosenFieldComboBox formatter] setKnownFieldNames:choosableFields];
    }
}

#define MIN_BUTTON_WIDTH 82.0
#define MAX_BUTTON_WIDTH 100.0
#define EXTRA_BUTTON_WIDTH 12.0

- (void)beginSheetModalForWindow:(NSWindow *)window completionHandler:(void (^)(NSModalResponse result))handler {
    [self window];
    if (selectableFields == nil)
        [selectedFieldPopUpButton removeFromSuperview];
    if (choosableFields == nil)
        [chosenFieldComboBox removeFromSuperview];
    [super beginSheetModalForWindow:window completionHandler:handler];
}

- (BOOL)shouldDismissSheetWithReturnCode:(NSModalResponse)result {
    if (result == NSModalResponseCancel || choosableFields == nil)
        return YES;
    if ([[[self window] firstResponder] isKindOfClass:[NSText class]] && [[self window] makeFirstResponder:nil] == NO)
        return NO;
    return [NSString isEmptyString:[self chosenField]] == NO;
}

- (void)didDismissSheet {
    [objectController setContent:nil];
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
        [(NSCustomTouchBarItem *)item setViewController:[[BDSKTouchBarButtonGroup alloc] initByReferencingButtons:@[defaultButton, cancelButton]]];
    }
    return item;
}

@end
