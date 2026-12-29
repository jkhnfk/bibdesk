//
//  BDSKFieldInfo.m
//  BibDesk
//
//  Created by Christiaan on 30/09/2018.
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

#import "BDSKFieldInfo.h"
#import "BDSKTypeManager.h"
#import "NSString_BDSKExtensions.h"
#import "NSObject_BDSKExtensions.h"


@implementation BDSKFieldInfo

@synthesize name;
@dynamic defaultField, kind;

- (instancetype)initWithName:(NSString *)newName {
    self = [super init];
    if (self) {
        name = [newName fieldName];
    }
    return self;
}

- (NSScriptObjectSpecifier *) objectSpecifier {
    if ([self name]) {
        NSScriptClassDescription *containerClassDescription = [NSApp scriptClassDescription];
        return [[NSNameSpecifier alloc]
                 initWithContainerClassDescription: containerClassDescription
                 containerSpecifier: nil
                 key: @"fieldInfos"
                 name: [self name]];
    } else {
        return nil;
    }
}

- (NSString *)description {
    return [NSString stringWithFormat:@"%@: %@",[self class], [self name]];
}

- (BOOL)isDefaultField {
    return [[[BDSKTypeManager sharedManager] userDefaultFields] containsObject:[self name]];
}

- (NSInteger)kind {
    if ([name isLocalFileField])
        return 1;
    else if ([name isRemoteURLField])
        return 2;
    else if ([name isBooleanField])
        return 3;
    else if ([name isTriStateField])
        return 4;
    else if ([name isRatingField])
        return 5;
    else if ([name isPersonField])
        return 6;
    else
        return 0;
}

@end
