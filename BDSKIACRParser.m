//
//  BDSKIACRParser.m
//  Bibdesk
//
//  Created by Douglas Stebila on 2/10/10.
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

#import "BDSKIACRParser.h"
#import "BibItem.h"
#import "DOMNode_BDSKExtensions.h"
#import "NSURL_BDSKExtensions.h"
#import "NSString_BDSKExtensions.h"
#import <AGRegex/AGRegex.h>
#import "BDSKStringConstants.h"


@implementation BDSKIACRParser

+ (BOOL)canParseDocument:(DOMDocument *)domDocument fromURL:(NSURL *)url{
    
    if ([url hasDomain:@"eprint.iacr.org"] == NO)
        return NO;
    
    if ([url hasFirstPathComponent:@"search"] || [url hasFirstPathComponent:@"days"])
        return YES;

    AGRegex *absRegex = [AGRegex regexWithPattern:@"^/[0-9]{4}/[0-9]+$"];
	
    if ([absRegex findInString:[url path]])
        return YES;
    
    DOMNode *node = [[domDocument documentElement] singleNodeForXPath:[self citationNodeXPath]];
    
    if (node)
        return YES;
    
	return NO;
	
}

+ (NSString *)citationNodeXPath { return @"./body//a[@class='paperlink']"; }

- (NSArray *)itemsAndReturnError:(NSError **)outError {
    NSURL *url = [self URL];
    AGRegex *yrnRegex = [AGRegex regexWithPattern:@"^/([0-9]{4})/([0-9]+)$"];
    AGRegexMatch *yrnMatch = [yrnRegex findInString:[url path]];
    
    // returning @[] indicates starting downloads
    if (yrnMatch == nil)
        return @[];
    
    // individual article
    DOMNode *bibtexNode = [[[self domDocument] documentElement] singleNodeForXPath:@"./body//pre[@id='bibtex']"];
    
    if (bibtexNode) {
        NSString *bibtexString = [bibtexNode textString];
        BibItem *item = [[self itemsFromBibTeXString:bibtexString error:outError] firstObject];
        
        if (item) {
            NSString *baseURLString = [url absoluteString];
            [item setField:BDSKUrlString toValue:nil];
            [item addURLString:[baseURLString stringByAppendingPathExtension:@"pdf"]];
            [item addURLString:baseURLString];
            
            return @[item];
        }
    }
    
    return nil;
}

- (void)startCitationDownloads {
    // search results or articles of previous days
    NSURL *url = [self URL];
    NSArray *paperNodes = [[[self domDocument] documentElement] nodesForXPath:[[self class] citationNodeXPath]];
    
    for (DOMNode *paperNode in paperNodes) {
        NSString *path = [paperNode stringValueOfAttribute:@"href"];
        NSURL *bibtexURL = [[NSURL URLWithString:path relativeToURL:url] absoluteURL];
        NSURLRequest *request = [NSURLRequest requestWithURL:bibtexURL];
        NSArray *contextInfo = @[[[bibtexURL absoluteString] stringByAppendingPathExtension:@"pdf"], [bibtexURL absoluteString]];
        
        [self addDownloadWithRequest:request contextInfo:contextInfo];
    }
}

- (NSString *)bibTeXStringFromDownload:(BDSKCitationDownload *)download {
    NSXMLDocument *xmlDoc = [[NSXMLDocument alloc] initWithData:[download data] options:NSXMLDocumentTidyHTML error:NULL];
    
    if (xmlDoc == nil)
        return nil;
    
    NSXMLNode *bibtexNode = [[[xmlDoc rootElement] nodesForXPath:@"./body//pre[@id='bibtex']" error:NULL] firstObject];

    return [[bibtexNode stringValue] stringByCollapsingWhitespaceAndRemovingSurroundingWhitespace];
}

- (NSArray *)itemsFromDownload:(BDSKCitationDownload *)download error:(NSError **)outError {
    NSArray *items = [super itemsFromDownload:download error:outError];
    BibItem *item = [items firstObject];
    
    if (item) {
        [item setField:BDSKUrlString toValue:nil];
        for (NSString *urlString in [download contextInfo])
            [item addURLString:urlString];
    }
    
    return items;
}

+ (NSString *)name { return @"IACR"; }

+ (NSString *)address { return @"https://eprint.iacr.org/"; }

+ (NSString *)info { return NSLocalizedString(@"ePrint archive of the International Association for Cryptologic Research (IACR).", @"Description for IACR site"); }

+ (BDSKParserFeature)feature { return BDSKParserFeaturePublic; }

@end
