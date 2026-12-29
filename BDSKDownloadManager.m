//
//  BDSKDownloadManager.m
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

#import "BDSKDownloadManager.h"
#import <WebKit/WebKit.h>
#import "BDSKDownloader.h"
#import "BDSKAuthenticationHandler.h"
#import "BDSKStringConstants.h"
#import "NSURL_BDSKExtensions.h"
#import "NSFileManager_BDSKExtensions.h"
#import "NSDate_BDSKExtensions.h"

#define BDSKRemoveFinishedDownloadsKey @"BDSKRemoveFinishedDownloads"
#define BDSKRemoveFailedDownloadsKey   @"BDSKRemoveFailedDownloads"

NSNotificationName const BDSKDownloadsDidChangeNotification = @"BDSKDownloadsDidChangeNotification";

#if MAC_OS_X_VERSION_MAX_ALLOWED < 110300
@protocol WKDownloadDelegate <NSObject>
@end
@interface WKDownload : NSObject <NSProgressReporting>
@property (nonatomic, readonly, nullable) NSURLRequest *originalRequest;
@property (nonatomic, readonly, weak) WKWebView *webView;
@property (nonatomic, weak) id <WKDownloadDelegate> delegate;
- (void)cancel:(void(^)(NSData * resumeData))completionHandler;
@end
#endif

#pragma mark -

@interface BDSKDownloadDelegate : NSObject {
    __weak BDSKDownloadManager *downloadManager;
}
- (instancetype)initWithDownloadManager:(BDSKDownloadManager *)aDownloadManager NS_DESIGNATED_INITIALIZER;
- (instancetype)init NS_UNAVAILABLE;
@end

@interface BDSKWebDownloadDelegate : BDSKDownloadDelegate <WebDownloadDelegate>
@end

@interface BDSKWkDownloadDelegate : BDSKDownloadDelegate <WKDownloadDelegate>
@end

@interface BDSKBdskDownloadDelegate : BDSKDownloadDelegate <BDSKDownloadDelegate>
@end

#pragma mark -

@implementation BDSKDownloadManager

@synthesize downloads;
@dynamic removeFinishedDownloads, removeFailedDownloads, webDownloadDelegate, wkDownloadDelegate, bdskDownloadDelegate;

+ (BDSKDownloadManager *)sharedManager {
    static BDSKDownloadManager *sharedManager = nil;
    if (sharedManager == nil)
        sharedManager = [[self alloc] init];
    return sharedManager;
}

- (instancetype)init {
    self = [super init];
    if (self) {
        downloads = [[NSMutableArray alloc] init];
    }
    return self;
}

- (BOOL)removeFinishedDownloads {
    return [[NSUserDefaults standardUserDefaults] boolForKey:BDSKRemoveFinishedDownloadsKey];
}

- (void)setRemoveFinishedDownloads:(BOOL)flag {
    [[NSUserDefaults standardUserDefaults] setBool:flag forKey:BDSKRemoveFinishedDownloadsKey];
}

- (BOOL)removeFailedDownloads {
    return [[NSUserDefaults standardUserDefaults] boolForKey:BDSKRemoveFailedDownloadsKey];
}

- (void)setRemoveFailedDownloads:(BOOL)flag {
    [[NSUserDefaults standardUserDefaults] setBool:flag forKey:BDSKRemoveFailedDownloadsKey];
}

- (void)notifyUpdate {
    [[NSNotificationCenter defaultCenter] postNotificationName:BDSKDownloadsDidChangeNotification object:self];
}

- (void)addDownload:(id)download request:(NSURLRequest *)request forView:(NSView *)view {
    [downloads addObject:[[BDSKWebDownload alloc] initWithDownload:download URL:[request URL] forView:view]];
    [self notifyUpdate];
}

- (BDSKWebDownload *)downloadWithUniqueID:(NSInteger)uniqueID {
    for (BDSKWebDownload *webDownload in downloads) {
        if ([webDownload uniqueID] == uniqueID)
            return webDownload;
    }
    return nil;
}

- (void)clear {
    NSIndexSet *indexes = [downloads indexesOfObjectsPassingTest:^BOOL(BDSKWebDownload *download, NSUInteger i, BOOL *stop){ return [download status] != BDSKDownloadStatusDownloading; }];
    if ([indexes count]) {
        [downloads removeObjectsAtIndexes:indexes];
        [self notifyUpdate];
    }
}

- (void)cancel:(NSInteger)uniqueID {
    BDSKWebDownload *webDownload = [self downloadWithUniqueID:uniqueID];
    if (webDownload && [webDownload status] == BDSKDownloadStatusDownloading) {
        id download = [webDownload download];
        if ([download respondsToSelector:@selector(cancel)])
            [download cancel];
        else if (@available(macOS 11.3, *))
            [(WKDownload *)download cancel:nil];
    }
}

- (void)remove:(NSInteger)uniqueID {
    BDSKWebDownload *webDownload = [self downloadWithUniqueID:uniqueID];
    if (webDownload && [webDownload status] != BDSKDownloadStatusDownloading) {
        [downloads removeObject:webDownload];
        [self notifyUpdate];
    }
}

+ (NSString *)webScriptNameForSelector:(SEL)aSelector {
    NSString *name = nil;
    if (aSelector == @selector(cancel:))
        name = @"cancel";
    else if (aSelector == @selector(remove:))
        name = @"remove";
    return name;
}
 
+ (BOOL)isSelectorExcludedFromWebScript:(SEL)aSelector {
    return (aSelector != @selector(clear) && aSelector != @selector(cancel:) && aSelector != @selector(remove:));
}
 
+ (BOOL)isKeyExcludedFromWebScript:(const char *)aKey {
    return 0 != strcmp(aKey, "removeFinishedDownloads") && 0 != strcmp(aKey, "removeFailedDownloads");
}

// This is necessary for web scripting to check the key for exposure, otherwise it will only check the ivar names instead
- (NSArray *)attributeKeys {
    return @[@"removeFinishedDownloads", @"removeFailedDownloads"];
}

- (NSString *)fontFamilyName { return [[NSFont systemFontOfSize:0.0] familyName]; }

#pragma mark Download delegate support

- (id<WebDownloadDelegate>)webDownloadDelegate {
    if (webDownloadDelegate == nil)
        webDownloadDelegate = [[BDSKWebDownloadDelegate alloc] initWithDownloadManager:self];
    return webDownloadDelegate;;
}

- (id<WKDownloadDelegate>)wkDownloadDelegate {
    if (wkDownloadDelegate == nil)
        wkDownloadDelegate = [[BDSKWkDownloadDelegate alloc] initWithDownloadManager:self];
    return wkDownloadDelegate;;
}

- (id<BDSKDownloadDelegate>)bdskDownloadDelegate {
    if (bdskDownloadDelegate == nil)
        bdskDownloadDelegate = [[BDSKBdskDownloadDelegate alloc] initWithDownloadManager:self];
    return bdskDownloadDelegate;;
}

- (BDSKWebDownload *)webDownloadForDownload:(id)download {
    for (BDSKWebDownload *webDownload in downloads) {
        if ([webDownload download] == download)
            return webDownload;
    }
    return nil;
}

- (void)download:(id)download didCompleteWithError:(NSError *)error {
    BDSKWebDownload *webDownload = [self webDownloadForDownload:download];
    if (webDownload == nil)
        return;
    
    NSURL *tmpURL = [webDownload tempFileURL];
    if (tmpURL) {
        if (error && [webDownload fileURL])
            [[NSFileManager defaultManager] moveItemAtURL:tmpURL toURL:[webDownload fileURL] error:NULL];
        else
            [[NSFileManager defaultManager] removeItemAtURL:tmpURL error:NULL];
    }
    
    [webDownload setStatus:error ? BDSKDownloadStatusFailed : BDSKDownloadStatusFinished];
    
    if ([[NSUserDefaults standardUserDefaults] boolForKey:(error ? BDSKRemoveFailedDownloadsKey : BDSKRemoveFinishedDownloadsKey)])
        [downloads removeObject:webDownload];
    
    [self notifyUpdate];
    
    if (error && ([[error domain] isEqualToString:NSURLErrorDomain] == NO || [error code] != NSURLErrorCancelled)) {
        NSString *errorDescription = [error localizedDescription] ?: NSLocalizedString(@"An error occured during download.", @"Informative text in alert dialog");
        NSAlert *alert = [[NSAlert alloc] init];
        [alert setMessageText:NSLocalizedString(@"Download Failed", @"Message in alert dialog when download failed")];
        [alert setInformativeText:errorDescription];
        [alert runModal];
    }
}

- (void)download:(id)download decideDestinationWithSuggestedFilename:(NSString *)filename modalForWindow:(NSWindow *)window completionHandler:(void (^)(NSURL * destinationURL))completionHandler {
    NSString *extension = [filename pathExtension];
   
    NSString *downloadsDirectory = [[[NSUserDefaults standardUserDefaults] stringForKey:BDSKDownloadsDirectoryKey] stringByExpandingTildeInPath];
    NSURL *downloadsURL = nil;
    if (downloadsDirectory)
        downloadsURL = [NSURL fileURLWithPath:downloadsDirectory isDirectory:YES];
    else
        downloadsURL = [[NSFileManager defaultManager] downloadFolderURL];
    
    NSSavePanel *sPanel = [NSSavePanel savePanel];
    if (NO == [extension isEqualToString:@""])
        [sPanel setAllowedFileTypes:@[extension]];
    [sPanel setAllowsOtherFileTypes:YES];
    [sPanel setCanSelectHiddenExtension:YES];
    [sPanel setNameFieldStringValue:filename];
    [sPanel setDirectoryURL:downloadsURL];
    
    void (^handler)(NSModalResponse) = ^(NSModalResponse result){
        NSURL *fileURL = nil;
        if (result == NSModalResponseOK) {
            BDSKWebDownload *webDownload = [self webDownloadForDownload:download];
            fileURL = [sPanel URL];
            [webDownload setFileURL:fileURL];
            // if a file exists, the user should have confirmed to overwrite
            if ([fileURL checkResourceIsReachableAndReturnError:NULL]) {
                NSURL *tmpURL = [[NSFileManager defaultManager] temporaryFileURLWithBasename:[fileURL lastPathComponent]];
                if ([[NSFileManager defaultManager] moveItemAtURL:fileURL toURL:tmpURL error:NULL])
                    [webDownload setTempFileURL:tmpURL];
            }
        }
        completionHandler(fileURL);
    };
    if (window == nil)
        window = [[[self webDownloadForDownload:download] view] window];
    if (window)
        [sPanel beginSheetModalForWindow:window completionHandler:handler];
    else
        [sPanel beginWithCompletionHandler:handler];
}

@end

#pragma mark -

@implementation BDSKWebDownload

@synthesize download, uniqueID, view, URL, fileURL, tempFileURL, status, suggestedFilename;
@dynamic fileName, dateDescription;

- (instancetype)initWithDownload:(id)aDownload URL:(NSURL *)aURL forView:(NSView *)aView {
    self = [super init];
    if (self) {
        static NSInteger currentUniqueID = 0;
        uniqueID = ++currentUniqueID;
        URL = aURL;
        view = aView;
        fileURL = nil;
        status = BDSKDownloadStatusDownloading;
        download = aDownload;
        suggestedFilename = nil;
        date = [NSDate date];
    }
    return self;
}

- (NSString *)fileName {
    NSString *fileName = [fileURL lastPathComponent];
    if (fileName == nil) {
        if (suggestedFilename) {
            fileName = suggestedFilename;
        } else if ([[URL path] length] > 1) {
            fileName = [URL lastPathComponent];
        } else {
            fileName = [URL host];
            if (fileName == nil)
                fileName = [[[URL resourceSpecifier] lastPathComponent] stringByRemovingPercentEncoding];
        }
    }
    return fileName;
}

- (NSString *)dateDescription {
    if ([[NSCalendar currentCalendar] isDateInToday:date])
        return [date shortTimeDescription];
    else if ([[NSCalendar currentCalendar] isDateInYesterday:date])
        return [NSString stringWithFormat:@"%@ %@", NSLocalizedString(@"Yesterday", @"Date description"), [date shortTimeDescription]];
    else
        return [NSString stringWithFormat:@"%@ %@", [date shortDateDescription], [date shortTimeDescription]];
}

- (void)setStatus:(BDSKDownloadStatus)newStatus {
    if (status != newStatus) {
        status = newStatus;
        if (status != BDSKDownloadStatusDownloading) {
            download = nil;
            suggestedFilename = nil;
            tempFileURL = nil;
            view = nil;
            if (status == BDSKDownloadStatusFailed)
                fileURL = nil;
        }
    }
}

@end

#pragma mark -

@implementation BDSKDownloadDelegate

- (instancetype)initWithDownloadManager:(BDSKDownloadManager *)aDownloadManager {
    self = [super init];
    if (self) {
        downloadManager = aDownloadManager;
    }
    return self;
}

@end

#pragma mark -

@implementation BDSKWebDownloadDelegate

- (void)downloadDidBegin:(NSURLDownload *)download {
    [downloadManager addDownload:download request:[download request] forView:nil];
}

- (void)downloadDidFinish:(NSURLDownload *)download {
    BDSKWebDownload *webDownload = [downloadManager webDownloadForDownload:download];
    NSString *filename = [webDownload suggestedFilename];
    NSURL *tmpFileURL = [webDownload tempFileURL];
    [webDownload setTempFileURL:nil];
    
    [downloadManager download:download decideDestinationWithSuggestedFilename:filename modalForWindow:nil completionHandler:^(NSURL *destinationURL){
        NSError *error = nil;
        if (destinationURL)
            [[NSFileManager defaultManager] moveItemAtURL:tmpFileURL toURL:destinationURL error:&error];
        else
            error = [NSError errorWithDomain:NSURLErrorDomain code:NSURLErrorCancelled userInfo:nil];
        [downloadManager download:download didCompleteWithError:error];
        if (error)
            [[NSFileManager defaultManager] removeItemAtURL:tmpFileURL error:NULL];
    }];
}

- (void)download:(NSURLDownload *)download didFailWithError:(NSError *)error {
    [[downloadManager webDownloadForDownload:download] setTempFileURL:nil];
    [downloadManager download:download didCompleteWithError:error];
}

- (void)download:(NSURLDownload *)download decideDestinationWithSuggestedFilename:(NSString *)filename {
    // delay actual destination choice, as this is not functional (anymore)
    // with a non-sync NSSavePanel the download never waited for it to finish,
    // but even with -runModal, WebDownload seems to ignore -setDestination:allowOverwrite:
    [[downloadManager webDownloadForDownload:download] setSuggestedFilename:filename];
}

- (void)download:(NSURLDownload *)download didCreateDestination:(NSString *)path {
    [[downloadManager webDownloadForDownload:download] setTempFileURL:[NSURL fileURLWithPath:path isDirectory:NO]];
}

- (BOOL)download:(NSURLDownload *)download shouldDecodeSourceDataOfMIMEType:(NSString *)encodingType {
    return YES;
}

@end

#pragma mark -

@implementation BDSKWkDownloadDelegate

- (void)downloadDidFinish:(WKDownload *)download API_AVAILABLE(macos(11.3)) {
    [downloadManager download:download didCompleteWithError:nil];
}

- (void)download:(WKDownload *)download didFailWithError:(NSError *)error resumeData:(NSData *)resumeData API_AVAILABLE(macos(11.3)) {
    [downloadManager download:download didCompleteWithError:error];
}

- (void)download:(WKDownload *)download decideDestinationUsingResponse:(NSURLResponse *)response suggestedFilename:(NSString *)filename completionHandler:(void (^)(NSURL * destinationURL))completionHandler API_AVAILABLE(macos(11.3)) {
    [downloadManager download:download decideDestinationWithSuggestedFilename:filename modalForWindow:[[download webView] window] completionHandler:completionHandler];
}

- (void)download:(WKDownload *)download didReceiveAuthenticationChallenge:(NSURLAuthenticationChallenge *)challenge completionHandler:(void (^)(NSURLSessionAuthChallengeDisposition, NSURLCredential *))completionHandler API_AVAILABLE(macos(11.3)) {
    [[BDSKAuthenticationHandler sharedHandler] startAuthentication:challenge window:[[download webView] window] completionHandler:completionHandler];
}

@end

#pragma mark -

@implementation BDSKBdskDownloadDelegate

- (void)download:(BDSKDownload *)download didCompleteWithError:(NSError *)error {
    [downloadManager download:download didCompleteWithError:error];
}

- (void)download:(BDSKDownload *)download decideDestinationWithSuggestedFilename:(NSString *)filename completionHandler:(void (^)(NSURL *destinationURL))completionHandler {
    [downloadManager download:download decideDestinationWithSuggestedFilename:filename modalForWindow:nil completionHandler:completionHandler];
}

@end
