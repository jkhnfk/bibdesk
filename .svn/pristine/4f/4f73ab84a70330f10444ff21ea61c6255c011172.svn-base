//
//  BDSKACMDLParser.m
//  Bibdesk
//
//  Created by Douglas Stebila on 3/3/11.
/*
 This software is Copyright (c) 2010
 Douglas Stebila. All rights reserved.
 
 Redistribution and use in source and binary forms, with or without
 modification, are permitted provided that the following conditions
 are met:
 
 - Redistributions of source code must retain the above copyright
 notice, this list of conditions and the following disclaimer.
 
 - Redistributions in binary form must reproduce the above copyright
 notice, this list of conditions and the following disclaimer in
 the documentation and/or other materials provided with the
 distribution.
 
 - Neither the name of Douglas Stebila nor the names of any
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

#import "BDSKACMDLParser.h"
#import <AGRegex/AGRegex.h>
#import "DOMNode_BDSKExtensions.h"
#import "NSURL_BDSKExtensions.h"
#import "NSString_BDSKExtensions.h"
#import "BibItem.h"


@implementation BDSKACMDLParser

+ (BOOL)canParseDocument:(DOMDocument *)domDocument fromURL:(NSURL *)url {
    if ([url hasDomain:@"dl.acm.org"] == NO)
        return NO;
    
    NSString *doiNodeXPath = nil;
    if ([url hasFirstPathComponent:@"doi"])
        doiNodeXPath = @"./head/meta[@name='dc.Identifier' and @scheme='doi']/@content";
    else if ([url hasFirstPathComponent:@"action"])
        doiNodeXPath = @"./body//input[@name='doiVal']/@value";
    else
        return nil;
    DOMNode *node = [[domDocument documentElement] singleNodeForXPath:doiNodeXPath];
    
    if (node == nil)
        return NO;
    
    return nil != [self citationURLStringFromNode:node];
}

- (void)startCitationDownloads {
    NSString *doiNodeXPath = nil;
    if ([[self URL] hasFirstPathComponent:@"doi"])
        doiNodeXPath = @"./head/meta[@name='dc.Identifier' and @scheme='doi']/@content";
    else
        doiNodeXPath = @"./body//input[@name='doiVal']/@value";

    NSArray *doiNodes = [[[self domDocument] documentElement] nodesForXPath:doiNodeXPath];
    NSMutableSet *dois = [NSMutableSet set];
    
    for (DOMNode *doiNode in doiNodes) {
        NSString *doi = [doiNode textString];
        
        if ([dois containsObject:doi]) continue;
        [dois addObject:doi];
        
        NSURL *doiURL = [NSURL URLWithString:[@"https://doi.org/" stringByAppendingString:doi]];
        NSMutableURLRequest *request = [NSMutableURLRequest requestWithURL:doiURL];
        [request setValue:@"application/x-bibtex, text/bibliography;style=bibtex;q=0.5" forHTTPHeaderField:@"Accept"];
        
        NSString *urlString = [@"https://dl.acm.org/doi/" stringByAppendingString:doi];
        
        [self addDownloadWithRequest:request contextInfo:urlString];
    }
}

+ (NSString *)name {return @"ACM"; }

+ (NSString *)address { return @"https://dl.acm.org/"; }

+ (NSString *)info { return NSLocalizedString(@"The ACM digital library on computing.", @"Description for ACM DL site"); }

+ (BDSKParserFeature)feature { return BDSKParserFeaturePublic; }

@end
