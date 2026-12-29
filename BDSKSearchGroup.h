//
//  BDSKSearchGroup.h
//  Bibdesk
//
//  Created by Adam Maxwell on 12/23/06.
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

#import <Cocoa/Cocoa.h>
#import "BDSKExternalGroup.h"

NS_ASSUME_NONNULL_BEGIN

extern NSString * const BDSKSearchGroupEntrez;
extern NSString * const BDSKSearchGroupSRU;
extern NSString * const BDSKSearchGroupZoom;
extern NSString * const BDSKSearchGroupISI;
extern NSString * const BDSKSearchGroupDBLP;

extern NSString * const BDSKSearchGroupURLScheme;

@class BDSKServerInfo;

@protocol BDSKSearchGroup <BDSKOwner>
- (void)addPublications:(nullable NSArray<BibItem *> *)pubs;
@end

@protocol BDSKSearchGroupServer <NSObject>
- (instancetype)initWithGroup:(id<BDSKSearchGroup>)aGroup serverInfo:(BDSKServerInfo *)info;
@property (nonatomic, readonly) NSString *type;
@property (nonatomic, copy) BDSKServerInfo *serverInfo;
@property (nonatomic, readonly) NSInteger numberOfAvailableResults;
@property (nonatomic, readonly) NSInteger numberOfFetchedResults;
@property (nonatomic, readonly) BOOL failedDownload;
@property (nonatomic, nullable, readonly) NSString *errorMessage;
@property (nonatomic, readonly, getter=isRetrieving) BOOL retrieving;
@property (nonatomic, nullable, readonly) NSFormatter *searchStringFormatter;
- (void)retrieveWithSearchTerm:(nullable NSString *)aSearchTerm;
- (void)reset;
- (void)terminate;
@end

@interface BDSKSearchGroup : BDSKExternalGroup <BDSKSearchGroup, NSFilePromiseProviderDelegate> {
    NSString *searchTerm; // passed in by caller
    NSArray<NSString *> *history;
    id<BDSKSearchGroupServer> server;
}

- (instancetype)initWithServerInfo:(BDSKServerInfo *)info searchTerm:(nullable NSString *)string NS_DESIGNATED_INITIALIZER;
- (instancetype)initWithURL:(NSURL *)bdsksearchURL;

@property (nonatomic, readonly) NSString *type;
@property (nonatomic, copy) BDSKServerInfo *serverInfo;
@property (nonatomic, nullable, copy) NSString *searchTerm;
@property (nonatomic, nullable, copy) NSArray<NSString *> *history;

@property (nonatomic, readonly) NSInteger numberOfAvailableResults;
@property (nonatomic, nullable, readonly) NSString *errorMessage;
@property (nonatomic, readonly) BOOL hasMoreResults;

- (void)search;

@property (nonatomic, nullable, readonly) NSFormatter *searchStringFormatter;

+ (NSDictionary<NSString *, id> *)dictionaryWithBdsksearchURL:(NSURL *)bdsksearchURL;

@end

#pragma mark -

@interface BDSKGroupSearch : NSObject <BDSKSearchGroup> {
    BDSKMacroResolver *macroResolver;
    NSArray<BibItem *> *publications;
    id<BDSKSearchGroupServer> server;
    BOOL importFinished;
    void(^completionHandler)(NSArray<BibItem *> *);
    id strongSelf;
}

+ (void)searchUsingSearchTerm:(NSString *)searchTerm serverInfo:(BDSKServerInfo *)serverInfo macroResolver:(BDSKMacroResolver *)macroResolver completionHandler:(void(^)(NSArray<BibItem *> * _Nullable publications))completionHandler;

- (instancetype)initWithMacroResolver:(BDSKMacroResolver *)aMacroResolver NS_DESIGNATED_INITIALIZER;
- (instancetype)init NS_UNAVAILABLE;
- (void)searchUsingSearchTerm:(NSString *)searchTerm serverInfo:(BDSKServerInfo *)serverInfo completionHandler:(void(^)(NSArray<BibItem *> * _Nullable publications))aCompletionHandler;

@end

NS_ASSUME_NONNULL_END
