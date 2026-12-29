//
//  BDSKServerInfo.h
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

#import <Cocoa/Cocoa.h>

NS_ASSUME_NONNULL_BEGIN

typedef NS_ENUM(NSInteger, BDSKServerType) {
    BDSKServerTypeEntrez,
    BDSKServerTypeZoom,
    BDSKServerTypeSRU,
    BDSKServerTypeDBLP,
    BDSKServerTypeISI
};

@class BDSKReadWriteLock;

@interface BDSKServerInfo : NSObject <NSCopying, NSMutableCopying> {
    NSString *type;
    NSString *name;
    NSString *database;
    NSString *host;
    NSString *port;
    NSString *password;
    NSMutableDictionary<NSString *, NSString *> *options;
    BOOL passwordInKeychain;
    BDSKReadWriteLock *passwordLock;
}

+ (nullable instancetype)defaultServerInfoWithType:(NSString *)aType;

- (nullable instancetype)initWithType:(NSString *)aType name:(NSString *)aName database:(NSString *)aDbase host:(nullable NSString *)aHost port:(nullable NSString *)aPort options:(nullable NSDictionary<NSString *, NSString *> *)options NS_DESIGNATED_INITIALIZER;
- (instancetype)init NS_UNAVAILABLE;

- (nullable instancetype)initWithDictionary:(NSDictionary<NSString *, id> *)info;

@property (nonatomic, readonly) NSDictionary<NSString *, id> *dictionaryValue;

@property (nonatomic, readonly) NSString *type;
@property (nonatomic, readonly) NSString *name;
@property (nonatomic, readonly) NSString *database;
@property (nonatomic, nullable, readonly) NSString *host;
@property (nonatomic, nullable, readonly) NSString *port;
@property (nonatomic, nullable, readonly) NSString *username;
@property (nonatomic, nullable, readonly) NSString *recordSyntax;
@property (nonatomic, nullable, readonly) NSString *resultEncoding;
@property (nonatomic, nullable, readonly) NSString *queryConfig;
@property (nonatomic, readonly) BOOL removeDiacritics;
@property (nonatomic, readonly, getter=isSecure) BOOL secure;
@property (nonatomic, readonly, getter=isLite) BOOL lite;
@property (nonatomic, nullable, readonly) NSDictionary<NSString *, NSString *> *options;

@property (nonatomic, readonly, getter=isEntrez) BOOL entrez;
@property (nonatomic, readonly, getter=isZoom) BOOL zoom;
@property (nonatomic, readonly, getter=isISI) BOOL ISI;
@property (nonatomic, readonly, getter=isDBLP) BOOL DBLP;
@property (nonatomic, readonly, getter=isSRU) BOOL SRU;

@property (nonatomic, readonly) BDSKServerType serverType;

@property (nonatomic, readonly) NSURL *URLValue;

// use this to get the password, as the accessor returns nil to deny access to templating
- (BOOL)getUsername:(NSString * _Nullable * _Nullable)username password:(NSString * _Nullable * _Nullable)password;

- (void)savePasswordInKeychain;

@end

@interface BDSKMutableServerInfo : BDSKServerInfo

@property (nonatomic, copy) NSString *type;
@property (nonatomic, copy) NSString *name;
@property (nonatomic, copy) NSString *database;
@property (nonatomic, nullable, copy) NSString *host;
@property (nonatomic, nullable, copy) NSString *port;
@property (nonatomic, nullable, copy) NSString *password;
@property (nonatomic, nullable, copy) NSString *username;
@property (nonatomic, nullable, copy) NSString *recordSyntax;
@property (nonatomic, nullable, copy) NSString *resultEncoding;
@property (nonatomic) BOOL removeDiacritics;
@property (nonatomic, getter=isSecure) BOOL secure;
@property (nonatomic, getter=isLite) BOOL lite;
@property (nonatomic) BDSKServerType serverType;


@end

NS_ASSUME_NONNULL_END
