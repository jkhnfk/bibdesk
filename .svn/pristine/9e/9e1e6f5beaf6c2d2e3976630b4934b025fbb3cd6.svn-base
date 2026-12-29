//
//  BDSKTreeNode.m
//  Bibdesk
//
//  Created by Adam Maxwell on 05/18/06.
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

#import "BDSKTreeNode.h"


@implementation BDSKTreeNode

@synthesize parent;
@dynamic leaf;

- (instancetype)initWithColumnValues:(NSDictionary *)newColumnValues children:(NSArray *)newChildren;
{
    if(self = [super init]){
        parent = nil;
        children = [[NSMutableArray alloc] initWithArray:newChildren];
        columnValues = [[NSMutableDictionary alloc] initWithDictionary:newColumnValues];
    }
    return self;
}

- (instancetype)init;
{
    self = [self initWithColumnValues:nil children:nil];
    return self;
}

- (NSString *)description
{
    return [NSString stringWithFormat:@"%@: %@ parent object;\n\tvalues: \"%@\"\n\tchildren: \"%@\"", [super description], parent?@"Has":@"No", columnValues, children];
}

- (instancetype)initWithCoder:(NSCoder *)coder;
{
    if(self = [super init]){
        children = [[NSMutableArray alloc] initWithArray:[coder decodeObjectOfClasses:[NSSet setWithObjects:[NSArray class], [BDSKTreeNode class], nil] forKey:@"children"]];
        columnValues = [[NSMutableDictionary alloc] initWithDictionary:[coder decodeObjectOfClasses:[NSSet setWithObjects:[NSDictionary class], [NSString class], [NSData class], nil] forKey:@"columnValues"]];
        parent = [coder decodeObjectOfClass:[BDSKTreeNode class] forKey:@"parent"];
    }
    return self;
}

- (void)encodeWithCoder:(NSCoder *)coder;
{
    [coder encodeObject:children forKey:@"children"];
    [coder encodeObject:columnValues forKey:@"columnValues"];
    [coder encodeConditionalObject:parent forKey:@"parent"];
}

+ (BOOL)supportsSecureCoding { return YES; }

- (id)copyWithZone:(NSZone *)aZone;
{
    // deep copy the array of children, since the copy could modify the original
    NSArray *newChildren = [[NSArray alloc] initWithArray:[self children] copyItems:YES];
    BDSKTreeNode *node = [[[self class] alloc] initWithColumnValues:columnValues children:newChildren];
    return node;
}

- (NSDictionary *)columnValues { return columnValues; }

- (BOOL)isEqual:(id)other {
    if (self == other)
        return YES;
    if ([other isMemberOfClass:[self class]] == NO)
        return NO;
    return [columnValues isEqualToDictionary:[other columnValues]] && [children isEqualToArray:[(BDSKTreeNode *)other children]];
}

- (NSUInteger)hash {
    return [columnValues hash] + 31 * [children hash];
}

- (id)valueForUndefinedKey:(NSString *)key { 
    return [columnValues valueForKey:key]; 
}

- (void)setValue:(id)value forUndefinedKey:(NSString *)key;
{
    NSParameterAssert(nil != key);
    [columnValues setValue:value forKey:key];
}

- (NSArray *)children {
    return [children copy];
}

- (void)setChildren:(NSArray *)newChildren {
    if (children != newChildren) {
        // make sure to orphan these children
        [children setValue:nil forKey:@"parent"];
        
        children = [newChildren mutableCopy];
        
        // make sure these children know their parent
        [children setValue:self forKey:@"parent"];
    }
}

- (NSUInteger)countOfChildren {
    return [children count];
}

- (__kindof BDSKTreeNode *)objectInChildrenAtIndex:(NSUInteger)anIndex {
    return [children objectAtIndex:anIndex];
}

- (void)insertObject:(__kindof BDSKTreeNode *)obj inChildrenAtIndex:(NSUInteger)anIndex {
    [children insertObject:obj atIndex:anIndex];
    
    // make sure this child knows its parent
    [obj setParent:self];
}

- (void)removeObjectFromChildrenAtIndex:(NSUInteger)anIndex {
    // make sure to orphan this child
    [[children objectAtIndex:anIndex] setParent:nil];
    
    [children removeObjectAtIndex:anIndex];
}

- (BOOL)isLeaf { return [self countOfChildren] == 0; }

@end
