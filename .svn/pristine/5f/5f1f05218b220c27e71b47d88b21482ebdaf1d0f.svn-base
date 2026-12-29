//
//  BDSKGroupsArray.m
//  Bibdesk
//
//  Created by Christiaan Hofman on 11/10/06.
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

#import "BDSKGroupsArray.h"
#import "BDSKParentGroup.h"
#import "BDSKSharedGroup.h"
#import "BDSKURLGroup.h"
#import "BDSKScriptGroup.h"
#import "BDSKSearchGroup.h"
#import "BDSKSmartGroup.h"
#import "BDSKStaticGroup.h"
#import "BDSKCategoryGroup.h"
#import "BDSKLibraryGroup.h"
#import "BDSKLastImportGroup.h"
#import "BDSKWebGroup.h"
#import "BDSKPublicationsArray.h"
#import "BibAuthor.h"
#import "BDSKFilter.h"
#import "BDSKStringConstants.h"
#import "NSArray_BDSKExtensions.h"
#import "BibDocument_Groups.h"

NSString * const BDSKDocumentGroupsKey = @"groups";
NSString * const BDSKDocumentParentGroupKey = @"parentGroup";

#define LIBRARY_PARENT_INDEX  0
#define EXTERNAL_PARENT_INDEX 1 /* webGroup, searchGroups, sharedGroups, URLGroups, scriptGroups */
#define SMART_PARENT_INDEX    2 /* lastImportGroup, smartGroups */
#define STATIC_PARENT_INDEX   3 /* staticGroups */
#define CATEGORY_PARENT_INDEX 4 /* categoryGroups */


@implementation BDSKGroupsArray 

@synthesize document;
@dynamic libraryParent, externalParent, smartParent, staticParent, categoryParents, libraryGroup, lastImportGroup, sharedGroups, URLGroups, scriptGroups, searchGroups, webGroups, smartGroups, staticGroups, categoryGroups, allChildren;

- (instancetype)initWithDocument:(BibDocument *)aDocument {
    if(self = [super init]) {
        groups = [[NSMutableArray alloc] init];
        
        BDSKParentGroup *parent;
        
        parent = [[BDSKLibraryParentGroup alloc] init];
        [parent setDocument:aDocument];
        [groups addObject:parent];
        
        parent = [[BDSKExternalParentGroup alloc] init];
        [parent setDocument:aDocument];
        [groups addObject:parent];
        
        parent = [[BDSKSmartParentGroup alloc] init];
        [parent setDocument:aDocument];
        [groups addObject:parent];
        
        parent = [[BDSKStaticParentGroup alloc] init];
        [parent setDocument:aDocument];
        [groups addObject:parent];
        
        document = aDocument;
    }
    return self;
}

- (NSUndoManager *)undoManager {
    return [[self document] undoManager];
}

#pragma mark NSArray primitive methods

- (NSUInteger)count {
    return [groups count];
}

- (id)objectAtIndex:(NSUInteger)idx {
    return [groups objectAtIndex:idx];
}

- (NSUInteger)countByEnumeratingWithState:(NSFastEnumerationState *)state objects:(id __unsafe_unretained *)stackbuf count:(NSUInteger)len {
    return [groups countByEnumeratingWithState:state objects:stackbuf count:len];
}

#pragma mark Subarray Accessors

- (BDSKLibraryParentGroup *)libraryParent { return [groups objectAtIndex:LIBRARY_PARENT_INDEX]; }

- (BDSKExternalParentGroup *)externalParent { return [groups objectAtIndex:EXTERNAL_PARENT_INDEX]; }

- (BDSKSmartParentGroup *)smartParent { return [groups objectAtIndex:SMART_PARENT_INDEX]; }

- (BDSKStaticParentGroup *)staticParent { return [groups objectAtIndex:STATIC_PARENT_INDEX]; }

- (NSArray *)categoryParents {
    return [groups subarrayWithRange:NSMakeRange(CATEGORY_PARENT_INDEX, [groups count] - CATEGORY_PARENT_INDEX)];
}

- (BDSKLibraryGroup *)libraryGroup{
    return [[self libraryParent] childAtIndex:0];
}

- (NSArray *)webGroups{
    return [[self externalParent] webGroups];
}

- (NSArray *)searchGroups{
    return [[self externalParent] searchGroups];
}

- (NSArray *)sharedGroups{
    return [[self externalParent] sharedGroups];
}

- (NSArray *)URLGroups{
    return [[self externalParent] URLGroups];
}

- (NSArray *)scriptGroups{
    return [[self externalParent] scriptGroups];
}

- (BDSKLastImportGroup *)lastImportGroup{
    return [[self smartParent] lastImportGroup];
}

- (NSArray *)smartGroups{
    return [[self smartParent] smartGroups];
}

- (NSArray *)staticGroups{
    return [[self staticParent] staticGroups];
}

- (NSArray *)categoryGroups{
    NSMutableArray *categoryGroups = [NSMutableArray array];
    for (BDSKCategoryParentGroup *group in [self categoryParents])
        [categoryGroups addObjectsFromArray:[group categoryGroups]];
    return categoryGroups;
}

- (NSArray *)allChildren{
    NSMutableArray *children = [NSMutableArray array];
    for (BDSKParentGroup *group in groups)
        [children addObjectsFromArray:[group children]];
    return children;
}

#pragma mark Mutable accessors

- (void)addChildGroup:(__kindof BDSKGroup *)group {
    BDSKGroupType groupType = [group groupType];
    BDSKParentGroup *parent = nil;
    if (groupType == BDSKStaticGroupType)
        parent = [self staticParent];
    else if ((groupType & (BDSKSmartGroupType | BDSKLastImportGroupType)) != 0)
        parent = [self smartParent];
    else if ((groupType & BDSKExternalGroupType) != 0)
        parent = [self externalParent];
    else
        return;
    if ((groupType & BDSKTempRemovableGroupType) == 0)
        [[[self undoManager] prepareWithInvocationTarget:self] removeChildGroup:group];
    NSArray *selectedGroups = [[self document] selectedGroups];
    [parent addChildGroup:group];
    [[self document] reloadParentGroups:@[parent] withSelection:selectedGroups];
}

- (void)removeChildGroup:(__kindof BDSKGroup *)group {
    BDSKParentGroup *parent = [group parent];
    NSArray *groupsToRemove = @[group];
    if (([group groupType] & BDSKExternalGroupType) != 0)
        [[NSNotificationCenter defaultCenter] postNotificationName:BDSKWillRemoveExternalGroupsNotification
                                                            object:[self document] userInfo:@{BDSKDocumentGroupsKey:groupsToRemove}];
    if (([group groupType] & BDSKTempRemovableGroupType) == 0)
        [[[self undoManager] prepareWithInvocationTarget:self] addChildGroup:group];
    [[self document] willRemoveGroups:groupsToRemove];
    NSArray *selectedGroups = [[self document] selectedGroups];
    [parent removeChildGroup:group];
    [[self document] reloadParentGroups:@[parent] withSelection:selectedGroups];
    groupsToRemove = nil;
}

- (void)addCategoryParent:(BDSKCategoryParentGroup *)group {
    [group setDocument:document];
    [groups addObject:group];
}

- (void)removeCategoryParent:(BDSKCategoryParentGroup *)group {
    [group setDocument:nil];
    [groups removeObject:group];
}

// this should only be used just before reading from file, in particular revert, so we shouldn't make this undoable
- (void)removeAllUndoableGroups {
    [groups makeObjectsPerformSelector:@selector(removeAllUndoableChildren)];
}

#pragma mark Sorting

- (void)sortUsingDescriptors:(NSArray *)sortDescriptors{
    [groups makeObjectsPerformSelector:_cmd withObject:sortDescriptors];
}

#pragma mark Serializing

- (void)setGroupsOfType:(BDSKGroupType)groupType fromSerializedData:(NSData *)data {
	NSError *error = nil;
	NSPropertyListFormat format = NSPropertyListXMLFormat_v1_0;
	id plist = [NSPropertyListSerialization propertyListWithData:data
                                                         options:NSPropertyListImmutable
														  format:&format 
                                                           error:&error];
	
	if (error) {
		NSLog(@"Error deserializing: %@", error);
		return;
	}
	if ([plist isKindOfClass:[NSArray class]] == NO) {
		NSLog(@"Serialized groups was no array.");
		return;
	}
	
    Class groupClass = Nil;
    BDSKParentGroup *parent = nil;
    
    if (groupType == BDSKSmartGroupType) {
        groupClass = [BDSKSmartGroup class];
        parent = [self smartParent];
    } else if (groupType == BDSKStaticGroupType) {
        groupClass = [BDSKStaticGroup class];
        parent = [self staticParent];
    } else if (groupType == BDSKURLGroupType) {
        groupClass = [BDSKURLGroup class];
        parent = [self externalParent];
    } else if (groupType == BDSKScriptGroupType) {
        groupClass = [BDSKScriptGroup class];
        parent = [self externalParent];
    }
    
    if (groupClass) {
        for (NSDictionary *groupDict in plist) {
            if ([groupDict isKindOfClass:[NSDictionary class]])
                [parent addChildGroup:[[groupClass alloc] initWithDictionary:groupDict]];
            else
                NSLog(@"Serialized group was no dictionary.");
        }
    }
}

@end
