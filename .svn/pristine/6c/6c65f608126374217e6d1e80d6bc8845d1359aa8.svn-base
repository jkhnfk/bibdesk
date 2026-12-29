//
//  BDSKNotesSearchIndex.m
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

#import "BDSKNotesSearchIndex.h"
#import "BibItem.h"
#import "BDSKStringConstants.h"
#import "NSURL_BDSKExtensions.h"
#import <SkimNotesBase/SkimNotesBase.h>
#import "BibDocument.h"
#import "BDSKPublicationsArray.h"
#import "BDSKReadWriteLock.h"


@interface BDSKNotesSearchIndex ()

- (void)indexItemForIdentifierURL:(NSURL *)identifierURL fileURLs:(NSArray *)fileURLs removeEmpty:(BOOL)removeEmpty;
- (void)processAddItemNotification:(NSNotification *)note;
- (void)processDelItemNotification:(NSNotification *)note;

@end

@implementation BDSKNotesSearchIndex

@synthesize delegate;
@dynamic index;

- (instancetype)initForOwner:(id <BDSKOwner>)owner
{
    self = [super init];
    if (self) {
        shouldStopRunning = NO;
        needsFlushing = NO;
        terminated = NO;
        
        queue = dispatch_queue_create("edu.ucsd.cs.mmccrack.bibdesk.queue.BDSKNotesSearchIndex", NULL);
        lock = [[BDSKReadWriteLock alloc] init];
        
        fileManager = [[NSFileManager alloc] init];
        
        [self resetWithPublications:[owner publications]];
        
        NSNotificationCenter *nc = [NSNotificationCenter defaultCenter];
        [nc addObserver:self selector:@selector(processAddItemNotification:) name:BDSKDocumentDidChangeLinkedFilesNotification object:owner];
        [nc addObserver:self selector:@selector(processAddItemNotification:) name:BDSKDocumentDidAddItemNotification object:owner];
        [nc addObserver:self selector:@selector(processDelItemNotification:) name:BDSKDocumentWillRemoveItemNotification object:owner];
        
    }
    return self;
}

- (void)dealloc
{
    if (skIndex) CFRelease(skIndex);
    skIndex = NULL;
}

- (void)clearQueue
{
    atomic_store(&shouldStopRunning, YES);
    dispatch_sync(queue, ^{});
    if (terminated == NO)
        atomic_store(&shouldStopRunning, NO);
}

- (void)terminate
{
    terminated = YES;
    delegate = nil;
    [[NSNotificationCenter defaultCenter] removeObserver:self];
    [self clearQueue];
}

- (void)didUpdate
{
    // Make sure we send frequently enough to update a progress bar, but not too frequently to avoid beachball on single-core systems; too many search updates slow down indexing due to repeated flushes.
    if (NO == atomic_load(&updateScheduled)) {
        CGFloat updateDelay = 0.1;
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(updateDelay * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
            atomic_store(&updateScheduled, NO);
            [delegate notesSearchIndexDidUpdate:self];
        });
        atomic_store(&updateScheduled, YES);
    }
}

- (void)processAddItemNotification:(NSNotification *)note
{
    NSArray *items = [[note userInfo] valueForKeyPath:@"publications.searchIndexInfo"];
    
    dispatch_async(queue, ^{
        for (NSDictionary *item in items) {
            if (atomic_load(&shouldStopRunning)) break;
            NSURL *identifierURL = [item objectForKey:BDSKBibItemIdentifierURLKey];
            NSArray *fileURLs = [item objectForKey:BDSKBibItemURLsKey];
            [self indexItemForIdentifierURL:identifierURL fileURLs:fileURLs removeEmpty:YES];
        }
    });
}

- (void)processDelItemNotification:(NSNotification *)note {
    NSArray *itemURLs = [[note userInfo] valueForKeyPath:@"publications.identifierURL"];
    
    dispatch_async(queue, ^{
        for (NSURL *identifierURL in itemURLs) {
            if (atomic_load(&shouldStopRunning)) break;
            [self indexItemForIdentifierURL:identifierURL fileURLs:nil removeEmpty:YES];
        }
    });
}

- (void)resetWithPublications:(NSArray *)pubs
{
    if (terminated)
        return;
    
    // stop all blocks on the queue
    [self clearQueue];
    
    if (terminated)
        return;
    
    CFMutableDataRef indexData = CFDataCreateMutable(NULL, 0);
    NSDictionary *options = @{(__bridge id)kSKMaximumTerms:@0};
    [lock lockForWriting];
    if (skIndex) CFRelease(skIndex);
    skIndex = SKIndexCreateWithMutableData(indexData, (__bridge CFStringRef)BDSKSkimNotesString, kSKIndexInverted, (__bridge CFDictionaryRef)options);
    [lock unlock];
    CFRelease(indexData);
    
    // this will handle the index flush after adding all the pubs
    NSArray *items = [pubs valueForKey:@"searchIndexInfo"];
    
    dispatch_async(queue, ^{
        for (NSDictionary *item in items) {
            if (atomic_load(&shouldStopRunning)) break;
            NSURL *identifierURL = [item objectForKey:BDSKBibItemIdentifierURLKey];
            NSArray *fileURLs = [item objectForKey:BDSKBibItemURLsKey];
            [self indexItemForIdentifierURL:identifierURL fileURLs:fileURLs removeEmpty:NO];
        }
    });
}


- (SKIndexRef)index
{
    if (terminated)
        return NULL;
    
    SKIndexRef theIndex = NULL;
    [lock lockForReading];
    if (skIndex) theIndex = (SKIndexRef)CFRetain(skIndex);
    [lock unlock];
    if (atomic_load(&needsFlushing)) {
        SKIndexFlush(theIndex);
        atomic_store(&needsFlushing, NO);
    }
    return theIndex;
}

- (void)indexItemForIdentifierURL:(NSURL *)identifierURL fileURLs:(NSArray *)fileURLs removeEmpty:(BOOL)removeEmpty
{
    @autoreleasepool {
        
        @try {
            SKDocumentRef doc = SKDocumentCreateWithURL((__bridge CFURLRef)identifierURL);
            if (doc) {
                
                NSMutableString *searchText = nil;
                if ([fileURLs count]) {
                    searchText = [NSMutableString string];
                    for (NSURL *fileURL in fileURLs) {
                        NSString *notesString = nil;
                        NSWorkspace *ws = [NSWorkspace sharedWorkspace];
                        NSString *type = [ws typeOfFile:[fileURL path] error:NULL];
                        if (type && [ws type:type conformsToType:@"net.sourceforge.skim-app.pdfd"])
                            notesString = [fileManager readSkimTextNotesFromPDFBundleAtURL:fileURL error:NULL];
                        else
                            notesString = [fileManager readSkimTextNotesFromExtendedAttributesAtURL:fileURL error:NULL];
                        if (notesString == nil) {
                            NSArray *notes = nil;
                            if (type && [ws type:type conformsToType:@"net.sourceforge.skim-app.pdfd"])
                                notes = [fileManager readSkimNotesFromPDFBundleAtURL:fileURL error:NULL];
                            else if (type && [ws type:type conformsToType:@"net.sourceforge.skim-app.skimnotes"])
                                notes = [fileManager readSkimNotesFromSkimFileAtURL:fileURL error:NULL];
                            else
                                notes = [fileManager readSkimNotesFromExtendedAttributesAtURL:fileURL error:NULL];
                            if (notes)
                                notesString = SKNSkimTextNotes(notes);
                        }
                        if ([notesString length]) {
                            if ([searchText length])
                                [searchText appendString:@"\n"];
                            [searchText appendString:notesString];
                        }
                    }
                }
                
                SKIndexRef theIndex = NULL;
                [lock lockForReading];
                if (skIndex) theIndex = (SKIndexRef)CFRetain(skIndex);
                [lock unlock];
                if (theIndex) {
                    BOOL didUpdate = NO;
                    if ([searchText length]) {
                        didUpdate = YES;
                        SKIndexAddDocumentWithText(theIndex, doc, (__bridge CFStringRef)searchText, TRUE);
                    } else if (removeEmpty && kSKDocumentStateNotIndexed != (SKIndexGetDocumentState(theIndex, doc) % 3)) {
                        didUpdate = YES;
                        SKIndexRemoveDocument(theIndex, doc);
                    }
                    CFRelease(theIndex);
                    if (didUpdate) {
                        atomic_store(&needsFlushing, YES);
                        [self didUpdate];
                    }
                }
                CFRelease(doc);
            }
        }
        @catch(id e) {
            NSLog(@"Ignored exception %@ when executing an index update", e);
        }
        
    }
}

@end
