//
//  BDSKPRISMParser.m
//  BibDesk
//
//  Created by Christiaan Hofman on 08/12/2019.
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

#import "BDSKPRISMParser.h"
#import "BibItem.h"
#import "BDSKStringConstants.h"
#import "NSString_BDSKExtensions.h"
#import <AGRegex/AGRegex.h>


@implementation BDSKPRISMParser

+ (BOOL)canParseString:(NSString *)string {
    AGRegex *regex = [AGRegex regexWithPattern:@"^(<\\?xml[^>]*\\?>\\s*)+<(rdf:RDF|rss)\\s[^>]*xmlns:prism=\"http://prismstandard\\.org/namespaces/basic/[0-9.]+/\""];
    return nil != [regex findInString:string];
}

static NSArray *getProperties(NSXMLNode *node, NSString *key) {
    NSArray *array = [node nodesForXPath:key error:NULL];
    if ([array count] == 0)
        return nil;
    array = [array valueForKeyPath:@"stringValue.stringByRemovingSurroundingWhitespaceAndNewlines"];
    if ([array count] == 1 && [[array firstObject] length] == 0)
        return nil;
    return array;
}

static NSString *cleanCDATA(NSString *string) {
    if ([string hasPrefix:@"<![CDATA["] && [string hasSuffix:@"]]>"]) {
        string = [string substringWithRange:NSMakeRange(9, [string length] - 12)];
        NSAttributedString *attrString = [[NSAttributedString alloc] initWithHTML:[string dataUsingEncoding:NSUTF8StringEncoding] documentAttributes:NULL];
        if (attrString)
            string = [attrString string];
    }
    return string;
}

+ (NSArray *)itemsFromString:(NSString *)xmlString error:(NSError **)outError {
    if (nil == xmlString)
        return @[];
    
    NSXMLDocument *doc = [[NSXMLDocument alloc] initWithXMLString:xmlString options:0 error:outError];
    
    if (nil == doc)
        return nil;
    
    NSMutableArray *pubs = [NSMutableArray array];
    
    NSArray *items = [[doc rootElement] nodesForXPath:@"./item" error:NULL];
    if ([items count] == 0)
        items = [[doc rootElement] nodesForXPath:@"./channel/item" error:NULL];
    
    for (NSXMLNode *node in items) {
        NSMutableDictionary *pubDict = [[NSMutableDictionary alloc] initWithCapacity:5];
        NSArray *array;
        
        NSMutableArray *authors = [NSMutableArray array];
        [authors addObjectsFromArray:getProperties(node, @"dc:creator")];
        [authors addObjectsFromArray:getProperties(node, @"dc:contributor")];
        if ([authors count] == 0)
            [authors addObjectsFromArray:getProperties(node, @"author")];
        if ([authors count])
            [pubDict setObject:[[[authors componentsJoinedByString:@", "] componentsSeparatedByString:@", "] componentsJoinedByString:@" and "] forKey:BDSKAuthorString];
        
        if ((array = getProperties(node, @"dc:title")) ||
            (array = getProperties(node, @"title")) ||
            (array = getProperties(node, @"prism:publicationName")))
            [pubDict setObject:cleanCDATA([array firstObject]) forKey:BDSKTitleString];
        
        if ((array = getProperties(node, @"prism:keyword")) ||
            (array = getProperties(node, @"dc:subject")))
            [pubDict setObject:[array componentsJoinedByString:[[NSUserDefaults standardUserDefaults] stringForKey:BDSKDefaultGroupFieldSeparatorKey]] forKey:BDSKKeywordsString];
        
        if ((array = getProperties(node, @"dc:publisher")))
            [pubDict setObject:[array firstObject] forKey:BDSKPublisherString];
        
        if ((array = getProperties(node, @"dc:location")))
            [pubDict setObject:[array firstObject] forKey:BDSKLocationString];
        
        if ((array = getProperties(node, @"prism:coverDate")) ||
            (array = getProperties(node, @"dc:date")) ||
            (array = getProperties(node, @"prism:publicationDate")) ||
            (array = getProperties(node, @"pubDate"))) {
            NSString *dateString = [array firstObject];
            [pubDict setObject:dateString forKey:BDSKDateString];
            AGRegex *regex = [AGRegex regexWithPattern:@"^(\\d+)-(\\d+)\\-(\\d+)"];
            AGRegexMatch *match = [regex findInString:dateString];
            if (match) {
                [pubDict setObject:[match groupAtIndex:1] forKey:BDSKYearString];
                [pubDict setObject:[match groupAtIndex:2] forKey:BDSKMonthString];
            }
        }

        if ((array = getProperties(node, @"dc:description")) ||
            (array = getProperties(node, @"description")) ||
            (array = getProperties(node, @"content:endoded"))) {
            NSString *cleanString = [array firstObject];
            cleanString = cleanCDATA([[array firstObject] stringByCollapsingWhitespaceAndNewlinesAndRemovingSurroundingWhitespaceAndNewlines]);
            if (cleanString)
                [pubDict setObject:cleanString forKey:BDSKAbstractString];
        }
        
        if ((array = getProperties(node, @"prism:url")) ||
            (array = getProperties(node, @"url")) ||
            (array = getProperties(node, @"link")) ||
            (array = getProperties(node, @"dc:relation")))
            [pubDict setObject:[array firstObject] forKey:BDSKUrlString];
        
        NSString *journal = nil;
        if ((array = getProperties(node, @"dc:source")))
            journal = [array firstObject];
        if ((array = getProperties(node, @"prism:publicationName")) &&
            (journal == nil || [journal hasPrefix:[array firstObject]]))
            journal = [array firstObject];
        if (journal)
            [pubDict setObject:journal forKey:BDSKJournalString];
        
        if ((array = getProperties(node, @"prism:volume")))
            [pubDict setObject:[array firstObject] forKey:BDSKVolumeString];
        
        if ((array = getProperties(node, @"prism:number")))
            [pubDict setObject:[array firstObject] forKey:BDSKNumberString];
        
        if ((array = getProperties(node, @"prism:doi")) ||
            (array = getProperties(node, @"dc:identifier")) ||
            (array = getProperties(node, @"guid"))) {
            NSString *doi = [array firstObject];
            if ([doi hasCaseInsensitivePrefix:@"doi:"])
                doi = [doi substringFromIndex:4];
            [pubDict setObject:doi forKey:BDSKDoiString];
        }
        
        NSString *pages = nil;
        if ((array = getProperties(node, @"prism:startingPage"))) {
            pages = [array firstObject];
            if ((array = getProperties(node, @"prism:endingPage")))
                pages = [NSString stringWithFormat:@"%@-%@", pages, [array firstObject]];
            else if ((array = getProperties(node, @"prism:pageCount")))
                pages = [NSString stringWithFormat:@"%@-%ld", pages, (unsigned long)([pages integerValue] + [[array firstObject] integerValue])];
            else
                pages = nil;
        }
        if (pages == nil && (array = getProperties(node, @"prism:pageRange")))
            pages = [array firstObject];
        if (pages)
            [pubDict setObject:pages forKey:BDSKPagesString];
        
        // the XML often is a mess, and we may be missing stuff
        [pubDict setObject:[node XMLString] forKey:BDSKAnnoteString];
        
        BibItem *pub = [[BibItem alloc] initWithType:BDSKArticleString
                                             citeKey:nil
                                           pubFields:pubDict];
        [pubs addObject:pub];
    }
    
    return pubs;
}
 
@end
