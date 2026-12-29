//
//  BDSKToken.h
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

NS_ASSUME_NONNULL_BEGIN

extern NSString * const BDSKRichTextString;

@interface BDSKToken : NSObject <NSCopying, NSSecureCoding> {
    NSString *name;
    BOOL persistent;
    NSString *fontName;
    CGFloat fontSize;
    NSControlStateValue bold;
    NSControlStateValue italic;
}

+ (instancetype)tokenWithName:(NSString *)name;
+ (nullable instancetype)tokenWithKey:(NSString *)key;

- (instancetype)initWithName:(NSString *)aName NS_DESIGNATED_INITIALIZER;
- (instancetype)initWithCoder:(NSCoder *)coder NS_DESIGNATED_INITIALIZER;
- (instancetype)init NS_UNAVAILABLE;

@property (nonatomic, readonly) NSString *name;

@property (nonatomic, readonly) NSString *boxTitle;
@property (nonatomic, getter=isPersistent) BOOL persistent;

@property (nonatomic, nullable, strong) NSString *fontName;
@property (nonatomic) CGFloat fontSize;
@property (nonatomic) NSControlStateValue bold;
@property (nonatomic) NSControlStateValue italic;

@property (nonatomic, readonly) NSString *string;

- (NSAttributedString *)attributedStringWithDefaultAttributes:(NSDictionary<NSString *, id> *)attributes;

@property (nonatomic, readonly) NSSet<NSString *> *keysForValuesToObserveForUndo;

@property (nonatomic, readonly) NSArray<NSString *> *keyOptions;

- (BOOL)setKeys:(NSArray<NSString *> *)keys forOptions:(NSDictionary<NSString *, NSSet<NSString *> *> *)optionKeys;

@end

#pragma mark -

@interface BDSKTagToken : BDSKToken {
    NSString *key;
}

@property (nonatomic, nullable, strong) NSString *key;

@end

#pragma mark -

@interface BDSKValueTagToken : BDSKTagToken {
    NSString *appendingKey;
    NSString *prefix;
    NSString *suffix;
}

@property (nonatomic, nullable, strong) NSString *appendingKey;
@property (nonatomic, nullable, strong) NSString *prefix;
@property (nonatomic, nullable, strong) NSString *suffix;

@end

#pragma mark -

@interface BDSKFieldTagToken : BDSKValueTagToken {
    NSString *casingKey;
    NSString *cleaningKey;
}

@property (nonatomic, nullable, strong) NSString *casingKey;
@property (nonatomic, nullable, strong) NSString *cleaningKey;

@end

#pragma mark -

@interface BDSKURLTagToken : BDSKFieldTagToken {
    NSString *urlFormatKey;
}

@property (nonatomic, strong) NSString *urlFormatKey;

@end

#pragma mark -

@interface BDSKPersonTagToken : BDSKFieldTagToken {
    NSString *nameStyleKey;
    NSString *joinStyleKey;
}

@property (nonatomic, strong) NSString *nameStyleKey;
@property (nonatomic, strong) NSString *joinStyleKey;

@end

#pragma mark -

@interface BDSKLinkedFileTagToken : BDSKValueTagToken {
    NSString *linkedFileFormatKey;
    NSString *linkedFileJoinStyleKey;
}

@property (nonatomic, strong) NSString *linkedFileFormatKey;
@property (nonatomic, strong) NSString *linkedFileJoinStyleKey;

@end

#pragma mark -

@interface BDSKDateTagToken : BDSKFieldTagToken {
    NSString *dateFormatKey;
}

@property (nonatomic, strong) NSString *dateFormatKey;

@end

#pragma mark -

@interface BDSKNumberTagToken : BDSKTagToken {
    NSString *counterStyleKey;
    NSString *counterCasingKey;
}

@property (nonatomic, nullable, strong) NSString *counterStyleKey;
@property (nonatomic, nullable, strong) NSString *counterCasingKey;

@end

#pragma mark -

@interface BDSKTextToken : BDSKToken {
    NSString *field;
    NSString *altText;
}

@property (nonatomic, strong) NSString *name;
@property (nonatomic, nullable, strong) NSString *field;
@property (nonatomic, nullable, strong) NSString *altText;

@end

NS_ASSUME_NONNULL_END
