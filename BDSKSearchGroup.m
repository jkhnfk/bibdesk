//
//  BDSKSearchGroup.m
//  Bibdesk
//
//  Created by Adam Maxwell on 12/23/06.
/*
 This software is Copyright (c) 2006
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

#import "BDSKSearchGroup.h"
#import "BDSKEntrezGroupServer.h"
#import "BDSKZoomGroupServer.h"
#import "BDSKMacroResolver.h"
#import "NSImage_BDSKExtensions.h"
#import "BDSKPublicationsArray.h"
#import "BDSKServerInfo.h"
#import "BDSKISIGroupServer.h"
#import "BDSKDBLPGroupServer.h"
#import "BDSKSRUGroupServer.h"
#import "BDSKGroup+Scripting.h"
#import "BibItem.h"
#import "BibDocument_Groups.h"
#import "BDSKStringConstants.h"
#import "NSString_BDSKExtensions.h"
#import "NSPointerFunctions_BDSKExtensions.h"
#import "NSPasteboard_BDSKExtensions.h"
#import "NSFileManager_BDSKExtensions.h"

NSString * const BDSKSearchGroupEntrez = @"entrez";
NSString * const BDSKSearchGroupZoom = @"zoom";
NSString * const BDSKSearchGroupSRU = @"sru";
NSString * const BDSKSearchGroupDBLP = @"dblp";
NSString * const BDSKSearchGroupISI = @"isi";

NSString * const BDSKSearchGroupURLScheme = @"x-bdsk-search";

static NSMapTable *BDSKSearchGroupURLQueryKeys = nil;

@interface BDSKSearchGroup ()
+ (id<BDSKSearchGroupServer>)copyServerWithGroup:(id<BDSKSearchGroup>)group serverInfo:(BDSKServerInfo *)info;
@end

@implementation BDSKSearchGroup

@synthesize searchTerm, history;
@dynamic type, serverInfo, numberOfAvailableResults, errorMessage, hasMoreResults, searchStringFormatter;

+ (void)initialize {
    BDSKINITIALIZE;
    BDSKSearchGroupURLQueryKeys = [[NSMapTable alloc] initWithKeyPointerFunctions:[NSPointerFunctions caseInsensitiveStringPointerFunctions] valuePointerFunctions:[NSPointerFunctions strongObjectPointerFunctions] capacity:18];
    NSString *keys[18] = {@"searchTerm", @"term", @"name", @"database", @"db", @"password", @"username", @"user", @"recordSyntax", @"syntax", @"resultEncoding", @"encoding", @"removeDiacritics", @"secure", @"https", @"lite", @"type", @"version"};
    NSString *objects[18] = {@"searchTerm", @"searchTerm", @"name", @"database", @"database", @"password", @"username", @"username", @"recordSyntax", @"recordSyntax", @"resultEncoding", @"resultEncoding", @"removeDiacritics", @"secure", @"secure", @"lite", @"type", @"version"};
    NSUInteger i;
    for (i = 0; i < 16; i++)
        [BDSKSearchGroupURLQueryKeys setObject:objects[i] forKey:keys[i]];
}

+ (NSSet *)keyPathsForValuesAffectingValueForKey:(NSString *)key {
    NSSet *keyPaths = [super keyPathsForValuesAffectingValueForKey:key];
    if ([key isEqualToString:@"label"])
        keyPaths = [keyPaths setByAddingObjectsFromSet:[NSSet setWithObjects:@"searchTerm", nil]];
    return keyPaths;
}

// old designated initializer
- (instancetype)initWithName:(NSString *)aName;
{
    // ignore the name, because if this is called it's a dummy name anyway
    return [self initWithServerInfo:[BDSKServerInfo defaultServerInfoWithType:BDSKSearchGroupEntrez] searchTerm:nil];
}

// designated initializer
- (instancetype)initWithServerInfo:(BDSKServerInfo *)info searchTerm:(NSString *)string;
{
    NSString *aName = (([info name] ?: [info database]) ?: string) ?: NSLocalizedString(@"Empty", @"Name for empty search group");
    self = [super initWithName:aName];
    if (self) {
        if ([info type] == nil) {
            self = nil;
        } else {
            searchTerm = [string copy];
            history = nil;
            server = [[self class] copyServerWithGroup:self serverInfo:info];
            [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(applicationWillTerminate:) name:NSApplicationWillTerminateNotification object:nil];
        }
    }
    return self;
}

- (instancetype)initWithDictionary:(NSDictionary *)groupDict {
    NSString *aSearchTerm = [groupDict objectForKey:@"search term"];
    NSArray *aHistory = [groupDict objectForKey:@"history"];
    BDSKServerInfo *serverInfo = [[BDSKServerInfo alloc] initWithDictionary:groupDict];
    
    self = [self initWithServerInfo:serverInfo searchTerm:aSearchTerm];
    if (self) {
        [self setHistory:aHistory];
    }

    NSAssert2([groupDict objectForKey:@"class"] == nil || [NSClassFromString([groupDict objectForKey:@"class"]) isSubclassOfClass:[self class]], @"attempt to instantiate %@ instead of %@", [self class], [groupDict objectForKey:@"class"]);
    return self;
}

- (instancetype)initWithURL:(NSURL *)bdsksearchURL {
    NSDictionary *dictionary = nil;
    
    if ([bdsksearchURL isFileURL]) {
        
        dictionary = [NSDictionary dictionaryWithContentsOfURL:bdsksearchURL error:NULL];
        Class groupClass = NSClassFromString([dictionary objectForKey:@"class"]);
        if (groupClass && groupClass != [self class]) {
            self = [[groupClass class] alloc];
        }
        
    } else {
        
        dictionary = [[self class] dictionaryWithBdsksearchURL:bdsksearchURL];
        
    }
    
    return [self initWithDictionary:dictionary];
}

- (NSDictionary *)dictionaryValue {
    NSMutableDictionary *groupDict = [[[self serverInfo] dictionaryValue] mutableCopy];
    
    [groupDict setValue:[self type] forKey:@"type"];
    [groupDict setValue:[self searchTerm] forKey:@"search term"];
    [groupDict setValue:[self history] forKey:@"history"];
    [groupDict setValue:NSStringFromClass([self class]) forKey:@"class"];
    
    return groupDict;
}

- (id)copyWithZone:(NSZone *)aZone {
	return [[[self class] alloc] initWithServerInfo:[self serverInfo] searchTerm:searchTerm];
}

- (void)dealloc
{
    // should always be on the main thread, see BibDocument, but be sure
    if (server)
        BDSKENSURE_MAIN_THREAD( [server terminate]; );
}

// Logging

- (NSString *)description;
{
    return [NSString stringWithFormat:@"<%@ %p>: {\n\tis downloading: %@\n\tname: %@\ntype: %@\nserverInfo: %@\n }", [self class], self, ([self isRetrieving] ? @"yes" : @"no"), [self name], [self type], [self serverInfo]];
}

- (void)applicationWillTerminate:(NSNotification *)aNotification{
    [server terminate];
    server = nil;
}

#pragma mark BDSKGroup overrides

// note that pointer equality is used for these groups, so names can overlap, and users can have duplicate searches

- (NSImage *)icon {
    static NSImage *icon = nil;
    if (icon == nil) {
        NSImage *image = [NSImage imageNamed:@"searchGroup"];
        icon = [[NSImage alloc] initSmallBitmapWithDrawingHandler:^(NSRect rect){
            [image drawInRect:rect fromRect:NSZeroRect operation:NSCompositingOperationCopy fraction:1.0];
        }];
        [icon setAccessibilityDescription:NSLocalizedString(@"search group", @"Accessibility description")];
    }
    return icon;
}

- (NSString *)name {
    return [[self serverInfo] name] ?: @"";
}

- (NSString *)label {
    NSString *label = [self searchTerm];
    return [label length] > 0 ? label : NSLocalizedString(@"(Empty)", @"Empty group label");
}

- (BDSKGroupType)groupType { return BDSKSearchGroupType; }

- (BOOL)isEditable { return YES; }

- (BOOL)isRetrieving { return [server isRetrieving]; }

- (BOOL)failedDownload { return [server failedDownload]; }

- (NSString *)errorMessage { return [server errorMessage]; }

#pragma mark Searching

- (BOOL)shouldRetrievePublications {
    return [super shouldRetrievePublications] && [NSString isEmptyString:[self searchTerm]] == NO;
}

- (void)retrievePublications {
    [server retrieveWithSearchTerm:[self searchTerm]];
    // use this to notify the tableview to start the progress indicators and disable the button
    [self notifyUpdate];
}

- (void)search;
{
    if ([self isRetrieving] == NO) {
        // call this also for empty searchTerm, so the server can reset itself
        [self retrievePublications];
    }
}

- (void)reset;
{
    [server reset];
    [self setPublications:@[]];
}

- (NSFormatter *)searchStringFormatter { return [server searchStringFormatter]; }

#pragma mark Accessors

- (NSString *)type { return [server type]; }

- (BDSKServerInfo *)serverInfo { return [server serverInfo]; }

- (void)setServerInfo:(BDSKServerInfo *)info;
{
    if ([[info type] isEqualToString:[server type]] == NO) {
        [server terminate];
        server = [[self class] copyServerWithGroup:self serverInfo:info];
    } else {
        [server setServerInfo:info];
    }
    [[self document] groupNameDidChange:self];
    [self reset];
}

- (void)setSearchTerm:(NSString *)aTerm;
{
    // should this be undoable?
    
    if ([aTerm isEqualToString:searchTerm] == NO) {
        searchTerm = [aTerm copy];
        
        [self reset];
        [self search];
    }
}

- (NSInteger)numberOfAvailableResults { return [server numberOfAvailableResults]; }

- (BOOL)hasMoreResults;
{
    return [server numberOfAvailableResults] > [server numberOfFetchedResults];
}

#pragma mark NSFilePromiseProviderDelegate

- (NSString *)filePromiseProvider:(NSFilePromiseProvider *)filePromiseProvider fileNameForType:(NSString *)fileType {
    return [[[self serverInfo] name] stringByAppendingPathExtension:@"bdsksearch"];
}

- (void)filePromiseProvider:(NSFilePromiseProvider *)filePromiseProvider writePromiseToURL:(NSURL *)fileURL completionHandler:(void (^)(NSError *))completionHandler {
    NSMutableDictionary *plist = [[self dictionaryValue] mutableCopy];
    
    // we probably don't want to share this info with anyone else
    [plist removeObjectForKey:@"search term"];
    [plist removeObjectForKey:@"history"];
    
    if ([[filePromiseProvider userInfo] isEqual:@"BDSKIncludePassword"]) {
        NSString *password = nil;
        if ([[self serverInfo] getUsername:NULL password:&password]) {
            NSMutableDictionary *options = [[plist objectForKey:@"options"] mutableCopy] ?: [NSMutableDictionary dictionary];
            [options setObject:password forKey:@"password"];
            [plist setObject:options forKey:@"options"];
        }
    }
    
    [plist writeToURL:fileURL atomically:YES];
    
    completionHandler(nil);
}


#pragma mark -

+ (NSDictionary *)dictionaryWithBdsksearchURL:(NSURL *)bdsksearchURL {
    BDSKPRECONDITION([[bdsksearchURL scheme] isEqualToString:BDSKSearchGroupURLScheme]);
    
    NSString *aHost = [[bdsksearchURL host] stringByRemovingPercentEncoding];
    NSString *aPort = [[bdsksearchURL port] stringValue];
    NSString *path = [bdsksearchURL path];
    NSString *aDatabase = nil;
    NSString *aName = [[bdsksearchURL parameterString] stringByRemovingPercentEncoding];
    NSString *aSearchTerm = nil;
    NSString *aType = BDSKSearchGroupZoom;
    NSMutableDictionary *options = [NSMutableDictionary dictionary];
    
    // since 10.15 the parameter is included in the path rather than returned by parameterString
    if (aName == nil) {
        NSUInteger semicolon = [path rangeOfString:@";"].location;
        if (semicolon != NSNotFound) {
            path = [path substringToIndex:semicolon];
            aName = [[path substringFromIndex:semicolon + 1] stringByRemovingPercentEncoding];
        }
    }
    aDatabase = [([path hasPrefix:@"/"] ? [path substringFromIndex:1] : path ?: @"") stringByRemovingPercentEncoding];
    
    [options setValue:[[bdsksearchURL password] stringByRemovingPercentEncoding] forKey:@"password"];
    [options setValue:[[bdsksearchURL user] stringByRemovingPercentEncoding] forKey:@"username"];
    
    if (aPort == nil) {
        if ([aHost isCaseInsensitiveEqual:BDSKSearchGroupEntrez])
            aType = BDSKSearchGroupEntrez;
        else if ([aHost isCaseInsensitiveEqual:BDSKSearchGroupISI])
            aType = BDSKSearchGroupISI;
        else if ([aHost isCaseInsensitiveEqual:BDSKSearchGroupDBLP])
            aType = BDSKSearchGroupDBLP;
    }
    
    for (NSString *query in [[bdsksearchURL query] componentsSeparatedByString:@"&"]) {
        NSUInteger idx = [query rangeOfString:@"="].location;
        if (idx != NSNotFound && idx > 0) {
            NSString *key = [query substringToIndex:idx];
            NSString *value = [[query substringFromIndex:idx + 1] stringByRemovingPercentEncoding];
            key = [BDSKSearchGroupURLQueryKeys objectForKey:key] ?: key;
            if ([key isEqualToString:@"searchTerm"]) {
                aSearchTerm = value;
            } else if ([key isEqualToString:@"name"]) {
                aName = value;
            } else if ([key isEqualToString:@"database"]) {
                aDatabase = value;
            } else if ([key isEqualToString:@"type"]) {
                if ([value isCaseInsensitiveEqual:BDSKSearchGroupSRU])
                    aType = BDSKSearchGroupSRU;
                else if ([value isCaseInsensitiveEqual:BDSKSearchGroupZoom])
                    aType = BDSKSearchGroupZoom;
                else if ([value isCaseInsensitiveEqual:BDSKSearchGroupEntrez])
                    aType = BDSKSearchGroupEntrez;
                else if ([value isCaseInsensitiveEqual:BDSKSearchGroupISI])
                    aType = BDSKSearchGroupISI;
                else if ([value isCaseInsensitiveEqual:BDSKSearchGroupDBLP])
                    aType = BDSKSearchGroupDBLP;
            } else {
                if ([key isEqualToString:@"removeDiacritics"] || [key isEqualToString:@"secure"] || [key isEqualToString:@"lite"]) {
                    if ([value boolValue] == NO) continue;
                    value = @"YES";
                }
                [options setValue:value forKey:key];
            }
        }
    }
    
    NSMutableDictionary *dictionary = [NSMutableDictionary dictionaryWithCapacity:7];
    [dictionary setValue:aType forKey:@"type"];
    [dictionary setValue:aName ?: aDatabase forKey:@"name"];
    [dictionary setValue:aDatabase forKey:@"database"];
    [dictionary setValue:aSearchTerm forKey:@"search term"];
    if ([aType isEqualToString:BDSKSearchGroupZoom] || [aType isEqualToString:BDSKSearchGroupSRU]) {
        [dictionary setValue:aHost forKey:@"host"];
        [dictionary setValue:aPort forKey:@"port"];
        [dictionary setValue:options forKey:@"options"];
    } else if ([aType isEqualToString:BDSKSearchGroupISI] && [options count] > 0) {
        [dictionary setValue:options forKey:@"options"];
    }
    
    return dictionary;
}

+ (id<BDSKSearchGroupServer>)copyServerWithGroup:(id<BDSKSearchGroup>)group serverInfo:(BDSKServerInfo *)info {
    NSString *aType = [info type];
    Class serverClass = Nil;
    if ([aType isEqualToString:BDSKSearchGroupEntrez])
        serverClass = [BDSKEntrezGroupServer class];
    else if ([aType isEqualToString:BDSKSearchGroupZoom])
        serverClass = [BDSKZoomGroupServer class];
    else if ([aType isEqualToString:BDSKSearchGroupSRU])
        serverClass = [BDSKSRUGroupServer class];
    else if ([aType isEqualToString:BDSKSearchGroupDBLP])
        serverClass = [BDSKDBLPGroupServer class];
    else if ([aType isEqualToString:BDSKSearchGroupISI])
        serverClass = [BDSKISIGroupServer class];
    else
        BDSKASSERT_NOT_REACHED("unknown search group type");
    return [[serverClass alloc] initWithGroup:group serverInfo:info];
}

@end

#pragma mark -

@implementation BDSKGroupSearch

- (instancetype)initWithMacroResolver:(BDSKMacroResolver *)aMacroResolver {
    self = [super init];
    if (self) {
        macroResolver = aMacroResolver;
        publications = nil;
        server = nil;
        completionHandler = NULL;
    }
    return self;
}

+ (void)searchUsingSearchTerm:(NSString *)searchTerm serverInfo:(BDSKServerInfo *)serverInfo macroResolver:(BDSKMacroResolver *)macroResolver completionHandler:(void(^)(NSArray<BibItem *> *publications))completionHandler {
    if (serverInfo == nil) {
        serverInfo = [[BDSKServerInfo alloc] initWithType:BDSKSearchGroupEntrez name:@"PubMed" database:@"pubmed" host:nil port:nil options:nil];
    }
    BDSKGroupSearch *search = [[self alloc] initWithMacroResolver:macroResolver];
    [search searchUsingSearchTerm:searchTerm serverInfo:serverInfo completionHandler:completionHandler];
}

- (void)searchUsingSearchTerm:(NSString *)searchTerm serverInfo:(BDSKServerInfo *)serverInfo completionHandler:(void(^)(NSArray<BibItem *> *publications))aCompletionHandler {
    server = [BDSKSearchGroup copyServerWithGroup:self serverInfo:serverInfo];
    
    completionHandler = [aCompletionHandler copy];
    
    importFinished = NO;
    
    strongSelf = self;
    
    [server retrieveWithSearchTerm:searchTerm];
}

#pragma mark BDSKSearchGroup protocol

- (void)addPublications:(NSArray *)pubs {
    publications = nil;
    if ([pubs count] > 0)
        publications = [pubs copy];
    importFinished = YES;
    [server terminate];
    server = nil;
    if (completionHandler) {
        completionHandler(publications);
        completionHandler = nil;
        strongSelf = nil;
    }
}

- (BDSKPublicationsArray *)publications { return nil; }

- (BDSKMacroResolver *)macroResolver { return macroResolver; }

- (NSUndoManager *)undoManager { return nil; }

- (NSURL *)fileURL { return nil; }

- (NSString *)basePath { return nil; }

- (NSString *)documentInfoForKey:(NSString *)key { return nil; }

- (BOOL)isDocument { return NO; }

- (NSWindow *)windowForSheetForObject:(id)object {return nil; }

@end
