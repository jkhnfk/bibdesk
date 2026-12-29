//
//  NSURL_BDSKExtensions.h
//  Bibdesk
//
//  Created by Adam Maxwell on 12/19/05.
/*
 This software is Copyright (c) 2005
 Adam Maxwell. All rights reserved.
 
 Redistribution and use in source and binary forms, with or without
 modification, are permitted provided that the following conditions
 are met:
 
 - Redistributions of source code must retain the above copyright
 notice, this list of conditions and the following disclaimer.
 
 - Redistributions in binary form must reproduce the above copyright
 notice, this list of conditions and the following disclaimer in
 the documentation and/or other materials provided with the
 distribution.
 
 - Neither the name of Adam Maxwell nor the names of any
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

@interface NSURL (BDSKExtensions)

@property (nonatomic, nullable, readonly) NSURL *fileURLByStrictlyResolvingAliases;
@property (nonatomic, nullable, readonly) NSURL *fileURLByResolvingAliases;
@property (nonatomic, nullable, readonly) NSURL *fileURLByResolvingAliasesInContainer;

+ (nullable NSURL *)fileURLWithAliasData:(NSData *)aliasData bookmarkData:(NSData *)bmData;
+ (nullable NSURL *)fileURLNoUIWithAliasData:(NSData *)aliasData bookmarkData:(NSData *)bmData;

+ (nullable NSURL *)URLWithStringByNormalizingPercentEscapes:(NSString *)string;
+ (nullable NSURL *)URLWithStringByNormalizingPercentEscapes:(NSString *)string baseURL:(nullable NSURL *)baseURL;
@property (class, nonatomic, readonly) NSCharacterSet *illegalURLCharacterSet;

@property (nonatomic, readonly) BOOL canConnect;

- (BOOL)hasDomain:(NSString *)domain;
- (BOOL)hasFirstPathComponent:(NSString *)pathComponent;

@property (nonatomic, nullable, readonly) NSArray<NSDictionary<NSString *, id> *> *SkimNotes;
@property (nonatomic, nullable, readonly) NSString *textSkimNotes;
@property (nonatomic, nullable, readonly) NSAttributedString *richTextSkimNotes;
@property (nonatomic, nullable, readonly) NSArray<NSDictionary<NSString *, id> *> *scriptingSkimNotes;

@property (nonatomic) NSInteger finderLabel;
@property (nonatomic, nullable, readonly) NSArray<NSString *> *openMetaTags;
@property (nonatomic, readonly) double openMetaRating;

@property (nonatomic, readonly) NSData *md5Hash;

@property (nonatomic, readonly) NSAttributedString *linkedText;
@property (nonatomic, readonly) NSAttributedString *linkedFileName;
@property (nonatomic, readonly) NSAttributedString *icon;
@property (nonatomic, readonly) NSAttributedString *smallIcon;
@property (nonatomic, readonly) NSAttributedString *linkedIcon;
@property (nonatomic, readonly) NSAttributedString *linkedSmallIcon;

@end

NS_ASSUME_NONNULL_END
