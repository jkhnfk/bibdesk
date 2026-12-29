//
//  BDSKCategoryFormatter.m
//  BibDesk
//
//  Created by Christiaan Hofman on 22/07/2021.
/*
 This software is Copyright (c) 2021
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

#import "BDSKCategoryFormatter.h"
#import "BibAuthor.h"
#import "BDSKTypeManager.h"
#import "NSString_BDSKExtensions.h"


@implementation BDSKCategoryFormatter

- (instancetype)initWithKey:(NSString *)aKey {
    self = [super init];
    if (self) {
        key = aKey;
    }
    return self;
}

- (instancetype)init {
    return [self initWithKey:@""];
}

- (NSString *)stringForObjectValue:(id)obj {
    NSString *string = nil;
    if ([obj isKindOfClass:[NSAttributedString class]])
        // on some older systems the outlineView can pass NSAttributedString
        string = [obj string];
    else
        // for BibAuthor, this returns displayName, for NSString self
        string = [obj description];
    return [NSString isEmptyString:string] ? [NSString stringWithFormat:NSLocalizedString(@"Empty %@", @""), key] : string;
}

- (NSString *)editingStringForObjectValue:(id)obj {
    return [obj isKindOfClass:[BibAuthor class]] ? [obj originalName] : [self stringForObjectValue:obj];
}

- (BOOL)getObjectValue:(id *)obj forString:(NSString *)string errorDescription:(NSString **)error {
    if ([key isPersonField])
        *obj = [[BibAuthor alloc] initWithName:string publication:nil forField:key];
    else
        *obj = string;
    return YES;
}

@end
