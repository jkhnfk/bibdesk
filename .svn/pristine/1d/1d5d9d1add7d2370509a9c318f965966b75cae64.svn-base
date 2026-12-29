//
//  BDSKParentGroup.h
//  Bibdesk
//
//  Created by Adam Maxwell on 4/9/09.
/*
 This software is Copyright (c) 2009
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
#import "BDSKGroup.h"

NS_ASSUME_NONNULL_BEGIN

@class BDSKWebGroup, BDSKSearchGroup, BDSKURLGroup, BDSKScriptGroup, BDSKSharedGroup, BDSKSmartGroup, BDSKStaticGroup, BDSKLastImportGroup, BDSKCategoryGroup;

@interface BDSKParentGroup : BDSKGroup {
    NSMutableArray<__kindof BDSKGroup *> *children;
    NSArray<NSSortDescriptor *> *sortDescriptors;
}

- (instancetype)initWithName:(NSString *)aName NS_DESIGNATED_INITIALIZER;
- (instancetype)initWithCoder:(NSCoder *)coder NS_UNAVAILABLE;

@property (nonatomic, readonly) NSString *name;

@property (nonatomic, readonly) NSString *identifier;

@property (nonatomic, readonly) NSArray<__kindof BDSKGroup *> *children;
- (NSUInteger)numberOfChildren;
- (__kindof BDSKGroup *)childAtIndex:(NSUInteger)anIndex;

- (void)sortUsingDescriptors:(nullable NSArray<NSSortDescriptor *> *)sortDescriptors;
- (void)resort;

- (void)removeAllUndoableChildren;

- (void)addChildGroup:(__kindof BDSKGroup *)group;
- (void)removeChildGroup:(__kindof BDSKGroup *)group;

@end

#pragma mark -

@interface BDSKLibraryParentGroup : BDSKParentGroup
@end

#pragma mark -

@interface BDSKExternalParentGroup : BDSKParentGroup {
    NSUInteger webGroupCount;
    NSUInteger searchGroupCount;
    NSUInteger sharedGroupCount;
    NSUInteger URLGroupCount;
    NSUInteger scriptGroupCount;
}

@property (nonatomic, readonly) NSArray<BDSKWebGroup *> *webGroups;
@property (nonatomic, readonly) NSArray<BDSKSearchGroup *> *searchGroups;
@property (nonatomic, strong) NSArray<BDSKSharedGroup *> *sharedGroups;
@property (nonatomic, readonly) NSArray<BDSKURLGroup *> *URLGroups;
@property (nonatomic, readonly) NSArray<BDSKScriptGroup *> *scriptGroups;

@end

#pragma mark -

@interface BDSKSmartParentGroup : BDSKParentGroup

@property (nonatomic, nullable, readonly) BDSKLastImportGroup *lastImportGroup;
@property (nonatomic, readonly) NSArray<BDSKSmartGroup *> *smartGroups;

@end

#pragma mark -

@interface BDSKCategoryParentGroup : BDSKParentGroup {
    NSString *key;
}

- (instancetype)initWithKey:(NSString *)aKey NS_DESIGNATED_INITIALIZER;
- (instancetype)initWithName:(NSString *)aName NS_UNAVAILABLE;

@property (nonatomic, strong) NSArray<BDSKCategoryGroup *> *categoryGroups;

@property (nonatomic, strong) NSString *key;

@end

#pragma mark -

@interface BDSKStaticParentGroup : BDSKParentGroup

@property (nonatomic, readonly) NSArray<BDSKStaticGroup *> *staticGroups;

@end

NS_ASSUME_NONNULL_END
