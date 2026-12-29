//
//  BDSKSpringerParser.m
//  Bibdesk
//
//  Created by Douglas Stebila on 2/11/10.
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

#import "BDSKSpringerParser.h"
#import "BibItem.h"
#import "BDSKStringConstants.h"
#import "NSString_BDSKExtensions.h"
#import "NSError_BDSKExtensions.h"
#import "NSArray_BDSKExtensions.h"
#import "NSURL_BDSKExtensions.h"
#import "DOMNode_BDSKExtensions.h"
#import "BDSKBibTeXParser.h"
#import "BDSKTypeManager.h"
#import <AGRegex/AGRegex.h>


@implementation BDSKSpringerParser

+ (BOOL)canParseDocument:(DOMDocument *)domDocument fromURL:(NSURL *)url {
    if ([url hasDomain:@"link.springer.com"] == NO)
        return NO;
    
    DOMNode *node = nil;
    if ([url hasFirstPathComponent:@"article"])
        node = [[domDocument documentElement] singleNodeForXPath:@"./head/meta[@name='citation_doi']"];
    else if ([url hasFirstPathComponent:@"search"])
        node = [[domDocument documentElement] singleNodeForXPath:@"./body//a[@class='title' and starts-with(@href,'/article/')]"];
    
    return node != nil;
}

- (void)startCitationDownloads {
    BOOL isArticle = [[self URL] hasFirstPathComponent:@"article"];
    NSString *bibtexNodePath = nil;
    if (isArticle)
        bibtexNodePath = @"./head/meta[@name='citation_doi']";
    else
        bibtexNodePath = @"./body//a[@class='title' and starts-with(@href,'/article/')]";
    NSArray *bibtexNodes = [[[self domDocument] documentElement] nodesForXPath:bibtexNodePath];
    
    for (DOMNode *bibtexNode in bibtexNodes) {
        NSString *doi = nil;
        if (isArticle)
            doi = [bibtexNode stringValueOfAttribute:@"content"];
        else
            doi = [[bibtexNode stringValueOfAttribute:@"href"] substringFromIndex:9];
        
        NSString *bibtexURLString = [NSString stringWithFormat:@"https://citation-needed.springer.com/v2/references/%@?format=bibtex&flavour=citation", doi];
        NSURL *bibtexURL = [NSURL URLWithString:bibtexURLString];
        NSURLRequest *request = [NSURLRequest requestWithURL:bibtexURL];
        
        [self addDownloadWithRequest:request contextInfo:doi];
    }
}

- (NSArray *)itemsFromDownload:(BDSKCitationDownload *)download error:(NSError **)outError {
    NSArray *items = [super itemsFromDownload:download error:outError];
    
    BibItem *item = [items firstObject];
    NSString *doi = [download contextInfo];
    
    if (item && doi) {
        [item setField:BDSKUrlString toValue:nil];
        [item addURLString:[NSString stringWithFormat:@"https://link.springer.com/content/pdf/%@.pdf", doi]];
        if ([BDSKDoiString isRemoteURLField])
            [item addURLString:[@"https://doi.org/" stringByAppendingString:[doi stringByAddingPercentEscapesForPath]]];
    }
    
    return items;
}

+ (NSString *)name {return @"SpringerLink"; }

+ (NSString *)address { return @"https://link.springer.com/"; }

+ (NSString *)info { return NSLocalizedString(@"SpringerLink portal.  Browsing and abstracts are free but full text requires a subscription.", @"Description for Springer site"); }

+ (BDSKParserFeature)feature { return BDSKParserFeatureSubscription; }

@end
