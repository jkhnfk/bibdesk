//
//  BibPref_Display.m
//  Bibdesk
//
//  Created by Adam Maxwell on 07/25/05.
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

#import "BibPref_Display.h"
#import "BDSKTemplate.h"
#import "BibAuthor.h"
#import "BDSKStringConstants.h"
#import "BDSKPreferenceController.h"
#import "BDSKFontWell.h"
#import "NSFont_BDSKExtensions.h"
#import "NSObject_BDSKExtensions.h"

#define BDSKAuthorNameDisplayMatchZeroTransformerName @"BDSKAuthorNameDisplayMatchZero"
#define BDSKAuthorNameDisplayMatchOneTransformerName @"BDSKAuthorNameDisplayMatchOne"
#define BDSKAuthorNameDisplayMatchTwoTransformerName @"BDSKAuthorNameDisplayMatchTwo"

@interface BDSKAuthorNameDisplayTransformer : NSValueTransformer {
    NSInteger bit;
}
- (instancetype)initWithBit:(NSInteger)aBit NS_DESIGNATED_INITIALIZER;
- (instancetype)init NS_UNAVAILABLE;
@end


@implementation BibPref_Display

@synthesize previewMaxNumberComboBox, publicationsFontWell, groupsFontWell, personsFontWell, abstractFontWell, ignoredSortTermsField, displayGroupCountButton, authorFirstNameButton, authorAbbreviateButton, authorLastNameFirstButton;

+ (void)initialize {
    BDSKINITIALIZE;
    [NSValueTransformer setValueTransformer:[[BDSKAuthorNameDisplayTransformer alloc] initWithBit:0] forName:BDSKAuthorNameDisplayMatchZeroTransformerName];
    [NSValueTransformer setValueTransformer:[[BDSKAuthorNameDisplayTransformer alloc] initWithBit:1] forName:BDSKAuthorNameDisplayMatchOneTransformerName];
    [NSValueTransformer setValueTransformer:[[BDSKAuthorNameDisplayTransformer alloc] initWithBit:2] forName:BDSKAuthorNameDisplayMatchTwoTransformerName];
}

- (void)updateFontDisplayUI{
    [publicationsFontWell setFont:[NSFont fontForDefaultsNameKey:BDSKMainTableViewFontNameKey sizeKey:BDSKMainTableViewFontSizeKey]];
    [groupsFontWell setFont:[NSFont fontForDefaultsNameKey:BDSKGroupTableViewFontNameKey sizeKey:BDSKGroupTableViewFontSizeKey]];
    [personsFontWell setFont:[NSFont fontForDefaultsNameKey:BDSKPersonTableViewFontNameKey  sizeKey:BDSKPersonTableViewFontSizeKey]];
    [abstractFontWell setFont:[NSFont fontForDefaultsNameKey:BDSKEditorFontNameKey  sizeKey:BDSKEditorFontSizeKey]];
}

- (void)viewDidLoad {
    [super viewDidLoad];
    
    [(NSNumberFormatter *)[previewMaxNumberComboBox formatter] setZeroSymbol:NSLocalizedString(@"All", @"Display all items in preview")];
    [previewMaxNumberComboBox addItemsWithObjectValues:@[@0, @1, @5, @10, @20]];
    
    [self updateFontDisplayUI];
    
    [self addObserverForUserDefaultsKey:BDSKMainTableViewFontSizeKey];
    [self addObserverForUserDefaultsKey:BDSKMainTableViewFontNameKey];
    [self addObserverForUserDefaultsKey:BDSKGroupTableViewFontSizeKey];
    [self addObserverForUserDefaultsKey:BDSKGroupTableViewFontNameKey];
    [self addObserverForUserDefaultsKey:BDSKPersonTableViewFontSizeKey];
    [self addObserverForUserDefaultsKey:BDSKPersonTableViewFontNameKey];
    [self addObserverForUserDefaultsKey:BDSKEditorFontSizeKey];
    [self addObserverForUserDefaultsKey:BDSKEditorFontNameKey];
    
    [self addObserverForUserDefaultsKey:BDSKIgnoredSortTermsKey];
}

- (IBAction)changePublicationsFont:(id)sender {
    updatingFont = YES;
    [[sender font] setDefaultsForNameKey:BDSKMainTableViewFontNameKey sizeKey:BDSKMainTableViewFontSizeKey];
    updatingFont = NO;
}

- (IBAction)changeGroupsFont:(id)sender {
    updatingFont = YES;
    [[sender font] setDefaultsForNameKey:BDSKGroupTableViewFontNameKey sizeKey:BDSKGroupTableViewFontSizeKey];
    updatingFont = NO;
}

- (IBAction)changePersonsFont:(id)sender {
    updatingFont = YES;
    [[sender font] setDefaultsForNameKey:BDSKPersonTableViewFontNameKey sizeKey:BDSKPersonTableViewFontSizeKey];
    updatingFont = NO;
}

- (IBAction)changeAbstractFont:(id)sender {
    updatingFont = YES;
    [[sender font] setDefaultsForNameKey:BDSKEditorFontNameKey sizeKey:BDSKEditorFontSizeKey];
    updatingFont = NO;
}

- (BDSKFontWell *)activeFontWell{
    for (BDSKFontWell *fontWell in [NSArray arrayWithObjects:publicationsFontWell, groupsFontWell, personsFontWell, abstractFontWell, nil]) {
        if ([fontWell isActive])
            return fontWell;
    }
    return nil;
}

- (void)changeFont:(id)sender{
    [[self activeFontWell] changeFontFromFontManager:sender];
}

- (void)deactivateFontWells:(id)sender {
    [[self activeFontWell] deactivate];
}

- (void)didShow {
    [[NSNotificationCenter defaultCenter] addObserver:self
                                             selector:@selector(deactivateFontWells:)
                                                 name:NSWindowDidResignMainNotification
                                               object:[[self view] window]];
}

- (void)willHide {
    [self deactivateFontWells:nil];
    [[NSNotificationCenter defaultCenter] removeObserver:self
                                                    name:NSWindowDidResignMainNotification
                                                  object:[[self view] window]];
    
}

#pragma mark KVO

- (void)observeValueForUserDefaultsKey:(NSString *)key {
    if ([key isEqualToString:BDSKIgnoredSortTermsKey])
        CFNotificationCenterPostNotification(CFNotificationCenterGetLocalCenter(), CFSTR("BDSKIgnoredSortTermsChangedNotification"), NULL, NULL, FALSE);
    else if (updatingFont == NO)
        [self performSelectorOnce:@selector(updateFontDisplayUI) withObject:nil afterDelay:0.0];
}

@end


@implementation BDSKAuthorNameDisplayTransformer

- (instancetype)initWithBit:(NSInteger)aBit {
    self = [super init];
    if (self) {
        bit = aBit;
    }
    return self;
}

+ (Class)transformedValueClass { return [NSNumber class]; }

+ (BOOL)allowsReverseTransformation { return YES; }

- (id)transformedValue:(id)value {
    return [NSNumber numberWithBool:0 != ([value integerValue] & (1 << bit))];
}

- (id)reverseTransformedValue:(id)value {
    NSInteger mask = [[NSUserDefaults standardUserDefaults] integerForKey:BDSKAuthorNameDisplayKey];
    if ([value boolValue])
        mask |= 1 << bit;
    else
        mask &= ~(1 << bit);
    return [NSNumber numberWithInteger:mask];
}

@end
