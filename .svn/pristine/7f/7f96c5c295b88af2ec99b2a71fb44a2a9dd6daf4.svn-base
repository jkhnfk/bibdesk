//
//  BDSKServerInfo+Scripting.m
//  BibDesk
//
//  Created by Christiaan on 13/10/2018.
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

#import "BDSKServerInfo+Scripting.h"
#import "BDSKSearchGroup.h"
#import "NSString_BDSKExtensions.h"
#import "NSObject_BDSKExtensions.h"

@implementation BDSKServerInfo (Scripting)

- (NSScriptObjectSpecifier *)objectSpecifier {
    if (name) {
        return [[NSNameSpecifier alloc]
                 initWithContainerClassDescription:[NSApp scriptClassDescription]
                 containerSpecifier:nil
                 key:@"serverInfos"
                 name:name];
    } else {
        return nil;
    }
}
    
- (NSDictionary *)scriptingServerInfo {
    NSMutableDictionary *info = [NSMutableDictionary dictionary];
    
    [info setValue:[self type] forKey:@"type"];
    [info setValue:[self name] forKey:@"name"];
    [info setValue:[self database] forKey:@"database"];
    if ([self isZoom]) {
        [info setValue:[self host] forKey:@"host"];
        [info setValue:[self port] forKey:@"port"];
        [info setValue:[self username] forKey:@"username"];
        [info setValue:[self recordSyntax] forKey:@"recordSyntax"];
        [info setValue:[self resultEncoding] forKey:@"resultEncoding"];
        [info setValue:[NSNumber numberWithBool:[self removeDiacritics]] forKey:@"removeDiacritics"];
    } else if ([self isSRU]) {
        [info setValue:[self host] forKey:@"host"];
        [info setValue:[self port] forKey:@"port"];
        [info setValue:[self recordSyntax] forKey:@"recordSyntax"];
    } else if ([self isISI]) {
        [info setValue:[self username] forKey:@"username"];
        [info setValue:[NSNumber numberWithBool:[self isLite]] forKey:@"lite"];
    }
    
    return info;
}
    
- (NSString *)scriptingName {
    return [self name];
}

+ (BDSKServerInfo *)newServerInfo:(BDSKServerInfo *)oldInfo withScriptingServerInfo:(NSDictionary *)info {
    NSString *serverType = [info objectForKey:@"type"] ?: [oldInfo type];
    BDSKMutableServerInfo *serverInfo = nil;
    NSString *serverName = [info valueForKey:@"name"];
    NSString *database = [info valueForKey:@"database"];
    NSString *host = [info valueForKey:@"host"];
    NSString *port = [info valueForKey:@"port"];
    
    if ([serverType isEqualToString:[oldInfo type]]) {
        serverInfo = [oldInfo mutableCopy];
        
        NSString *value;
        NSNumber *number;
        
        if (serverName)
            [serverInfo setName:serverName];
        if (database)
            [serverInfo setDatabase:database];
        if ([serverType isEqualToString:BDSKSearchGroupZoom]) {
            if (host)
                [serverInfo setHost:host];
            if (port)
                [serverInfo setPort:port];
            if ((value = [info valueForKey:@"username"]))
                [serverInfo setUsername:value];
            if ((value = [info valueForKey:@"password"]))
                [serverInfo setPassword:value];
            if ((value = [info valueForKey:@"recordSyntax"]))
                [serverInfo setRecordSyntax:value];
            if ((value = [info valueForKey:@"resultEncoding"]))
                [serverInfo setResultEncoding:value];
            if ((number = [info valueForKey:@"removeDiacritics"]))
                [serverInfo setRemoveDiacritics:[number boolValue]];
        } else if ([serverType isEqualToString:BDSKSearchGroupSRU]) {
            if (host)
                [serverInfo setHost:host];
            if (port)
                [serverInfo setPort:port];
            if ((value = [info valueForKey:@"recordSyntax"]))
                [serverInfo setRecordSyntax:value];
        } else if ([serverType isEqualToString:BDSKSearchGroupISI]) {
            if ((value = [info valueForKey:@"username"]))
                [serverInfo setUsername:value];
            if ((value = [info valueForKey:@"password"]))
                [serverInfo setPassword:value];
            if ((number = [info valueForKey:@"lite"]))
                [serverInfo setLite:[number boolValue]];
        }
    } else if (serverType) {
        NSMutableDictionary *options = nil;
        
        if ([serverType isEqualToString:BDSKSearchGroupZoom]) {
            options = [NSMutableDictionary dictionary];
            [options setValue:[info valueForKey:@"username"] forKey:@"username"];
            [options setValue:[info valueForKey:@"password"] forKey:@"password"];
            [options setValue:[info valueForKey:@"resultEncoding"] forKey:@"resultEncoding"];
            [options setValue:[info valueForKey:@"removeDiacritics"] forKey:@"removeDiacritics"];
        } else if ([serverType isEqualToString:BDSKSearchGroupISI]) {
            options = [NSMutableDictionary dictionary];
            [options setValue:[info valueForKey:@"username"] forKey:@"username"];
            [options setValue:[info valueForKey:@"password"] forKey:@"password"];
            [options setValue:[info valueForKey:@"lite"] forKey:@"lite"];
        }
        
        serverInfo = [[BDSKMutableServerInfo alloc] initWithType:serverType name:serverName database:database host:host port:port options:options];
    }
    
    BOOL isValid = YES;
    id value, validatedValue;
    
    if ([NSString isEmptyString:[serverInfo database]])
        isValid = NO;
    else if ([serverInfo isZoom] && ([NSString isEmptyString:[serverInfo host]] || [[serverInfo port] integerValue] == 0))
        isValid = NO;
    else if ([serverInfo isSRU] && [NSString isEmptyString:[serverInfo host]])
        isValid = NO;
    for (NSString *key in info) {
        if (isValid == NO) break;
        value = validatedValue = [info valueForKey:key];
        if ((isValid = [serverInfo validateValue:&validatedValue forKey:key error:NULL]) &&
            [validatedValue isEqual:value] == NO)
            [serverInfo setValue:validatedValue forKey:key];
    }
    
    if (isValid == NO) {
        serverInfo = nil;
    }
    
    return serverInfo;
}

@end
