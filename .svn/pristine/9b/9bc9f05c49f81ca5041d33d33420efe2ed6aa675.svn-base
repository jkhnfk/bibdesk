//
//  BDSKAsynchronousWebParser.h
//  BibDesk
//
//  Created by Christiaan on 16/02/2018.
/*
 This software is Copyright (c) 2018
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
#import "BDSKWebParser.h"

NS_ASSUME_NONNULL_BEGIN

@class BDSKCitationDownload;

@protocol BDSKCitationDownloadDelegate <NSObject>
- (void)downloadDidFinish:(BDSKCitationDownload *)download;
- (nullable NSWindow *)citationDownloadWindowForAuthenticationSheet:(BDSKCitationDownload *)download;
@end

#pragma mark -

@class BibItem;

@interface BDSKAsynchronousWebParser : BDSKWebParser <BDSKCitationDownloadDelegate> {
    NSMutableArray<BDSKCitationDownload *> *downloads;
}

// A default implementation of -startCitationDownloads and +canParseDocument:fromURL:
// relies on the implementation of the following subclass specific class methods:

// An XPath to find a link(s) to bibTeX data, or an identifier that allows creating a URL
+ (NSString *)citationNodeXPath;
// Cet the URL string pointing to the bibTeX data from the node found by citationNodeXPath
// Can be a relative URL, which is completed using the URL of the web page
// By default returns the href attribute of the node
+ (nullable NSString *)citationURLStringFromNode:(DOMNode *)node;

// Subclasses can also override -startCitationDownloads adding downloads themselves using the following
- (void)addDownloadWithRequest:(NSURLRequest *)request contextInfo:(nullable id)contextInfo;

// Main method to get items from the downloaded citations
// The default parses the bibtex string returned from -bibTeXStringFromDownload: for a single item
// Subclasses can also override this for custom handling of the download data
- (nullable NSArray<BibItem *> *)itemsFromDownload:(BDSKCitationDownload *)download error:(NSError **)outError;

// Helper method to return the bibtex string from the download, defaults to the string property
// Subclasses can override this to do some cleaning
- (nullable NSString *)bibTeXStringFromDownload:(BDSKCitationDownload *)download;

@end

#pragma mark -

@class BDSKDownload;

@interface BDSKCitationDownload : NSObject {
    BDSKDownload *download;
    __weak id<BDSKCitationDownloadDelegate> delegate;
    NSURLRequest *request;
    NSError *error;
    id contextInfo;
}

- (instancetype)initWithRequest:(NSURLRequest *)aRequest delegate:(nullable id<BDSKCitationDownloadDelegate>)aDelegate contextInfo:(nullable id)aContextInfo NS_DESIGNATED_INITIALIZER;
- (instancetype)init NS_UNAVAILABLE;

@property (nonatomic, readonly) NSURL *URL;
@property (nonatomic, nullable, readonly) NSData *data;
@property (nonatomic, nullable, readonly) NSString *string;
@property (nonatomic, nullable, readonly) NSError *error;
@property (nonatomic, nullable, readonly) id contextInfo;

- (void)start;
- (void)cancel;

@end

NS_ASSUME_NONNULL_END
