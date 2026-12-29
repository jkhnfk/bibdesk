//
//  BDSKMacro.m
//  Bibdesk
//
//  Created by Christiaan Hofman on 2/1/07.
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

#import "BDSKMacro.h"
#import "BDSKMacroResolver.h"
#import "BDSKOwnerProtocol.h"
#import "NSObject_BDSKExtensions.h"
#import "NSString_BDSKExtensions.h"
#import "BDSKComplexString.h"
#import "BDSKTypeManager.h"


@implementation BDSKMacro

@synthesize macroResolver, name;
@dynamic value, bibTeXString, external;

+ (BOOL)accessInstanceVariablesDirectly {
	return NO;
}

- (instancetype)initWithName:(NSString *)aName macroResolver:(BDSKMacroResolver *)aMacroResolver {
    self = [super init];
    if (self) {
        name = aName;
        macroResolver = aMacroResolver;
    }
    return self;
}

- (NSScriptObjectSpecifier *) objectSpecifier {
    if ([self name] && macroResolver) {
        id owner = [macroResolver owner];
        NSScriptObjectSpecifier *containerRef = nil;
		NSScriptClassDescription *containerClassDescription = nil;
        if (owner) {
            containerRef = [owner objectSpecifier];
            containerClassDescription = [containerRef keyClassDescription];
        } else {
            containerClassDescription = [NSApp scriptClassDescription];
        }
        return [[NSNameSpecifier alloc] 
			  initWithContainerClassDescription: containerClassDescription 
							 containerSpecifier: containerRef 
											key: @"macros" 
										   name: [self name]];
    } else {
        return nil;
    }
}

- (NSUInteger)hash {
    return [[[self name] lowercaseString] hash] + 31 * [[self macroResolver] hash];
}

- (BOOL)isEqual:(id)other {
    if ([other isMemberOfClass:[self class]] == NO)
        return NO;
    return [[self name] isCaseInsensitiveEqual:[other name]] && 
           [[self macroResolver] isEqual:[other macroResolver]];
}

- (NSString *)description {
    return [NSString stringWithFormat:@"%@: {%@ = %@}, resolver = %@",[super description], [self name], [self value], [self macroResolver]];
}

- (void)setName:(NSString *)newName {
    if ([macroResolver owner] && [[macroResolver owner] isDocument]) {
        if ([newName rangeOfCharacterFromSet:[[BDSKTypeManager sharedManager] invalidFieldNameCharacterSet]].location == NSNotFound) {
            if (name != newName) {
                if ([macroResolver valueOfMacro:name] != nil)
                    [macroResolver changeMacro:name to:newName];
                [[macroResolver undoManager] setActionName:NSLocalizedString(@"AppleScript",@"Undo action name for AppleScript")];
                name = [newName copy];
            }
        } else {
            NSScriptCommand *cmd = [NSScriptCommand currentCommand];
            [cmd setScriptErrorNumber:NSArgumentsWrongScriptError];
        }
    } else {
        NSScriptCommand *cmd = [NSScriptCommand currentCommand];
        [cmd setScriptErrorNumber:NSReceiversCantHandleCommandScriptError];
        [cmd setScriptErrorString:@"Cannot set property of external macro."];
    }
}

- (NSString *)value {
	return [macroResolver valueOfMacro:name];
}

- (void)setValue:(NSString *)newValue {
    if ([macroResolver owner] && [[macroResolver owner] isDocument]) {
        [macroResolver setMacro:name toValue:newValue];
        [[macroResolver undoManager] setActionName:NSLocalizedString(@"AppleScript",@"Undo action name for AppleScript")];
    } else {
        NSScriptCommand *cmd = [NSScriptCommand currentCommand];
        [cmd setScriptErrorNumber:NSReceiversCantHandleCommandScriptError];
        [cmd setScriptErrorString:@"Cannot set property of external macro."];
    }
}

- (NSString *)bibTeXString {
	return [[self value] stringAsBibTeXString];
}

- (void)setBibTeXString:(NSString *)newValue {
    if ([macroResolver owner] && [[macroResolver owner] isDocument]) {
        NSString *value = [NSString stringWithBibTeXString:newValue macroResolver:macroResolver error:NULL];
        if (value) {
            [macroResolver setMacro:name toValue:value];
            [[macroResolver undoManager] setActionName:NSLocalizedString(@"AppleScript",@"Undo action name for AppleScript")];
        } else {
            NSBeep();
        }
    } else {
        NSScriptCommand *cmd = [NSScriptCommand currentCommand];
        [cmd setScriptErrorNumber:NSReceiversCantHandleCommandScriptError];
        [cmd setScriptErrorString:@"Cannot set property of external macro."];
    }
}

- (BOOL)isExternal {
    return [[macroResolver owner] isDocument] == NO;
}

@end
