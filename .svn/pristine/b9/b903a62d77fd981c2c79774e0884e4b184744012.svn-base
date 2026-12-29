//
//  BDSKSearchBookmark.m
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

#import "BDSKSearchBookmark.h"
#import "NSImage_BDSKExtensions.h"
#import "BDSKRuntime.h"

#define BOOKMARK_STRING     @"bookmark"
#define FOLDER_STRING       @"folder"
#define SEPARATOR_STRING    @"separator"

#define CHILDREN_KEY        @"children"
#define LABEL_KEY           @"label"
#define BOOKMARK_TYPE_KEY   @"bookmarkType"


@interface BDSKPlaceholderSearchBookmark : BDSKSearchBookmark
@end

@interface BDSKServerSearchBookmark : BDSKSearchBookmark {
    NSString *label;
    NSDictionary *info;
}
@end

@interface BDSKFolderSearchBookmark : BDSKSearchBookmark {
    NSString *label;
    NSMutableArray *children;
    BOOL menuNeedsUpdate;
}
@end

@interface BDSKRootSearchBookmark : BDSKFolderSearchBookmark
@end

@interface BDSKSeparatorSearchBookmark : BDSKSearchBookmark
@end

#pragma mark -

@implementation BDSKSearchBookmark

@synthesize parent;
@dynamic dictionaryValue, bookmarkType, info, label, icon, name, searchTerm, menuNeedsUpdate;

static Class BDSKSearchBookmarkClass = Nil;

+ (void)initialize {
    BDSKINITIALIZE;
    BDSKSearchBookmarkClass = self;
}

+ (id)allocWithZone:(NSZone *)aZone {
    if (BDSKSearchBookmarkClass == self) {
        static BDSKSearchBookmark *defaultPlaceholderSearchBookmark = nil;
        static dispatch_once_t onceToken = 0;
        dispatch_once(&onceToken, ^{
            defaultPlaceholderSearchBookmark = [BDSKPlaceholderSearchBookmark alloc];
        });
        return defaultPlaceholderSearchBookmark;
    } else {
        return [super allocWithZone:aZone];
    }
}

- (instancetype)initFolderWithChildren:(NSArray *)aChildren label:(NSString *)aLabel {
    BDSKRequestConcreteImplementation(self, _cmd);
    return nil;
}

- (instancetype)initFolderWithLabel:(NSString *)aLabel {
    BDSKRequestConcreteImplementation(self, _cmd);
    return nil;
}

- (instancetype)initRootWithChildrenDictionaries:(NSArray *)dictionaries {
    BDSKRequestConcreteImplementation(self, _cmd);
    return nil;
}

- (instancetype)initSeparator {
    BDSKRequestConcreteImplementation(self, _cmd);
    return nil;
}

- (instancetype)initWithInfo:(NSDictionary *)aDictionary label:(NSString *)aLabel {
    BDSKRequestConcreteImplementation(self, _cmd);
    return nil;
}

- (instancetype)initWithDictionary:(NSDictionary *)dictionary {
    BDSKRequestConcreteImplementation(self, _cmd);
    return nil;
}

- (id)copyWithZone:(NSZone *)aZone {
    return [[BDSKSearchBookmark alloc] initWithDictionary:[self dictionaryValue]];
}

- (NSDictionary *)dictionaryValue { return nil; }

- (BDSKSearchBookmarkType)bookmarkType { return 0; }

- (NSString *)label { return nil; }
- (void)setLabel:(NSString *)newLabel {}

- (NSImage *)icon { return nil; }

- (NSDictionary *)info { return nil; }
- (void)setInfo:(NSDictionary *)newInfo {}

- (NSString *)name { return nil; }

- (NSString *)searchTerm { return nil; }
- (void)setSearchTerm:(NSString *)searchTerm {}

- (NSArray *)children { return nil; }
- (NSUInteger)countOfChildren { return 0; }
- (BDSKSearchBookmark *)objectInChildrenAtIndex:(NSUInteger)idx { return nil; }
- (void)insertObject:(BDSKSearchBookmark *)child inChildrenAtIndex:(NSUInteger)idx {}
- (void)insertChildren:(NSArray *)newChildren atIndexes:(NSIndexSet *)indexes {}
- (void)removeObjectFromChildrenAtIndex:(NSUInteger)idx {}
- (void)removeChildrenAtIndexes:(NSIndexSet *)indexes {}

- (BOOL)menuNeedsUpdate { return NO; }
- (void)setMenuNeedsUpdate:(BOOL)flag {}

- (BOOL)isDescendantOf:(BDSKSearchBookmark *)bookmark {
    if (self == bookmark)
        return YES;
    for (BDSKSearchBookmark *child in [bookmark children]) {
        if ([self isDescendantOf:child])
            return YES;
    }
    return NO;
}

- (BOOL)isDescendantOfArray:(NSArray *)bookmarks {
    for (BDSKSearchBookmark *bm in bookmarks) {
        if ([self isDescendantOf:bm]) return YES;
    }
    return NO;
}

@end

#pragma mark -

@implementation BDSKPlaceholderSearchBookmark

- (id)init {
    return nil;
}

- (id)initFolderWithChildren:(NSArray *)aChildren label:(NSString *)aLabel {
    return [(id)[BDSKFolderSearchBookmark alloc] initFolderWithChildren:aChildren label:aLabel];
}

- (id)initFolderWithLabel:(NSString *)aLabel {
    return [self initFolderWithChildren:@[] label:aLabel];
}

- (id)initRootWithChildrenDictionaries:(NSArray *)dictionaries {
    NSMutableArray *newChildren = [NSMutableArray array];
    BDSKSearchBookmark *child;
    for (NSDictionary *dict in dictionaries) {
        if ((child = [[BDSKSearchBookmark alloc] initWithDictionary:dict])) {
            [newChildren addObject:child];
        } else
            NSLog(@"Failed to read child bookmark: %@", dict);
    }
    return (id)[[BDSKRootSearchBookmark alloc] initFolderWithChildren:newChildren label:NSLocalizedString(@"Searches Menu", @"Menu item title")];
}

- (id)initSeparator {
    return (id)[[BDSKSeparatorSearchBookmark alloc] init];
}

- (id)initWithInfo:(NSDictionary *)aDictionary label:(NSString *)aLabel {
    return (id)[[BDSKServerSearchBookmark alloc] initWithInfo:aDictionary label:aLabel];
}

- (id)initWithDictionary:(NSDictionary *)dictionary {
    if ([[dictionary objectForKey:BOOKMARK_TYPE_KEY] isEqualToString:FOLDER_STRING]) {
        NSMutableArray *newChildren = [NSMutableArray array];
        BDSKSearchBookmark *child;
        for (NSDictionary *dict in [dictionary objectForKey:CHILDREN_KEY]) {
            if ((child = [[BDSKSearchBookmark alloc] initWithDictionary:dict])) {
                [newChildren addObject:child];
            } else
                NSLog(@"Failed to read child bookmark: %@", dict);
        }
        return [self initFolderWithChildren:newChildren label:[dictionary objectForKey:LABEL_KEY]];
    } else if ([[dictionary objectForKey:BOOKMARK_TYPE_KEY] isEqualToString:SEPARATOR_STRING]) {
        return [self initSeparator];
    } else {
        NSMutableDictionary *dict = [dictionary mutableCopy];
        [dict removeObjectForKey:BOOKMARK_TYPE_KEY];
        [dict removeObjectForKey:LABEL_KEY];
        return [self initWithInfo:dict label:[dictionary objectForKey:LABEL_KEY]];
    }
}

@end

#pragma mark -

@implementation BDSKServerSearchBookmark

+ (NSSet *)keyPathsForValuesAffectingValueForKey:(NSString *)key {
    NSSet *keyPaths = [super keyPathsForValuesAffectingValueForKey:key];
    if ([key isEqualToString:@"name"] || [key isEqualToString:@"searchTerm"])
        keyPaths = [keyPaths setByAddingObjectsFromSet:[NSSet setWithObjects:@"info", nil]];
    return keyPaths;
}

- (instancetype)initWithInfo:(NSDictionary *)aDictionary label:(NSString *)aLabel {
    self = [super init];
    if (self) {
        info = [aDictionary copy];
        label = [aLabel copy];
    }
    return self;
}

- (NSString *)description {
    return [NSString stringWithFormat:@"<%@: label=%@, info=%@>", [self class], label, info];
}

- (NSDictionary *)dictionaryValue {
    NSMutableDictionary *dictionary = [NSMutableDictionary dictionaryWithObjectsAndKeys:BOOKMARK_STRING, BOOKMARK_TYPE_KEY, label, LABEL_KEY, nil];
    [(NSMutableDictionary *)dictionary addEntriesFromDictionary:info];
    return dictionary;
}

- (BDSKSearchBookmarkType)bookmarkType {
    return BDSKSearchBookmarkTypeBookmark;
}

- (NSDictionary *)info {
    return info;
}

- (void)setInfo:(NSDictionary *)newInfo {
    if (info != newInfo) {
        info = [newInfo copy];
    }
}

- (NSString *)label {
    return label;
}

- (void)setLabel:(NSString *)newLabel {
    if (label != newLabel) {
        label = newLabel;
    }
}

- (NSImage *)icon {
    static NSImage *icon = nil;
    if (icon == nil) {
        icon = [[NSImage alloc] initSmallBitmapWithDrawingHandler:^(NSRect rect){
            [[NSGraphicsContext currentContext] setImageInterpolation:NSImageInterpolationHigh];
            [[NSImage imageNamed:@"SearchBookmark"] drawInRect:rect fromRect:NSZeroRect operation:NSCompositingOperationCopy fraction:1.0];
            [[NSGraphicsContext currentContext] setImageInterpolation:NSImageInterpolationDefault];
        }];
    }
    return icon;
}

- (NSString *)name {
    return [[self info] objectForKey:@"name"];
}

- (NSString *)searchTerm {
    return [[self info] objectForKey:@"search term"];
}

- (void)setSearchTerm:(NSString *)searchTerm {
    NSMutableDictionary *mutableInfo = [[self info] mutableCopy];
    [mutableInfo setValue:searchTerm forKey:@"search term"];
    info = [mutableInfo copy];
}

@end

#pragma mark -

@implementation BDSKFolderSearchBookmark

+ (NSSet *)keyPathsForValuesAffectingValueForKey:(NSString *)key {
    NSSet *keyPaths = [super keyPathsForValuesAffectingValueForKey:key];
    if ([key isEqualToString:@"name"])
        keyPaths = [keyPaths setByAddingObjectsFromSet:[NSSet setWithObjects:@"children", nil]];
    return keyPaths;
}

- (instancetype)initFolderWithChildren:(NSArray *)aChildren label:(NSString *)aLabel {
    self = [super init];
    if (self) {
        label = [aLabel copy];
        children = [aChildren mutableCopy];
        [children setValue:self forKey:@"parent"];
        menuNeedsUpdate = YES;
    }
    return self;
}

- (NSString *)description {
    return [NSString stringWithFormat:@"<%@: label=%@, children=%@>", [self class], label, children];
}

- (NSDictionary *)dictionaryValue {
    return [NSDictionary dictionaryWithObjectsAndKeys:FOLDER_STRING, BOOKMARK_TYPE_KEY, [children valueForKey:@"dictionaryValue"], CHILDREN_KEY, label, LABEL_KEY, nil];
}

- (BDSKSearchBookmarkType)bookmarkType {
    return BDSKSearchBookmarkTypeFolder;
}

- (NSString *)label {
    return label;
}

- (void)setLabel:(NSString *)newLabel {
    if (label != newLabel) {
        label = newLabel;
    }
}

- (NSImage *)icon {
    return [NSImage imageNamed:NSImageNameFolder];
}

- (NSString *)name {
    NSInteger count = [self countOfChildren];
    return count == 1 ? NSLocalizedString(@"1 item", @"Bookmark folder description") : [NSString stringWithFormat:NSLocalizedString(@"%ld items", @"Bookmark folder description"), (long)count];
}

- (NSArray *)children {
    return [children copy];
}

- (NSUInteger)countOfChildren {
    return [children count];
}

- (BDSKSearchBookmark *)objectInChildrenAtIndex:(NSUInteger)idx {
    return [children objectAtIndex:idx];
}

- (void)insertObject:(BDSKSearchBookmark *)child inChildrenAtIndex:(NSUInteger)idx {
    [children insertObject:child atIndex:idx];
    [child setParent:self];
}

- (void)insertChildren:(NSArray *)newChildren atIndexes:(NSIndexSet *)indexes {
    [children insertObjects:newChildren atIndexes:indexes];
    [newChildren setValue:self forKey:@"parent"];
}

- (void)removeObjectFromChildrenAtIndex:(NSUInteger)anIndex {
    [[children objectAtIndex:anIndex] setParent:nil];
    [children removeObjectAtIndex:anIndex];
}

- (void)removeChildrenAtIndexes:(NSIndexSet *)indexes {
    [[children objectsAtIndexes:indexes] setValue:nil forKey:@"parent"];
    [children removeObjectsAtIndexes:indexes];
}

- (BOOL)menuNeedsUpdate {
    return menuNeedsUpdate;
}

- (void)setMenuNeedsUpdate:(BOOL)flag {
    menuNeedsUpdate = flag;
}

@end

#pragma mark -

@implementation BDSKRootSearchBookmark

- (NSImage *)icon {
    return [NSImage menuIcon];
}

@end

#pragma mark -

@implementation BDSKSeparatorSearchBookmark

- (NSString *)description {
    return [NSString stringWithFormat:@"<%@: separator>", [self class]];
}

- (NSDictionary *)dictionaryValue {
    return [NSDictionary dictionaryWithObjectsAndKeys:SEPARATOR_STRING, BOOKMARK_TYPE_KEY, nil];
}

- (BDSKSearchBookmarkType)bookmarkType {
    return BDSKSearchBookmarkTypeSeparator;
}

@end
