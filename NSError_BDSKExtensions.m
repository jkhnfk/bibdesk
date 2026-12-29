//
//  NSError_BDSKExtensions.m
//  Bibdesk
//
//  Created by Adam Maxwell on 10/15/06.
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

#import "NSError_BDSKExtensions.h"

#define BDSKErrorDomain @"net.sourceforge.bibdesk.errors"

NSString * const BDSKFailedDocumentErrorKey = @"BDSKFailedDocument";

@implementation NSError (BDSKExtensions)

+ (NSString *)localErrorDomain { return BDSKErrorDomain; }

- (BOOL)isLocalError;
{
    return [[self domain] isEqualToString:[NSError localErrorDomain]];
}

- (BOOL)isLocalErrorWithCode:(NSInteger)code;
{
    return [self isLocalError] && [self code] == code;
}

+ (instancetype)localErrorWithCode:(NSInteger)code userInfo:(NSDictionary *)userInfo;
{
    return [[self alloc] initWithDomain:[NSError localErrorDomain] code:code userInfo:userInfo];
}

+ (instancetype)localErrorWithCode:(NSInteger)code localizedDescription:(NSString *)description;
{
    NSDictionary *userInfo = @{NSLocalizedDescriptionKey: description};
    return [[self alloc] initWithDomain:[NSError localErrorDomain] code:code userInfo:userInfo];
}

+ (instancetype)localErrorWithCode:(NSInteger)code localizedDescription:(NSString *)description underlyingError:(NSError *)underlyingError;
{
    NSDictionary *userInfo = @{NSLocalizedDescriptionKey: description, NSUnderlyingErrorKey: underlyingError};
    return [[self alloc] initWithDomain:[NSError localErrorDomain] code:code userInfo:userInfo];
}

+ (instancetype)localErrorWithCode:(NSInteger)code localizedDescription:(NSString *)description localizedRecoverySuggestion:(NSString *)recoverySuggestion;
{
    NSDictionary *userInfo = @{NSLocalizedDescriptionKey: description, NSLocalizedRecoverySuggestionErrorKey: recoverySuggestion};
    return [[self alloc] initWithDomain:[NSError localErrorDomain] code:code userInfo:userInfo];
}

- (NSError *)errorWithLocalizedRecoverySuggestion:(NSString *)localizedRecoverySuggestion;
{
    NSMutableDictionary *userInfo = [NSMutableDictionary dictionaryWithDictionary:[self userInfo]];
    [userInfo setValue:localizedRecoverySuggestion forKey:NSLocalizedRecoverySuggestionErrorKey];
    return [[NSError alloc] initWithDomain:[self domain] code:[self code] userInfo:userInfo];
}

- (id)valueForUndefinedKey:(NSString *)key {
    return [[self userInfo] valueForKey:key];
}

@end
