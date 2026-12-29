//
//  BDSKDOIWebParser.m
//  BibDesk
//
//  Created by Christiaan on 27/02/2018.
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

#import "BDSKDOIWebParser.h"
#import "DOMNode_BDSKExtensions.h"
#import "NSURL_BDSKExtensions.h"
#import "NSString_BDSKExtensions.h"
#import <AGRegex/AGRegex.h>

static NSString *headMetaDoiXPath = @"./head/meta[contains(' citation_doi doi prism.doi dc.identifier ',concat(' ',translate(@name,'ACDEFIMNOPRST','acdefimnoprst'),' ')) and (starts-with(translate(@content,'DOI','doi'),'doi:') or starts-with(@content,'10.'))]";
static NSString *bodyDoiXPath = @"./body//a[starts-with(@href,'https://doi.org/') or starts-with(@href,'http://dx.doi.org/')]";

@implementation BDSKDOIWebParser

+ (BOOL)canParseDocument:(DOMDocument *)domDocument fromURL:(NSURL *)url {
    DOMNode *rootElement = [domDocument documentElement];
    
    if (nil != [rootElement singleNodeForXPath:headMetaDoiXPath])
        return YES;
    
    if (nil != [rootElement singleNodeForXPath:bodyDoiXPath])
        return YES;
    
    NSString *text = [[domDocument body] ?: rootElement textContent];
    AGRegex *doiRegex = [AGRegex regexWithPattern:@"(doi:[ \\t]*|https?://(dx\\.)?doi\\.org/)10\\.[0-9]{4,}(\\.[0-9]+)*/\\S+" options:AGRegexCaseInsensitive];
    
    return nil != [doiRegex findInString:text];
}

- (void)startCitationDownloads {
    NSMutableArray *dois = [NSMutableArray array];
    NSURL *baseURL = [NSURL URLWithString:@"https://doi.org/"];
    DOMNode *rootElement = [[self domDocument] documentElement];
    NSArray *nodes = nil;
    AGRegex *doiRegex = [AGRegex regexWithPattern:@"^(doi:|https?://(dx\\.)?doi\\.org/)?(10\\.[0-9]{4,}(\\.[0-9]+)*/\\S+)$" options:AGRegexCaseInsensitive];
    NSString *doi;
    
    DOMNode *node = [rootElement singleNodeForXPath:headMetaDoiXPath];
    
    if (node) {
        AGRegexMatch *match;
        doi = [node stringValueOfAttribute:@"content"];
        if (doi && (match = [doiRegex findInString:doi])) {
            doi = [match groupAtIndex:3];
            if ([[match groupAtIndex:1] hasPrefix:@"http"] == NO)
                doi = [doi stringByAddingPercentEscapesForPath];
            [dois addObject:doi];
        }
    }
    
    if ([dois count] == 0) {
        nodes = [rootElement nodesForXPath:bodyDoiXPath];
        
        for (DOMNode *aNode in nodes) {
            AGRegexMatch *match;
            doi = [aNode stringValueOfAttribute:@"href"];
            if (doi && (match = [doiRegex findInString:doi])) {
                doi = [[match groupAtIndex:3] stringByTrimmingCharactersInSet:[NSCharacterSet punctuationCharacterSet]];
                if ([dois containsObject:doi] == NO)
                    [dois addObject:doi];
            }
        }
    }
    
    if ([dois count] == 0) {
        NSString *text = [[[self domDocument] body] ?: rootElement textContent];
        
        doiRegex = [AGRegex regexWithPattern:@"(doi:[ \\t]*|https?://(dx\\.)?doi\\.org/)(10\\.[0-9]{4,}(\\.[0-9]+)*/\\S+)" options:AGRegexCaseInsensitive];
        
        for (AGRegexMatch *match in [doiRegex findAllInString:text]) {
            doi = [[match groupAtIndex:3] stringByTrimmingCharactersInSet:[NSCharacterSet punctuationCharacterSet]];
            if ([[match groupAtIndex:1] hasPrefix:@"http"] == NO)
                doi = [doi stringByAddingPercentEscapesForPath];
            if ([dois containsObject:doi] == NO)
                [dois addObject:doi];
        }
    }
    
    for (doi in dois) {
        NSURL *doiURL = [[NSURL URLWithStringByNormalizingPercentEscapes:doi baseURL:baseURL] absoluteURL];
        NSMutableURLRequest *request = [NSMutableURLRequest requestWithURL:doiURL];
        [request setValue:@"application/x-bibtex, text/bibliography;style=bibtex;q=0.5" forHTTPHeaderField:@"Accept"];
        
        [self addDownloadWithRequest:request contextInfo:nil];
    }
    
}

+ (NSString *)name { return @"DOI"; }

+ (NSString *)address { return @"https://www.doi.org/"; }

+ (NSString *)info { return NSLocalizedString(@"The DOI system provides a technical and social infrastructure for the registration and use of persistent interoperable identifiers, called DOIs, for use on digital networks.", @"Description for DOI web parser"); }

+ (BDSKParserFeature)feature { return BDSKParserFeatureGeneric; }

@end
