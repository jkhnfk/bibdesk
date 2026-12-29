//
//  BDSKGroup.m
//  Bibdesk
//
//  Created by Christiaan Hofman on 8/11/05.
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

#import "BDSKGroup.h"
#import "BDSKParentGroup.h"
#import "BibItem.h"
#import "BDSKStringConstants.h"
#import "NSString_BDSKExtensions.h"
#import "BDSKOwnerProtocol.h"
#import "BibDocument.h"
#import "BibDocument_Groups.h"
#import "BDSKMacroResolver.h"
#import "BDSKRuntime.h"
#import "BDSKPublicationsArray.h"
#import "BibAuthor.h"


@implementation BDSKGroup

@synthesize uniqueID, name, count, parent, document;
@dynamic equivalenceHash, dictionaryValue, label, icon, groupType, nameEditable, editable, allowsRemoval, failedDownload, retrieving, displayAsColor, displayName, errorMessage, macroResolver, publications;

// super's designated initializer
- (instancetype)init {
    return [self initWithName:NSLocalizedString(@"Group", @"Default group name")];
}

// designated initializer
- (instancetype)initWithName:(NSString *)aName {
    self = [super init];
    if (self) {
        name = [aName copy];
        count = 0;
        document = nil;
        uniqueID = [NSString uniqueString];
    }
    return self;
}

- (instancetype)initWithDictionary:(NSDictionary *)groupDict {
    NSString *aName = [[groupDict objectForKey:@"group name"] stringByUnescapingGroupPlistEntities];
    self = [self initWithName:aName];
    return self;
}

- (NSDictionary *)dictionaryValue {
    NSString *aName = [[[self name] description] stringByEscapingGroupPlistEntities];
    return [NSDictionary dictionaryWithObjectsAndKeys:aName, @"group name", nil];
}

// NSSecureCoding protocol, used to remember group selection, but only for non-external groups

- (instancetype)initWithCoder:(NSCoder *)decoder {
    self = [super init];
    if (self) {
        name = [decoder decodeObjectOfClasses:[NSSet setWithObjects:[NSString class], [BibAuthor class], nil] forKey:@"name"];
        count = [decoder decodeIntegerForKey:@"count"];
        uniqueID = [NSString uniqueString];
    }
    return self;
}

- (void)encodeWithCoder:(NSCoder *)coder {
    [coder encodeObject:name forKey:@"name"];
    [coder encodeInteger:count forKey:@"count"];
}

+ (BOOL)supportsSecureCoding { return YES; }

// NSCopying protocol, used by the duplicate action

- (id)copyWithZone:(NSZone *)aZone {
	return [[[self class] alloc] initWithName:name];
}

- (NSString *)description {
    return [NSString stringWithFormat:@"%@<%p>: name=\"%@\",count=%ld", [self class], self, name, (long)count];
}

- (BOOL)isEquivalent:(id)other {
    return [self isEqual:other];
}

- (NSUInteger)equivalenceHash {
    return [self hash];
}

// accessors

- (NSString *)label {
    return nil;
}

// "static" accessors

- (NSImage *)icon {
    BDSKRequestConcreteImplementation(self, _cmd);
	return nil;
}

- (BDSKGroupType)groupType { return 0; }

- (BOOL)isNameEditable { return NO; }

- (BOOL)isEditable { return NO; }

- (BOOL)allowsRemoval { return NO; }

- (BOOL)failedDownload { return NO; }

- (BOOL)isRetrieving { return NO; }

- (BOOL)displayAsColor { return NO; }

// custom accessors

- (NSString *)displayName {
    return [self name];
}

- (NSString *)errorMessage {
    return nil;
}

- (BDSKMacroResolver *)macroResolver{
    return [[self document] macroResolver];
}

- (NSArray *)publications {
    NSMutableArray *publications = [NSMutableArray array];
    for (BibItem *pub in [[self document] publications]) {
        if ([self containsItem:pub])
            [publications addObject:pub];
    }
    return publications;
}

- (BOOL)containsItem:(BibItem *)item { return NO; }

@end

#pragma mark -

@implementation BDSKMutableGroup

- (void)setName:(NSString *)newName {
    if (name != newName) {
		[(BDSKMutableGroup *)[[self undoManager] prepareWithInvocationTarget:self] setName:name];
        name = newName;
        [[self document] groupNameDidChange:self];
    }
}

- (NSUndoManager *)undoManager {
    return [document undoManager];
}

- (BOOL)isNameEditable { return YES; }

@end
