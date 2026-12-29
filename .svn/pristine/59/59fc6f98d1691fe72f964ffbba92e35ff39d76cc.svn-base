// BibPref_Cite.m
// BibDesk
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

#import "BibPref_Cite.h"
#import "BDSKTemplate.h"
#import "BibDocument.h"
#import "BDSKStringConstants.h"
#import "BDSKRadioTransformer.h"
#import "NSString_BDSKExtensions.h"

#define MAX_PREVIEW_WIDTH	465.0

#define BDSKIsTemplateTransformerName @"BDSKIsTemplate"

@interface BibPref_Cite ()
- (void)updateTemplates;
- (void)updateCiteCommandUI;
- (void)handleExportTemplatesChanged:(NSNotification *)notification;
@end


@implementation BibPref_Cite

@synthesize defaultDragCopyPopup, defaultDragCopyTemplatePopup, alternateDragCopyPopup, alternateDragCopyTemplatePopup, citeBehaviorLine, citeStringField, singleRadioButton, separateRadioButton, multipleRadioButton, prependTildeCheckButton, texBracketRadioButton, contextBracketRadioButton;
@dynamic bracketType;

+ (void)initialize {
    BDSKINITIALIZE;
    [NSValueTransformer setValueTransformer:[[BDSKRadioTransformer alloc] initWithTargetValue:BDSKDragCopyTemplate] forName:BDSKIsTemplateTransformerName];
}

- (void)viewDidLoad {
    [super viewDidLoad];
    
    [self updateTemplates];
    [self updateCiteCommandUI];
    
    [self addObserverForUserDefaultsKey:BDSKCiteStringKey dependentKeys:@[@"commandPrefix"]];
    [self addObserverForUserDefaultsKey:BDSKCiteStartBracketKey dependentKeys:@[@"bracketType", @"commandPrefix"]];
    [self addObserverForUserDefaultsKey:BDSKCiteEndBracketKey];
    [self addObserverForUserDefaultsKey:BDSKSeparateCiteKey dependentKeys:@[@"commandPrefix"]];
    [self addObserverForUserDefaultsKey:BDSKCitePrependTildeKey];

    [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(handleExportTemplatesChanged:) name:BDSKExportTemplatesChangedNotification object:nil];
}

- (void)updateCiteCommandUI{
    [citeBehaviorLine setStringValue:[NSString stringWithCiteString:nil citeKeys:@[@"key1", @"key2"]]];
}

- (void)updateTemplates {
    NSString *currentDefaultStyle = [sud stringForKey:BDSKDefaultDragCopyTemplateKey];
    NSString *currentAlternateStyle = [sud stringForKey:BDSKAlternateDragCopyTemplateKey];
    NSArray *styles = [BDSKTemplate allStyleNames];
    [defaultDragCopyTemplatePopup removeAllItems];
    [defaultDragCopyTemplatePopup addItemsWithTitles:styles];
    [alternateDragCopyTemplatePopup removeAllItems];
    [alternateDragCopyTemplatePopup addItemsWithTitles:styles];
    if ([styles containsObject:currentDefaultStyle]) {
        [defaultDragCopyTemplatePopup selectItemWithTitle:currentDefaultStyle];
    } else if ([styles count]) {
        [defaultDragCopyTemplatePopup selectItemAtIndex:0];
        currentDefaultStyle = [styles objectAtIndex:0];
        [sud setObject:currentDefaultStyle forKey:BDSKDefaultDragCopyTemplateKey];
    }
    if ([styles containsObject:currentAlternateStyle]) {
        [alternateDragCopyTemplatePopup selectItemWithTitle:currentAlternateStyle];
    } else if ([styles count]) {
        [alternateDragCopyTemplatePopup selectItemAtIndex:0];
        currentAlternateStyle = [styles objectAtIndex:0];
        [sud setObject:currentAlternateStyle forKey:BDSKAlternateDragCopyTemplateKey];
    }
}

- (NSInteger)bracketType {
    NSString *startBracket = [sud stringForKey:BDSKCiteStartBracketKey];
    if ([startBracket isEqualToString:@"{"])
        return 0;
    else if ([startBracket isEqualToString:@"["])
        return 1;
    else if ([startBracket isEqualToString:@"("])
        return 2;
    else
        return -1;
}

- (void)setBracketType:(NSInteger)bracketType {
    if (bracketType == 1) {
        [sud setObject:@"[" forKey:BDSKCiteStartBracketKey];
        [sud setObject:@"]" forKey:BDSKCiteEndBracketKey];
    } else if (bracketType == 2) {
        [sud setObject:@"(" forKey:BDSKCiteStartBracketKey];
        [sud setObject:@")" forKey:BDSKCiteEndBracketKey];
        [sud setInteger:1 forKey:BDSKSeparateCiteKey];
    } else {
        [sud setObject:@"{" forKey:BDSKCiteStartBracketKey];
        [sud setObject:@"}" forKey:BDSKCiteEndBracketKey];
    }
}

- (NSString *)commandPrefix {
    NSString *startCiteBracket = [sud stringForKey:BDSKCiteStartBracketKey];
    if ([startCiteBracket isEqualToString:@"("] == NO)
        return @"\\";
    else if ([[sud stringForKey:BDSKCiteStringKey] isEqualToString:@"@"] == NO || [sud integerForKey:BDSKSeparateCiteKey] != 1)
        return @"#";
    else
        return @"";
}

- (IBAction)changeDefaultDragCopyTemplate:(id)sender{
    NSString *style = [sender title];
    if ([style isEqualToString:[sud stringForKey:BDSKDefaultDragCopyTemplateKey]] == NO) {
        [sud setObject:style forKey:BDSKDefaultDragCopyTemplateKey];
    }
}

- (IBAction)changeAlternateDragCopyTemplate:(id)sender{
    NSString *style = [sender title];
    if ([style isEqualToString:[sud stringForKey:BDSKAlternateDragCopyTemplateKey]] == NO) {
        [sud setObject:style forKey:BDSKAlternateDragCopyTemplateKey];
    }
}

- (void)handleExportTemplatesChanged:(NSNotification *)notification {
    [self updateTemplates];
}

- (void)observeValueForUserDefaultsKey:(NSString *)key {
    [self updateCiteCommandUI];
}

@end

#pragma mark -

@implementation BDSKDragCopyCiteKeyFormatter

- (BOOL)getObjectValue:(id *)obj forString:(NSString *)string errorDescription:(NSString **)error{
    if(obj) *obj = [string stringByTrimmingCharactersInSet:[NSCharacterSet characterSetWithCharactersInString:@"~\\#"]];
    return YES;
}

- (NSString *)stringForObjectValue:(id)anObject{
    return anObject ?: @"";
}

- (BOOL)isPartialStringValid:(NSString * *)partialStringPtr proposedSelectedRange:(NSRangePointer)proposedSelRangePtr originalString:(NSString *)origString originalSelectedRange:(NSRange)origSelRange errorDescription:(NSString * *)error {
    NSCharacterSet *charSet = [NSCharacterSet characterSetWithCharactersInString:@"~\\#"];
    if ([*partialStringPtr rangeOfCharacterFromSet:charSet options:NSAnchoredSearch].location == 0) {
        *partialStringPtr = [*partialStringPtr stringByTrimmingCharactersInSet:charSet];
        if (proposedSelRangePtr->location > 0)
            proposedSelRangePtr->location -= 1;
        return NO;
    }
    return YES;
}

@end
