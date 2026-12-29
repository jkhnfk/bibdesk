//
//  BDSKFileSearchIndex.m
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

#import "BDSKFileSearchIndex.h"
#import "BDSKOwnerProtocol.h"
#import "BibItem.h"
#import "BDSKStringConstants.h"
#import "NSFileManager_BDSKExtensions.h"
#import "NSData_BDSKExtensions.h"
#import "NSArray_BDSKExtensions.h"
#import "BDSKReadWriteLock.h"
#import "BDSKPublicationsArray.h"

#define BDSKDisableFileSearchIndexCacheKey @"BDSKDisableFileSearchIndexCacheKey"

@interface BDSKFileSearchIndex ()

@property double progressValue;

+ (NSURL *)indexCacheFolderURL;
- (void)makeIndexForDocumentAtURL:(NSURL *)documentURL;
- (void)resetIndexWithItems:(NSArray *)items;
- (void)processInfoChangedNotification:(NSNotification *)note;
- (void)processAddItemNotification:(NSNotification *)note;
- (void)processDelItemNotification:(NSNotification *)note;
- (void)writeIndexToDiskForDocumentURL:(NSURL *)documentURL;

@end

#pragma mark -

@implementation BDSKFileSearchIndex

@synthesize index=skIndex, delegate, progressValue;
@dynamic status;

// increment if incompatible changes are introduced
#define CACHE_VERSION @"2"

#pragma mark API

- (instancetype)initForOwner:(id <BDSKOwner>)owner
{
    BDSKASSERT([NSThread isMainThread]);

    self = [super init];
        
    if(nil != self){
        // maintain dictionaries mapping URL -> signature, so we can check if a URL is outdated
        signatures = [[NSMutableDictionary alloc] initWithCapacity:128];
        
        skIndex = NULL;
        
        // new document won't have a URL, so we'll have to wait for the controller to set it
        NSURL *documentURL = [owner fileURL];
        NSArray *items = [[owner publications] valueForKey:@"searchIndexInfo"];
        
        // setting up the cache folder is not thread safe, so make sure it's done on the main thread
        [[self class] indexCacheFolderURL];
        
        delegate = nil;
        lastUpdateTime = CFAbsoluteTimeGetCurrent();
        
        flags.shouldKeepRunning = YES;
        flags.updateScheduled = NO;
        flags.status = BDSKSearchIndexStatusStarting;
        
        canceled = NO;
        
        // maintain dictionaries mapping URL -> identifierURL, since SKIndex properties are slow; this should be accessed with the rwlock
        URLsForIdentifierURLs = [[NSMapTable alloc] initWithKeyOptions:NSMapTableStrongMemory valueOptions:NSMapTableStrongMemory capacity:0];
        identifierURLsForURLs = [[NSMapTable alloc] initWithKeyOptions:NSMapTableStrongMemory valueOptions:NSMapTableStrongMemory capacity:0];
		rwLock = [[BDSKReadWriteLock alloc] init];
        
        progressValue = 0.0;
        
        queue = dispatch_queue_create("edu.ucsd.cs.mmccrack.bibdesk.queue.BDSKFileSearchIndex", NULL);
        
        dispatch_async(queue, ^{
            [self makeIndexForDocumentAtURL:documentURL];
            [self resetIndexWithItems:items];
        });
        
        NSNotificationCenter *nc = [NSNotificationCenter defaultCenter];
        [nc addObserver:self selector:@selector(processInfoChangedNotification:) name:BDSKDocumentDidChangeLinkedFilesNotification object:owner];
        [nc addObserver:self selector:@selector(processAddItemNotification:) name:BDSKDocumentDidAddItemNotification object:owner];
        [nc addObserver:self selector:@selector(processDelItemNotification:) name:BDSKDocumentWillRemoveItemNotification object:owner];

    }
    
    return self;
}

- (void)dealloc
{
    if(skIndex) CFRelease(skIndex);
    skIndex = NULL;
}

- (BOOL)shouldKeepRunning {
    return atomic_load(&flags.shouldKeepRunning);
}

- (void)resetWithPublications:(NSArray *)pubs {
    if (canceled)
        return;
    
    NSArray *items = [pubs valueForKey:@"searchIndexInfo"];
    
    // clear the queue
    atomic_store(&flags.shouldKeepRunning, NO);
    dispatch_sync(queue, ^{});
    
    if (canceled)
        return;
    
    atomic_store(&flags.shouldKeepRunning, YES);
    
    progressValue = 0.0;
    
    dispatch_async(queue, ^{
        [self resetIndexWithItems:items];
    });
}

// cancel is always sent from the main thread
- (void)cancelForDocumentURL:(NSURL *)documentURL
{
    NSParameterAssert([NSThread isMainThread]);
    
    canceled = YES;
    
    [[NSNotificationCenter defaultCenter] removeObserver:self];
    atomic_store(&flags.shouldKeepRunning, NO);
    
    // write index to file as last block on the queue and wait for it to finish
    dispatch_sync(queue, ^{
        [self writeIndexToDiskForDocumentURL:documentURL];
    });
}

- (BDSKSearchIndexStatus)status
{
    return atomic_load(&flags.status);
}

- (NSSet *)identifierURLsForURL:(NSURL *)theURL
{
    [rwLock lockForReading];
    NSSet *set = [[identifierURLsForURLs objectForKey:theURL] copy];
    [rwLock unlock];
    return set;
}

#pragma mark Private methods

#pragma mark Caching

// this can return any object conforming to NSSecureCoding
static inline id signatureForURL(NSURL *aURL) {
    // Use the SHA1 signature if we can get it
    id signature = [NSData sha1SignatureForFile:[aURL path]];
    if (signature == nil) {
        // this could happen for packages, use a timestamp instead
        NSDate *modDate = nil;
        [aURL getResourceValue:&modDate forKey:NSURLContentModificationDateKey error:NULL];
        signature = modDate;
    }
    return signature ?: [NSData data];
}

+ (NSURL *)indexCacheFolderURL
{
    static NSURL *cacheFolderURL = nil;
    if (nil == cacheFolderURL) {
        NSFileManager *fm = [NSFileManager defaultManager];
        cacheFolderURL = [fm URLForDirectory:NSCachesDirectory inDomain:NSUserDomainMask appropriateForURL:nil create:YES error:NULL];
        cacheFolderURL = [cacheFolderURL URLByAppendingPathComponent:[[NSBundle mainBundle] bundleIdentifier] isDirectory:YES];
        cacheFolderURL = [cacheFolderURL URLByAppendingPathComponent:[NSString stringWithFormat:@"%@-v%@", NSStringFromClass(self), CACHE_VERSION] isDirectory:YES];
        if (cacheFolderURL && [fm fileExistsAtPath:[cacheFolderURL path]] == NO)
            [fm createDirectoryAtPath:[cacheFolderURL path] withIntermediateDirectories:YES attributes:nil error:NULL];
        cacheFolderURL = [cacheFolderURL copy];
    }
    return cacheFolderURL;
}

static inline BOOL isIndexCacheForDocumentURL(NSURL *aURL, NSURL *documentURL) {
    BOOL isIndexCache = NO;
    NSData *data = [NSData dataWithContentsOfURL:aURL options:NSDataReadingMappedIfSafe error:NULL];
    if (data) {
        NSKeyedUnarchiver *unarchiver = [[NSKeyedUnarchiver alloc] initForReadingFromData:data error:NULL];
        @try { isIndexCache = [[unarchiver decodeObjectOfClass:[NSURL class] forKey:@"documentURL"] isEqual:documentURL]; }
        @catch(id e) {}
        [unarchiver finishDecoding];
    }
    return isIndexCache;
}

// Read each cache file and see which one has a matching documentURL.  If this gets too slow, we could save a plist mapping URL -> UUID and use that instead.
+ (NSURL *)indexCacheURLForDocumentURL:(NSURL *)documentURL
{
    NSParameterAssert(nil != documentURL);
    NSURL *indexCacheURL = nil;
    NSURL *indexCacheFolderURL = [self indexCacheFolderURL];
    NSString *defaultPathName = [[[documentURL lastPathComponent] stringByDeletingPathExtension] stringByAppendingPathExtension:@"bdskindex"];
    NSURL *defaultURL = [indexCacheFolderURL URLByAppendingPathComponent:defaultPathName isDirectory:NO];
    
    if (isIndexCacheForDocumentURL(defaultURL, documentURL)) {
        indexCacheURL = defaultURL;
    } else {
        NSFileManager *fm = [[NSFileManager alloc] init];
        NSArray *folderContents = [fm contentsOfDirectoryAtURL:indexCacheFolderURL includingPropertiesForKeys:nil options:NSDirectoryEnumerationSkipsSubdirectoryDescendants error:NULL];
        
        for (NSURL *url in folderContents) {
            if ([[url pathExtension] isEqualToString:@"bdskindex"] && 
                [url isEqual:defaultURL] == NO && 
                isIndexCacheForDocumentURL(url, documentURL)) {
                indexCacheURL = url;
                break;
            }
        }
    }
    return indexCacheURL;
}

- (void)writeIndexToDiskForDocumentURL:(NSURL *)documentURL
{
    NSParameterAssert([NSThread isMainThread]);
    
    // @@ temporary for testing
    if ([[NSUserDefaults standardUserDefaults] boolForKey:BDSKDisableFileSearchIndexCacheKey])
        return;
    
    if (skIndex && documentURL) {
        // flush all pending updates and compact the index as needed before writing
        SKIndexCompact(skIndex);
        
        NSURL *indexCacheURL = [[self class] indexCacheURLForDocumentURL:documentURL];
        if (nil == indexCacheURL) {
            NSString *indexCacheName = [[[documentURL lastPathComponent] stringByDeletingPathExtension] stringByAppendingPathExtension:@"bdskindex"];
            indexCacheURL = [[NSFileManager defaultManager] uniqueFileURLWithName:indexCacheName atURL:[[self class] indexCacheFolderURL] isDirectory:NO];
        }
        
        NSKeyedArchiver *archiver = [[NSKeyedArchiver alloc] initRequiringSecureCoding:YES];
        [archiver encodeObject:documentURL forKey:@"documentURL"];
        [archiver encodeObject:indexData forKey:@"indexData"];
        [archiver encodeObject:signatures forKey:@"signatures"];
        [archiver finishEncoding];
        [[archiver encodedData] writeToURL:indexCacheURL atomically:YES];
    }
}

#pragma mark Update callbacks

- (void)didUpdate
{
    // Make sure we send frequently enough to update a progress bar, but not too frequently to avoid beachball on single-core systems; too many search updates slow down indexing due to repeated flushes.
    if (NO == atomic_load(&flags.updateScheduled)) {
        CGFloat updateDelay = atomic_load(&flags.status) == BDSKSearchIndexStatusRunning ? 1.0 : 0.1;
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(updateDelay * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
            atomic_store(&flags.updateScheduled, NO);
            [delegate searchIndexDidUpdate:self];
        });
        atomic_store(&flags.updateScheduled, YES);
    }
}

- (void)updateStatus:(BDSKSearchIndexStatus)status
{
    atomic_store(&flags.status, status);
    dispatch_async(dispatch_get_main_queue(), ^{
        if ([self shouldKeepRunning])
            [delegate searchIndexDidUpdateStatus:self];
    });
}

#pragma mark Indexing

static void mapTableAddURLForURL(NSMapTable *mapTable, NSURL *objectURL, NSURL *keyURL) {
    NSMutableSet *set = (NSMutableSet *)[mapTable objectForKey:keyURL];
    if (set) {
        [set addObject:objectURL];
    } else {
        set = [[NSMutableSet alloc] initWithObjects:objectURL, nil];
        [mapTable setObject:set forKey:keyURL];
    }
}

static BOOL mapTableRemoveURLForURL(NSMapTable *mapTable, NSURL *objectURL, NSURL *keyURL) {
    NSMutableSet *set = (NSMutableSet *)[mapTable objectForKey:keyURL];
    if (set) {
        [set removeObject:objectURL];
        if ([set count])
            return NO;
        [mapTable removeObjectForKey:keyURL];
    }
    return YES;
}

- (void)indexFileURLs:(id<NSFastEnumeration>)fileURLs{
    for (NSURL *aURL in fileURLs) {
        id signature = signatureForURL(aURL);
        
        if ([[signatures objectForKey:aURL] isEqual:signature] == NO) {
            // either the file was not indexed, or it has changed
            
            SKDocumentRef skDocument = SKDocumentCreateWithURL((__bridge CFURLRef)aURL);
            
            BDSKPOSTCONDITION(skDocument);
            
            if (skDocument != NULL) {
                
                BDSKASSERT(signature);
                [signatures setObject:signature forKey:aURL];
                
                SKIndexAddDocument(skIndex, skDocument, NULL, TRUE);
                CFRelease(skDocument);
            }
        }
    }
}

- (void)removeFileURLs:(id<NSFastEnumeration>)fileURLs{
    for (NSURL *aURL in fileURLs) {
        SKDocumentRef skDocument = SKDocumentCreateWithURL((__bridge CFURLRef)aURL);
        
        BDSKPOSTCONDITION(skDocument);
        
        if (skDocument != NULL) {
            [signatures removeObjectForKey:aURL];
            
            SKIndexRemoveDocument(skIndex, skDocument);
            CFRelease(skDocument);
        }
    }
}

- (void)indexFileURLs:(id<NSFastEnumeration>)urlsToAdd forIdentifierURL:(NSURL *)identifierURL
{
    // SKIndexSetProperties is more generally useful, but is really slow when creating the index
    // SKIndexRenameDocument changes the URL, so it's not useful
    
    if (identifierURL) {
        [rwLock lockForWriting];
        for (NSURL *url in urlsToAdd) {
            mapTableAddURLForURL(URLsForIdentifierURLs, url, identifierURL);
            mapTableAddURLForURL(identifierURLsForURLs, identifierURL, url);
        }
        [rwLock unlock];
    }
    
    [self indexFileURLs:urlsToAdd];
    
    // the caller is responsible for updating the delegate, so we can throttle initial indexing
}

- (void)removeFileURLs:(id<NSFastEnumeration>)urlsToRemove forIdentifierURL:(NSURL *)identifierURL
{
    BDSKASSERT(identifierURL);
    
    NSMutableSet *toRemove = nil;
    
    [rwLock lockForWriting];
    for (NSURL *url in urlsToRemove) {
        mapTableRemoveURLForURL(URLsForIdentifierURLs, url, identifierURL);
        if (mapTableRemoveURLForURL(identifierURLsForURLs, identifierURL, url)) {
            if (toRemove == nil)
                toRemove = [[NSMutableSet alloc] initWithObjects:url, nil];
            else
                [toRemove addObject:url];
        }
    }
    [rwLock unlock];
    
    [self removeFileURLs:toRemove];
    
    // the caller is responsible for updating the delegate, so we can throttle initial indexing
}

- (void)indexFilesForItems:(NSArray *)items numberPreviouslyIndexed:(double)numberIndexed
{
    // Use a local pool since initial indexing can use a fair amount of memory, and it's not released until the thread's run loop starts
    double totalObjectCount = numberIndexed + [items count];
    
    for (id anObject in items) {
        @autoreleasepool {
            if ([self shouldKeepRunning] == NO) break;
            [self indexFileURLs:[anObject objectForKey:BDSKBibItemURLsKey] forIdentifierURL:[anObject objectForKey:BDSKBibItemIdentifierURLKey]];
            numberIndexed++;
            [self setProgressValue:(numberIndexed / totalObjectCount) * 100];
            
            [self didUpdate];
        }
    }
    
    // caller queues a final update
}

#pragma mark Change notification handling

- (void)processAddItemNotification:(NSNotification *)note
{
    NSArray *searchIndexInfo = [[note userInfo] valueForKeyPath:@"publications.searchIndexInfo"];
    
    dispatch_async(queue, ^{
        // this will update the delegate when all is complete
        if ([self shouldKeepRunning])
            [self indexFilesForItems:searchIndexInfo numberPreviouslyIndexed:0];
    });
}

- (void)processDelItemNotification:(NSNotification *)note
{
    NSArray *searchIndexInfo = [[note userInfo] valueForKeyPath:@"publications.searchIndexInfo"];

    dispatch_async(queue, ^{
        if ([self shouldKeepRunning]) {
            for (id anItem in searchIndexInfo) {
                NSURL *identifierURL = [anItem valueForKey:BDSKBibItemIdentifierURLKey];
                
                NSSet *urlsToRemove = [[URLsForIdentifierURLs objectForKey:identifierURL] copy];
                
                [self removeFileURLs:urlsToRemove forIdentifierURL:identifierURL];
            }
            
            [self didUpdate];
        }
    });
}

- (void)processInfoChangedNotification:(NSNotification *)note
{
    NSArray *searchIndexInfo = [[note userInfo] valueForKeyPath:@"publications.searchIndexInfo"];
    
    dispatch_async(queue, ^{
        if ([self shouldKeepRunning]) {
            NSDictionary *item = [searchIndexInfo lastObject];
            NSURL *identifierURL = [item objectForKey:BDSKBibItemIdentifierURLKey];
            
            NSSet *newURLs = [[NSSet alloc] initWithArray:[item valueForKey:BDSKBibItemURLsKey]];
            NSMutableSet *removedURLs = [[URLsForIdentifierURLs objectForKey:identifierURL] mutableCopy];
            
            [removedURLs minusSet:newURLs];
            
            if ([removedURLs count])
                [self removeFileURLs:removedURLs forIdentifierURL:identifierURL];
            
            if ([newURLs count])
                [self indexFileURLs:newURLs forIdentifierURL:identifierURL];
                
            [self didUpdate];
        }
    });
}    

#pragma mark Index initialization and reset

- (void)makeIndexForDocumentAtURL:(NSURL *)documentURL
{
    SKIndexRef tmpIndex = NULL;
    NSURL *indexCacheURL = documentURL ? [[self class] indexCacheURLForDocumentURL:documentURL] : nil;

    if (indexCacheURL) {
        
        NSKeyedUnarchiver *unarchiver = [[NSKeyedUnarchiver alloc] initForReadingFromData:[NSData dataWithContentsOfURL:indexCacheURL] error:NULL];
        @try{ indexData = [[unarchiver decodeObjectOfClass:[NSData class] forKey:@"indexData"] mutableCopy]; }
        @catch(id e) {}
        if (indexData != NULL) {
            tmpIndex = SKIndexOpenWithMutableData((__bridge CFMutableDataRef)indexData, NULL);
            if (tmpIndex) {
                @try{ [signatures setDictionary:[unarchiver decodeObjectOfClasses:[NSSet setWithObjects:[NSDictionary class], [NSURL class], [NSData class], [NSDate class], nil] forKey:@"signatures"]]; }
                @catch(id e) {}
            } else {
                indexData = nil;
            }
        }
        [unarchiver finishDecoding];
    }
    
    if (tmpIndex == NULL) {
        indexData = [[NSMutableData alloc] init];
        NSDictionary *options = @{(__bridge id)kSKMaximumTerms:@0, (__bridge id)kSKMinTermLength:@3};
        tmpIndex = SKIndexCreateWithMutableData((__bridge CFMutableDataRef)indexData, NULL, kSKIndexInverted, (__bridge CFDictionaryRef)options);
    }
    
    skIndex = tmpIndex;
}

- (void)resetIndexWithItems:(NSArray *)items
{
    double numberIndexed = 0;
    
    BDSKPRECONDITION(items);
    
    NSArray *theItems = items;
    
    if ([signatures count]) {
        [self updateStatus:BDSKSearchIndexStatusVerifying];
        // cached index or document was reverted, update identifierURLs and remove unlinked or invalid indexed URLs
        
        // set the identifierURLs map, so we can build search results immediately; no problem if it contains URLs that were not indexed or are replaced, we know these URLs should be added eventually
        if ([self shouldKeepRunning]) {
            [rwLock lockForWriting];
            [URLsForIdentifierURLs removeAllObjects];
            [identifierURLsForURLs removeAllObjects];
            for (NSDictionary *item in items) {
                NSURL *identifierURL = [item objectForKey:BDSKBibItemIdentifierURLKey];
                for (NSURL *url in [item objectForKey:BDSKBibItemURLsKey]) {
                    mapTableAddURLForURL(URLsForIdentifierURLs, url, identifierURL);
                    mapTableAddURLForURL(identifierURLsForURLs, identifierURL, url);
                }
            }
            [rwLock unlock];
        }
        
        [self didUpdate];
        
        NSMutableSet *URLsToRemove = [[NSMutableSet alloc] initWithArray:[signatures allKeys]];
        NSMutableSet *handledURLs = [[NSMutableSet alloc] init];
        NSMutableArray *itemsToAdd = [[NSMutableArray alloc] init];
        double totalObjectCount = [items count];
        
        // find URLs in the database that needs to be indexed, and URLs that were indexeed but are not in the database anymore
        for (NSDictionary *anItem in items) {
            if ([self shouldKeepRunning] == NO) break;
            
            @autoreleasepool {
                            
                NSMutableArray *missingURLs = nil;
                id signature;
                
                for (NSURL *url in [anItem objectForKey:BDSKBibItemURLsKey]) {
                    if ([handledURLs containsObject:url]) continue;
                    [handledURLs addObject:url];
                    signature = [signatures objectForKey:url];
                    if (signature)
                        [URLsToRemove removeObject:url];
                    if (signature == nil || [signature isEqual:signatureForURL(url)] == NO) {
                        if (missingURLs == nil)
                            missingURLs = [NSMutableArray array];
                        [missingURLs addObject:url];
                    }
                }
                
                if ([missingURLs count]) {
                    [itemsToAdd addObject:@{BDSKBibItemURLsKey:missingURLs}];
                } else {
                    numberIndexed++;
                    [self setProgressValue:(numberIndexed / totalObjectCount) * 100];
                    
                    [self didUpdate];
                }
                
            }
        }
            
        // remove URLs we could not find in the database
        if ([self shouldKeepRunning] && [URLsToRemove count])
            [self removeFileURLs:URLsToRemove];
        
        [self didUpdate];
        
        theItems = itemsToAdd;
    
    } else if ([self shouldKeepRunning] && [URLsForIdentifierURLs count]) {
        [rwLock lockForWriting];
        [URLsForIdentifierURLs removeAllObjects];
        [identifierURLsForURLs removeAllObjects];
        [rwLock unlock];
    }
    
    // add items that were not yet indexed
    if ([self shouldKeepRunning] && [theItems count]) {
        [self updateStatus:BDSKSearchIndexStatusIndexing];
        [self indexFilesForItems:theItems numberPreviouslyIndexed:numberIndexed];
    }
    
    [self updateStatus:BDSKSearchIndexStatusRunning];
}

@end
