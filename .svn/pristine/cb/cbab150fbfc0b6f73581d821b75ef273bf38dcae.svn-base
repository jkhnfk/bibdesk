//
//  BibDocument+Scripting.h
//  BibDesk
//
//  Created by Sven-S. Porst on Thu Jul 08 2004.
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

#import "BibDocument.h"

NS_ASSUME_NONNULL_BEGIN

@class BDSKMacro, BDSKInfo, BDSKGroup, BDSKStaticGroup, BDSKSmartGroup, BDSKCategoryGroup, BDSKURLGroup, BDSKScriptGroup, BDSKSearchGroup, BDSKSharedGroup, BDSKLibraryGroup, BDSKLastImportGroup, BDSKWebGroup;

@interface BibDocument (Scripting) 

- (nullable id)valueInScriptingPublicationsWithUniqueID:(NSString *)uniqueID;
@property (nonatomic, readonly) NSArray<BibItem *> *scriptingPublications;
- (void)insertObject:(BibItem *)pub inScriptingPublicationsAtIndex:(NSUInteger)idx;
- (void)removeObjectFromScriptingPublicationsAtIndex:(NSUInteger)idx;

- (BDSKMacro *)valueInMacrosWithName:(NSString *)name;
@property (nonatomic, readonly) NSArray<BDSKMacro *> *macros;

- (BDSKInfo *)valueInInfosWithName:(NSString *)aName;
@property (nonatomic, readonly) NSArray<BDSKInfo *> *infos;

@property (nonatomic, readonly) NSArray<BibAuthor *> *authors;
- (nullable BibAuthor *)valueInAuthorsWithName:(NSString *)name;

@property (nonatomic, readonly) NSArray<BibAuthor *> *editors;
- (nullable BibAuthor *)valueInEditorsWithName:(NSString *)name;

@property (nonatomic, readonly) NSArray<BDSKGroup *> *scriptingGroups;
- (nullable BDSKGroup *)valueInScriptingGroupsWithUniqueID:(NSString *)aUniqueID;
- (nullable BDSKGroup *)valueInScriptingGroupsWithName:(NSString *)name;
- (void)insertObject:(BDSKGroup *)group inScriptingGroupsAtIndex:(NSUInteger)idx;
- (void)removeObjectFromScriptingGroupsAtIndex:(NSUInteger)idx;

@property (nonatomic, readonly) NSArray<BDSKStaticGroup *> *staticGroups;
- (nullable BDSKStaticGroup *)valueInStaticGroupsWithUniqueID:(NSString *)aUniqueID;
- (nullable BDSKStaticGroup *)valueInStaticGroupsWithName:(NSString *)name;
- (void)insertObject:(BDSKStaticGroup *)group inStaticGroupsAtIndex:(NSUInteger)idx;
- (void)removeObjectFromStaticGroupsAtIndex:(NSUInteger)idx;

@property (nonatomic, readonly) NSArray<BDSKSmartGroup *> *smartGroups;
- (nullable BDSKSmartGroup *)valueInSmartGroupsWithUniqueID:(NSString *)aUniqueID;
- (nullable BDSKSmartGroup *)valueInSmartGroupsWithName:(NSString *)name;
- (void)insertObject:(BDSKSmartGroup *)group inSmartGroupsAtIndex:(NSUInteger)idx;
- (void)removeObjectFromSmartGroupsAtIndex:(NSUInteger)idx;

@property (nonatomic, readonly) NSArray<BDSKCategoryGroup *> *fieldGroups;
- (nullable BDSKCategoryGroup *)valueInFieldGroupsWithUniqueID:(NSString *)aUniqueID;
- (nullable BDSKCategoryGroup *)valueInFieldGroupsWithName:(NSString *)name;

@property (nonatomic, readonly) NSArray<BDSKURLGroup *> *externalFileGroups;
- (nullable BDSKURLGroup *)valueInExternalFileGroupsWithUniqueID:(NSString *)aUniqueID;
- (nullable BDSKURLGroup *)valueInExternalFileGroupsWithName:(NSString *)name;
- (void)insertObject:(BDSKURLGroup *)group inExternalFileGroupsAtIndex:(NSUInteger)idx;
- (void)removeObjectFromExternalFileGroupsAtIndex:(NSUInteger)idx;

@property (nonatomic, readonly) NSArray<BDSKScriptGroup *> *scriptGroups;
- (nullable BDSKScriptGroup *)valueInScriptGroupsWithUniqueID:(NSString *)aUniqueID;
- (nullable BDSKScriptGroup *)valueInScriptGroupsWithName:(NSString *)name;
- (void)removeObjectFromScriptGroupsAtIndex:(NSUInteger)idx;

@property (nonatomic, readonly) NSArray<BDSKWebGroup *> *webGroups;
- (nullable BDSKWebGroup *)valueInWebGroupsWithUniqueID:(NSString *)aUniqueID;
- (nullable BDSKWebGroup *)valueInWebGroupsWithName:(NSString *)name;
- (void)insertObject:(BDSKWebGroup *)group inWebGroupsAtIndex:(NSUInteger)idx;
- (void)removeObjectFromWebGroupsAtIndex:(NSUInteger)idx;

@property (nonatomic, readonly) NSArray<BDSKSearchGroup *> *searchGroups;
- (nullable BDSKSearchGroup *)valueInSearchGroupsWithUniqueID:(NSString *)aUniqueID;
- (nullable BDSKSearchGroup *)valueInSearchGroupsWithName:(NSString *)name;
- (void)insertObject:(BDSKSearchGroup *)group inSearchGroupsAtIndex:(NSUInteger)idx;
- (void)removeObjectFromSearchGroupsAtIndex:(NSUInteger)idx;

@property (nonatomic, readonly) NSArray<BDSKSharedGroup *> *sharedGroups;
- (nullable BDSKSharedGroup *)valueInSharedGroupsWithUniqueID:(NSString *)aUniqueID;
- (nullable BDSKSharedGroup *)valueInSharedGroupsWithName:(NSString *)name;

@property (nonatomic, readonly) NSArray<BDSKLibraryGroup *> *libraryGroups;
- (nullable BDSKGroup *)valueInLibraryGroupsWithUniqueID:(NSString *)aUniqueID;
- (nullable BDSKGroup *)valueInLibraryGroupsWithName:(NSString *)name;

@property (nonatomic, readonly) NSArray<BDSKLastImportGroup *> *lastImportGroups;
- (nullable BDSKGroup *)valueInLastImportGroupsWithUniqueID:(NSString *)aUniqueID;
- (nullable BDSKGroup *)valueInLastImportGroupsWithName:(NSString *)name;

@property (nonatomic, nullable, copy) NSArray<BibItem *> *selection;
@property (nonatomic, nullable, copy) NSArray<BDSKGroup *> *groupSelection;

- (nullable id)handleExportScriptCommand:(NSScriptCommand *)command;
- (nullable id)handleImportScriptCommand:(NSScriptCommand *)command;

@end

NS_ASSUME_NONNULL_END
