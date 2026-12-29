//
//  BDSKStringNode.m
//  Bibdesk
//
// Created by Michael McCracken, 2004
/*
 This software is Copyright (c) 2004
 Michael O. McCracken. All rights reserved.
 
 Redistribution and use in source and binary forms, with or without
 modification, are permitted provided that the following conditions
 are met:
 
 - Redistributions of source code must retain the above copyright
 notice, this list of conditions and the following disclaimer.
 
 - Redistributions in binary form must reproduce the above copyright
 notice, this list of conditions and the following disclaimer in
 the documentation and/or other materials provided with the
 distribution.
 
 - Neither the name of Michael O. McCracken nor the names of any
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

#import "BDSKStringNode.h"
#import "BDSKComplexString.h"


@implementation BDSKStringNode

@synthesize type, value;

- (instancetype)initWithString:(NSString *)s{
    return [self initWithType:BDSKStringNodeString value:s];
}

- (instancetype)init{
	return [self initWithType:BDSKStringNodeString value:@""];
}

- (instancetype)initWithType:(BDSKStringNodeType)aType value:(NSString *)s{
    self = [super init];
    if (self) {
		type = aType;
		value = [[s expandedString] copy];
	}
	return self;
}

- (id)copyWithZone:(NSZone *)zone{
    return self;
}

- (instancetype)initWithCoder:(NSCoder *)coder{
    if([coder allowsKeyedCoding]){
        self = [super init];
        if (self) {
            type = [coder decodeIntegerForKey:@"type"];
            value = [coder decodeObjectOfClass:[NSString class] forKey:@"value"];
        }
    } else {       
        self = [NSKeyedUnarchiver unarchivedObjectOfClass:[NSString class] fromData:[coder decodeDataObject] error:NULL];
    }
	return self;
}

- (void)encodeWithCoder:(NSCoder *)encoder{
    if([encoder allowsKeyedCoding]){
        [encoder encodeInteger:type forKey:@"type"];
        [encoder encodeObject:value forKey:@"value"];
    } else {
        [encoder encodeDataObject:[NSKeyedArchiver archivedDataWithRootObject:self requiringSecureCoding:YES error:NULL]];
    }
}

+ (BOOL)supportsSecureCoding { return YES; }

- (id)replacementObjectForPortCoder:(NSPortCoder *)encoder
{
    return [encoder isByref] ? [super replacementObjectForPortCoder:encoder] : self;
}

- (BOOL)isEqual:(BDSKStringNode *)other{
    return (type == [other type] && [value isEqualToString:[other value]]);
}

- (NSUInteger)hash {
    return [self type] + 31 * [[self value] hash];
}

- (NSComparisonResult)compareNode:(BDSKStringNode *)aNode{
	return [self compareNode:aNode options:0];
}

- (NSComparisonResult)compareNode:(BDSKStringNode *)aNode options:(NSStringCompareOptions)mask{
	if (type < [aNode type])
		return NSOrderedAscending;
	if (type > [aNode type])
		return NSOrderedDescending;
	return [value compare:[aNode value] options:mask];
}

- (NSString *)description{
    return [NSString stringWithFormat:@"<%@: %ld, %@>", [self class], (long)type, value];
}

@end
