//
//  BDSKSmartGroup.m
//  Bibdesk
//
//  Created by Christiaan Hofman on 10/21/06.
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

#import "BDSKSmartGroup.h"
#import "BDSKFilter.h"
#import "NSString_BDSKExtensions.h"
#import "NSImage_BDSKExtensions.h"
#import "BibItem.h"
#import "BDSKCondition.h"
#import "BibDocument.h"
#import "BibDocument_Groups.h"
#import "BDSKPublicationsArray.h"


@implementation BDSKSmartGroup

@synthesize filter;

// super's designated initializer
- (instancetype)initWithName:(NSString *)aName {
    BDSKFilter *aFilter = [[BDSKFilter alloc] init];
	self = [self initWithName:aName filter:aFilter];
    return self;
}

// designated initializer
- (instancetype)initWithName:(NSString *)aName filter:(BDSKFilter *)aFilter {
    self = [super initWithName:aName];
    if (self) {
        filter = [aFilter copy];
        [filter setGroup:self];
    }
    return self;
}

- (instancetype)initWithFilter:(BDSKFilter *)aFilter {
	NSString *aName = nil;
	if ([[aFilter conditions] count] > 0)
		aName = [[[aFilter conditions] firstObject] defaultName];
	if ([NSString isEmptyString:aName])
		aName = NSLocalizedString(@"Smart Group", @"Default name for smart group");
	self = [self initWithName:aName filter:aFilter];
	return self;
}

- (instancetype)initWithDictionary:(NSDictionary *)groupDict {
    NSString *aName = [[groupDict objectForKey:@"group name"] stringByUnescapingGroupPlistEntities];
    BDSKFilter *aFilter = [[BDSKFilter alloc] initWithDictionary:groupDict];
    self = [self initWithName:aName filter:aFilter];
    return self;
}

- (NSDictionary *)dictionaryValue {
    NSMutableDictionary *groupDict = [[filter dictionaryValue] mutableCopy];
    NSString *aName = [[[self name] description] stringByEscapingGroupPlistEntities];
    [groupDict setObject:aName forKey:@"group name"];
    return groupDict;
}

- (instancetype)initWithCoder:(NSCoder *)decoder {
    self = [super initWithCoder:decoder];
    if (self) {
        filter = [decoder decodeObjectOfClass:[BDSKFilter class] forKey:@"filter"];
        [filter setGroup:self];
    }
    return self;
}

- (void)encodeWithCoder:(NSCoder *)coder {
    [super encodeWithCoder:coder];
    [coder encodeObject:filter forKey:@"filter"];
}

+ (BOOL)supportsSecureCoding { return YES; }

- (id)copyWithZone:(NSZone *)aZone {
	return [[[self class] alloc] initWithName:name filter:filter];
}

- (void)dealloc {
    // should always be on the main thread, see BibDocument, but be sure
    BDSKENSURE_MAIN_THREAD( [filter setGroup:nil]; );
}

- (NSUInteger)equivalenceHash {
    return [[self name] hash];
}

- (BOOL)isEquivalent:(id)other {
	if (self == other)
		return YES;
	if (NO == [other isMemberOfClass:[self class]]) 
		return NO;
	return [[self name] isEqual:[other name]] && [[self filter] isEqual:[other filter]];
}

- (NSString *)description {
    return [NSString stringWithFormat:@"%@, filter={ %@ }", [super description], filter];
}

// "static" properties

- (BDSKGroupType)groupType { return BDSKSmartGroupType; }

- (BOOL)isEditable { return YES; }

- (NSImage *)icon {
    static NSImage *icon = nil;
    if (icon == nil) {
        NSImage *image = [NSImage imageNamed:NSImageNameFolderSmart];
        icon = [[NSImage alloc] initSmallBitmapWithDrawingHandler:^(NSRect rect){
            [image drawInRect:rect fromRect:NSZeroRect operation:NSCompositingOperationCopy fraction:1.0];
        }];
        [icon setAccessibilityDescription:NSLocalizedString(@"smart group", @"Accessibility description")];
    }
    return icon;
}

// accessors

- (void)setDocument:(BibDocument *)newDocument {
    [super setDocument:newDocument];
    [self setCount:-1];
}

- (NSInteger)count {
    if ([super count] == -1 && [self document]) {
        NSInteger itemCount = 0;
        for (BibItem *item in [[self document] publications]) {
            if ([filter testItem:item])
                ++itemCount;
        }
        [self setCount:itemCount];
    }
    return [super count];
}

- (void)setFilter:(BDSKFilter *)newFilter {
    if (filter != newFilter) {
		[[[self undoManager] prepareWithInvocationTarget:self] setFilter:filter];
        [filter setGroup:nil];
        filter = [newFilter copy];
        [filter setGroup:self];
    }
}

- (BOOL)containsItem:(BibItem *)item {
	return [[item owner] isEqual:[self document]] && [filter testItem:item];
}

- (void)filterDidChange {
    [self setCount:-1];
    [[self document] groupDidUpdate:self updatedPublications:YES];
}

@end
