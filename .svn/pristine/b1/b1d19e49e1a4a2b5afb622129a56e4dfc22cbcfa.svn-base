//
//  BDSKServerInfo.m
//  Bibdesk
//
//  Created by Christiaan Hofman on 12/30/06.
/*
 This software is Copyright (c) 2006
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

#import "BDSKServerInfo.h"
#import "BDSKSearchGroup.h"
#import "NSString_BDSKExtensions.h"
#import "NSError_BDSKExtensions.h"
#import "BDSKPasswordController.h"
#import "BDSKReadWriteLock.h"

#define TYPE_KEY             @"type"
#define NAME_KEY             @"name" 
#define DATABASE_KEY         @"database"
#define HOST_KEY             @"host"
#define PORT_KEY             @"port"
#define OPTIONS_KEY          @"options"
#define PASSWORD_KEY         @"password"
#define USERNAME_KEY         @"username"
#define RECORDSYNTAX_KEY     @"recordSyntax"
#define RESULTENCODING_KEY   @"resultEncoding"
#define QUERYCONFIG_KEY      @"queryConfig"
#define REMOVEDIACRITICS_KEY @"removeDiacritics"
#define LITE_KEY             @"lite"
#define SECURE_KEY           @"secure"

#define DEFAULT_NAME     NSLocalizedString(@"New Server", @"")
#define DEFAULT_DATABASE @"database"
#define DEFAULT_HOST     @"host.domain.com"
#define DEFAULT_PORT     @"0"

#define ISI_SERVER @"search.webofknowledge.com"

// IMPORTANT WARNING:
// When anything changes about server infos, e.g. a new type is added, this should be carefully considered, as it has many consequences for data integrity and and the editing sheet.
// Assumptions are made in BDSKSearchGroup and BDSKSearchGroupSheetController.
// Currently, anything other than zoom is expected to have just a type, name, and database.
// Also when other validations are necessary, changing the type must make sure that the data validates properly for the new type, if necessary adding missing values.

static inline BOOL isEqualOrBothNil(id object1, id object2) {
    return (object1 == nil && object2 == nil) || [object1 isEqual:object2];
}

static inline BOOL isEqualOrBothEmpty(id object1, id object2) {
    return ([object1 count] == 0 && [object2 count] == 0) || [object1 isEqual:object2];
}

@implementation BDSKServerInfo

@synthesize type, name, database;
@dynamic dictionaryValue, host, port, username, recordSyntax, resultEncoding, queryConfig, removeDiacritics, secure, lite, options, entrez, zoom, ISI, DBLP, SRU, serverType, URLValue;

+ (BOOL)accessInstanceVariablesDirectly { return NO; }

+ (instancetype)defaultServerInfoWithType:(NSString *)aType;
{
    BOOL isZoomOrSRU = [aType isEqualToString:BDSKSearchGroupZoom] || [aType isEqualToString:BDSKSearchGroupSRU];
    
    return [[[self class] alloc] initWithType:aType
                                         name:DEFAULT_NAME
                                     database:DEFAULT_DATABASE
                                         host:isZoomOrSRU ? DEFAULT_HOST : nil
                                         port:isZoomOrSRU ? DEFAULT_PORT : nil
                                      options:isZoomOrSRU ? @{} : nil];
}

- (instancetype)initWithType:(NSString *)aType name:(NSString *)aName database:(NSString *)aDbase host:(NSString *)aHost port:(NSString *)aPort options:(NSDictionary *)opts;
{
    self = [super init];
    if (self) {
        type = [aType copy];
        name = [aName copy];
        database = [aDbase copy];
        passwordInKeychain = NO;
        if ([self isKindOfClass:[BDSKMutableServerInfo class]] == NO)
            passwordLock = [[BDSKReadWriteLock alloc] init];
        if ([self isEntrez] || [self isISI] || [self isDBLP]) {
            host = nil;
            port = nil;
            password = [[opts objectForKey:PASSWORD_KEY] copy];
            options = [opts count] > 0 ? [opts mutableCopy] : nil;
            [options removeObjectForKey:PASSWORD_KEY];
        } else if ([self isZoom] || [self isSRU]) {
            host = [aHost copy];
            port = [aPort copy];
            password = [[opts objectForKey:PASSWORD_KEY] copy];
            options = [opts mutableCopy];
            [options removeObjectForKey:PASSWORD_KEY];
        } else {
            self = nil;
        }
    }
    return self;
}

- (instancetype)initWithType:(NSString *)aType name:(NSString *)aName database:(NSString *)aDbase host:(NSString *)aHost port:(NSString *)aPort options:(NSDictionary *)opts password:(NSString *)aPassword passwordInKeychain:(BOOL)flag;
{
    self = [self initWithType:aType name:aName database:aDbase host:aHost port:aPort options:opts];
    if (self) {
        password = [aPassword copy];
        passwordInKeychain = flag;
    }
    return self;
}

- (instancetype)initWithDictionary:(NSDictionary *)info;
{    
    self = [self initWithType:[info objectForKey:TYPE_KEY]
                         name:[info objectForKey:NAME_KEY]
                     database:[info objectForKey:DATABASE_KEY]
                         host:[info objectForKey:HOST_KEY]
                         port:[info objectForKey:PORT_KEY]
                      options:[info objectForKey:OPTIONS_KEY]];
    return self;
}

- (id)copyWithZone:(NSZone *)aZone {
    [passwordLock lockForReading];
    id copy = [[BDSKServerInfo alloc] initWithType:[self type] name:[self name] database:[self database] host:[self host] port:[self port] options:options password:password passwordInKeychain:passwordInKeychain];
    [passwordLock unlock];
    return copy;
}

- (id)mutableCopyWithZone:(NSZone *)aZone {
    [passwordLock lockForReading];
    id copy = [[BDSKMutableServerInfo alloc] initWithType:[self type] name:[self name] database:[self database] host:[self host] port:[self port] options:options password:password passwordInKeychain:passwordInKeychain];
    [passwordLock unlock];
    return copy;
}

- (BOOL)isEqual:(id)other {
    BOOL isEqual = YES;
    // we don't compare the name, as that is just a label
    if ([other isKindOfClass:[BDSKServerInfo self]] == NO ||
        [[self type] isEqualToString:[(BDSKServerInfo *)other type]] == NO ||
        isEqualOrBothNil([self database], [other database]) == NO)
        isEqual = NO;
    else if ([self isZoom] || [self isSRU])
        isEqual = isEqualOrBothNil([self host], [other host]) &&
                  isEqualOrBothNil([self port], [(BDSKServerInfo *)other port]) &&
                  isEqualOrBothEmpty(options, [(BDSKServerInfo *)other options]);
    else if ([self isISI])
        isEqual = isEqualOrBothEmpty(options, [(BDSKServerInfo *)other options]);
    return isEqual;
}

- (NSUInteger)hash {
    NSUInteger prime = 31;
    NSUInteger hash = prime * [[self type] hash] + [[self database] hash];
    if ([self isZoom] || [self isSRU]) {
        hash = prime * hash + [[self host] hash];
        hash = prime * hash + [[self port] hash];
    }
    if ([self isZoom] || [self isSRU] || [self isISI]) {
        if ([options count])
            hash = prime * hash + [options hash];
    }
    return hash;
}

- (NSDictionary *)dictionaryValue {
    [self savePasswordInKeychain];
    NSMutableDictionary *info = [NSMutableDictionary dictionaryWithCapacity:7];
    [info setValue:[self type] forKey:TYPE_KEY];
    [info setValue:[self name] forKey:NAME_KEY];
    [info setValue:[self database] forKey:DATABASE_KEY];
    if ([self isZoom] || [self isSRU]) {
        [info setValue:[self host] forKey:HOST_KEY];
        [info setValue:[self port] forKey:PORT_KEY];
    } else if ([self isISI] && [options count] > 0) {
        [info setValue:[self options] forKey:OPTIONS_KEY];
    }
    return info;
}

- (NSString *)host { return [self isZoom] || [self isSRU] ? host : nil; }

- (NSString *)port { return [self isZoom] || [self isSRU] ? port : nil; }

- (NSString *)username { return [options objectForKey:USERNAME_KEY]; }

- (NSString *)recordSyntax { return [options objectForKey:RECORDSYNTAX_KEY]; }

- (NSString *)resultEncoding { return [options objectForKey:RESULTENCODING_KEY]; }

- (NSString *)queryConfig { return [options objectForKey:QUERYCONFIG_KEY]; }

- (BOOL)removeDiacritics { return [[options objectForKey:REMOVEDIACRITICS_KEY] boolValue]; }

- (BOOL)isSecure { return [[options objectForKey:SECURE_KEY] boolValue]; }

- (BOOL)isLite { return [[options objectForKey:LITE_KEY] boolValue]; }

- (NSDictionary *)options {
    return ([self isZoom]  || [self isSRU] || [options count] > 0) ? [options copy] : nil;
}

- (BOOL)isEntrez { return [[self type] isEqualToString:BDSKSearchGroupEntrez]; }
- (BOOL)isZoom { return [[self type] isEqualToString:BDSKSearchGroupZoom]; }
- (BOOL)isISI { return [[self type] isEqualToString:BDSKSearchGroupISI]; }
- (BOOL)isDBLP { return [[self type] isEqualToString:BDSKSearchGroupDBLP]; }
- (BOOL)isSRU { return [[self type] isEqualToString:BDSKSearchGroupSRU]; }

- (BDSKServerType)serverType {
    if ([self isEntrez])
        return BDSKServerTypeEntrez;
    if ([self isZoom])
        return BDSKServerTypeZoom;
    if ([self isSRU])
        return BDSKServerTypeSRU;
    if ([self isDBLP])
        return BDSKServerTypeDBLP;
    if ([self isISI])
        return BDSKServerTypeISI;
    BDSKASSERT_NOT_REACHED("Unknown search type");
    return BDSKServerTypeEntrez;
}

- (BOOL)getUsername:(NSString **)outUsername password:(NSString **)outPassword {
    if ([self isEntrez] || [self isDBLP])
        return NO;
    NSString *user = [self username];
    if (user == nil)
        return NO;
    [passwordLock lockForReading];
    NSString *pw = password;
    [passwordLock unlock];
    if (pw == nil) {
        NSString *server = [self isISI] ? ISI_SERVER : [self host];
        if (server == nil)
            return NO;
        pw = [BDSKPasswordController passwordForKeychainServer:server port:[[self port] integerValue] account:user];
        if (pw == nil)
            return NO;
        [passwordLock lockForWriting];
        passwordInKeychain = YES;
        password = [pw copy];
        [passwordLock unlock];
    }
    if (outUsername)
        *outUsername = user;
    if (outPassword)
        *outPassword = pw;
    return YES;
}

- (void)savePasswordInKeychain {
    if ([self isEntrez] || [self isDBLP])
        return;
    // don't get the password from the keychain
    [passwordLock lockForReading];
    NSString *aPassword = passwordInKeychain ? nil : password;
    [passwordLock unlock];
    if (aPassword == nil)
        return;
    NSString *account = [self username];
    NSString *server = [self isISI] ? ISI_SERVER : [self host];
    if (account == nil || server == nil)
        return;
    if ([BDSKPasswordController addOrModifyPassword:aPassword forKeychainServer:server port:[[self port] integerValue] account:account]) {
        [passwordLock lockForWriting];
        passwordInKeychain = YES;
        [passwordLock unlock];
    }
}

static inline NSString *escapeUser(NSString *string) {
    return [string stringByAddingPercentEncodingWithAllowedCharacters:[NSCharacterSet URLUserAllowedCharacterSet]];
}

static inline NSString *escapeHost(NSString *string) {
    return [string stringByAddingPercentEncodingWithAllowedCharacters:[NSCharacterSet URLHostAllowedCharacterSet]];
}

static NSString *escapeDatabase(NSString *string) {
    return [string stringByAddingPercentEncodingWithAllowedCharacters:[NSCharacterSet URLPathAllowedCharacterSet]];
}

static NSString *escapeName(NSString *string) {
    static NSCharacterSet *URLNameAllowedCharacterSet = nil;
    if (URLNameAllowedCharacterSet == nil) {
        NSMutableCharacterSet *tmpSet = [[NSCharacterSet URLPathAllowedCharacterSet] mutableCopy];
        [tmpSet removeCharactersInString:@"/"];
        URLNameAllowedCharacterSet = [tmpSet copy];
    }
    return [string stringByAddingPercentEncodingWithAllowedCharacters:URLNameAllowedCharacterSet];
}

- (NSURL *)URLValue {
    [self savePasswordInKeychain];
    NSURLComponents *components = [[NSURLComponents alloc] init];
    [components setScheme:BDSKSearchGroupURLScheme];
    NSString *username = [self username];
    if (username)
        [components setPercentEncodedUser:escapeUser(username)];
    if ([self isZoom] || [self isSRU]) {
        [components setPercentEncodedHost:escapeHost([self host])];
        [components setPort:[NSNumber numberWithInteger:[[self port] integerValue]]];
    } else {
        [components setPercentEncodedHost:[self type]];
    }
    [components setPercentEncodedPath:[NSString stringWithFormat:@"/%@;%@", escapeDatabase([self database]), escapeName([self name])]];
    if ([self isZoom]) {
        NSMutableArray *query = [NSMutableArray array];
        [options enumerateKeysAndObjectsUsingBlock:^(NSString *key, NSString *value, BOOL *stop){
            if ([key isEqualToString:USERNAME_KEY] == NO) {
                if ([key isEqualToString:REMOVEDIACRITICS_KEY])
                    value = [self removeDiacritics] ? @"1" : @"0";
                [query addObject:[NSString stringWithFormat:@"%@=%@", key, [value stringByAddingPercentEscapesForQueryTerm]]];
            }
        }];
        if ([query count])
            [components setPercentEncodedQuery:[query componentsJoinedByString:@"&"]];
    } else if ([self isSRU]) {
        NSMutableArray *query = [NSMutableArray arrayWithObject:@"type=sru"];
        [options enumerateKeysAndObjectsUsingBlock:^(NSString *key, NSString *value, BOOL *stop){
            if ([key isEqualToString:SECURE_KEY] == NO)
                [query addObject:[NSString stringWithFormat:@"%@=%@", key, [value stringByAddingPercentEscapesForQueryTerm]]];
            else if ([self isSecure])
                [components setPercentEncodedQuery:@"secure=1"];
        }];
        [components setPercentEncodedQuery:[query componentsJoinedByString:@"&"]];
    } else if ([self isISI] && [self isLite]) {
        [components setPercentEncodedQuery:@"lite=1"];
    }
    NSURL *url = [components URL];
    return url;
}

@end


@implementation BDSKMutableServerInfo

@dynamic type, name, database, host, port, password, username, recordSyntax, resultEncoding, removeDiacritics, secure, lite, options, serverType;

static NSSet *keysAffectedByType = nil;
static NSSet *typeSet = nil;

+ (void)initialize {
    BDSKINITIALIZE;
    keysAffectedByType = [[NSSet alloc] initWithObjects:@"serverType", @"zoom", @"SRU", @"ISI", @"entrez", @"DBLP", HOST_KEY, PORT_KEY, PASSWORD_KEY, USERNAME_KEY, RECORDSYNTAX_KEY, RESULTENCODING_KEY, REMOVEDIACRITICS_KEY, SECURE_KEY, LITE_KEY, nil];
    typeSet = [[NSSet alloc] initWithObjects:TYPE_KEY, nil];
}

+ (NSSet *)keyPathsForValuesAffectingValueForKey:(NSString *)key {
    NSSet *set = [super keyPathsForValuesAffectingValueForKey:key];
    if ([keysAffectedByType containsObject:key])
        return [set count] > 0 ? [set setByAddingObjectsFromSet:typeSet] : typeSet;
    return set;
}

- (instancetype)initWithType:(NSString *)aType name:(NSString *)aName database:(NSString *)aDbase host:(NSString *)aHost port:(NSString *)aPort options:(NSDictionary *)opts {
    self = [super initWithType:aType name:aName database:aDbase host:aHost port:aPort options:opts];
    if (self) {
        passwordLock = nil;
    }
    return self;
}

// When changing the type, all data must be properly updated to be valid, taking into account the condition implict in the validation methods
- (void)setType:(NSString *)newType {
    if ([type isEqualToString:newType] == NO) {
        type = newType;
        if ([self isZoom] || [self isSRU]) {
            if (host == nil)
                [self setHost:DEFAULT_HOST];
            if (port == nil)
                [self setPort:DEFAULT_PORT];
            password = nil;
            options = [[NSMutableDictionary alloc] init];
        } else {
            password = nil;
            options = nil;
        }
        passwordInKeychain = NO;
    }
}

- (void)setName:(NSString *)newName;
{
    if (name != newName) {
        name = [newName copy];
    }
}

- (void)setDatabase:(NSString *)newDbase;
{
    if (database != newDbase) {
        database = [newDbase copy];
    }
}

- (void)setHost:(NSString *)newHost;
{
    if (host != newHost) {
        if (passwordInKeychain && isEqualOrBothNil(host, newHost) == NO)
            passwordInKeychain = NO;
        host = [newHost copy];
    }
}

- (void)setPort:(NSString *)newPort;
{
    if (port != newPort) {
        if (passwordInKeychain && isEqualOrBothNil(port, newPort) == NO)
            passwordInKeychain = NO;
        port = [newPort copy];
    }
}

- (void)setOptionValue:(NSString *)value forKey:(NSString *)key {
    value = [value copy];
    if (options)
        [options setValue:value forKey:key];
    else if (value)
        options = [[NSMutableDictionary alloc] initWithObjectsAndKeys:value, key, nil];
}

- (NSString *)password;
{
    // do return the value to the UI while editing
    NSString *aPassword = nil;
    [self getUsername:NULL password:&aPassword];
    return aPassword;
}

- (void)setPassword:(NSString *)newPassword;
{
    if (isEqualOrBothNil(password, newPassword) == NO) {
        passwordInKeychain = NO;
        password = [newPassword copy];
    }
}

- (void)setUsername:(NSString *)newUser;
{
    if (isEqualOrBothNil([self username], newUser) == NO) {
        passwordInKeychain = NO;
        BOOL passwordChanges = password == nil;
        if (passwordChanges)
            [self willChangeValueForKey:PASSWORD_KEY];
        [self setOptionValue:newUser forKey:USERNAME_KEY];
        if (passwordChanges)
            [self didChangeValueForKey:PASSWORD_KEY];
    }
 }

- (void)setRecordSyntax:(NSString *)newSyntax;
{
    [self setOptionValue:newSyntax forKey:RECORDSYNTAX_KEY];
}

- (void)setResultEncoding:(NSString *)newEncoding;
{
    [self setOptionValue:newEncoding forKey:RESULTENCODING_KEY];
}

- (void)setRemoveDiacritics:(BOOL)flag;
{
    [self setOptionValue:(flag ? @"YES" : nil) forKey:REMOVEDIACRITICS_KEY];
}

- (void)setSecure:(BOOL)flag;
{
    [self setOptionValue:(flag ? @"YES" : nil) forKey:SECURE_KEY];
}

- (void)setLite:(BOOL)flag;
{
    [self setOptionValue:(flag ? @"YES" : nil) forKey:LITE_KEY];
}

- (void)setServerType:(BDSKServerType)newServerType
{
    if (newServerType != [self serverType]) {
        switch (newServerType) {
            case BDSKServerTypeEntrez: [self setType:BDSKSearchGroupEntrez]; break;
            case BDSKServerTypeZoom:   [self setType:BDSKSearchGroupZoom];   break;
            case BDSKServerTypeSRU:    [self setType:BDSKSearchGroupSRU];    break;
            case BDSKServerTypeDBLP:   [self setType:BDSKSearchGroupDBLP];   break;
            case BDSKServerTypeISI:    [self setType:BDSKSearchGroupISI];    break;
            default: BDSKASSERT_NOT_REACHED("Unknown search type tag");
        }
    }
}

- (BOOL)validateHost:(id *)value error:(NSError **)error {
    NSString *string = *value;
    if ([self isZoom] || [self isSRU]) {
        NSRange range = [string rangeOfString:@"://"];
        if(range.location != NSNotFound){
            // ZOOM gets confused when the host has a protocol
            if ([self isSRU] && [[string substringToIndex:range.location] isCaseInsensitiveEqual:@"https"])
                [self setSecure:YES];
            string = [string substringFromIndex:NSMaxRange(range)];
        }
        range = [string rangeOfString:@"?"];
        if (range.location != NSNotFound)
            string = [string substringToIndex:range.location];
        // split address:port/dbase in components
        range = [string rangeOfString:@"/"];
        if(range.location != NSNotFound){
            [self setDatabase:[[string substringFromIndex:NSMaxRange(range)] stringByRemovingPercentEncoding]];
            string = [string substringToIndex:range.location];
        }
        range = [string rangeOfString:@":"];
        if(range.location != NSNotFound){
            [self setPort:[string substringFromIndex:NSMaxRange(range)]];
            string = [string substringToIndex:range.location];
        }
    }
    *value = string;
    return YES;
}

- (BOOL)validatePort:(id *)value error:(NSError **)error {
    if (nil != *value)
    *value = [NSString stringWithFormat:@"%ld", (long)[*value integerValue]];
    return YES;
}

- (BOOL)validateResultEncoding:(id *)value error:(NSError **)error {
    BOOL isValid = NO;
    if (*value) {
        CFStringEncoding enc = CFStringConvertIANACharSetNameToEncoding((__bridge CFStringRef)*value);
        isValid = enc != kCFStringEncodingInvalidId;
        
        // ZOOMConnection will consider any unrecognized string to be marc-8, but check here
        if (NO == isValid) {
            if ([[*value stringByRemovingString:@"-"] isCaseInsensitiveEqual:@"marc8"] || 
                [[*value stringByRemovingString:@"-"] isCaseInsensitiveEqual:@"ansel"])
                isValid = YES;
        }
    }
    
    if (NO == isValid && error) {
        *error = [NSError localErrorWithCode:kBDSKUnknownError localizedDescription:NSLocalizedString(@"Not a recognized IANA character set name", @"error title for setting zoom result encoding") localizedRecoverySuggestion:NSLocalizedString(@"See http://www.iana.org/assignments/character-sets for recognized values.", @"error suggestion for setting zoom result encoding")];
    }
    return isValid;
}

@end
