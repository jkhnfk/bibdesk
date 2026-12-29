//
//  BibDocument+Scripting.m
//  BibDesk
//
//  Created by Sven-S. Porst on Thu Jul 08 2004.
/*
 This software is Copyright (c) 2004
 Sven-S. Porst. All rights reserved.
 
 Redistribution and use in source and binary forms, with or without
 modification, are permitted provided that the following conditions
 are met:
 
 - Redistributions of source code must retain the above copyright
 notice, this list of conditions and the following disclaimer.
 
 - Redistributions in binary form must reproduce the above copyright
 notice, this list of conditions and the following disclaimer in
 the documentation and/or other materials provided with the
 distribution.
 
 - Neither the name of Sven-S. Porst nor the names of any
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
#import "BibDocument+Scripting.h"
#import "BibDocument_Groups.h"
#import "BibAuthor.h"
#import "BibItem.h"
#import "BibItem+Scripting.h"
#import "BDSKMacro.h"
#import "BDSKStringConstants.h"
#import "BDSKItemPasteboardHelper.h"
#import "BDSKOwnerProtocol.h"
#import "BDSKPublicationsArray.h"
#import "BDSKGroup.h"
#import "BDSKGroup+Scripting.h"
#import "BDSKSharedGroup.h"
#import "BDSKURLGroup.h"
#import "BDSKScriptGroup.h"
#import "BDSKSearchGroup.h"
#import "BDSKSmartGroup.h"
#import "BDSKStaticGroup.h"
#import "BDSKCategoryGroup.h"
#import "BDSKWebGroup.h"
#import "BDSKParentGroup.h"
#import "BDSKGroupsArray.h"
#import "NSObject_BDSKExtensions.h"
#import "NSArray_BDSKExtensions.h"
#import "BDSKMacroResolver.h"
#import "BDSKMacroResolver+Scripting.h"
#import "BibAuthor.h"
#import "BibAuthor+Scripting.h"
#import "BDSKTypeManager.h"
#import "NSWorkspace_BDSKExtensions.h"
#import "BDSKServerInfo.h"
#import "BDSKServerInfo+Scripting.h"
#import "BDSKBibTeXParser.h"
#import "NSString_BDSKExtensions.h"
#import "BDSKTemplate.h"
#import "NSError_BDSKExtensions.h"
#import "BDSKInfo.h"
#import "BDSKTemplateObjectProxy.h"
#import "NSAttributedString+Scripting.h"
#import "BDSKSearchGroupServerManager.h"
#import "NSScriptCommand_BDSKExtensions.h"
#import "BDSKMergeController.h"
#import "NSWindowController_BDSKExtensions.h"
#import "BDSKDOIParser.h"


@implementation BibDocument (Scripting)

+ (BOOL)accessInstanceVariablesDirectly {
	return NO;
}

// fix a bug in Apple's implementation, which ignores the file type (for export)
- (id)handleSaveScriptCommand:(NSScriptCommand *)command {
	NSDictionary *args = [command arguments];
    id fileURL = [args objectForKey:@"File"];
    id fileType = [args objectForKey:@"FileType"];
    NSString *normalizedFileType = nil;
    if ([fileType isEqualToString:@"BibTeX"])
        normalizedFileType = BDSKBibTeXDocumentType;
    else if ([fileType isEqualToString:@"Minimal BibTeX"])
        normalizedFileType = BDSKMinimalBibTeXDocumentType;
    else if ([fileType isEqualToString:@"RIS"])
        normalizedFileType = BDSKRISDocumentType;
    else if ([fileType isEqualToString:@"Refer"])
        normalizedFileType = BDSKReferDocumentType;
    if (normalizedFileType) {
        NSMutableDictionary *arguments = [[command arguments] mutableCopy];
        [arguments setObject:normalizedFileType forKey:@"FileType"];
        [command setArguments:arguments];
    }
    if (fileType && [[[BDSKTemplate templateForStyle:fileType] fileExtension] isCaseInsensitiveEqual:[fileURL pathExtension]]) {
        NSMutableDictionary *arguments = [[command arguments] mutableCopy];
        [arguments setObject:[fileURL URLByDeletingPathExtension] forKey:@"File"];
        [command setArguments:arguments];
    }
    return [super handleSaveScriptCommand:command];
}

- (id)newScriptingObjectOfClass:(Class)class forValueForKey:(NSString *)key withContentsValue:(id)contentsValue properties:(NSDictionary *)properties {
    if ([class isSubclassOfClass:[BDSKGroup class]]) {
        id group = nil;
        if ([class isSubclassOfClass:[BDSKScriptGroup class]]) {
            NSString *path = [[properties objectForKey:@"scriptURL"] path];
            NSString *arguments = [properties objectForKey:@"scriptingScriptArguments"];
            if (path == nil) {
                NSScriptCommand *cmd = [NSScriptCommand currentCommand];
                [cmd setScriptErrorNumber:NSRequiredArgumentsMissingScriptError]; 
                [cmd setScriptErrorString:@"New script groups need a script file."];
                return nil;
            }
            NSMutableDictionary *mutableProperties = [properties mutableCopy];
            [mutableProperties removeObjectForKey:@"scriptURL"];
            [mutableProperties removeObjectForKey:@"scriptingScriptArguments"];
            properties = mutableProperties;
            group = [[BDSKScriptGroup alloc] initWithScriptPath:path scriptArguments:arguments];
        } else if ([class isSubclassOfClass:[BDSKSearchGroup class]]) {
            NSString *aType = [properties objectForKey:@"scriptingServerType"] ?: BDSKSearchGroupEntrez;
            group = [[BDSKSearchGroup alloc] initWithServerInfo:[BDSKServerInfo defaultServerInfoWithType:aType] searchTerm:nil];
        } else if ([class isSubclassOfClass:[BDSKWebGroup class]]) {
            group = [[BDSKWebGroup alloc] init];
        } else if ([class isSubclassOfClass:[BDSKURLGroup class]]) {
            NSURL *theURL = nil;
            NSMutableDictionary *mutableProperties = [properties mutableCopy];
            if ([properties objectForKey:@"scriptingFileURL"]) {
                theURL = [properties objectForKey:@"scriptingFileURL"];
                [mutableProperties removeObjectForKey:@"scriptingFileURL"];
            } else if ([properties objectForKey:@"URLString"]) {
                theURL = [NSURL URLWithString:[properties objectForKey:@"URLString"]];
                [mutableProperties removeObjectForKey:@"URLString"];
            } else {
                NSScriptCommand *cmd = [NSScriptCommand currentCommand];
                [cmd setScriptErrorNumber:NSRequiredArgumentsMissingScriptError]; 
                [cmd setScriptErrorString:@"New external file groups need a file or a URL."];
                return nil;
            }
            properties = mutableProperties;
            group = [[BDSKURLGroup alloc] initWithURL:theURL];
        } else if ([class isSubclassOfClass:[BDSKStaticGroup class]] || [class isSubclassOfClass:[BDSKSmartGroup class]]) {
            group = [[class alloc] init];
        } else {
            NSScriptCommand *cmd = [NSScriptCommand currentCommand];
            [cmd setScriptErrorNumber:NSReceiversCantHandleCommandScriptError];
            [cmd setScriptErrorString:@"Groups must be created with a specific class."];
        }
        if ([properties count]) {
            NSMutableDictionary *validProps = [NSMutableDictionary dictionary];
            NSScriptClassDescription *classDesc = [NSScriptClassDescription classDescriptionForClass:class];
            if ([properties count]) {
                for (NSString *aKey in properties) {
                    if ([classDesc hasWritablePropertyForKey:aKey])
                        [validProps setValue:[group coerceValue:[properties objectForKey:aKey] forKey:aKey] forKey:aKey];
                }
                if ([validProps count])
                    [group setScriptingProperties:validProps];
            }
        }
        return group;
    } else if ([class isSubclassOfClass:[BibItem class]]) {
        BibItem *item = nil;
        NSUInteger stringType = BDSKStringTypeBibTeX;
        NSString *string = [properties objectForKey:@"bibTeXString"];
        if (string == nil) {
            string = contentsValue;
            stringType = BDSKStringTypeUnknown;
        }
        if (string) {
            NSError *error = nil;
            NSArray *newPubs = [BDSKStringParser itemsFromString:string ofType:stringType owner:self error:&error];
            if (newPubs == nil || [error isLocalErrorWithCode:kBDSKBibTeXParserFailed]) {
                NSScriptCommand *cmd = [NSScriptCommand currentCommand];
                [cmd setScriptErrorNumber:NSInternalScriptError];
                [cmd setScriptErrorString:[NSString stringWithFormat:@"BibDesk failed to process the BibTeX entry %@ with error %@. It may be malformed.", string, [error localizedDescription]]];
                return nil;
            }
            item = [newPubs objectAtIndex:0];
            properties = [properties mutableCopy];
            [(NSMutableDictionary *)properties removeObjectForKey:@"bibTeXString"];
        } else {
            item = [[BibItem alloc] init];
        }
        if ([properties count]) {
            NSMutableDictionary *validProps = [NSMutableDictionary dictionary];
            NSScriptClassDescription *classDesc = [NSScriptClassDescription classDescriptionForClass:class];
            if ([properties count]) {
                for (NSString *aKey in properties) {
                    if ([classDesc hasWritablePropertyForKey:aKey])
                        [validProps setValue:[item coerceValue:[properties objectForKey:aKey] forKey:aKey] forKey:aKey];
                }
                if ([validProps count])
                    [item setScriptingProperties:validProps];
            }
        }
        return item;
    }
    return [super newScriptingObjectOfClass:class forValueForKey:key withContentsValue:contentsValue properties:properties];
}

- (id)copyScriptingValue:(id)value forKey:(NSString *)key withProperties:(NSDictionary *)properties {
    if ([key isEqualToString:@"scriptingPublications"]) {
        NSMutableArray *copiedValue = [[NSMutableArray alloc] init];
        for (BibItem *pub in value) {
            BibItem *copiedPub = [pub copyWithMacroResolver:[self macroResolver]];
            [copiedValue addObject:copiedPub];
        }
        if ([properties count]) {
            for (id item in copiedValue) {
                NSMutableDictionary *validProps = [NSMutableDictionary dictionary];
                NSScriptClassDescription *classDesc = [item scriptClassDescription];
                for (NSString *aKey in properties) {
                    if ([classDesc hasWritablePropertyForKey:aKey])
                        [validProps setValue:[item coerceValue:[properties objectForKey:aKey] forKey:aKey] forKey:aKey];
                }
                if ([validProps count])
                    [item setScriptingProperties:validProps];
            }
        }
        return copiedValue;
    } else if ([[NSSet setWithObjects:@"scriptingGroups", @"staticGroups", @"smartGroups", @"externalFileGroups", @"scriptGroups", @"searchGroups", @"webGroups", nil] containsObject:key]) {
        NSMutableArray *copiedValue = [[NSMutableArray alloc] init];
        for (id group in value) {
            id copiedGroup = nil;
            if ([group groupType] == BDSKStaticGroupType)
                copiedGroup = [[BDSKStaticGroup alloc] initWithName:[group name] publications:([group document] == self ? [group publications] : nil)];
            else if (0 != ([group groupType] & BDSKRemovableGroupType))
                copiedGroup = [group copy];
            if (copiedGroup == nil) {
                NSScriptCommand *cmd = [NSScriptCommand currentCommand];
                [cmd setScriptErrorNumber:NSReceiversCantHandleCommandScriptError];
                [cmd setScriptErrorString:@"Cannot add group."];
                copiedValue = nil;
            } else {
                if ([properties count]) {
                    NSMutableDictionary *validProps = [NSMutableDictionary dictionary];
                    NSScriptClassDescription *classDesc = [copiedGroup scriptClassDescription];
                    for (NSString *aKey in properties) {
                        if ([classDesc hasWritablePropertyForKey:aKey])
                            [validProps setValue:[copiedGroup coerceValue:[properties objectForKey:aKey] forKey:aKey] forKey:aKey];
                    }
                    if ([validProps count])
                        [copiedGroup setScriptingProperties:validProps];
                }
                [copiedValue addObject:copiedGroup];
            }
        }
        return copiedValue;
    } else if ([[NSSet setWithObjects:@"libraryGroups", @"lastImportGroups", @"fieldGroups", @"sharedGroups", nil] containsObject:key]) {
        NSScriptCommand *cmd = [NSScriptCommand currentCommand];
        [cmd setScriptErrorNumber:NSReceiversCantHandleCommandScriptError];
        [cmd setScriptErrorString:@"Cannot add group."];
        return nil;
    }
    return [super copyScriptingValue:value forKey:key withProperties:properties];
}

#pragma mark Publications

- (id)valueInScriptingPublicationsWithUniqueID:(NSString *)aUniqueID {
	NSURL *identifierURL = [NSURL URLWithString:aUniqueID];
    id item = identifierURL ? [[self publications] itemForIdentifierURL:identifierURL] : nil;
    return item;
}

- (NSArray *)scriptingPublications {
    return [self publications];
}

- (void)insertObject:(BibItem *)pub inScriptingPublicationsAtIndex:(NSUInteger)idx {
	if (([pub macroResolver] == nil || [pub macroResolver] == macroResolver) && [pub owner] == nil) {
        [self insertPublications:@[pub] atIndexes:[NSIndexSet indexSetWithIndex:idx]];
        [[self undoManager] setActionName:NSLocalizedString(@"AppleScript",@"Undo action name for AppleScript")];
    } else if ([[pub owner] isEqual:self] == NO) {
        NSScriptCommand *cmd = [NSScriptCommand currentCommand];
        [cmd setScriptErrorNumber:NSReceiversCantHandleCommandScriptError];
        [cmd setScriptErrorString:@"Cannot add publication from another document or external group, use duplicate."];
    } 
}

- (void)removeObjectFromScriptingPublicationsAtIndex:(NSUInteger)idx {
	[self removePublicationsAtIndexes:[NSIndexSet indexSetWithIndex:idx]];
	[[self undoManager] setActionName:NSLocalizedString(@"AppleScript",@"Undo action name for AppleScript")];
}

#pragma mark Macros

- (BDSKMacro *)valueInMacrosWithName:(NSString *)aName {
    return [[self macroResolver] valueInMacrosWithName:aName];
}

- (NSArray *)macros {
    return [[self macroResolver] macros];
}

#pragma mark Macros

- (BDSKInfo *)valueInInfosWithName:(NSString *)aName {
    if ([aName rangeOfCharacterFromSet:[[BDSKTypeManager sharedManager] invalidFieldNameCharacterSet]].location != NSNotFound) {
        NSScriptCommand *cmd = [NSScriptCommand currentCommand];
        [cmd setScriptErrorNumber:NSArgumentsWrongScriptError];
        return nil;
    }
    return [[BDSKInfo alloc] initWithName:aName document:self];
}

- (NSArray *)infos {
    BDSKInfo *info = nil;
    NSMutableArray *infos = [NSMutableArray arrayWithCapacity:5];
    
    for (NSString *name in documentInfo) {
        info = [[BDSKInfo alloc] initWithName:[name fieldName] document:self];
        [infos addObject:info];
    }
    return infos;
}

#pragma mark Authors and Editors

- (NSArray *)authors {
    return [BibAuthor authorsInPublications:[self publications]];
}

- (BibAuthor *)valueInAuthorsWithName:(NSString *)aName {
    return [BibAuthor authorWithName:aName inPublications:[self publications]];
}

- (NSArray *)editors {
    return [BibAuthor editorsInPublications:[self publications]];
}

- (BibAuthor *)valueInEditorsWithName:(NSString *)aName {
    return [BibAuthor editorWithName:aName inPublications:[self publications]];
}

#pragma mark Groups

- (NSArray *)scriptingGroups {
    return [groups allChildren];
}

- (BDSKGroup *)valueInScriptingGroupsWithUniqueID:(NSString *)aUniqueID {
    NSArray *allGroups = [self scriptingGroups];
    NSUInteger idx = [[allGroups valueForKey:@"uniqueID"] indexOfObject:aUniqueID];
    return idx == NSNotFound ? nil : [allGroups objectAtIndex:idx];
}

- (BDSKGroup *)valueInScriptingGroupsWithName:(NSString *)name {
    for (BDSKGroup *group in [self scriptingGroups]) {
        if ([[group displayName] isCaseInsensitiveEqual:name])
            return group;
    }
    return nil;
}

- (void)insertObject:(BDSKGroup *)group inScriptingGroupsAtIndex:(NSUInteger)idx {
    if ([group document] || 0 == ([group groupType] & BDSKRemovableGroupType)) {
        NSScriptCommand *cmd = [NSScriptCommand currentCommand];
        [cmd setScriptErrorNumber:NSReceiversCantHandleCommandScriptError];
        [cmd setScriptErrorString:@"Cannot add group."];
    } else {
        if (([group groupType] & BDSKRemovableGroupType) != 0) {
            [groups addChildGroup:group];
            if (([group groupType] & BDSKTempRemovableGroupType) == 0)
                [[self undoManager] setActionName:NSLocalizedString(@"AppleScript",@"Undo action name for AppleScript")];
        }
    }
}

- (void)removeObjectFromScriptingGroupsAtIndex:(NSUInteger)idx {
    BDSKGroup *group = [[groups allChildren] objectAtIndex:idx];
    if (([group groupType] & BDSKRemovableGroupType) != 0) {
        [groups removeChildGroup:group];
        if (([group groupType] & BDSKTempRemovableGroupType) == 0)
            [[self undoManager] setActionName:NSLocalizedString(@"AppleScript",@"Undo action name for AppleScript")];
    } else {
        NSScriptCommand *cmd = [NSScriptCommand currentCommand];
        [cmd setScriptErrorNumber:NSReceiversCantHandleCommandScriptError];
        [cmd setScriptErrorString:@"Cannot remove group."];
        return;
    }
    [self displaySelectedGroups];
}

#pragma mark -

- (NSArray *)staticGroups {
    return [groups staticGroups];
}

- (BDSKStaticGroup *)valueInStaticGroupsWithUniqueID:(NSString *)aUniqueID {
    NSUInteger idx = [[[groups staticGroups] valueForKey:@"uniqueID"] indexOfObject:aUniqueID];
    return idx == NSNotFound ? nil : [[groups staticGroups] objectAtIndex:idx];
}

- (BDSKStaticGroup *)valueInStaticGroupsWithName:(NSString *)name {
    NSUInteger idx = [[[groups staticGroups] valueForKey:@"name"] indexOfObject:name];
    return idx == NSNotFound ? nil : [[groups staticGroups] objectAtIndex:idx];
}

- (void)insertObject:(BDSKStaticGroup *)group inStaticGroupsAtIndex:(NSUInteger)idx {
    if ([group document]) {
        NSScriptCommand *cmd = [NSScriptCommand currentCommand];
        [cmd setScriptErrorNumber:NSReceiversCantHandleCommandScriptError];
        [cmd setScriptErrorString:@"Cannot add group."];
    } else {
        [groups addChildGroup:group];
        [[self undoManager] setActionName:NSLocalizedString(@"AppleScript",@"Undo action name for AppleScript")];
    }
}

- (void)removeObjectFromStaticGroupsAtIndex:(NSUInteger)idx {
	[groups removeChildGroup:[[groups staticGroups] objectAtIndex:idx]];
	[[self undoManager] setActionName:NSLocalizedString(@"AppleScript",@"Undo action name for AppleScript")];
}

#pragma mark -

- (NSArray *)smartGroups {
    return [groups smartGroups];
}

- (BDSKSmartGroup *)valueInSmartGroupsWithUniqueID:(NSString *)aUniqueID {
    NSUInteger idx = [[[groups smartGroups] valueForKey:@"uniqueID"] indexOfObject:aUniqueID];
    return idx == NSNotFound ? nil : [[groups smartGroups] objectAtIndex:idx];
}

- (BDSKSmartGroup *)valueInSmartGroupsWithName:(NSString *)name {
    NSUInteger idx = [[[groups smartGroups] valueForKey:@"name"] indexOfObject:name];
    return idx == NSNotFound ? nil : [[groups smartGroups] objectAtIndex:idx];
}

- (void)insertObject:(BDSKSmartGroup *)group inSmartGroupsAtIndex:(NSUInteger)idx {
    if ([group document]) {
        NSScriptCommand *cmd = [NSScriptCommand currentCommand];
        [cmd setScriptErrorNumber:NSReceiversCantHandleCommandScriptError];
        [cmd setScriptErrorString:@"Cannot add group."];
    } else {
        [groups addChildGroup:group];
        [[self undoManager] setActionName:NSLocalizedString(@"AppleScript",@"Undo action name for AppleScript")];
    }
}

- (void)removeObjectFromSmartGroupsAtIndex:(NSUInteger)idx {
	[groups removeChildGroup:[[groups smartGroups] objectAtIndex:idx]];
	[[self undoManager] setActionName:NSLocalizedString(@"AppleScript",@"Undo action name for AppleScript")];
}

#pragma mark -

- (NSArray *)fieldGroups {
    return [groups categoryGroups];
}

- (BDSKCategoryGroup *)valueInFieldGroupsWithUniqueID:(NSString *)aUniqueID {
    NSUInteger idx = [[[groups categoryGroups] valueForKey:@"uniqueID"] indexOfObject:aUniqueID];
    return idx == NSNotFound ? nil : [[groups categoryGroups] objectAtIndex:idx];
}

- (BDSKCategoryGroup *)valueInFieldGroupsWithName:(NSString *)name {
    BibAuthor *fuzzyName = nil;
    for (BDSKCategoryParentGroup *parent in [groups categoryParents]) {
        if ([[parent key] isPersonField]) {
            if (fuzzyName == nil)
                fuzzyName = [NSString isEmptyString:name] ? [BibAuthor emptyAuthor] : [BibAuthor authorWithName:name];
            for (BDSKCategoryGroup *group in [parent categoryGroups])
                if ([[group name] isEquivalent:fuzzyName] || [[group displayName] isCaseInsensitiveEqual:name])
                    return group;
        } else {
            for (BDSKCategoryGroup *group in [parent categoryGroups])
                if ([[group name] isCaseInsensitiveEqual:name])
                    return group;
        }
    }
    return nil;
}

#pragma mark -

- (NSArray *)externalFileGroups {
    return [groups URLGroups];
}

- (BDSKURLGroup *)valueInExternalFileGroupsWithUniqueID:(NSString *)aUniqueID {
    NSUInteger idx = [[[groups URLGroups] valueForKey:@"uniqueID"] indexOfObject:aUniqueID];
    return idx == NSNotFound ? nil : [[groups URLGroups] objectAtIndex:idx];
}

- (BDSKURLGroup *)valueInExternalFileGroupsWithName:(NSString *)name {
    NSUInteger idx = [[[groups URLGroups] valueForKey:@"name"] indexOfObject:name];
    return idx == NSNotFound ? nil : [[groups URLGroups] objectAtIndex:idx];
}

- (void)insertObject:(BDSKURLGroup *)group inExternalFileGroupsAtIndex:(NSUInteger)idx {
    if ([group document]) {
        NSScriptCommand *cmd = [NSScriptCommand currentCommand];
        [cmd setScriptErrorNumber:NSReceiversCantHandleCommandScriptError];
        [cmd setScriptErrorString:@"Cannot add group."];
    } else {
        [groups addChildGroup:group];
        [[self undoManager] setActionName:NSLocalizedString(@"AppleScript",@"Undo action name for AppleScript")];
    }
}

- (void)removeObjectFromExternalFileGroupsAtIndex:(NSUInteger)idx {
	[groups removeChildGroup:[[groups scriptGroups] objectAtIndex:idx]];
	[[self undoManager] setActionName:NSLocalizedString(@"AppleScript",@"Undo action name for AppleScript")];
}

#pragma mark -

- (NSArray *)scriptGroups {
    return [groups scriptGroups];
}

- (BDSKScriptGroup *)valueInScriptGroupsWithUniqueID:(NSString *)aUniqueID {
    NSUInteger idx = [[[groups scriptGroups] valueForKey:@"uniqueID"] indexOfObject:aUniqueID];
    return idx == NSNotFound ? nil : [[groups scriptGroups] objectAtIndex:idx];
}

- (BDSKScriptGroup *)valueInScriptGroupsWithName:(NSString *)name {
    NSUInteger idx = [[[groups scriptGroups] valueForKey:@"name"] indexOfObject:name];
    return idx == NSNotFound ? nil : [[groups scriptGroups] objectAtIndex:idx];
}

- (void)insertObject:(BDSKScriptGroup *)group inScriptGroupsAtIndex:(NSUInteger)idx {
    if ([group document]) {
        NSScriptCommand *cmd = [NSScriptCommand currentCommand];
        [cmd setScriptErrorNumber:NSReceiversCantHandleCommandScriptError];
        [cmd setScriptErrorString:@"Cannot add group."];
    } else {
        [groups addChildGroup:group];
        [[self undoManager] setActionName:NSLocalizedString(@"AppleScript",@"Undo action name for AppleScript")];
    }
}

- (void)removeObjectFromScriptGroupsAtIndex:(NSUInteger)idx {
	[groups removeChildGroup:[[groups scriptGroups] objectAtIndex:idx]];
	[[self undoManager] setActionName:NSLocalizedString(@"AppleScript",@"Undo action name for AppleScript")];
}

#pragma mark -

- (NSArray *)webGroups {
    return [groups webGroups];
}

- (BDSKWebGroup *)valueInWebGroupsWithUniqueID:(NSString *)aUniqueID {
    NSUInteger idx = [[[groups webGroups] valueForKey:@"uniqueID"] indexOfObject:aUniqueID];
    return idx == NSNotFound ? nil : [[groups webGroups] objectAtIndex:idx];
}

- (BDSKWebGroup *)valueInWebGroupsWithName:(NSString *)name {
    NSUInteger idx = [[[groups webGroups] valueForKey:@"name"] indexOfObject:name];
    return idx == NSNotFound ? nil : [[groups webGroups] objectAtIndex:idx];
}

- (void)insertObject:(BDSKWebGroup *)group inWebGroupsAtIndex:(NSUInteger)idx {
    if ([group document]) {
        NSScriptCommand *cmd = [NSScriptCommand currentCommand];
        [cmd setScriptErrorNumber:NSReceiversCantHandleCommandScriptError];
        [cmd setScriptErrorString:@"Cannot add group."];
    } else {
        [groups addChildGroup:group];
    }
}

- (void)removeObjectFromWebGroupsAtIndex:(NSUInteger)idx {
	[groups removeChildGroup:[[groups webGroups] objectAtIndex:idx]];
}

#pragma mark -

- (NSArray *)searchGroups {
    return [groups searchGroups];
}

- (BDSKSearchGroup *)valueInSearchGroupsWithUniqueID:(NSString *)aUniqueID {
    NSUInteger idx = [[[groups searchGroups] valueForKey:@"uniqueID"] indexOfObject:aUniqueID];
    return idx == NSNotFound ? nil : [[groups searchGroups] objectAtIndex:idx];
}

- (BDSKSearchGroup *)valueInSearchGroupsWithName:(NSString *)name {
    NSUInteger idx = [[[groups searchGroups] valueForKey:@"name"] indexOfObject:name];
    return idx == NSNotFound ? nil : [[groups searchGroups] objectAtIndex:idx];
}

- (void)insertObject:(BDSKSearchGroup *)group inSearchGroupsAtIndex:(NSUInteger)idx {
    if ([group document]) {
        NSScriptCommand *cmd = [NSScriptCommand currentCommand];
        [cmd setScriptErrorNumber:NSReceiversCantHandleCommandScriptError];
        [cmd setScriptErrorString:@"Cannot add group."];
    } else {
        [groups addChildGroup:group];
    }
}

- (void)removeObjectFromSearchGroupsAtIndex:(NSUInteger)idx {
	[groups removeChildGroup:[[groups searchGroups] objectAtIndex:idx]];
}

#pragma mark -

- (NSArray *)sharedGroups {
    return [groups sharedGroups];
}

- (BDSKSharedGroup *)valueInSharedGroupsWithUniqueID:(NSString *)aUniqueID {
    NSUInteger idx = [[[groups sharedGroups] valueForKey:@"uniqueID"] indexOfObject:aUniqueID];
    return idx == NSNotFound ? nil : [[groups sharedGroups] objectAtIndex:idx];
}

- (BDSKSharedGroup *)valueInSharedGroupsWithName:(NSString *)name {
    NSUInteger idx = [[[groups sharedGroups] valueForKey:@"name"] indexOfObject:name];
    return idx == NSNotFound ? nil : [[groups sharedGroups] objectAtIndex:idx];
}

#pragma mark -

- (NSArray *)libraryGroups {
    return @[[groups libraryGroup]];
}

- (BDSKGroup *)valueInLibraryGroupsWithUniqueID:(NSString *)aUniqueID {
    BDSKGroup *group = [[self groups] libraryGroup];
    return [[group uniqueID] isEqualToString:aUniqueID] ? group : nil;
}

- (BDSKGroup *)valueInLibraryGroupsWithName:(NSString *)name {
    BDSKGroup *group = [[self groups] libraryGroup];
    return [[group name] isCaseInsensitiveEqual:name] ? group : nil;
}

#pragma mark -

- (NSArray *)lastImportGroups {
    BDSKGroup *group = [groups lastImportGroup];
    return [group count] ? @[group] : @[];
}

- (BDSKGroup *)valueInLastImportGroupsWithUniqueID:(NSString *)aUniqueID {
    BDSKGroup *group = [groups lastImportGroup];
    return [[group uniqueID] isEqualToString:aUniqueID] ? group : nil;
}

- (BDSKGroup *)valueInLastImportGroupsWithName:(NSString *)name {
    BDSKGroup *group = [groups lastImportGroup];
    return [[group name] isCaseInsensitiveEqual:name] && [group count] ? group : nil;
}

#pragma mark Properties

- (NSArray *)selection { 
    return [self selectedPublications] ?: @[];
}

- (void)setSelection:(NSArray *)newSelection {
	// on Tiger: debugging revealed that we get an array of NSIndexSpecifiers and not of BibItem
    // the index is relative to all the publications the document (AS container), not the shownPublications
	NSArray *pubsToSelect = newSelection;
    id lastObject = [newSelection lastObject];
    if ([lastObject isKindOfClass:[BibItem class]] == NO && [lastObject respondsToSelector:@selector(objectsByEvaluatingSpecifier)])
        pubsToSelect = [newSelection valueForKey:@"objectsByEvaluatingSpecifier"];
	[self selectPublications:pubsToSelect];
}

- (NSArray *)groupSelection { 
    return [self selectedGroups];
}

- (void)setGroupSelection:(NSArray *)newSelection {
	// on Tiger: debugging revealed that we get an array of NSIndexSpecifiers and not of BibItem
    // the index is relative to all the publications the document (AS container), not the shownPublications
    NSArray *groupsToSelect = newSelection;
    id lastObject = [newSelection lastObject];
    if ([lastObject isKindOfClass:[BDSKGroup class]] == NO && [lastObject respondsToSelector:@selector(objectsByEvaluatingSpecifier)])
        groupsToSelect = [newSelection valueForKey:@"objectsByEvaluatingSpecifier"];
    [self selectGroups:groupsToSelect];
}

- (id)clipboard {
    NSScriptClassDescription *containerClassDescription = [NSApp scriptClassDescription];
    return [[NSPropertySpecifier alloc]
          initWithContainerClassDescription: containerClassDescription 
                         containerSpecifier: nil // the application is the null container
                                        key: @"clipboard"];
}

#pragma mark -

static NSSet *groupKeys() {
    static NSSet *groupKeys = nil;
    if (groupKeys == nil)
        groupKeys = [NSSet setWithObjects:@"scriptingGroups", @"staticGroups", @"smartGroups", @"fieldGroups", @"externalFileGroups", @"scriptGroups", @"searchGroups", @"sharedGroups", @"libraryGroups", @"lastImportGroups", @"webGroups", nil];
    return groupKeys;
}

// The following "scriptingValueFor...Specifiers:" methods are in support of scripting.  They allow more flexible range and relative specifiers to be used with the different group keys of a BibDesk.
// The scripting engine does not know about the fact that the "static groups" key is really just a subset of the "groups" key, so script code like "groups from static group 1 to field group 4" don't make sense to it.  But BibDesk does know and can answer such questions itself, with a little work.
// This is copied and modified from Apple's Sketch sample code
- (id)scriptingValueForGroupRangeSpecifier:(NSRangeSpecifier *)rangeSpec {
    NSString *key = [rangeSpec key];
    NSScriptObjectSpecifier *startSpec = [rangeSpec startSpecifier];
    NSScriptObjectSpecifier *endSpec = [rangeSpec endSpecifier];
    NSString *startKey = [startSpec key];
    NSString *endKey = [endSpec key];
    
    if (startSpec == nil && endSpec == nil)
        // We need to have at least one of these...
        return [super scriptingValueForSpecifier:rangeSpec];
    
    if ([startSpec containerSpecifier] == nil && [startKey isEqualToString:key] && [endSpec containerSpecifier] == nil && [endKey isEqualToString:key])
        // Just an regular range of (a type of) groups.  Let the scripting engine handle this.
        return [super scriptingValueForSpecifier:rangeSpec];
    
    if ((startSpec && [groupKeys() containsObject:startKey] == NO) || (endSpec && [groupKeys() containsObject:endKey]) == NO)
        // The start or end key is not a group key.
        return [super scriptingValueForSpecifier:rangeSpec];
    
    NSArray *allGroups = [self scriptingGroups];
    NSUInteger startIndex;
    NSUInteger endIndex;
    id object;
    
    if ([allGroups count] == 0)
        // If there are no groups, there can be no match.  Just return now.
        return @[];
    
    // The strategy here is going to be to find the index of the start and stop object in the full groups array, regardless of what its key is.  Then we can find what we're looking for in that range of the groups key (weeding out objects we don't want, if necessary).
    
    // First find the index of the first start object in the groups array
    if (startSpec) {
        object = [startSpec objectsByEvaluatingWithContainers:self];
        if ([object isKindOfClass:[NSArray class]])
            object = [object firstObject];
        if (object == nil) {
            // Oops.  We could not find the start object.
            if ([startSpec evaluationErrorNumber] == NSNoSpecifierError)
                [rangeSpec setEvaluationErrorNumber:NSInvalidIndexSpecifierError];
            return nil;
        }
        
        startIndex = [allGroups indexOfObjectIdenticalTo:object];
        if (startIndex == NSNotFound) {
            // Oops.  We couldn't find the start object in the groups array.  This should not happen.
            [rangeSpec setEvaluationErrorNumber:NSInternalSpecifierError];
            return nil;
        }
    } else {
        startIndex = 0;
    }
    
    // Now find the index of the last end object in the groups array
    if (endSpec) {
        object = [endSpec objectsByEvaluatingWithContainers:self];
        if ([object isKindOfClass:[NSArray class]])
            object = [object lastObject];
        if (object == nil) {
            // Oops.  We could not find the end object.
            if ([endSpec evaluationErrorNumber] == NSNoSpecifierError)
                [rangeSpec setEvaluationErrorNumber:NSInvalidIndexSpecifierError];
            return nil;
        }
        
        endIndex = [allGroups indexOfObjectIdenticalTo:object];
        if (endIndex == NSNotFound) {
            // Oops.  We couldn't find the end object in the groups array.  This should not happen.
            [rangeSpec setEvaluationErrorNumber:NSInternalSpecifierError];
            return nil;
        }
    } else {
        endIndex = [allGroups count] - 1;
    }
    
    if (endIndex < startIndex) {
        // Accept backwards ranges gracefully
        NSUInteger temp = endIndex;
        endIndex = startIndex;
        startIndex = temp;
    }
    
    // Now startIndex and endIndex specify the end points of the range we want within the groups array.
    
    if ([key isEqual:@"scriptingGroups"] == NO) {
        NSArray *rangeKeyObjects = [self valueForKey:key];
        
        if ([rangeKeyObjects count] == 0)
            // If there are no groups for the key, there can be no match.  Just return now.
            return @[];
        
        // Restrict to the requested group range
        NSUInteger rangeStartIndex = [allGroups indexOfObjectIdenticalTo:[rangeKeyObjects firstObject]];
        NSUInteger rangeEndIndex = [allGroups indexOfObjectIdenticalTo:[rangeKeyObjects lastObject]];
        if (rangeStartIndex == NSNotFound || rangeEndIndex == NSNotFound) {
            // Oops.  We couldn't find the range objects in the groups array.  This should not happen.
            [rangeSpec setEvaluationErrorNumber:NSInternalSpecifierError];
            return nil;
        }
        if (startIndex > rangeEndIndex || endIndex < rangeStartIndex)
            // The requested range does not include any of the requested type of groups.
            return @[];
        startIndex = MAX(startIndex, rangeStartIndex);
        endIndex = MIN(endIndex, rangeEndIndex);
    }
    
    return [allGroups subarrayWithRange:NSMakeRange(startIndex, endIndex + 1 - startIndex)];
}

- (id)scriptingValueForGroupRelativeSpecifier:(NSRelativeSpecifier *)relSpec {
    NSString *key = [relSpec key];
    
    NSScriptObjectSpecifier *baseSpec = [relSpec baseSpecifier];
    NSString *baseKey = [baseSpec key];
    BOOL isBefore = NSRelativeBefore == [relSpec relativePosition];
    NSArray *allGroups = [self scriptingGroups];
    
    if (baseSpec == nil)
        // We need to have one of these...
        return [super scriptingValueForSpecifier:relSpec];
    
    if ([allGroups count] == 0)
        // If there are no groups, there can be no match.  Just return now.
        return nil;
    
    if ([groupKeys() containsObject:baseKey] == NO)
        // The base key is not a group key.
        return [super scriptingValueForSpecifier:relSpec];

    // The strategy here is going to be to find the index of the base object in the full groups array, regardless of what its key is.  Then we can find what we're looking for before or after it.
    
    // First find the index of the first or last base object in the groups array
    // Base specifiers are to be evaluated within the same container as the relative specifier they are the base of.  That's this document.
    id baseObject = [baseSpec objectsByEvaluatingWithContainers:self];
    if ([baseObject isKindOfClass:[NSArray class]])
        baseObject = (isBefore ? [baseObject firstObject] : [baseObject lastObject]);
    if (baseObject == nil) {
        // Oops.  We could not find the base object.
        if ([baseSpec evaluationErrorNumber] != NSNoSpecifierError)
            [relSpec setEvaluationErrorNumber:NSInvalidIndexSpecifierError];
        return nil;
    }
    
    NSInteger baseIndex = [allGroups indexOfObjectIdenticalTo:baseObject];
    if (baseIndex == NSNotFound) {
        // Oops.  We couldn't find the base object in the groups array.  This should not happen.
        [relSpec setEvaluationErrorNumber:NSInternalSpecifierError];
        return nil;
    }
    
    // Now baseIndex specifies the base object for the relative spec in the groups array.
    // We will start either right before or right after and look for an object that matches the type we want.
    // We do this by getting each object and seeing if it actually appears in the real key that we are trying to evaluate in.
    BOOL keyIsGroups = [key isEqual:@"scriptingGroups"];
    NSArray *relKeyObjects = (keyIsGroups ? nil : [self valueForKey:key]);
    NSInteger groupCount = [allGroups count];
    
    for (isBefore ? baseIndex-- : baseIndex++; isBefore ? baseIndex >= 0 : baseIndex < groupCount; isBefore ? baseIndex-- : baseIndex++) {
        id curObj = [allGroups objectAtIndex:baseIndex];
        if (keyIsGroups || [relKeyObjects containsObject:curObj])
            return curObj;
    }
    
    return nil;
}
 
- (id)scriptingValueForSpecifier:(NSScriptObjectSpecifier *)specifier {
    // We want to handle some range and relative specifiers ourselves in order to support such things as "groups from static group 3 to static group 5" or "static groups from groups 7 to groups 10" or "static group before smart group 1".
    // Returning nil from this method will cause the specifier to try to evaluate itself using its default evaluation strategy.
    
    if ([specifier isKindOfClass:[NSRangeSpecifier class]] && [groupKeys() containsObject:[specifier key]])
        return [self scriptingValueForGroupRangeSpecifier:(NSRangeSpecifier *)specifier];
    else if ([specifier isKindOfClass:[NSRelativeSpecifier class]] && [groupKeys() containsObject:[specifier key]])
        return [self scriptingValueForGroupRelativeSpecifier:(NSRelativeSpecifier *)specifier];
    
    return [super scriptingValueForSpecifier:specifier];
}

#pragma mark Commands

- (id)handleExportScriptCommand:(NSScriptCommand *)command {
    NSDictionary *params = [command evaluatedArguments];

    // the 'to' parameters gives the file to save to, either as a path or a url (it seems)
    id fileObj = [params objectForKey:@"to"];
    NSURL *fileURL = nil;
    
    // make sure we get the right thing
    if ([fileObj isKindOfClass:[NSString class]]) {
        fileURL = [NSURL fileURLWithPath:(NSString *)fileObj isDirectory:NO];
        if (fileURL == nil)
            return nil;
    } else if ([fileObj isKindOfClass:[NSURL class]]) {
        fileURL = (NSURL *)fileObj;
    } else if (fileObj && ([fileObj isKindOfClass:[NSPropertySpecifier class]] == NO || [[fileObj key] isEqualToString:@"clipboard"] == NO)) {
        [command setScriptErrorNumber:NSArgumentsWrongScriptError];
        return nil;
    }
    
    // the 'using' parameters gives the template name to use
    id templateStyle = [params objectForKey:@"using"];
    id templateString = [params objectForKey:@"usingText"];
    id templateAttrString = [params objectForKey:@"usingRichText"];
    BDSKTemplate *template = nil;
    // make sure we get something
    if (templateStyle == nil && templateString == nil && templateAttrString == nil) {
        [command setScriptErrorNumber:NSRequiredArgumentsMissingScriptError];
        [command setScriptErrorString:@"One of the 'using' argument needs to be provided."];
        return nil;
    }
    // make sure we get the right thing
    if ([templateStyle isKindOfClass:[BDSKTemplate class]] ) {
        template = templateStyle;
    } else if ([templateStyle isKindOfClass:[NSString class]] ) {
        template = [BDSKTemplate templateForStyle:templateStyle];
    } else if ([templateStyle isKindOfClass:[NSURL class]] ) {
        template = [BDSKTemplate templateWithName:@"" mainPageURL:templateStyle];
    } else if ([templateString isKindOfClass:[NSString class]] ) {
        template = [BDSKTemplate templateWithString:templateString fileType:[fileURL pathExtension] ?: @"txt"];
    } else if ([templateAttrString isKindOfClass:[NSAttributedString class]] ) {
        template = [BDSKTemplate templateWithAttributedString:templateAttrString fileType:[fileURL pathExtension] ?: @"rtf"];
    }
    if (template == nil) {
        [command setScriptErrorNumber:NSArgumentsWrongScriptError];
        return nil;
    }
    
    // the 'for' parameter can select the items to template
    NSArray *obj = [params objectForKey:@"for"];
    NSArray *items = nil;
    if (obj) {
        // evaluate specifiers and ensure we have an array
        items = [command arrayOfEvaluatedObjects:obj];
        if (items == nil || ([items count] && NSNotFound != [items indexOfObjectPassingTest:^BOOL(id anObj, NSUInteger idx, BOOL *stop){ return NO == [anObj isKindOfClass:[BibItem class]] || [anObj owner] != self; }])) {
            // wrong kind of argument
            [command setScriptErrorNumber:NSArgumentsWrongScriptError];
            [command setScriptErrorString:@"The 'for' option needs to be a publication or a list of publications."];
            return nil;
        }
    } else {
        items = [self publications];
    }
    
    // the 'in' parameter can select the items context to template
    obj = [params objectForKey:@"in"];
    NSArray *itemsContext = nil;
    if (obj) {
        itemsContext = [command arrayOfEvaluatedObjects:obj];
        if (itemsContext == nil || ([itemsContext count] && NSNotFound != [itemsContext indexOfObjectPassingTest:^BOOL(id anObj, NSUInteger idx, BOOL *stop){ return NO == [anObj isKindOfClass:[BibItem class]] || [anObj owner] != self; }])) {
            // wrong kind of argument
            [command setScriptErrorNumber:NSArgumentsWrongScriptError];
            [command setScriptErrorString:@"The 'in' option needs to be a list of publications."];
            return nil;
        }
    }
    
    NSString *string = nil;
    NSAttributedString *attrString = nil;
    NSDictionary *docAttributes = nil;
    BDSKTemplateFormat format = [template templateFormat];
    
    if ((format & BDSKTemplateFormatRichText))
        attrString = [BDSKTemplateObjectProxy attributedStringByParsingTemplate:template withObject:self publications:items publicationsContext:itemsContext documentAttributes:&docAttributes];
    else
        string = [BDSKTemplateObjectProxy stringByParsingTemplate:template withObject:self publications:items publicationsContext:itemsContext];
    
    if (string == nil && attrString == nil) {
        [command setScriptErrorNumber:NSInternalScriptError];
        [command setScriptErrorString:@"Could not parse template."];
        return nil;
    }
    
    if (fileURL) {
        NSData *fileData = nil;
        if ((format & BDSKTemplateFormatRTFD)) {
            NSFileWrapper *fileWrapper = [attrString RTFDFileWrapperFromRange:NSMakeRange(0,[attrString length]) documentAttributes:docAttributes];
            [fileWrapper writeToURL:fileURL options:NSFileWrapperWritingAtomic originalContentsURL:nil error:nil];
        } else if ((format & BDSKTemplateFormatRichText)) {
            NSMutableDictionary *mutableAttributes = [NSMutableDictionary dictionaryWithDictionary:docAttributes];
            [mutableAttributes setObject:[template documentType] forKey:NSDocumentTypeDocumentAttribute];
            fileData = [attrString dataFromRange:NSMakeRange(0,[attrString length]) documentAttributes:mutableAttributes error:NULL];
            [fileData writeToURL:fileURL atomically:YES];
        } else {
            [string writeToURL:fileURL atomically:YES encoding:NSUTF8StringEncoding error:NULL];
        }
        
        NSURL *destDirURL = [fileURL URLByDeletingLastPathComponent];
        for (NSURL *accessoryURL in [template accessoryFileURLs])
        [[NSFileManager defaultManager] copyItemAtURL:accessoryURL toURL:[destDirURL URLByAppendingPathComponent:[accessoryURL lastPathComponent] isDirectory:NO] error:NULL];
    } else if (fileObj) {
        NSPasteboard *pboard = [NSPasteboard generalPasteboard];
        [pboard clearContents];
        [pboard writeObjects:@[(id)attrString ?: (id)string]];
    } else {
        NSString *commandName = [[command commandDescription] commandName];
        if ([commandName isEqualToString:@"templated text"] && attrString) {
            string = [attrString string];
            attrString = nil;
        } else if ([commandName isEqualToString:@"templated rich text"] && string) {
            attrString = [[NSAttributedString alloc] initWithString:string];
            string = nil;
        }
    }
    
    return string ? (id)string : (id)[attrString richTextSpecifier];
}

- (id)handleImportScriptCommand:(NSScriptCommand *)command {
    // Either 'from', 'searchTerm', or 'with' determine the item(s) to import
    // The 'from' parameter gives the string or file URL to parse
    // The 'searchTerm' parameter gives the search term to use with an optional 'server' parameter
    // The 'with' parameter gives a URL to attach
    NSDictionary *params = [command evaluatedArguments];
    id source = [params objectForKey:@"from"];
    id searchTerm = [params objectForKey:@"searchTerm"];
    id url = [params objectForKey:@"attach"];
    id wait = [params objectForKey:@"wait"];
    id mergePub = [params objectForKey:@"merge"];
    id overwrite = [params objectForKey:@"overwrite"];
    BOOL synchronous = [wait respondsToSelector:@selector(boolValue)] ? [wait boolValue] : (mergePub == nil);
    BDSKServerInfo *serverInfo = nil;
    
    // make sure we get something valid as input
    if (source == nil && searchTerm == nil && url == nil) {
        [command setScriptErrorNumber:NSRequiredArgumentsMissingScriptError];
        [command setScriptErrorString:@"Either 'from', 'with, or 'for search term' must be specified."];
        return nil;
    }
    
    if ([url isKindOfClass:[NSString class]]) {
        url = [url hasPrefix:@"/"] ? [NSURL fileURLWithPath:url isDirectory:NO] : [NSURL URLWithString:url];
    } else if (url && [url isKindOfClass:[NSURL class]] == NO) {
        [command setScriptErrorNumber:NSArgumentsWrongScriptError];
        return nil;
    }
    
    if ([source isKindOfClass:[NSURL class]]) {
        source = [NSString stringWithContentsOfURL:source guessedEncoding:0];
        if (source == nil) {
            [command setScriptErrorNumber:NSArgumentsWrongScriptError];
            return nil;
        }
    } else if ([source isKindOfClass:[NSString class]]) {
        NSURL *aURL = nil;
        if ([source hasCaseInsensitivePrefix:@"https://"] || [source hasCaseInsensitivePrefix:@"http://"]) {
            aURL = [NSURL URLWithString:source];
            if ([[aURL host] isCaseInsensitiveEqual:@"doi.org"] || [[aURL host] isCaseInsensitiveEqual:@"dx.doi.org"])
                aURL = nil;
        }
        if (aURL)
            source = aURL;
    } else if (source && [source isKindOfClass:[NSArray class]] == NO) {
        [command setScriptErrorNumber:NSArgumentsWrongScriptError];
        return nil;
    }
    
    if (mergePub && ([mergePub isKindOfClass:[BibItem class]] == NO || [mergePub owner] != self)) {
        [command setScriptErrorNumber:NSArgumentsWrongScriptError];
        return nil;
    }
    
    // get the serverInfo if needed
    if (source == nil && searchTerm) {
        id server = [params objectForKey:@"server"];
        // the server can be a scriptingServerInfo dictionary, a .bdsksearch file URL, a x-bdsk-search URL, or a default server name
        if ([server isKindOfClass:[NSDictionary class]] && [server count] == 1 && [server objectForKey:@"name"])
            server = [server objectForKey:@"name"];
        if ([server isKindOfClass:[BDSKServerInfo class]]) {
            serverInfo = server;
        } else if ([server isKindOfClass:[NSDictionary class]]) {
            serverInfo = [BDSKServerInfo newServerInfo:nil withScriptingServerInfo:server];
        } else if ([server isKindOfClass:[NSURL class]]) {
            serverInfo = [[BDSKServerInfo alloc] initWithDictionary:[NSDictionary dictionaryWithContentsOfURL:server error:NULL]];
        } else if ([server isKindOfClass:[NSString class]]) {
            if ([server hasPrefix:@"x-bdsk-search://"]) {
                serverInfo = [[BDSKServerInfo alloc] initWithDictionary:[BDSKSearchGroup dictionaryWithBdsksearchURL:[NSURL URLWithString:server]]];
            } else {
                NSArray *servers = [[BDSKSearchGroupServerManager sharedManager] servers];
                NSUInteger i = [[servers valueForKey:@"name"] indexOfObject:server];
                if (i != NSNotFound)
                    serverInfo = [servers objectAtIndex:i];
            }
        }
        if (server && serverInfo == nil) {
            [command setScriptErrorNumber:NSArgumentsWrongScriptError];
            [command setScriptErrorString:@"Invalid search server data."];
            return nil;
        }
    }
    
    __block BOOL suspended = NO;
    __block NSArray *returnPubs = nil;
    
    // construct the handler to process the pubs when we get them
    void (^importPubs)(NSArray *) = NULL;
    if (mergePub) {
        importPubs = ^(NSArray *result){
            BibItem *pub = [result firstObject];
            if (pub) {
                if (url != nil && (source != nil || searchTerm != nil)) {
                    if ([[NSUserDefaults standardUserDefaults] boolForKey:BDSKUseLocalUrlAndUrlKey]) {
                        [pub setField:[url isFileURL] ? BDSKLocalUrlString : BDSKUrlString toURLValue:url basePath:[self basePath]];
                    } else {
                        [pub addFileForURL:url autoFile:NO runScriptHook:NO];
                    }
                }
                BDSKMergeController *mergeController = [[BDSKMergeController alloc] initWithPublication:mergePub mergedPublication:pub fromDocument:self completionHandler:NULL];
                if ([overwrite unsignedIntValue] == 'no  ' || [mergeController mayOverwrite] == NO) {
                    [mergeController merge];
                } else if ([overwrite unsignedIntValue] == 'yes ') {
                    [mergeController mergeOverwriting];
                } else {
                    [mergeController beginSheetModalForWindow:documentWindow completionHandler:^(NSModalResponse rv){
                        returnPubs = rv == NSModalResponseOK ? @[mergePub] : @[];
                        if (suspended)
                            [command resumeExecutionWithResult:returnPubs];
                    }];
                    return;
                }
                returnPubs = @[mergePub];
            } else {
                returnPubs = @[];
            }
            if (suspended)
                [command resumeExecutionWithResult:returnPubs];
        };
    } else {
        importPubs = ^(NSArray *result){
            if ([result count] > 0) {
                if (url != nil && (source != nil || searchTerm != nil)) {
                    if ([[NSUserDefaults standardUserDefaults] boolForKey:BDSKUseLocalUrlAndUrlKey]) {
                        for (BibItem *pub in result)
                            [pub setField:[url isFileURL] ? BDSKLocalUrlString : BDSKUrlString toURLValue:url basePath:[self basePath]];
                    } else {
                        for (BibItem *pub in result)
                            [pub addFileForURL:url autoFile:NO runScriptHook:NO];
                    }
                }
                [self importPublications:result publicationsToAutoFile:([url isFileURL] ? result : nil) options:BDSKImportAggregate | BDSKImportNoEdit];
            }
            returnPubs = result ?: @[];
            if (suspended)
                [command resumeExecutionWithResult:returnPubs];
        };
    }
    
    // finally get the pubs and process them
    if ([source isKindOfClass:[NSArray class]]) {
        NSMutableArray *tmpPubs = [NSMutableArray array];
        for (BibItem *pub in source)
            // get complex strings with the correct macroResolver
            [tmpPubs addObject:[pub copyWithMacroResolver:[self macroResolver]]];
        importPubs(tmpPubs);
    } else if ([source isKindOfClass:[NSString class]]) {
        if ([BDSKDOIParser canParseString:source])
            [BDSKDOIParser itemsFromString:source owner:self completionHandler:importPubs];
        else
            importPubs([BDSKStringParser itemsFromString:source ofType:BDSKStringTypeUnknown owner:self error:NULL]);
    } else if ([source isKindOfClass:[NSURL class]]) {
        [BDSKWebSearch searchItemsFromURL:source macroResolver:[self macroResolver] completionHandler:importPubs];
    } else if (searchTerm) {
        [BDSKGroupSearch searchUsingSearchTerm:searchTerm serverInfo:serverInfo macroResolver:[self macroResolver] completionHandler:importPubs];
    } else if ([url isFileURL]) {
        importPubs(@[[BibItem itemWithFileURL:url owner:self]]);
    } else if (url) {
        importPubs(@[[BibItem itemWithURL:url title:nil owner:self]]);
    } else {
        returnPubs = @[];
    }
    
    if (synchronous == NO) {
        return nil;
    } else if (returnPubs) {
        return returnPubs;
    } else {
        [command suspendExecution];
        suspended = YES;
        return nil;
    }
}

@end
