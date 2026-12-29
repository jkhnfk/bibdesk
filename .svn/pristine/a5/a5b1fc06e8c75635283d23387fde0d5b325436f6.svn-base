//
//  BDSKHCiteParser.m
//
//  Created by Michael McCracken on 11/1/06.
/*
 This software is Copyright (c) 2007
 Michael O. McCracken. All rights reserved.

 Redistribution and use in source and binary forms, with or without
 modification, are permitted provided that the following conditions
 are met:

 - Redistributions of source code must retain the above copyright
   notice, this list of conditions and the following disclaimer.

 - Redistributions in binary form must reproduce the above copyright
    notice, this list of conditions and the following disclaimer in
    the documentation and/or other materials provided with the
    distribution.

 - Neither the name of Michael O. McCracken nor the names of any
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

#import "BDSKHCiteParser.h"
#import <WebKit/WebKit.h>
#import "BibItem.h"
#import "BDSKTypeManager.h"
#import "BDSKStringConstants.h"
#import "NSString_BDSKExtensions.h"
#import "DOMNode_BDSKExtensions.h"


@interface BDSKHCiteParser ()
- (NSDate *)dateFromNode:(DOMNode *)node;
- (NSString *)fullStringValueIfABBRFromNode:(DOMNode *)node;
- (BOOL)nodeHasContainerParent:(DOMNode *)node;
- (NSString *)BTAuthorStringFromVCardNode:(DOMNode *)node xpath:(DOMXPathExpression *)xpath;
- (NSMutableDictionary *)dictionaryFromCitationNode:(DOMNode *)citationNode isContainer:(BOOL)isContainer  xpaths:(NSDictionary *)xpaths;

@end

@implementation BDSKHCiteParser

+ (BOOL)canParseDocument:(DOMDocument *)domDocument fromURL:(NSURL *)url{
    
    NSString *hciteXpath = @".//*[contains(concat(' ',normalize-space(@class), ' '),' hcite ') and not(contains(concat(' ', normalize-space(@class), ' '),' container '))]";
    DOMNode *mainNode = [[domDocument documentElement] singleNodeForXPath:hciteXpath];
    
    return mainNode != nil;
}

- (NSArray *)itemsAndReturnError:(NSError **)outError {

    // get hcite elements, avoid creating top-level refs from containers:
    NSString *hciteXpath = @".//*[contains(concat(' ',normalize-space(@class), ' '),' hcite ') and not(contains(concat(' ', normalize-space(@class), ' '),' container '))]";
    NSArray *mainNodes = [[[self domDocument] documentElement] nodesForXPath:hciteXpath];
    
    if ([mainNodes count] == 0)
        return nil;
    
    NSMutableDictionary *xpaths = [NSMutableDictionary dictionary];
    [xpaths setValue:[[self domDocument] createExpression:@".//*[contains(concat(' ',normalize-space(@class), ' '),' creator ') and contains(concat(' ',normalize-space(@class), ' '),' vcard ')]" resolver:nil] forKey:@"author"];
    [xpaths setValue:[[self domDocument] createExpression:@".//*[contains(concat(' ', normalize-space(@rel), ' '), ' tag ')]" resolver:nil] forKey:@"tag"];
    [xpaths setValue:[[self domDocument] createExpression:@".//*[contains(concat(' ',normalize-space(@class), ' '),' hcite ') and contains(concat(' ', normalize-space(@class), ' '),' container ')]" resolver:nil] forKey:@"container"];
    [xpaths setValue:[[self domDocument] createExpression:@".//*[contains(concat(' ',normalize-space(@class),' '),' type ')]" resolver:nil] forKey:@"type"];
    [xpaths setValue:[[self domDocument] createExpression:@".//*[contains(concat(' ',normalize-space(@class),' '),' title ')]" resolver:nil] forKey:@"title"];
    [xpaths setValue:[[self domDocument] createExpression:@".//*[contains(concat(' ',normalize-space(@class),' '),' description ')]" resolver:nil] forKey:@"description"];
    [xpaths setValue:[[self domDocument] createExpression:@".//*[contains(concat(' ',normalize-space(@class),' '),' abstract ')]" resolver:nil] forKey:@"abstract"];
    [xpaths setValue:[[self domDocument] createExpression:@".//*[contains(concat(' ',normalize-space(@class),' '),' date-published ')]" resolver:nil] forKey:@"date-published"];
    [xpaths setValue:[[self domDocument] createExpression:@".//*[contains(concat(' ',normalize-space(@class),' '),' issue ')]" resolver:nil] forKey:@"issue"];
    [xpaths setValue:[[self domDocument] createExpression:@".//*[contains(concat(' ',normalize-space(@class),' '),' pages ')]" resolver:nil] forKey:@"pages"];
    [xpaths setValue:[[self domDocument] createExpression:@".//*[contains(concat(' ',normalize-space(@class),' '),' uri ')]" resolver:nil] forKey:@"uri"];
    [xpaths setValue:[[self domDocument] createExpression:@".//*[contains(concat(' ',normalize-space(@class),' '),' fn ')]" resolver:nil] forKey:@"fn"];

    NSMutableArray *items = [NSMutableArray arrayWithCapacity:[mainNodes count]];
    
    for (DOMNode *obj in mainNodes) {
        NSMutableDictionary *rd = nil;
        NSString *type = nil;
        
        rd = [self dictionaryFromCitationNode:obj isContainer:NO xpaths:xpaths];
        type = [rd objectForKey:BDSKPubTypeString];
        [rd removeObjectForKey:BDSKPubTypeString];
        
        BibItem *item = [[BibItem alloc] initWithType:type citeKey:nil pubFields:rd];
        [items addObject:item];
    }
    
    return items;
}

- (NSMutableDictionary *)dictionaryFromCitationNode:(DOMNode *)citationNode isContainer:(BOOL)isContainer  xpaths:(NSDictionary *)xpaths{
    BDSKTypeManager *typeMan = [BDSKTypeManager sharedManager];
    NSMutableDictionary *rd = [NSMutableDictionary dictionaryWithCapacity:0];
    NSArray *nodes;
    NSMutableArray *array;
    
    // find type but not type that's a descendant of 'container'.
    nodes = [citationNode nodesForXPathExpression:[xpaths objectForKey:@"type"]];
    
    NSString *typeString = nil;
    for (DOMNode *node in nodes) {
        if(isContainer || [self nodeHasContainerParent:node] == NO)
            typeString = [self fullStringValueIfABBRFromNode:node];
    }
    
    if(typeString != nil){
        [rd setObject:[typeMan bibTeXTypeForHCiteType:typeString] forKey:BDSKPubTypeString];
    }else{
        [rd setObject:BDSKMiscString forKey:BDSKPubTypeString];
    }
    
    
    // find title node
    
    nodes = [citationNode nodesForXPathExpression:[xpaths objectForKey:@"title"]];
    
    for(DOMNode *node in nodes){
        // deal with this citation's container later
        // note: todo - avoid second hasParentWithClassName by finding container
        // nodes first and caching those then checking against them here. (if necessary)
        if(isContainer || [self nodeHasContainerParent:node] == NO)
            [rd setObject:[node textString] forKey:BDSKTitleString];
    }
    
    // find authors
    
    nodes = [citationNode nodesForXPathExpression:[xpaths objectForKey:@"author"]];
    array = [NSMutableArray array];
    
    for(DOMNode *node in nodes)
        [array addObject:[self BTAuthorStringFromVCardNode:node xpath:[xpaths objectForKey:@"fn"]]];
    [rd setObject:[array componentsJoinedByString:@" and "] forKey:BDSKAuthorString];
    
    // find keywords
    
    nodes = [citationNode nodesForXPathExpression:[xpaths objectForKey:@"tag"]];
    
    [rd setObject:[[nodes valueForKey:@"textString"] componentsJoinedByString:@"; "] forKey:BDSKKeywordsString];
    
    // find description (append multiple descriptions to avoid data loss)
    
    array = [NSMutableArray array];
    [array addObjectsFromArray:[citationNode nodesForXPathExpression:[xpaths objectForKey:@"description"]]];
    [array addObjectsFromArray:[citationNode nodesForXPathExpression:[xpaths objectForKey:@"abstract"]]];
    
    [rd setObject:[[array valueForKey:@"textString"] componentsJoinedByString:@"\n"] forKey:BDSKAbstractString];
    
    // find date published
    
    // Only use the first such node.
    DOMNode *node = [citationNode singleNodeForXPathExpression:[xpaths objectForKey:@"date-published"]];
    
    if(node) {
        NSDate *datePublished = [self dateFromNode:node];
        NSDateFormatter *formatter = [[NSDateFormatter alloc] init];
        [formatter setFormatterBehavior:NSDateFormatterBehavior10_4];
        [formatter setLocale:[NSLocale localeWithLocaleIdentifier:@"en_US_POSIX"]];
        [formatter setCalendar:[NSCalendar calendarWithIdentifier:NSCalendarIdentifierGregorian]];
        [formatter setDateFormat:@"yyyy"];
        [rd setObject:[formatter stringFromDate:datePublished] forKey:BDSKYearString];
        [formatter setDateFormat:@"MMMM"];
        [rd setObject:[formatter stringFromDate:datePublished] forKey:BDSKMonthString];
    }
    
    // find issue
    
    // Only use the first such node.
    node = [citationNode singleNodeForXPathExpression:[xpaths objectForKey:@"issue"]];
    
    if(node) {
        [rd setObject:[node textString] forKey:@"Issue"];
    }
    
    // find pages
    
    // Only use the first such node.
    node = [citationNode singleNodeForXPathExpression:[xpaths objectForKey:@"pages"]];
    
    if(node) {
        [rd setObject:[node textString] forKey:BDSKPagesString];
    }
    
    // find URI
    
    node = [citationNode singleNodeForXPathExpression:[xpaths objectForKey:@"uri"]];
    
    if(node) {
        NSString *URIString = nil;
        
        if([[node nodeName] isCaseInsensitiveEqual:@"a"]){
            URIString = [node stringValueOfAttribute:@"href"];
        }else{
            URIString = [self fullStringValueIfABBRFromNode:node];
        }
        
        if([URIString hasCaseInsensitivePrefix:@"http://"] || [URIString hasCaseInsensitivePrefix:@"https://"]){
            [rd setObject:URIString forKey:BDSKUrlString];
        } else {
            [rd setObject:URIString forKey:@"Uri"];
        }
    }
    
    // get container info:
    // *** NOTE: should do this last, to avoid overwriting data
    
    node = [citationNode singleNodeForXPathExpression:[xpaths objectForKey:@"container"]];
    
    if(node) {
        NSString *citationType = [rd objectForKey:BDSKPubTypeString];

        NSMutableDictionary *containerDict = [NSMutableDictionary dictionaryWithDictionary:[self dictionaryFromCitationNode:node isContainer:YES xpaths:xpaths]];
        NSString *containerTitle = [containerDict objectForKey:BDSKTitleString];
        NSString *containerType = [containerDict objectForKey:BDSKPubTypeString];

        if(containerType != nil && containerTitle != nil){
            // refine type based on container type
            if([citationType isEqualToString:@"misc"]){
                if([containerType isEqualToString:@"journal"]){
                    [rd setObject:BDSKArticleString forKey:BDSKPubTypeString];
                }else if([containerType isEqualToString:@"proceedings"]){
                    [rd setObject:BDSKInproceedingsString forKey:BDSKPubTypeString];
                }
            }
            
            // refresh:
            citationType = [rd objectForKey:BDSKPubTypeString];
            
            if([citationType isEqualToString:BDSKArticleString]){
                [rd setObject:containerTitle forKey:BDSKJournalString];
            }else if([citationType isEqualToString:BDSKIncollectionString] || [citationType isEqualToString:BDSKInproceedingsString]){
                [rd setObject:containerTitle forKey:BDSKBooktitleString];
            }else if([citationType isEqualToString:BDSKInbookString]){
                // TODO: this case may need some tweaking
                [rd setObject:[rd objectForKey:BDSKTitleString] forKey:BDSKChapterString];
                [rd setObject:containerTitle forKey:BDSKTitleString];
            }else{
                [rd setObject:containerTitle forKey:BDSKBooktitleString];
            }
        }
        // Containers have more info than just title and type:
        // TODO: do we only dump it in or do we need to do more?
        [containerDict removeObjectsForKeys:[rd allKeys]];
        [rd addEntriesFromDictionary:containerDict];
        
     }
     
     return rd;
}

- (NSString *)BTAuthorStringFromVCardNode:(DOMNode *)node xpath:(DOMXPathExpression *)xpath{
    // note: may eventually need to do more than just look at fn and abbr.
    NSArray *fnNodes = [node nodesForXPathExpression:xpath];
    
    if([fnNodes count] < 1) return @"";
    
    return [self fullStringValueIfABBRFromNode:[fnNodes objectAtIndex:0]];
}

- (BOOL)nodeHasContainerParent:(DOMNode *)node {
    DOMNode *parent = [node parentNode];
    do {
        if ([parent nodeType] != DOM_ELEMENT_NODE) return NO; // handles root node
        if ([[[parent stringValueOfAttribute:@"class"] componentsSeparatedByString:@" "] containsObject:@"container"])
            return YES;
    } while ((parent = [parent parentNode]));
    return NO;
}

- (NSString *)fullStringValueIfABBRFromNode:(DOMNode *)node {
    if ([[node nodeName] isCaseInsensitiveEqual:@"abbr"]){
        //todo: will need more robust comparison for namespaced node titles.
        // return value of title attribute instead
        NSString *title = [node stringValueOfAttribute:@"title"];
        if (title)
            return title;
    }
    return [node textString];
}

- (NSDate *)dateFromNode:(DOMNode *)node{
    
    NSString *fullString = [self fullStringValueIfABBRFromNode:node];
    NSDate *d;
    NSDateFormatter *formatter = [[NSDateFormatter alloc] init];
    [formatter setFormatterBehavior:NSDateFormatterBehavior10_4];
    [formatter setLocale:[NSLocale localeWithLocaleIdentifier:@"en_US_POSIX"]];
    [formatter setCalendar:[NSCalendar calendarWithIdentifier:NSCalendarIdentifierGregorian]];
    
    // todo - support other formats
    [formatter setDateFormat:@"yyyyMMMdd"];
    d = [formatter dateFromString:fullString];
    
    if (d) return d;
    
    [formatter setDateFormat:@"yyyyMMMdd'T'HHmm"];
    d = [formatter dateFromString:fullString];
    
    if (d) return d;
    
    [formatter setDateFormat:@"yyyyMMMdd'T'HHmmZZZ"];
    d = [formatter dateFromString:fullString];

    if (d) return d;
    
    [formatter setDateFormat:@"yyyy"]; // degenerate year-only case
    d = [formatter dateFromString:fullString];
    
    if (d) return d;
    
    return d;
}

+ (NSString *)name { return @"HCite"; }

+ (NSString *)address { return @"https://microformats.org/wiki/h-cite"; }

+ (NSString *)info { return NSLocalizedString(@"HCite is meant to become a microformat for adding bibliographic information to web pages. It is unlikely to be relevant or useful at the moment.", @"Description for the HCite microformat"); }

+ (BDSKParserFeature)feature { return BDSKParserFeatureGeneric; }

@end
