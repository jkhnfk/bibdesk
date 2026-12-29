//
//  BDSKRemoveCommand.m
//  Bibdesk
//
//  Created by Christiaan Hofman on 2/8/08.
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

#import "BDSKRemoveCommand.h"
#import "NSAppleEventDescriptor_BDSKExtensions.h"
#import "NSObject_BDSKExtensions.h"
#import "NSScriptCommand_BDSKExtensions.h"


@implementation BDSKRemoveCommand

- (id)performDefaultImplementation {
    // get the actual objects to remove
    id directParameter = [[self directParameter] objCObjectValue];
    // for "any" type, directParameter is an NSAppleEventDescriptor and evaulatedReceiver is nil
    NSArray *removeObjects = directParameter;
    
    // evaluate object specifiers and ensure an array
    removeObjects = [self arrayOfEvaluatedObjects:removeObjects];
    
    // check whether we have valid objects with a class description
    NSSet *classDescriptions = [NSSet setWithArray:[removeObjects valueForKey:@"scriptClassDescription"]];
    
    if (removeObjects == nil || [classDescriptions containsObject:[NSNull null]]) {
        [self setScriptErrorNumber:NSArgumentsWrongScriptError];
        [self setScriptErrorString:@"Invalid or missing objects to remove"];
    } else if ([classDescriptions count] > 1) {
        [self setScriptErrorNumber:NSArgumentsWrongScriptError];
        [self setScriptErrorString:@"Can only remove objects of the same type"];
    } else if ([removeObjects count]) {
        
        // get the container to remove from
        id containerSpecifier = [[self arguments] objectForKey:@"FromContainer"];
        id removeContainer = nil;
        NSString *removeKey = nil;
        NSScriptClassDescription *containerClassDescription = nil;
        FourCharCode removeType = [[classDescriptions anyObject] appleEventCode];
        
        if (containerSpecifier == nil) {
            // get the container object from the subject of the event when it was not given
            containerSpecifier = [self subjectSpecifier];
            removeContainer = [containerSpecifier objectsByEvaluatingSpecifier];
            // the subject should be a valid container object, not a collection
            if ([removeContainer isKindOfClass:[NSArray class]] == NO) {
                containerClassDescription = [removeContainer scriptClassDescription];
                removeKey = [containerClassDescription keyWithAppleEventCode:removeType];
            }
            
            if (removeKey == nil) {
                removeContainer = nil;
                containerClassDescription = nil;
                // finally, try the container of the objects
                containerSpecifier = [directParameter isKindOfClass:[NSArray class]] ? [directParameter firstObject] : directParameter;
                if ([containerSpecifier respondsToSelector:@selector(containerSpecifier)])
                    containerSpecifier = [containerSpecifier containerSpecifier];
                else
                    containerSpecifier = nil;
            }
        }
        
        if (removeKey == nil && containerSpecifier) {
            if ([containerSpecifier isKindOfClass:[NSPropertySpecifier class]] && [[[containerSpecifier containerClassDescription] toManyRelationshipKeys] containsObject:[containerSpecifier key]]) {
                removeContainer = [[containerSpecifier containerSpecifier] objectsByEvaluatingSpecifier];
                removeKey = [containerSpecifier key];
                containerClassDescription = [removeContainer scriptClassDescription];
            } else {
                removeContainer = [containerSpecifier objectsByEvaluatingSpecifier];
                // make sure this is a valid object, so not something like a range specifier
                if ([removeContainer isKindOfClass:[NSArray class]] == NO) {
                    containerClassDescription = [removeContainer scriptClassDescription];
                    removeKey = [containerClassDescription keyWithAppleEventCode:removeType];
                }
            }
        }
        
        // check if the remove location is valid
        if ([self scriptErrorNumber] == NSNoScriptError) {
            if (removeContainer == nil || removeKey == nil || [[containerClassDescription toManyRelationshipKeys] containsObject:removeKey] == NO) {
                [self setScriptErrorNumber:NSArgumentsWrongScriptError];
                [self setScriptErrorString:@"Could not find container to remove from"];
            } else if ([containerClassDescription hasWritablePropertyForKey:removeKey] == NO ||
                       removeType != [containerClassDescription appleEventCodeForKey:removeKey]) {
                [self setScriptErrorNumber:NSArgumentsWrongScriptError];
                [self setScriptErrorString:@"Invalid container to remove from"];
            } else {
                // remove using KVC, I don't know how to use scripting KVC as I don't know how to get the indexes in general
                [[removeContainer mutableArrayValueForKey:removeKey] removeObjectsInArray:removeObjects];
            }
        }
    }
    return nil;
}

@end
