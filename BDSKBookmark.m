//
//  BDSKBookmark.m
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

#import "BDSKBookmark.h"
#import "NSImage_BDSKExtensions.h"
#import "BDSKRuntime.h"
#import "NSError_BDSKExtensions.h"
#import "BDSKWebIconDatabase.h"

#define CHILDREN_KEY    @"Children"
#define TITLE_KEY       @"Title"
#define URLSTRING_KEY   @"URLString"
#define TYPE_KEY        @"Type"

#define BOOKMARK_STRING  @"bookmark"
#define FOLDER_STRING    @"folder"
#define SEPARATOR_STRING @"separator"


@interface BDSKPlaceholderBookmark : BDSKBookmark
@end

@interface BDSKURLBookmark : BDSKBookmark {
    NSString *name;
    NSURL *url;
}
@end

@interface BDSKFolderBookmark : BDSKBookmark {
    NSString *name;
    NSMutableArray *children;
    BOOL menuNeedsUpdate;
}
@end

@interface BDSKRootBookmark : BDSKFolderBookmark
@end

@interface BDSKSeparatorBookmark : BDSKBookmark
@end

#pragma mark -

@implementation BDSKBookmark

@synthesize parent;
@dynamic dictionaryValue, bookmarkType, URL, name, icon, URLDescription, menuNeedsUpdate;

static Class BDSKBookmarkClass = Nil;

+ (void)initialize {
    BDSKINITIALIZE;
    BDSKBookmarkClass = self;
}

+ (id)allocWithZone:(NSZone *)aZone {
    if (BDSKBookmarkClass == self) {
        static BDSKPlaceholderBookmark *defaultPlaceholderBookmark = nil;
        static dispatch_once_t onceToken = 0;
        dispatch_once(&onceToken, ^{
            defaultPlaceholderBookmark = [BDSKPlaceholderBookmark alloc];
        });
        return defaultPlaceholderBookmark;
    } else {
        return [super allocWithZone:aZone];
    }
}

- (instancetype)initWithURL:(NSURL *)aURL name:(NSString *)aName {
    BDSKRequestConcreteImplementation(self, _cmd);
    return nil;
}

- (instancetype)initFolderWithChildren:(NSArray *)aChildren name:(NSString *)aName {
    BDSKRequestConcreteImplementation(self, _cmd);
    return nil;
}

- (instancetype)initFolderWithName:(NSString *)aName {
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

- (instancetype)initWithDictionary:(NSDictionary *)dictionary {
    BDSKRequestConcreteImplementation(self, _cmd);
    return nil;
}

- (id)copyWithZone:(NSZone *)aZone {
    return [[BDSKBookmark alloc] initWithDictionary:[self dictionaryValue]];
}

- (NSDictionary *)dictionaryValue { return nil; }

- (BDSKBookmarkType)bookmarkType { return 0; }

- (NSString *)name { return nil; }
- (void)setName:(NSString *)newName {}

- (NSImage *)icon { return nil; }

- (NSURL *)URL { return nil; }
- (void)setURL:(NSURL *)newURL {}

- (NSString *)URLDescription { return nil; }

- (NSArray *)children { return nil; }
- (NSUInteger)countOfChildren { return 0; }
- (BDSKBookmark *)objectInChildrenAtIndex:(NSUInteger)idx { return nil; }
- (void)insertObject:(BDSKBookmark *)child inChildrenAtIndex:(NSUInteger)idx {}
- (void)insertChildren:(NSArray *)newChildren atIndexes:(NSIndexSet *)indexes {}
- (void)removeObjectFromChildrenAtIndex:(NSUInteger)idx {}
- (void)removeChildrenAtIndexes:(NSIndexSet *)indexes {}

- (BOOL)menuNeedsUpdate { return NO; }
- (void)setMenuNeedsUpdate:(BOOL)flag {}

- (BOOL)isDescendantOf:(BDSKBookmark *)bookmark {
    if (self == bookmark)
        return YES;
    for (BDSKBookmark *child in [bookmark children]) {
        if ([self isDescendantOf:child])
            return YES;
    }
    return NO;
}

- (BOOL)isDescendantOfArray:(NSArray *)bookmarks {
    for (BDSKBookmark *bm in bookmarks) {
        if ([self isDescendantOf:bm]) return YES;
    }
    return NO;
}

@end

#pragma mark -

@implementation BDSKPlaceholderBookmark

- (id)init {
    return [self initWithURL:[NSURL URLWithString:@"https://"] name:nil];
}

- (id)initWithURL:(NSURL *)aURL name:(NSString *)aName {
    return (id)[[BDSKURLBookmark alloc] initWithURL:aURL name:aName ?: NSLocalizedString(@"New Boookmark", @"Default name for boookmark")];
}

- (id)initFolderWithChildren:(NSArray *)aChildren name:(NSString *)aName {
    return (id)[[BDSKFolderBookmark alloc] initFolderWithChildren:aChildren name:aName];
}

- (id)initFolderWithName:(NSString *)aName {
    return [self initFolderWithChildren:@[] name:aName];
}

- (id)initSeparator {
    return (id)[[BDSKSeparatorBookmark alloc] init];
}

- (id)initRootWithChildrenDictionaries:(NSArray *)dictionaries {
    NSMutableArray *newChildren = [NSMutableArray array];
    BDSKBookmark *child;
    for (NSDictionary *dict in dictionaries) {
        if ((child = [[BDSKBookmark alloc] initWithDictionary:dict])) {
            [newChildren addObject:child];
        } else
            NSLog(@"Failed to read child bookmark: %@", dict);
    }
    return (id)[[BDSKRootBookmark alloc] initFolderWithChildren:newChildren name:NSLocalizedString(@"Bookmarks Menu", @"Menu item title")];
}

- (id)initWithDictionary:(NSDictionary *)dictionary {
    if ([[dictionary objectForKey:TYPE_KEY] isEqualToString:FOLDER_STRING]) {
        NSMutableArray *newChildren = [NSMutableArray array];
        BDSKBookmark *child;
        for (NSDictionary *dict in [dictionary objectForKey:CHILDREN_KEY]) {
            if ((child = [[BDSKBookmark alloc] initWithDictionary:dict])) {
                [newChildren addObject:child];
            } else
                NSLog(@"Failed to read child bookmark: %@", dict);
        }
        return [self initFolderWithChildren:newChildren name:[dictionary objectForKey:TITLE_KEY]];
    } else if ([[dictionary objectForKey:TYPE_KEY] isEqualToString:SEPARATOR_STRING]) {
        return [self initSeparator];
    } else {
        return [self initWithURL:[NSURL URLWithString:[dictionary objectForKey:URLSTRING_KEY]] name:[dictionary objectForKey:TITLE_KEY]];
    }
}

@end

#pragma mark -

@implementation BDSKURLBookmark

+ (NSSet *)keyPathsForValuesAffectingValueForKey:(NSString *)key {
    NSSet *keyPaths = [super keyPathsForValuesAffectingValueForKey:key];
    if ([key isEqualToString:@"URLDescription"])
        keyPaths = [keyPaths setByAddingObjectsFromSet:[NSSet setWithObjects:@"URL", nil]];
    return keyPaths;
}

- (instancetype)initWithURL:(NSURL *)aURL name:(NSString *)aName {
    self = [super init];
    if (self) {
        url = [aURL copy];
        name = [aName copy];
    }
    return self;
}

- (NSString *)description {
    return [NSString stringWithFormat:@"<%@: name=%@, URL=%@>", [self class], name, url];
}

- (NSDictionary *)dictionaryValue {
    return [NSDictionary dictionaryWithObjectsAndKeys:BOOKMARK_STRING, TYPE_KEY, [url absoluteString], URLSTRING_KEY, name, TITLE_KEY, nil];
}

- (BDSKBookmarkType)bookmarkType {
    return BDSKBookmarkTypeBookmark;
}

- (NSString *)name {
    return name;
}

- (void)setName:(NSString *)newName {
    if (name != newName) {
        name = newName;
    }
}

- (NSURL *)URL {
    return url;
}

- (void)setURL:(NSURL *)newURL {
    if (url != newURL) {
        url = newURL;
    }
}

- (NSImage *)defaultIcon {
    static NSImage *icon = nil;
    if (icon == nil) {
        icon = [[NSImage alloc] initSmallBitmapWithDrawingHandler:^(NSRect rect){
            [[NSGraphicsContext currentContext] setImageInterpolation:NSImageInterpolationHigh];
            [[NSImage imageNamed:@"Bookmark"] drawInRect:rect fromRect:NSZeroRect operation:NSCompositingOperationCopy fraction:1.0];
            [[NSGraphicsContext currentContext] setImageInterpolation:NSImageInterpolationDefault];
        }];
    }
    return icon;
}

- (NSImage *)icon {
    return [[BDSKWebIconDatabase sharedDatabase] iconForURLString:[[self URL] absoluteString]] ?: [self defaultIcon];
}

- (NSString *)URLDescription {
    return [[self URL] absoluteString];
}

- (void)setURLDescription:(NSString *)newURLDescription {
    NSURL *newURL = [newURLDescription length] ? [NSURL URLWithString:newURLDescription] : nil;
    if (newURL)
        [self setURL:newURL];
}

- (BOOL)validateURLDescription:(id *)value error:(NSError **)error {
    if ([*value length] && [NSURL URLWithString:*value])
        return YES;
    if (error) {
        *error = [NSError localErrorWithCode:kBDSKUnknownError localizedDescription:NSLocalizedString(@"Invalid URL", @"Message in alert dialog when setting an invalid URL") localizedRecoverySuggestion:[NSString stringWithFormat:NSLocalizedString(@"\"%@\" is not a valid URL.", @"Informative text in alert dialog"), *value]];
    }
    return NO;
}

@end

#pragma mark -

@implementation BDSKFolderBookmark

+ (NSSet *)keyPathsForValuesAffectingValueForKey:(NSString *)key {
    NSSet *keyPaths = [super keyPathsForValuesAffectingValueForKey:key];
    if ([key isEqualToString:@"URLDescription"])
        keyPaths = [keyPaths setByAddingObjectsFromSet:[NSSet setWithObjects:@"children", nil]];
    return keyPaths;
}

- (instancetype)initFolderWithChildren:(NSArray *)aChildren name:(NSString *)aName {
    self = [super init];
    if (self) {
        name = [aName copy];
        children = [aChildren mutableCopy];
        [children setValue:self forKey:@"parent"];
        menuNeedsUpdate = YES;
    }
    return self;
}

- (NSString *)description {
    return [NSString stringWithFormat:@"<%@: name=%@, children=%@>", [self class], name, children];
}

- (NSDictionary *)dictionaryValue {
    return [NSDictionary dictionaryWithObjectsAndKeys:FOLDER_STRING, TYPE_KEY, [children valueForKey:@"dictionaryValue"], CHILDREN_KEY, name, TITLE_KEY, nil];
}

- (BDSKBookmarkType)bookmarkType {
    return BDSKBookmarkTypeFolder;
}

- (NSImage *)icon {
    return [NSImage imageNamed:NSImageNameFolder];;
}

- (NSString *)name {
    return name;
}

- (void)setName:(NSString *)newName {
    if (name != newName) {
        name = newName;
    }
}

- (NSString *)URLDescription {
    NSInteger count = [self countOfChildren];
    return count == 1 ? NSLocalizedString(@"1 item", @"Bookmark folder description") : [NSString stringWithFormat:NSLocalizedString(@"%ld items", @"Bookmark folder description"), (long)count];
}

- (NSArray *)children {
    return [children copy];
}

- (NSUInteger)countOfChildren {
    return [children count];
}

- (BDSKBookmark *)objectInChildrenAtIndex:(NSUInteger)idx {
    return [children objectAtIndex:idx];
}

- (void)insertObject:(BDSKBookmark *)child inChildrenAtIndex:(NSUInteger)idx {
    [children insertObject:child atIndex:idx];
    [child setParent:self];
}

- (void)insertChildren:(NSArray *)newChildren atIndexes:(NSIndexSet *)indexes {
    [children insertObjects:newChildren atIndexes:indexes];
    [newChildren setValue:self forKey:@"parent"];
}

- (void)removeObjectFromChildrenAtIndex:(NSUInteger)idx {
    [[children objectAtIndex:idx] setParent:nil];
    [children removeObjectAtIndex:idx];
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

@implementation BDSKRootBookmark

- (NSImage *)icon {
    return [NSImage menuIcon];
}

@end

#pragma mark -

@implementation BDSKSeparatorBookmark

- (NSString *)description {
    return [NSString stringWithFormat:@"<%@: separator>", [self class]];
}

- (NSDictionary *)dictionaryValue {
    return [NSDictionary dictionaryWithObjectsAndKeys:SEPARATOR_STRING, TYPE_KEY, nil];
}

- (BDSKBookmarkType)bookmarkType {
    return BDSKBookmarkTypeSeparator;
}

@end
