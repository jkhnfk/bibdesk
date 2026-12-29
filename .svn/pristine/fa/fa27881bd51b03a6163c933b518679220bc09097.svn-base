//
//  BDSKArxivParser.m
//  Bibdesk
//
//  Created by Christiaan Hofman on 1/16/09.
/*
 This software is Copyright (c) 2008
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

#import "BDSKArxivParser.h"
#import "BibItem.h"
#import "BDSKLinkedFile.h"
#import "BDSKStringConstants.h"
#import "NSString_BDSKExtensions.h"
#import "DOMNode_BDSKExtensions.h"
#import "NSURL_BDSKExtensions.h"
#import "BDSKTypeManager.h"
#import <AGRegex/AGRegex.h>


@implementation BDSKArxivParser

+ (BOOL)canParseDocument:(DOMDocument *)domDocument fromURL:(NSURL *)url{
    
    // !!! other countries end up with e.g. fr.arxiv.org; checking for scholar.arxiv.com may fail in those cases
    if ([url hasDomain:@"arxiv.org"] == NO)
        return NO;
    
    NSString *containsArxivLinkNode = nil;
    
    if ([url hasFirstPathComponent:@"abs"])
        containsArxivLinkNode = @"./body//main/div[@id='content']/div[@id='abs-outer']/div[@class='leftcolumn']/div[@id='content-inner']/div[@id='abs']/div[@class='metatable']/table//td[@class='tablecell arxivid']";
    else if ([url hasFirstPathComponent:@"search"])
        containsArxivLinkNode = @"./body//ol[@class='breathe-horizontal']/li[@class='arxiv-result']";
    else if ([url hasFirstPathComponent:@"list"])
        containsArxivLinkNode = @"./body/div[@id='content']/div/dl/dt/span[@class='list-identifier']";
    else
        return NO;
    
    DOMNode *node = [[domDocument documentElement] singleNodeForXPath:containsArxivLinkNode];
    
    return node != nil;
}

- (NSArray *)itemsAndReturnError:(NSError **)outError {
    
    NSURL *url = [self URL];
    
    BOOL isAbstract = [url hasFirstPathComponent:@"abs"];
    BOOL isSearch = [url hasFirstPathComponent:@"search"];
    BOOL isList = [url hasFirstPathComponent:@"list"];
    
    NSString *arxivSearchResultNodePath = nil;

    if (isAbstract)
        arxivSearchResultNodePath = @"./body//main/div[@id='content']/div[@id='abs-outer']/div[@class='leftcolumn']/div[@id='content-inner']/div[@id='abs']";
    else if (isSearch)
        arxivSearchResultNodePath = @"./body//ol[@class='breathe-horizontal']/li[@class='arxiv-result']";
    else if (isList)
        arxivSearchResultNodePath = @"./body/div[@id='content']/div/dl/dt";
    else
        return nil;
        
    // fetch the arxiv search results
    NSArray *arxivSearchResults = [[[self domDocument] documentElement] nodesForXPath:arxivSearchResultNodePath];
    
    if ([arxivSearchResults count] == 0)
        return nil;
    
    DOMXPathExpression *arxivLinkNodePath = nil;
    DOMXPathExpression *arxivIDNodePath = nil;
    DOMXPathExpression *pdfURLNodePath = nil;
    DOMXPathExpression *doiNodePath = nil;
    DOMXPathExpression *arxivMetaNodePath = nil;
    DOMXPathExpression *titleNodePath = nil;
    DOMXPathExpression *authorsNodePath = nil;
    DOMXPathExpression *journalNodePath = nil;
    DOMXPathExpression *abstractNodePath = nil;
    
    if (isAbstract) {
        arxivLinkNodePath = [[self domDocument] createExpression:@"./div[@class='metatable']/table" resolver:nil];
        
        arxivIDNodePath = [[self domDocument] createExpression:@".//td[@class='tablecell arxivid']/span[@class='arxivid']/a[contains(text(),'arXiv:')]" resolver:nil];
        pdfURLNodePath = [[self domDocument] createExpression:@"../../../../../div[@class='extra-services']/div[@class='full-text']/ul/li/a[contains(text(),'PDF')]" resolver:nil];
        doiNodePath = [[self domDocument] createExpression:@".//td[@class='tablecell doi']/a" resolver:nil];
        
        titleNodePath = [[self domDocument] createExpression:@"./h1[contains(concat(' ',normalize-space(@class),' '),' title ')]" resolver:nil];
        authorsNodePath = [[self domDocument] createExpression:@"./div[@class='authors']/a" resolver:nil];
        journalNodePath = [[self domDocument] createExpression:@"./div[@class='metatable']/table//td[@class='tablecell jref']" resolver:nil];
        abstractNodePath = [[self domDocument] createExpression:@"./blockquote[contains(concat(' ',normalize-space(@class),' '),' abstract ')]" resolver:nil];
    } else if (isSearch) {
        arxivLinkNodePath = [[self domDocument] createExpression:@"./div[@class='is-marginless']/p[contains(concat(' ',normalize-space(@class),' '),' list-title ')]" resolver:nil];
        
        arxivIDNodePath = [[self domDocument] createExpression:@"./a[contains(text(),'arXiv:')]" resolver:nil];
        pdfURLNodePath = [[self domDocument] createExpression:@"./span/a[contains(text(),'pdf')]" resolver:nil];
        doiNodePath = [[self domDocument] createExpression:@"../div/div/span[contains(text(),'doi')]/following-sibling::span/a" resolver:nil];
        
        titleNodePath = [[self domDocument] createExpression:@"./p[contains(concat(' ',normalize-space(@class),' '),' title ')]" resolver:nil];
        authorsNodePath = [[self domDocument] createExpression:@"./p[@class='authors']/a" resolver:nil];
        journalNodePath = [[self domDocument] createExpression:@"./p[contains(concat(' ',normalize-space(@class),' '),' comments ')]/span[text()='Journal ref:']/following-sibling::text()" resolver:nil];
        abstractNodePath = [[self domDocument] createExpression:@"./p[contains(concat(' ',normalize-space(@class),' '),' abstract ')]/span[contains(concat(' ',normalize-space(@class),' '),' abstract-full ')]" resolver:nil];
    } else if (isList) {
        arxivLinkNodePath = [[self domDocument] createExpression:@"./span[@class='list-identifier']" resolver:nil];
        
        arxivIDNodePath = [[self domDocument] createExpression:@"./a[contains(text(),'arXiv:')]" resolver:nil];
        pdfURLNodePath = [[self domDocument] createExpression:@"./a[contains(text(),'pdf')]" resolver:nil];
        doiNodePath = [[self domDocument] createExpression:@"./div[@class='list-doi']/span/following-sibling::text()" resolver:nil];
        
        arxivMetaNodePath = [[self domDocument] createExpression:@"./following-sibling::dd/div[@class='meta']" resolver:nil];

        titleNodePath = [[self domDocument] createExpression:@"./div[contains(concat(' ',normalize-space(@class),' '),' list-title ')]" resolver:nil];
        authorsNodePath = [[self domDocument] createExpression:@"./div[@class='list-authors']/a" resolver:nil];
        journalNodePath = [[self domDocument] createExpression:@"./div[@class='list-journal-ref']/span/following-sibling::text()" resolver:nil];
        abstractNodePath = [[self domDocument] createExpression:@"./p" resolver:nil];
    } else {
        return  nil;
    }
    
    AGRegex *eprintRegex1 = [AGRegex regexWithPattern:@"([0-9]{2})([0-9]{2})\\.([0-9]{4,5})"
                                              options:AGRegexMultiline];
    AGRegex *eprintRegex2 = [AGRegex regexWithPattern:@"([0-9]{2})([0-9]{2})([0-9]{3})"
                                              options:AGRegexMultiline];
    
    AGRegex *journalRegex1 = [AGRegex regexWithPattern:@"(.+) +([^ ]+) +\\(([0-9]{4})\\) +([^ ]+)"
                                               options:AGRegexMultiline];
    AGRegex *journalRegex2 = [AGRegex regexWithPattern:@"(.+[^0-9]) +([^ ]+), +([^ ]+) +\\(([0-9]{4})\\)"
                                               options:AGRegexMultiline];
    AGRegex *journalRegex3 = [AGRegex regexWithPattern:@"(.+[^0-9])([0-9]+):(.*),([0-9]{4})"
                                               options:AGRegexMultiline];
    
    NSMutableArray *items = [NSMutableArray arrayWithCapacity:[arxivSearchResults count]];
    
    for (DOMNode *arxivSearchResult in arxivSearchResults) {
        
        NSMutableDictionary *pubFields = [NSMutableDictionary dictionary];
        NSMutableArray *pubURLs = [NSMutableArray array];
        NSString *string = nil;
        NSArray *nodes;
        DOMNode *node;
        DOMNode *arxivLinkNode = arxivSearchResult;
        DOMNode *arxivMetaNode = arxivSearchResult;
        
        if (arxivLinkNodePath)
            arxivLinkNode = [arxivSearchResult singleNodeForXPathExpression:arxivLinkNodePath];
        
        if (arxivMetaNodePath)
            arxivMetaNode = [arxivSearchResult singleNodeForXPathExpression:arxivMetaNodePath];
        
        // search for arXiv ID
        node = [arxivLinkNode singleNodeForXPathExpression:arxivIDNodePath];
        if (node) {
            if ((string = [node textString])) {
                if ([string hasCaseInsensitivePrefix:@"arXiv:"])
                    string = [string substringFromIndex:6];
                [pubFields setValue:string forKey:@"Eprint"];
            }
            if ((string = [node stringValueOfAttribute:@"href"])) {
                // fix relative urls
                if (NO == [string containsString:@"://"])
                    string = [[NSURL URLWithString:string relativeToURL:url] absoluteString];
                [pubURLs addObject:string];
            }
        }
        
        // search for PDF
        node = [arxivLinkNode singleNodeForXPathExpression:pdfURLNodePath];
        if (node) {
            // successfully found the result PDF url
            if ((string = [node stringValueOfAttribute:@"href"])) {
                // fix relative urls
                if (NO == [string containsString:@"://"])
                    string = [[NSURL URLWithString:string relativeToURL:url] absoluteString];
                if ([[string lowercaseString] hasSuffix:@".pdf"] == NO)
                    string = [string stringByAppendingString:@".pdf"];
                [pubURLs insertObject:string atIndex:0];
            }
        } else if ((string = [pubFields objectForKey:@"Eprint"])) {
            string = [NSString stringWithFormat:@"https://%@/pdf/%@.pdf", [url host], string];
            [pubURLs insertObject:string atIndex:0];
        }
        
        // search for DOI
        node = [arxivLinkNode singleNodeForXPathExpression:doiNodePath];
        if (node) {
            // successfully found the result DOI
            if ((string = [node textString])) {
                [pubFields setValue:string forKey:BDSKDoiString];
                if ([BDSKDoiString isRemoteURLField]) {
                    if ([string containsString:@"://"] == NO)
                        string = [@"https://doi.org/" stringByAppendingString:[string stringByAddingPercentEscapesForPath]];
                    [pubURLs addObject:string];
                }
            }
        }
        
        // search for title
        node = [arxivMetaNode singleNodeForXPathExpression:titleNodePath];
        if (node) {
            if ((string = [node stringValuePreservingMathJax])) {
                [pubFields setValue:string forKey:BDSKTitleString];
            }
        }
        
        // search for authors
        nodes = [arxivMetaNode nodesForXPathExpression:authorsNodePath];
        if (0 < [nodes count]) {
            if ((string = [[nodes valueForKeyPath:@"textString"] componentsJoinedByString:@" and "])) {
                [pubFields setValue:string forKey:BDSKAuthorString];
            }
        }
        
        // search for journal ref
        node = [arxivMetaNode singleNodeForXPathExpression:journalNodePath];
        if (node) {
            if ((string = [node textString])) {
                // try to get full journal ref components, as "Journal Volume (Year) Pages"
                AGRegexMatch *match = [journalRegex1 findInString:string];
                if ([match groupAtIndex:0]) {
                    [pubFields setValue:[match groupAtIndex:1] forKey:BDSKJournalString];
                    [pubFields setValue:[match groupAtIndex:2] forKey:BDSKVolumeString];
                    [pubFields setValue:[match groupAtIndex:3] forKey:BDSKYearString];
                    [pubFields setValue:[match groupAtIndex:4] forKey:BDSKPagesString];
                } else {
                    // try the old format "Journal Volume, Pages (Year)"
                    match = [journalRegex2 findInString:string];
                    if ([match groupAtIndex:0] == nil)
                        // try the old format "JournalVolume:Pages,Year"
                        match = [journalRegex3 findInString:string];
                    if ([match groupAtIndex:0]) {
                        [pubFields setValue:[match groupAtIndex:1] forKey:BDSKJournalString];
                        [pubFields setValue:[match groupAtIndex:2] forKey:BDSKVolumeString];
                        [pubFields setValue:[match groupAtIndex:3] forKey:BDSKPagesString];
                        [pubFields setValue:[match groupAtIndex:4] forKey:BDSKYearString];
                    } else {
                        // couldn't find expected format, just set everything in the Journal field
                        [pubFields setValue:string forKey:BDSKJournalString];
                    }
                }
            }
        }
        
        // search for abstract
        node = [arxivMetaNode singleNodeForXPathExpression:abstractNodePath];
        if (node) {
            if ((string = [node stringValuePreservingMathJax])) {
                if (isSearch && [string hasSuffix:@"\u25B3 Less"])
                    string = [[string substringToIndex:[string length] - 6] stringByRemovingSurroundingWhitespaceAndNewlines];
                [pubFields setValue:string forKey:BDSKAbstractString];
            }
        }
        
        // fill year+month from the arxiv ID if we did not get it from a journal
        if ([pubFields valueForKey:BDSKYearString] == nil && (string = [pubFields valueForKey:@"Eprint"])) {
            // try new format, yymm.nnnn
            AGRegexMatch *match = [eprintRegex1 findInString:string];
            if ((string = [match groupAtIndex:1])) {
                [pubFields setValue:[@"20" stringByAppendingString:string] forKey:BDSKYearString];
                [pubFields setValue:[match groupAtIndex:2] forKey:BDSKMonthString];
            } else {
                // try old format, yymmnnn
                match = [eprintRegex2 findInString:string];
                if ((string = [match groupAtIndex:1])) {
                    [pubFields setValue:[([string integerValue] < 90 ? @"20" : @"19") stringByAppendingString:string] forKey:BDSKYearString];
                    [pubFields setValue:[match groupAtIndex:2] forKey:BDSKMonthString];
                }
            }
        }
        
        BibItem *item = [[BibItem alloc] initWithType:BDSKArticleString citeKey:nil pubFields:pubFields URLStrings:pubURLs];
        [items addObject:item];
        
    }
    
    return items;
}

+ (NSString *)name { return @"arXiv"; }

+ (NSString *)address { return @"https://arxiv.org/"; }

+ (NSString *)info { return NSLocalizedString(@"E-Print archive used frequently in mathematics and physics but also containing sections for non-linear science, computer science, quantitative biology and statistics.", @"Description for arXiv site"); }

+ (BDSKParserFeature)feature { return BDSKParserFeaturePublic; }

@end
