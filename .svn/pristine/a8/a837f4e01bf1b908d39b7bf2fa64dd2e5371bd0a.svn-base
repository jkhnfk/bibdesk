//
//  BibItem_CiteKey.m
//  
//
//  Created by Christiaan Hofman on 11/4/04.
/*
 This software is Copyright (c) 2004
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

#import "BibPref_CiteKey.h"
#import "NSString_BDSKExtensions.h"
#import "BDSKStringConstants.h"
#import "BibItem.h"
#import "NSImage_BDSKExtensions.h"
#import "BDSKFormatParser.h"
#import "BDSKFormatStringFormatter.h"
#import "BDSKAppController.h"
#import "BDSKPreviewItem.h"
#import "BDSKTypeManager.h"
#import "BDSKFormatTextField.h"

#define MAX_PREVIEW_WIDTH	481
#define MAX_FORMAT_WIDTH	266


@interface BibPref_CiteKey ()
- (NSString *)formatError;
- (void)setCiteKeyFormatInvalidWarning:(NSString *)message;
- (void)updateFormatPresetUI;
- (void)updateFormatPreviewUI;
@end


@implementation BibPref_CiteKey

@synthesize citeKeyLine, formatField, formatPresetPopUp, formatRepositoryPopUp, formatWarningButton, citeKeyAutogenerateCheckButton, citeKeyLowercaseCheckButton, cleanBracesRadioButton, cleanTeXRadioButton, cleanNothingRadioButton, previewDisplay;

// these should correspond to the items in the popups set in IB
static NSString *presetFormatStrings[] = {@"%a1:%Y%u2", @"%a1:%Y%u0", @"%a33%y%m", @"%a1%Y%t15"};
static NSString *repositorySpecifierStrings[] = {@"", @"%a00", @"%A0", @"%p00", @"%P0", @"%t0", @"%T0", @"%Y", @"%y", @"%m", @"%k0", @"%f{}0", @"%w{}[ ]0", @"%s{}[][][]0", @"%c{}", @"%f{BibTeX Type}", @"%i{}0", @"%u0", @"%U0", @"%n0", @"%0", @"%%"};

- (void)viewDidLoad {
    [super viewDidLoad];
    
	BDSKFormatStringFormatter *formatter = [[BDSKFormatStringFormatter alloc] initWithField:BDSKCiteKeyString];
    [formatField setFormatter:formatter];
    
    [previewDisplay setObjectValue:[[BDSKPreviewItem sharedItem] displayText]];
    
	[[formatRepositoryPopUp cell] setUsesItemFromMenu:NO];
	[[formatRepositoryPopUp cell] setMenuItem:[formatRepositoryPopUp itemAtIndex:0]];
    
    [self updateFormatPresetUI];
    
    [self addObserverForUserDefaultsKey:BDSKCiteKeyAutogenerateKey];
    [self addObserverForUserDefaultsKey:BDSKCiteKeyCleanOptionKey];
    [self addObserverForUserDefaultsKey:BDSKCiteKeyLowercaseKey];
}

- (void)defaultsDidRevert {
    // reset UI, but only if we loaded the nib
    if ([self isViewLoaded]) {
        [self updateFormatPresetUI];
    }
}

- (void)updateFormatPresetUI{
	[formatPresetPopUp selectItemWithTag: [sud integerForKey:BDSKCiteKeyFormatPresetKey]];
    
    [self updateFormatPreviewUI];
}

- (void)updateFormatPreviewUI{
    NSString *currentFormatString = [sud stringForKey:BDSKCiteKeyFormatKey];
    NSString *formatString = currentFormatString;
	NSString *error = nil;
	
	// update the UI elements
	
	if ([BDSKFormatParser validateFormat:&formatString forField:BDSKCiteKeyString error:&error]) {
		[citeKeyLine setObjectValue:[[BDSKPreviewItem sharedItem] suggestedCiteKey]];
        if ([formatString isEqualToString:currentFormatString] == NO)
            [sud setObject:formatString forKey:BDSKCiteKeyFormatKey];
	} else {
		[citeKeyLine setObjectValue:NSLocalizedString(@"Invalid Format", @"Preview for invalid autogeneration format")];
	}
    if ([formatField currentEditor] == nil) {
        [formatField setObjectValue:formatString];
        [self setCiteKeyFormatInvalidWarning:error];
    }
}

- (IBAction)citeKeyHelp:(id)sender{
    NSString *helpBookName = [[NSBundle mainBundle] objectForInfoDictionaryKey: @"CFBundleHelpBookName"];
	[[NSHelpManager sharedHelpManager] openHelpAnchor:@"CitationKeys" inBook:helpBookName];
}

- (IBAction)formatHelp:(id)sender{
    NSString *helpBookName = [[NSBundle mainBundle] objectForInfoDictionaryKey: @"CFBundleHelpBookName"];
	[[NSHelpManager sharedHelpManager] openHelpAnchor:@"AutogenerationFormatSyntax" inBook:helpBookName];
}

- (IBAction)citeKeyFormatAdd:(id)sender{
	NSInteger idx = [formatRepositoryPopUp indexOfSelectedItem];
	NSString *newSpecifier = repositorySpecifierStrings[idx];
    NSText *fieldEditor = [formatField currentEditor];
	NSRange selRange;
	
	if ([NSString isEmptyString:newSpecifier])
		return;
    
    if (fieldEditor == nil) {
        [[[self view] window] makeFirstResponder:formatField];
        fieldEditor = [formatField currentEditor];
        [fieldEditor setSelectedRange:NSMakeRange([[formatField objectValue] length], 0)];
    }
    
    selRange = NSMakeRange([fieldEditor selectedRange].location + 2, [newSpecifier length] - 2);
    [fieldEditor insertText:newSpecifier];
	
	// select the 'arbitrary' numbers
	if ([newSpecifier isEqualToString:@"%0"] || [newSpecifier isEqualToString:@"%%"]) {
		selRange.location -= 1;
		selRange.length = 1;
	} else if ([newSpecifier length] > 3 && [newSpecifier characterAtIndex:2] =='{') {
        if ([newSpecifier characterAtIndex:3] =='}')
            selRange.location += 1;
        else
            selRange.location += [newSpecifier length] - 2;
		selRange.length = 0;
	}
	[fieldEditor setSelectedRange:selRange];
}

- (IBAction)citeKeyFormatChanged:(id)sender{
	NSInteger presetChoice = 0;
	NSString *formatString;
	
	if (sender == formatPresetPopUp) {
		presetChoice = [sender selectedTag];
		if (presetChoice == [sud integerForKey:BDSKCiteKeyFormatPresetKey]) 
			return; // nothing changed
		[sud setInteger:presetChoice forKey:BDSKCiteKeyFormatPresetKey];
		if (presetChoice > 0) {
			formatString = presetFormatStrings[presetChoice - 1];
		} else if (presetChoice == 0) {
			formatString = [formatField objectValue];
		} else {
			return;
		}
	}
	else { //changed the text field or added from the repository
        if ([self formatError])
            return;
        formatString = [formatField objectValue];
    }
    [sud setObject:formatString forKey:BDSKCiteKeyFormatKey];
    [[BDSKTypeManager sharedManager] setRequiredFieldsForCiteKey: [BDSKFormatParser requiredFieldsForFormat:formatString]];
	[self updateFormatPresetUI];
}

#pragma mark Format field text changes

- (void)recolorFormatField {
    NSTextView *fieldEditor = (NSTextView *)[formatField currentEditor];
    if (fieldEditor == nil)
        return;
    // get the attributed string from the format parser
    NSString *string = [fieldEditor string];
    NSAttributedString *attrString = [[formatField formatter] attributedStringForObjectValue:string withDefaultAttributes:nil];
    // get the attributes of the parsed string and apply them to our NSTextStorage; it may not be safe to set it directly at this point
    if ([string isEqualToString:[attrString string]]) {
        NSTextStorage *textStorage = [fieldEditor textStorage];
        [textStorage beginEditing];
        [attrString enumerateAttributesInRange:NSMakeRange(0, [attrString length]) options:0 usingBlock:^(NSDictionary *attrs, NSRange range, BOOL *stop){
            [textStorage addAttributes:attrs range:range];
        }];
        [textStorage endEditing];
    }
}

- (void)controlTextDidChange:(NSNotification *)notification {
    [self recolorFormatField];
    
    [self setCiteKeyFormatInvalidWarning:[self formatError]];
}

- (void)controlTextDidBeginEditing:(NSNotification *)notification {
    
}

- (BOOL)control:(NSControl *)control textShouldEndEditing:(NSText *)fieldEditor {
    return [self formatError] == nil;
}

- (void)controlTextDidChangeSelection:(NSNotification *)notification {
    [self recolorFormatField];
}

#pragma mark Unselecting pane

- (void)shouldHideWithReply:(void (^)(BOOL))reply {
    if ([formatField currentEditor] == nil || [[[self view] window] makeFirstResponder:nil]) {
        
        reply(YES);
        
    } else {

        NSString *formatString = [sud stringForKey:BDSKCiteKeyFormatKey];
        BOOL currentIsValid = [BDSKFormatParser validateFormat:&formatString forField:BDSKCiteKeyString error:NULL];

        NSAlert *alert = [[NSAlert alloc] init];
        [alert setMessageText:NSLocalizedString(@"Invalid Cite Key Format", @"Message in alert dialog when entering invalid cite key format")];
        [alert setInformativeText:[self formatError] ?: @""];
        [alert addButtonWithTitle:NSLocalizedString(@"Keep Editing", @"Button title")];
        if (currentIsValid)
            [alert addButtonWithTitle:NSLocalizedString(@"Revert to Last", @"Button title")];
        [[alert addButtonWithTitle:NSLocalizedString(@"Revert to Default", @"Button title")] setTag:NSAlertThirdButtonReturn];
        [alert beginSheetModalForWindow:[[self view] window] completionHandler:^(NSModalResponse returnCode){
            if (returnCode != NSAlertFirstButtonReturn) {
                if (returnCode == NSAlertThirdButtonReturn){
                    NSString *defaultFormatString = [[[NSUserDefaultsController sharedUserDefaultsController] initialValues] objectForKey:BDSKCiteKeyFormatKey];
                    [sud setObject:defaultFormatString forKey:BDSKCiteKeyFormatKey];
                    [[BDSKTypeManager sharedManager] setRequiredFieldsForCiteKey: [BDSKFormatParser requiredFieldsForFormat:defaultFormatString]];
                }

                // this will reset the formatSheetField string to the chosen default
                [[[self view] window] endEditingFor:formatField];
                [self updateFormatPresetUI];

                reply(YES);
            } else {
                reply(NO);
            }
        }];
    }
}

#pragma mark Invalid format warning stuff

- (NSString *)formatError {
    return [(BDSKFormatStringFormatter *)[formatField formatter] formatError];
}

- (IBAction)showCiteKeyFormatWarning:(id)sender{
	NSString *msg = [sender toolTip];
	
	if ([NSString isEmptyString:msg]) {
		msg = NSLocalizedString(@"The format string you entered contains invalid format specifiers.", @"Informative text in alert dialog");
	}
	
    NSAlert *alert = [[NSAlert alloc] init];
    [alert setMessageText:NSLocalizedString(@"Invalid Cite Key Format", @"Message in alert dialog when entering invalid cite key format")];
    [alert setInformativeText:msg];
	[alert beginSheetModalForWindow:[[self view] window] completionHandler:NULL];
}

- (void)setCiteKeyFormatInvalidWarning:(NSString *)message{
    [formatWarningButton setToolTip:message];
	[formatWarningButton setHidden:message == nil];
}

#pragma mark KVO

- (void)observeValueForUserDefaultsKey:(NSString *)key {
    [self updateFormatPreviewUI];
}

@end
