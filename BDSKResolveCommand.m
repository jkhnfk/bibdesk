//
//  BDSKResolveCommand.m
//  BibDesk
//
//  Created by Christiaan on 09/10/2018.
/*
 This software is Copyright (c) 2018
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

#import "BDSKResolveCommand.h"
#import "NSString_BDSKExtensions.h"
#import "NSScriptCommand_BDSKExtensions.h"

@implementation BDSKResolveCommand

- (id)performDefaultImplementation  {
    NSDictionary *args = [self evaluatedArguments];
    NSString *pathOrURL = [self directParameter];
    NSURL *baseURL = [args objectForKey:@"to"];
    if ([pathOrURL isKindOfClass:[NSScriptObjectSpecifier class]])
        pathOrURL = [self evaluatedReceivers];
    if ([pathOrURL isKindOfClass:[NSString class]] == NO || (baseURL && [baseURL isKindOfClass:[NSURL class]] == NO)) {
        [self setScriptErrorNumber:NSArgumentsWrongScriptError];
        return nil;
    }
    if ([pathOrURL hasPrefix:@"~"])
        return  [NSURL fileURLWithPath:[pathOrURL stringByExpandingTildeInPath] isDirectory:NO];
    if ([pathOrURL hasCaseInsensitivePrefix:@"file://"])
        return [NSURL URLWithString:pathOrURL];
    if ([pathOrURL isAbsolutePath])
        return  [NSURL fileURLWithPath:pathOrURL isDirectory:NO];
    if (baseURL == nil) {
        id subject = [[self subjectSpecifier] objectsByEvaluatingSpecifier];
        if ([subject isKindOfClass:[NSDocument class]])
            baseURL = [subject fileURL];
        if (baseURL == nil) {
            [self setScriptErrorNumber:NSRequiredArgumentsMissingScriptError];
            return nil;
        }
    }
    BOOL isDir = YES;
    baseURL = [baseURL URLByStandardizingPath];
    if ([[NSFileManager defaultManager] fileExistsAtPath:[baseURL path] isDirectory:&isDir] && isDir == NO)
        baseURL = [baseURL URLByDeletingLastPathComponent];
    return [[baseURL URLByAppendingPathComponent:pathOrURL] URLByStandardizingPath];
}

@end

#pragma mark -

@implementation BDSKFileURLCommand

- (id)performDefaultImplementation  {
    NSDictionary *args = [self evaluatedArguments];
    NSURL *fileURL = [args objectForKey:@"of"];
    if ([fileURL isKindOfClass:[NSURL class]] == NO) {
        [self setScriptErrorNumber:NSArgumentsWrongScriptError];
        return nil;
    }
    return [fileURL absoluteString];
}

@end

#pragma mark -

@implementation BDSKRelativePathCommand

- (id)performDefaultImplementation  {
    NSDictionary *args = [self evaluatedArguments];
    NSURL *fileURL = [args objectForKey:@"of"];
    NSURL *baseURL = [args objectForKey:@"to"];
    if ([fileURL isKindOfClass:[NSURL class]] == NO || [baseURL isKindOfClass:[NSURL class]] == NO) {
        [self setScriptErrorNumber:NSArgumentsWrongScriptError];
        return nil;
    }
    BOOL isDir = YES;
    baseURL = [baseURL URLByStandardizingPath];
    if ([[NSFileManager defaultManager] fileExistsAtPath:[baseURL path] isDirectory:&isDir] && isDir == NO)
        baseURL = [baseURL URLByDeletingLastPathComponent];
    return [[fileURL path] relativePathFromPath:[baseURL path]];
}

@end
