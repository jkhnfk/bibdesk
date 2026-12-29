//
//  BDSKAppController+Scripting.h
//  BibDesk
//
//  Created by Sven-S. Porst on Sat Jul 10 2004.
/*
 This software is Copyright (c) 2004
 Sven-S. Porst. All rights reserved.
 
 Redistribution and use in source and binary forms, with or without
 modification, are permitted provided that the following conditions
 are met:
 
 - Redistributions of source code must retain the above copyright
 notice, this list of conditions and the following disclaimer.
 
 - Redistributions in binary form must reproduce the above copyright
 notice, this list of conditions and the following disclaimer in
 the documentation and/or other materials provided with the
 distribution.
 
 - Neither the name of Sven-S. Porst nor the names of any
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
#import "BDSKAppController.h"

NS_ASSUME_NONNULL_BEGIN

@class BDSKScriptHook, BDSKMacro, BDSKBookmark, BDSKSearchBookmark, BDSKTypeInfo, BDSKFieldInfo, BDSKTemplate, BDSKServerInfo;

@interface BDSKAppController (Scripting) 

@property (nonatomic, nullable, readonly) NSString *papersFolder;

@property (nonatomic, readonly) NSString *citeKeyFormat;
@property (nonatomic, readonly) NSString *localFileFormat;

@property (nonatomic, readonly) NSArray<NSString *> *allTypes;

@property (nonatomic, readonly) NSArray<NSString *> *allFieldNames;

@property (nonatomic, readonly) id clipboard;

- (nullable BDSKScriptHook *)valueInScriptHooksWithUniqueID:(NSString *)uniqueID;

- (BDSKMacro *)valueInMacrosWithName:(NSString *)name;
@property (nonatomic, readonly) NSArray<BDSKMacro *> *macros;

@property (nonatomic, readonly) NSArray<BDSKBookmark *> *bookmarks;
- (void)insertObject:(BDSKBookmark *)bookmark inBookmarksAtIndex:(NSUInteger)anIndex;
- (void)removeObjectFromBookmarksAtIndex:(NSUInteger)anIndex;

@property (nonatomic, readonly) NSArray<BDSKSearchBookmark *> *searchBookmarks;
- (void)insertObject:(BDSKSearchBookmark *)bookmark inSearchBookmarksAtIndex:(NSUInteger)anIndex;
- (void)removeObjectFromSearchBookmarksAtIndex:(NSUInteger)anIndex;

@property (nonatomic, readonly) NSArray<NSString *> *templateNames;

- (BOOL)application:(NSApplication *)sender delegateHandlesKey:(NSString *)key;

@end

@interface NSObject (Scripting)

- (BDSKTypeInfo *)valueInTypeInfosWithName:(NSString *)name;
@property (nonatomic, readonly) NSArray<BDSKTypeInfo *> *typeInfos;

- (BDSKFieldInfo *)valueInFieldInfosWithName:(NSString *)name;
@property (nonatomic, readonly) NSArray<BDSKFieldInfo *> *fieldInfos;

- (BDSKTemplate *)valueInTemplatesWithName:(NSString *)name;
@property (nonatomic, readonly) NSArray<BDSKTemplate *> *templates;

- (BDSKServerInfo *)valueInServerInfosWithName:(NSString *)name;
@property (nonatomic, readonly) NSArray<BDSKServerInfo *> *serverInfos;

@end

NS_ASSUME_NONNULL_END
