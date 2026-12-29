//
//  BDSKFilter.m
//  Bibdesk
//
//  Created by Christiaan Hofman on 17/3/05.
/*
 This software is Copyright (c) 2005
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

#import "BDSKFilter.h"
#import "BDSKCondition.h"
#import "BibItem.h"
#import "BDSKSmartGroup.h"
#import "NSArray_BDSKExtensions.h"
#import "BDSKOwnerProtocol.h"
#import "BDSKStringConstants.h"

#define CONJUNCTION_KEY @"conjunction"
#define CONDITIONS_KEY @"conditions"
#define GROUP_KEY @"group"

@implementation BDSKFilter

@synthesize conjunction, conditions, group;
@dynamic dictionaryValue;

- (instancetype)init {
	return [self initWithConditions:@[[[BDSKCondition alloc] init]] conjunction:BDSKConjunctionAnd];
}

- (instancetype)initWithConditions:(NSArray *)aConditions conjunction:(BDSKConjunction)aConjunction {
    self = [super init];
    if (self) {
		conditions = [aConditions copy];
		conjunction = aConjunction;
		group = nil;
	}
	return self;
}

- (instancetype)initWithDictionary:(NSDictionary *)dictionary {
	NSMutableArray *newConditions = [NSMutableArray arrayWithCapacity:1];
	BDSKCondition *condition;
	
	for (NSDictionary *dict in [dictionary objectForKey:CONDITIONS_KEY]) {
		condition = [[BDSKCondition alloc] initWithDictionary:dict];
		[newConditions addObject:condition];
	}
    // we need at least one condition
	if ([newConditions count] == 0) {
        condition = [[BDSKCondition alloc] init];
        [newConditions addObject:condition];
    }
	
    return [self initWithConditions:newConditions conjunction:[[dictionary objectForKey:CONJUNCTION_KEY] integerValue]];
}

- (instancetype)initWithCoder:(NSCoder *)decoder {
    self = [super init];
    if (self) {
        conditions = [[NSArray alloc] initWithArray:[decoder decodeObjectOfClasses:[NSSet setWithObjects:[NSArray class], [BDSKCondition class], nil] forKey:CONDITIONS_KEY]];
		conjunction = [decoder decodeIntegerForKey:CONJUNCTION_KEY];
		group = nil;
	}
	return self;
}

- (void)encodeWithCoder:(NSCoder *)coder {
	[coder encodeObject:conditions forKey:CONDITIONS_KEY];
	[coder encodeInteger:conjunction forKey:CONJUNCTION_KEY];
}

+ (BOOL)supportsSecureCoding { return YES; }

- (void)dealloc {
    if (group)
        BDSKENSURE_MAIN_THREAD(
            [[group undoManager] removeAllActionsWithTarget:self];
            [conditions setValue:nil forKey:GROUP_KEY]; // this stops the date cache timer
        );
}

- (id)copyWithZone:(NSZone *)aZone {
	return [[BDSKFilter alloc] initWithConditions:[[NSArray alloc] initWithArray:[self conditions] copyItems:YES] conjunction:[self conjunction]];
}

- (NSString *)description {
    return [NSString stringWithFormat:@"%@ conditions=\"%@\" conjunction=\"%@\"", [super description], conditions, (conjunction == BDSKConjunctionAnd ? @"AND" : @"OR")];
}

- (NSDictionary *)dictionaryValue {
	NSArray *conditionArray = [conditions valueForKey:@"dictionaryValue"];
	NSNumber *conjunctionNumber = [NSNumber numberWithInteger:conjunction];
    return @{CONJUNCTION_KEY:conjunctionNumber, CONDITIONS_KEY:conditionArray};
}

- (BOOL)isEqual:(id)other {
	if (self == other)
		return YES;
	if (![other isKindOfClass:[BDSKFilter class]]) 
		return NO;
	return [[self conditions] isEqualToArray:[(BDSKFilter *)other conditions]] &&
		   [self conjunction] == [(BDSKFilter *)other conjunction];
}

- (NSUInteger)hash {
    NSUInteger prime = 31;
    NSUInteger hash = [self conjunction] + prime * [[self conditions] hash];
    return hash;
}

- (BOOL)testItem:(BibItem *)item {
	if ([conditions count] == 0)
		return YES;
	
	BOOL isOr = (conjunction == BDSKConjunctionOr);
	
	for (BDSKCondition *condition in conditions) {
		if ([condition isSatisfiedByItem:item] == isOr)
			return isOr;
	}
	return !isOr;
}

- (void)setConditions:(NSArray *)newConditions {
    if (NO == [conditions isEqualToArray:newConditions]) {
		[[[group undoManager] prepareWithInvocationTarget:self] setConditions:conditions];
        
        [conditions setValue:nil forKey:GROUP_KEY];
        conditions = [newConditions copy];
        [conditions setValue:group forKey:GROUP_KEY];
		
		[group filterDidChange];
	}
}

- (void)setConjunction:(BDSKConjunction)newConjunction {
	if (conjunction != newConjunction) {
        [[[group undoManager] prepareWithInvocationTarget:self] setConjunction:conjunction];
        
        conjunction = newConjunction;
        
        [group filterDidChange];
    }
}

- (void)setGroup:(id<BDSKSmartGroup>)newGroup {
    group = newGroup;
    [conditions setValue:group forKey:GROUP_KEY];
}

@end
