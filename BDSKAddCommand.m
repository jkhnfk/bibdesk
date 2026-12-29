//
//  BDSKAddCommand.m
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

#import "BDSKAddCommand.h"
#import "NSAppleEventDescriptor_BDSKExtensions.h"
#import "NSURL_BDSKExtensions.h"
#import "NSObject_BDSKExtensions.h"
#import "NSScriptCommand_BDSKExtensions.h"


@implementation BDSKAddCommand

- (id)performDefaultImplementation {
    // get the actual objects to insert
    id directParameter = [self directParameter];
    // for "any" type, directParameter is an NSAppleEventDescriptor and evaulatedReceiver is nil
    NSArray *insertionObjects = [directParameter objCObjectValue];
    
    // evaluate object specifiers and ensure an array
    insertionObjects = [self arrayOfEvaluatedObjects:insertionObjects];
    
    // check whether we have valid objects with a class description
    NSSet *classDescriptions = [NSSet setWithArray:[insertionObjects valueForKey:@"scriptClassDescription"]];
    
    if (insertionObjects == nil || [classDescriptions containsObject:[NSNull null]]) {
        [self setScriptErrorNumber:NSArgumentsWrongScriptError];
        [self setScriptErrorString:@"Invalid or missing objects to add"];
    } else if ([classDescriptions count] > 1) {
        [self setScriptErrorNumber:NSArgumentsWrongScriptError];
        [self setScriptErrorString:@"Can only add objects of a single type"];
    } else if ([insertionObjects count]) {
        
        // get the location to insert
        id locationSpecifier = [[self arguments] objectForKey:@"ToLocation"];
        id insertionContainer = nil;
        NSString *insertionKey = nil;
        NSInteger insertionIndex = -1;
        NSScriptClassDescription *containerClassDescription = nil;
        FourCharCode insertionType = [[classDescriptions anyObject] appleEventCode];
        
        // get it from the subject of the event when it was not given
        if (locationSpecifier == nil)
            locationSpecifier = [self subjectSpecifier];
        
        if ([locationSpecifier isKindOfClass:[NSPositionalSpecifier class]]) {
            [locationSpecifier setInsertionClassDescription:[classDescriptions anyObject]];
            insertionContainer = [locationSpecifier insertionContainer];
            containerClassDescription = [insertionContainer scriptClassDescription];
            insertionKey = [locationSpecifier insertionKey];
            insertionIndex = [locationSpecifier insertionIndex];
        } else if ([locationSpecifier isKindOfClass:[NSPropertySpecifier class]] && [[[locationSpecifier containerClassDescription] toManyRelationshipKeys] containsObject:[locationSpecifier key]]) {
            insertionContainer = [[locationSpecifier containerSpecifier] objectsByEvaluatingSpecifier];
            insertionKey = [locationSpecifier key];
            containerClassDescription = [insertionContainer scriptClassDescription];
        } else if (locationSpecifier) {
            insertionContainer = [locationSpecifier objectsByEvaluatingSpecifier];
            // make sure this is a valid object, so not something like a range specifier
            if ([insertionContainer isKindOfClass:[NSArray class]] == NO) {
                containerClassDescription = [insertionContainer scriptClassDescription];
                insertionKey = [containerClassDescription keyWithAppleEventCode:insertionType];
            }
        }
        
        // check if the insertion location is valid
        if (insertionContainer == nil || insertionKey == nil ||
            [[containerClassDescription toManyRelationshipKeys] containsObject:insertionKey] == NO) {
            [self setScriptErrorNumber:NSArgumentsWrongScriptError];
            [self setScriptErrorString:@"Could not find container to add to"];
            insertionObjects = nil;
        } else if ((insertionIndex == -1 && [containerClassDescription isLocationRequiredToCreateForKey:insertionKey]) ||
                   [containerClassDescription hasWritablePropertyForKey:insertionKey] == NO ||
                   insertionType != [containerClassDescription appleEventCodeForKey:insertionKey]) {
            [self setScriptErrorNumber:NSArgumentsWrongScriptError];
            [self setScriptErrorString:@"Invalid container to add to"];
        } else {
            // insert using scripting KVC
            if (insertionIndex >= 0) {
                for (id obj in [insertionObjects reverseObjectEnumerator])
                    [insertionContainer insertValue:obj atIndex:insertionIndex inPropertyWithKey:insertionKey];
            } else {
                for (id obj in insertionObjects)
                    [insertionContainer insertValue:obj inPropertyWithKey:insertionKey];
            }
        }
    }
    return nil;
}

@end
