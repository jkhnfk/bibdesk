//
//  BDSKACLParser.m
//  BibDesk
//
//  Created by Christiaan Hofman on 27/10/2019.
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

#import "BDSKACLParser.h"
#import "NSString_BDSKExtensions.h"
#import "DOMNode_BDSKExtensions.h"
#import "NSURL_BDSKExtensions.h"
#import "BDSKStringConstants.h"
#import "BibItem.h"

#define BIBTEX_NODE_XPATH @"./body/div[@id='main-container']/section[@id='main']/div/div/dl/dd/button/@data-clipboard-text"

@implementation BDSKACLParser

+ (BOOL)canParseDocument:(DOMDocument *)domDocument fromURL:(NSURL *)url{
    if ([url hasDomain:@"www.aclweb.org"] == NO || [url hasFirstPathComponent:@"anthology"] == NO)
        return NO;
    if ([[url path] hasCaseInsensitivePrefix:@"/anthology/events/"]) {
        DOMNode *node = [[domDocument documentElement] singleNodeForXPath:[self citationNodeXPath]];
        if (node == nil)
            return NO;
        return nil != [self citationURLStringFromNode:node];
    }
    DOMNode *node = [[domDocument documentElement] singleNodeForXPath:BIBTEX_NODE_XPATH];
    return nil != node;
}

- (void)addPDFURLsToItems:(NSArray *)bibtexItems {
    if ([bibtexItems count] > 0) {
        for (BibItem *item in bibtexItems) {
            NSString *url = [item valueOfField:BDSKUrlString];
            if ([NSString isEmptyString:url] == NO) {
                if ([[url pathExtension] isCaseInsensitiveEqual:@"pdf"] == NO) {
                    NSString *pdfURL = [([url hasSuffix:@"/"] ? [url substringToIndex:[url length] - 1] : url) stringByAppendingString:@".pdf"];
                    [item setField:BDSKUrlString toValue:pdfURL];
                    [item addURLString:pdfURL];
                }
                [item addURLString:url];
            }
        }
    }
}

- (NSArray *)itemsAndReturnError:(NSError **)outError {
    // returning @[] indicates starting downloads
    if ([[[self URL] path] hasCaseInsensitivePrefix:@"/anthology/events/"])
        return @[];
    
    DOMNode *node = [[[self domDocument] documentElement] singleNodeForXPath:BIBTEX_NODE_XPATH];
    
    if (node) {
        NSString *bibtexString = [node textString];
        NSArray *bibtexItems = [self itemsFromBibTeXString:bibtexString error:outError];
        
        if ([bibtexItems count]) {
            [self addPDFURLsToItems:bibtexItems];
    
            return bibtexItems;
        }
    }
    
    return nil;
}


- (NSArray *)itemsFromDownload:(BDSKCitationDownload *)download error:(NSError **)outError {
    NSArray *items = [super itemsFromDownload:download error:outError];

    [self addPDFURLsToItems:items];
    
    return items;
}

+ (NSString *)citationNodeXPath { return @"./body/div[@id='main-container']/section[@id='main']/div/h4/span[contains(concat(' ',normalize-space(@class),' '),' list-button-row ')]/a[starts-with(text(),'bib')]"; }


+ (NSString *)name { return @"ACL Anthology"; }

+ (NSString *)address { return @"https://www.aclweb.org/anthology/"; }

+ (NSString *)info { return NSLocalizedString(@"The ACL Anthology hosts papers on the study of computational linguistics and natural language processing.", @"Description for ACL Anthology site"); }

+ (BDSKParserFeature)feature { return BDSKParserFeaturePublic; }

@end
