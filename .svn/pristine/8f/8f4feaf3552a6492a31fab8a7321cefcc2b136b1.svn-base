//
//  BDSKTemplateDocument.m
//  Bibdesk
//
//  Created by Christiaan Hofman on 10/8/07.
/*
 This software is Copyright (c) 2007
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

#import "BDSKTemplateDocument.h"
#import "BDSKToken.h"
#import "BDSKTypeTemplate.h"
#import "BDSKTypeManager.h"
#import "BDSKStringConstants.h"
#import "BDSKFieldSheetController.h"
#import "NSWindowController_BDSKExtensions.h"
#import "BDSKTemplateParser.h"
#import "BDSKTemplateTag.h"
#import "NSString_BDSKExtensions.h"
#import "NSCharacterSet_BDSKExtensions.h"
#import "NSInvocation_BDSKExtensions.h"
#import "NSFileManager_BDSKExtensions.h"
#import "NSPrintOperation_BDSKExtensions.h"
#import "BDSKTableView.h"
#import "NSMenu_BDSKExtensions.h"
#import "NSArray_BDSKExtensions.h"
#import "BDSKDocumentController.h"
#import "NSAttributedString_BDSKExtensions.h"
#import "BDSKFieldNameFormatter.h"
#import "BDSKTextUndoManager.h"
#import "BDSKTemplateOptionsViewController.h"

static CGFloat BDSKDefaultFontSizes[] = {8.0, 9.0, 10.0, 11.0, 12.0, 13.0, 14.0, 16.0, 18.0, 20.0, 24.0, 28.0, 32.0, 48.0, 64.0};

NSString * const BDSKTextTemplateDocumentType = @"public.plain-text";
NSString * const BDSKRichTextTemplateDocumentType = @"public.rtf";

#define BDSKTemplateDocumentErrorDomain @"BDSKTemplateDocumentErrorDomain"

#define BDSKTemplateDocumentFrameAutosaveName @"BDSKTemplateDocument"

#define BDSKTokenFieldDidChangeSelectionNotification @"BDSKTokenFieldDidChangeSelectionNotification"

#define BDSKPasteboardTypeTemplateTokens @"edu.ucsd.mmccrack.bibdesk.pasteboard.template-tokens"
#define BDSKPasteboardTypeTemplateRow  @"edu.ucsd.mmccrack.bibdesk.pasteboard.template-row"

static char BDSKTypeTemplateObservationContext;
static char BDSKTokenPropertiesObservationContext;
static char BDSKRichTextTokenObservationContext;

static inline BOOL getTemplateRanges(NSString *str, NSRange *prefixRangePtr, NSRange *suffixRangePtr, NSRange *separatorRangePtr, NSRange *itemRangePtr);
static inline NSString *defaultTypeForItemTemplates(NSDictionary *templateDict);

@interface NSUndoManager (BDSKExtensions)
- (void)setActionNameWhenNotUndoingOrRedoing:(NSString *)actionName;
@end

#pragma mark -

@interface BDSKTemplateDocument ()
- (NSArray *)tokensForFields:(NSArray *)array;
- (void)updateTextViews;
- (void)updateStrings;
- (void)updateRepositoryTokens;
- (void)handleDidChangeSelectionNotification:(NSNotification *)notification;
- (NSDictionary *)convertPubTemplate:(NSArray *)templateArray defaultFont:(NSFont *)defaultFont;
- (void)startObservingTypeTemplate:(BDSKTypeTemplate *)typeTemplate;
- (void)stopObservingTypeTemplate:(BDSKTypeTemplate *)typeTemplate;
- (void)startObservingTokens:(NSArray *)tokens;
- (void)stopObservingTokens:(NSArray *)tokens;
@end

@implementation BDSKTemplateDocument

@synthesize ownerController, previewTextView, prefixTemplateTextView, separatorTemplateTextView, suffixTemplateTextView, tableView, templateArrayController, specialTokenField, requiredTokenField, optionalTokenField, defaultTokenField, itemTemplateTokenField, optionsBox, typeTemplates, prefixTemplate, suffixTemplate, separatorTemplate, richText, fontName, fontSize, bold, italic, defaultTypeIndex, fonts;
@dynamic attributedString, string;

+ (NSArray *)writableTypes {
    return @[BDSKTextTemplateDocumentType, BDSKRichTextTemplateDocumentType];
}

+ (NSArray *)readableTypes {
    return @[BDSKTextTemplateDocumentType, BDSKRichTextTemplateDocumentType];
}

+ (BOOL)isNativeType:(NSString *)aType {
    return [aType isEqualToString:BDSKTextTemplateDocumentType] || [aType isEqualToString:BDSKRichTextTemplateDocumentType];
}

+ (BOOL)autosavesInPlace {
    return [[NSDocumentController sharedDocumentController] autosavesInPlace];
}

- (instancetype)init {
    self = [super init];
    if (self) {
        NSFont *font = [NSFont userFontOfSize:0.0];
        
        fieldTokens = [[NSMutableDictionary alloc] init];
        typeTemplates = [[NSMutableArray alloc] init];
        prefixTemplate = [[NSAttributedString alloc] init];
        suffixTemplate = [[NSAttributedString alloc] init];
        separatorTemplate = [[NSAttributedString alloc] init];
        richText = NO;
        fontName = [font familyName];
        fontSize = [font pointSize];
        bold = NO;
        italic = NO;
        defaultTypeIndex = 0;
        
        [self setFileType:BDSKTextTemplateDocumentType];
        
        BDSKUndoManager *undoManager = [[BDSKUndoManager alloc] init];
        [undoManager setDelegate:self];
        [self setUndoManager:undoManager];
        
        for (NSString *type in [[BDSKTypeManager sharedManager] types]) {
            if ([type isEqualToString:BDSKArticleString])
                defaultTypeIndex = [typeTemplates count];
            [typeTemplates addObject:[[BDSKTypeTemplate alloc] initWithPubType:type]];
        }
        [[typeTemplates objectAtIndex:defaultTypeIndex] setDefaultTemplate:YES];
        minNumberOfTypes = [typeTemplates count];
        
        optionsViewController = [[BDSKTemplateOptionsViewController alloc] init];
        [optionsViewController setDocument:self];
        
        fonts = [[optionsViewController templateOptions] objectForKey:@"fonts"];
        fonts = [fonts subarrayWithRange:NSMakeRange(1, [fonts count] - 1)];
    }
    return self;
}

- (NSString *)windowNibName {
    return @"TemplateDocument";
}

- (void)windowControllerDidLoadNib:(NSWindowController *)aController {
    [super windowControllerDidLoadNib:aController];
    
    [aController setWindowFrameAutosaveNameOrCascade:BDSKTemplateDocumentFrameAutosaveName];
    
    // text views
    if (@available(macOS 10.14, *)) {
        [prefixTemplateTextView setDrawsBackground:NO];
        [separatorTemplateTextView setDrawsBackground:NO];
        [suffixTemplateTextView setDrawsBackground:NO];
        [previewTextView setDrawsBackground:NO];
    }
    [self updateTextViews];
    
    // option controls
    NSView *view = [optionsViewController view];
    NSView *contentView = [optionsBox contentView];
    [optionsViewController setShowFontOptions:richText];
    [contentView addSubview:view];
    [NSLayoutConstraint activateConstraints:@[
        [[view leadingAnchor] constraintEqualToAnchor:[contentView leadingAnchor] constant:4.0],
        [[contentView trailingAnchor] constraintEqualToAnchor:[view trailingAnchor] constant:4.0],
        [[view topAnchor] constraintEqualToAnchor:[contentView topAnchor] constant:6.0],
        [[contentView bottomAnchor] constraintEqualToAnchor:[view bottomAnchor] constant:6.0]
    ]];
    
    // item template tokenfield
    [itemTemplateTokenField setTokenizingCharacterSet:[NSCharacterSet characterSetWithCharactersInString:@""]];
    
    // type tableview
    [tableView setTypeSelectHelper:[[BDSKTypeSelectHelper alloc] init]];
    [tableView registerForDraggedTypes:@[BDSKPasteboardTypeTemplateRow]];
    if (@available(macOS 11.0, *))
        [tableView setStyle:NSTableViewStylePlain];
    
    NSTableColumn *tableColumn = [tableView tableColumnWithIdentifier:@"pubType"];
    CGFloat width = NSWidth([[[tableView enclosingScrollView] contentView] visibleRect]) - 2.0 * [tableView intercellSpacing].width - [[tableView tableColumnWithIdentifier:@"included"] width];
    [tableColumn setWidth:fmax(width, [tableColumn minWidth])];
    
    [templateArrayController setSelectionIndex:defaultTypeIndex];
    [tableView scrollRowToVisible:defaultTypeIndex];
    
    [self updateRepositoryTokens];
    [defaultTokenField setObjectValue:[self tokensForFields:[[BDSKTypeManager sharedManager] userDefaultFields]]];
    [specialTokenField setObjectValue:[self tokensForFields:@[BDSKPubTypeString, BDSKCiteKeyString, BDSKLocalFileString, BDSKRemoteURLString, BDSKItemNumberString, BDSKRichTextString, BDSKDateAddedString, BDSKDateModifiedString, BDSKPubDateString]]];
    
    // observers
    [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(handleDidChangeSelectionNotification:)
                                                 name:BDSKTokenFieldDidChangeSelectionNotification object:self];
    
    for (BDSKTypeTemplate *template in typeTemplates)
        [self startObservingTypeTemplate:template];
    [[fieldTokens objectForKey:BDSKRichTextString] addObserver:self forKeyPath:@"name" options:0 context:&BDSKRichTextTokenObservationContext];
}

- (NSArray *)writableTypesForSaveOperation:(NSSaveOperationType)saveOperation {
    if (saveOperation == NSSaveToOperation)
        return [self isRichText] ? @[BDSKRichTextTemplateDocumentType, BDSKTextTemplateDocumentType] : @[BDSKTextTemplateDocumentType, BDSKRichTextTemplateDocumentType];
    return @[[self isRichText] ? BDSKRichTextTemplateDocumentType : BDSKTextTemplateDocumentType];
}

- (BOOL)writeSafelyToURL:(NSURL *)absoluteURL ofType:(NSString *)typeName forSaveOperation:(NSSaveOperationType)saveOperation error:(NSError **)outError {
    BOOL didSave = [super writeSafelyToURL:absoluteURL ofType:typeName forSaveOperation:saveOperation error:outError];
    if (didSave && [[NSWorkspace sharedWorkspace] type:typeName conformsToType:BDSKRichTextTemplateDocumentType] == NO)
        [[NSFileManager defaultManager] setAppleStringEncoding:NSUTF8StringEncoding atURL:absoluteURL error:NULL];
    return didSave;
}

- (NSData *)dataOfType:(NSString *)typeName error:(NSError **)outError {
    NSData *data = nil;
    if ([[NSWorkspace sharedWorkspace] type:typeName conformsToType:BDSKRichTextTemplateDocumentType]) {
        NSAttributedString *attrString = [self attributedString];
        data = [attrString RTFFromRange:NSMakeRange(0, [attrString length]) documentAttributes:@{NSDocumentTypeDocumentAttribute:NSRTFTextDocumentType}];
    } else {
        data = [[self string] dataUsingEncoding:NSUTF8StringEncoding];
    }
    return data;
}

- (BOOL)readFromData:(NSData *)data ofType:(NSString *)typeName error:(NSError **)outError {
    NSAttributedString *attrString = nil;
    NSString *str = nil;
    NSRange prefixRange, suffixRange, separatorRange, itemRange;
    BOOL success = NO;
    BOOL isRichText = [[NSWorkspace sharedWorkspace] type:typeName conformsToType:BDSKRichTextTemplateDocumentType];
    
    if (isRichText != richText) {
        [self willChangeValueForKey:@"richText"];
        richText = isRichText;
        [self didChangeValueForKey:@"richText"];
    }
    
    if (isRichText) {
        attrString = [[NSAttributedString alloc] initWithData:data options:@{} documentAttributes:NULL error:NULL];
        str = [attrString string];
    } else {
        str = [[NSString alloc] initWithData:data encoding:NSUTF8StringEncoding];
    }
    
    if (getTemplateRanges(str, &prefixRange, &suffixRange, &separatorRange, &itemRange)) {
        NSArray *parsedTemplate = nil;
        NSDictionary *templateDict = nil;
        NSAttributedString *prefix = nil;
        NSAttributedString *suffix = nil;
        NSAttributedString *separator = nil;
        NSFont *font = nil;
        BOOL windowLoaded = [[[self windowControllers] firstObject] isWindowLoaded];
        
        if (isRichText) {
            font = [attrString attribute:NSFontAttributeName atIndex:NSMaxRange(prefixRange) effectiveRange:NULL] ?: [NSFont userFontOfSize:0.0];
            if (prefixRange.length > 0)
               prefix = [attrString attributedSubstringFromRange:prefixRange];
            if (suffixRange.length > 0)
                suffix = [attrString attributedSubstringFromRange:suffixRange];
            if (separatorRange.length > 0)
                separator = [attrString attributedSubstringFromRange:separatorRange];
            parsedTemplate = [BDSKTemplateParser arrayByParsingTemplateAttributedString:[attrString attributedSubstringFromRange:itemRange] isSubtemplate:NO];
            if (@available(macOS 10.14, *)) {
                if (prefix)
                    prefix = [prefix attributedStringByAddingTextColorAttribute];
                if (suffix)
                    suffix = [suffix attributedStringByAddingTextColorAttribute];
                if (separator)
                    separator = [separator attributedStringByAddingTextColorAttribute];
            }
        } else {
            NSDictionary *attrs = @{NSFontAttributeName:[NSFont userFontOfSize:0.0], NSForegroundColorAttributeName:[NSColor textColor]};
            if (prefixRange.length > 0)
                prefix = [[NSAttributedString alloc] initWithString:[str substringWithRange:prefixRange] attributes:attrs];
            if (suffixRange.length > 0)
                suffix = [[NSAttributedString alloc] initWithString:[str substringWithRange:suffixRange] attributes:attrs];
            if (separatorRange.length > 0)
                separator = [[NSAttributedString alloc] initWithString:[str substringWithRange:separatorRange] attributes:attrs];
            parsedTemplate = [BDSKTemplateParser arrayByParsingTemplateString:[str substringWithRange:itemRange] isSubtemplate:NO];
        }
        
        if ((templateDict = [self convertPubTemplate:parsedTemplate defaultFont:font])) {
            NSArray *currentTypes = [typeTemplates valueForKey:@"pubType"];
            NSArray *types = [templateDict allKeys];
            NSString *defaultType = nil;
            
            if ([types containsObject:@""]) {
                types = [types arrayByRemovingObject:@""];
                defaultType = defaultTypeForItemTemplates(templateDict);
                if ([types containsObject:defaultType] == NO)
                    types = [types arrayByAddingObject:defaultType];
            }
            
            [[self undoManager] disableUndoRegistration];
            
            suppressUpdates = YES;
            
            [typeTemplates setValue:nil forKey:@"itemTemplate"];
            [typeTemplates setValue:@NO forKey:@"included"];
            
            if ([currentTypes count] > minNumberOfTypes)
                [currentTypes enumerateObjectsWithOptions:NSEnumerationReverse usingBlock:^(NSString *type, NSUInteger i, BOOL *stop){
                    if ([types containsObject:type] == NO) {
                        NSIndexSet *indexes = [NSIndexSet indexSetWithIndex:i];
                        if (windowLoaded)
                            [self stopObservingTypeTemplate:[typeTemplates objectAtIndex:i]];
                        [self willChange:NSKeyValueChangeRemoval valuesAtIndexes:indexes forKey:@"typeTemplates"];
                        [typeTemplates removeObjectAtIndex:i];
                        [self didChange:NSKeyValueChangeRemoval valuesAtIndexes:indexes forKey:@"typeTemplates"];
                    }
                    if (i <= minNumberOfTypes)
                        *stop = YES;
                }];
            
            for (NSString *type in types) {
                NSUInteger currentIndex = [currentTypes indexOfObject:type];
                BDSKTypeTemplate *template;
                if (currentIndex == NSNotFound) {
                    currentIndex = [typeTemplates count];
                    NSIndexSet *indexes = [NSIndexSet indexSetWithIndex:currentIndex];
                    [self willChange:NSKeyValueChangeInsertion valuesAtIndexes:indexes forKey:@"typeTemplates"];
                    [typeTemplates addObject:[[BDSKTypeTemplate alloc] initWithPubType:type]];
                    [self didChange:NSKeyValueChangeInsertion valuesAtIndexes:indexes forKey:@"typeTemplates"];
                    template = [typeTemplates lastObject];
                    if (windowLoaded)
                        [self startObservingTypeTemplate:template];
                } else {
                    template = [typeTemplates objectAtIndex:currentIndex];
                }
                NSArray *itemTemplate = [templateDict objectForKey:type];
                if (itemTemplate) {
                    [template setIncluded:YES];
                    [template setItemTemplate:itemTemplate];
                } else {
                    BDSKASSERT([type isEqualToString:defaultType]);
                    [template setItemTemplate:[templateDict objectForKey:@""]];
                }
                if ([type isEqualToString:defaultType])
                    [self setDefaultTypeIndex:currentIndex];
            }
            
            [self setPrefixTemplate:prefix];
            [self setSuffixTemplate:suffix];
            [self setSeparatorTemplate:separator];
            if ([self isRichText]) {
                NSInteger traits = [[NSFontManager sharedFontManager] traitsOfFont:font];
                [self setFontName:[font familyName]];
                [self setFontSize:[font pointSize]];
                [self setBold:(traits & NSBoldFontMask) != 0];
                [self setItalic:(traits & NSItalicFontMask) != 0];
            }
            
            suppressUpdates = NO;
            
            if (windowLoaded)
                [self updateTextViews];
            
            [[self undoManager] enableUndoRegistration];
            [[self undoManager] removeAllActions];
            [self updateChangeCount:NSChangeCleared];
            
            success = YES;
        }
    }
    
    if (success == NO && outError)
        *outError = [NSError errorWithDomain:BDSKTemplateDocumentErrorDomain code:0 userInfo:@{NSLocalizedDescriptionKey:NSLocalizedString(@"Unable to open file.", @"Error description"), NSLocalizedRecoverySuggestionErrorKey:NSLocalizedString(@"This template cannot be opened by BibDesk. You should edit it manually.", @"Error description")}];
    
    return success;
}

- (id)duplicateAndReturnError:(NSError **)outError {
    [[NSDocumentController sharedDocumentController] willDuplicateTemplate:YES withEncoding:NSUTF8StringEncoding];
    return [super duplicateAndReturnError:outError];
}

- (NSPrintOperation *)printOperationWithSettings:(NSDictionary *)printSettings error:(NSError **)outError {
    return [NSPrintOperation printOperationWithAttributedString:[self attributedString] printInfo:[self printInfo] settings:printSettings];
}

- (void)updateChangeCount:(NSDocumentChangeType)change {
    [super updateChangeCount:change];
    if (change == NSChangeDone || change == NSChangeRedone)
        ++changeCount;
    else if (changeCount == NSChangeUndone)
        --changeCount;
    else if (change == NSChangeCleared)
        changeCount = 0;
}

- (void)updateChangeCountWithToken:(id)changeCountToken forSaveOperation:(NSSaveOperationType)saveOperation {
    [super updateChangeCountWithToken:changeCountToken forSaveOperation:saveOperation];
    if (saveOperation == NSSaveOperation || saveOperation == NSSaveAsOperation)
        changeCount = 0;
}

- (BOOL)undoManagerShouldUndoChange:(NSUndoManager *)sender{
    // with autosavesInPlace isDocumentEdited is unreliable, it is also false when the document is autosaved
    if ([[self class] autosavesInPlace] ? changeCount == 0 : [self isDocumentEdited] == NO) {
        NSAlert *alert = [[NSAlert alloc] init];
        [alert setMessageText:NSLocalizedString(@"Warning", @"Message in alert dialog")];
        [alert setInformativeText:NSLocalizedString(@"You are about to undo past the last point this file was saved. Do you want to do this?", @"Informative text in alert dialog")];
        [alert addButtonWithTitle:NSLocalizedString(@"Yes", @"Button title")];
        [alert addButtonWithTitle:NSLocalizedString(@"No", @"Button title")];

		NSInteger rv = [alert runModal];
		if (rv == NSAlertSecondButtonReturn)
			return NO;
	}
	return YES;
}

- (NSArray *)tokensForFields:(NSArray *)array {
    NSMutableArray *tokens = [NSMutableArray array];
    for (NSString *field in array) {
        BDSKToken *token = [fieldTokens objectForKey:field];
        if (token == nil) {
            token = [BDSKToken tokenWithName:field];
            [token setPersistent:NO];
            [fieldTokens setObject:token forKey:field];
        }
        [tokens addObject:token];
    }
    return tokens;
}

#pragma mark Accessors

- (NSUInteger)countOfSizes {
    return sizeof(BDSKDefaultFontSizes) / sizeof(CGFloat);
}

- (NSNumber *)objectInSizesAtIndex:(NSUInteger)idx {
    return [NSNumber numberWithDouble:BDSKDefaultFontSizes[idx]];
}

- (void)setPrefixTemplate:(NSAttributedString *)newPrefixTemplate {
    if (newPrefixTemplate == nil)
        newPrefixTemplate = [[NSAttributedString alloc] init];
    if ([newPrefixTemplate isEqualToAttributedString:prefixTemplate] == NO) {
        NSUndoManager *undoManager = [self undoManager];
        [[undoManager prepareWithInvocationTarget:self] setPrefixTemplate:prefixTemplate];
        [undoManager setActionNameWhenNotUndoingOrRedoing:NSLocalizedString(@"Edit Prefix", @"Undo action name")];
        prefixTemplate = [newPrefixTemplate copy];
        [self updateStrings];
    }
}

- (void)setSuffixTemplate:(NSAttributedString *)newSuffixTemplate {
    if (newSuffixTemplate == nil)
        newSuffixTemplate = [[NSAttributedString alloc] init];
    if ([newSuffixTemplate isEqualToAttributedString:suffixTemplate] == NO) {
        NSUndoManager *undoManager = [self undoManager];
        [[undoManager prepareWithInvocationTarget:self] setSuffixTemplate:suffixTemplate];
        [undoManager setActionNameWhenNotUndoingOrRedoing:NSLocalizedString(@"Edit Suffix", @"Undo action name")];
        suffixTemplate = [newSuffixTemplate copy];
        [self updateStrings];
    }
}

- (void)setSeparatorTemplate:(NSAttributedString *)newSeparatorTemplate {
    if (newSeparatorTemplate == nil)
        newSeparatorTemplate = [[NSAttributedString alloc] init];
    if ([newSeparatorTemplate isEqualToAttributedString:separatorTemplate] == NO) {
        NSUndoManager *undoManager = [self undoManager];
        [[undoManager prepareWithInvocationTarget:self] setSeparatorTemplate:separatorTemplate];
        [undoManager setActionNameWhenNotUndoingOrRedoing:NSLocalizedString(@"Edit Separator", @"Undo action name")];
        separatorTemplate = [newSeparatorTemplate copy] ;
        [self updateStrings];
    }
}

- (void)setRichText:(BOOL)newRichText {
    if (richText != newRichText) {
        richText = newRichText;
        
        NSUndoManager *undoManager = [self undoManager];
        
        [undoManager beginUndoGrouping];
        
        [self updateTextViews];
        
        [optionsViewController setShowFontOptions:richText];
        
        NSURL *fileURL = [self fileURL];
        NSString *type = newRichText ? BDSKRichTextTemplateDocumentType : BDSKTextTemplateDocumentType;
        
        if (fileURL == nil) {
            [self setFileType:type];
        } else if ([[self class] autosavesInPlace]) {
            // NSDocument will change the fileType and the file extension for us
            [self saveToURL:fileURL ofType:type forSaveOperation:NSAutosaveInPlaceOperation completionHandler:^(NSError *error){
                if (error) {
                    [self setFileURL:nil];
                    [self setFileType:type];
                    [self setDisplayName:[[fileURL lastPathComponent] stringByDeletingPathExtension]];
                }
            }];
        } else {
            [self setFileURL:nil];
            [self setFileType:type];
            [self setDisplayName:[[fileURL lastPathComponent] stringByDeletingPathExtension]];
            [[undoManager prepareWithInvocationTarget:self] setFileURL:fileURL];
        }
        
        [[undoManager prepareWithInvocationTarget:self] setRichText:NO == newRichText];
        [undoManager setActionNameWhenNotUndoingOrRedoing:newRichText ? NSLocalizedString(@"Make Rich Text", @"Undo action name") : NSLocalizedString(@"Make Plain Text", @"Undo action name")];
        [undoManager endUndoGrouping];
    }
}

- (void)setFontName:(NSString *)newFontName {
    if (fontName != newFontName) {
        NSUndoManager *undoManager = [self undoManager];
        [[undoManager prepareWithInvocationTarget:self] setFontName:fontName];
        [undoManager setActionNameWhenNotUndoingOrRedoing:NSLocalizedString(@"Change Font", @"Undo action name")];
        fontName = newFontName;
        [self updateTextViews];
    }
}

- (void)setFontSize:(CGFloat)newFontSize {
    if (fabs(fontSize - newFontSize) > 0.0) {
        NSUndoManager *undoManager = [self undoManager];
        [[undoManager prepareWithInvocationTarget:self] setFontSize:fontSize];
        [undoManager setActionNameWhenNotUndoingOrRedoing:NSLocalizedString(@"Change Font", @"Undo action name")];
        fontSize = newFontSize;
        [self updateTextViews];
    }
}

- (void)setBold:(BOOL)newBold {
    if (bold != newBold) {
        NSUndoManager *undoManager = [self undoManager];
        [(BDSKTemplateDocument *)[undoManager prepareWithInvocationTarget:self] setBold:bold];
        [undoManager setActionNameWhenNotUndoingOrRedoing:NSLocalizedString(@"Change Font", @"Undo action name")];
        bold = newBold;
        [self updateTextViews];
    }
}

- (void)setItalic:(BOOL)newItalic {
    if (italic != newItalic) {
        NSUndoManager *undoManager = [self undoManager];
        [(BDSKTemplateDocument *)[undoManager prepareWithInvocationTarget:self] setItalic:italic];
        [undoManager setActionNameWhenNotUndoingOrRedoing:NSLocalizedString(@"Change Font", @"Undo action name")];
        italic = newItalic;
        [self updateTextViews];
    }
}

- (void)setDefaultTypeIndex:(NSUInteger)newDefaultTypeIndex {
    if (defaultTypeIndex != newDefaultTypeIndex) {
        NSUndoManager *undoManager = [self undoManager];
        [[undoManager prepareWithInvocationTarget:self] setDefaultTypeIndex:defaultTypeIndex];
        [undoManager setActionNameWhenNotUndoingOrRedoing:NSLocalizedString(@"Change Default Type", @"Undo action name")];
        [[typeTemplates objectAtIndex:defaultTypeIndex] setDefaultTemplate:NO];
        defaultTypeIndex = newDefaultTypeIndex;
        [[typeTemplates objectAtIndex:defaultTypeIndex] setDefaultTemplate:YES];
        [self updateStrings];
    }
}

- (NSString *)string {
    if (string == nil) {
        NSMutableString *mutString = [NSMutableString string];
        NSPredicate *predicate = [NSPredicate predicateWithFormat:@"included = 1"];
        NSArray *includedTemplates = [typeTemplates filteredArrayUsingPredicate:predicate];
        NSString *altPrefix = @"";
        BOOL isSimple = [includedTemplates count] == 0 ||
            ([includedTemplates count] == 1 && [typeTemplates objectAtIndex:defaultTypeIndex] == [includedTemplates lastObject]);
        
        if ([prefixTemplate length]) {
            [mutString appendString:[prefixTemplate string]];
        }
        [mutString appendString:@"<$publications>\n"];
        if (isSimple) {
            [mutString appendString:[[typeTemplates objectAtIndex:defaultTypeIndex] string]];
        } else {
            for (BDSKTypeTemplate *template in includedTemplates) {
                [mutString appendFormat:@"<%@$pubType=%@?>\n", altPrefix, [template pubType]];
                [mutString appendString:[template string]];
                altPrefix = @"?";
            }
            [mutString appendString:@"<?$pubType?>\n"];
            [mutString appendString:[[typeTemplates objectAtIndex:defaultTypeIndex] string]];
            [mutString appendString:@"</$pubType?>\n"];
        }
        if ([separatorTemplate length]) {
            [mutString appendString:@"<?$publications>\n"];
            [mutString appendString:[separatorTemplate string]];
        }
        [mutString appendString:@"</$publications>\n"];
        if ([suffixTemplate length]) {
            [mutString appendString:[suffixTemplate string]];
        }
        string = [mutString copy];
    }
    return string;
}

- (NSAttributedString *)attributedString {
    if (attributedString == nil) {
        
        if ([self isRichText]) {
            NSPredicate *predicate = [NSPredicate predicateWithFormat:@"included = 1"];
            NSArray *includedTemplates = [typeTemplates filteredArrayUsingPredicate:predicate];
            NSString *altPrefix = @"";
            BOOL isSimple = [includedTemplates count] == 0 ||
                ([includedTemplates count] == 1 && [typeTemplates objectAtIndex:defaultTypeIndex] == [includedTemplates lastObject]);
            NSFont *font = [NSFont fontWithName:fontName size:fontSize];
            NSDictionary *attrs;
            NSMutableAttributedString *attrString = [[NSMutableAttributedString alloc] init];
            
            if (bold)
                font = [[NSFontManager sharedFontManager] convertFont:font toHaveTrait:NSBoldFontMask];
            if (italic)
                font = [[NSFontManager sharedFontManager] convertFont:font toHaveTrait:NSItalicFontMask];
            if (@available(macOS 10.14, *))
                attrs = @{NSFontAttributeName:font, NSForegroundColorAttributeName:[NSColor textColor]};
            else
                attrs = @{NSFontAttributeName:font};

            if ([prefixTemplate length]) {
                [attrString appendAttributedString:prefixTemplate];
            }
            [attrString appendAttributedString:[[NSAttributedString alloc] initWithString:@"<$publications>\n" attributes:attrs]];
            if (isSimple) {
                [attrString appendAttributedString:[[typeTemplates objectAtIndex:defaultTypeIndex] attributedStringWithDefaultAttributes:attrs]];
            } else {
                for (BDSKTypeTemplate *template in includedTemplates) {
                    NSString *s = [NSString stringWithFormat:@"<%@$pubType=%@?>\n", altPrefix, [template pubType]];
                    [attrString appendAttributedString:[[NSAttributedString alloc] initWithString:s attributes:attrs]];
                    [attrString appendAttributedString:[template attributedStringWithDefaultAttributes:attrs]];
                    altPrefix = @"?";
                }
                [attrString appendAttributedString:[[NSAttributedString alloc] initWithString:@"<?$pubType?>\n" attributes:attrs]];
                [attrString appendAttributedString:[[typeTemplates objectAtIndex:defaultTypeIndex] attributedStringWithDefaultAttributes:attrs]];
                [attrString appendAttributedString:[[NSAttributedString alloc] initWithString:@"</$pubType?>\n" attributes:attrs]];
            }
            if ([separatorTemplate length]) {
                [attrString appendAttributedString:[[NSAttributedString alloc] initWithString:@"<?$publications>\n" attributes:attrs]];
                [attrString appendAttributedString:separatorTemplate];
            }
            [attrString appendAttributedString:[[NSAttributedString alloc] initWithString:@"</$publications>\n" attributes:attrs]];
            if ([suffixTemplate length]) {
                [attrString appendAttributedString:suffixTemplate];
            }
            [attrString fixAttributesInRange:NSMakeRange(0, [attrString length])];
            attributedString = [attrString copy];
        } else {
            NSDictionary *attrs;
            if (@available(macOS 10.14, *))
                attrs = @{NSFontAttributeName:[NSFont userFontOfSize:0.0], NSForegroundColorAttributeName:[NSColor textColor]};
            else
                attrs = @{NSFontAttributeName:[NSFont userFontOfSize:0.0]};
            attributedString = [[NSAttributedString alloc] initWithString:[self string] attributes:attrs];
        }
    }
    return attributedString;
}

#pragma mark Actions

- (IBAction)newWindowForTab:(id)sender {
    [[NSDocumentController sharedDocumentController] newTemplateWindowForTab:sender];
}

- (IBAction)addField:(id)sender {
    NSArray *allFields = [[BDSKTypeManager sharedManager] allFieldNamesIncluding:nil excluding:nil];
    BDSKFieldSheetController *addFieldController = [BDSKFieldSheetController fieldSheetControllerWithChoosableFields:allFields
                                                                             label:NSLocalizedString(@"Field:", @"Label for adding a field for a template")];
	[addFieldController beginSheetModalForWindow:[self windowForSheet] completionHandler:^(NSModalResponse result){
        NSString *newField = [addFieldController chosenField];
        if (result == NSModalResponseOK && [NSString isEmptyString:newField] == NO) {
            NSArray *tokens = [defaultTokenField objectValue] ?: @[];
            if ([[tokens valueForKey:@"name"] containsObject:newField] == NO)
                [defaultTokenField setObjectValue:[tokens arrayByAddingObjectsFromArray:[self tokensForFields:@[newField]]]];
        }
    }];
}

- (BOOL)validateUserInterfaceItem:(id <NSValidatedUserInterfaceItem>)anItem {
    if ([anItem action] == @selector(saveDocument:))
        return YES;
    else
        return [super validateUserInterfaceItem:anItem];
}

#pragma mark Setup and Update

static inline BOOL attributedStringHasOtherFont(NSAttributedString *attrString, NSFont *font) {
    NSRange range = NSMakeRange(0, [attrString length]);
    if (range.length == 0)
        return NO;
    __block BOOL hasOtherFont = NO;
    [attrString enumerateAttribute:NSFontAttributeName inRange:range options:0 usingBlock:^(NSFont *aFont, NSRange aRange, BOOL *stop){
        if (fabs([font pointSize] - [aFont pointSize]) > 0.0 || [[font fontName] isEqualToString:[aFont fontName]] == NO)
            *stop = hasOtherFont = YES;
    }];
    return hasOtherFont;
}

- (NSAttributedString *)attributedString:(NSAttributedString *)attrString forTextView:(NSTextView *)textView withFontIfDifferent:(NSFont *)font {
    BOOL hasOtherFont = attributedStringHasOtherFont(attrString, font);
    if (editingTextView == textView) {
        attrString = [textView attributedString];
        hasOtherFont = hasOtherFont || attributedStringHasOtherFont(attrString, font);
    }
    if (hasOtherFont == NO)
        return nil;
    NSMutableAttributedString *mutableAttrString = [attrString mutableCopy];
    NSRange range = NSMakeRange(0, [attrString length]);
    [mutableAttrString addAttribute:NSFontAttributeName value:font range:range];
    [mutableAttrString fixAttributesInRange:range];
    return mutableAttrString;
}

- (void)updateTextViews {
    if (suppressUpdates || prefixTemplateTextView == nil)
        return;
    BOOL changeRichText = [self isRichText] != [prefixTemplateTextView isRichText];
    if (changeRichText) {
        [prefixTemplateTextView setRichText:[self isRichText]];
        [prefixTemplateTextView setUsesFontPanel:[self isRichText]];
        [separatorTemplateTextView setRichText:[self isRichText]];
        [separatorTemplateTextView setUsesFontPanel:[self isRichText]];
        [suffixTemplateTextView setRichText:[self isRichText]];
        [suffixTemplateTextView setUsesFontPanel:[self isRichText]];
    }
    if ([self isRichText]) {
        NSFont *font = [NSFont fontWithName:[self fontName] size:[self fontSize]];
        if ([self isBold])
            font = [[NSFontManager sharedFontManager] convertFont:font toHaveTrait:NSBoldFontMask];
        if ([self isItalic])
            font = [[NSFontManager sharedFontManager] convertFont:font toHaveTrait:NSItalicFontMask];
        if ([[prefixTemplateTextView string] length] == 0)
            [prefixTemplateTextView setFont:font];
        if ([[separatorTemplateTextView string] length] == 0)
            [separatorTemplateTextView setFont:font];
        if ([[suffixTemplateTextView string] length] == 0)
            [suffixTemplateTextView setFont:font];
    } else {
        NSFont *font = [NSFont userFontOfSize:0.0];
        if (changeRichText) {
            NSAttributedString *attrString;
            suppressUpdates = YES;
            if ((attrString = [self attributedString:prefixTemplate forTextView:prefixTemplateTextView withFontIfDifferent:font]))
                [self setPrefixTemplate:attrString];
            if ((attrString = [self attributedString:separatorTemplate forTextView:separatorTemplateTextView withFontIfDifferent:font]))
                [self setSeparatorTemplate:attrString];
            if ((attrString = [self attributedString:suffixTemplate forTextView:suffixTemplateTextView withFontIfDifferent:font]))
                [self setSuffixTemplate:attrString];
            suppressUpdates = NO;
        }
        [prefixTemplateTextView setFont:font];
        [separatorTemplateTextView setFont:font];
        [suffixTemplateTextView setFont:font];
    }
    [self updateStrings];
}

- (void)updateStrings {
    if (suppressUpdates)
        return;
    [self willChangeValueForKey:@"string"];
    string = nil;
    [self didChangeValueForKey:@"string"];
    [self willChangeValueForKey:@"attributedString"];
    attributedString = nil;
    [self didChangeValueForKey:@"attributedString"];
}

- (void)updateRepositoryTokens {
    BDSKTypeTemplate *typeTemplate = [[templateArrayController selectedObjects] firstObject];
    NSArray *requiredTokens = [typeTemplate requiredTokens];
    NSArray *optionalTokens = [typeTemplate optionalTokens];
    if (requiredTokens == nil) {
        BDSKTypeManager *tm = [BDSKTypeManager sharedManager];
        requiredTokens = [self tokensForFields:[tm requiredFieldsForType:[typeTemplate pubType]]];
        optionalTokens = [self tokensForFields:[tm optionalFieldsForType:[typeTemplate pubType]]];
        [typeTemplate setRequiredTokens:requiredTokens];
        [typeTemplate setOptionalTokens:optionalTokens];
    }
    [requiredTokenField setObjectValue:requiredTokens];
    [optionalTokenField setObjectValue:optionalTokens];
}

#pragma mark KVO and Undo

- (void)startObservingTypeTemplate:(BDSKTypeTemplate *)template {
    [template addObserver:self forKeyPath:@"itemTemplate" options:NSKeyValueObservingOptionOld context:&BDSKTypeTemplateObservationContext];
    [template addObserver:self forKeyPath:@"included" options:NSKeyValueObservingOptionOld context:&BDSKTypeTemplateObservationContext];
    [self startObservingTokens:[template itemTemplate]];
}

- (void)stopObservingTypeTemplate:(BDSKTypeTemplate *)template {
    [template removeObserver:self forKeyPath:@"itemTemplate" context:&BDSKTypeTemplateObservationContext];
    [template removeObserver:self forKeyPath:@"included" context:&BDSKTypeTemplateObservationContext];
    [self stopObservingTokens:[template itemTemplate]];
}

- (void)startObservingTokens:(NSArray *)tokens {
    for (id token in tokens) {
        if ([token isKindOfClass:[BDSKToken class]]) {
            for (NSString *key in [token keysForValuesToObserveForUndo])
                [token addObserver:self forKeyPath:key options:NSKeyValueObservingOptionOld context:&BDSKTokenPropertiesObservationContext];
        }
    }
}

- (void)stopObservingTokens:(NSArray *)tokens {
    for (id token in tokens) {
        if ([token isKindOfClass:[BDSKToken class]]) {
            for (NSString *key in [token keysForValuesToObserveForUndo])
                [token removeObserver:self forKeyPath:key context:&BDSKTokenPropertiesObservationContext];
        }
    }
}

- (void)observeValueForKeyPath:(NSString *)keyPath ofObject:(id)object change:(NSDictionary *)change context:(void *)context {
    if (context == &BDSKTypeTemplateObservationContext) {
        
        BDSKTypeTemplate *template = (BDSKTypeTemplate *)object;
        id oldValue = [change objectForKey:NSKeyValueChangeOldKey];
        if ([oldValue isEqual:[NSNull null]]) oldValue = nil;
        
        if ([keyPath isEqualToString:@"itemTemplate"]) {
            NSArray *newValue = [template itemTemplate];
            
            [self stopObservingTokens:oldValue];
            [self startObservingTokens:newValue];
            
            BDSKToken *token = [optionsViewController representedObject];
            if ([token isPersistent] && template == [[templateArrayController selectedObjects] firstObject] && [newValue indexOfObjectIdenticalTo:token] == NSNotFound)
                [optionsViewController setRepresentedObject:nil];
            
            NSUndoManager *undoManager = [self undoManager];
            [[undoManager prepareWithInvocationTarget:template] setItemTemplate:oldValue];
            [undoManager setActionNameWhenNotUndoingOrRedoing:NSLocalizedString(@"Edit Item Template", @"Undo action name")];
        } else if ([keyPath isEqualToString:@"included"]) {
            NSUndoManager *undoManager = [self undoManager];
            [[undoManager prepareWithInvocationTarget:template] setIncluded:[oldValue boolValue]];
            [undoManager setActionNameWhenNotUndoingOrRedoing:NSLocalizedString(@"Change Inclusion", @"Undo action name")];
        }

        [self updateStrings];
        
    } else if (context == &BDSKTokenPropertiesObservationContext) {
        
        BDSKToken *token = (BDSKToken *)object;
        id oldValue = [change objectForKey:NSKeyValueChangeOldKey];
        if ([oldValue isEqual:[NSNull null]]) oldValue = nil;
        
        NSUndoManager *undoManager = [self undoManager];
        [[undoManager prepareWithInvocationTarget:token] setValue:oldValue forKey:keyPath];
        [undoManager setActionNameWhenNotUndoingOrRedoing:NSLocalizedString(@"Edit Option", @"Undo action name")];
        
        [self updateStrings];
        if ([token isKindOfClass:[BDSKTextToken class]] && [keyPath isEqualToString:@"name"]) {
            NSArray *currentItemTemplate = [itemTemplateTokenField objectValue];
            NSUInteger idx = [currentItemTemplate indexOfObjectIdenticalTo:token];
            if (idx != NSNotFound) {
                NSMutableArray *mutableItemTemplate = [currentItemTemplate mutableCopy];
                NSArray *selRanges = [(NSTextView *)[itemTemplateTokenField currentEditor] selectedRanges];
                [mutableItemTemplate removeObjectAtIndex:idx];
                [itemTemplateTokenField setObjectValue:mutableItemTemplate];
                [mutableItemTemplate insertObject:token atIndex:idx];
                [itemTemplateTokenField setObjectValue:mutableItemTemplate];
                if (selRanges)
                    [(NSTextView *)[itemTemplateTokenField currentEditor] setSelectedRanges:selRanges];
            }
        }
        
    } else if (context == &BDSKRichTextTokenObservationContext) {
        
        NSArray *tokens = [[specialTokenField objectValue] copy];
        [specialTokenField setObjectValue:@[]];
        [specialTokenField setObjectValue:tokens];
        
    } else {
        [super observeValueForKeyPath:keyPath ofObject:object change:change context:context];
    }
}

#pragma mark NSWindow delegate

- (void)windowWillClose:(NSNotification *)notification {
    for (BDSKTypeTemplate *template in typeTemplates)
        [self stopObservingTypeTemplate:template];
    [[fieldTokens objectForKey:BDSKRichTextString] removeObserver:self forKeyPath:@"name" context:&BDSKRichTextTokenObservationContext];
    // we need to unbind the binding to self of the File's Owner
    [ownerController unbind:NSContentObjectBinding];
    // unbind: does not reset the content
    [ownerController setContent:nil];
    [tableView setTypeSelectHelper:nil];
}

#pragma mark NSTextView delegate

- (void)textDidBeginEditing:(NSNotification *)notification {
    editingTextView = [notification object];
}

- (void)textDidEndEditing:(NSNotification *)notification {
    editingTextView = nil;
    [textViewUndoManager removeAllActions];
}

- (NSUndoManager *)undoManagerForTextView:(NSTextView *)aTextView {
    if (textViewUndoManager == nil)
        textViewUndoManager = [[BDSKTextUndoManager alloc] initWithNextUndoManager:[self undoManager]];
    return textViewUndoManager;
}

#pragma mark NSTokenField delegate

// implement pasteboard delegate methods as a workaround for not doing the string->token transformation of tokenField:representedObjectForEditingString: (apparently needed for drag-and-drop on post-10.4 systems)
- (BOOL)tokenField:(NSTokenField *)tokenField writeRepresentedObjects:(NSArray *)objects toPasteboard:(NSPasteboard *)pboard {
    NSMutableString *str = [NSMutableString string];
    
    for (id object in objects)
        [str appendString:[self tokenField:tokenField displayStringForRepresentedObject:object]];
    
    NSData *data = [NSKeyedArchiver archivedDataWithRootObject:objects requiringSecureCoding:YES error:NULL];
    
    NSPasteboardItem *item = [[NSPasteboardItem alloc] init];
    [item setData:data forType:BDSKPasteboardTypeTemplateTokens];
    [item setString:str forType:NSPasteboardTypeString];
    [pboard clearContents];
    [pboard writeObjects:@[item]];
    
    return nil != data;
}

- (NSArray *)tokenField:(NSTokenField *)tokenField readFromPasteboard:(NSPasteboard *)pboard {
    if (tokenField == itemTemplateTokenField) {
        NSData *data = [pboard dataForType:BDSKPasteboardTypeTemplateTokens];
        if (data) {
            NSArray *tokens = [NSKeyedUnarchiver unarchivedObjectOfClasses:[NSSet setWithObjects:[NSArray class], [BDSKToken class], [NSString class], nil] fromData:data error:NULL];
            if ([tokens count] == 1 && [[tokens firstObject] isKindOfClass:[BDSKToken class]])
                dispatch_async(dispatch_get_main_queue(), ^{
                    NSArray *value = [tokenField objectValue];
                    NSUInteger idx = [value indexOfObjectIdenticalTo:[tokens firstObject]];
                    if (idx != NSNotFound && ([tokenField currentEditor] || [[tokenField window] makeFirstResponder:tokenField])) {
                        NSRange range = NSMakeRange(idx, 1);
                        while (idx-- > 0) {
                            id token = [value objectAtIndex:idx];
                            if ([token isKindOfClass:[NSString class]])
                                range.location += [token length] - 1;
                        }
                        [[tokenField currentEditor] setSelectedRange:range];
                    }
                });
            return tokens;
        } else {
            NSArray *strings = [pboard readObjectsForClasses:@[[NSString class]] options:@{}];
            if ([strings count] > 0)
                return strings;
        }
    }
    return nil;
}

- (NSString *)tokenField:(NSTokenField *)tokenField displayStringForRepresentedObject:(id)representedObject {
    if ([representedObject isKindOfClass:[BDSKToken class]])
        return [representedObject name];
    else if ([representedObject isKindOfClass:[NSString class]])
        return representedObject;
    return @"";
}

- (NSString *)tokenField:(NSTokenField *)tokenField editingStringForRepresentedObject:(id)representedObject {
    return nil;
}

- (id)tokenField:(NSTokenField *)tokenField representedObjectForEditingString:(NSString *)editingString {
    return editingString;
}

- (NSTokenStyle)tokenField:(NSTokenField *)tokenField styleForRepresentedObject:(id)representedObject {
    if ([representedObject isKindOfClass:[BDSKTextToken class]])
        return NSTokenStyleSquared;
    else if ([representedObject isKindOfClass:[BDSKToken class]])
        return NSTokenStyleRounded;
    else if ([representedObject isKindOfClass:[NSString class]])
        return NSTokenStyleNone;
    return NSTokenStyleRounded;
}

- (BOOL)tokenField:(NSTokenField *)tokenField hasMenuForRepresentedObject:(id)representedObject {
    return [representedObject isKindOfClass:[BDSKToken class]] && [representedObject isKindOfClass:[BDSKTextToken class]] == NO;
}

- (NSMenu *)tokenField:(NSTokenField *)tokenField menuForRepresentedObject:(id)representedObject {
    if ([representedObject isKindOfClass:[BDSKToken class]]) {
        NSMenu *menu = [[NSMenu alloc] init];
        for (NSString *option in [(BDSKToken *)representedObject keyOptions])
            [menu addItem:[optionsViewController menuItemForOption:option token:representedObject]];
        return menu;
    }
    return nil;
}

- (void)handleDidChangeSelectionNotification:(NSNotification *)notification {
    NSTextView *textView = (NSTextView *)[[[notification userInfo] objectForKey:@"NSTokenField"] currentEditor];
    
    // we shouldn't remove the selectedToken when the focus turns to a text field
    // also, hovering a token in a non-focused NSTokenField reports a (0,0) selectionRange
    if (textView && [[textView window] firstResponder] == textView) {
        BDSKToken *token = nil;
        NSArray *selRanges = [textView selectedRanges];
        
        if ([selRanges count] == 1) {
            NSRange range = [[selRanges lastObject] rangeValue];
            
            if (range.length == 1) {
                id attachmentCell = [[[textView textStorage] attribute:NSAttachmentAttributeName atIndex:range.location effectiveRange:NULL] attachmentCell];
                if (attachmentCell && [attachmentCell respondsToSelector:@selector(representedObject)]) {
                    token = [attachmentCell representedObject];
                    if (token && [token isKindOfClass:[BDSKToken class]] == NO)
                        token = nil;
                }
            }
        }
        [optionsViewController setRepresentedObject:token];
    }
}

- (void)tokenField:(NSTokenField *)tokenField textViewDidChangeSelection:(NSTextView *)textView {
    NSNotification *note = [NSNotification notificationWithName:BDSKTokenFieldDidChangeSelectionNotification object:self userInfo:@{@"NSTokenField":tokenField}];
    [[NSNotificationQueue defaultQueue] enqueueNotification:note postingStyle:NSPostASAP coalesceMask:NSNotificationCoalescingOnName forModes:nil];
}

#pragma mark NSTableView delegate and dataSource

- (void)tableViewSelectionDidChange:(NSNotification *)notification {
    [self updateRepositoryTokens];
    BDSKToken *token = [optionsViewController representedObject];
    if (token == nil)
        return;
    if ([token isPersistent] == NO) {
        for (NSTokenField *tokenField in @[specialTokenField, defaultTokenField, requiredTokenField, optionalTokenField]) {
            if ([[tokenField objectValue] ?: @[] indexOfObjectIdenticalTo:token] != NSNotFound)
                return;
        }
    }
    [optionsViewController setRepresentedObject:nil];
}

- (NSInteger)numberOfRowsInTableView:(NSTableView *)tv{ return 0; }

- (id)tableView:(NSTableView *)tv objectValueForTableColumn:(NSTableColumn *)tableColumn row:(NSInteger)row { return nil; }

- (id<NSPasteboardWriting>)tableView:(NSTableView *)tv pasteboardWriterForRow:(NSInteger)row {
    NSPasteboardItem *item = [[NSPasteboardItem alloc] init];
    [item setPropertyList:[NSNumber numberWithInteger:row] forType:BDSKPasteboardTypeTemplateRow];
    return item;
}

- (NSDragOperation)tableView:(NSTableView*)tv validateDrop:(id <NSDraggingInfo>)info proposedRow:(NSInteger)row proposedDropOperation:(NSTableViewDropOperation)op {
    NSPasteboard *pboard = [info draggingPasteboard];
    BOOL canRead = [pboard canReadItemWithDataConformingToTypes:@[BDSKPasteboardTypeTemplateRow]];
    
    if (op == NSTableViewDropAbove)
        [tv setDropRow:row == -1 ? 0 : row dropOperation:NSTableViewDropOn];
    
    return canRead ? NSDragOperationCopy : NSDragOperationNone;
}

- (BOOL)tableView:(NSTableView*)tv acceptDrop:(id <NSDraggingInfo>)info row:(NSInteger)row dropOperation:(NSTableViewDropOperation)op{
    NSPasteboard *pboard = [info draggingPasteboard];
    NSString *type = [pboard availableTypeFromArray:@[BDSKPasteboardTypeTemplateRow]];
    
    if (type) {
        NSNumber *rowNumber = [pboard propertyListForType:BDSKPasteboardTypeTemplateRow];
        if (rowNumber) {
            BDSKTypeTemplate *sourceTemplate = [typeTemplates objectAtIndex:[rowNumber integerValue]];
            BDSKTypeTemplate *targetTemplate = [typeTemplates objectAtIndex:row];
            [targetTemplate setItemTemplate:[[NSArray alloc] initWithArray:[sourceTemplate itemTemplate] copyItems:YES]];
            return YES;
        }
    }
    return NO;
}

- (NSView *)tableView:(NSTableView *)tv viewForTableColumn:(NSTableColumn *)tableColumn row:(NSInteger)row {
    return [tv makeViewWithIdentifier:[tableColumn identifier] owner:self];
}

- (BOOL)tableViewCanPasteFromPasteboard:(NSTableView *)tv {
    return [tv numberOfSelectedRows] > 0 && [[NSPasteboard generalPasteboard] canReadItemWithDataConformingToTypes:@[BDSKPasteboardTypeTemplateRow]];
}

- (void)tableView:(NSTableView *)tv pasteFromPasteboard:(NSPasteboard *)pboard {
    NSInteger row = [tv selectedRow];
    NSNumber *rowNumber = [pboard propertyListForType:BDSKPasteboardTypeTemplateRow];
    if (row != -1 && rowNumber && row != [rowNumber integerValue]) {
        BDSKTypeTemplate *sourceTemplate = [typeTemplates objectAtIndex:[rowNumber integerValue]];
        BDSKTypeTemplate *targetTemplate = [typeTemplates objectAtIndex:row];
        [targetTemplate setItemTemplate:[[NSArray alloc] initWithArray:[sourceTemplate itemTemplate] copyItems:YES]];
    }
}

- (NSArray *)tableView:(NSTableView *)tv typeSelectHelperSelectionStrings:(BDSKTypeSelectHelper *)aTypeSelectHelper {
    return [[self typeTemplates] valueForKey:@"pubType"];
}

- (void)tableViewInsertNewline:(NSTableView *)tv {
    BDSKTypeTemplate *selTemplate = [typeTemplates objectAtIndex:[tableView selectedRow]];
    [selTemplate setIncluded:[selTemplate isIncluded] == NO];
}

#pragma mark Reading

- (NSDictionary *)templateOptionKeys {
    if (templateOptionKeys == nil) {
        NSMutableDictionary *tmpDict = [NSMutableDictionary dictionary];
        [[optionsViewController templateOptions] enumerateKeysAndObjectsUsingBlock:^(NSString *option, NSArray *array, BOOL *stop){
            if ([option isEqualToString:@"fonts"]) return;
            NSMutableSet *set = [NSMutableSet setWithArray:[array valueForKey:@"key"]];
            [set removeObject:@"<None>"];
            [tmpDict setObject:set forKey:option];
        }];
        templateOptionKeys = [tmpDict copy];
    }
    return templateOptionKeys;
}

- (void)setFont:(NSFont *)font ofToken:(BDSKToken *)token defaultFont:(NSFont *)defaultFont{
    if ([font isEqual:defaultFont] == NO) {
        NSInteger defaultTraits = [[NSFontManager sharedFontManager] traitsOfFont:defaultFont];
        NSInteger traits = [[NSFontManager sharedFontManager] traitsOfFont:font];
        BOOL isBold = (traits & NSBoldFontMask) != 0;
        BOOL isItalic = (traits & NSItalicFontMask) != 0;
        
        if ([[font familyName] isEqualToString:[defaultFont familyName]] == NO)
            [token setFontName:[font familyName]];
        if (fabs([font pointSize] - [defaultFont pointSize]) > 0.0)
            [token setFontSize:[font pointSize]];
        if (isBold != ((defaultTraits & NSBoldFontMask) != 0))
            [token setBold:isBold];
        if (isItalic != ((defaultTraits & NSItalicFontMask) != 0))
            [token setItalic:isItalic];
    }
}

- (NSArray *)tokensForTextTag:(BDSKTemplateTag *)tag allowText:(BOOL)allowText defaultFont:(NSFont *)defaultFont {
    NSMutableArray *tokens = [NSMutableArray array];
    if (defaultFont) {
        NSAttributedString *text = [(BDSKRichTextTemplateTag *)tag attributedText];
        NSString *textString = [text string];
        [text enumerateAttribute:NSFontAttributeName inRange:NSMakeRange(0, [text length]) options:0 usingBlock:^(id font, NSRange range, BOOL *stop){
            id token = [textString substringWithRange:range];
            if (allowText == NO || (font && [font isEqual:defaultFont] == NO)) {
                token = [[BDSKTextToken alloc] initWithName:token];
                [self setFont:font ofToken:token defaultFont:defaultFont];
            }
            [tokens addObject:token];
        }];
    } else if (allowText) {
        [tokens addObject:[(BDSKTextTemplateTag *)tag text]];
    } else {
        [tokens addObject:[[BDSKTextToken alloc] initWithName:[(BDSKTextTemplateTag *)tag text]]];
    }
    return tokens;
}

- (id)tokenForValueTag:(BDSKValueTemplateTag *)tag defaultFont:(NSFont *)defaultFont {
    NSArray *keys = [[tag keyPath] componentsSeparatedByString:@"."];
    NSString *key =  [keys firstObject];
    BDSKToken *token = nil;

    if ([key isEqualToString:@"fields"] || [key isEqualToString:@"urls"] || [key isEqualToString:@"persons"]) {
        if ([keys count] > 1) {
            token = [BDSKToken tokenWithName:[keys objectAtIndex:1]];
            keys = [keys subarrayWithRange:NSMakeRange(2, [keys count] - 2)];
        }
    } else if (key) {
        token = [BDSKToken tokenWithKey:key];
        keys = [keys subarrayWithRange:NSMakeRange(1, [keys count] - 1)];
    }
    
    if (token == nil || [token setKeys:keys forOptions:[self templateOptionKeys]] == NO)
        return nil;
    
    if (defaultFont) {
        NSFont *font = [[(BDSKRichValueTemplateTag *)tag attributes] objectForKey:NSFontAttributeName];
        [self setFont:font ofToken:token defaultFont:defaultFont];
    }
    
    return token;
}

- (id)tokenForConditionTag:(BDSKConditionTemplateTag *)tag defaultFont:(NSFont *)defaultFont {
    NSInteger count = [tag countOfSubtemplates];
    if ([(BDSKConditionTemplateTag *)tag matchType] != BDSKTemplateTagMatchNonEmpty || count > 2)
        return nil;
    
    NSArray *nonemptyTemplate = [tag objectInSubtemplatesAtIndex:0];
    NSArray *emptyTemplate = count > 1 ? [tag objectInSubtemplatesAtIndex:1] : nil;
    id token = nil;
    count = [nonemptyTemplate count];
    
    if (count == 1 && [(BDSKTemplateTag *)[nonemptyTemplate lastObject] type] == BDSKTemplateTagText) {
        NSArray *keys = [[tag keyPath] componentsSeparatedByString:@"."];
        NSArray *tokens;
        if ([keys count] != 2 || [[keys objectAtIndex:0] isEqualToString:@"fields"] == NO)
            return nil;
        if ((tokens = [self tokensForTextTag:[nonemptyTemplate lastObject] allowText:NO defaultFont:defaultFont])) {
            if ([tokens count] == 1) {
                token = [tokens lastObject];
                [token setField:[keys lastObject]];
                if ([emptyTemplate count] == 1) {
                    id textTag = [emptyTemplate lastObject];
                    if ([(BDSKTemplateTag *)textTag type] != BDSKTemplateTagText)
                        return nil;
                    [token setAltText:defaultFont ? [[(BDSKRichTextTemplateTag *)textTag attributedText] string] : [(BDSKTextTemplateTag *)textTag text]];
                } else if ([emptyTemplate count] > 1) return nil;
            } else return nil;
        } else return nil;
    } else if ([emptyTemplate count] == 0 && count < 4) {
        NSInteger i = 0;
        BDSKTemplateTag *subtag = [nonemptyTemplate objectAtIndex:i];
        NSString *prefix = nil, *suffix = nil;
        
        if ([subtag type] == BDSKTemplateTagText) {
            prefix = defaultFont ? [[(BDSKRichTextTemplateTag *)subtag attributedText] string] : [(BDSKTextTemplateTag *)subtag text];
            subtag = ++i < count ? [nonemptyTemplate objectAtIndex:i] : nil;
        }
        if ([subtag type] == BDSKTemplateTagValue && (token = [self tokenForValueTag:(BDSKValueTemplateTag *)subtag defaultFont:defaultFont])) {
            if ([[(BDSKValueTemplateTag *)subtag keyPath] isEqualToString:[tag keyPath]] == NO && [[NSString stringWithFormat:@"fields.%@", [token name]] isEqualToString:[tag keyPath]] == NO && [[(BDSKValueTagToken *)token key] isEqualToString:[tag keyPath]] == NO)
                return nil;
            subtag = ++i < count ? [nonemptyTemplate objectAtIndex:i] : nil;
        } else return nil;
        if (subtag) {
            if ([subtag type] == BDSKTemplateTagText && ++i == count) {
                suffix = defaultFont ? [[(BDSKRichTextTemplateTag *)subtag attributedText] string] : [(BDSKTextTemplateTag *)subtag text];
            } else return nil;
        }
        // we should never get a number tag token, as its value would never be empty
        if ([token isKindOfClass:[BDSKValueTagToken class]] == NO && (prefix || suffix))
            return nil;
        if (prefix)
            [token setPrefix:prefix];
        if (suffix)
            [token setSuffix:suffix];
    } else return nil;
    
    return token;
}

- (NSArray *)convertItemTemplate:(NSArray *)templateArray defaultFont:(NSFont *)defaultFont {
    NSMutableArray *result = [NSMutableArray array];
    id token;
    
    for (BDSKTemplateTag *tag in templateArray) {
        switch ([(BDSKTemplateTag *)tag type]) {
            case BDSKTemplateTagText:
                if ((token = [self tokensForTextTag:tag allowText:YES defaultFont:defaultFont]))
                    [result addObjectsFromArray:token];
                else return nil;
                break;
            case BDSKTemplateTagValue:
                if ((token = [self tokenForValueTag:(BDSKValueTemplateTag *)tag defaultFont:defaultFont]))
                    [result addObject:token];
                else return nil;
                break;
            case BDSKTemplateTagCondition:
                if ((token = [self tokenForConditionTag:(BDSKConditionTemplateTag *)tag defaultFont:defaultFont]))
                    [result addObject:token];
                else return nil;
                break;
            default:
                return nil;
        }
    }
    
    return result;
}

- (NSDictionary *)convertPubTemplate:(NSArray *)templateArray defaultFont:(NSFont *)defaultFont {
    NSMutableDictionary *result = [NSMutableDictionary dictionary];
    NSArray *itemTemplate;
    BDSKConditionTemplateTag *tag = [templateArray count] == 1 ? [templateArray firstObject] : nil;
    
    if ([tag type] == BDSKTemplateTagCondition && [[tag keyPath] isEqualToString:@"pubType"]) {
        if ([tag matchType] != BDSKTemplateTagMatchEqual)
            return nil;
        
        NSArray *matchStrings = [tag matchStrings];
        NSUInteger i = 0, keyCount = [matchStrings count], count = [tag countOfSubtemplates];
        
        for (i = 0; i < count; i++) {
            if ((itemTemplate = [self convertItemTemplate:[tag objectInSubtemplatesAtIndex:i] defaultFont:defaultFont]))
                [result setObject:itemTemplate forKey:i < keyCount ? [(NSString *)[matchStrings objectAtIndex:i] entryType] : @""];
            else return nil;
        }
    } else if ((itemTemplate = [self convertItemTemplate:templateArray defaultFont:defaultFont])) {
        [result setObject:itemTemplate forKey:@""];
    } else {
        return nil;
    }
    
    return result;
}

@end

#pragma mark -

@interface NSTokenField (Private)
- (NSRange)textView:(NSTextView *)aTextView willChangeSelectionFromCharacterRange:(NSRange)oldSelectedCharRange toCharacterRange:(NSRange)newSelectedCharRange;
- (void)textViewDidChangeSelection:(NSNotification *)notification;
@end

@implementation BDSKTokenField

@dynamic delegate;

- (NSRange)textView:(NSTextView *)aTextView willChangeSelectionFromCharacterRange:(NSRange)oldSelectedCharRange toCharacterRange:(NSRange)newSelectedCharRange {
    if ([[BDSKTokenField superclass] instancesRespondToSelector:_cmd])
        newSelectedCharRange = [super textView:aTextView willChangeSelectionFromCharacterRange:oldSelectedCharRange toCharacterRange:newSelectedCharRange];
    if ([self isEditable] == NO && newSelectedCharRange.length > 1)
        newSelectedCharRange.length = 1;
    return newSelectedCharRange;
}

- (void)textViewDidChangeSelection:(NSNotification *)notification {
    if ([[BDSKTokenField superclass] instancesRespondToSelector:_cmd])
        [super textViewDidChangeSelection:notification];
    NSTextView *textView = [notification object];
    // when hovering an unfocused tokenfield it has a field editor with a (0,0) selection range
    if ([[textView window] firstResponder] == textView && [[self delegate] respondsToSelector:@selector(tokenField:textViewDidChangeSelection:)])
        [[self delegate] tokenField:self textViewDidChangeSelection:[notification object]];
}

@end

#pragma mark -

@implementation NSUndoManager (BDSKExtensions)

- (void)setActionNameWhenNotUndoingOrRedoing:(NSString *)actionName {
    if ([self isUndoing] == NO && [self isRedoing] == NO)
        [self setActionName:actionName];
}

@end

#pragma mark -

static inline NSRange makeRange(NSUInteger start, NSUInteger end) {
    NSRange r;
    r.location = start;
    r.length = end - start;
    return r;
}

static inline NSUInteger startOfTrailingEmptyLine(NSString *string, NSRange range, BOOL requireNL) {
    if (range.length == 0)
        return NSNotFound;
    NSRange lastCharRange = [string rangeOfCharacterFromSet:[NSCharacterSet nonWhitespaceCharacterSet] options:NSBackwardsSearch range:range];
    NSUInteger start = NSNotFound;
    if (lastCharRange.location != NSNotFound) {
        unichar lastChar = [string characterAtIndex:lastCharRange.location];
        NSUInteger rangeEnd = NSMaxRange(lastCharRange);
        if ([[NSCharacterSet newlineCharacterSet] characterIsMember:lastChar])
            start = rangeEnd;
    } else if (requireNL == NO) {
        start = range.location;
    }
    return start;
}

static inline NSUInteger endOfLeadingEmptyLine(NSString *string, NSRange range, BOOL requireNL) {
    if (range.length == 0)
        return NSNotFound;
    NSRange firstCharRange = [string rangeOfCharacterFromSet:[NSCharacterSet nonWhitespaceCharacterSet] options:0 range:range];
    NSUInteger end = NSNotFound;
    if (firstCharRange.location != NSNotFound) {
        unichar firstChar = [string characterAtIndex:firstCharRange.location];
        NSUInteger rangeEnd = NSMaxRange(firstCharRange);
        if ([[NSCharacterSet newlineCharacterSet] characterIsMember:firstChar]) {
            if (firstChar == NSCarriageReturnCharacter && rangeEnd < NSMaxRange(range) && [string characterAtIndex:rangeEnd] == NSNewlineCharacter)
                end = rangeEnd + 1;
            else 
                end = rangeEnd;
        }
    } else if (requireNL == NO) {
        end = NSMaxRange(range);
    }
    return end;
}

static inline BOOL getTemplateRanges(NSString *str, NSRange *prefixRangePtr, NSRange *suffixRangePtr, NSRange *separatorRangePtr, NSRange *itemRangePtr) {
    if ([str length] == 0)
        return NO;
    
    NSUInteger length = [str length], tmpLoc;
    NSRange startRange = [str rangeOfString:@"<$publications>"];
    NSRange endRange = { NSNotFound, 0 };
    NSRange sepRange = { NSNotFound, 0 };
    
    if (startRange.location != NSNotFound) {
        
        tmpLoc = startOfTrailingEmptyLine(str, makeRange(0, startRange.location), NO);
        if (tmpLoc != NSNotFound)
            startRange = makeRange(tmpLoc, NSMaxRange(startRange));
        tmpLoc = endOfLeadingEmptyLine(str, makeRange(NSMaxRange(startRange), length), YES);
        if (tmpLoc != NSNotFound)
            startRange = makeRange(startRange.location, tmpLoc);
        
        endRange = [str rangeOfString:@"</$publications>" options:NSBackwardsSearch range:makeRange(NSMaxRange(startRange), length)];
        
        if (endRange.location != NSNotFound) {
            tmpLoc = startOfTrailingEmptyLine(str, makeRange(NSMaxRange(startRange) - 1, endRange.location), YES);
            if (tmpLoc != NSNotFound)
                endRange = makeRange(tmpLoc, NSMaxRange(endRange));
            tmpLoc = endOfLeadingEmptyLine(str, makeRange(NSMaxRange(endRange), length), NO);
            if (tmpLoc != NSNotFound)
                endRange = makeRange(endRange.location, tmpLoc);
            
            sepRange = [str rangeOfString:@"<?$publications>" options:NSBackwardsSearch range:makeRange(NSMaxRange(startRange), endRange.location)];
            if (sepRange.location != NSNotFound) {
                tmpLoc = startOfTrailingEmptyLine(str, makeRange(NSMaxRange(startRange) - 1, sepRange.location), YES);
                if (tmpLoc != NSNotFound)
                    sepRange = makeRange(tmpLoc, NSMaxRange(sepRange));
                tmpLoc = endOfLeadingEmptyLine(str, makeRange(NSMaxRange(sepRange), endRange.location), YES);
                if (tmpLoc != NSNotFound)
                    sepRange = makeRange(sepRange.location, tmpLoc);
            }
        }
    }
    
    if (endRange.location == NSNotFound)
        return NO;
    
    *prefixRangePtr = NSMakeRange(0, startRange.location);
    *suffixRangePtr = makeRange(NSMaxRange(endRange), length);
    if (sepRange.location == NSNotFound) {
        *separatorRangePtr = NSMakeRange(NSNotFound, 0);
        *itemRangePtr = makeRange(NSMaxRange(startRange), endRange.location);
    } else {
        *separatorRangePtr = makeRange(NSMaxRange(sepRange), endRange.location);
        *itemRangePtr = makeRange(NSMaxRange(startRange), sepRange.location);
    }
    return YES;
}

static inline NSString *defaultTypeForItemTemplates(NSDictionary *templateDict) {
    NSArray *defaultItemTemplate = [templateDict objectForKey:@""];
    NSArray *defaultTypes = [[templateDict allKeysForObject:defaultItemTemplate] arrayByRemovingObject:@""];
    if ([defaultTypes count] == 0) {
        NSMutableSet *usedFields = [NSMutableSet set];
        for (id token in defaultItemTemplate) {
            if ([token isMemberOfClass:[BDSKPersonTagToken class]] || [token isMemberOfClass:[BDSKURLTagToken class]] || ([token isMemberOfClass:[BDSKFieldTagToken class]] && [token key] == nil))
                [usedFields addObject:[token name]];
        }
        NSUInteger bestNumUsed = 0;
        NSMutableArray *bestTypes = [NSMutableArray array];
        BDSKTypeManager *btm = [BDSKTypeManager sharedManager];
        for (NSString *type in [btm types]) {
            if ([templateDict objectForKey:type]) continue;
            if ([usedFields count] == 0) {
                [bestTypes addObject:type];
                continue;
            }
            NSMutableSet *set = [NSMutableSet setWithArray:[btm regularFieldsForType:type]];
            [set intersectSet:usedFields];
            NSUInteger numUsed = [set count];
            if (numUsed > bestNumUsed)
                [bestTypes setArray:@[type]];
            else if (numUsed == bestNumUsed)
                [bestTypes addObject:type];
        }
        defaultTypes = bestTypes;
    }
    return [@[BDSKArticleString, BDSKMiscString, BDSKBookString, BDSKUnpublishedString] firstObjectCommonWithArray:defaultTypes] ?: [defaultTypes firstObject] ?: @"(default)";
}
