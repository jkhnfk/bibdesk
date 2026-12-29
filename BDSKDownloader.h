//
//  BDSKDownloader.h
//  BibDesk
//
//  Created by Christiaan on 14/03/2019.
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

#import <Cocoa/Cocoa.h>

NS_ASSUME_NONNULL_BEGIN

@class BDSKDownload;
@protocol  BDSKDownloadDelegate;

@interface BDSKDownloader : NSObject <NSURLSessionDelegate> {
    NSMapTable<NSURLSessionTask *, BDSKDownload *> *downloads;
    NSURLSession *session;
}

@property (class, nonatomic, readonly) BDSKDownloader *sharedDownloader;

- (BDSKDownload *)startFileDownloadWithRequest:(NSURLRequest *)request delegate:(id <BDSKDownloadDelegate>)aDelegate;
- (BDSKDownload *)startDataDownloadWithRequest:(NSURLRequest *)request delegate:(id <BDSKDownloadDelegate>)aDelegate;

- (nullable NSData *)downloadDataWithRequest:(NSURLRequest *)request returningResponse:(NSURLResponse * _Nullable * _Nullable)response error:(NSError **)error;
- (NSURLSessionTask *)downloadDataWithRequest:(NSURLRequest *)request completionHandler:(void (^)(NSData * _Nullable data, NSURLResponse * _Nullable response, NSError * _Nullable error))completionHandler;

@end

#pragma mark -

@interface BDSKDownload : NSObject {
    NSURLSessionTask *task;
    NSMutableData *data;
    __weak id <BDSKDownloadDelegate> delegate;
    BOOL receivedExpectedBytes;
}

- (instancetype)initWithTask:(NSURLSessionTask *)task delegate:(id <BDSKDownloadDelegate>)delegate NS_DESIGNATED_INITIALIZER;
- (nullable instancetype)init NS_UNAVAILABLE;

@property (nonatomic, nullable, weak) id <BDSKDownloadDelegate> delegate;
@property (nonatomic, readonly) NSURLSessionTask *task;
@property (nonatomic, nullable, readonly) NSURLResponse *response;
@property (nonatomic, nullable, strong) NSMutableData *data;
@property (nonatomic) BOOL receivedExpectedBytes;

- (void)cancel;

@end

#pragma mark -

@protocol  BDSKDownloadDelegate <NSObject>

@required

- (void)download:(BDSKDownload *)download didCompleteWithError:(nullable NSError *)error;

@optional

// for file and data downloads
- (void)download:(BDSKDownload *)download didReceiveExpectedContentLength:(int64_t)expectedContentLength;
- (void)download:(BDSKDownload *)download didReceiveDataOfLength:(uint64_t)length;

- (void)download:(BDSKDownload *)download didReceiveChallenge:(NSURLAuthenticationChallenge *)challenge completionHandler:(void (^)(NSURLSessionAuthChallengeDisposition disposition, NSURLCredential * _Nullable credential))completionHandler;
- (NSWindow *)downloadWindowForAuthenticationSheet:(BDSKDownload *)download;

// only for file downloads
- (void)download:(BDSKDownload *)download decideDestinationWithSuggestedFilename:(NSString *)destinationName completionHandler:(void (^)(NSURL *_Nullable destinationURL))completionHandler;

@end

NS_ASSUME_NONNULL_END
