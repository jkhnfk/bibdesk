//
//  BDSKToken.m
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

#import "BDSKToken.h"
#import "BDSKTemplateDocument.h"
#import "BDSKStringConstants.h"
#import "BDSKTypeManager.h"

#define PRIME 31

#define NAME_KEY @"name"
#define FONTNAME_KEY @"fontName"
#define FONTSIZE_KEY @"fontSize"
#define BOLD_KEY @"bold"
#define ITALIC_KEY @"italic"
#define KEY_KEY @"key"
#define APPENDINGKEY_KEY @"appendingKey"
#define PREFIX_KEY @"prefix"
#define SUFFIX_KEY @"suffix"
#define CASINGKEY_KEY @"casingKey"
#define CLEANINGKEY_KEY @"cleaningKey"
#define URLFORMATKEY_KEY @"urlFormatKey"
#define NAMESTYLEKEY_KEY @"nameStyleKey"
#define JOINSTYLEKEY_KEY @"joinStyleKey"
#define LINKEDFILEFORMATKEY_KEY @"linkedFileFormatKey"
#define LINKEDFILEJOINSTYLEKEY_KEY @"linkedFileJoinStyleKey"
#define DATEFORMATKEY_KEY @"dateFormatKey"
#define COUNTERSTYLEKEY_KEY @"counterStyleKey"
#define COUNTERCASINGKEY_KEY @"counterCasingKey"
#define FIELD_KEY @"field"
#define ALTTEXT_KEY @"altText"
#define APPENDING_OPTION @"appending"
#define CASING_OPTION @"casing"
#define CLEANING_OPTION @"cleaning"
#define URLFORMAT_OPTION @"urlFormat"
#define NAMESTYLE_OPTION @"nameStyle"
#define JOINSTYLE_OPTION @"joinStyle"
#define LINKEDFILEFORMAT_OPTION @"linkedFileFormat"
#define LINKEDFILEJOINSTYLE_OPTION @"linkedFileJoinStyle"
#define DATEFORMAT_OPTION @"dateFormat"
#define COUNTERSTYLE_OPTION @"counterStyle"
#define COUNTERCASING_OPTION @"counterCasing"

static inline BOOL equalOrNilStrings(NSString *string1, NSString *string2) {
    return string1 == string2 || [string1 isEqualToString:string2];
}

NSString * const BDSKRichTextString = @"Rich Text";

@implementation BDSKToken

@synthesize name, persistent, fontName, fontSize, bold, italic;
@dynamic string, boxTitle, keysForValuesToObserveForUndo, keyOptions;

+ (instancetype)tokenWithName:(NSString *)name {
    id token = nil;
    if ([name isPersonField]) {
        token = [[BDSKPersonTagToken alloc] initWithName:name];
        if ([name isEqualToString:BDSKAuthorString])
            [token setKey:@"authors"];
        else if ([name isEqualToString:BDSKEditorString])
            [token setKey:@"editors"];
    } else if ([name isEqualToString:BDSKLocalFileString]) {
        token = [[BDSKLinkedFileTagToken alloc] initWithName:BDSKLocalFileString];
        [token setKey:@"localFiles"];
    } else if ([name isEqualToString:BDSKRemoteURLString]) {
        token = [[BDSKLinkedFileTagToken alloc] initWithName:BDSKRemoteURLString];
        [token setKey:@"remoteURLs"];
    } else if ([name isURLField]) {
        token = [[BDSKURLTagToken alloc] initWithName:name];
    } else if ([name isEqualToString:BDSKRichTextString]) {
        token = [[BDSKTextToken alloc] initWithName:NSLocalizedString(@"Rich Text", @"Name for template token")];
    } else if ([name isEqualToString:BDSKDateAddedString]) {
        token = [[BDSKDateTagToken alloc] initWithName:name];
        [token setKey:@"dateAdded"];
    } else if ([name isEqualToString:BDSKDateModifiedString]) {
        token = [[BDSKDateTagToken alloc] initWithName:name];
        [token setKey:@"dateModified"];
    } else if ([name isEqualToString:BDSKPubDateString]) {
        token = [[BDSKDateTagToken alloc] initWithName:name];
        [token setKey:@"date"];
    } else if ([name isEqualToString:BDSKItemNumberString]) {
        token = [[BDSKNumberTagToken alloc] initWithName:name];
        [token setKey:@"itemIndex"];
    } else if ([name isEqualToString:@"#"]) {
        token = [[BDSKNumberTagToken alloc] initWithName:name];
        [token setKey:@"#"];
    } else {
        token = [[BDSKFieldTagToken alloc] initWithName:name];
        if ([name isEqualToString:BDSKPubTypeString])
            [token setKey:@"pubType"];
        else  if ([name isEqualToString:BDSKCiteKeyString])
            [token setKey:@"citeKey"];
    }
    return token;
}

+ (instancetype)tokenWithKey:(NSString *)key {
    id token = nil;
    if ([key isEqualToString:@"citeKey"])
        token = [[BDSKFieldTagToken alloc] initWithName:BDSKCiteKeyString];
    else if ([key isEqualToString:@"pubType"])
        token = [[BDSKFieldTagToken alloc] initWithName:BDSKPubTypeString];
    else if ([key isEqualToString:@"itemIndex"])
        token = [[BDSKNumberTagToken alloc] initWithName:BDSKItemNumberString];
    else if ([key isEqualToString:@"#"])
        token = [[BDSKNumberTagToken alloc] initWithName:@"#"];
    else if ([key isEqualToString:@"authors"])
        token = [[BDSKPersonTagToken alloc] initWithName:BDSKAuthorString];
    else if ([key isEqualToString:@"editors"])
        token = [[BDSKPersonTagToken alloc] initWithName:BDSKEditorString];
    else if ([key isEqualToString:@"localFiles"])
        token = [[BDSKLinkedFileTagToken alloc] initWithName:BDSKLocalFileString];
    else if ([key isEqualToString:@"remoteURLs"])
        token = [[BDSKLinkedFileTagToken alloc] initWithName:BDSKRemoteURLString];
    else if ([key isEqualToString:@"dateModified"])
        token = [[BDSKDateTagToken alloc] initWithName: BDSKDateModifiedString];
    else if ([key isEqualToString:@"dateAdded"])
        token = [[BDSKDateTagToken alloc] initWithName:BDSKDateAddedString];
    else if ([key isEqualToString:@"date"])
        token = [[BDSKDateTagToken alloc] initWithName:BDSKPubDateString];
    [token setKey:key];
    return token;
}

- (instancetype)initWithName:(NSString *)aName {
    self = [super init];
    if (self) {
        name = [aName copy];
        fontName = nil;
        fontSize = 0.0;
        bold = NSControlStateValueMixed;
        italic = NSControlStateValueMixed;
        persistent = YES;
    }
    return self;
}

- (instancetype)initWithCoder:(NSCoder *)decoder {
    self = [super init];
    if (self) {
        name = [decoder decodeObjectOfClass:[NSString class] forKey:NAME_KEY];
        fontName = [decoder decodeObjectOfClass:[NSString class] forKey:FONTNAME_KEY];
        fontSize = [decoder decodeDoubleForKey:FONTSIZE_KEY];
        bold = [decoder decodeIntegerForKey:BOLD_KEY];
        italic = [decoder decodeIntegerForKey:ITALIC_KEY];
        persistent = YES;
    }
    return self;
}

+ (BOOL)supportsSecureCoding { return YES; }

- (void)encodeWithCoder:(NSCoder *)encoder {
    [encoder encodeObject:name forKey:NAME_KEY];
    [encoder encodeObject:fontName forKey:FONTNAME_KEY];
    [encoder encodeDouble:fontSize forKey:FONTSIZE_KEY];
    [encoder encodeInteger:bold forKey:BOLD_KEY];
    [encoder encodeInteger:italic forKey:ITALIC_KEY];
}

- (id)copyWithZone:(NSZone *)aZone {
    BDSKToken *copy = [[[self class] alloc] initWithName:name];
    [copy setFontName:fontName];
    [copy setFontSize:fontSize];
    [copy setBold:bold];
    [copy setItalic:italic];
    return copy;
}

- (BOOL)isEqual:(id)other {
    return [self isMemberOfClass:[other class]] &&
           equalOrNilStrings(name, [other name]) &&
           equalOrNilStrings(fontName, [other fontName]) &&
           fabs(fontSize - [other fontSize]) < 0.00001 &&
           bold == [other bold] && italic == [other italic];
}

- (NSUInteger)hash {
    NSUInteger hash = [name hash];
    hash = PRIME * hash + [fontName hash];
    hash = PRIME * hash + ((NSUInteger)fontSize >> 4) + (bold >> 5) + (italic >> 6);
    return hash;
}

- (NSString *)string {
    return @"";
}

- (NSString *)boxTitle {
    return [NSString stringWithFormat:[self isPersistent] ? NSLocalizedString(@"Options for field: %@", @"Title for template options") : NSLocalizedString(@"Options for available field: %@", @"Title for template options"), [self name]];
}

- (NSAttributedString *)attributedStringWithDefaultAttributes:(NSDictionary *)attributes {
    NSFontManager *fm = [NSFontManager sharedFontManager];
    NSAttributedString *attrString = nil;
    NSMutableDictionary *attrs = [attributes mutableCopy];
    NSFont *font = [attrs objectForKey:NSFontAttributeName];
    NSFontTraitMask traits = [fm traitsOfFont:font];
    BOOL wasBold = (traits & NSBoldFontMask) != 0;
    BOOL wasItalic = (traits & NSItalicFontMask) != 0;
    BOOL useBold = bold == NSControlStateValueMixed ? wasBold : bold;
    BOOL useItalic = italic == NSControlStateValueMixed ? wasItalic : italic;
    
    if (fontName)
        font = [NSFont fontWithName:fontName size:fontSize > 0.0 ? fontSize : [font pointSize]];
    else if (fontSize > 0.0)
        font = [fm convertFont:font toSize:fontSize];
    if (fontName || useBold != wasBold)
        font = [fm convertFont:font toHaveTrait:useBold ? NSBoldFontMask : NSUnboldFontMask];
    if (fontName || useItalic != wasItalic)
        font = [fm convertFont:font toHaveTrait:useItalic ? NSItalicFontMask : NSUnitalicFontMask];
    
    [attrs setObject:font forKey:NSFontAttributeName];
    attrString = [[NSAttributedString alloc] initWithString:[self string] attributes:attrs];
    
    return attrString;
}

- (NSSet *)keysForValuesToObserveForUndo {
    static NSSet *keys = nil;
    if (keys == nil)
        keys = [[NSSet alloc] initWithObjects:FONTNAME_KEY, FONTSIZE_KEY, BOLD_KEY, ITALIC_KEY, nil];
    return keys;
}

- (NSArray *)keyOptions {
    return @[];
}

- (BOOL)setKeys:(NSArray *)keys forOptions:(NSDictionary *)optionKeys {
    NSMutableArray *options = [[self keyOptions] mutableCopy];
    for (NSString *aKey in keys) {
        NSString *option = nil;
        for (option in options)
            if ([[optionKeys objectForKey:option] containsObject:aKey]) break;
        if (option == nil)
            return NO;
        [self setValue:aKey forKey:[option stringByAppendingString:@"Key"]];
        [options removeObject:option];
    }
    return YES;
}

@end

#pragma mark -

@implementation BDSKTagToken

@synthesize key;

- (instancetype)initWithName:(NSString *)aName {
    self = [super initWithName:aName];
    if (self) {
        key = nil;
    }
    return self;
}

- (instancetype)initWithCoder:(NSCoder *)decoder {
    self = [super initWithCoder:decoder];
    if (self) {
        key = [decoder decodeObjectOfClass:[NSString class] forKey:KEY_KEY];
    }
    return self;
}

+ (BOOL)supportsSecureCoding { return YES; }

- (void)encodeWithCoder:(NSCoder *)encoder {
    [super encodeWithCoder:encoder];
    [encoder encodeObject:key forKey:KEY_KEY];
}

- (id)copyWithZone:(NSZone *)aZone {
    BDSKTagToken *copy = [super copyWithZone:aZone];
    [copy setKey:key];
    return copy;
}

- (BOOL)isEqual:(id)other {
    return [self isMemberOfClass:[other class]] &&
           equalOrNilStrings(name, [other name]) &&
           equalOrNilStrings(fontName, [other fontName]) &&
           fabs(fontSize - [other fontSize]) < 0.00001 &&
           bold == [other bold] &&
           italic == [other italic];
}

- (NSUInteger)hash {
    NSUInteger hash = [name hash];
    hash = PRIME * hash + [fontName hash];
    hash = PRIME * hash + ((NSUInteger)fontSize >> 4) + (bold >> 5) + (italic >> 6);
    return hash;
}

- (NSArray *)keys {
    if (key)
        return @[key];
    else
        return @[@"fields", name];
}

- (NSString *)string {
    return [NSString stringWithFormat:@"<$%@/>", [[self keys] componentsJoinedByString:@"."]];
}

@end

#pragma mark -

@implementation BDSKValueTagToken

@synthesize appendingKey, prefix, suffix;

- (instancetype)initWithName:(NSString *)aName {
    self = [super initWithName:aName];
    if (self) {
        appendingKey = nil;
        prefix = nil;
        suffix = nil;
    }
    return self;
}

- (instancetype)initWithCoder:(NSCoder *)decoder {
    self = [super initWithCoder:decoder];
    if (self) {
        appendingKey = [decoder decodeObjectOfClass:[NSString class] forKey:APPENDINGKEY_KEY];
        prefix = [decoder decodeObjectOfClass:[NSString class] forKey:PREFIX_KEY];
        suffix = [decoder decodeObjectOfClass:[NSString class] forKey:SUFFIX_KEY];
    }
    return self;
}

+ (BOOL)supportsSecureCoding { return YES; }

- (void)encodeWithCoder:(NSCoder *)encoder {
    [super encodeWithCoder:encoder];
    [encoder encodeObject:appendingKey forKey:APPENDINGKEY_KEY];
    [encoder encodeObject:prefix forKey:PREFIX_KEY];
    [encoder encodeObject:suffix forKey:SUFFIX_KEY];
}

- (id)copyWithZone:(NSZone *)aZone {
    BDSKValueTagToken *copy = [super copyWithZone:aZone];
    [copy setAppendingKey:appendingKey];
    [copy setPrefix:prefix];
    [copy setSuffix:suffix];
    return copy;
}

- (BOOL)isEqual:(id)other {
    return [super isEqual:other] &&
           equalOrNilStrings(appendingKey, [other appendingKey]) &&
           equalOrNilStrings(prefix, [other prefix]) &&
           equalOrNilStrings(suffix, [other suffix]);
}

- (NSUInteger)hash {
    NSUInteger hash = [super hash];
    hash = PRIME * hash + [appendingKey hash];
    hash = PRIME * hash + [prefix hash];
    hash = PRIME * hash + [suffix hash];
    return hash;
}

- (NSArray *)keys {
    NSMutableArray *keys = [NSMutableArray array];
    
    if (key) {
        [keys addObject:key];
    } else {
        [keys addObject:@"fields"];
        [keys addObject:name];
    }
    if ([appendingKey length])
        [keys addObject:appendingKey];
    return keys;
}

- (NSString *)string {
    NSString *keyPath = [[self keys] componentsJoinedByString:@"."];
    if ([prefix length] || [suffix length]) {
        NSMutableString *string = [NSMutableString stringWithFormat:@"<$%@?>", keyPath];
        if ([prefix length])
            [string appendString:prefix];
        [string appendFormat:@"<$%@/>", keyPath];
        if ([suffix length])
            [string appendString:suffix];
        [string appendFormat:@"</$%@?>", keyPath];
        return string;
    } else {
        return [super string];
    }
}

- (NSSet *)keysForValuesToObserveForUndo {
    static NSSet *keys = nil;
    if (keys == nil) {
        NSMutableSet *mutableKeys = [[super keysForValuesToObserveForUndo] mutableCopy];
        [mutableKeys addObject:APPENDINGKEY_KEY];
        [mutableKeys addObject:PREFIX_KEY];
        [mutableKeys addObject:SUFFIX_KEY];
        keys = [mutableKeys copy];
    }
    return keys;
}

- (NSArray *)keyOptions {
    return @[APPENDING_OPTION];
}

@end

#pragma mark -

@implementation BDSKFieldTagToken

@synthesize casingKey, cleaningKey;

- (instancetype)initWithName:(NSString *)aName {
    self = [super initWithName:aName];
    if (self) {
        casingKey = nil;
        cleaningKey = nil;
    }
    return self;
}

- (instancetype)initWithCoder:(NSCoder *)decoder {
    self = [super initWithCoder:decoder];
    if (self) {
        casingKey = [decoder decodeObjectOfClass:[NSString class] forKey:CASINGKEY_KEY];
        cleaningKey = [decoder decodeObjectOfClass:[NSString class] forKey:CLEANINGKEY_KEY];
    }
    return self;
}

+ (BOOL)supportsSecureCoding { return YES; }

- (void)encodeWithCoder:(NSCoder *)encoder {
    [super encodeWithCoder:encoder];
    [encoder encodeObject:casingKey forKey:CASINGKEY_KEY];
    [encoder encodeObject:cleaningKey forKey:CLEANINGKEY_KEY];
}

- (id)copyWithZone:(NSZone *)aZone {
    BDSKFieldTagToken *copy = [super copyWithZone:aZone];
    [copy setCasingKey:casingKey];
    [copy setCleaningKey:cleaningKey];
    return copy;
}

- (BOOL)isEqual:(id)other {
    return [super isEqual:other] &&
           equalOrNilStrings(casingKey, [other casingKey]) &&
           equalOrNilStrings(cleaningKey, [other cleaningKey]);
}

- (NSUInteger)hash {
    NSUInteger hash = [super hash];
    hash = PRIME * hash + [casingKey hash];
    hash = PRIME * hash + [cleaningKey hash];
    return hash;
}

- (NSArray *)keys {
    NSMutableArray *keys = [NSMutableArray array];
    
    if (key) {
        [keys addObject:key];
    } else {
        [keys addObject:@"fields"];
        [keys addObject:name];
    }
    if ([casingKey length])
        [keys addObject:casingKey];
    if ([cleaningKey length])
        [keys addObject:cleaningKey];
    if ([appendingKey length])
        [keys addObject:appendingKey];
    return keys;
}

- (NSString *)string {
    NSString *keyPath = [[self keys] componentsJoinedByString:@"."];
    if ([prefix length] || [suffix length]) {
        NSMutableString *string = [NSMutableString stringWithFormat:@"<$%@?>", keyPath];
        if ([prefix length])
            [string appendString:prefix];
        [string appendFormat:@"<$%@/>", keyPath];
        if ([suffix length])
            [string appendString:suffix];
        [string appendFormat:@"</$%@?>", keyPath];
        return string;
    } else {
        return [super string];
    }
}

- (NSSet *)keysForValuesToObserveForUndo {
    static NSSet *keys = nil;
    if (keys == nil) {
        NSMutableSet *mutableKeys = [[super keysForValuesToObserveForUndo] mutableCopy];
        [mutableKeys addObject:CASINGKEY_KEY];
        [mutableKeys addObject:CLEANINGKEY_KEY];
        keys = [mutableKeys copy];
    }
    return keys;
}

- (NSArray *)keyOptions {
    return @[CASING_OPTION, CLEANING_OPTION, APPENDING_OPTION];
}

@end

#pragma mark -

@implementation BDSKURLTagToken

@synthesize urlFormatKey;

- (instancetype)initWithName:(NSString *)aName {
    self = [super initWithName:aName];
    if (self) {
        urlFormatKey = [aName isLocalFileField] ? @"path" : @"absoluteString";
    }
    return self;
}

- (instancetype)initWithCoder:(NSCoder *)decoder {
    self = [super initWithCoder:decoder];
    if (self) {
        urlFormatKey = [decoder decodeObjectOfClass:[NSString class] forKey:URLFORMATKEY_KEY];
    }
    return self;
}

+ (BOOL)supportsSecureCoding { return YES; }

- (void)encodeWithCoder:(NSCoder *)encoder {
    [super encodeWithCoder:encoder];
    [encoder encodeObject:urlFormatKey forKey:URLFORMATKEY_KEY];
}

- (id)copyWithZone:(NSZone *)aZone {
    BDSKURLTagToken *copy = [super copyWithZone:aZone];
    [copy setUrlFormatKey:urlFormatKey];
    return copy;
}

- (BOOL)isEqual:(id)other {
    return [super isEqual:other] &&
           equalOrNilStrings(urlFormatKey, [other urlFormatKey]);
}

- (NSUInteger)hash {
    NSUInteger hash = [super hash];
    hash = PRIME * hash + [urlFormatKey hash];
    return hash;
}

- (NSArray *)keys {
    NSMutableArray *keys = [NSMutableArray array];
    
    if (key) {
        [keys addObject:key];
    } else {
        [keys addObject:@"urls"];
        [keys addObject:name];
    }
    if ([urlFormatKey length])
        [keys addObject:urlFormatKey];
    if ([casingKey length])
        [keys addObject:casingKey];
    if ([cleaningKey length])
        [keys addObject:cleaningKey];
    if ([appendingKey length])
        [keys addObject:appendingKey];
    return keys;
}

- (NSSet *)keysForValuesToObserveForUndo {
    static NSSet *keys = nil;
    if (keys == nil) {
        NSMutableSet *mutableKeys = [[super keysForValuesToObserveForUndo] mutableCopy];
        [mutableKeys addObject:URLFORMATKEY_KEY];
        keys = [mutableKeys copy];
    }
    return keys;
}

- (NSArray *)keyOptions {
    return @[URLFORMAT_OPTION, CASING_OPTION, CLEANING_OPTION, APPENDING_OPTION];
}

- (BOOL)setKeys:(NSArray *)keys forOptions:(NSDictionary *)optionKeys {
    NSInteger i = 0, j, count = [keys count];
    NSMutableArray *options = [[self keyOptions] mutableCopy];
    for (i = 0; i < count; i++) {
        NSString *option = nil;
        NSString *aKey = [keys objectAtIndex:i];
        if ([aKey isEqualToString:@"path"]) {
            for (j = MIN(count, i + 3); j > i; j--) {
                aKey = j == i + 1 ? [keys objectAtIndex:i] : [[keys subarrayWithRange:NSMakeRange(i, j - i)] componentsJoinedByString:@"."];
                if ([[optionKeys objectForKey:URLFORMAT_OPTION] containsObject:aKey]) {
                    option = URLFORMAT_OPTION;
                    i = j - 1;
                    break;
                }
            }
        } else {
            for (option in options)
                if ([[optionKeys objectForKey:option] containsObject:aKey]) break;
        }
        if (option == nil)
            return NO;
        [self setValue:aKey forKey:[option stringByAppendingString:@"Key"]];
        [options removeObject:option];
    }
    return YES;
}

@end

#pragma mark -

@implementation BDSKPersonTagToken

@synthesize nameStyleKey, joinStyleKey;

- (instancetype)initWithName:(NSString *)aName {
    self = [super initWithName:aName];
    if (self) {
        nameStyleKey = @"name";
        joinStyleKey = @"@componentsJoinedByCommaAndAnd";
    }
    return self;
}

- (instancetype)initWithCoder:(NSCoder *)decoder {
    self = [super initWithCoder:decoder];
    if (self) {
        nameStyleKey = [decoder decodeObjectOfClass:[NSString class] forKey:NAMESTYLEKEY_KEY];
        joinStyleKey = [decoder decodeObjectOfClass:[NSString class] forKey:JOINSTYLEKEY_KEY];
    }
    return self;
}

+ (BOOL)supportsSecureCoding { return YES; }

- (void)encodeWithCoder:(NSCoder *)encoder {
    [super encodeWithCoder:encoder];
    [encoder encodeObject:nameStyleKey forKey:NAMESTYLEKEY_KEY];
    [encoder encodeObject:joinStyleKey forKey:JOINSTYLEKEY_KEY];
}

- (id)copyWithZone:(NSZone *)aZone {
    BDSKPersonTagToken *copy = [super copyWithZone:aZone];
    [copy setNameStyleKey:nameStyleKey];
    [copy setJoinStyleKey:joinStyleKey];
    return copy;
}

- (BOOL)isEqual:(id)other {
    return [super isEqual:other] &&
           equalOrNilStrings(nameStyleKey, [other nameStyleKey]) &&
           equalOrNilStrings(joinStyleKey, [other joinStyleKey]);
}

- (NSUInteger)hash {
    NSUInteger hash = [super hash];
    hash = PRIME * hash + [nameStyleKey hash];
    hash = PRIME * hash + [joinStyleKey hash];
    return hash;
}

- (NSArray *)keys {
    NSMutableArray *keys = [NSMutableArray array];
    
    if (key) {
        [keys addObject:key];
    } else {
        [keys addObject:@"persons"];
        [keys addObject:name];
    }
    if ([nameStyleKey length])
        [keys addObject:nameStyleKey];
    if ([casingKey length])
        [keys addObject:casingKey];
    if ([cleaningKey length])
        [keys addObject:cleaningKey];
    if ([appendingKey length])
        [keys addObject:appendingKey];
    [keys addObject:joinStyleKey];
    return keys;
}

- (NSSet *)keysForValuesToObserveForUndo {
    static NSSet *keys = nil;
    if (keys == nil) {
        NSMutableSet *mutableKeys = [[super keysForValuesToObserveForUndo] mutableCopy];
        [mutableKeys addObject:NAMESTYLEKEY_KEY];
        [mutableKeys addObject:JOINSTYLEKEY_KEY];
        keys = [mutableKeys copy];
    }
    return keys;
}

- (NSArray *)keyOptions {
    return @[NAMESTYLE_OPTION, JOINSTYLE_OPTION, CASING_OPTION, CLEANING_OPTION, APPENDING_OPTION];
}

- (BOOL)setKeys:(NSArray *)keys forOptions:(NSDictionary *)optionKeys {
    NSMutableArray *options = [[self keyOptions] mutableCopy];
    for (NSString *aKey in keys) {
        NSString *option = nil;
        for (option in options)
            if ([[optionKeys objectForKey:option] containsObject:aKey]) break;
        if (option == nil)
            return NO;
        [self setValue:aKey forKey:[option stringByAppendingString:@"Key"]];
        [options removeObject:option];
    }
    return [options containsObject:JOINSTYLE_OPTION] == NO;
}

@end

#pragma mark -

@implementation BDSKLinkedFileTagToken

@synthesize linkedFileFormatKey, linkedFileJoinStyleKey;

- (instancetype)initWithName:(NSString *)aName {
    self = [super initWithName:aName];
    if (self) {
        linkedFileFormatKey = [aName isEqualToString:BDSKLocalFileString] ? @"path" : @"URL.absoluteString";
        linkedFileJoinStyleKey = @"@firstObject";
    }
    return self;
}

- (instancetype)initWithCoder:(NSCoder *)decoder {
    self = [super initWithCoder:decoder];
    if (self) {
        linkedFileFormatKey = [decoder decodeObjectOfClass:[NSString class] forKey:LINKEDFILEFORMATKEY_KEY];
        linkedFileJoinStyleKey = [decoder decodeObjectOfClass:[NSString class] forKey:LINKEDFILEJOINSTYLEKEY_KEY];
    }
    return self;
}

+ (BOOL)supportsSecureCoding { return YES; }

- (void)encodeWithCoder:(NSCoder *)encoder {
    [super encodeWithCoder:encoder];
    [encoder encodeObject:linkedFileFormatKey forKey:LINKEDFILEFORMATKEY_KEY];
    [encoder encodeObject:linkedFileJoinStyleKey forKey:LINKEDFILEJOINSTYLEKEY_KEY];
}

- (id)copyWithZone:(NSZone *)aZone {
    BDSKLinkedFileTagToken *copy = [super copyWithZone:aZone];
    [copy setLinkedFileFormatKey:linkedFileFormatKey];
    [copy setLinkedFileJoinStyleKey:linkedFileJoinStyleKey];
    return copy;
}

- (BOOL)isEqual:(id)other {
    return [super isEqual:other] &&
           equalOrNilStrings(linkedFileFormatKey, [other linkedFileFormatKey]) &&
           equalOrNilStrings(linkedFileJoinStyleKey, [other linkedFileJoinStyleKey]);
}

- (NSUInteger)hash {
    NSUInteger hash = [super hash];
    hash = PRIME * hash + [linkedFileFormatKey hash];
    hash = PRIME * hash + [linkedFileJoinStyleKey hash];
    return hash;
}

- (NSArray *)keys {
    NSMutableArray *keys = [NSMutableArray array];
    
    if (key) {
        [keys addObject:key];
    } else {
        // shouldn't happen
        [keys addObject:@"fields"];
        [keys addObject:name];
    }
    if ([linkedFileFormatKey length])
        [keys addObject:linkedFileFormatKey];
    if ([appendingKey length])
        [keys addObject:appendingKey];
    [keys addObject:linkedFileJoinStyleKey];
    return keys;
}

- (NSSet *)keysForValuesToObserveForUndo {
    static NSSet *keys = nil;
    if (keys == nil) {
        NSMutableSet *mutableKeys = [[super keysForValuesToObserveForUndo] mutableCopy];
        [mutableKeys addObject:LINKEDFILEFORMATKEY_KEY];
        [mutableKeys addObject:LINKEDFILEJOINSTYLEKEY_KEY];
        keys = [mutableKeys copy];
    }
    return keys;
}

- (NSArray *)keyOptions {
    return @[LINKEDFILEFORMAT_OPTION, LINKEDFILEJOINSTYLE_OPTION, APPENDING_OPTION];
}

- (BOOL)setKeys:(NSArray *)keys forOptions:(NSDictionary *)optionKeys {
    NSInteger i = 0, j, count = [keys count];
    NSMutableArray *options = [[self keyOptions] mutableCopy];
    for (i = 0; i < count; i++) {
        NSString *option = nil;
        NSString *aKey = [keys objectAtIndex:i];
        if ([aKey isEqualToString:@"path"] || [aKey isEqualToString:@"URL"]) {
            for (j = MIN(count, i + 3); j > i; j--) {
                aKey = j == i + 1 ? [keys objectAtIndex:i] : [[keys subarrayWithRange:NSMakeRange(i, j - i)] componentsJoinedByString:@"."];
                if ([[optionKeys objectForKey:LINKEDFILEFORMAT_OPTION] containsObject:aKey]) {
                    option = LINKEDFILEFORMAT_OPTION;
                    i = j - 1;
                    break;
                }
            }
        } else {
            for (option in options)
                if ([[optionKeys objectForKey:option] containsObject:aKey]) break;
        }
        if (option == nil)
            return NO;
        [self setValue:aKey forKey:[option stringByAppendingString:@"Key"]];
        [options removeObject:option];
    }
    return [options containsObject:LINKEDFILEJOINSTYLE_OPTION] == NO;
}

@end

#pragma mark -

@implementation BDSKDateTagToken

@synthesize dateFormatKey;

- (instancetype)initWithName:(NSString *)aName {
    self = [super initWithName:aName];
    if (self) {
        dateFormatKey = @"description";
    }
    return self;
}

- (instancetype)initWithCoder:(NSCoder *)decoder {
    self = [super initWithCoder:decoder];
    if (self) {
        dateFormatKey = [decoder decodeObjectOfClass:[NSString class] forKey:DATEFORMATKEY_KEY];
    }
    return self;
}

+ (BOOL)supportsSecureCoding { return YES; }

- (void)encodeWithCoder:(NSCoder *)encoder {
    [super encodeWithCoder:encoder];
    [encoder encodeObject:dateFormatKey forKey:DATEFORMATKEY_KEY];
}

- (id)copyWithZone:(NSZone *)aZone {
    BDSKDateTagToken *copy = [super copyWithZone:aZone];
    [copy setDateFormatKey:dateFormatKey];
    return copy;
}

- (BOOL)isEqual:(id)other {
    return [super isEqual:other] &&
           equalOrNilStrings(dateFormatKey, [other dateFormatKey]);
}

- (NSUInteger)hash {
    NSUInteger hash = [super hash];
    hash = PRIME * hash + [dateFormatKey hash];
    return hash;
}

- (NSArray *)keys {
    NSMutableArray *keys = [NSMutableArray array];
    
    if (key) {
        [keys addObject:key];
    } else {
        [keys addObject:@"fields"];
        [keys addObject:name];
    }
    if ([dateFormatKey length])
        [keys addObject:dateFormatKey];
    if ([casingKey length])
        [keys addObject:casingKey];
    if ([cleaningKey length])
        [keys addObject:cleaningKey];
    if ([appendingKey length])
        [keys addObject:appendingKey];
    return keys;
}

- (NSSet *)keysForValuesToObserveForUndo {
    static NSSet *keys = nil;
    if (keys == nil) {
        NSMutableSet *mutableKeys = [[super keysForValuesToObserveForUndo] mutableCopy];
        [mutableKeys addObject:DATEFORMATKEY_KEY];
        keys = [mutableKeys copy];
    }
    return keys;
}

- (NSArray *)keyOptions {
    return @[DATEFORMAT_OPTION, CASING_OPTION, CLEANING_OPTION, APPENDING_OPTION];
}

@end

#pragma mark -

@implementation BDSKNumberTagToken

@synthesize counterStyleKey, counterCasingKey;

- (instancetype)initWithName:(NSString *)aName {
    self = [super initWithName:aName];
    if (self) {
        counterStyleKey = nil;
        counterCasingKey = nil;
    }
    return self;
}

- (instancetype)initWithCoder:(NSCoder *)decoder {
    self = [super initWithCoder:decoder];
    if (self) {
        counterStyleKey = [decoder decodeObjectOfClass:[NSString class] forKey:COUNTERSTYLEKEY_KEY];
        counterCasingKey = [decoder decodeObjectOfClass:[NSString class] forKey:COUNTERCASINGKEY_KEY];
    }
    return self;
}

+ (BOOL)supportsSecureCoding { return YES; }

- (void)encodeWithCoder:(NSCoder *)encoder {
    [super encodeWithCoder:encoder];
    [encoder encodeObject:counterStyleKey forKey:COUNTERSTYLEKEY_KEY];
    [encoder encodeObject:counterCasingKey forKey:COUNTERCASINGKEY_KEY];
}

- (id)copyWithZone:(NSZone *)aZone {
    BDSKNumberTagToken *copy = [super copyWithZone:aZone];
    [copy setCounterStyleKey:counterStyleKey];
    [copy setCounterCasingKey:counterCasingKey];
    return copy;
}

- (BOOL)isEqual:(id)other {
    return [super isEqual:other] &&
           equalOrNilStrings(counterStyleKey, [other counterStyleKey]) &&
           equalOrNilStrings(counterCasingKey, [other counterCasingKey]);
}

- (NSUInteger)hash {
    NSUInteger hash = [super hash];
    hash = PRIME * hash + [counterStyleKey hash];
    hash = PRIME * hash + [counterCasingKey hash];
    return hash;
}

- (NSArray *)keys {
    NSMutableArray *keys = [NSMutableArray array];
    
    if (key) {
        [keys addObject:key];
    } else {
        [keys addObject:@"fields"];
        [keys addObject:name];
    }
    if ([counterStyleKey length])
        [keys addObject:counterStyleKey];
    if ([counterCasingKey length])
        [keys addObject:counterCasingKey];
    return keys;
}

- (NSString *)string {
    return [NSString stringWithFormat:@"<$%@/>", [[self keys] componentsJoinedByString:@"."]];
}

- (NSSet *)keysForValuesToObserveForUndo {
    static NSSet *keys = nil;
    if (keys == nil) {
        NSMutableSet *mutableKeys = [[super keysForValuesToObserveForUndo] mutableCopy];
        [mutableKeys addObject:COUNTERSTYLEKEY_KEY];
        [mutableKeys addObject:COUNTERCASINGKEY_KEY];
        keys = [mutableKeys copy];
    }
    return keys;
}

- (NSArray *)keyOptions {
    return @[COUNTERSTYLE_OPTION, COUNTERCASING_OPTION];
}

@end

#pragma mark -

@implementation BDSKTextToken

@dynamic name;
@synthesize field, altText;

+ (NSSet *)keyPathsForValuesAffectingValueForKey:(NSString *)key {
    NSSet *keyPaths = [super keyPathsForValuesAffectingValueForKey:key];
    if ([key isEqualToString:@"boxTitle"])
        keyPaths = [keyPaths setByAddingObjectsFromSet:[NSSet setWithObjects:@"name", nil]];
    return keyPaths;
}

- (instancetype)initWithName:(NSString *)aName {
    self = [super initWithName:aName];
    if (self) {
        field = nil;
        altText = nil;
    }
    return self;
}

- (instancetype)initWithCoder:(NSCoder *)decoder {
    self = [super initWithCoder:decoder];
    if (self) {
        field = [decoder decodeObjectOfClass:[NSString class] forKey:FIELD_KEY];
        altText = [decoder decodeObjectOfClass:[NSString class] forKey:ALTTEXT_KEY];
    }
    return self;
}

+ (BOOL)supportsSecureCoding { return YES; }

- (void)encodeWithCoder:(NSCoder *)encoder {
    [super encodeWithCoder:encoder];
    [encoder encodeObject:field forKey:FIELD_KEY];
    [encoder encodeObject:altText forKey:ALTTEXT_KEY];
}

- (id)copyWithZone:(NSZone *)aZone {
    BDSKTextToken *copy = [super copyWithZone:aZone];
    [copy setField:field];
    [copy setAltText:altText];
    return copy;
}

- (BOOL)isEqual:(id)other {
    return [super isEqual:other] &&
           equalOrNilStrings(field, [other field]) &&
           equalOrNilStrings(altText, [other altText]);
}

- (NSUInteger)hash {
    NSUInteger hash = [super hash];
    hash = PRIME * hash + [field hash];
    hash = PRIME * hash + [altText hash];
    return hash;
}

- (NSString *)name {
    return name;
}

- (void)setName:(NSString *)newName {
    if (name != newName) {
        name = newName ?: @"";
    }
}

- (NSString *)boxTitle {
    return [NSString stringWithFormat:[self isPersistent] ? NSLocalizedString(@"Options for available text: %@", @"Title for template options") : NSLocalizedString(@"Options for text: %@", @"Title for template options"), [self name]];
}

- (NSString *)string {
    if ([field length]) {
        NSMutableString *string = [NSMutableString stringWithFormat:@"<$fields.%@?>%@", field, name];
        if ([altText length])
            [string appendFormat:@"<?$fields.%@?>%@", field, altText];
        [string appendFormat:@"</$fields.%@?>", field];
        return string;
    } else {
        return name;
    }
}

- (NSSet *)keysForValuesToObserveForUndo {
    static NSSet *keys = nil;
    if (keys == nil) {
        NSMutableSet *mutableKeys = [[super keysForValuesToObserveForUndo] mutableCopy];
        [mutableKeys addObject:NAME_KEY];
        [mutableKeys addObject:FIELD_KEY];
        [mutableKeys addObject:ALTTEXT_KEY];
        keys = [mutableKeys copy];
    }
    return keys;
}

@end
