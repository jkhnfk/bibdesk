//
//  BDSKWebIconDatabase.m
//  BibDesk
//
//  Created by Christiaan Hofman on 10/08/2022.
/*
 This software is Copyright (c) 2022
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

#import "BDSKWebIconDatabase.h"
#import "NSFileManager_BDSKExtensions.h"
#import "NSString_BDSKExtensions.h"
#import "BDSKBookmark.h"
#import "BDSKBookmarkController.h"
#import <WebKit/WebKit.h>

#define ICONS_KEY       @"icons"
#define PAGES_KEY       @"pages"
#define VERSION_KEY     @"version"
#define ICONURL_KEY     @"iconURL"
#define LASTVISITED_KEY @"lastVisited"
#define VERSION         1
#define ICONS_FILENAME  @"Icons.plist"

static inline NSString *URLStringByRemovingFragment(NSString *URLString) {
    if (URLString == nil)
        return URLString;
    NSUInteger fragmentLocation = [URLString rangeOfString:@"#" options:NSBackwardsSearch].location;
    if (fragmentLocation != NSNotFound)
       return [URLString substringToIndex:fragmentLocation];
    return URLString;
}

@interface BDSKWebIconDatabase ()
- (NSURL *)webIconDatabaseURL;
- (void)handleApplicationWillTerminate:(NSNotification *)notification;
@end

@implementation BDSKWebIconDatabase

+ (BDSKWebIconDatabase *)sharedDatabase {
    static BDSKWebIconDatabase *sharedDatabase = nil;
    if (sharedDatabase == nil)
        sharedDatabase = [[self alloc] init];
    return sharedDatabase;
}

- (instancetype)init {
    self = [super init];
    if (self) {
        NSData *data = [NSData dataWithContentsOfURL:[self webIconDatabaseURL] options:0 error:NULL];
        NSDictionary *dict = nil;
        if (data) {
            dict = [NSPropertyListSerialization propertyListWithData:data  options:NSPropertyListMutableContainers format:NULL error:NULL];
            if ([[dict objectForKey:VERSION_KEY] integerValue] > VERSION)
                dict = nil;
        }
        icons = [[NSMutableDictionary alloc] initWithDictionary:[dict objectForKey:ICONS_KEY]];
        pages = [[NSMutableDictionary alloc] initWithDictionary:[dict objectForKey:PAGES_KEY]];
        [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(handleApplicationWillTerminate:) name:NSApplicationWillTerminateNotification object:nil];
    }
    return self;
}

- (NSImage *)iconForURLString:(NSString *)pageURLString {
    pageURLString = URLStringByRemovingFragment(pageURLString);
    if ([NSString isEmptyString:pageURLString])
        return nil;
    NSImage *icon = [recentPageIcons objectForKey:pageURLString];
    if (icon)
        return icon;
    NSString *iconURLString = [[pages objectForKey:pageURLString] objectForKey:ICONURL_KEY];
    if (iconURLString == nil && [pageURLString containsString:@"?"] == NO && [pageURLString containsString:@"#"] == NO && [pageURLString containsString:@"://"]) {
        if ([pageURLString hasSuffix:@"/"])
            pageURLString = [pageURLString substringToIndex:[pageURLString length] - 1];
        else
            pageURLString = [pageURLString stringByAppendingString:@"/"];
        if ((icon = [recentPageIcons objectForKey:pageURLString]))
            return icon;
        iconURLString = [[pages objectForKey:pageURLString] objectForKey:ICONURL_KEY];
    }
    if (iconURLString == nil)
        return nil;
    icon = [recentIcons objectForKey:iconURLString] ?: [cachedIcons objectForKey:iconURLString];
    if (icon)
        return icon;
    NSData *data = [icons objectForKey:iconURLString];
    if (data == nil)
        return nil;
    if ((icon = [[NSImage alloc] initWithData:data])) {
        if (cachedIcons == nil)
            cachedIcons = [[NSMutableDictionary alloc] init];
        [cachedIcons setObject:icon forKey:iconURLString];
    }
    return icon;
}

- (NSImage *)recentIconForURLString:(NSString *)pageURLString {
    pageURLString = URLStringByRemovingFragment(pageURLString);
    if ([NSString isEmptyString:pageURLString])
        return nil;
    NSImage *icon = [recentPageIcons objectForKey:pageURLString];
    if (icon == nil)
        return nil;
    [[pages objectForKey:pageURLString] setObject:[NSDate date] forKey:LASTVISITED_KEY];
    return icon;
}

- (NSImage *)recentIconForIconURLString:(NSString *)iconURLString {
    return [recentIcons objectForKey:iconURLString];
}

- (void)setIcon:(NSImage *)icon withData:(NSData *)data fromURLString:(NSString *)iconURLString forURLString:(NSString *)pageURLString originalURLString:(NSString *)originalURLString {
    pageURLString = URLStringByRemovingFragment(pageURLString);
    originalURLString = URLStringByRemovingFragment(originalURLString);
    if ([NSString isEmptyString:pageURLString])
        return;
    if (recentPageIcons == nil)
        recentPageIcons = [[NSMutableDictionary alloc] init];
    [recentPageIcons setObject:icon forKey:pageURLString];
    NSMutableDictionary *dict = [NSMutableDictionary dictionaryWithObjectsAndKeys:iconURLString, ICONURL_KEY, [NSDate date], LASTVISITED_KEY, nil];
    [pages setObject:dict forKey:pageURLString];
    if (originalURLString)
        [pages setObject:dict forKey:originalURLString];
    if (data) {
        if (recentIcons == nil)
            recentIcons = [[NSMutableDictionary alloc] init];
        [recentIcons setObject:icon forKey:iconURLString];
        [cachedIcons removeObjectForKey:iconURLString];
        [icons setObject:data forKey:iconURLString];
    }
}

- (NSURL *)webIconDatabaseURL {
    return [[[NSFileManager defaultManager] applicationSupportDirectoryURL] URLByAppendingPathComponent:ICONS_FILENAME];
}

static void addAllURLStrings(NSMutableSet *set, BDSKBookmark *bookmark) {
    if ([bookmark bookmarkType] == BDSKBookmarkTypeFolder) {
        for (BDSKBookmark *bm in [bookmark children])
            addAllURLStrings(set, bm);
    } else if ([bookmark bookmarkType] == BDSKBookmarkTypeBookmark) {
        NSString *url = [bookmark URLDescription];
        if (url)
            [set addObject:url];
    }
}

- (NSDictionary *)dictionaryWithLimit:(NSTimeInterval)limit {
    NSMutableSet *bookmarkURLs = [NSMutableSet set];
    addAllURLStrings(bookmarkURLs, [[BDSKBookmarkController sharedBookmarkController] bookmarkRoot]);
    NSSet *iconURLStrings = [NSSet setWithArray:[icons allKeys]];
    NSMutableDictionary *savedPages = [NSMutableDictionary dictionary];
    NSMutableDictionary *savedIcons = [NSMutableDictionary dictionary];
    [pages enumerateKeysAndObjectsUsingBlock:^(NSString *key, id obj, BOOL *stop){
        NSString *iconURLString;
        if (([bookmarkURLs containsObject:key] || -[[obj objectForKey:LASTVISITED_KEY] timeIntervalSinceNow] <= limit) &&
            (iconURLString = [iconURLStrings member:[obj objectForKey:ICONURL_KEY]])) {
            NSDictionary *dict = [[NSDictionary alloc] initWithObjectsAndKeys:iconURLString, ICONURL_KEY, [obj objectForKey:LASTVISITED_KEY], LASTVISITED_KEY, nil];
            [savedPages setObject:dict forKey:key];
            [savedIcons setObject:[icons objectForKey:iconURLString] forKey:iconURLString];
        }
    }];
    return @{PAGES_KEY:savedPages, ICONS_KEY:savedIcons, VERSION_KEY:[NSNumber numberWithInteger:VERSION]};
}

- (void)handleApplicationWillTerminate:(NSNotification *)notification {
    if ([recentPageIcons count] == 0)
        return;
    NSDictionary *dict = [self dictionaryWithLimit:([[WebHistory optionalSharedHistory] historyAgeInDaysLimit] ?: 7) * 86400.0];
    NSData *data = [NSPropertyListSerialization dataWithPropertyList:dict format:NSPropertyListBinaryFormat_v1_0 options:0 error:NULL];
    [data writeToURL:[self webIconDatabaseURL] atomically:YES];
}

@end
