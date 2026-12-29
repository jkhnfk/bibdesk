//
//  BDSKItemDownload.h
//  BibDesk
//
//  Created by Christiaan Hofman on 01/07/2019.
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
#import "BDSKDownloader.h"

NS_ASSUME_NONNULL_BEGIN

typedef NS_OPTIONS(NSUInteger, BDSKDownloadOption) {
    BDSKDownloadDefault = 0,
    BDSKDownloadReplace = 1 << 0,
    BDSKDownloadCheckType = 1 << 1,
};

@protocol BDSKItemDownloadDelegate;

@class BDSKLinkedFile;

@interface BDSKItemDownload : NSObject <BDSKDownloadDelegate> {
    __weak id <BDSKItemDownloadDelegate> delegate;
    BDSKDownload *download;
    BDSKLinkedFile *linkedFile;
    NSURL *URL;
    NSUInteger index;
    BDSKDownloadOption options;
    int64_t expectedLength, receivedLength;
    NSURL *fileURL;
}

@property (nonatomic, nullable, weak) id <BDSKItemDownloadDelegate> delegate;
@property (nonatomic, nullable, readonly) BDSKLinkedFile *linkedFile;
@property (nonatomic, readonly) NSURL *URL;
@property (nonatomic, nullable, readonly) NSURLResponse *response;
@property (nonatomic) NSUInteger index;
@property (nonatomic, readonly) BDSKDownloadOption options;
@property (nonatomic, readonly) double progress;
@property (nonatomic, nullable, readonly) NSURL *fileURL;

- (instancetype)initWithLinkedFile:(BDSKLinkedFile *)aLinkedFile atIndex:(NSUInteger)anIndex options:(BDSKDownloadOption)anOptions NS_DESIGNATED_INITIALIZER;
- (instancetype)initWithURL:(NSURL *)aURL options:(BDSKDownloadOption)anOptions NS_DESIGNATED_INITIALIZER;
- (instancetype)init NS_UNAVAILABLE;

- (void)start;
- (void)cancel;

@end

@protocol BDSKItemDownloadDelegate <NSObject>

- (void)itemDownloadDidStart:(BDSKItemDownload *)download;
- (void)itemDownloadDidUpdate:(BDSKItemDownload *)download;
- (void)itemDownloadDidFinish:(BDSKItemDownload *)download;
- (nullable NSWindow *)itemDownloadWindowForSheet:(BDSKItemDownload *)download;

@end

NS_ASSUME_NONNULL_END
