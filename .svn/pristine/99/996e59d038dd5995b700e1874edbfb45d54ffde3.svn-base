//
//  BDSKAppController+Scripting.m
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

#import "BDSKAppController+Scripting.h"
#import "BDSKScriptHook.h"
#import "BDSKTypeManager.h"
#import "BDSKMacroResolver.h"
#import "BDSKMacroResolver+Scripting.h"
#import "BDSKMacro.h"
#import "BDSKTemplate.h"
#import "BDSKTypeInfo.h"
#import "BDSKFieldInfo.h"
#import "BDSKStringConstants.h"
#import "NSString_BDSKExtensions.h"
#import "NSObject_BDSKExtensions.h"
#import "BDSKSearchGroupServerManager.h"
#import "BDSKServerInfo.h"
#import "BDSKBookmarkController.h"
#import "BDSKBookmark+Scripting.h"
#import "BDSKSearchBookmarkController.h"
#import "BDSKSearchBookmark+Scripting.h"


/* ssp
Category on BDSKAppController making the papers folder readable for scripting
*/
@implementation BDSKAppController (Scripting)

+ (BOOL)accessInstanceVariablesDirectly {
	return NO;
}

- (NSString *)papersFolder {
	return [[[NSUserDefaults standardUserDefaults] stringForKey:BDSKPapersFolderPathKey] stringByStandardizingPath];
}

- (NSString *)citeKeyFormat {
	return [[NSUserDefaults standardUserDefaults] stringForKey:BDSKCiteKeyFormatKey];
}

- (NSString *)localFileFormat {
	return [[NSUserDefaults standardUserDefaults] stringForKey:BDSKLocalFileFormatKey];
}

- (NSArray *)allTypes {
	return [[BDSKTypeManager sharedManager] types];
}

- (NSArray *)allFieldNames {
	return [[BDSKTypeManager sharedManager] allFieldNamesIncluding:nil excluding:nil];
}

- (id)clipboard {
    NSScriptClassDescription *containerClassDescription = [NSApp scriptClassDescription];
    return [[NSPropertySpecifier alloc]
          initWithContainerClassDescription: containerClassDescription 
                         containerSpecifier: nil // the application is the null container
                                        key: @"clipboard"];
}

- (BDSKScriptHook *)valueInScriptHooksWithUniqueID:(NSString *)uniqueID {
	return [BDSKScriptHook scriptHookWithUniqueID:uniqueID];
}

- (BDSKMacro *)valueInMacrosWithName:(NSString *)aName {
    return [[BDSKMacroResolver defaultMacroResolver] valueInMacrosWithName:aName];
}

- (NSArray *)macros {
    return [[BDSKMacroResolver defaultMacroResolver] macros];
}

- (NSArray *)bookmarks {
    return [[(BDSKBookmarkController *)[BDSKBookmarkController sharedBookmarkController] bookmarkRoot] bookmarks];
}

- (void)insertObject:(BDSKBookmark *)bookmark inBookmarksAtIndex:(NSUInteger)anIndex {
    if ([bookmark parent] == nil)
        [[(BDSKBookmarkController *)[BDSKBookmarkController sharedBookmarkController] bookmarkRoot] insertObject:bookmark inBookmarksAtIndex:anIndex];
}

- (void)removeObjectFromBookmarksAtIndex:(NSUInteger)anIndex {
    [[(BDSKBookmarkController *)[BDSKBookmarkController sharedBookmarkController] bookmarkRoot] removeObjectFromBookmarksAtIndex:anIndex];
}

- (NSArray *)searchBookmarks {
    return [[(BDSKSearchBookmarkController *)[BDSKSearchBookmarkController sharedBookmarkController] bookmarkRoot] searchBookmarks];
}

- (void)insertObject:(BDSKSearchBookmark *)bookmark inSearchBookmarksAtIndex:(NSUInteger)anIndex {
    [[(BDSKSearchBookmarkController *)[BDSKSearchBookmarkController sharedBookmarkController] bookmarkRoot] insertObject:bookmark inSearchBookmarksAtIndex:anIndex];
}

- (void)removeObjectFromSearchBookmarksAtIndex:(NSUInteger)anIndex {
    [[(BDSKSearchBookmarkController *)[BDSKSearchBookmarkController sharedBookmarkController] bookmarkRoot] removeObjectFromSearchBookmarksAtIndex:anIndex];
}

- (NSArray *)templateNames {
    return [BDSKTemplate allStyleNames];
}

- (NSArray *)plainTextTemplateNames {
    return [BDSKTemplate allStyleNamesForFormat:BDSKTemplateFormatPlainText];
}

- (NSArray *)richTextTemplateNames {
    return [BDSKTemplate allStyleNamesForFormat:BDSKTemplateFormatRichText];
}

- (id)newScriptingObjectOfClass:(Class)objectClass forValueForKey:(NSString *)key withContentsValue:(id)contentsValue properties:(NSDictionary *)properties {
    if ([objectClass isSubclassOfClass:[BDSKBookmark class]]) {
        return [[[BDSKBookmarkController sharedBookmarkController] bookmarkRoot] newScriptingObjectOfClass:objectClass forValueForKey:key withContentsValue:contentsValue properties:properties];
    } else if ([objectClass isSubclassOfClass:[BDSKSearchBookmark class]]) {
        return [[[BDSKSearchBookmarkController sharedBookmarkController] bookmarkRoot] newScriptingObjectOfClass:objectClass forValueForKey:key withContentsValue:contentsValue properties:properties];
    } else {
        return [super newScriptingObjectOfClass:objectClass forValueForKey:key withContentsValue:contentsValue properties:properties];
    }
}

- (BOOL)application:(NSApplication *)sender delegateHandlesKey:(NSString *)key {
    if ([key isEqualToString:@"papersFolder"] ||
        [key isEqualToString:@"localFileFormat"] ||
        [key isEqualToString:@"citeKeyFormat"] ||
        [key isEqualToString:@"allTypes"] ||
        [key isEqualToString:@"allFieldNames"] ||
        [key isEqualToString:@"typeInfos"] ||
        [key isEqualToString:@"fieldInfos"] ||
        [key isEqualToString:@"macros"] ||
        [key isEqualToString:@"bookmarks"] ||
        [key isEqualToString:@"searchBookmarks"] ||
        [key isEqualToString:@"scriptHooks"] ||
        [key isEqualToString:@"templateNames"] ||
        [key isEqualToString:@"plainTextTemplateNames"] ||
        [key isEqualToString:@"richTextTemplateNames"] ||
        [key isEqualToString:@"templates"] ||
        [key isEqualToString:@"serverInfos"] ||
        [key isEqualToString:@"clipboard"])
    return YES;
    return NO;
}

@end

@implementation NSObject (Scripting)

- (BDSKTypeInfo *)valueInTypeInfosWithName:(NSString *)name {
    return [[BDSKTypeInfo alloc] initWithName:name];
}

- (NSArray *)typeInfos {
    NSMutableArray *typeInfos = [NSMutableArray array];
    for (NSString *type in [[BDSKTypeManager sharedManager] types]) {
        BDSKTypeInfo *typeInfo = [[BDSKTypeInfo alloc] initWithName:type];
        [typeInfos addObject:typeInfo];
    }
    return typeInfos;
}

- (BDSKFieldInfo *)valueInFieldInfosWithName:(NSString *)name {
    return [[BDSKFieldInfo alloc] initWithName:name];
}

- (NSArray *)fieldInfos {
    NSMutableArray *fieldInfos = [NSMutableArray array];
    for (NSString *type in [[BDSKTypeManager sharedManager] allFieldNamesIncluding:nil excluding:nil]) {
        BDSKFieldInfo *fieldInfo = [[BDSKFieldInfo alloc] initWithName:type];
        [fieldInfos addObject:fieldInfo];
    }
    return fieldInfos;
}

- (BDSKTemplate *)valueInTemplatesWithName:(NSString *)name {
    return [BDSKTemplate templateForStyle:name];
}

- (NSArray *)templates {
    return [[BDSKTemplate exportTemplates] filteredArrayUsingPredicate:[NSPredicate predicateWithFormat:@"mainPageTemplateURL != NIL"]];
}

- (BDSKServerInfo *)valueInServerInfosWithName:(NSString *)name {
    for (BDSKServerInfo *serverInfo in [[BDSKSearchGroupServerManager sharedManager] servers]) {
        if ([[serverInfo name] isCaseInsensitiveEqual:name])
            return serverInfo;
    }
    return nil;
}

- (NSArray *)serverInfos {
    return [[BDSKSearchGroupServerManager sharedManager] servers];
}

@end
