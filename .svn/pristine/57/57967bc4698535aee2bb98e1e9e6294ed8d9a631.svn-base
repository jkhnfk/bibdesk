//
//  BDSKURLGroup.m
//  Bibdesk
//
//  Created by Adam Maxwell on 10/17/06.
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

#import "BDSKURLGroup.h"
#import <WebKit/WebKit.h>
#import "BDSKBibTeXParser.h"
#import "BDSKWebOfScienceParser.h"
#import "BDSKSharedGroup.h"
#import "BDSKAppController.h"
#import "NSString_BDSKExtensions.h"
#import "NSURL_BDSKExtensions.h"
#import "BDSKStringParser.h"
#import "NSError_BDSKExtensions.h"
#import "NSImage_BDSKExtensions.h"
#import "BDSKPublicationsArray.h"
#import "NSFileManager_BDSKExtensions.h"
#import "BibItem.h"
#import "BDSKMacroResolver.h"
#import "BibDocument.h"

@implementation BDSKURLGroup

@synthesize URL;

// old designated initializer
- (instancetype)initWithName:(NSString *)aName;
{
    self = nil;
    return self;
}

- (instancetype)initWithURL:(NSURL *)aURL;
{
    self = [self initWithName:nil URL:aURL];
    return self;
}

// designated initializer
- (instancetype)initWithName:(NSString *)aName URL:(NSURL *)aURL;
{
    NSParameterAssert(aURL != nil);
    if(self = [super initWithName:aName ?: [aURL lastPathComponent]]){
        URL = [aURL copy];
        isRetrieving = NO;
        failedDownload = NO;
        download = nil;
    }
    
    return self;
}

- (instancetype)initWithDictionary:(NSDictionary *)groupDict {
    NSString *aName = [[groupDict objectForKey:@"group name"] stringByUnescapingGroupPlistEntities];
    NSURL *anURL = [NSURL URLWithString:[groupDict objectForKey:@"URL"]];
    self = [self initWithName:aName URL:anURL];
    return self;
}

- (NSDictionary *)dictionaryValue {
    NSString *aName = [[[self name] description] stringByEscapingGroupPlistEntities];
    NSString *anURL = [[self URL] absoluteString];
    return [NSDictionary dictionaryWithObjectsAndKeys:aName, @"group name", anURL, @"URL", nil];
}

- (id)copyWithZone:(NSZone *)aZone {
	return [[[self class] alloc] initWithName:name URL:URL];
}

- (void)dealloc;
{
    // should always be on the main thread, see BibDocument, but be sure
    BDSKENSURE_MAIN_THREAD(
        [self stopRetrieving];
        if ([URL isFileURL] == NO && fileURL)
            [[NSFileManager defaultManager] removeItemAtURL:fileURL error:NULL];
    );
}

- (void)stopRetrieving;
{
    [download cancel];
    download = nil;
    isRetrieving = NO;
}

// Logging

- (NSString *)description;
{
    return [NSString stringWithFormat:@"<%@ %p>: {\n\tis downloading: %@\n\tname: %@\n\tURL: %@\n }", [self class], self, (isRetrieving ? @"yes" : @"no"), name, [self URL]];
}

#pragma mark Downloading

- (void)getPublications {
    isRetrieving = NO;
    failedDownload = NO;
    
    NSError *error = nil;
    
    // tried using -[NSString stringWithContentsOfFile:usedEncoding:error:] but it fails too often
    NSString *contentString = [NSString stringWithContentsOfURL:fileURL guessedEncoding:0];
    NSArray *pubs = nil;
    NSMapTable *macros = nil;
    if (nil == contentString) {
        failedDownload = YES;
        [self setErrorMessage:NSLocalizedString(@"Unable to find content", @"Error description")];
        [[self macroResolver] setMacroDefinitions:nil];
        // redraw and stop spinner
        [self notifyUpdate];
    } else {
        BDSKStringType type = [contentString contentStringType];
        if (type == BDSKStringTypeBibTeX) {
            pubs = [BDSKBibTeXParser itemsFromData:[contentString dataUsingEncoding:NSUTF8StringEncoding] macros:&macros filePath:[fileURL path] owner:self encoding:NSUTF8StringEncoding error:&error];
        } else if (type != BDSKStringTypeUnknown && type != BDSKStringTypeNoKeyBibTeX){
            pubs = [BDSKStringParser itemsFromString:contentString ofType:type error:&error];
        }
        if (pubs == nil || [error isLocalErrorWithCode:kBDSKBibTeXParserFailed]) {
            failedDownload = YES;
            [self setErrorMessage:[error localizedDescription] ?: NSLocalizedString(@"URL did not return BibTeX", @"Error description")];
            [[self macroResolver] setMacroDefinitions:nil];
            // redraw and stop spinner
            [self notifyUpdate];
        } else {
            [[self macroResolver] setMacroDefinitions:macros];
            [self setPublications:pubs];
        }
    }
}

- (void)retrievePublications;
{
    NSURL *theURL = [self URL];
    if ([theURL isFileURL]) {
        theURL = [theURL fileURLByStrictlyResolvingAliases];
        BOOL isDir = NO;
        if([[NSFileManager defaultManager] fileExistsAtPath:[theURL path] isDirectory:&isDir] && NO == isDir){
            if (theURL != fileURL) {
                fileURL = [theURL copy];
            }
            [self getPublications];
        } else {
            NSMutableDictionary *userInfo = [NSMutableDictionary dictionary];
            if (isDir)
                [userInfo setValue:NSLocalizedString(@"URL points to a directory instead of a file", @"Error description") forKey:NSLocalizedDescriptionKey];
            else
                [userInfo setValue:NSLocalizedString(@"The URL points to a file that does not exist", @"Error description") forKey:NSLocalizedDescriptionKey];
            [userInfo setValue:[theURL path] forKey:NSFilePathErrorKey];
            NSError *error = [NSError localErrorWithCode:kBDSKFileNotFound userInfo:userInfo];
            [download cancel];
            [self download:download didCompleteWithError:error];
        }
    } else {
        NSURLRequest *request = [NSURLRequest requestWithURL:theURL];
        // we use a WebDownload since it's supposed to add authentication dialog capability
        if ([self isRetrieving])
            [download cancel];
        isRetrieving = YES;
        download = [[BDSKDownloader sharedDownloader] startFileDownloadWithRequest:request delegate:self];
        // notify the table to redraw and start spinner
        [self notifyUpdate];
    }
}

- (void)wantsPublicationsImmediately:(BOOL)immediate {
    if ([self shouldRetrievePublications]) {
        if (immediate || [[self URL] isFileURL] == NO)
            [self retrievePublications];
        else
            dispatch_async(dispatch_get_main_queue(), ^{
                if ([self shouldRetrievePublications])
                    [self retrievePublications];
            });
    }
}

- (void)download:(BDSKDownload *)aDownload decideDestinationWithSuggestedFilename:(NSString *)destinationName completionHandler:(void (^)(NSURL *))completionHandler {
    NSURL *destinationURL = [[NSFileManager defaultManager] temporaryFileURLWithBasename:destinationName];
    fileURL = destinationURL;
    completionHandler(destinationURL);
}

- (void)download:(BDSKDownload *)aDownload didCompleteWithError:(NSError *)error
{
    if (error == nil) {
        
        [self getPublications];
        
        download = nil;
        
        [[NSFileManager defaultManager] removeItemAtURL:fileURL error:NULL];
        fileURL = nil;
        
    } else if ([[error domain] isEqualToString:NSURLErrorDomain] == NO || [error code] != NSURLErrorCancelled) {
        // calling -cancel may call this delegate method
        
        isRetrieving = NO;
        failedDownload = YES;
        [self setErrorMessage:[error localizedDescription]];
        
        download = nil;
        
        // redraw
        [self notifyUpdate];
    }
}

- (NSWindow *)downloadWindowForAuthenticationSheet:(BDSKDownload *)download {
    return [self windowForSheetForObject:self];
}

#pragma mark Accessors

- (BOOL)isRetrieving { return isRetrieving; }

- (BOOL)failedDownload { return failedDownload; }

- (void)setURL:(NSURL *)newURL;
{
    if (URL != newURL) {
		[[[self undoManager] prepareWithInvocationTarget:self] setURL:URL];
        
        if (name == nil || [name isEqualToString:[URL lastPathComponent]])
            [self setName:[newURL lastPathComponent]];
        
        if ([URL isFileURL] == NO && fileURL)
            [[NSFileManager defaultManager] removeItemAtURL:fileURL error:NULL];
        fileURL = nil;
        
        URL = [newURL copy];
        
        // get rid of any current pubs and notify the tableview to start progress indicators
        [self refresh];
    }
}

- (NSURL *)fileURL { return [URL isFileURL] ? fileURL : nil; }

- (NSString *)basePath { return [URL isFileURL] ? [[fileURL URLByDeletingLastPathComponent] path] : nil; }

- (NSString *)fileName { return [fileURL path]; }

// BDSKGroup overrides

- (NSImage *)icon {
    static NSImage *icon = nil;
    if (icon == nil) {
        NSImage *fileImage = [[NSWorkspace sharedWorkspace] iconForFileType:NSFileTypeForHFSTypeCode(kGenericDocumentIcon)];
        NSImage *networkImage = [NSImage imageNamed:NSImageNameNetwork];
        icon = [[NSImage alloc] initSmallBitmapWithDrawingHandler:^(NSRect rect){
            [fileImage drawInRect:rect];
            [networkImage drawInRect:NSInsetRect(rect, 0.25 * NSWidth(rect), 0.25 * NSHeight(rect)) fromRect:NSZeroRect operation:NSCompositingOperationMultiply fraction:1.0];
        }];
        [icon setAccessibilityDescription:NSLocalizedString(@"external file group", @"Accessibility description")];
    }
    return icon;
}

- (BDSKGroupType)groupType { return BDSKURLGroupType; }

@end
