//
//  BibPref_AutoFile.m
//  BibDesk
//
//  Created by Michael McCracken on Wed Oct 08 2003.
/*
 This software is Copyright (c) 2003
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

#import "BibPref_AutoFile.h"
#import "NSImage_BDSKExtensions.h"
#import "BDSKFormatParser.h"
#import "BDSKFormatStringFormatter.h"
#import "BDSKAppController.h"
#import "BDSKPreviewItem.h"
#import "NSString_BDSKExtensions.h"
#import "BDSKStringConstants.h"
#import "NSURL_BDSKExtensions.h"
#import "BDSKTypeManager.h"
#import "BDSKFormatTextField.h"

#define MAX_PREVIEW_WIDTH	501.0
#define MAX_FORMAT_WIDTH	288.0

@interface BibPref_AutoFile ()
- (NSString *)formatError;
- (void)setLocalUrlFormatInvalidWarning:(NSString *)message;
- (void)updateFormatPresetUI;
- (void)updateFormatPreviewUI;
@end


@implementation BibPref_AutoFile

@synthesize papersFolderLocationTextField, choosePapersFolderLocationButton, fixedPapersFolderRadioButton, relativePapersFolderRadioButton, filePapersAutomaticallyCheckButton, warnOnMoveFolderCheckButton, formatField, formatPresetPopUp, formatRepositoryPopUp, formatWarningButton, formatLowercaseCheckButton, previewTextField, cleanNothingRadioButton, cleanBracesRadioButton, cleanTeXRadioButton, cleanWindowsRadioButton, cleanNonASCIIRadioButton, previewDisplay;
@dynamic hasPapersFolder;

// these should correspond to the items in the popups set in IB
static NSString *presetFormatStrings[] = {@"%l%n0%e", @"%a1/%Y%u0%e", @"%a1/%T5%n0%e"};
static NSString *repositorySpecifierStrings[] = {@"", @"%a00", @"%A0", @"%p00", @"%P0", @"%t0", @"%T0", @"%Y", @"%y", @"%m", @"%k0", @"%L", @"%l", @"%e", @"%E", @"%b", @"%f{}0", @"%w{}[ ]0", @"%s{}[][][]0", @"%c{}", @"%f{Cite Key}", @"%f{BibTeX Type}", @"%i{}0", @"%u0", @"%U0", @"%n0", @"%0", @"%%"};

- (void)viewDidLoad {
    [super viewDidLoad];
    
	BDSKFormatStringFormatter *formatter = [[BDSKFormatStringFormatter alloc] initWithField:BDSKLocalFileString];
    [formatField setFormatter:formatter];
        
    [previewDisplay setObjectValue:[[BDSKPreviewItem sharedItem] displayText]];
    
	[[formatRepositoryPopUp cell] setUsesItemFromMenu:NO];
	[[formatRepositoryPopUp cell] setMenuItem:[formatRepositoryPopUp itemAtIndex:0]];
    
    [self updateFormatPresetUI];
    
    [self addObserverForUserDefaultsKey:BDSKLocalFileCleanOptionKey];
    [self addObserverForUserDefaultsKey:BDSKLocalFileLowercaseKey];
    [self addObserverForUserDefaultsKey:BDSKPapersFolderPathKey dependentKeys:@[@"hasPapersFolder"]];
}

- (void)defaultsDidRevert {
    // reset UI, but only if we loaded the nib
    if ([self isViewLoaded]) {
        [self updateFormatPresetUI];
    }
}

- (void)updateFormatPresetUI{
    [formatPresetPopUp selectItemWithTag:[sud integerForKey:BDSKLocalFileFormatPresetKey]];
	
    [self updateFormatPreviewUI];
}

- (void)updateFormatPreviewUI{
    NSString *currentFormatString = [sud stringForKey:BDSKLocalFileFormatKey];
    NSString *formatString = currentFormatString;
    NSString *error = nil;
	
	if ([BDSKFormatParser validateFormat:&formatString forField:BDSKLocalFileString error:&error]) {
        [previewTextField setObjectValue:[[BDSKPreviewItem sharedItem] suggestedLocalFilePath]];
        if ([formatString isEqualToString:currentFormatString] == NO)
            [sud setObject:formatString forKey:BDSKLocalFileFormatKey];
	} else {
		[previewTextField setObjectValue:NSLocalizedString(@"Invalid Format", @"Preview for invalid autogeneration format")];
	}
    if ([formatField currentEditor] == nil) {
        [formatField setObjectValue:formatString];
        [self setLocalUrlFormatInvalidWarning:error];
    }
}

- (IBAction)setPapersFolderPathFromTextField:(id)sender{
    [sud setObject:[[[sender objectValue] stringByStandardizingPath] stringByAbbreviatingWithTildeInPath] forKey:BDSKPapersFolderPathKey];
}

- (IBAction)choosePapersFolderLocationAction:(id)sender{
	NSOpenPanel *openPanel = [NSOpenPanel openPanel];
	[openPanel setAllowsMultipleSelection:NO];
	[openPanel setCanChooseFiles:NO];
	[openPanel setCanChooseDirectories:YES];
	[openPanel setCanCreateDirectories:YES];
	[openPanel setResolvesAliases:NO];
    [openPanel setPrompt:NSLocalizedString(@"Choose", @"Prompt for Choose panel")];
    [openPanel beginSheetModalForWindow:[[self view] window] completionHandler:^(NSModalResponse result){
        if (result == NSModalResponseOK) {
            NSString *path = [[[openPanel URLs] objectAtIndex:0] path];
            [sud setObject:[path stringByAbbreviatingWithTildeInPath] forKey:BDSKPapersFolderPathKey];
        }
    }];
}

- (BOOL)hasPapersFolder {
    return NO == [NSString isEmptyString:[sud stringForKey:BDSKPapersFolderPathKey]];
}

- (void)setHasPapersFolder:(BOOL)flag {
    NSString *path = [sud stringForKey:BDSKPapersFolderPathKey];
    if ([NSString isEmptyString:path] == flag) {
        if (flag) {
            if ([NSString isEmptyString:lastPapersFolderPath]) {
                [self choosePapersFolderLocationAction:nil];
            } else {
                [sud setObject:[lastPapersFolderPath stringByAbbreviatingWithTildeInPath] forKey:BDSKPapersFolderPathKey];
            }
        } else {
            lastPapersFolderPath = [path stringByExpandingTildeInPath];
            [sud setObject:@"" forKey:BDSKPapersFolderPathKey];
        }
    }
}

#pragma mark Local-Url format stuff

- (IBAction)localUrlHelp:(id)sender{
    NSString *helpBookName = [[NSBundle mainBundle] objectForInfoDictionaryKey: @"CFBundleHelpBookName"];
	[[NSHelpManager sharedHelpManager] openHelpAnchor:@"AutoFiling" inBook:helpBookName];
}

- (IBAction)formatHelp:(id)sender{
    NSString *helpBookName = [[NSBundle mainBundle] objectForInfoDictionaryKey: @"CFBundleHelpBookName"];
	[[NSHelpManager sharedHelpManager] openHelpAnchor:@"AutogenerationFormatSyntax" inBook:helpBookName];
}

- (IBAction)localUrlFormatAdd:(id)sender{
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
	[[formatField currentEditor] setSelectedRange:selRange];
}

- (IBAction)localUrlFormatChanged:(id)sender{
	NSInteger presetChoice = 0;
	NSString *formatString;
	
	if (sender == formatPresetPopUp) {
		presetChoice = [sender selectedTag];
		if (presetChoice == [sud integerForKey:BDSKLocalFileFormatPresetKey]) 
			return; // nothing changed
		[sud setInteger:presetChoice forKey:BDSKLocalFileFormatPresetKey];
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
    [sud setObject:formatString forKey:BDSKLocalFileFormatKey];
	[[BDSKTypeManager sharedManager] setRequiredFieldsForLocalFile: [BDSKFormatParser requiredFieldsForFormat:formatString]];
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
    if ([notification object] == formatField) {
        [self recolorFormatField];
        
        [self setLocalUrlFormatInvalidWarning:[self formatError]];
    }
}

- (BOOL)control:(NSControl *)control textShouldEndEditing:(NSText *)fieldEditor {
    if (control == formatField)
        return [self formatError] == nil;
    return YES;
}

- (void)controlTextDidChangeSelection:(NSNotification *)notification {
    [self recolorFormatField];
}

#pragma mark Unselecting pane

- (void)shouldHideWithReply:(void (^)(BOOL))reply {
    NSWindow *window = [[self view] window];
    
    if ([[window firstResponder] isKindOfClass:[NSText class]] == NO || [(NSView *)[window firstResponder] isDescendantOf:[self view]] == NO || [window makeFirstResponder:nil]) {
        
        reply(YES);
        
    } else if ([formatField currentEditor] == nil) {
        
        reply(NO);
        
    } else {
        
        NSString *formatString = [sud stringForKey:BDSKLocalFileFormatKey];
        BOOL currentIsValid = [BDSKFormatParser validateFormat:&formatString forField:BDSKLocalFileString error:NULL];
        
        NSAlert *alert = [[NSAlert alloc] init];
        [alert setMessageText:NSLocalizedString(@"Invalid Local File Format", @"Message in alert dialog when entering invalid Local File format")];
        [alert setInformativeText:[self formatError] ?: @""];
        [alert addButtonWithTitle:NSLocalizedString(@"Keep Editing", @"Button title")];
        if (currentIsValid)
            [alert addButtonWithTitle:NSLocalizedString(@"Revert to Last", @"Button title")];
        [[alert addButtonWithTitle:NSLocalizedString(@"Revert to Default", @"Button title")] setTag:NSAlertThirdButtonReturn];
        [alert beginSheetModalForWindow:window completionHandler:^(NSModalResponse returnCode){
            if (returnCode != NSAlertFirstButtonReturn) {
                if (returnCode == NSAlertThirdButtonReturn) {
                    NSString *defaultFormatString = [[[NSUserDefaultsController sharedUserDefaultsController] initialValues] objectForKey:BDSKLocalFileFormatKey];
                    [sud setObject:defaultFormatString forKey:BDSKLocalFileFormatKey];
                    [[BDSKTypeManager sharedManager] setRequiredFieldsForLocalFile: [BDSKFormatParser requiredFieldsForFormat:defaultFormatString]];
                }
                
                // this will reset the formatField string to the chosen default
                [window endEditingFor:formatField];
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

- (IBAction)showLocalUrlFormatWarning:(id)sender{
	NSString *msg = [sender toolTip];
	
	if ([NSString isEmptyString:msg]) {
		msg = NSLocalizedString(@"The format string you entered contains invalid format specifiers.", @"Informative text in alert dialog");
	}
	
    NSAlert *alert = [[NSAlert alloc] init];
    [alert setMessageText:NSLocalizedString(@"Invalid Local File Format", @"Message in alert dialog when entering invalid Local File format")];
    [alert setInformativeText:msg];
	[alert beginSheetModalForWindow:[[self view] window] completionHandler:NULL];
}

- (void)setLocalUrlFormatInvalidWarning:(NSString *)message{
    [formatWarningButton setToolTip:message];
	[formatWarningButton setHidden:message == nil];
}

#pragma mark KVO

- (void)observeValueForUserDefaultsKey:(NSString *)key {
    [self updateFormatPreviewUI];
}

@end

//
// Formatter for validating a directory in a text field
//

@implementation BDSKFolderPathFormatter

- (NSString *)stringForObjectValue:(id)obj{
    return [obj stringByAbbreviatingWithTildeInPath] ?: @"";
}

- (BOOL)getObjectValue:(id *)obj forString:(NSString *)string errorDescription:(NSString **)error{
    if ([string isEqualToString:@""]) {
        *obj = @"";
        return YES;
    }
    
    BOOL isDir;
    // we want to return the original value if it's valid, not the expanded path; the action method should expand it
    NSURL *fileURL = [NSString isEmptyString:string] ? nil : [[NSURL fileURLWithPath:[string stringByStandardizingPath] isDirectory:YES] fileURLByResolvingAliases];
    if([[NSFileManager defaultManager] fileExistsAtPath:[fileURL path] isDirectory:&isDir] == NO){
        if(error)
            *error = [NSString stringWithFormat:NSLocalizedString(@"The directory \"%@\" does not exist.", @"Error description"), [fileURL path]];
        return NO;
    } else if(isDir == NO){
        if(error)
            *error = [NSString stringWithFormat:NSLocalizedString(@"The file \"%@\" is not a directory.", @"Error description"), [fileURL path]];
        return NO;
    } else
	    *obj = [[string stringByStandardizingPath] stringByAbbreviatingWithTildeInPath];
    return YES;

}

@end


