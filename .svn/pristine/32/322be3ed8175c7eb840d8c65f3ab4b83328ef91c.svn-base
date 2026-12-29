//
//  BDSKAuthenticationHandler.m
//  BibDesk
//
//  Created by Christiaan Hofman on 09/07/2019.
/*
 This software is Copyright (c) 2019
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

#import "BDSKAuthenticationHandler.h"
#import "BDSKAuthenticationController.h"

#define CHALLENGE_KEY @"challenge"
#define COMPLETIONHANDLER_KEY @"completionHandler"

@implementation BDSKAuthenticationHandler

+ (BDSKAuthenticationHandler *)sharedHandler {
    static BDSKAuthenticationHandler *sharedHandler = nil;
    if (sharedHandler == nil)
        sharedHandler = [[self alloc] init];
    return sharedHandler;
}

- (instancetype)init {
    self = [super init];
    if (self) {
        NSPointerFunctionsOptions options = NSPointerFunctionsStrongMemory | NSPointerFunctionsObjectPersonality;
        controllers = [[NSMapTable alloc] initWithKeyOptions:options valueOptions:options capacity:0];
        queues = [[NSMapTable alloc] initWithKeyOptions:options valueOptions:options capacity:0];
    }
    return self;
}

- (void)enqueueChallenge:(NSURLAuthenticationChallenge *)challenge forWindow:(NSWindow *)window completionHandler:(void (^)(NSURLSessionAuthChallengeDisposition disposition, NSURLCredential *credential))completionHandler {
    id key = window ?: (id)[NSNull null];
    NSMutableArray *queue = [queues objectForKey:key];
    if (queue == nil) {
        queue = [[NSMutableArray alloc] init];
        [queues setObject:queue forKey:key];
    }
    [queue addObject:@{CHALLENGE_KEY:challenge, COMPLETIONHANDLER_KEY:[completionHandler copy]}];
}

- (void)tryNextChallengeForWindow:(NSWindow *)window {
    id key = window ?: (id)[NSNull null];
    NSMutableArray *queue = [queues objectForKey:key];
    if (queue == nil)
        return;
    
    NSDictionary *challengeAndHandler = [queue firstObject];
    [queue removeObjectAtIndex:0];
    if ([queue count] == 0)
        [queues removeObjectForKey:key];
    
    NSURLAuthenticationChallenge *challenge = [challengeAndHandler objectForKey:CHALLENGE_KEY];
    void (^completionHandler)(NSURLSessionAuthChallengeDisposition disposition, NSURLCredential *credential) = [challengeAndHandler objectForKey:COMPLETIONHANDLER_KEY];
    
    NSURLCredential *latestCredential = [[NSURLCredentialStorage sharedCredentialStorage] defaultCredentialForProtectionSpace:[challenge protectionSpace]];
    
    if ([latestCredential hasPassword])
        completionHandler(NSURLSessionAuthChallengeUseCredential, latestCredential);
    else
        [self startAuthentication:challenge window:window completionHandler:completionHandler];
}

- (void)startAuthentication:(NSURLAuthenticationChallenge *)challenge window:(NSWindow *)window completionHandler:(void (^)(NSURLSessionAuthChallengeDisposition disposition, NSURLCredential *credential))completionHandler {
    
    if ([controllers objectForKey:window] != nil) {
        [self enqueueChallenge:challenge forWindow:window completionHandler:completionHandler];
        return;
    }
    
    if ([window attachedSheet] != nil) {
        completionHandler(NSURLSessionAuthChallengePerformDefaultHandling, nil);
        return;
    }
    
    BDSKAuthenticationController *controller = [[BDSKAuthenticationController alloc] init];
    id key = window ?: (id)[NSNull null];
    [controllers setObject:controller forKey:key];
    
    [controller runAuthentication:challenge window:window completionHandler:^(NSURLSessionAuthChallengeDisposition disposition, NSURLCredential *credential){
            [controllers removeObjectForKey:key];
            completionHandler(disposition, credential);
            dispatch_async(dispatch_get_main_queue(), ^{
                [self tryNextChallengeForWindow:window];
            });
        }];
}

@end
