//
//  BDSKField.m
//  BibDesk
//
//  Created by Christiaan Hofman on 27/11/04.
/*
 This software is Copyright (c) 2004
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

#import "BDSKField.h"
#import "BDSKOwnerProtocol.h"
#import "BDSKTypeManager.h"
#import "BibItem.h"
#import "BibAuthor.h"
#import "NSString_BDSKExtensions.h"
#import "BDSKComplexString.h"

/* cmh
A wrapper object around the fields to access them in AppleScript. 
*/
@implementation BDSKField

@synthesize publication=bibItem, name;
@dynamic value, bibTeXString, integerValue, URLStringValue, fileURLValue, relativePathValue, inherited, scriptingAuthors, scriptingPublications;

+ (BOOL)accessInstanceVariablesDirectly {
	return NO;
}

- (instancetype)initWithName:(NSString *)newName bibItem:(BibItem *)newBibItem {
    self = [super init];
    if (self) {
        name = newName;
        bibItem = newBibItem;
    }
    return self;
}

- (NSScriptObjectSpecifier *) objectSpecifier {
    if ([self name] && bibItem) {
        NSScriptObjectSpecifier *containerRef = [bibItem objectSpecifier];
        return [[NSNameSpecifier alloc] 
			  initWithContainerClassDescription: [containerRef keyClassDescription] 
							 containerSpecifier: containerRef 
											key: @"bibFields" 
										   name: [self name]];
    } else {
        return nil;
    }
}

- (NSString *)description {
    return [NSString stringWithFormat:@"%@: {%@ = %@}",[self class], [self name], [self value]];
}

- (NSString *)value {
    return [bibItem valueOfField:name inherit:[name isIntegerField] == NO && [name isNoteField] == NO] ?: @"";
}

- (void)setValue:(NSString *)newValue {
    if ([[bibItem owner] isDocument]) {
        [bibItem setField:name toValue:newValue];
        [[bibItem undoManager] setActionName:NSLocalizedString(@"AppleScript",@"Undo action name for AppleScript")];
    } else {
        NSScriptCommand *cmd = [NSScriptCommand currentCommand];
        [cmd setScriptErrorNumber:NSReceiversCantHandleCommandScriptError];
        [cmd setScriptErrorString:@"Cannot set property of external publication."];
    }
}

- (NSString *)bibTeXString {
    return [[self value] stringAsBibTeXString];
}

- (void)setBibTeXString:(NSString *)newValue {
    if ([[bibItem owner] isDocument]) {
        NSString *value = [NSString stringWithBibTeXString:newValue macroResolver:[bibItem macroResolver] error:NULL];
        if (value) {
            [bibItem setField:name toValue:value];
            [[bibItem undoManager] setActionName:NSLocalizedString(@"AppleScript",@"Undo action name for AppleScript")];
        } else {
            NSBeep();
        }
    } else {
        NSScriptCommand *cmd = [NSScriptCommand currentCommand];
        [cmd setScriptErrorNumber:NSReceiversCantHandleCommandScriptError];
        [cmd setScriptErrorString:@"Cannot set property of external publication."];
    }
}

- (NSInteger)integerValue {
    return [bibItem integerValueOfField:name];
}

- (void)setIntegerValue:(NSInteger)newValue {
    if ([[bibItem owner] isDocument] == NO) {
        NSScriptCommand *cmd = [NSScriptCommand currentCommand];
        [cmd setScriptErrorNumber:NSReceiversCantHandleCommandScriptError];
        [cmd setScriptErrorString:@"Cannot set property of external publication."];
    } else if ([name isBooleanField]) {
        [bibItem setField:name toBoolValue:newValue];
        [[bibItem undoManager] setActionName:NSLocalizedString(@"AppleScript",@"Undo action name for AppleScript")];
    } else if ([name isTriStateField]) {
        [bibItem setField:name toTriStateValue:newValue];
        [[bibItem undoManager] setActionName:NSLocalizedString(@"AppleScript",@"Undo action name for AppleScript")];
    } else if ([name isRatingField]) {
        [bibItem setField:name toRatingValue:newValue];
        [[bibItem undoManager] setActionName:NSLocalizedString(@"AppleScript",@"Undo action name for AppleScript")];
    } else {
        NSScriptCommand *cmd = [NSScriptCommand currentCommand];
        [cmd setScriptErrorNumber:NSArgumentsWrongScriptError];
    }
}

- (NSString *)URLStringValue {
    return [name isURLField] ? [[bibItem URLForField:name] absoluteString] : nil;
}

- (void)setURLStringValue:(NSString *)newValue {
    if ([[bibItem owner] isDocument] == NO) {
        NSScriptCommand *cmd = [NSScriptCommand currentCommand];
        [cmd setScriptErrorNumber:NSReceiversCantHandleCommandScriptError];
        [cmd setScriptErrorString:@"Cannot set property of external publication."];
    } else if ([name isURLField]) {
        [bibItem setField:name toURLValue:[NSURL URLWithString:newValue]];
        [[bibItem undoManager] setActionName:NSLocalizedString(@"AppleScript",@"Undo action name for AppleScript")];
    } else {
        NSScriptCommand *cmd = [NSScriptCommand currentCommand];
        [cmd setScriptErrorNumber:NSArgumentsWrongScriptError];
    }
}

- (NSURL *)fileURLValue {
    return [name isLocalFileField] ? [bibItem localFileURLForField:name] : nil;
}

- (void)setFileURLValue:(NSURL *)newValue {
    if ([[bibItem owner] isDocument] == NO) {
        NSScriptCommand *cmd = [NSScriptCommand currentCommand];
        [cmd setScriptErrorNumber:NSReceiversCantHandleCommandScriptError];
        [cmd setScriptErrorString:@"Cannot set property of external publication."];
    } else if ([name isLocalFileField]) {
        [bibItem setField:name toURLValue:newValue];
        [[bibItem undoManager] setActionName:NSLocalizedString(@"AppleScript",@"Undo action name for AppleScript")];
    } else {
        NSScriptCommand *cmd = [NSScriptCommand currentCommand];
        [cmd setScriptErrorNumber:NSArgumentsWrongScriptError];
    }
}

- (NSString *)relativePathValue {
    NSString *basePath = [[bibItem owner] basePath];
    NSString *path = [[self fileURLValue] path];
    return path && basePath ? [path relativePathFromPath:basePath] : nil;
}

- (void)setRelativePathValue:(NSString *)newValue {
    if ([[bibItem owner] isDocument] == NO) {
        NSScriptCommand *cmd = [NSScriptCommand currentCommand];
        [cmd setScriptErrorNumber:NSReceiversCantHandleCommandScriptError];
        [cmd setScriptErrorString:@"Cannot set property of external publication."];
    } else if ([name isLocalFileField]) {
        [bibItem setField:name toValue:newValue];
        [[bibItem undoManager] setActionName:NSLocalizedString(@"AppleScript",@"Undo action name for AppleScript")];
    } else {
        NSScriptCommand *cmd = [NSScriptCommand currentCommand];
        [cmd setScriptErrorNumber:NSArgumentsWrongScriptError];
    }
}

- (BOOL)isInherited {
	return [[bibItem valueOfField:name] isInherited];
}

- (NSArray *)scriptingAuthors {
    return [name isPersonField] ? [bibItem peopleArrayForField:name] : nil;
}

- (BibAuthor *)valueInScriptingAuthorsWithName:(NSString *)aName {
    if ([name isPersonField] == NO)
        return nil;
    
    // create a new author so we can use BibAuthor's isEqual: method for comparison
    // instead of trying to do string comparisons
    BibAuthor *newAuth = [BibAuthor authorWithName:aName];
    
    for (BibAuthor *auth in [bibItem peopleArrayForField:name]) {
        if ([auth isEqual:newAuth])
            return auth;
    }
    return nil;
}

- (NSArray *)scriptingPublications {
    return [name isCitationField] ? [bibItem citationValueOfField:name] : nil;
}

@end
