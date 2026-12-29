//
//  BDSKMergeController.m
//  BibDesk
//
//  Created by Christiaan Hofman on 05/02/2020.
/*
This software is Copyright (c) 2020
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

#import "BDSKMergeController.h"
#import "BibItem.h"
#import "BDSKOwnerProtocol.h"
#import "NSWindowController_BDSKExtensions.h"
#import "BDSKComplexString.h"
#import "BDSKTypeManager.h"
#import "BDSKLinkedFile.h"
#import "BDSKStringConstants.h"
#import "NSString_BDSKExtensions.h"
#import "NSArray_BDSKExtensions.h"

#define SELECTED_COLUMNID @"selected"
#define FIELD_COLUMNID    @"field"
#define PASTED_COLUMNID   @"pasted"
#define CURRENT_COLUMNID  @"current"

#define BDSKLocalizedFieldTransformerName @"BDSKLocalizedFieldName"

static char BDSKMergeControllerObservationContext;

@interface BDSKLocalizedFieldNameTransformer : NSValueTransformer
@end


@interface BDSKMergeController ()
- (void)setupFieldsWithPublication:(BibItem *)mergedPublication;
@end

static inline NSString *localizedFieldName(NSString *fieldName) {
    return  [[NSBundle mainBundle] localizedStringForKey:fieldName value:@"" table:@"BibTeXKeys"];
}

@implementation BDSKMergeController

@synthesize tableView, selectAllButton, displayAddedFields;
@dynamic mayOverwrite, currentFields;

+ (void)initialize {
    BDSKINITIALIZE;
    [NSValueTransformer setValueTransformer:[[BDSKLocalizedFieldNameTransformer alloc] init] forName:BDSKLocalizedFieldTransformerName];
}


+ (NSSet *)keyPathsForValuesAffectingValueForKey:(NSString *)key {
    NSSet *keyPaths = [super keyPathsForValuesAffectingValueForKey:key];
    if ([key isEqualToString:@"currentFields"])
        keyPaths = [keyPaths setByAddingObjectsFromSet:[NSSet setWithObjects:@"displayAddedFields", nil]];
    return keyPaths;
}

+ (void)mergePublication:(BibItem *)mergedPub withPublication:(BibItem *)pub fromDocument:(BibDocument *)doc window:(NSWindow *)window completionHandler:(void (^)(BOOL didMerge, BDSKAutoGenerateStatus status))handler {
    BDSKMergeController *controller = [[self alloc] initWithPublication:pub mergedPublication:mergedPub fromDocument:doc completionHandler:handler];
    
    if ([controller mayOverwrite])
        [controller beginSheetModalForWindow:window completionHandler:NULL];
    else
        [controller merge];
}

- (instancetype)initWithPublication:(BibItem *)pub mergedPublication:(BibItem *)mergedPub fromDocument:(BibDocument *)doc completionHandler:(void (^)(BOOL didMerge, BDSKAutoGenerateStatus status))handler {
    self = [super initWithWindow:nil];
    if (self) {
        publication = pub;
        document = doc;
        completionHandler = [handler copy];
        [self setupFieldsWithPublication:mergedPub];
    }
    return self;
}

- (void)dealloc {
    for (NSMutableDictionary *item in [overwriteFields arrayByAddingObjectsFromArray:addedFields]) {
        @try {
                [item removeObserver:self forKeyPath:SELECTED_COLUMNID context:&BDSKMergeControllerObservationContext];
        }
        @catch (id e) {}
    }
}

- (NSString *)windowNibName {
    return @"MergeSheet";
}

- (NSArray *)currentFields {
    NSArray *array = overwriteFields;
    if ([self displayAddedFields])
        array = [array arrayByAddingObjectsFromArray:addedFields];
    return array;
}

- (void)updateSelectAllButtonState {
    NSArray *array = [self currentFields];
    NSInteger state = [[array valueForKeyPath:@"@min.selected"] integerValue];
    [selectAllButton setState:state];
}

- (void)windowDidLoad {
    [super windowDidLoad];
    
    CGFloat width = 0.0;
    NSTableColumn *tableColumn = [tableView tableColumnWithIdentifier:FIELD_COLUMNID];
    NSCell *cell = [tableColumn dataCell];
    for (NSDictionary *item in [overwriteFields arrayByAddingObjectsFromArray:addedFields]) {
        [cell setStringValue:localizedFieldName([item objectForKey:FIELD_COLUMNID])];
        width = fmax(width, ceil([cell cellSize].width));
    }
    [tableColumn setMaxWidth:width];
    [tableColumn setMinWidth:width];
    [tableColumn setWidth:width];
    [tableView sizeToFit];
    
    [self updateSelectAllButtonState];
}

- (IBAction)dismiss:(id)sender {
    if ([sender tag] == NSModalResponseOK) {
        [self merge];
    } else if (completionHandler) {
        completionHandler(NO, BDSKAutoGeneratedNone);
        completionHandler = nil;
    }
    [super dismiss:sender];
}

- (IBAction)toggleAll:(id)sender {
    [[self currentFields] setValue:[NSNumber numberWithInteger:[sender state]] forKey:SELECTED_COLUMNID];
}

- (IBAction)selectAll:(id)sender {
    [selectAllButton setState:NSControlStateValueOn];
    [self toggleAll:selectAllButton];
}

- (IBAction)selectNone:(id)sender {
    [selectAllButton setState:NSControlStateValueOff];
    [self toggleAll:selectAllButton];
}

- (IBAction)changeDisplayAddedFields:(id)sender {
    [self setDisplayAddedFields:[sender state] == NSControlStateValueOn];
    [self updateSelectAllButtonState];
}

- (BOOL)mayOverwrite {
    return [overwriteFields count] > 0;
}

static inline BOOL filesContainURL(NSURL *url, NSArray *files) {
    NSString *urlString = [url absoluteString];
    for (BDSKLinkedFile *file in files) {
        if ([url isFileURL] == [file isFile] && [urlString isCaseInsensitiveEqual:[[file URL] absoluteString]])
            return YES;
    }
    return NO;
}

- (void)setupFieldsWithPublication:(BibItem *)mergedPublication {
    overwriteFields = [[NSMutableArray alloc] init];
    addedFields = [[NSMutableArray alloc] init];
    
    NSMutableDictionary *addedDict = [NSMutableDictionary dictionary];
    NSMutableDictionary *overwriteDict = [NSMutableDictionary dictionary];
    NSMutableArray *files = nil;
    NSUInteger fileIdx = 0;
    
    if ([[NSUserDefaults standardUserDefaults] boolForKey:BDSKUseLocalUrlAndUrlKey] == NO)
        files = [[NSMutableArray alloc] init];
    
    for (NSString *field in [mergedPublication allFieldNames]) {
        if ([field isIntegerField] || [field isEqualToString:BDSKDateAddedString] || [field isEqualToString:BDSKDateModifiedString])
            continue;
        
        NSString *oldValue = [publication valueOfField:field inherit:NO];
        NSString *newValue = [mergedPublication valueOfField:field inherit:NO];
        
        if ([NSString isEmptyAsComplexString:newValue] || [newValue isEqualAsComplexString:oldValue])
            continue;
        
        if ([field hasPrefix:@"Bdsk-File-"]) {
            if (files) {
                NSURL *aURL = [[BDSKLinkedFile linkedFileWithBase64String:newValue delegate:publication] URL];
                if (aURL && filesContainURL(aURL, [publication files]) == NO) {
                    [files insertObject:aURL atIndex:fileIdx++];
                }
            }
        } else if ([field hasPrefix:@"Bdsk-Url-"]) {
            if (files) {
                NSURL *aURL = [NSURL URLWithString:newValue];
                if (aURL && filesContainURL(aURL, [publication files]) == NO) {
                    [files addObject:aURL];
                }
            }
        } else {
            NSMutableDictionary *item = [[NSMutableDictionary alloc] init];
            [item setObject:field forKey:FIELD_COLUMNID];
            [item setObject:newValue forKey:PASTED_COLUMNID];
            if ([NSString isEmptyAsComplexString:oldValue]) {
                [item setObject:@YES forKey:SELECTED_COLUMNID];
                [addedDict setObject:item forKey:field];
            } else {
                [item setObject:@NO forKey:SELECTED_COLUMNID];
                [item setObject:oldValue forKey:CURRENT_COLUMNID];
                [overwriteDict setObject:item forKey:field];
            }
        }
        
        if ([mergedPublication hasEmptyOrDefaultCiteKey] == NO &&
            [[NSUserDefaults standardUserDefaults] boolForKey:BDSKCiteKeyAutogenerateKey] == NO &&
            [[mergedPublication citeKey] isCaseInsensitiveEqual:[publication citeKey]] == NO) {
            NSMutableDictionary *item = [[NSMutableDictionary alloc] init];
            [item setObject:BDSKCiteKeyString forKey:FIELD_COLUMNID];
            [item setObject:[mergedPublication citeKey] forKey:PASTED_COLUMNID];
            if ([publication hasEmptyOrDefaultCiteKey]) {
                [item setObject:@YES forKey:SELECTED_COLUMNID];
                [addedDict setObject:item forKey:BDSKCiteKeyString];
            } else {
                [item setObject:@NO forKey:SELECTED_COLUMNID];
                [item setObject:[publication citeKey] forKey:CURRENT_COLUMNID];
                [overwriteDict setObject:item forKey:BDSKCiteKeyString];
            }
        }
        
        if ([[mergedPublication pubType] isEqualToString:[publication pubType]] == NO) {
            NSMutableDictionary *item = [[NSMutableDictionary alloc] init];
            [item setObject:BDSKPubTypeString forKey:FIELD_COLUMNID];
            [item setObject:@NO forKey:SELECTED_COLUMNID];
            [item setObject:[publication pubType] forKey:CURRENT_COLUMNID];
            [item setObject:[mergedPublication pubType] forKey:PASTED_COLUMNID];
            [overwriteDict setObject:item forKey:BDSKPubTypeString];
        }
    }
    
    if (files) {
        for (BDSKLinkedFile *aFile in [mergedPublication files]) {
            NSURL *aURL = [aFile URL];
            if (aURL && filesContainURL(aURL, [publication files]) == NO) {
                if ([aURL isFileURL])
                    [files insertObject:aURL atIndex:fileIdx++];
                else
                    [files addObject:aURL];
            }
        }
    }
    
    if ([overwriteDict count] > 0 || [addedDict count] > 0) {
        NSMutableArray *defaultFields = [[NSMutableArray alloc] initWithObjects:BDSKPubTypeString, BDSKCiteKeyString, nil];
        BDSKTypeManager *tm = [BDSKTypeManager sharedManager];
        NSString *type = [publication pubType];
        
        [defaultFields addObjectsFromArray:[tm regularFieldsForType:type]];
        
        NSMutableArray *overwriteFieldNames = [[overwriteDict allKeys] mutableCopy];
        NSMutableArray *addedFieldNames = [[addedDict allKeys] mutableCopy];
        [overwriteFieldNames sortUsingSelector:@selector(caseInsensitiveNumericCompare:)];
        [addedFieldNames sortUsingSelector:@selector(caseInsensitiveNumericCompare:)];
        
        [defaultFields enumerateObjectsWithOptions:NSEnumerationReverse usingBlock:^(id field, NSUInteger i, BOOL *stop){
            if ([overwriteFieldNames containsObject:field]) {
                [overwriteFieldNames removeObject:field];
                [overwriteFieldNames insertObject:field atIndex:0];
            }
            if ([addedFieldNames containsObject:field]) {
                [addedFieldNames removeObject:field];
                [addedFieldNames insertObject:field atIndex:0];
            }
        }];
        
        for (NSString *field in overwriteFieldNames)
            [overwriteFields addObject:[overwriteDict objectForKey:field]];
        
        for (NSString *field in addedFieldNames)
            [addedFields addObject:[addedDict objectForKey:field]];
    }
    
    if ([files count] > 0) {
        for (NSURL *aURL in files) {
            NSMutableDictionary *item = [[NSMutableDictionary alloc] init];
            [item setObject:@YES forKey:SELECTED_COLUMNID];
            [item setObject:[aURL isFileURL] ? BDSKLocalFileString : BDSKRemoteURLString forKey:FIELD_COLUMNID];
            [item setObject:[aURL isFileURL] ? [aURL path] : [aURL absoluteString] forKey:PASTED_COLUMNID];
            [addedFields addObject:item];
        }
    }
    
    for (NSMutableDictionary *item in [overwriteFields arrayByAddingObjectsFromArray:addedFields])
        [item addObserver:self forKeyPath:SELECTED_COLUMNID options:0 context:&BDSKMergeControllerObservationContext];
}

- (void)merge {
    BDSKAutoGenerateStatus autoGenerateStatus = BDSKAutoGeneratedNone;
    BOOL didMerge = NO;
    
    for (NSDictionary *item in overwriteFields) {
        if ([[item objectForKey:SELECTED_COLUMNID] boolValue] == NO)
            continue;
        
        NSString *field = [item objectForKey:FIELD_COLUMNID];
        NSString *oldValue = [item objectForKey:CURRENT_COLUMNID];
        NSString *newValue = [item objectForKey:PASTED_COLUMNID];
        
        if ([field isEqualToString:BDSKCiteKeyString]) {
            if ([publication canSetCiteKey:newValue] != BDSKNoCrossrefError)
                continue;
            [publication setCiteKey:newValue];
        } else if ([field isEqualToString:BDSKPubTypeString]) {
            [publication setPubType:newValue];
        } else {
            if ([field isEqualToString:BDSKCrossrefString] && [publication canSetCrossref:newValue] != BDSKNoCrossrefError)
                continue;
            [publication setField:field toValue:newValue];
        }
        
        autoGenerateStatus |= [document userChangedField:field ofPublication:publication from:oldValue to:newValue];
        didMerge = YES;
    }
    
    for (NSDictionary *item in addedFields) {
        if ([[item objectForKey:SELECTED_COLUMNID] boolValue] == NO)
            continue;
        
        NSString *field = [item objectForKey:FIELD_COLUMNID];
        NSString *value = [item objectForKey:PASTED_COLUMNID];
        
        if ([field isEqualToString:BDSKCiteKeyString]) {
            if ([publication canSetCiteKey:value] != BDSKNoCrossrefError)
                continue;
            [publication setCiteKey:value];
        } else if ([field isEqualToString:BDSKPubTypeString]) {
            [publication setPubType:value];
        } else if ([field isEqualToString:BDSKLocalFileString] || [field isEqualToString:BDSKRemoteURLString]) {
            NSURL *aURL = [field isEqualToString:BDSKLocalFileString] ? [NSURL fileURLWithPath:value] : [NSURL URLWithString:value];
            [publication addFileForURL:aURL autoFile:NO runScriptHook:NO];
            didMerge = YES;
            continue;
        } else {
            if ([field isEqualToString:BDSKCrossrefString] && [publication canSetCrossref:value] != BDSKNoCrossrefError)
                continue;
            [publication setField:field toValue:value];
        }
        
        autoGenerateStatus |= [document userChangedField:field ofPublication:publication from:@"" to:value];
        didMerge = YES;
    }
    
    if (didMerge) {
        [[document undoManager] setActionName:NSLocalizedString(@"Edit Publication", @"Undo action name")];
        
        if (completionHandler)
            completionHandler(YES, autoGenerateStatus);
    } else {
        if (completionHandler)
            completionHandler(NO, BDSKAutoGeneratedNone);
        NSBeep();
    }
    completionHandler = nil;
}

- (void)mergeOverwriting {
    [overwriteFields setValue:@YES forKey:SELECTED_COLUMNID];
    [self merge];
}

- (void)observeValueForKeyPath:(NSString *)keyPath ofObject:(id)object change:(NSDictionary<NSKeyValueChangeKey,id> *)change context:(void *)context {
    if (context == &BDSKMergeControllerObservationContext)
        [self updateSelectAllButtonState];
    else
        [super observeValueForKeyPath:keyPath ofObject:object change:change context:context];
}

@end


@implementation BDSKLocalizedFieldNameTransformer

+ (Class)transformedValueClass {
    return [NSString class];
}

+ (BOOL)allowsReverseTransformation {
    return NO;
}

- (id)transformedValue:(id)value {
    return localizedFieldName(value);
}

@end

