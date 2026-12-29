//
//  BDSKMacroResolver.h
//  Bibdesk
//
//  Created by Christiaan Hofman on 3/20/06.
/*
 This software is Copyright (c) 2006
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

extern NSString * const BDSKMacroResolverTypeKey;
extern NSString * const BDSKMacroResolverMacroKey;
extern NSString * const BDSKMacroResolverOldMacroKey;
extern NSString * const BDSKMacroResolverNewMacroKey;

extern NSString * const BDSKMacroResolverAddType;
extern NSString * const BDSKMacroResolverRemoveType;
extern NSString * const BDSKMacroResolverChangeType;
extern NSString * const BDSKMacroResolverRenameType;
extern NSString * const BDSKMacroResolverSetType;

@class BibDocument;
@protocol BDSKOwner;

@interface BDSKMacroResolver : NSObject {
    NSMapTable<NSString *, NSString *> *macroDefinitions;
    __weak id<BDSKOwner>owner;
    unsigned long long modification;
}

@property (class, nonatomic, readonly) BDSKMacroResolver *defaultMacroResolver;

- (instancetype)initWithOwner:(nullable id<BDSKOwner>)anOwner NS_DESIGNATED_INITIALIZER;

@property (nonatomic, nullable, readonly) id<BDSKOwner> owner;

@property (nonatomic, nullable, readonly) NSUndoManager *undoManager;

@property (nonatomic, readonly) NSString *bibTeXString;

@property (nonatomic, null_resettable,  copy) NSMapTable<NSString *, NSString *> *macroDefinitions;

// returns global definitions + local overrides
@property (nonatomic, readonly) NSMapTable<NSString *, NSString *> *allMacroDefinitions;

- (nullable NSString *)valueOfMacro:(NSString *)macro;
// these use undo
- (void)setMacro:(NSString *)macro toValue:(nullable NSString *)value;
- (void)changeMacro:(NSString *)oldMacro to:(NSString *)newMacro;

- (BOOL)string:(NSString *)string dependsOnMacro:(NSString *)macro;
- (BOOL)string:(NSString *)string dependsOnMacro:(NSString *)macro inMacroDefinitions:(nullable NSMapTable<NSString *, NSString *> *)dictionary;

@property (nonatomic, readonly) unsigned long long modification;

@end

NS_ASSUME_NONNULL_END
