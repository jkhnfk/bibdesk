//
//  BDSKItemDownload.m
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

#import "BDSKItemDownload.h"
#import "BDSKLinkedFile.h"
#import "BDSKStringConstants.h"
#import "NSString_BDSKExtensions.h"
#import "NSFileManager_BDSKExtensions.h"

@implementation BDSKItemDownload

@synthesize delegate, linkedFile, URL, index, options, fileURL;
@dynamic response, progress;

- (instancetype)initWithURL:(NSURL *)aURL options:(BDSKDownloadOption)anOptions {
    self = [super init];
    if (self) {
        linkedFile = nil;
        URL = aURL;
        index = NSNotFound;
        options = anOptions;
        download = nil;
        expectedLength = 0;
        receivedLength = 0;
    }
    return self;
}

- (instancetype)initWithLinkedFile:(BDSKLinkedFile *)aLinkedFile atIndex:(NSUInteger)anIndex options:(BDSKDownloadOption)anOptions {
    self = [super init];
    if (self) {
        linkedFile = aLinkedFile;
        URL = [linkedFile URL];
        index = anIndex;
        options = anOptions;
        download = nil;
        expectedLength = 0;
        receivedLength = 0;
    }
    return self;
}

- (void)dealloc {
    [download cancel];
}

- (void)start {
    NSURLRequest *request = [NSURLRequest requestWithURL:[self URL]];
    download = [[BDSKDownloader sharedDownloader] startFileDownloadWithRequest:request delegate:self];
}

- (void)cancel {
    [download cancel];
    download = nil;
}

- (double)progress {
    return expectedLength > 0 ? (double)receivedLength / (double)expectedLength : (CGFloat)NSURLResponseUnknownLength;
}

- (NSURLResponse *)response {
    return [download response];
}

#pragma mark  BDSKDownloadDelegate

- (void)download:(BDSKDownload *)aDownload decideDestinationWithSuggestedFilename:(NSString *)destinationName completionHandler:(void (^)(NSURL *destinationURL))completionHandler {
    NSString *extension = [destinationName pathExtension];
    NSString *downloadsDirectory = [[[NSUserDefaults standardUserDefaults] stringForKey:BDSKDownloadsDirectoryKey] stringByExpandingTildeInPath];
    
    if (downloadsDirectory == nil)
        downloadsDirectory = [[[NSFileManager defaultManager] downloadFolderURL] path];
    
    BOOL isDir;
    BOOL downloadsDirExists = [[NSFileManager defaultManager] fileExistsAtPath:downloadsDirectory isDirectory:&isDir] && isDir;
    
    if ([NSString isEmptyString:extension] == NO && downloadsDirExists) {
        NSURL *destURL = [NSURL fileURLWithPath:[downloadsDirectory stringByAppendingPathComponent:destinationName] isDirectory:NO];
        if (destURL == nil)
            destURL = [NSURL fileURLWithPath:[NSTemporaryDirectory() stringByAppendingPathComponent:destinationName]];
        if ([destURL checkResourceIsReachableAndReturnError:NULL])
            destURL = [[NSFileManager defaultManager] uniqueFileURL:destURL];
        fileURL = destURL;
        completionHandler(destURL);
    } else {
        NSSavePanel *savePanel = [NSSavePanel savePanel];
        if ([NSString isEmptyString:extension] == NO)
            [savePanel setAllowedFileTypes:@[extension]];
        [savePanel setAllowsOtherFileTypes:YES];
        [savePanel setCanSelectHiddenExtension:YES];
        [savePanel setNameFieldStringValue:destinationName];
        if (downloadsDirExists)
            [savePanel setDirectoryURL:[NSURL fileURLWithPath:downloadsDirectory isDirectory:YES]];
        void (^handler)(NSModalResponse) = ^(NSModalResponse result){
            NSURL *destURL = result == NSModalResponseOK ? [savePanel URL] : nil;
            if (destURL == nil)
                destURL = [NSURL fileURLWithPath:[NSTemporaryDirectory() stringByAppendingPathComponent:destinationName]];
            if ([destURL checkResourceIsReachableAndReturnError:NULL])
                destURL = [[NSFileManager defaultManager] uniqueFileURL:destURL];
            fileURL = destURL;
            completionHandler(destURL);
        };
        NSWindow *window = [[self delegate] itemDownloadWindowForSheet:self];
        if (window)
            [savePanel beginSheetModalForWindow:window completionHandler:handler];
        else
            [savePanel beginWithCompletionHandler:handler];
    }
}

- (void)download:(BDSKDownload *)aDownload didReceiveExpectedContentLength:(int64_t)expectedContentLength {
    expectedLength = expectedContentLength;
    [[self delegate] itemDownloadDidStart:self];
}

- (void)download:(BDSKDownload *)aDownload didReceiveDataOfLength:(uint64_t)length {
    receivedLength += length;
    if (expectedLength > 0)
        [[self delegate] itemDownloadDidUpdate:self];
}

- (void)download:(BDSKDownload *)aDownload didCompleteWithError:(NSError *)error {
    if (error)
        NSLog(@"Linked file download failed: %@", error);
    download = nil;
    [[self delegate] itemDownloadDidFinish:self];
}

- (NSWindow *)downloadWindowForAuthenticationSheet:(BDSKDownload *)download {
    return [[self delegate] itemDownloadWindowForSheet:self];
}

@end
