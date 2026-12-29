//
//  BDSKDownloadManager.h
//  Bibdesk
//
//  Created by Christiaan Hofman on 10/14/10.
/*
 This software is Copyright (c) 2010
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

extern NSNotificationName const BDSKDownloadsDidChangeNotification;

@class BDSKWebDownload;

@protocol WebDownloadDelegate, WKDownloadDelegate, BDSKDownloadDelegate;

@interface BDSKDownloadManager : NSObject {
    NSMutableArray<BDSKWebDownload *> *downloads;
    id<WebDownloadDelegate> webDownloadDelegate;
    id<WKDownloadDelegate> wkDownloadDelegate;
    id<BDSKDownloadDelegate> bdskDownloadDelegate;
}

@property (class, nonatomic, readonly) BDSKDownloadManager *sharedManager;

@property (nonatomic) NSArray<BDSKWebDownload *> *downloads;

@property (nonatomic, readonly) id<WebDownloadDelegate> webDownloadDelegate;
@property (nonatomic, readonly) id<WKDownloadDelegate> wkDownloadDelegate;
@property (nonatomic, readonly) id<BDSKDownloadDelegate> bdskDownloadDelegate;

@property (nonatomic) BOOL removeFinishedDownloads, removeFailedDownloads;

- (void)clear;
- (void)cancel:(NSInteger)uniqueID;
- (void)remove:(NSInteger)uniqueID;

- (void)addDownload:(id)download request:(NSURLRequest *)request forView:(nullable NSView *)view;

@end

#pragma mark -

typedef NS_ENUM(NSInteger, BDSKDownloadStatus) {
    BDSKDownloadStatusDownloading,
    BDSKDownloadStatusFinished,
    BDSKDownloadStatusFailed
};

@interface BDSKWebDownload : NSObject {
    NSInteger uniqueID;
    NSURL *URL;
    NSURL *fileURL;
    NSURL *tempFileURL;
    NSString *suggestedFilename;
    BDSKDownloadStatus status;
    id download;
    NSDate *date;
    __weak NSView *view;
}

- (instancetype)initWithDownload:(id)aDownload URL:(NSURL *)aURL forView:(nullable NSView *)aView NS_DESIGNATED_INITIALIZER;
- (instancetype)init NS_UNAVAILABLE;

@property (nonatomic, readonly) id download;
@property (nonatomic, readonly) NSInteger uniqueID;
@property (nonatomic, readonly) NSURL *URL;
@property (nonatomic, nullable, readonly) NSView *view;
@property (nonatomic, nullable, strong) NSURL *fileURL;
@property (nonatomic, nullable, readonly) NSString *fileName;
@property (nonatomic, nullable, strong) NSURL *tempFileURL;
@property (nonatomic, nullable, strong) NSString *suggestedFilename;
@property (nonatomic) BDSKDownloadStatus status;
@property (nonatomic, nullable, readonly) NSString *dateDescription;

@end

NS_ASSUME_NONNULL_END
