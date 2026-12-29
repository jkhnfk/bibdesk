//
//  BDSKDownloader.m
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

#import "BDSKDownloader.h"
#import "BDSKAuthenticationHandler.h"
#import "NSFileManager_BDSKExtensions.h"
#import "BDSKBibDeskProtocol.h"


@interface BDSKDownload ()

- (void)_didCompleteWithError:(NSError *)error;
- (void)_didReceiveExpectedContentLength:(int64_t)expectedContentLength;
- (void)_didReceiveDataOfLength:(uint64_t)length;
- (void)_didReceiveChallenge:(NSURLAuthenticationChallenge *)challenge completionHandler:(void (^)(NSURLSessionAuthChallengeDisposition disposition, NSURLCredential *credential))completionHandler;
- (void)_decideDestinationWithSuggestedFilename:(NSString *)suggestedFileName completionHandler:(void (^)(NSURL *destinationURL))completionHandler;

@end

@implementation BDSKDownloader

+ (BDSKDownloader *)sharedDownloader{
    static BDSKDownloader *sharedDownloader = nil;
    if (sharedDownloader == nil) {
        sharedDownloader = [[self alloc] init];
    }
    return sharedDownloader;
}

- (instancetype)init {
    self = [super init];
    if (self) {
        downloads = [[NSMapTable alloc] initWithKeyOptions:NSPointerFunctionsStrongMemory | NSPointerFunctionsObjectPersonality valueOptions:NSPointerFunctionsStrongMemory | NSPointerFunctionsObjectPersonality capacity:0];
    }
    return self;
}

- (NSURLSession *)session {
    if (session == nil) {
        NSURLSessionConfiguration *sessionConfiguration = [NSURLSessionConfiguration defaultSessionConfiguration];
        [sessionConfiguration setProtocolClasses:[[sessionConfiguration protocolClasses] arrayByAddingObject:[BDSKBibDeskProtocol class]]];
        session = [NSURLSession
                   sessionWithConfiguration:sessionConfiguration
                   delegate:self
                   delegateQueue:[NSOperationQueue mainQueue]];
    }
    return session;
}

- (BDSKDownload *)addDownloadWithTask:(NSURLSessionTask *)task delegate:(id <BDSKDownloadDelegate>)delegate {
    BDSKDownload *download = [[BDSKDownload alloc] initWithTask:task delegate:delegate];
    [downloads setObject:download forKey:task];
    return download;
}

- (BDSKDownload *)downloadForTask:(NSURLSessionTask *)task {
    return [downloads objectForKey:task];
}

- (void)cleanupDownload:(BDSKDownload *)download {
    NSURLSessionTask *task = [download task];
    if (task) {
        [task cancel];
        [downloads removeObjectForKey:task];
    }
}

#pragma mark API

- (BDSKDownload *)startFileDownloadWithRequest:(NSURLRequest *)request delegate:(id <BDSKDownloadDelegate>)delegate {
    NSURLSessionTask *task = [[self session] downloadTaskWithRequest:request];
    BDSKDownload *download = [self addDownloadWithTask:task delegate:delegate];
    [task resume];
    return download;
}

- (BDSKDownload *)startDataDownloadWithRequest:(NSURLRequest *)request delegate:(id <BDSKDownloadDelegate>)delegate {
    NSURLSessionTask *task = [[self session] dataTaskWithRequest:request];
    BDSKDownload *download = [self addDownloadWithTask:task delegate:delegate];
    [task resume];
    return download;
}

- (NSData *)downloadDataWithRequest:(NSURLRequest *)request returningResponse:(NSURLResponse **)response error:(NSError **)error {
    __block NSURLResponse *returnResponse = nil;
    __block NSError *returnError = nil;
    __block NSData *returnData = nil;
    __block BOOL downloadFinished = NO;
    
    [[[self session] dataTaskWithRequest:request completionHandler:^(NSData *aData, NSURLResponse *aResponse, NSError *aError){
        if (aData) {
            returnData = aData;
            if (request)
                returnResponse = aResponse;
        } else if (error) {
            returnError = aError;
        }
        downloadFinished = YES;
    }] resume];
    
    NSRunLoop *runLoop = [NSRunLoop currentRunLoop];
    while (downloadFinished == NO && [runLoop runMode:NSDefaultRunLoopMode beforeDate:[NSDate distantFuture]]);

    if (response)
        *response = returnResponse;
    if (error)
        *error = returnError;
    
    return returnData;
}

- (NSURLSessionTask *)downloadDataWithRequest:(NSURLRequest *)request completionHandler:(void (^)(NSData *data, NSURLResponse *response, NSError *error))completionHandler {
    NSURLSessionTask *task = [[self session] dataTaskWithRequest:request completionHandler:completionHandler];
    [task resume];
    return task;
}

#pragma mark NSURLSessionDownloadTaskDelegate

- (void)URLSession:(NSURLSession *)aSession downloadTask:(NSURLSessionDownloadTask *)task didFinishDownloadingToURL:(NSURL *)location {
    BDSKDownload *download = [self downloadForTask:task];
    NSString *filename = [[task response] suggestedFilename] ?: [location lastPathComponent];
    
    NSString *disposition = [[task originalRequest] valueForHTTPHeaderField:@"Content-Disposition"];
    if ([disposition hasPrefix:@"attachment; filename*=UTF-8''"]) {
        disposition = [disposition substringFromIndex:29];
        if ([disposition length])
            filename = [disposition stringByRemovingPercentEncoding];
    } else if ([disposition hasPrefix:@"attachment; filename="]) {
        disposition = [disposition substringFromIndex:21];
        if ([disposition hasPrefix:@"\""] && [disposition hasSuffix:@"\""])
            disposition = [disposition substringWithRange:NSMakeRange(1, [disposition length] - 2)];
        if ([disposition length])
            filename = disposition;
    }
    
    __block NSURL *locationURL = location;
    
    [download _decideDestinationWithSuggestedFilename:filename completionHandler:^(NSURL *destinationURL){
        if (destinationURL == nil) {
            NSError *error = [NSError errorWithDomain:NSURLErrorDomain code:NSURLErrorCancelled userInfo:nil];
            [download _didCompleteWithError:error];
            [self cleanupDownload:download];
            if (locationURL != location)
                [[NSFileManager defaultManager] removeItemAtURL:locationURL error:NULL];
        } else {
            NSError *error = nil;
            NSFileManager *fm = [NSFileManager defaultManager];
            if ([[destinationURL URLByDeletingLastPathComponent] checkResourceIsReachableAndReturnError:NULL] == NO) {
                [fm createDirectoryAtPath:[[destinationURL URLByDeletingLastPathComponent] path] withIntermediateDirectories:YES attributes:nil error:NULL];
            }
            if ([fm moveItemAtURL:locationURL toURL:destinationURL error:&error]) {
                [download _didCompleteWithError:nil];
            } else {
                [download _didCompleteWithError:error];
                [self cleanupDownload:download];
            }
        }
        locationURL = nil;
    }];
    
    if (locationURL) {
        // finish before completionHandler was called, move the file to a tmp location or it will be deleted
        locationURL = [[NSFileManager defaultManager] uniqueTemporaryDirectoryURLWithBasename:filename];
        if ([[NSFileManager defaultManager] moveItemAtURL:location toURL:locationURL error:NULL] == NO)
            locationURL = location;
    }
}

- (void)URLSession:(NSURLSession *)aSession downloadTask:(NSURLSessionDownloadTask *)task didWriteData:(int64_t)bytesWritten totalBytesWritten:(int64_t)totalBytesWritten totalBytesExpectedToWrite:(int64_t)totalBytesExpectedToWrite {
    BDSKDownload *download = [self downloadForTask:task];
    if ([download receivedExpectedBytes] == NO) {
        [download setReceivedExpectedBytes:YES];
        [download _didReceiveExpectedContentLength:totalBytesExpectedToWrite];
    }
    
    if (bytesWritten >= 0) {
        [download _didReceiveDataOfLength:(uint64_t)bytesWritten];
    }
}

#pragma mark NSURLSessionDataTaskDelegate

- (void)URLSession:(NSURLSession *)session dataTask:(NSURLSessionDataTask *)task didReceiveResponse:(NSURLResponse *)response completionHandler:(void (^)(NSURLSessionResponseDisposition disposition))completionHandler {
    BDSKDownload *download = [self downloadForTask:task];
    [download _didReceiveExpectedContentLength:[response expectedContentLength]];
    // the delegeate may have cancelled the task, in that case don't call the callback
    if ([self downloadForTask:task])
        completionHandler(NSURLSessionResponseAllow);
}

- (void)URLSession:(NSURLSession *)aSession dataTask:(NSURLSessionDataTask *)task didReceiveData:(NSData *)data {
    BDSKDownload *download = [self downloadForTask:task];
    if ([download data] == nil)
        [download setData:[NSMutableData dataWithData:data]];
    else
        [[download data] appendData:data];
    [download _didReceiveDataOfLength:[data length]];
}

#pragma mark NSURLSessionTaskDelegate

- (void)URLSession:(NSURLSession *)aSession task:(NSURLSessionTask *)task didReceiveChallenge:(NSURLAuthenticationChallenge *)challenge completionHandler:(void (^)(NSURLSessionAuthChallengeDisposition disposition, NSURLCredential *credential))completionHandler {
    BDSKDownload *download = [self downloadForTask:task];
    [download _didReceiveChallenge:challenge completionHandler:completionHandler];
}

- (void)URLSession:(NSURLSession *)aSession task:(NSURLSessionTask *)task didCompleteWithError:(NSError *)error {
    BDSKDownload *download = [self downloadForTask:task];
    if (error || [task isKindOfClass:[NSURLSessionDataTask class]]) {
        [download _didCompleteWithError:error];
    }
    [self cleanupDownload:download];
}

#pragma mark NSURLSessionDelegate

// we need to implement this to avoid it being forwarded to the task specific delegate method
- (void)URLSession:(NSURLSession *)aSession didReceiveChallenge:(NSURLAuthenticationChallenge *)challenge completionHandler:(void (^)(NSURLSessionAuthChallengeDisposition disposition, NSURLCredential *credential))completionHandler {
    completionHandler(NSURLSessionAuthChallengePerformDefaultHandling, nil);
}


@end

#pragma mark -

@implementation BDSKDownload

@synthesize delegate, task, data, receivedExpectedBytes;
@dynamic response;

- (instancetype)initWithTask:(NSURLSessionTask *)aTask delegate:(id<BDSKDownloadDelegate>)aDelegate {
    self = [super init];
    if (self) {
        task = aTask;
        delegate = aDelegate;
    }
    return self;
}

- (NSURLResponse *)response {
    return [[self task] response];
}

- (void)cancel {
    [[BDSKDownloader sharedDownloader] cleanupDownload:self];
}

#pragma mark Delegate interaction

- (void)_didCompleteWithError:(NSError *)error {
    [delegate download:self didCompleteWithError:error];
}

- (void)_didReceiveExpectedContentLength:(int64_t)expectedContentLength {
    if ([delegate respondsToSelector:@selector(download:didReceiveExpectedContentLength:)]) {
        [delegate download:self didReceiveExpectedContentLength:expectedContentLength];
    }
}

- (void)_didReceiveDataOfLength:(uint64_t)length {
    if ([delegate respondsToSelector:@selector(download:didReceiveDataOfLength:)]) {
        [delegate download:self didReceiveDataOfLength:length];
    }
}

- (void)_didReceiveChallenge:(NSURLAuthenticationChallenge *)challenge completionHandler:(void (^)(NSURLSessionAuthChallengeDisposition disposition, NSURLCredential *credential))completionHandler {
    if ([delegate respondsToSelector:@selector(download:didReceiveChallenge:completionHandler:)]) {
        [delegate download:self didReceiveChallenge:challenge completionHandler:completionHandler];
    } else {
        NSWindow *window = nil;
        if ([delegate respondsToSelector:@selector(downloadWindowForAuthenticationSheet:)]) {
            window = [delegate downloadWindowForAuthenticationSheet:self];
        }
        [[BDSKAuthenticationHandler sharedHandler] startAuthentication:challenge window:window completionHandler:completionHandler];
    }
}

- (void)_decideDestinationWithSuggestedFilename:(NSString *)suggestedFileName completionHandler:(void (^)(NSURL *destinationURL))completionHandler {
    if ([delegate respondsToSelector:@selector(download:decideDestinationWithSuggestedFilename:completionHandler:)]) {
        [delegate download:self decideDestinationWithSuggestedFilename:suggestedFileName completionHandler:completionHandler];
    } else {
        NSURL *destinationURL = [[NSFileManager defaultManager] temporaryFileURLWithBasename:suggestedFileName];
        completionHandler(destinationURL);
    }
}

@end

