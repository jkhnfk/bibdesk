//
//  BDSKTemplateDocument.h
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


#import <Cocoa/Cocoa.h>
#import "BDSKUndoManager.h"

NS_ASSUME_NONNULL_BEGIN

extern NSString * const BDSKTextTemplateDocumentType;
extern NSString * const BDSKRichTextTemplateDocumentType;

@protocol BDSKTokenFieldDelegate <NSTokenFieldDelegate>
@optional
- (void)tokenField:(NSTokenField *)tokenField textViewDidChangeSelection:(NSTextView *)textView;
@end

@class BDSKToken, BDSKTypeTemplate, BDSKTableView, BDSKTemplateOptionsViewController;

@interface BDSKTemplateDocument : NSDocument <NSTableViewDelegate, NSTableViewDataSource, BDSKTokenFieldDelegate, BDSKUndoManagerDelegate>
{
    NSObjectController *ownerController;
    
    NSTextView *previewTextView;
    
    NSTextView *prefixTemplateTextView;
    NSTextView *separatorTemplateTextView;
    NSTextView *suffixTemplateTextView;
    NSTextView *editingTextView;
    NSUndoManager *textViewUndoManager;
    
    BDSKTableView *tableView;
    NSArrayController *templateArrayController;
    NSTokenField *specialTokenField;
    NSTokenField *requiredTokenField;
    NSTokenField *optionalTokenField;
    NSTokenField *defaultTokenField;
    NSTokenField *itemTemplateTokenField;
    
    NSBox *optionsBox;
    
    BDSKTemplateOptionsViewController *optionsViewController;
    
    NSArray<NSDictionary<NSString *, NSString *> *> *fonts;
    NSDictionary<NSString *, NSSet<NSString *> *> *templateOptionKeys;
    NSMutableArray<BDSKTypeTemplate *> *typeTemplates;
    NSMutableDictionary<NSString *, BDSKToken *> *fieldTokens;
    NSAttributedString *prefixTemplate;
    NSAttributedString *suffixTemplate;
    NSAttributedString *separatorTemplate;
    BOOL richText;
    NSString *fontName;
    CGFloat fontSize;
    BOOL bold;
    BOOL italic;
    NSUInteger defaultTypeIndex;
    NSUInteger minNumberOfTypes;
    
    NSString *string;
    NSAttributedString *attributedString;
    
    NSInteger changeCount;
    BOOL suppressUpdates;
}

@property (nonatomic, nullable, strong) IBOutlet NSObjectController *ownerController;
@property (nonatomic, nullable, strong) IBOutlet NSTextView *previewTextView;
@property (nonatomic, nullable, strong) IBOutlet NSTextView *prefixTemplateTextView;
@property (nonatomic, nullable, strong) IBOutlet NSTextView *separatorTemplateTextView;
@property (nonatomic, nullable, strong) IBOutlet NSTextView *suffixTemplateTextView;
@property (nonatomic, nullable, strong) IBOutlet BDSKTableView *tableView;
@property (nonatomic, nullable, strong) IBOutlet NSArrayController *templateArrayController;
@property (nonatomic, nullable, strong) IBOutlet NSTokenField *specialTokenField;
@property (nonatomic, nullable, strong) IBOutlet NSTokenField *requiredTokenField;
@property (nonatomic, nullable, strong) IBOutlet NSTokenField *optionalTokenField;
@property (nonatomic, nullable, strong) IBOutlet NSTokenField *defaultTokenField;
@property (nonatomic, nullable, strong) IBOutlet NSTokenField *itemTemplateTokenField;
@property (nonatomic, nullable, strong) IBOutlet NSBox *optionsBox;

@property (nonatomic, readonly) NSArray<BDSKTypeTemplate *> *typeTemplates;

@property (nonatomic, copy) NSAttributedString *prefixTemplate;
@property (nonatomic, copy) NSAttributedString *suffixTemplate;
@property (nonatomic, copy) NSAttributedString *separatorTemplate;

@property (nonatomic, getter=isRichText) BOOL richText;

@property (nonatomic, strong) NSString *fontName;
@property (nonatomic) CGFloat fontSize;

@property (nonatomic, getter=isBold) BOOL bold;
@property (nonatomic, getter=isItalic) BOOL italic;

@property (nonatomic) NSUInteger defaultTypeIndex;

@property (nonatomic, readonly) NSArray<NSDictionary<NSString *, NSString *> *> *fonts;
- (NSUInteger)countOfSizes;
- (NSNumber *)objectInSizesAtIndex:(NSUInteger)idx;

@property (nonatomic, readonly) NSAttributedString *attributedString;
@property (nonatomic, readonly) NSString *string;

- (IBAction)addField:(nullable id)sender;

@end

#pragma mark -

@interface BDSKTokenField : NSTokenField
@property (nullable, weak) id<BDSKTokenFieldDelegate> delegate;
@end

NS_ASSUME_NONNULL_END
