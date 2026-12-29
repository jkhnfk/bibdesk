//
//  BDSKWebParser.m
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

#import "BDSKWebParser.h"
#import "BDSKHCiteParser.h"
#import "BDSKBibTeXWebParser.h"
#import "BDSKACLParser.h"
#import "BDSKACMDLParser.h"
#import "BDSKInspireParser.h"
#import "BDSKArxivParser.h"
#import "BDSKIACRParser.h"
#import "BDSKJSTORWebParser.h"
#import "BDSKSpringerParser.h"
#import "BDSKScienceDirectParser.h"
#import "BDSKMathSciNetParser.h"
#import "BDSKZentralblattParser.h"
#import "BDSKProjectEuclidParser.h"
#import "BDSKNumdamParser.h"
#import "BDSKSIAMParser.h"
#import "BDSKIUCrParser.h"
#import "BDSKCOinSParser.h"
#import "BDSKIEEEXploreParser.h"
#import "BDSKCNKIParser.h"
#import "BDSKWanfangParser.h"
#import "BDSKBaiduScholarParser.h"
#import "BDSKDoubanParser.h"
#import "BDSKDuxiuParser.h"
#import "BDSKJDParser.h"
#import "BDSKDOIWebParser.h"
#import "BDSKGoogleScholarParser.h"
#import "BibItem.h"
#import "BDSKBibTeXParser.h"
#import "NSError_BDSKExtensions.h"
#import "DOMNode_BDSKExtensions.h"

#define BDSKEnableGoogleScholarWebParserKey @"BDSKEnableGoogleScholarWebParser"

@implementation BDSKWebParser

@synthesize domDocument, URL, delegate, finishedStarting;

+ (NSArray *)parsers {
    static NSArray *webParsers = nil;
    if (webParsers == nil) {
        if ([[NSUserDefaults standardUserDefaults] boolForKey:BDSKEnableGoogleScholarWebParserKey]) {
            webParsers = [[NSArray alloc] initWithObjects:
                          [BDSKArxivParser class],
                          [BDSKInspireParser class],
                          [BDSKGoogleScholarParser class],
                          [BDSKACMDLParser class],
                          [BDSKIACRParser class],
                          [BDSKACLParser class],
                          [BDSKJSTORWebParser class],
                          [BDSKSpringerParser class],
                          [BDSKScienceDirectParser class],
                          [BDSKSIAMParser class],
                          [BDSKIUCrParser class],
                          [BDSKMathSciNetParser class],
                          [BDSKZentralblattParser class],
                          [BDSKProjectEuclidParser class],
                          [BDSKNumdamParser class],
                          [BDSKIEEEXploreParser class],
                          [BDSKCNKIParser class],
                          [BDSKWanfangParser class],
                          [BDSKBaiduScholarParser class],
                          [BDSKDoubanParser class],
                          [BDSKDuxiuParser class],
                          [BDSKJDParser class],
                          [BDSKHCiteParser class],
                          [BDSKCOinSParser class],
                          [BDSKBibTeXWebParser class],
                          [BDSKDOIWebParser class], nil];
        } else {
            webParsers = [[NSArray alloc] initWithObjects:
                          [BDSKArxivParser class],
                          [BDSKInspireParser class],
                          [BDSKACMDLParser class],
                          [BDSKIACRParser class],
                          [BDSKACLParser class],
                          [BDSKJSTORWebParser class],
                          [BDSKSpringerParser class],
                          [BDSKScienceDirectParser class],
                          [BDSKSIAMParser class],
                          [BDSKIUCrParser class],
                          [BDSKMathSciNetParser class],
                          [BDSKZentralblattParser class],
                          [BDSKProjectEuclidParser class],
                          [BDSKNumdamParser class],
                          [BDSKIEEEXploreParser class],
                          [BDSKCNKIParser class],
                          [BDSKWanfangParser class],
                          [BDSKBaiduScholarParser class],
                          [BDSKDoubanParser class],
                          [BDSKDuxiuParser class],
                          [BDSKJDParser class],
                          [BDSKHCiteParser class],
                          [BDSKCOinSParser class],
                          [BDSKBibTeXWebParser class],
                          [BDSKDOIWebParser class], nil];
        }
    }
    return webParsers;
}

// entry point for web group
+ (BDSKWebParser *)parserForDocument:(DOMDocument *)domDocument fromURL:(NSURL *)url shouldMonitor:(BOOL *)shouldMonitor {
    
    Class parserClass = Nil;
    BOOL shouldMonitorURL = NO;
    for (parserClass in [self parsers]) {
        if ([parserClass shouldMonitorURL:url])
            shouldMonitorURL = YES;
        if ([parserClass canParseDocument:domDocument fromURL:url])
            break;
    }
    
    if (shouldMonitor)
        *shouldMonitor = shouldMonitorURL;
    
    // this may lead to some false negatives if the heuristics for canParseDocument:: change.
    if (Nil == parserClass)
        return nil;
    
    BDSKASSERT([parserClass isSubclassOfClass:[BDSKWebParser class]]);

    return [[parserClass alloc] initWithDocument:domDocument fromURL:url];
}

+ (NSArray *)parsersForFeature:(BDSKParserFeature)feature {
    NSMutableArray *parsers = [NSMutableArray array];
    for (Class parserClass in [self parsers])
        if ([parserClass feature] == feature)
            [parsers addObject:parserClass];
    return parsers;
}

+ (NSArray *)publicParsers { return [self parsersForFeature:BDSKParserFeaturePublic]; }

+ (NSArray *)subscriptionParsers  { return [self parsersForFeature:BDSKParserFeatureSubscription]; }
    
+ (NSArray *)genericParsers  { return [self parsersForFeature:BDSKParserFeatureGeneric]; }

+ (NSString *)fontFamilyName { return [[NSFont systemFontOfSize:0.0] familyName]; }

#pragma mark Concrete web parser

- (instancetype)init {
    self = nil;
    return nil;
}

- (instancetype)initWithDocument:(DOMDocument *)aDomDocument fromURL:(NSURL *)aURL {
    self = [super init];
    if (self) {
        domDocument = aDomDocument;
        URL = aURL;
    }
    return self;
        
}

- (void)startWithDelegate:(id<BDSKWebParserDelegate>)aDelegate {
    delegate = aDelegate;
    
    NSError *error = nil;
    
    NSArray *items = [self itemsAndReturnError:&error];
    
    if ([items count] > 0)
        [[self delegate] webParser:self didFindItems:items];
    else if (items)
        [self startCitationDownloads];
    
    [self setFinishedStarting:YES];
    
    BOOL success = NO;
    if ([self canFinishWithItems:items success:&success]) {
        
        // set default error when no error was returned
        if (success == NO && error == nil) {
            NSMutableDictionary *userInfo = [NSMutableDictionary dictionary];
            [userInfo setValue:NSLocalizedString(@"No search results found", @"Web parser error") forKey:NSLocalizedDescriptionKey];
            [userInfo setValue:NSLocalizedString(@"Unable to parse this page.  Please report this to BibDesk's developers and provide the URL.", @"Web parser error") forKey:NSLocalizedRecoverySuggestionErrorKey];
            [userInfo setValue:[self URL] forKey:NSURLErrorKey];
            error = [NSError localErrorWithCode:kBDSKWebParserFailed userInfo:userInfo];
        }
        
        [[self delegate] webParser:self didFinishWithSuccess:success error:error];
    }
}

- (void)cancel {
    delegate = nil;
}

- (BOOL)canFinishWithItems:(NSArray *)items success:(BOOL *)success {
    *success = [items count] > 0;
    return [self finishedStarting];
}

- (NSArray *)itemsAndReturnError:(NSError **)outError { return @[]; }

- (void)startCitationDownloads {}

+ (BOOL)canParseDocument:(DOMDocument *)domDocument fromURL:(NSURL *)url { return NO; }

+ (BOOL)shouldMonitorURL:(NSURL *)url { return NO; }

+ (NSString *)name {
    NSString *name = NSStringFromClass(self);
    if ([name hasPrefix:@"BDSK"])
        name = [name substringFromIndex:4];
    if ([name hasSuffix:@"WebParser"])
        name = [name substringToIndex:[name length] - 9];
    else if ([name hasSuffix:@"Parser"])
        name = [name substringToIndex:[name length] - 6];
    return name;
}

+ (NSString *)address { return @""; }

+ (NSString *)info { return @""; }

+ (BDSKParserFeature)feature { return BDSKParserFeaturePublic; }

- (NSArray *)itemsFromBibTeXString:(NSString *)bibtexString error:(NSError **)outError {
    NSArray *bibtexItems = nil;
    NSError *error = nil;
    
    if (bibtexString) {
        bibtexItems = [BDSKBibTeXParser itemsFromString:bibtexString owner:[self delegate] error:&error];
        if ([error isLocalErrorWithCode:kBDSKBibTeXParserFailed])
            bibtexItems = nil;
    }
    if ([bibtexItems count] == 0 && outError)
        *outError = error;
    return bibtexItems;
}

@end

