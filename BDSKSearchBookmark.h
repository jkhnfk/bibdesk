//
//  BDSKSearchBookmark.h
//  Bibdesk
//
//  Created by Christiaan Hofman on 3/25/08.
/*
 This software is Copyright (c) 2008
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

typedef NS_ENUM(NSInteger, BDSKSearchBookmarkType) {
    BDSKSearchBookmarkTypeBookmark,
    BDSKSearchBookmarkTypeFolder,
    BDSKSearchBookmarkTypeSeparator
};

@interface BDSKSearchBookmark : NSObject <NSCopying> {
    __weak BDSKSearchBookmark *parent;
}

- (nullable instancetype)initFolderWithChildren:(NSArray<BDSKSearchBookmark *> *)aChildren label:(nullable NSString *)aLabel;
- (nullable instancetype)initFolderWithLabel:(nullable NSString *)aLabel;
- (nullable instancetype)initRootWithChildrenDictionaries:(nullable NSArray<NSDictionary<NSString *, id> *> *)dictionaries;
- (nullable instancetype)initSeparator;
- (nullable instancetype)initWithInfo:(NSDictionary<NSString *, id> *)aDictionary label:(nullable NSString *)aLabel;
- (nullable instancetype)initWithDictionary:(NSDictionary<NSString *, id> *)dictionary;

@property (nonatomic, readonly) NSDictionary<NSString *, id> *dictionaryValue;

@property (nonatomic, readonly) BDSKSearchBookmarkType bookmarkType;

@property (nonatomic, nullable, strong) NSDictionary<NSString *, id> *info;

@property (nonatomic, nullable, strong) NSString *label;

@property (nonatomic, nullable, readonly) NSImage *icon;

@property (nonatomic, nullable, readonly) NSString *name;

@property (nonatomic, nullable, strong) NSString *searchTerm;

@property (nonatomic, nullable, weak) BDSKSearchBookmark *parent;

@property (nonatomic) BOOL menuNeedsUpdate;

- (nullable NSArray<BDSKSearchBookmark *> *)children;
- (NSUInteger)countOfChildren;
- (BDSKSearchBookmark *)objectInChildrenAtIndex:(NSUInteger)idx;
- (void)insertObject:(BDSKSearchBookmark *)child inChildrenAtIndex:(NSUInteger)idx;
- (void)insertChildren:(NSArray<BDSKSearchBookmark *> *)newChildren atIndexes:(NSIndexSet *)indexes;
- (void)removeObjectFromChildrenAtIndex:(NSUInteger)idx;
- (void)removeChildrenAtIndexes:(NSIndexSet *)indexes;

- (BOOL)isDescendantOf:(BDSKSearchBookmark *)bookmark;
- (BOOL)isDescendantOfArray:(NSArray<BDSKSearchBookmark *> *)bookmarks;

@end

NS_ASSUME_NONNULL_END
