//
//  BDSKAsyncObject.m
//  Bibdesk
//
//  Created by Adam Maxwell on 04/24/06.
/*
 This software is Copyright (c) 2006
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

#import "BDSKAsyncObject.h"

@interface BDSKAsyncObject ()
- (void)runLocalThread;
- (void)stopRunning;
@end

@implementation BDSKAsyncObject

@dynamic shouldKeepRunning;

- (instancetype)init
{
    self = [super init];
    if (self) {       
        // set up flags
        shouldKeepRunning = YES;
#ifdef DEBUG
        didStart = NO;
        // check for absentminded developers; there's no actual requirement that start be called immediately
        dispatch_async(dispatch_get_main_queue(), ^{
            if (NO == didStart)
                NSLog(@"*** Warning *** %@ has not been started", self);
        });
#endif
        
        stopRunning = NO;
    }
    return self;
}

#pragma mark Main Thread

- (void)start;
{
#ifdef DEBUG
    didStart = YES;
#endif
    // run a background thread
    localThread = [[NSThread alloc] initWithTarget:self selector:@selector(runLocalThread) object:nil];
    [localThread start];
}

- (void)performSelectorOnLocalThread:(SEL)aSelector withObject:(id)arg {
    if (localThread)
        [self performSelector:aSelector onThread:localThread withObject:arg waitUntilDone:NO];
}

#pragma mark Local Thread

- (void)stopRunning {
    BDSKASSERT([NSThread isMainThread] == NO);
    // signal to stop running the run loop
    stopRunning = YES;
}

- (void)runLocalThread;
{
    // detach a new thread to run this
    NSAssert([NSThread isMainThread] == NO, @"do not run in the main thread");
    
    NSRunLoop *runLoop = [NSRunLoop currentRunLoop];
    NSPort *dummyPort = [[NSMachPort alloc] init];
    
    @try {
        // a run loop needs at least one source to run
        [runLoop addPort:dummyPort forMode:NSDefaultRunLoopMode];
        
        // allow subclasses to do some custom setup
        [self didSetup];
        
        NSDate *distantFuture = [NSDate distantFuture];
        BOOL didRun;
        
        // see http://lists.apple.com/archives/cocoa-dev/2006/Jun/msg01054.html for a helpful explanation of NSRunLoop
        do {
            @autoreleasepool {
                didRun = [runLoop runMode:NSDefaultRunLoopMode beforeDate:distantFuture];
            }
        } while (stopRunning == NO && didRun);
        
    }
    @catch(id exception) {
        NSLog(@"Exception \"%@\" raised in object %@", exception, self);
    }
    
    @finally {
        // allow subclasses to do some custom cleanup
        [self didFinish];
        
        [runLoop removePort:dummyPort forMode:NSDefaultRunLoopMode];
        dummyPort = nil;
    }
}

- (void)didSetup{}
- (void)didFinish{}

#pragma mark API
#pragma mark Main Thread

- (void)stop;
{
    BDSKASSERT([NSThread isMainThread]);
    // set the stop flag, so any long process (possibly with loops) knows it can return
    atomic_store(&shouldKeepRunning, NO);
    // this is mainly to tickle the runloop on the local thread so it will finish
    [self performSelectorOnLocalThread:@selector(stopRunning) withObject:nil];
    localThread = nil;
}

#pragma mark Thread Safe

- (BOOL)shouldKeepRunning { 
    return atomic_load(&shouldKeepRunning) == YES;
}

@end
