//
//  BDSKFileSearchIndex.h
//  Bibdesk
//
//  Created by Adam Maxwell on 10/11/05.
/*
 This software is Copyright (c) 2005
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

#import <Cocoa/Cocoa.h>
#import <stdatomic.h>

NS_ASSUME_NONNULL_BEGIN

@class BDSKFileSearchIndex, BDSKManyToManyDictionary, BDSKReadWriteLock, BibDocument, BibItem;
@protocol BDSKOwner;

@protocol BDSKFileSearchIndexDelegate <NSObject>

// Sent on the main thread at periodic intervals to inform the delegate that new files have been added to the index, and that any searches in progress need to be updated.
- (void)searchIndexDidUpdate:(BDSKFileSearchIndex *)index;

// Sent on the main thread when the status changed.  This allows the delegate to update the UI.
- (void)searchIndexDidUpdateStatus:(BDSKFileSearchIndex *)index;
@end

typedef NS_ENUM(NSInteger, BDSKSearchIndexStatus) {
    BDSKSearchIndexStatusStarting,
    BDSKSearchIndexStatusVerifying,
    BDSKSearchIndexStatusIndexing,
    BDSKSearchIndexStatusRunning
};

typedef struct _BDSKSearchIndexFlags
{
    _Atomic(BOOL) shouldKeepRunning;
    _Atomic(BOOL) updateScheduled;
    _Atomic(BDSKSearchIndexStatus) status;
} BDSKSearchIndexFlags;

@interface BDSKFileSearchIndex : NSObject {
    SKIndexRef skIndex;
    NSMutableData *indexData;
    NSMapTable<NSURL *, NSURL *> *URLsForIdentifierURLs;
    NSMapTable<NSURL *, NSURL *> *identifierURLsForURLs;
    NSMutableDictionary<NSURL *, id> *signatures;
    __weak id<BDSKFileSearchIndexDelegate> delegate;
    
    BDSKReadWriteLock *rwLock;
    
    dispatch_queue_t queue;
    
    BDSKSearchIndexFlags flags;
    BOOL canceled;
    double progressValue;
    CFAbsoluteTime lastUpdateTime;
}

- (instancetype)initForOwner:(nullable id <BDSKOwner>)owner NS_DESIGNATED_INITIALIZER;
- (instancetype)init NS_UNAVAILABLE;

// Warning:  it is /not/ safe to write to this SKIndexRef directly; use it only for reading.
@property (nonatomic, readonly) SKIndexRef index NS_RETURNS_INNER_POINTER;

- (void)resetWithPublications:(nullable NSArray<BibItem *> *)pubs;

// Required before disposing of the index.  After calling cancel, the index is no longer viable.
- (void)cancelForDocumentURL:(NSURL *)documentURL;

@property (readonly) BDSKSearchIndexStatus status;

@property (nonatomic, nullable, weak) id <BDSKFileSearchIndexDelegate> delegate;

- (nullable NSSet<NSURL *> *)identifierURLsForURL:(NSURL *)theURL;

// Poll this for progress bar updates during indexing
@property (readonly) double progressValue;

@end

NS_ASSUME_NONNULL_END
