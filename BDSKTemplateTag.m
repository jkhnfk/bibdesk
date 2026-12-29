//
//  BDSKTemplateTag.m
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

#import "BDSKTemplateTag.h"
#import "BDSKTemplateParser.h"


static inline BDSKAttributeTemplate *templateForLink(id aLink, NSRange range) {
    BDSKAttributeTemplate *linkTemplate = nil;
    Class linkClass = [aLink class];
    if ([aLink isKindOfClass:[NSURL class]])
        aLink = [[aLink absoluteString] stringByRemovingPercentEncoding];
    if ([aLink isKindOfClass:[NSString class]]) {
        NSArray *template = [BDSKTemplateParser arrayByParsingTemplateString:aLink isSubtemplate:NO];
        if ([template count] > 1 || ([template count] == 1 && [(BDSKTemplateTag *)[template lastObject] type] != BDSKTemplateTagText))
            linkTemplate = [[BDSKAttributeTemplate alloc] initWithTemplate:template range:range attributeClass:linkClass];
    }
    return linkTemplate;
}

@implementation BDSKTemplateTag

@dynamic type;

- (BDSKTemplateTagType)type { return -1; }

@end

#pragma mark -

@implementation BDSKValueTemplateTag

@synthesize keyPath;

- (instancetype)initWithKeyPath:(NSString *)aKeyPath {
    self = [super init];
    if (self)
        keyPath = [aKeyPath copy];
    return self;
}

- (BDSKTemplateTagType)type { return BDSKTemplateTagValue; }

@end

#pragma mark -

@implementation BDSKRichValueTemplateTag

@synthesize attributes;
@dynamic linkTemplate;

- (instancetype)initWithKeyPath:(NSString *)aKeyPath attributes:(NSDictionary *)anAttributes {
    self = [super initWithKeyPath:aKeyPath];
    if (self) {
        attributes = [anAttributes copy];
    }
    return self;
}

- (BDSKAttributeTemplate *)linkTemplate {
    if (linkTemplate == nil)
        linkTemplate = templateForLink([attributes objectForKey:NSLinkAttributeName], NSMakeRange(0, 0)) ?: [[BDSKAttributeTemplate alloc] init];
    return [linkTemplate template] ? linkTemplate : nil;
}

@end

#pragma mark -

@implementation BDSKCollectionTemplateTag

@dynamic itemTemplate, separatorTemplate;

- (instancetype)initWithKeyPath:(NSString *)aKeyPath itemTemplateString:(NSString *)anItemTemplateString separatorTemplateString:(NSString *)aSeparatorTemplateString {
    self = [super initWithKeyPath:aKeyPath];
    if (self) {
        itemTemplateString = anItemTemplateString;
        separatorTemplateString = aSeparatorTemplateString;
        itemTemplate = nil;
        separatorTemplate = nil;
    }
    return self;
}

- (BDSKTemplateTagType)type { return BDSKTemplateTagCollection; }

- (NSArray *)itemTemplate {
    if (itemTemplate == nil && itemTemplateString)
        itemTemplate = [BDSKTemplateParser arrayByParsingTemplateString:itemTemplateString isSubtemplate:YES];
    return itemTemplate;
}

- (NSArray *)separatorTemplate {
    if (separatorTemplate == nil && separatorTemplateString)
        separatorTemplate = [BDSKTemplateParser arrayByParsingTemplateString:separatorTemplateString isSubtemplate:YES];
    return separatorTemplate;
}

@end

#pragma mark -

@implementation BDSKRichCollectionTemplateTag

@dynamic itemTemplate, separatorTemplate;

- (instancetype)initWithKeyPath:(NSString *)aKeyPath itemTemplateAttributedString:(NSAttributedString *)anItemTemplateAttributedString separatorTemplateAttributedString:(NSAttributedString *)aSeparatorTemplateAttributedString {
    self = [super initWithKeyPath:aKeyPath];
    if (self) {
        itemTemplateAttributedString = anItemTemplateAttributedString;
        separatorTemplateAttributedString = aSeparatorTemplateAttributedString;
        itemTemplate = nil;
        separatorTemplate = nil;
    }
    return self;
}

- (BDSKTemplateTagType)type { return BDSKTemplateTagCollection; }

- (NSArray *)itemTemplate {
    if (itemTemplate == nil && itemTemplateAttributedString)
        itemTemplate = [BDSKTemplateParser arrayByParsingTemplateAttributedString:itemTemplateAttributedString isSubtemplate:YES];
    return itemTemplate;
}

- (NSArray *)separatorTemplate {
    if (separatorTemplate == nil && separatorTemplateAttributedString)
        separatorTemplate = [BDSKTemplateParser arrayByParsingTemplateAttributedString:separatorTemplateAttributedString isSubtemplate:YES];
    return separatorTemplate;
}

@end

#pragma mark -

@implementation BDSKConditionTemplateTag

@synthesize matchType, matchStrings;

- (instancetype)initWithKeyPath:(NSString *)aKeyPath matchType:(BDSKTemplateTagMatchType)aMatchType matchStrings:(NSArray *)aMatchStrings subtemplates:(NSArray *)aSubtemplates {
    self = [super initWithKeyPath:aKeyPath];
    if (self) {
        matchType = aMatchType;
        matchStrings = [aMatchStrings copy];
        subtemplates = [aSubtemplates mutableCopy];
    }
    return self;
}

- (BDSKTemplateTagType)type { return BDSKTemplateTagCondition; }

- (NSUInteger)countOfSubtemplates {
    return [subtemplates count];
}

- (NSArray *)objectInSubtemplatesAtIndex:(NSUInteger)anIndex {
    id subtemplate = [subtemplates objectAtIndex:anIndex];
    if ([subtemplate isKindOfClass:[NSArray class]] == NO) {
        subtemplate = [BDSKTemplateParser arrayByParsingTemplateString:subtemplate isSubtemplate:YES];
        [subtemplates replaceObjectAtIndex:anIndex withObject:subtemplate];
    }
    return subtemplate;
}

@end

#pragma mark -

@implementation BDSKRichConditionTemplateTag

- (NSArray *)objectInSubtemplatesAtIndex:(NSUInteger)anIndex {
    id subtemplate = [subtemplates objectAtIndex:anIndex];
    if ([subtemplate isKindOfClass:[NSArray class]] == NO) {
        subtemplate = [BDSKTemplateParser arrayByParsingTemplateAttributedString:subtemplate isSubtemplate:YES];
        [subtemplates replaceObjectAtIndex:anIndex withObject:subtemplate];
    }
    return subtemplate;
}

@end

#pragma mark -

@implementation BDSKTextTemplateTag

@synthesize text;

- (instancetype)initWithText:(NSString *)aText {
    self = [super init];
    if (self) {
        text = aText;
    }
    return self;
}

- (BDSKTemplateTagType)type { return BDSKTemplateTagText; }

- (void)appendText:(NSString *)newText {
    [self setText:[text stringByAppendingString:newText]];
}

@end

#pragma mark -

@implementation BDSKRichTextTemplateTag

@synthesize attributedText;
@dynamic linkTemplates;

- (instancetype)initWithAttributedText:(NSAttributedString *)anAttributedText {
    self = [super init];
    if (self) {
        attributedText = anAttributedText;
    }
    return self;
}

- (BDSKTemplateTagType)type { return BDSKTemplateTagText; }

- (void)appendAttributedText:(NSAttributedString *)newAttributedText {
    NSMutableAttributedString *newAttrText = [attributedText mutableCopy];
    [newAttrText appendAttributedString:newAttributedText];
    [newAttrText fixAttributesInRange:NSMakeRange(0, [newAttrText length])];
    [self setAttributedText:newAttrText];
}

- (NSArray *)linkTemplates; {
    if (linkTemplates == nil) {
        NSMutableArray *templates = [[NSMutableArray alloc] init];
        [attributedText enumerateAttribute:NSLinkAttributeName inRange:NSMakeRange(0, [attributedText length]) options:0 usingBlock:^(id aLink, NSRange range, BOOL *stop) {
            BDSKAttributeTemplate *linkTemplate = templateForLink(aLink, range);
            if (linkTemplate)
                [templates addObject:linkTemplate];
        }];
        linkTemplates = [templates copy];
    }
    return [linkTemplates count] ? linkTemplates : nil;
}

@end

#pragma mark -

@implementation BDSKAttributeTemplate

@synthesize template, range, attributeClass;

- (instancetype)initWithTemplate:(NSArray *)aTemplate range:(NSRange)aRange attributeClass:(Class)aClass {
    self = [super init];
    if (self) {
        template = [aTemplate copy];
        range = aRange;
        attributeClass = aClass;
    }
    return self;
}

- (instancetype)init {
    return [self initWithTemplate:nil range:NSMakeRange(0, 0) attributeClass:NULL];
}

@end
