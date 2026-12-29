//
//  BDSKParentGroup.m
//  Bibdesk
//
//  Created by Adam Maxwell on 4/9/09.
/*
 This software is Copyright (c) 2009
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
#import "BibDocument.h"
#import "BibAuthor.h"

#define BDSKNoInitialWebGroupKey @"BDSKNoInitialWebGroup"

@implementation BDSKParentGroup

@synthesize children;
@dynamic identifier, name;

- (instancetype)initWithName:(NSString *)aName {
    self = [super initWithName:aName];
    if (self) {
        children = [[NSMutableArray alloc] init];
    }
    return self;
}

- (void)encodeWithCoder:(NSCoder *)coder {
    BDSKASSERT_NOT_REACHED("Parent groups should never be encoded");
    [super encodeWithCoder:coder];
}

- (id)copyWithZone:(NSZone *)aZone {
    BDSKASSERT_NOT_REACHED("Parent groups should never be copied");
	return [[[self class] alloc] initWithName:name];
}

- (void)dealloc {
    // should always be on the main thread, see BibDocument, but be sure
    BDSKENSURE_MAIN_THREAD(
        [children setValue:nil forKey:@"parent"];
        [children setValue:nil forKey:@"document"];
    );
}

- (NSArray *)publications { return nil; }

// this is used to remember expanded state, as they are usually unique we use the class, also for backward compatibility
- (NSString *)identifier { return NSStringFromClass([self class]); }

- (NSUInteger)numberOfChildren { return [children count]; }

- (NSArray *)childrenAtIndex:(NSUInteger)idx count:(NSUInteger)aCount {
    return [children subarrayWithRange:NSMakeRange(idx, aCount)];
}

- (void)resortInRange:(NSRange)range {
    if (sortDescriptors && range.length > 1) {
        if (NSEqualRanges(range, NSMakeRange(0, [self numberOfChildren])))
            [children sortUsingDescriptors:sortDescriptors];
        else
            [children replaceObjectsInRange:range withObjectsFromArray:[[children subarrayWithRange:range] sortedArrayUsingDescriptors:sortDescriptors]];
    }
}

- (void)resort {
    if (sortDescriptors && [self numberOfChildren] > 1)
        [children sortUsingDescriptors:sortDescriptors];
}

- (__kindof BDSKGroup *)childAtIndex:(NSUInteger)anIndex {
    NSParameterAssert(nil != children);
    return [children objectAtIndex:anIndex];
}

- (void)insertChild:(__kindof BDSKGroup *)child afterRange:(NSRange)range {
    [children insertObject:child atIndex:NSMaxRange(range)];
    [child setParent:self];
    [child setDocument:[self document]];
    range.length++;
    [self resortInRange:range];
}

- (void)removeChild:(__kindof BDSKGroup *)child {
    // -[NSMutableArray removeObject:] removes all occurrences, which is not what we want here
    NSUInteger idx = [children indexOfObjectIdenticalTo:child];
    if (NSNotFound != idx) {
        [child setParent:nil];
        [child setDocument:nil];
        [children removeObjectAtIndex:idx];
    }
}

- (void)replaceChildrenInRange:(NSRange)range withChildren:(NSArray *)newChildren {
    if (NSEqualRanges(range, NSMakeRange(0, [self numberOfChildren]))) {
        [children setValue:nil forKey:@"parent"];
        [children setValue:nil forKey:@"document"];
        [children setArray:newChildren];
    } else {
        [[children subarrayWithRange:range] setValue:nil forKey:@"parent"];
        [[children subarrayWithRange:range] setValue:nil forKey:@"document"];
        [children replaceObjectsInRange:range withObjectsFromArray:newChildren];
    }
    [newChildren setValue:self forKey:@"parent"];
    [newChildren setValue:[self document] forKey:@"document"];
    if ([newChildren count])
        [self resortInRange:NSMakeRange(range.location, [newChildren count])];
}

- (void)removeAllChildren {
    [children setValue:nil forKey:@"parent"];
    [children setValue:nil forKey:@"document"];
    [children removeAllObjects];
}

- (void)sortUsingDescriptors:(NSArray *)newSortDescriptors {
    if (sortDescriptors != newSortDescriptors) {
        sortDescriptors = newSortDescriptors;
    }
    [self resort];
}

- (void)setDocument:(BibDocument *)newDocument {
    [super setDocument:newDocument];
    [children setValue:newDocument forKey:@"document"];
}

- (void)removeAllUndoableChildren {
    [self removeAllChildren];
}

- (void)addChildGroup:(__kindof BDSKGroup *)group {
    [self insertChild:group afterRange:NSMakeRange(0, [self numberOfChildren])];
}

- (void)removeChildGroup:(__kindof BDSKGroup *)group {
    [self removeChild:group];
}

@end

#pragma mark -

@implementation BDSKLibraryParentGroup

- (instancetype)init {
    // all-encompassing, non-expandable name
    return [self initWithName:NSLocalizedString(@"Groups", @"source list group row title")];
}

- (instancetype)initWithName:(NSString *)aName {
    self = [super initWithName:aName];
    if (self) {
        BDSKGroup *libraryGroup = [[BDSKLibraryGroup alloc] init];
        [self insertChild:libraryGroup afterRange:NSMakeRange(0, 0)];
    }
    return self;
}    

- (BDSKGroupType)groupType { return BDSKLibraryParentGroupType; }

// do nothing; this group has a fixed order
- (void)sortUsingDescriptors:(NSArray *)descriptors {}

// do nothing
- (void)removeAllUndoableChildren {}

@end

#pragma mark -

@implementation BDSKExternalParentGroup

@dynamic webGroups, searchGroups, sharedGroups, URLGroups, scriptGroups;

#define webGroupLocation    0
#define searchGroupLocation webGroupCount
#define sharedGroupLocation webGroupCount + searchGroupCount
#define URLGroupLocation    webGroupCount + searchGroupCount + sharedGroupCount
#define scriptGroupLocation webGroupCount + searchGroupCount + sharedGroupCount + URLGroupCount

- (instancetype)init {
    return [self initWithName:NSLocalizedString(@"External", @"source list group row title")];
}

- (instancetype)initWithName:(NSString *)aName {
    self = [super initWithName:aName];
    if (self) {
        webGroupCount = 0;
        sharedGroupCount = 0;
        URLGroupCount = 0;
        scriptGroupCount = 0;
        searchGroupCount = 0;
        if ([[NSUserDefaults standardUserDefaults] boolForKey:BDSKNoInitialWebGroupKey] == NO) {
            webGroupCount = 1;
            BDSKWebGroup *webGroup = [[BDSKWebGroup alloc] init];
            [self insertChild:webGroup afterRange:NSMakeRange(webGroupLocation, 0)];
        }
    }
    return self;
}

- (BDSKGroupType)groupType { return BDSKExternalParentGroupType; }

- (NSArray *)webGroups {
    return [self childrenAtIndex:webGroupLocation count:webGroupCount];
}

- (NSArray *)searchGroups {
    return [self childrenAtIndex:searchGroupLocation count:searchGroupCount];
}

- (NSArray *)sharedGroups {
    return [self childrenAtIndex:sharedGroupLocation count:sharedGroupCount];
}

- (NSArray *)URLGroups {
    return [self childrenAtIndex:URLGroupLocation count:URLGroupCount];
}

- (NSArray *)scriptGroups {
    return [self childrenAtIndex:scriptGroupLocation count:scriptGroupCount];
}

- (void)addChildGroup:(__kindof BDSKGroup *)group {
    NSRange range;
    switch ([group groupType]) {
        case BDSKWebGroupType:
            range = NSMakeRange(webGroupLocation + webGroupCount++, 0); break;
        case BDSKSearchGroupType:
            range = NSMakeRange(searchGroupLocation, searchGroupCount++); break;
        case BDSKURLGroupType:
            range = NSMakeRange(URLGroupLocation, URLGroupCount++); break;
        case BDSKScriptGroupType:
            range = NSMakeRange(scriptGroupLocation, scriptGroupCount++); break;
        default:
            return;
    }
    [self insertChild:group afterRange:range];
}

- (void)removeChildGroup:(__kindof BDSKGroup *)group {
    switch ([group groupType]) {
        case BDSKWebGroupType:    webGroupCount--; break;
        case BDSKSearchGroupType: searchGroupCount--; break;
        case BDSKURLGroupType:    URLGroupCount--; break;
        case BDSKScriptGroupType: scriptGroupCount--; break;
        default: break;
    }
    [self removeChild:group];
}

- (void)setSharedGroups:(NSArray *)array {
    NSRange range = NSMakeRange(sharedGroupLocation, sharedGroupCount);
    sharedGroupCount = [array count];
    [self replaceChildrenInRange:range withChildren:array];
}

- (void)resort {
    [self resortInRange:NSMakeRange(searchGroupLocation, searchGroupCount)];
    [self resortInRange:NSMakeRange(sharedGroupLocation, sharedGroupCount)];
    [self resortInRange:NSMakeRange(URLGroupLocation, URLGroupCount)];
    [self resortInRange:NSMakeRange(scriptGroupLocation, scriptGroupCount)];
}

- (void)removeAllUndoableChildren {
    NSRange range = NSMakeRange(URLGroupLocation, URLGroupCount + scriptGroupCount);
    URLGroupCount = 0;
    scriptGroupCount = 0;
    [self replaceChildrenInRange:range withChildren:@[]];
}

@end

#pragma mark -

@implementation BDSKCategoryParentGroup

@synthesize key;
@dynamic categoryGroups;

- (instancetype)initWithKey:(NSString *)aKey {
    self = [super initWithName:aKey];
    if (self) {
        key = aKey;
    }
    return self;
}

- (BDSKGroupType)groupType { return BDSKCategoryParentGroupType; }

// category parents aren't unique, so we need to use a different identifier for remembering expanded state
- (NSString *)identifier {
    return [self key];
}

- (NSArray *)categoryGroups {
    return [self children];
}

- (void)setCategoryGroups:(NSArray *)array {
    if ([[array firstObject] isEmpty]) {
        [self replaceChildrenInRange:NSMakeRange(0, [self numberOfChildren]) withChildren:[array subarrayWithRange:NSMakeRange(1, [array count] - 1)]];
        [self insertChild:[array firstObject] afterRange:NSMakeRange(0, 0)];
    } else {
        [self replaceChildrenInRange:NSMakeRange(0, [self numberOfChildren]) withChildren:array];
    }
}

- (void)resort {
    if (sortDescriptors && [self numberOfChildren] > 1) {
        if ([[self childAtIndex:0] isEmpty])
            [self resortInRange:NSMakeRange(1, [self numberOfChildren] - 1)];
        else
            [super resort];
    }
}

- (void)setKey:(NSString *)newKey {
    if (key != newKey) {
        key = newKey;
        [self willChangeValueForKey:@"name"];
        name = key;
        [self didChangeValueForKey:@"name"];
    }
}

- (void)addChildGroup:(BDSKGroup *)group {}

@end

#pragma mark -

@implementation BDSKStaticParentGroup

@dynamic staticGroups;

- (instancetype)init {
    return [self initWithName:NSLocalizedString(@"Static", @"source list group row title")];
}

- (NSArray *)staticGroups {
    return [self children];
}

- (BDSKGroupType)groupType { return BDSKStaticParentGroupType; }

- (void)addChildGroup:(__kindof BDSKGroup *)group {
    if ([group groupType] == BDSKStaticGroupType)
        [self insertChild:group afterRange:NSMakeRange(0, [self numberOfChildren])];
}

@end


#pragma mark -

@implementation BDSKSmartParentGroup

@dynamic lastImportGroup, smartGroups;

- (instancetype)init {
    return [self initWithName:NSLocalizedString(@"Smart", @"source list group row title")];
}

- (BDSKGroupType)groupType { return BDSKSmartParentGroupType; }

- (NSArray *)smartGroups {
    if ([self lastImportGroup])
        return [self childrenAtIndex:1 count:[self numberOfChildren] - 1];
    return [self children];
}

- (void)addChildGroup:(__kindof BDSKGroup *)group {
    NSRange range = NSMakeRange(0, [self numberOfChildren]);
    if ([group groupType] == BDSKLastImportGroupType) {
        BDSKLastImportGroup *lastImportGroup = [self lastImportGroup];
        if (lastImportGroup)
            [self removeChild:lastImportGroup];
        range = NSMakeRange(0, 0);
    } else if ([group groupType] != BDSKSmartGroupType) {
        return;
    } else if (range.length > 0 && [self lastImportGroup]) {
        range.location++;
        range.length--;
    }
    [self insertChild:group afterRange:range];
}

// return nil if non-existent
- (BDSKLastImportGroup *)lastImportGroup {
    if ([self numberOfChildren] == 0)
        return nil;
    id firstChild = [self childAtIndex:0];
    if ([firstChild groupType] == BDSKLastImportGroupType)
        return firstChild;
    return nil;
}

- (void)resort {
    if ([self lastImportGroup] == nil)
        [super resort];
    else if ([self numberOfChildren] > 2)
        [self resortInRange:NSMakeRange(1, [self numberOfChildren] - 1)];
}

@end
