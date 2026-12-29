//
//  BDSKSearchGroupServerManager.m
//  Bibdesk
//
//  Created by Christiaan Hofman on 10/4/10.
/*
 This software is Copyright (c) 2010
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

#import "BDSKSearchGroupServerManager.h"
#import "BDSKServerInfo.h"
#import "NSFileManager_BDSKExtensions.h"
#import "NSWorkspace_BDSKExtensions.h"

#define SERVERS_FILENAME @"SearchGroupServers"
#define SERVERS_DIRNAME @"SearchGroupServers"

@interface BDSKSearchGroupServerManager ()
- (void)saveServerFile:(BDSKServerInfo *)serverInfo forSuppression:(BOOL)suppression;
- (void)deleteServerFile:(BDSKServerInfo *)serverInfo;
@end

@implementation BDSKSearchGroupServerManager

@dynamic servers;

static BDSKSearchGroupServerManager *sharedManager = nil;

+ (BDSKSearchGroupServerManager *)sharedManager {
    if (sharedManager == nil)
        sharedManager = [[self alloc] init];
    return sharedManager;
}

static BOOL isSearchFileAtPath(NSString *path) {
    return [[[NSWorkspace sharedWorkspace] typeOfFile:[[path stringByStandardizingPath] stringByResolvingSymlinksInPath] error:NULL] isEqualToUTI:@"net.sourceforge.bibdesk.bdsksearch"];
}

- (void)loadDefaultServers {
    NSURL *fileURL = [[NSBundle mainBundle] URLForResource:SERVERS_FILENAME withExtension:@"plist"];
    NSArray *serverDicts = [NSArray arrayWithContentsOfURL:fileURL error:NULL];
    for (NSDictionary *dict in serverDicts) {
        BDSKServerInfo *info = [[BDSKServerInfo alloc] initWithDictionary:dict];
        if (info) {
            [defaultSearchGroupServerNames addObject:[info name]];
            [searchGroupServers addObject:info];
        }
    }
    [searchGroupServers sortUsingDescriptors:sortDescriptors];
}

- (void)loadCustomServers {
    NSURL *applicationSupportURL = [[NSFileManager defaultManager] applicationSupportDirectoryURL];
    NSString *serversPath = [[applicationSupportURL URLByAppendingPathComponent:SERVERS_DIRNAME isDirectory:YES] path];
    BOOL isDir = NO;
    if ([[NSFileManager defaultManager] fileExistsAtPath:serversPath isDirectory:&isDir] && isDir) {
        NSDirectoryEnumerator *dirEnum = [[NSFileManager defaultManager] enumeratorAtPath:serversPath];
        NSString *file;
        while ((file = [dirEnum nextObject])) {
            if ([[[dirEnum fileAttributes] valueForKey:NSFileType] isEqualToString:NSFileTypeDirectory]) {
                [dirEnum skipDescendents];
            } else if (isSearchFileAtPath([serversPath stringByAppendingPathComponent:file])) {
                NSString *path = [serversPath stringByAppendingPathComponent:file];
                NSDictionary *dict = [NSDictionary dictionaryWithContentsOfFile:path];
                NSString *name = nil;
                if ([dict count] == 1 && (name = [dict objectForKey:@"name"])) {
                    NSUInteger idx = [[searchGroupServers valueForKey:@"name"] indexOfObject:name];
                    if (idx != NSNotFound)
                        [searchGroupServers removeObjectAtIndex:idx];
                    [searchGroupServerFiles setObject:path forKey:name];
                } else {
                    BDSKServerInfo *info = [[BDSKServerInfo alloc] initWithDictionary:dict];
                    if (info) {
                        name = [info name];
                        NSUInteger idx = [[searchGroupServers valueForKey:@"name"] indexOfObject:name];
                        if (idx != NSNotFound)
                            [searchGroupServers replaceObjectAtIndex:idx withObject:info];
                        else
                            [searchGroupServers addObject:info];
                        [searchGroupServerFiles setObject:path forKey:name];
                    }
                }
            }
        }
    }
    [searchGroupServers sortUsingDescriptors:sortDescriptors];
}

- (instancetype)init {
    BDSKPRECONDITION(sharedManager == nil);
    self = [super init];
    if (self) {
        NSSortDescriptor *typeSort = [[NSSortDescriptor alloc] initWithKey:@"serverType" ascending:YES selector:@selector(compare:)];
        NSSortDescriptor *nameSort = [[NSSortDescriptor alloc] initWithKey:@"name" ascending:YES selector:@selector(caseInsensitiveCompare:)];
        
        searchGroupServers = [[NSMutableArray alloc] init];
        searchGroupServerFiles = [[NSMutableDictionary alloc] init];
        defaultSearchGroupServerNames = [[NSMutableSet alloc] init];
        sortDescriptors = [[NSArray alloc] initWithObjects:typeSort, nameSort, nil];
        [self loadDefaultServers];
        [self loadCustomServers];
    }
    return self;
}
    
- (void)resetServers {
    [searchGroupServers removeAllObjects];
    [self loadDefaultServers];
    
    if ([searchGroupServerFiles count]) {
        NSMutableArray *urls = [NSMutableArray array];
        for (NSString *path in [searchGroupServerFiles allValues])
            [urls addObject:[NSURL fileURLWithPath:path isDirectory:NO]];
        [[NSWorkspace sharedWorkspace] recycleURLs:urls completionHandler:nil];
        [searchGroupServerFiles removeAllObjects];
    }
}

- (void)saveServerFile:(BDSKServerInfo *)serverInfo forSuppression:(BOOL)suppression {
    NSError *error = nil;
    NSPropertyListFormat format = NSPropertyListXMLFormat_v1_0;
    NSDictionary *dict = nil;
    NSData *data = nil;
    
    if (suppression)
        dict = [NSDictionary dictionaryWithObjectsAndKeys:[serverInfo name], @"name", nil];
    else
        dict = [serverInfo dictionaryValue];
    data = [NSPropertyListSerialization dataWithPropertyList:dict format:format options:0 error:&error];
    if (error) {
        NSLog(@"Error writing: %@", error);
    } else {
        NSURL *applicationSupportURL = [[NSFileManager defaultManager] applicationSupportDirectoryURL];
        NSString *serversPath = [[applicationSupportURL URLByAppendingPathComponent:SERVERS_DIRNAME isDirectory:YES] path];
        BOOL isDir = NO;
        if ([[NSFileManager defaultManager] fileExistsAtPath:serversPath isDirectory:&isDir] == NO) {
            if ([[NSFileManager defaultManager] createDirectoryAtPath:serversPath withIntermediateDirectories:NO attributes:nil error:NULL] == NO) {
                NSLog(@"Unable to save server info");
                return;
            }
        } else if (isDir == NO) {
            NSLog(@"Unable to save server info");
            return;
        }
        
        NSString *path = [searchGroupServerFiles objectForKey:[serverInfo name]];
        if (path)
            [[NSFileManager defaultManager] removeItemAtPath:path error:NULL];
        path = [serversPath stringByAppendingPathComponent:[NSString stringWithFormat:@"%@-%@.bdsksearch", [serverInfo name], suppression ? @"removed" : [serverInfo type]]];
        [data writeToFile:path atomically:YES];
        [searchGroupServerFiles setObject:path forKey:[serverInfo name]];
    }
}

- (void)deleteServerFile:(BDSKServerInfo *)serverInfo {
    NSString *path = [searchGroupServerFiles objectForKey:[serverInfo name]];
    if (path) {
        [[NSFileManager defaultManager] removeItemAtPath:path error:NULL];
        [searchGroupServerFiles removeObjectForKey:[serverInfo name]];
    }
}

- (NSArray *)servers { 
    return searchGroupServers;
}

- (BOOL)isCustomizedDefaultServerName:(NSString *)name {
    return [defaultSearchGroupServerNames containsObject:name] && [searchGroupServerFiles objectForKey:name];
}

- (void)addServer:(BDSKServerInfo *)serverInfo
{
    // this also makes sure any password is saved in the keychain
    [self saveServerFile:serverInfo forSuppression:NO];
    [searchGroupServers addObject:[serverInfo copy]];
    [searchGroupServers sortUsingDescriptors:sortDescriptors];
}

- (void)setServer:(BDSKServerInfo *)serverInfo atIndex:(NSUInteger)idx {
    BDSKServerInfo *oldServerInfo = [searchGroupServers objectAtIndex:idx];
    if ([[oldServerInfo name] isEqualToString:[serverInfo name]] == NO) {
        if ([defaultSearchGroupServerNames containsObject:[oldServerInfo name]])
            [self saveServerFile:oldServerInfo forSuppression:YES];
        else
            [self deleteServerFile:oldServerInfo];
    }
    // this also makes sure any password is saved in the keychain
    [self saveServerFile:serverInfo forSuppression:NO];
    [searchGroupServers replaceObjectAtIndex:idx withObject:[serverInfo copy]];
    [searchGroupServers sortUsingDescriptors:sortDescriptors];
}

- (void)removeServerAtIndex:(NSUInteger)idx {
    BDSKServerInfo *info = [searchGroupServers objectAtIndex:idx];
    if ([defaultSearchGroupServerNames containsObject:[info name]])
        [self saveServerFile:info forSuppression:YES];
    else
        [self deleteServerFile:info];
    [searchGroupServers removeObjectAtIndex:idx];
}

- (void)resetServerAtIndex:(NSUInteger)idx {
    NSString *name = [[searchGroupServers objectAtIndex:idx] name];
    NSURL *fileURL = [[NSBundle mainBundle] URLForResource:SERVERS_FILENAME withExtension:@"plist"];
    NSArray *serverDicts = [NSArray arrayWithContentsOfURL:fileURL error:NULL];
    for (NSDictionary *dict in serverDicts) {
        if ([[dict objectForKey:@"name"] isEqualToString:name]) {
            BDSKServerInfo *info = [[BDSKServerInfo alloc] initWithDictionary:dict];
            [self deleteServerFile:info];
            [searchGroupServers replaceObjectAtIndex:idx withObject:info];
            break;
        }
    }
}

@end
