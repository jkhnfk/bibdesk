//
//  BDSKBookmark+Scripting.m
//  BibDesk
//
//  Created by Christiaan on 14/10/2018.
/*
 This software is Copyright (c) 2018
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

#import "BDSKBookmark+Scripting.h"
#import "BDSKBookmarkController.h"
#import "NSObject_BDSKExtensions.h"

@implementation BDSKBookmark (Scripting)

- (id)objectSpecifier {
    NSUInteger idx = [[parent children] indexOfObjectIdenticalTo:self];
    if (idx != NSNotFound) {
        NSScriptObjectSpecifier *containerRef = nil;
        NSScriptClassDescription *containerClassDescription = nil;
        if ([parent parent]) {
            containerRef = [parent objectSpecifier];
            containerClassDescription = [containerRef keyClassDescription];
        } else {
            containerClassDescription = [NSScriptClassDescription classDescriptionForClass:[NSApp class]];
        }
        return [[NSIndexSpecifier alloc] initWithContainerClassDescription:containerClassDescription containerSpecifier:containerRef key:@"bookmarks" index:idx];
    } else {
        return nil;
    }
}

- (NSString *)scriptingURL {
    return [[self URL] absoluteString];
}

- (void)setScriptingURL:(NSString *)newURLString {
    if ([self bookmarkType] == BDSKBookmarkTypeBookmark)
        [self setURL:newURLString ? [NSURL URLWithString:newURLString] : nil];
}

- (BDSKBookmark *)scriptingParent {
    return [parent parent] == nil ? nil : parent;
}

- (NSArray *)entireContents {
    if ([self bookmarkType] != BDSKBookmarkTypeFolder)
        return nil;
    NSMutableArray *contents = [NSMutableArray array];
    for (BDSKBookmark *bookmark in [self children]) {
        [contents addObject:bookmark];
        [contents addObjectsFromArray:[bookmark entireContents]];
    }
    return contents;
}

- (NSArray *)bookmarks {
    return [self children];
}

- (void)insertObject:(BDSKBookmark *)bookmark inBookmarksAtIndex:(NSUInteger)anIndex {
    if ([bookmark parent] == nil)
        [[BDSKBookmarkController sharedBookmarkController] insertBookmark:bookmark atIndex:anIndex ofBookmark:self animate:NO];
}

- (void)removeObjectFromBookmarksAtIndex:(NSUInteger)anIndex {
    [[BDSKBookmarkController sharedBookmarkController] removeBookmarkAtIndex:anIndex ofBookmark:self animate:NO];
}

- (id)newScriptingObjectOfClass:(Class)objectClass forValueForKey:(NSString *)key withContentsValue:(id)contentsValue properties:(NSDictionary *)properties {
    if ([key isEqualToString:@"bookmarks"]) {
        if ([self bookmarkType] != BDSKBookmarkTypeFolder) {
            [[NSScriptCommand currentCommand] setScriptErrorNumber:NSReceiversCantHandleCommandScriptError];
            [[NSScriptCommand currentCommand] setScriptErrorString:@"Invalid container for new bookmark."];
            return nil;
        }
        BDSKBookmark *bookmark = nil;
        NSString *aURL = [properties objectForKey:@"scriptingURL"] ?: contentsValue;
        NSString *aName = [properties objectForKey:@"name"];
        NSNumber *aType = [properties objectForKey:@"bookmarkType"];
        NSInteger type;
        if ([aType respondsToSelector:@selector(integerValue)])
            type = [aType integerValue];
        else
            type = BDSKBookmarkTypeBookmark;
        switch (type) {
            case BDSKBookmarkTypeBookmark:
            {
                if (aURL) {
                    bookmark = [[BDSKBookmark alloc] initWithURL:[NSURL URLWithString:aURL] name:aName];
                } else {
                    [[NSScriptCommand currentCommand] setScriptErrorNumber:NSArgumentsWrongScriptError];
                    [[NSScriptCommand currentCommand] setScriptErrorString:@"Missing URL for bookmark."];
                }
                break;
            }
            case BDSKBookmarkTypeFolder:
            {
                bookmark = [[BDSKBookmark alloc] initFolderWithName:aName ?: @""];
                break;
            }
            case BDSKBookmarkTypeSeparator:
                bookmark = [[BDSKBookmark alloc] initSeparator];
                break;
            default:
                [[NSScriptCommand currentCommand] setScriptErrorNumber:NSArgumentsWrongScriptError];
                [[NSScriptCommand currentCommand] setScriptErrorString:@"New bookmark requires a supported bookmark type."];
                break;
        }
        return bookmark;
    }
    return [super newScriptingObjectOfClass:objectClass forValueForKey:key withContentsValue:contentsValue properties:properties];
}

@end
