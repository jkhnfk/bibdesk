//
//  BDSKNotesSearchIndex.h
//  Bibdesk
//
//  Created by Christiaan Hofman on 9/1/09.
/*
 This software is Copyright (c) 2009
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

#import <Cocoa/Cocoa.h>
#import <stdatomic.h>

NS_ASSUME_NONNULL_BEGIN

@protocol BDSKOwner;
@protocol BDSKNotesSearchIndexDelegate;

@class BDSKReadWriteLock, BibItem;

@interface BDSKNotesSearchIndex : NSObject {
    SKIndexRef skIndex;
    _Atomic(BOOL) shouldStopRunning;
    _Atomic(BOOL) needsFlushing;
    _Atomic(BOOL) updateScheduled;
    BOOL terminated;
    dispatch_queue_t queue;
    BDSKReadWriteLock *lock;
    NSFileManager *fileManager;
    __weak id <BDSKNotesSearchIndexDelegate> delegate;
}

- (instancetype)initForOwner:(id <BDSKOwner>)owner NS_DESIGNATED_INITIALIZER;
- (instancetype)init NS_UNAVAILABLE;

@property (nonatomic, nullable, weak) id <BDSKNotesSearchIndexDelegate> delegate;

- (void)resetWithPublications:(nullable NSArray<BibItem *> *)pubs;

// Warning:  it is /not/ safe to write to this SKIndexRef directly; use it only for reading.
@property (nonatomic, nullable, readonly) SKIndexRef index CF_RETURNS_RETAINED;

// call when closing the document window; kills the search and prevents further callbacks
- (void)terminate;

@end


@protocol BDSKNotesSearchIndexDelegate
- (void)notesSearchIndexDidUpdate:(BDSKNotesSearchIndex *)searchIndex;
@end

NS_ASSUME_NONNULL_END
