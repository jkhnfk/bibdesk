//
//  BDSKWebParser.h
//  Bibdesk
//
//  Created by Christiaan Hofman on 4/2/07.
/*
 This software is Copyright (c) 2007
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
#import <WebKit/WebKit.h>
#import "BDSKOwnerProtocol.h"

NS_ASSUME_NONNULL_BEGIN

typedef NS_ENUM(NSInteger, BDSKParserFeature) {
    BDSKParserFeaturePublic = 0,
// flag indicating that full usage of the parser's feature requires some sort of subscription
    BDSKParserFeatureSubscription = 1,
// flag indicating that the parser's feature looks for specific data on all pages:
    BDSKParserFeatureGeneric = 2
};

@class BibItem;

@protocol BDSKWebParserDelegate;

@interface BDSKWebParser : NSObject {
    DOMDocument *domDocument;
    NSURL *URL;
    __weak id<BDSKWebParserDelegate> delegate;
    BOOL finishedStarting;
}

// this method is the main entry point for the BDSKWebParser class
+ (nullable BDSKWebParser *)parserForDocument:(DOMDocument *)domDocument fromURL:(NSURL *)url shouldMonitor:(BOOL * _Nullable)shouldMonitor;

// Returns all parser classes of a specific feature
@property (class, nonatomic, readonly) NSArray<Class> *parsers;
@property (class, nonatomic, readonly) NSArray<Class> *publicParsers;
@property (class, nonatomic, readonly) NSArray<Class> *subscriptionParsers;
@property (class, nonatomic, readonly) NSArray<Class> *genericParsers;

#pragma mark Concrete web parser

@property (nonatomic, readonly) DOMDocument *domDocument;
@property (nonatomic, readonly) NSURL *URL;

@property (nonatomic, nullable, readonly) id<BDSKWebParserDelegate> delegate;

// set at the end of -start, to know thereis not more coming, so we may finish
@property (nonatomic) BOOL finishedStarting;

- (instancetype)initWithDocument:(DOMDocument *)aDomDocument fromURL:(NSURL *)aURL NS_DESIGNATED_INITIALIZER;
- (instancetype)init NS_UNAVAILABLE;

- (void)startWithDelegate:(id<BDSKWebParserDelegate>)aDelegate;
- (void)cancel;

// whether the parsershould finish with success, can be overridden by subclasses returning items async
- (BOOL)canFinishWithItems:(nullable NSArray<BibItem *> *)items success:(BOOL *)success;

// this must be implemented by subclasses
+ (BOOL)canParseDocument:(DOMDocument *)domDocument fromURL:(NSURL *)url;

// this may be overridden by subclasses
+ (BOOL)shouldMonitorURL:(NSURL *)url;

// main method for subclasses to implement for synchronous parsing
// *outError may be nil even when returning nil
- (nullable NSArray<BibItem *> *)itemsAndReturnError:(NSError **)outError;
// main method for subclasses to implement for asynchronous parsing
// is called only when the previous method returns an empty array
- (void)startCitationDownloads;

// information for the parser, to be implemented by the subclasses
@property (class, nonatomic, readonly) NSString *name;
@property (class, nonatomic, readonly) NSString *address;
@property (class, nonatomic, readonly) NSString *info;
@property (class, nonatomic, readonly) BDSKParserFeature feature;

// convenience method to return items from a bibtex string
- (nullable NSArray<BibItem *> *)itemsFromBibTeXString:(nullable NSString *)bibtexString error:(NSError **)outError;

@end

@protocol BDSKWebParserDelegate <BDSKOwner>
- (void)webParser:(BDSKWebParser *)parser didFindItems:(NSArray<BibItem *> *)items;
- (void)webParser:(BDSKWebParser *)parser didFinishWithSuccess:(BOOL)success error:(nullable NSError *)error;
@end

NS_ASSUME_NONNULL_END
