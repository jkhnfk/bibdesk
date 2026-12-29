//
//  FVDownload.m
//  FileView
//
//  Created by Adam Maxwell on 2/15/08.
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

#import "FVDownload.h"
#import <WebKit/WebKit.h>

/*
 FVDownload associates a URL/index combination, and stores the download destination (temp directory) for a given download, along with some other data (download progress, progress indicator rotation angle for indeterminate indicators).
 
 FVDownload can be used in a hashing collection.
 */

@interface FVDownload ()
@property (nonatomic) long long receivedLength;
@end

@implementation FVDownload

@synthesize delegate=_delegate;
@synthesize downloadURL=_downloadURL;
@synthesize indexInView=_indexInView;
@synthesize movedIndexInView=_movedIndexInView;
@synthesize replace=_replace;
@synthesize fileURL=_fileURL;
@synthesize expectedLength=_expectedLength;
@synthesize receivedLength=_receivedLength;
@dynamic currentProgress;

- (id)initWithDownloadURL:(NSURL *)aURL indexInView:(NSUInteger)indexInView replace:(BOOL)replace;
{
    NSParameterAssert(nil != aURL);
    NSParameterAssert(NSNotFound != indexInView);
    self = [super init];
    if (self) {
        _downloadURL = [aURL copy];
        _indexInView = indexInView;
        _movedIndexInView = NSNotFound;
        _replace = replace;
        _fileURL = nil;
        _expectedLength = 0;
        _receivedLength = 0;
    }
    return self;
}

- (CGFloat)currentProgress;
{
    // drawing doesn't like negative/nan/inf values!
    if (0 == _expectedLength)
        return 0;
    
    // some illusion of progress?
    if (NSURLResponseUnknownLength == _expectedLength)
        return NSURLResponseUnknownLength;
    
    CGFloat a = _receivedLength;
    CGFloat b = _expectedLength;
    return a / b;
}

- (NSUInteger)hash { return _indexInView; }
- (BOOL)isEqual:(FVDownload *)other
{ 
    return ([other isKindOfClass:[self class]] && [other->_downloadURL isEqual:_downloadURL] && other->_indexInView == _indexInView); 
}

- (void)setFileURL:(NSURL *)fileURL
{
    NSAssert1(nil == _fileURL, @"Error: attempt to set _fileURL when it is already set to %@", _fileURL);
    NSParameterAssert([fileURL isFileURL]);
    _fileURL = [fileURL copy];
}

- (void)incrementReceivedLengthBy:(NSUInteger)length;
{
    _receivedLength += length;
}

- (void)start
{
    NSAssert1(nil == _download, @"Error: already called -start on %@", self);
#pragma clang diagnostic push
#pragma clang diagnostic ignored "-Wdeprecated-declarations"
    _download = [[WebDownload alloc] initWithRequest:[NSURLRequest requestWithURL:[self downloadURL]] delegate:self];
#pragma clang diagnostic pop
}

- (void)cancel
{
    [_download cancel];
    _download = nil;
}

- (void)download:(NSURLDownload *)download decideDestinationWithSuggestedFilename:(NSString *)filename;
{
    if ([[self delegate] respondsToSelector:@selector(download:setDestinationWithSuggestedFilename:)])
        [[self delegate] download:self setDestinationWithSuggestedFilename:filename];
    NSURL *fileURL = [self fileURL];
    if (fileURL == nil)
        fileURL = [NSURL fileURLWithPath:[NSTemporaryDirectory() stringByAppendingPathComponent:filename]];
    NSFileManager *fm = [NSFileManager defaultManager];
    if ([fm fileExistsAtPath:[fileURL path]]) {
        NSString *basePath = [[fileURL URLByDeletingPathExtension] path];
        NSString *path = nil;
        NSString *extension = [fileURL pathExtension];
        NSUInteger i;
        for (i = 1;;++i) {
            path = [[basePath stringByAppendingFormat:@"-%lu", (unsigned long)i] stringByAppendingPathExtension:extension];
            if ([fm fileExistsAtPath:path] == NO)
                break;
        }
        fileURL = [NSURL fileURLWithPath:path];
    }
    [_download setDestination:[fileURL path] allowOverwrite:NO];
}

- (void)download:(NSURLDownload *)download didCreateDestination:(NSString *)path
{
    [self setFileURL:[NSURL fileURLWithPath:path]];
}

- (void)download:(NSURLDownload *)download didReceiveResponse:(NSURLResponse *)response;
{
    long long expectedLength = [response expectedContentLength];
    [self setExpectedLength:expectedLength];
    if ([[self delegate] respondsToSelector:@selector(downloadUpdated:)])
        [[self delegate] downloadUpdated:self];
}

- (void)download:(NSURLDownload *)download didReceiveDataOfLength:(NSUInteger)length;
{
    [self incrementReceivedLengthBy:length];
    if ([[self delegate] respondsToSelector:@selector(downloadUpdated:)])
        [[self delegate] downloadUpdated:self];
}

- (void)downloadDidFinish:(NSURLDownload *)download;
{
    if ([[self delegate] respondsToSelector:@selector(downloadFinished:)])
        [[self delegate] downloadFinished:self];
}

- (void)download:(NSURLDownload *)download didFailWithError:(NSError *)error;
{
    if ([[self delegate] respondsToSelector:@selector(downloadFailed:)])
        [[self delegate] downloadFailed:self];
}

- (NSWindow *)downloadWindowForAuthenticationSheet:(WebDownload *)download;
{
    if ([[self delegate] respondsToSelector:@selector(downloadWindowForSheet:)])
        return [[self delegate] downloadWindowForSheet:self];
    else
        return nil;
}

@end

