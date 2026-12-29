//
//  BDSKGroup+Scripting.m
//  Bibdesk
//
//  Created by Christiaan Hofman on 2/5/08.
/*
 This software is Copyright (c) 2008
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

#import "BDSKGroup+Scripting.h"
#import "BibDocument.h"
#import "BibDocument+Scripting.h"
#import "BibDocument_Groups.h"
#import "BDSKGroupsArray.h"
#import "BDSKPublicationsArray.h"
#import "BDSKMacro.h"
#import "BDSKMacroResolver.h"
#import "BDSKMacroResolver+Scripting.h"
#import "BibItem.h"
#import "BibItem+Scripting.h"
#import "BibAuthor.h"
#import "BibAuthor+Scripting.h"
#import "BDSKCondition+Scripting.h"
#import "NSString_BDSKExtensions.h"
#import "NSObject_BDSKExtensions.h"
#import "BDSKServerInfo.h"
#import "BDSKServerInfo+Scripting.h"
#import "BDSKCondition.h"
#import "BDSKFilter.h"
#import "NSWorkspace_BDSKExtensions.h"
#import "BDSKTemplate.h"
#import "BDSKTemplateObjectProxy.h"
#import "NSAttributedString+Scripting.h"
#import "NSScriptCommand_BDSKExtensions.h"


@implementation BDSKGroup (Scripting)

+ (BOOL)accessInstanceVariablesDirectly {
	return NO;
}

- (NSScriptObjectSpecifier *)objectSpecifier {
    BibDocument *doc = (BibDocument *)[self document];
    NSScriptObjectSpecifier *containerRef = [doc objectSpecifier];
    return [[NSUniqueIDSpecifier alloc] initWithContainerClassDescription:[containerRef keyClassDescription] containerSpecifier:containerRef key:@"scriptingGroups" uniqueID:[self uniqueID]];
}

- (id)newScriptingObjectOfClass:(Class)class forValueForKey:(NSString *)key withContentsValue:(id)contentsValue properties:(NSDictionary *)properties {
    if ([class isSubclassOfClass:[BibItem class]])
        // external groups do not accept new scriptable items, so the owner for the new item should always be the document
        return [[self document] newScriptingObjectOfClass:class forValueForKey:key withContentsValue:contentsValue properties:properties];
    return [super newScriptingObjectOfClass:class forValueForKey:key withContentsValue:contentsValue properties:properties];
}

- (id)copyScriptingValue:(id)value forKey:(NSString *)key withProperties:(NSDictionary *)properties {
    if ([key isEqualToString:@"scriptingPublications"])
        // external groups do not accept new scriptable items, so the owner for the copied item should always be the document
        return [[self document] copyScriptingValue:value forKey:key withProperties:properties];
    return [super copyScriptingValue:value forKey:key withProperties:properties];
}

- (id)valueInScriptingPublicationsWithUniqueID:(NSString *)aUniqueID {
	NSURL *identifierURL = [NSURL URLWithString:aUniqueID];
    id pub = nil;
    if (identifierURL) {
        pub = [[document publications] itemForIdentifierURL:identifierURL];
        if ([self containsItem:pub] == NO)
            pub = nil;
    }
    return pub;
}

- (NSArray *)scriptingPublications {
    return [self publications];
}

- (NSArray *)authors {
    return [BibAuthor authorsInPublications:[self scriptingPublications]];
}

- (BibAuthor *)valueInAuthorsWithName:(NSString *)aName {
    return [BibAuthor authorWithName:aName inPublications:[self scriptingPublications]];
}

- (NSArray *)editors {
    return [BibAuthor editorsInPublications:[self scriptingPublications]];
}

- (BibAuthor *)valueInEditorsWithName:(NSString *)aName {
    return [BibAuthor editorWithName:aName inPublications:[self scriptingPublications]];
}

- (NSArray *)macros {
    return [[self macroResolver] macros];
}

- (BDSKMacro *)valueInMacrosWithName:(NSString *)aName {
    return [[self macroResolver] valueInMacrosWithName:aName];
}

- (NSString *)scriptingName {
    return [self displayName];
}

- (BOOL)isExternal {
    return ([self groupType] & BDSKExternalGroupType) != 0;
}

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
    
    id<BDSKOwner> owner = [self isExternal] ? (id<BDSKOwner>)self : [self document];
    
    // the 'for' parameter can select the items to template
    NSArray *obj = [params objectForKey:@"for"];
    NSArray *items = nil;
    if (obj) {
        items = [command arrayOfEvaluatedObjects:obj];
        if (items == nil || ([items count] && NSNotFound != [items indexOfObjectPassingTest:^BOOL(id anObj, NSUInteger idx, BOOL *stop){ return NO == [anObj isKindOfClass:[BibItem class]] || [anObj owner] != owner; }])) {
            // wrong kind of argument
            [command setScriptErrorNumber:NSArgumentsWrongScriptError];
            [command setScriptErrorString:@"The 'for' option needs to be a publication or a list of publications."];
            return nil;
        }
    } else {
        items = [self scriptingPublications];
    }
    
    // the 'in' parameter can select the items context to template
    obj = [params objectForKey:@"in"];
    NSArray *itemsContext = nil;
    if (obj) {
        itemsContext = [command arrayOfEvaluatedObjects:obj];
        if (itemsContext == nil || ([itemsContext count] && NSNotFound != [itemsContext indexOfObjectPassingTest:^BOOL(id anObj, NSUInteger idx, BOOL *stop){ return NO == [anObj isKindOfClass:[BibItem class]] || [anObj owner] != owner; }])) {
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
        attrString = [BDSKTemplateObjectProxy attributedStringByParsingTemplate:template withObject:owner publications:items publicationsContext:itemsContext documentAttributes:&docAttributes];
    else
        string = [BDSKTemplateObjectProxy stringByParsingTemplate:template withObject:owner publications:items publicationsContext:itemsContext];
    
    if (string == nil && attrString == nil) {
        [command setScriptErrorNumber:NSInternalScriptError];
        [command setScriptErrorString:@"Could not parse template."];
        return nil;
    }
    
    if (fileURL) {
        NSData *fileData = nil;
        if ((format & BDSKTemplateFormatRTFD)) {
            NSFileWrapper *fileWrapper = [attrString RTFDFileWrapperFromRange:NSMakeRange(0,[attrString length]) documentAttributes:docAttributes];
            [fileWrapper writeToURL:fileURL options:NSFileWrapperWritingAtomic originalContentsURL:nil error:NULL];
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
    }
    
    return string ? (id)string : (id)[attrString richTextSpecifier];
}

@end

#pragma mark -

@implementation BDSKLibraryGroup (Scripting)

- (NSScriptObjectSpecifier *)objectSpecifier {
    BibDocument *doc = (BibDocument *)[self document];
    NSScriptObjectSpecifier *containerRef = [doc objectSpecifier];
    return [[NSUniqueIDSpecifier alloc] initWithContainerClassDescription:[containerRef keyClassDescription] containerSpecifier:containerRef key:@"libraryGroups" uniqueID:[self uniqueID]];
}

- (NSArray *)scriptingPublications {
    return [[self document] scriptingPublications];
}

- (void)insertObject:(BibItem *)pub inScriptingPublicationsAtIndex:(NSUInteger)idx {
    [[self document] insertObject:pub inScriptingPublicationsAtIndex:idx];
}

- (void)removeObjectFromScriptingPublicationsAtIndex:(NSUInteger)idx {
    [[self document] removeObjectFromScriptingPublicationsAtIndex:idx];
}

@end

#pragma mark -

@implementation BDSKMutableGroup (Scripting)

- (void)setScriptingName:(NSString *)newName {
    [self setName:newName];
    [[self undoManager] setActionName:NSLocalizedString(@"AppleScript",@"Undo action name for AppleScript")];
}

@end

#pragma mark -

@implementation BDSKStaticGroup (Scripting)

- (NSScriptObjectSpecifier *)objectSpecifier {
    BibDocument *doc = (BibDocument *)[self document];
    NSScriptObjectSpecifier *containerRef = [doc objectSpecifier];
    return [[NSUniqueIDSpecifier alloc] initWithContainerClassDescription:[containerRef keyClassDescription] containerSpecifier:containerRef key:@"staticGroups" uniqueID:[self uniqueID]];
}

- (NSArray *)scriptingPublications {
    return [self publications];
}

- (void)insertObject:(BibItem *)pub inScriptingPublicationsAtIndex:(NSUInteger)idx {
    if ([pub owner] == nil)
        [[self document] addPublication:pub];
	if ([[pub owner] isEqual:[self document]] == NO) {
        NSScriptCommand *cmd = [NSScriptCommand currentCommand];
        [cmd setScriptErrorNumber:NSReceiversCantHandleCommandScriptError];
        [cmd setScriptErrorString:@"Cannot add publication from another document or external group, use duplicate."];
    } else if ([self containsItem:pub] == NO) {
        [self addPublication:pub];
        [[[self document] undoManager] setActionName:NSLocalizedString(@"AppleScript",@"Undo action name for AppleScript")];
    }
}

- (void)removeObjectFromScriptingPublicationsAtIndex:(NSUInteger)idx {
    [self removePublication:[publications objectAtIndex:idx]];
    [[self undoManager] setActionName:NSLocalizedString(@"AppleScript",@"Undo action name for AppleScript")];
}

@end

#pragma mark -

@implementation BDSKLastImportGroup (Scripting)

- (NSScriptObjectSpecifier *)objectSpecifier {
    BibDocument *doc = (BibDocument *)[self document];
    NSScriptObjectSpecifier *containerRef = [doc objectSpecifier];
    return [[NSUniqueIDSpecifier alloc] initWithContainerClassDescription:[containerRef keyClassDescription] containerSpecifier:containerRef key:@"lastImportGroups" uniqueID:[self uniqueID]];
}

- (void)insertObject:(BibItem *)pub inScriptingPublicationsAtIndex:(NSUInteger)idx {
    NSScriptCommand *cmd = [NSScriptCommand currentCommand];
    [cmd setScriptErrorNumber:NSReceiversCantHandleCommandScriptError];
    [cmd setScriptErrorString:@"Cannot modify publications of last import group."];
}

- (void)removeObjectFromScriptingPublicationsAtIndex:(NSUInteger)idx {
    NSScriptCommand *cmd = [NSScriptCommand currentCommand];
    [cmd setScriptErrorNumber:NSReceiversCantHandleCommandScriptError];
    [cmd setScriptErrorString:@"Cannot modify publications of last import group."];
}

- (void)setScriptingName:(NSString *)newName {
    NSScriptCommand *cmd = [NSScriptCommand currentCommand];
    [cmd setScriptErrorNumber:NSReceiversCantHandleCommandScriptError];
    [cmd setScriptErrorString:@"Cannot set property of group."];
}

@end

#pragma mark -

@implementation BDSKSmartGroup (Scripting)

- (NSScriptObjectSpecifier *)objectSpecifier {
    BibDocument *doc = (BibDocument *)[self document];
    NSScriptObjectSpecifier *containerRef = [doc objectSpecifier];
    return [[NSUniqueIDSpecifier alloc] initWithContainerClassDescription:[containerRef keyClassDescription] containerSpecifier:containerRef key:@"smartGroups" uniqueID:[self uniqueID]];
}

- (id)newScriptingObjectOfClass:(Class)class forValueForKey:(NSString *)key withContentsValue:(id)contentsValue properties:(NSDictionary *)properties {
    if ([class isSubclassOfClass:[BDSKCondition class]])
        return [[BDSKCondition alloc] initWithScriptingProperties:properties];
    return [super newScriptingObjectOfClass:class forValueForKey:key withContentsValue:contentsValue properties:properties];
}

- (NSArray *)conditions {
    return [[self filter] conditions];
}

- (void)insertObject:(BDSKCondition *)condition inConditionsAtIndex:(NSUInteger)idx {
	if ([condition group]) {
        NSScriptCommand *cmd = [NSScriptCommand currentCommand];
        [cmd setScriptErrorNumber:NSReceiversCantHandleCommandScriptError];
        [cmd setScriptErrorString:@"Cannot add condition from another smart group, use make or duplicate."];
	} else {
        NSMutableArray *conditions = [[[self filter] conditions] mutableCopy];
        [conditions insertObject:condition atIndex:idx];
        [[self filter] setConditions:conditions];
        [[[self document] undoManager] setActionName:NSLocalizedString(@"AppleScript",@"Undo action name for AppleScript")];
    }
}

- (void)removeObjectFromConditionsAtIndex:(NSUInteger)idx {
	NSMutableArray *conditions = [[[self filter] conditions] mutableCopy];
    [conditions removeObjectAtIndex:idx];
    [[self filter] setConditions:conditions];
    [[[self document] undoManager] setActionName:NSLocalizedString(@"AppleScript",@"Undo action name for AppleScript")];
}

- (BOOL)satisfyAll {
    return [[self filter] conjunction] == BDSKConjunctionAnd;
}

- (void)setSatisfyAll:(BOOL)flag {
    return [[self filter] setConjunction:flag ? BDSKConjunctionAnd : BDSKConjunctionOr];
}

@end

#pragma mark -

@implementation BDSKCategoryGroup (Scripting)

- (NSScriptObjectSpecifier *)objectSpecifier {
    BibDocument *doc = (BibDocument *)[self document];
    NSScriptObjectSpecifier *containerRef = [doc objectSpecifier];
    return [[NSUniqueIDSpecifier alloc] initWithContainerClassDescription:[containerRef keyClassDescription] containerSpecifier:containerRef key:@"fieldGroups" uniqueID:[self uniqueID]];
}

- (void)insertObject:(BibItem *)pub inScriptingPublicationsAtIndex:(NSUInteger)idx {
    if ([pub owner] == nil)
        [[self document] addPublication:pub];
	if ([[pub owner] isEqual:[self document]] == NO) {
        NSScriptCommand *cmd = [NSScriptCommand currentCommand];
        [cmd setScriptErrorNumber:NSReceiversCantHandleCommandScriptError];
        [cmd setScriptErrorString:@"Cannot add publication from another document or external group, use duplicate."];
    } else if ([self containsItem:pub] == NO) {
        [[self document] addPublications:@[pub] toGroup:self];
        [[[self document] undoManager] setActionName:NSLocalizedString(@"AppleScript",@"Undo action name for AppleScript")];
    }
}

- (void)removeObjectFromScriptingPublicationsAtIndex:(NSUInteger)idx {
    [[self document] removePublications:[[self scriptingPublications] subarrayWithRange:NSMakeRange(idx, 1)] fromGroups:@[self]];
    [[[self document] undoManager] setActionName:NSLocalizedString(@"AppleScript",@"Undo action name for AppleScript")];
}

@end

#pragma mark -

@implementation BDSKExternalGroup (Scripting)

- (NSArray *)scriptingPublications {
    [self wantsPublicationsImmediately:YES];
    return [self publications];
}

- (id)valueInScriptingPublicationsWithUniqueID:(NSString *)aUniqueID {
	NSURL *identifierURL = [NSURL URLWithString:aUniqueID];
    return identifierURL ? [[self publications] itemForIdentifierURL:identifierURL] : nil;
}

@end

#pragma mark -

@implementation BDSKMutableExternalGroup (Scripting)

- (void)setScriptingName:(NSString *)newName {
    [self setName:newName];
    [[self undoManager] setActionName:NSLocalizedString(@"AppleScript",@"Undo action name for AppleScript")];
}

@end

#pragma mark -

@implementation BDSKURLGroup (Scripting)

- (NSScriptObjectSpecifier *)objectSpecifier {
    BibDocument *doc = (BibDocument *)[self document];
    NSScriptObjectSpecifier *containerRef = [doc objectSpecifier];
    return [[NSUniqueIDSpecifier alloc] initWithContainerClassDescription:[containerRef keyClassDescription] containerSpecifier:containerRef key:@"externalFileGroups" uniqueID:[self uniqueID]];
}

- (NSString *)URLString {
    return [[self URL] absoluteString];
}

- (void)setURLString:(NSString *)newURLString {
    [self setURL:[NSURL URLWithString:newURLString]];
	[[self undoManager] setActionName:NSLocalizedString(@"AppleScript",@"Undo action name for AppleScript")];
}

- (NSURL *)scriptingFileURL {
    NSURL *theURL = [self URL];
    return [theURL isFileURL] ? theURL : nil;
}

- (void)setScriptingFileURL:(NSURL *)newURL {
    [self setURL:newURL];
	[[self undoManager] setActionName:NSLocalizedString(@"AppleScript",@"Undo action name for AppleScript")];
}

@end

#pragma mark -

@implementation BDSKScriptGroup (Scripting)

- (NSScriptObjectSpecifier *)objectSpecifier {
    BibDocument *doc = (BibDocument *)[self document];
    NSScriptObjectSpecifier *containerRef = [doc objectSpecifier];
    return [[NSUniqueIDSpecifier alloc] initWithContainerClassDescription:[containerRef keyClassDescription] containerSpecifier:containerRef key:@"scriptGroups" uniqueID:[self uniqueID]];
}

- (NSURL *)scriptURL {
    return [NSURL fileURLWithPath:[self scriptPath] isDirectory:NO];
}

- (void)setScriptURL:(NSURL *)newScriptURL {
    [self setScriptPath:[newScriptURL path]];
    [self setScriptType:[[NSWorkspace sharedWorkspace] isAppleScriptFileAtPath:[newScriptURL path]] ? BDSKAppleScriptType : BDSKShellScriptType];
	[[self undoManager] setActionName:NSLocalizedString(@"AppleScript",@"Undo action name for AppleScript")];
}

- (NSString *)scriptingScriptArguments {
    NSString *arguments = [self scriptArguments];
    return arguments ?: @"";
}

- (void)setScriptingScriptArguments:(NSString *)newArguments {
    [self setScriptArguments:newArguments];
	[[self undoManager] setActionName:NSLocalizedString(@"AppleScript",@"Undo action name for AppleScript")];
}

@end

#pragma mark -

@implementation BDSKSearchGroup (Scripting)

- (NSScriptObjectSpecifier *)objectSpecifier {
    BibDocument *doc = (BibDocument *)[self document];
    NSScriptObjectSpecifier *containerRef = [doc objectSpecifier];
    return [[NSUniqueIDSpecifier alloc] initWithContainerClassDescription:[containerRef keyClassDescription] containerSpecifier:containerRef key:@"searchGroups" uniqueID:[self uniqueID]];
}

- (NSString *)scriptingSearchTerm {
    return [self searchTerm];
}

- (void)setScriptingSearchTerm:(NSString *)newSearchTerm {
    [self setSearchTerm:newSearchTerm];
}

- (NSString *)scriptingServerType {
    return [self type];
}

- (NSDictionary *)scriptingServerInfo {
    return [[self serverInfo] scriptingServerInfo];
}

- (void)setScriptingServerInfo:(NSDictionary *)info {
    BDSKServerInfo *serverInfo = [BDSKServerInfo newServerInfo:[self serverInfo] withScriptingServerInfo:info];
    if (serverInfo != nil && [NSString isEmptyString:[serverInfo name]] == NO) {
        [self setServerInfo:serverInfo];
    } else {
        NSScriptCommand *cmd = [NSScriptCommand currentCommand];
        [cmd setScriptErrorNumber:NSReceiversCantHandleCommandScriptError];
        [cmd setScriptErrorString:@"Invalid server info."];
    }
}

- (NSString *)scriptingServerName {
    return [[self serverInfo] name];
}

- (NSString *)scriptingURL {
    return [[[self serverInfo] URLValue] absoluteString];
}

@end

#pragma mark -

@implementation BDSKSharedGroup (Scripting)

- (NSScriptObjectSpecifier *)objectSpecifier {
    BibDocument *doc = (BibDocument *)[self document];
    NSScriptObjectSpecifier *containerRef = [doc objectSpecifier];
    return [[NSUniqueIDSpecifier alloc] initWithContainerClassDescription:[containerRef keyClassDescription] containerSpecifier:containerRef key:@"sharedGroups" uniqueID:[self uniqueID]];
}

@end

#pragma mark -

@implementation BDSKWebGroup (Scripting)

- (NSScriptObjectSpecifier *)objectSpecifier {
    BibDocument *doc = (BibDocument *)[self document];
    NSScriptObjectSpecifier *containerRef = [doc objectSpecifier];
    return [[NSUniqueIDSpecifier alloc] initWithContainerClassDescription:[containerRef keyClassDescription] containerSpecifier:containerRef key:@"webGroups" uniqueID:[self uniqueID]];
}

- (NSString *)URLString {
    return [[self URL] absoluteString] ?: @"";
}

- (void)setURLString:(NSString *)newURLString {
    if (newURLString)
        [self setURL:[NSURL URLWithString:newURLString]];
}

@end
