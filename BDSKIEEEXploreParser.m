//
//  BDSKIEEEXploreParser.m
//
//  Created by Michael O. McCracken on 9/26/07.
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

#import "BDSKIEEEXploreParser.h"
#import <WebKit/WebKit.h>
#import "BibItem.h"
#import "DOMNode_BDSKExtensions.h"
#import "NSError_BDSKExtensions.h"
#import "NSArray_BDSKExtensions.h"
#import <AGRegex/AGRegex.h>
#import "NSString_BDSKExtensions.h"

// sometimes the link says AbstractPlus, sometimes it only says Abstract. This should catch both:
static NSString *containsAbstractPlusLinkNode = @"./body//a[contains(translate(text(),'ABSTRACT','abstract'),'abstract')]";
static NSString *abstractPageURLPath = @"/xpls/abs_all.jsp";
static NSString *searchResultPageURLPath = @"/search/srchabstract.jsp";

@implementation BDSKIEEEXploreParser

+ (BOOL)canParseDocument:(DOMDocument *)domDocument fromURL:(NSURL *)url{
    
    if (nil == [url host] || [[url host] isCaseInsensitiveEqual:@"ieeexplore.ieee.org"] == NO)
        return NO;
    
	if ([[url path] isCaseInsensitiveEqual:abstractPageURLPath] || [[url path] isCaseInsensitiveEqual:searchResultPageURLPath])
        return YES;
    
    return [[domDocument documentElement] singleNodeForXPath:containsAbstractPlusLinkNode] != nil;
}

- (void)startCitationDownloads {

    /*
    
     http://ieeexplore.ieee.org/search/srchabstract.jsp?arnumber=4723961&isnumber=4723954&punumber=4711036&k2dockey=4723961@ieeecnfs&query=%28%28pegasus+on+the+virtual+grid%29%3Cin%3Emetadata%29&pos=0&access=no
		
     http://ieeexplore.ieee.org/xpls/abs_all.jsp?isnumber=4723954&arnumber=4723958&count=9&index=3
     
	 http://ieeexplore.ieee.org/search/srchabstract.jsp?arnumber=928956&isnumber=20064&punumber=7385&k2dockey=928956@ieeecnfs&query=%28%28planning+deformable+objects%29%3Cin%3Emetadata%29&pos=0&access=no
     
     http://ieeexplore.ieee.org/search/searchresult.jsp?history=yes&queryText=%28%28sediment+transport%29%3Cin%3Emetadata%29
     
     */
    
    NSURL *url = [self URL];
    NSString *serverScheme = [[url scheme] lowercaseString];
    NSString *serverName = [[url host] lowercaseString];
    NSMutableArray *abstractPageURLs = [NSMutableArray array];
    
    if ([[url path] isCaseInsensitiveEqual:abstractPageURLPath] || [[url path] isCaseInsensitiveEqual:searchResultPageURLPath]) {
        // already on the abstract page
        [abstractPageURLs addObject:url];
    } else {
        // parse all links on a TOC page
        NSArray *abstractPlusLinkNodes = [[[self domDocument] documentElement] nodesForXPath:containsAbstractPlusLinkNode];
		
        for (DOMNode *aplinknode in abstractPlusLinkNodes) {
            NSString *hrefValue = [aplinknode stringValueOfAttribute:@"href"];
            [abstractPageURLs addObject:[NSURL URLWithString:hrefValue relativeToURL:url]];
        }
    }
    
    for (NSURL *abstractPageURL in abstractPageURLs) {
        AGRegex *ARNumberRegex = [AGRegex regexWithPattern:@"arnumber=([0-9]+)" options:AGRegexMultiline];
        AGRegexMatch *match = [ARNumberRegex findInString:[abstractPageURL query]];
        
        if (match == nil)
            continue;
        
        NSString *arnumberString = [match groupAtIndex:1];
        
        // Query IEEEXplore with a POST request
        
        NSURL *downloadURL = [NSURL URLWithString:@"/xpl/downloadCitations" relativeToURL:url];
        // note, do not actually url-encode this. they are expecting their angle brackets raw.
        NSString *queryString = [NSString stringWithFormat:@"recordIds=%@&fromPageName=searchabstract&citations-format=citation-abstract&download-format=download-bibtex", arnumberString];
        
        NSMutableURLRequest *request = [NSMutableURLRequest requestWithURL:downloadURL];
        [request setHTTPMethod:@"POST"];
        [request setValue:@"application/x-www-form-urlencoded" forHTTPHeaderField:@"Content-type"];
        [request setHTTPBody:[queryString dataUsingEncoding:NSUTF8StringEncoding]];
        
        // stash this away since we have arnumber and isnumber here, and the download won't have the correct URL
        NSString *arnumberURLString = [NSString stringWithFormat:@"%@://%@/stamp/stamp.jsp?tp=&arnumber=%@", serverScheme, serverName, arnumberString];
        
        [self addDownloadWithRequest:request contextInfo:arnumberURLString];
    }
}

- (NSString *)bibTeXStringFromDownload:(BDSKCitationDownload *)download {
    NSString *bibTeXString = nil;
    
    /*
     Use NSXMLDocument to unescape XML entities
     For example: http://ieeexplore.ieee.org/xpls/abs_all.jsp?isnumber=4977283&arnumber=4977305&count=206&index=11
     has a (tm) as an entity.

     http://ieeexplore.ieee.org/search/srchabstract.jsp?arnumber=259629&isnumber=6559&punumber=16&k2dockey=259629@ieeejrns&query=%28%28moll%29%3Cin%3Emetadata%29&pos=1&access=no
     has smart quotes and a Greek letter (converted) and <sub> and <sup> (which are lost).
     Using stringByConvertingHTMLToTeX will screw up too much stuff here, so that's not really an option.
     */
    
    NSString *htmlString = [NSString stringWithFormat:@"<html>%@</html>", [download string]];
    NSXMLDocument *xmlDoc = [[NSXMLDocument alloc] initWithXMLString:htmlString options:NSXMLDocumentTidyHTML error:NULL];
    bibTeXString = [[[xmlDoc rootElement] stringValue] stringByCollapsingAndTrimmingCharactersInSet:[NSCharacterSet whitespaceCharacterSet]];
    
    /*
     You'd think the IEEE would be able to produce valid BibTeX, but lots of entries have
     crap like "month=jun 1--aug 1" (unquoted).  They can also end a line with a double
     comma (visible in the downloaded BibTeX, so not my fault).  Either of these causes
     btparse to choke.
     
     Unfortunately, BibTeX itself processes these without warnings, so there's not much
     point in complaining to IEEE.  BibTeX just uses the first simple value and ignores
     the rest.
     */
    NSScanner *scanner = [[NSScanner alloc] initWithString:bibTeXString];
    [scanner setCaseSensitive:NO];
    NSString *scanResult;
    if ([scanner scanUpToString:@"month=" intoString:&scanResult]) {
        [scanner scanString:@"month=" intoString:NULL];
        NSMutableString *fixed = [scanResult mutableCopy];
        if ([scanner scanUpToString:@"," intoString:&scanResult]) {
            [fixed appendFormat:@"month={%@},", scanResult];
            [scanner scanString:@"," intoString:NULL];
            
            // basically want to look for spaces and dashes between fragments; this is a heuristic, not a strict macro charset
            static NSCharacterSet *badSet = nil;
            if (nil == badSet) {
                NSMutableCharacterSet *cset = [NSMutableCharacterSet characterSetWithRange:NSMakeRange('a', 26)];
                [cset addCharactersInRange:NSMakeRange('A', 26)];
                [cset addCharactersInString:@"0123456789"];
                badSet = [[cset invertedSet] copy];
            }
            // unbraced non-letter
            if ([scanResult rangeOfCharacterFromSet:badSet].length) {
                [fixed appendString:[[scanner string] substringFromIndex:[scanner scanLocation]]];
                bibTeXString = fixed;
            }
        }
        else if ([scanner scanString:@"," intoString:NULL]) {
            // empty month, unbraced, which also causes btparse to complain
            [fixed appendString:[[scanner string] substringFromIndex:[scanner scanLocation]]];
            bibTeXString = fixed;
        }
        
        // find and remove ",,\n"
        NSRange doubleCommaRange = [fixed rangeOfString:@",," options:NSLiteralSearch];
        while (doubleCommaRange.length) {
            NSUInteger newlineIndex = NSMaxRange(doubleCommaRange) + 1;
            if (doubleCommaRange.length && newlineIndex < [fixed length] && [[NSCharacterSet newlineCharacterSet] characterIsMember:[fixed characterAtIndex:newlineIndex]]) {
                [fixed replaceCharactersInRange:doubleCommaRange withString:@","];
                newlineIndex -= 1;
            }
            doubleCommaRange = [fixed rangeOfString:@",," options:NSLiteralSearch range:NSMakeRange(newlineIndex, [fixed length] - newlineIndex)];
        }
    }
    
    return bibTeXString;
}

+ (NSString *)name {return @"IEEE Xplore"; }

+ (NSString *)address { return @"https://ieeexplore.ieee.org/"; }

+ (NSString *)info { return NSLocalizedString(@"IEEE Xplore Library Portal. Searching and browsing are free, but subscription is required for citation importing and full text access",
                                              @"Description for IEEE Xplore site."); }

+ (BDSKParserFeature)feature { return BDSKParserFeatureSubscription; }

@end

