//
//  BDSKExternalGroup.m
//  Bibdesk
//
//  Created by Christiaan Hofman on 11/28/09.
/*
 This software is Copyright (c) 2009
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

#import "BDSKExternalGroup.h"
#import "BDSKOwnerProtocol.h"
#import "BibItem.h"
#import "BDSKPublicationsArray.h"
#import "BDSKMacroResolver.h"
#import "BibDocument.h"
#import "BibDocument_Groups.h"
#import "BDSKStringConstants.h"
#import "NSArray_BDSKExtensions.h"

NSString * const BDSKExternalGroupPublicationsKey = @"publications";

@implementation BDSKExternalGroup

@dynamic shouldRetrievePublications, name;

// designated initializer
- (instancetype)initWithName:(NSString *)aName {
    NSAssert(aName != nil, @"External group requires a name");

    self = [super initWithName:aName];
    if (self) {
        publications = nil;
        macroResolver = nil;
    }
    return self;
}

- (void)encodeWithCoder:(NSCoder *)coder {
    BDSKASSERT_NOT_REACHED("External groups should never be encoded");
    [super encodeWithCoder:coder];
}

- (void)dealloc {
    // should always be on the main thread, see BibDocument, but be sure
    BDSKENSURE_MAIN_THREAD(
        [publications setValue:nil forKey:@"owner"];
    );
}

- (void)notifyUpdateForPublications:(NSArray *)changedPublications {
    BOOL updatedPubs = changedPublications != nil;
    NSDictionary *notifInfo = updatedPubs ? @{BDSKExternalGroupPublicationsKey:changedPublications} : nil;
    [[self document] groupDidUpdate:self updatedPublications:updatedPubs];
    [[NSNotificationCenter defaultCenter] postNotificationName:BDSKExternalGroupUpdatedNotification object:self userInfo:notifInfo];
}

- (void)notifyUpdate {
    [self notifyUpdateForPublications:nil];
}

#pragma mark BDSKGroup overrides
    
- (BOOL)containsItem:(BibItem *)item { return [publications containsObject:item]; }

#pragma mark Publications

- (BDSKPublicationsArray *)publications {
    return publications;
}

- (void)setPublications:(NSArray *)newPublications {
    NSMutableArray *addedPubs = newPublications == nil && publications == nil ? nil : [[NSMutableArray alloc] init];
    NSMutableArray *removedPubs = nil;
    
    if (newPublications != publications) {
        [addedPubs addObjectsFromArray:newPublications];
        if ([publications count]) {
            [addedPubs removeObjectsAtIndexes:[addedPubs indexesOfObjectsIdenticalTo:publications]];
            removedPubs = [publications mutableCopy];
            [removedPubs removeObjectsAtIndexes:[removedPubs indexesOfObjectsIdenticalTo:newPublications]];
            if ([removedPubs count]) {
                [removedPubs setValue:nil forKey:@"owner"];
                NSDictionary *notifInfo = @{BDSKExternalGroupPublicationsKey:removedPubs};
                [[NSNotificationCenter defaultCenter] postNotificationName:BDSKExternalGroupWillRemoveItemNotification object:self userInfo:notifInfo];
            }
        }
        if (newPublications == nil) {
            publications = nil;
            [macroResolver setMacroDefinitions:nil];
        } else if (publications) {
            [publications setArray:newPublications];
        } else {
            publications = [[BDSKPublicationsArray alloc] initWithArray:newPublications];
        }
        [addedPubs setValue:self forKey:@"owner"];
        if ([addedPubs count])
            [[self document] setImportedOfDuplicatePublications:addedPubs];
    }
    
    [self setCount:[publications count]];
    
    if ([removedPubs count])
        [addedPubs addObjectsFromArray:removedPubs];
    // also pas non nil pub when empty, we want the selected group updated for a refresh
    [self notifyUpdateForPublications:addedPubs];
}

- (void)addPublications:(NSArray *)newPublications {
    if (newPublications != publications && newPublications != nil) {
        if (publications == nil)
            publications = [[BDSKPublicationsArray alloc] initWithArray:newPublications];
        else 
            [publications addObjectsFromArray:newPublications];
        [newPublications setValue:self forKey:@"owner"];
        if ([newPublications count])
            [[self document] setImportedOfDuplicatePublications:newPublications];
    }
    
    [self setCount:[publications count]];
    
    [self notifyUpdateForPublications:newPublications];
}

- (void)removePublications:(NSArray *)oldPublications {
    if (publications && [oldPublications count]) {
        NSDictionary *notifInfo = @{BDSKExternalGroupPublicationsKey:oldPublications};
        [[NSNotificationCenter defaultCenter] postNotificationName:BDSKExternalGroupWillRemoveItemNotification object:self userInfo:notifInfo];
        [oldPublications setValue:nil forKey:@"owner"];
        NSIndexSet *indexes = [publications indexesOfObjectsIdenticalTo:oldPublications];
        [publications removeObjectsAtIndexes:indexes];
    }
    
    [self setCount:[publications count]];
    
    [self notifyUpdateForPublications:oldPublications];
}

- (BOOL)shouldRetrievePublications { return publications == nil && [self isRetrieving] == NO; }

- (void)retrievePublications {}

- (void)stopRetrieving {}

- (void)wantsPublicationsImmediately:(BOOL)immediate {
    if ([self shouldRetrievePublications])
        [self retrievePublications];
}

- (void)refresh {
    if ([self isRetrieving])
        [self stopRetrieving];
    [self setPublications:nil];
}

#pragma mark BDSKOwner protocol

- (BDSKMacroResolver *)macroResolver {
    if (macroResolver == nil)
        macroResolver = [[BDSKMacroResolver alloc] initWithOwner:self];
    return macroResolver;
}

- (NSUndoManager *)undoManager { return nil; }

- (NSURL *)fileURL { return nil; }

- (NSString *)basePath { return nil; }

- (NSString *)documentInfoForKey:(NSString *)key { return nil; }

- (BOOL)isDocument { return NO; }

- (NSWindow *)windowForSheetForObject:(id)object { return [[self document] windowForSheetForObject:object]; }

@end

#pragma mark -

@implementation BDSKMutableExternalGroup

@synthesize errorMessage;

- (void)setName:(NSString *)newName {
    if (name != newName) {
		[(BDSKMutableExternalGroup *)[[self undoManager] prepareWithInvocationTarget:self] setName:name];
        name = newName;
        [[self document] groupNameDidChange:self];
    }
}

- (NSUndoManager *)undoManager {
    return [document undoManager];
}

- (BOOL)isNameEditable { return YES; }

- (BOOL)isEditable { return YES; }

@end
