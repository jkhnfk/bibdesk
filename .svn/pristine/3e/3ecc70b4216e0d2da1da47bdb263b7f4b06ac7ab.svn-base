//
//  BDSKTemplateTag.h
//  BibDesk
//
//  Created by Christiaan Hofman on 10/12/07.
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

NS_ASSUME_NONNULL_BEGIN

typedef NS_ENUM(NSInteger, BDSKTemplateTagType) {
    BDSKTemplateTagValue,
    BDSKTemplateTagCollection,
    BDSKTemplateTagCondition,
    BDSKTemplateTagText
};

typedef NS_ENUM(NSInteger, BDSKTemplateTagMatchType) {
    BDSKTemplateTagMatchNonEmpty,
    BDSKTemplateTagMatchEqual,
    BDSKTemplateTagMatchContain,
    BDSKTemplateTagMatchSmaller,
    BDSKTemplateTagMatchSmallerOrEqual,
    BDSKTemplateTagMatchLarger,
    BDSKTemplateTagMatchLargerOrEqual,
    BDSKTemplateTagMatchNotEqual,
    BDSKTemplateTagMatchNotContain
};

@class BDSKAttributeTemplate;

@interface BDSKTemplateTag : NSObject

@property (nonatomic, readonly) BDSKTemplateTagType type;

@end

#pragma mark -

@interface BDSKValueTemplateTag : BDSKTemplateTag {
    NSString *keyPath;
}

- (instancetype)initWithKeyPath:(NSString *)aKeyPath NS_DESIGNATED_INITIALIZER;
- (instancetype)init NS_UNAVAILABLE;

@property (nonatomic, readonly) NSString *keyPath;

@end

#pragma mark -

@interface BDSKRichValueTemplateTag : BDSKValueTemplateTag {
    NSDictionary<NSString *, id> *attributes;
    BDSKAttributeTemplate *linkTemplate;
}

- (instancetype)initWithKeyPath:(NSString *)aKeyPath attributes:(NSDictionary<NSString *, id> *)anAttributes NS_DESIGNATED_INITIALIZER;
- (instancetype)initWithKeyPath:(NSString *)aKeyPath NS_UNAVAILABLE;

@property (nonatomic, readonly) NSDictionary<NSString *, id> *attributes;

@property (nonatomic, nullable, readonly) BDSKAttributeTemplate *linkTemplate;

@end

#pragma mark -

@interface BDSKCollectionTemplateTag : BDSKValueTemplateTag {
    NSString *itemTemplateString;
    NSString *separatorTemplateString;
    NSArray<BDSKTemplateTag *> *itemTemplate;
    NSArray<BDSKTemplateTag *> *separatorTemplate;
}

- (instancetype)initWithKeyPath:(NSString *)aKeyPath itemTemplateString:(NSString *)anItemTemplateString separatorTemplateString:(nullable NSString *)aSeparatorTemplateString NS_DESIGNATED_INITIALIZER;
- (instancetype)initWithKeyPath:(NSString *)aKeyPath NS_UNAVAILABLE;

@property (nonatomic, readonly) NSArray<BDSKTemplateTag *> *itemTemplate;
@property (nonatomic, nullable, readonly) NSArray<BDSKTemplateTag *> *separatorTemplate;

@end

#pragma mark -

@interface BDSKRichCollectionTemplateTag : BDSKValueTemplateTag {
    NSAttributedString *itemTemplateAttributedString;
    NSAttributedString *separatorTemplateAttributedString;
    NSArray<BDSKTemplateTag *> *itemTemplate;
    NSArray<BDSKTemplateTag *> *separatorTemplate;
}

- (instancetype)initWithKeyPath:(NSString *)aKeyPath itemTemplateAttributedString:(NSAttributedString *)anItemTemplateAttributedString separatorTemplateAttributedString:(nullable NSAttributedString *)aSeparatorTemplateAttributedString NS_DESIGNATED_INITIALIZER;
- (instancetype)initWithKeyPath:(NSString *)aKeyPath NS_UNAVAILABLE;

@property (nonatomic, readonly) NSArray<BDSKTemplateTag *> *itemTemplate;
@property (nonatomic, nullable, readonly) NSArray<BDSKTemplateTag *> *separatorTemplate;

@end

#pragma mark -

@interface BDSKConditionTemplateTag : BDSKValueTemplateTag {
    BDSKTemplateTagMatchType matchType;
    NSMutableArray *subtemplates;
    NSArray<NSString *> *matchStrings;
}

- (instancetype)initWithKeyPath:(NSString *)aKeyPath matchType:(BDSKTemplateTagMatchType)aMatchType matchStrings:(NSArray<NSString *> *)aMatchStrings subtemplates:(NSArray *)aSubtemplates NS_DESIGNATED_INITIALIZER;
- (instancetype)initWithKeyPath:(NSString *)aKeyPath NS_UNAVAILABLE;

@property (nonatomic, readonly) BDSKTemplateTagMatchType matchType;
@property (nonatomic, readonly) NSArray<NSString *> *matchStrings;

- (NSUInteger)countOfSubtemplates;
- (NSArray<BDSKTemplateTag *> *)objectInSubtemplatesAtIndex:(NSUInteger)anIndex;

@end

#pragma mark -

@interface BDSKRichConditionTemplateTag : BDSKConditionTemplateTag
@end

#pragma mark -

@interface BDSKTextTemplateTag : BDSKTemplateTag {
    NSString *text;
}

- (instancetype)initWithText:(NSString *)aText NS_DESIGNATED_INITIALIZER;
- (instancetype)init NS_UNAVAILABLE;

@property (nonatomic, strong) NSString *text;

- (void)appendText:(NSString *)newText;

@end

#pragma mark -

@interface BDSKRichTextTemplateTag : BDSKTemplateTag {
    NSAttributedString *attributedText;
    NSArray<BDSKTemplateTag *> *linkTemplates;
}

- (instancetype)initWithAttributedText:(NSAttributedString *)anAttributedText NS_DESIGNATED_INITIALIZER;
- (instancetype)init NS_UNAVAILABLE;

@property (nonatomic, strong) NSAttributedString *attributedText;

@property (nonatomic, readonly) NSArray<BDSKTemplateTag *> *linkTemplates;

- (void)appendAttributedText:(NSAttributedString *)newAttributedText;

@end

#pragma mark -

@interface BDSKAttributeTemplate : NSObject {
    NSArray<BDSKTemplateTag *> *template;
    NSRange range;
    Class attributeClass;
}

- (instancetype)initWithTemplate:(nullable NSArray<BDSKTemplateTag *> *)aTemplate range:(NSRange)aRange attributeClass:(nullable Class)aClass NS_DESIGNATED_INITIALIZER;

@property (nonatomic, nullable, readonly) NSArray<BDSKTemplateTag *> *template;

@property (nonatomic, readonly) NSRange range;

@property (nonatomic, nullable, readonly) Class attributeClass;

@end

NS_ASSUME_NONNULL_END
