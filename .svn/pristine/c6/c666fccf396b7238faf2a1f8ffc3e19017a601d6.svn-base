//
//  BDSKScriptHook.h
//  Bibdesk
//
//  Created by Christiaan Hofman on 17/10/05.
/*
 This software is Copyright (c) 2005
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

extern NSString * const BDSKScriptHookNameCloseEditorWindow;
extern NSString * const BDSKScriptHookNameChangeField;
extern NSString * const BDSKScriptHookNameAddFile;
extern NSString * const BDSKScriptHookNameRemoveFile;
extern NSString * const BDSKScriptHookNameWillAutoFile;
extern NSString * const BDSKScriptHookNameDidAutoFile;
extern NSString * const BDSKScriptHookNameWillGenerateCiteKey;
extern NSString * const BDSKScriptHookNameDidGenerateCiteKey;
extern NSString * const BDSKScriptHookNameImportPublications;
extern NSString * const BDSKScriptHookNameWillDeletePublications;
extern NSString * const BDSKScriptHookNameSaveDocument;
extern NSString * const BDSKScriptHookNameOpenDocument;
extern NSString * const BDSKScriptHookNameRevertDocument;

@class BibItem;

@interface BDSKScriptHook : NSObject {
	NSString *name;
	NSString *uniqueID;
    NSUserAppleScriptTask *script;
	NSString *field;
	NSArray<NSString *> *oldValues;
	NSArray<NSString *> *values;
    BOOL cancelled;
    NSDocument *document;
}

+ (nullable BDSKScriptHook *)scriptHookWithUniqueID:(NSString *)uniqueID;

+ (nullable BDSKScriptHook *)newWithName:(NSString *)name;

- (instancetype)initWithName:(NSString *)aName script:(NSUserAppleScriptTask *)aScript NS_DESIGNATED_INITIALIZER;
- (instancetype)init NS_UNAVAILABLE;

@property (nonatomic, readonly) NSString *name;
@property (nonatomic, readonly) NSString *uniqueID;
@property (nonatomic, nullable, strong) NSString *field;
@property (nonatomic, nullable, strong) NSArray<NSString *> *oldValues;
@property (nonatomic,nullable,  strong) NSArray<NSString *> *values;
@property (nonatomic) BOOL cancelled;
@property (nonatomic, strong) NSDocument *document;
@property (nonatomic, readonly) NSUserAppleScriptTask *script;

- (void)runWithPublications:(nullable NSArray<BibItem *> *)items completionHandler:(void (^ _Nullable)(BOOL cancelled))handler;

@end

NS_ASSUME_NONNULL_END
