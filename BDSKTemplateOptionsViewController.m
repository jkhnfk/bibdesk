//
//  BDSKTemplateOptionsViewController.m
//  BibDesk
//
//  Created by Christiaan Hofman on 25/07/2026.
/*
 This software is Copyright (c) 2026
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

#import "BDSKTemplateOptionsViewController.h"
#import "BDSKTemplateDocument.h"
#import "BDSKToken.h"
#import "BDSKFieldNameFormatter.h"
#import "NSMenu_BDSKExtensions.h"

static CGFloat BDSKDefaultFontSizes[] = {0.0, 8.0, 9.0, 10.0, 11.0, 12.0, 13.0, 14.0, 16.0, 18.0, 20.0, 24.0, 28.0, 32.0, 48.0, 64.0};

#define BDSKValueOrNoneTransformerName @"BDSKValueOrNone"

@interface BDSKValueOrNoneTransformer : NSValueTransformer
@end

@implementation BDSKTemplateOptionsViewController

@synthesize document, templateOptions, fieldOptionsView, appendingOptionsView, fontOptionsView, urlOptionsView, personOptionsView, linkedFileOptionsView, dateOptionsView, numberOptionsView, textOptionsView, fieldField, sizeComboBox, heightConstraint, widthConstraint, optionControls;
@dynamic showFontOptions;

+ (void)initialize {
    BDSKINITIALIZE;
    [NSValueTransformer setValueTransformer:[[BDSKValueOrNoneTransformer alloc] init]
                                    forName:BDSKValueOrNoneTransformerName];
}

- (instancetype)initWithNibName:(NSNibName)nibNameOrNil bundle:(NSBundle *)nibBundleOrNil {
    self = [super initWithNibName:@"TemplateOptionsView" bundle:nibBundleOrNil];
    if (self) {
        NSBundle *bundle = [NSBundle mainBundle];
        NSMutableDictionary *tmpDict = [[NSMutableDictionary alloc] initWithContentsOfURL:[bundle URLForResource:@"TemplateOptions" withExtension:@"plist"]];
        
        for (NSString *key in [tmpDict allKeys]) {
            NSMutableArray *array = [NSMutableArray array];
            for (NSDictionary *dict in [tmpDict objectForKey:key]) {
                NSMutableDictionary *mutableDict = [dict mutableCopy];
                [mutableDict setObject:[bundle localizedStringForKey:[dict objectForKey:@"displayName"] value:@"" table:@"TemplateOptions"] forKey:@"displayName"];
                [array addObject:mutableDict];
            }
            [tmpDict setObject:array forKey:key];
        }
        
        NSMutableArray *tmpFonts = [NSMutableArray arrayWithObject:@{@"fontName":@"<None>", @"displayName":NSLocalizedString(@"Same as body", @"Inerited font message in popup")}];
        NSMutableArray *fontNames = [[[NSFontManager sharedFontManager] availableFontFamilies] mutableCopy];
        
        [fontNames sortUsingSelector:@selector(caseInsensitiveCompare:)];
        for (NSString *name in fontNames) {
            NSFont *font = [NSFont fontWithName:name size:0.0];
            [tmpFonts addObject:@{@"fontName":[font fontName], @"displayName":[font familyName]}];
        }
        [tmpDict setObject:tmpFonts forKey:@"fonts"];
        
        templateOptions = [tmpDict copy];
    }
    return self;
}

- (void)viewDidLoad {
    for (NSArray *views in optionControls) {
        CGFloat width = 0.0;
        for (NSView *view in views)
            width = fmax(width, [view intrinsicContentSize].width);
        for (NSView *view in views)
            [[[view widthAnchor] constraintEqualToConstant:width] setActive:YES];
    }
    NSSize size = [fieldOptionsView fittingSize];
    for (NSView *view in @[appendingOptionsView, textOptionsView, fontOptionsView])
        [[[view widthAnchor] constraintEqualToConstant:size.width] setActive:YES];
    [widthConstraint setConstant:size.width];
    [heightConstraint setConstant:4.0 * size.height];
    
    [(BDSKFieldNameFormatter *)[fieldField formatter] setAllowsEmptyString:YES];
    
    [(NSNumberFormatter *)[sizeComboBox formatter] setZeroSymbol:NSLocalizedString(@"Inherit", @"Inherit font size placeholder")];
}

- (void)objectDidBeginEditing:(id<NSEditor>)editor {
    if ([[BDSKTemplateOptionsViewController superclass] instancesRespondToSelector:_cmd])
        [super objectDidBeginEditing:editor];
    if (editing == NO && [[self representedObject] isPersistent]) {
        editing = YES;
        [document objectDidBeginEditing:self];
    }
}

- (void)objectDidEndEditing:(id<NSEditor>)editor {
    if ([[BDSKTemplateOptionsViewController superclass] instancesRespondToSelector:_cmd])
        [super objectDidEndEditing:editor];
    if (editing) {
        editing = NO;
        [document objectDidEndEditing:self];
    }
}

- (BOOL)showFontOptions {
    return [fontOptionsView isHidden] == NO;
}

- (void)setShowFontOptions:(BOOL)showFontOptions {
    [fontOptionsView setHidden:showFontOptions == NO];
    [heightConstraint setConstant:(showFontOptions ? 4.0 : 3.0) * [fieldOptionsView fittingSize].height];
}

- (NSUInteger)countOfSizes {
    return sizeof(BDSKDefaultFontSizes) / sizeof(CGFloat);
}

- (NSNumber *)objectInSizesAtIndex:(NSUInteger)idx {
    return [NSNumber numberWithDouble:BDSKDefaultFontSizes[idx]];
}

- (void)updateOptionViewsForTokenClass:(Class)tokenClass {
    NSView *optionsView = [self view];
    NSArray *currentOptionViews = [optionsView subviews];
    
    if (tokenClass == Nil) {
        [[currentOptionViews copy] makeObjectsPerformSelector:@selector(removeFromSuperview)];
    } else {
        NSArray *optionViews = nil;
        
        if (tokenClass == [BDSKFieldTagToken class])
            optionViews = @[fieldOptionsView, appendingOptionsView, fontOptionsView];
        else if (tokenClass == [BDSKURLTagToken class])
            optionViews = @[urlOptionsView, fieldOptionsView, appendingOptionsView, fontOptionsView];
        else if (tokenClass == [BDSKPersonTagToken class])
            optionViews = @[personOptionsView, fieldOptionsView, appendingOptionsView, fontOptionsView];
        else if (tokenClass == [BDSKLinkedFileTagToken class])
            optionViews = @[linkedFileOptionsView, appendingOptionsView, fontOptionsView];
        else if (tokenClass == [BDSKDateTagToken class])
            optionViews = @[dateOptionsView, fieldOptionsView, appendingOptionsView, fontOptionsView];
        else if (tokenClass == [BDSKNumberTagToken class])
            optionViews = @[numberOptionsView, fontOptionsView];
        else if (tokenClass == [BDSKTextToken class])
            optionViews = @[textOptionsView, fontOptionsView];
        
        if ([optionViews isEqualToArray:currentOptionViews] == NO) {
            [[currentOptionViews copy] makeObjectsPerformSelector:@selector(removeFromSuperview)];
            
            NSView *prevView = nil;
            
            for (NSView *view in optionViews) {
                [optionsView addSubview:view];
                [[[view leadingAnchor] constraintEqualToAnchor:[optionsView leadingAnchor]] setActive:YES];
                [[[view topAnchor] constraintEqualToAnchor:[prevView bottomAnchor] ?: [optionsView topAnchor]] setActive:YES];
                prevView = view;
            }
        }
    }
}

- (void)setRepresentedObject:(id)representedObject {
    id oldClass = [[self representedObject] class];
    [super setRepresentedObject:representedObject];
    if ([representedObject class] != oldClass)
        [self updateOptionViewsForTokenClass:[representedObject class]];
}

- (void)changeValueFromMenu:(id)sender {
    NSMenu *menu = [sender menu];
    BDSKToken *token = [[menu supermenuItem] representedObject];
    [token setValue:[sender representedObject] forKey:[menu title]];
}

- (NSMenuItem *)menuItemForOption:(NSString *)option token:(BDSKToken *)token {
    NSMenuItem *menuItem = [optionsMenuItems objectForKey:option];
    NSString *optionKey = [option stringByAppendingString:@"Key"];
    NSString *currentKey = [token valueForKey:optionKey];
    if (menuItem == nil) {
        NSMenu *submenu = [[NSMenu alloc] initWithTitle:optionKey];
        for (NSDictionary *dict in [templateOptions objectForKey:option]) {
            NSMenuItem *item = [submenu addItemWithTitle:[dict objectForKey:@"displayName"]
                                                  action:@selector(changeValueFromMenu:) keyEquivalent:@""];
            [item setTarget:self];
            NSString *key = [dict objectForKey:@"key"];
            if ([key isEqualToString:@"<None>"])
                key = nil;
            [item setRepresentedObject:key];
            if (key == currentKey || [key isEqualToString:currentKey])
                [item setState:NSControlStateValueOn];
        }
        menuItem = [[NSMenuItem alloc] initWithTitle:[[NSBundle mainBundle] localizedStringForKey:option value:@"" table:@"TemplateOptions"] action:NULL keyEquivalent:@""];
        [submenu setAutoenablesItems:NO];
        [menuItem setSubmenu:submenu];
        if (optionsMenuItems == nil)
            optionsMenuItems = [[NSMutableDictionary alloc] init];
        [optionsMenuItems setObject:menuItem forKey:option];
    } else {
        NSMenu *submenu = [menuItem submenu];
        [[submenu itemArray] setValue:@0 forKey:@"state"];
        NSInteger i = [submenu indexOfItemWithRepresentedObject:currentKey];
        if (i >= 0)
            [[submenu itemAtIndex:i] setState:NSControlStateValueOn];
        [[menuItem menu] removeItem:menuItem];
    }
    [menuItem setRepresentedObject:token];
    return menuItem;
}

@end

#pragma mark -

@implementation BDSKValueOrNoneTransformer

+ (Class)transformedValueClass {
    return [NSString class];
}

+ (BOOL)allowsReverseTransformation {
    return YES;
}

- (id)transformedValue:(id)string {
    return string ?: @"<None>";
}

- (id)reverseTransformedValue:(id)string {
    return [string isEqualToString:@"<None>"] ? nil : string;
}

@end
