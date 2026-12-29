//
//  relaunch.m
//  relaunch
//
//  Created by Christiaan Hofman on 14/04/2019.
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

#import <Foundation/Foundation.h>
#include <sys/types.h>
#include <sys/event.h>
#include <sys/time.h>

#define TERMINATION_TIME_DELAY 0.5
#define MAX_TRIES 60

// The TerminationListener is taken from the Sparkle project and slightly modified

@interface TerminationListener : NSObject {
    pid_t _processIdentifier;
    NSString *_relaunchPath;
    BOOL _watchedTermination;
    BOOL _didComplete;
    NSInteger _tries;
}

@property (nonatomic, readonly) pid_t processIdentifier;
@property (nonatomic, readonly) NSString *relaunchPath;
@property (nonatomic) BOOL watchedTermination;
@property (nonatomic) BOOL didComplete;
@property (nonatomic) NSInteger tries;

- (instancetype)initWithProcessIdentifier:(pid_t)processIdentifier relaunchPath:(NSString *)relaunchPath;

- (void)startListening;

@end

@implementation TerminationListener

@synthesize processIdentifier = _processIdentifier;
@synthesize relaunchPath = _relaunchPath;
@synthesize watchedTermination = _watchedTermination;
@synthesize didComplete = _didComplete;
@synthesize tries = _tries;

- (instancetype)initWithProcessIdentifier:(pid_t)processIdentifier relaunchPath:(NSString *)relaunchPath {
    self = [super init];
    if (self) {
        _processIdentifier = processIdentifier;
        _relaunchPath = relaunchPath;
    }
    return self;
}

- (BOOL)terminated {
    return self.watchedTermination ||
    self.processIdentifier == 0 ||
    kill(self.processIdentifier, 0) != 0;
}

- (void)completeWithSuccess:(BOOL)success {
    if (self.didComplete)
        return;
    if (success == NO && [self terminated] == NO && self.tries++ < MAX_TRIES) {
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(1 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
            [self completeWithSuccess:NO];
        });
        return;
    }
    self.didComplete = YES;
    if (self.relaunchPath) {
        NSURL *relaunchURL = [NSURL fileURLWithPath:self.relaunchPath isDirectory:YES];
        LSOpenCFURLRef((__bridge CFURLRef)relaunchURL, NULL);
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(TERMINATION_TIME_DELAY * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
            exit(EXIT_SUCCESS);
        });
    } else {
        exit(EXIT_SUCCESS);
    }
}

static void noteExitKQueueCallback(CFFileDescriptorRef file, CFOptionFlags __unused callBackTypes, void *info) {
    struct kevent event;
    kevent(CFFileDescriptorGetNativeDescriptor(file), NULL, 0, &event, 1, NULL);
    
    TerminationListener *self = CFBridgingRelease(info);
    self.watchedTermination = YES;
    [self completeWithSuccess:YES];
}

- (void)startListening {
    if (self.processIdentifier == 0) {
        [self completeWithSuccess:YES];
        return;
    }
    
    // Use kqueues to determine when the process will terminate
    // As described in https://developer.apple.com/library/mac/technotes/tn2050/_index.html#//apple_ref/doc/uid/DTS10003081-CH1-SUBSECTION10
    // By using kqueues, we can stay away from using AppKit
    
    pid_t processIdentifier = self.processIdentifier;
    int queue = kqueue();
    if (queue == -1) {
        NSLog(@"Failed to create kqueue() due to error %d: %@", errno, @(strerror(errno)));
        [self completeWithSuccess:NO];
        return;
    }
    
    struct kevent changes;
    EV_SET(&changes, processIdentifier, EVFILT_PROC, EV_ADD | EV_RECEIPT, NOTE_EXIT, 0, NULL);
    
    if (kevent(queue, &changes, 1, &changes, 1, NULL) == -1) {
        NSLog(@"Failed to invoke kevent() due to error %d: %@", errno, @(strerror(errno)));
        [self completeWithSuccess:NO];
        return;
    }
    
    // We will assume this terminationListener will never be deallocated
#pragma clang diagnostic push
#pragma clang diagnostic ignored "-Wcast-qual"
    CFFileDescriptorContext context = { 0, (void *)CFBridgingRetain(self), NULL, NULL, NULL };
#pragma clang diagnostic pop
    CFFileDescriptorRef noteExitKQueueRef = CFFileDescriptorCreate(NULL, queue, true, noteExitKQueueCallback, &context);
    if (noteExitKQueueRef == NULL) {
        NSLog(@"Failed to create file descriptor via CFFileDescriptorCreate()");
        CFRelease((__bridge CFTypeRef)(self));
        CFRelease(noteExitKQueueRef);
        [self completeWithSuccess:NO];
        return;
    }
    
    CFRunLoopSourceRef runLoopSource = CFFileDescriptorCreateRunLoopSource(NULL, noteExitKQueueRef, 0);
    if (runLoopSource == NULL) {
        NSLog(@"Failed to create runLoopSource via CFFileDescriptorCreateRunLoopSource()");
        CFRelease((__bridge CFTypeRef)(self));
        CFRelease(noteExitKQueueRef);
        CFRelease(runLoopSource);
        [self completeWithSuccess:NO];
        return;
    }
    
    CFRunLoopAddSource(CFRunLoopGetCurrent(), runLoopSource, kCFRunLoopDefaultMode);
    CFRelease(runLoopSource);
    
    CFFileDescriptorEnableCallBacks(noteExitKQueueRef, kCFFileDescriptorReadCallBack);
    
    // Make sure we didn't set the listener callback to a dead PID
    // If we did, we could hang forever. To avoid this, we check if the process has terminated *after* we set up the callback
    // If we tried to do this check before setting the callback, we could run into an issue where the process can terminate after our check
    // but before setting the callback
    if ([self terminated]) {
        [self completeWithSuccess:YES];
    }
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(2 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        if ([self terminated]) {
            [self completeWithSuccess:YES];
        }
    });
}

@end


int main(int argc, const char * argv[]) {
    @autoreleasepool {
        NSArray<NSString *> *args = [[NSProcessInfo processInfo] arguments];
        if (args.count != 3) {
            return EXIT_FAILURE;
        }
        TerminationListener *listener = [[TerminationListener alloc] initWithProcessIdentifier:[[args objectAtIndex:1] intValue] relaunchPath:[args objectAtIndex:2]];
        [listener startListening];
        [[NSRunLoop currentRunLoop] run];
    }
    return EXIT_SUCCESS;
}
