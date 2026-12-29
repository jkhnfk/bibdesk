//
//  FVOperation.m
//  FileView
//
//  Created by Adam Maxwell on 2/8/08.
/*
 This software is Copyright (c) 2008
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

#import "FVOperation.h"
#import "FVOperationQueue.h"
#import "FVThread.h"
#import "FVAtomic.h"

struct FVOpFlags {
    FVAtomic(BOOL)                     _cancelled;
    FVAtomic(FVOperationQueuePriority) _priority;
    FVAtomic(BOOL)                     _executing;
    FVAtomic(BOOL)                     _finished;
    FVAtomic(BOOL)                     _concurrent;
};

@implementation FVOperation

@synthesize queue=_queue;
@dynamic queuePriority;
@dynamic cancelled;
@dynamic executing;
@dynamic finished;
@dynamic concurrent;

- (id)init
{
    self = [super init];
    if (self) {
        _queue = nil;
        _flags = NSZoneCalloc(NULL, 1, sizeof(struct FVOpFlags));
        
        // set this by default
        _flags->_concurrent = 1;
    }
    return self;
}

- (void)dealloc
{
    NSZoneFree(NULL, (void *)_flags);
}

- (NSUInteger)hash 
{
    return [super hash];
}

- (BOOL)isEqual:(id)object
{
    // ??? ignores priority for now
    return [super isEqual:object];
}

- (NSString *)description
{
    return [NSString stringWithFormat:@"%@ = {\n\t cancelled = %d,\n\t priority = %d,\n}\n", [super description], [self isCancelled], [self queuePriority]];
}

- (FVOperationQueuePriority)queuePriority {
    return FVAtomicLoad(_flags->_priority);
};

- (void)setQueuePriority:(FVOperationQueuePriority)queuePriority {
    FVAtomicStore(_flags->_priority, queuePriority);
};

- (void)cancel {
    // allow multiple calls to -cancel
    FVAtomicSet(_flags->_cancelled);
};

- (BOOL)isCancelled {
    return FVAtomicLoad(_flags->_cancelled);
};

- (BOOL)isExecuting {
    return FVAtomicLoad(_flags->_executing);
};

- (BOOL)isFinished {
    return FVAtomicLoad(_flags->_finished);
};

- (void)main { [self doesNotRecognizeSelector:_cmd]; }

- (void)setQueue:(id)queue {

    FVAPIAssert(nil == _queue, @"setQueue: may only be called once");
    _queue = queue;
}

- (BOOL)isConcurrent {
    return FVAtomicLoad(_flags->_concurrent);
}

- (void)setConcurrent:(BOOL)flag {
    if ([self isCancelled])
        [NSException raise:NSInternalInconsistencyException format:@"attempt to modify a cancelled operation"];
    if ([self isExecuting] || [self isFinished])
        [NSException raise:NSInternalInconsistencyException format:@"attempt to modify a previously executed operation"];
    
    if (flag)
        FVAtomicSet(_flags->_concurrent);
    else
        FVAtomicUnset(_flags->_concurrent);
}

// semantics here as the same as for NSDate, if we consider the dates as absolute time values
- (NSComparisonResult)compare:(FVOperation *)other;
{
    FVOperationQueuePriority otherPriority = [other queuePriority];
    FVOperationQueuePriority priority = [self queuePriority];
    if (priority > otherPriority) return NSOrderedDescending;
    if (priority < otherPriority) return NSOrderedAscending;
    return NSOrderedSame;
}

- (void)start;
{
    if ([self isCancelled])
        [NSException raise:NSInternalInconsistencyException format:@"attempt to execute a cancelled operation"];
    if ([self isExecuting] || [self isFinished])
        [NSException raise:NSInternalInconsistencyException format:@"attempt to start a previously executed operation"];
    
    FVAtomicSet(_flags->_executing);
    
    if ([self isConcurrent])
        [FVThread detachNewThreadSelector:@selector(main) toTarget:self withObject:nil];
    else
        [self main];
}

- (void)finished
{
    // Make sure the queue releases its reference to this operation.  This always happens if it's cancelled by the queue, but someone else could call -cancel, in which case this might be left in the queue's activeOperations bag.
    [[self queue] finishedOperation:self];
    FVAtomicSet(_flags->_finished);
}

@end
