//
//  BDSKZentralblattParser.m
//  Bibdesk
//
//  Created by Sven-S. Porst on 2009-03-25.
/*
 This software is Copyright (c) 2009
 Sven-S. Porst. All rights reserved.

 Redistribution and use in source and binary forms, with or without
 modification, are permitted provided that the following conditions
 are met:

 - Redistributions of source code must retain the above copyright
   notice, this list of conditions and the following disclaimer.

 - Redistributions in binary form must reproduce the above copyright
    notice, this list of conditions and the following disclaimer in
    the documentation and/or other materials provided with the
    distribution.

 - Neither the name of Sven-S. Porst nor the names of any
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

#import "BDSKZentralblattParser.h"
#import "BibItem.h"
#import "NSURL_BDSKExtensions.h"
#import "NSString_BDSKExtensions.h"
#import <AGRegex/AGRegex.h>

#define ZMATHBATCHSIZE 100u


@implementation BDSKZentralblattParser

// Zentralblatt Math is mirrored across several servers. See http://www.zentralblatt-math.org/zmath/en/mirrors/ .
// Accept URLs whose path begins with zmath. As sometimes paths begin with multiple slashes, trim those first.
+ (BOOL)canParseDocument:(DOMDocument *)domDocument fromURL:(NSURL *)url{
    
    if ([url hasFirstPathComponent:@"zmath"] == NO)
        return NO;
    
    AGRegex *ZMathRegexp = [AGRegex regexWithPattern:@"(Zbl|JFM) (pre)?([0-9.]*)" options:AGRegexMultiline];

	return nil != [ZMathRegexp findInString:[[domDocument documentElement] innerHTML]];
}

// Find occurrences of strings Zbl [pre]1234.56789 or JFM 12.3456.78 on the page.
// Extract their IDs and look them up.
// Return the resulting BibItems.
- (void)startCitationDownloads {
    
	AGRegex *ZMathRegexp = [AGRegex regexWithPattern:@"(Zbl|JFM) (pre)?([0-9.]*)" options:AGRegexMultiline];
	NSArray * regexpResults = [ZMathRegexp findAllInString:[[[self domDocument] documentElement] innerHTML]];
	
    NSArray * requests = nil;
    
    if ([regexpResults count]) {
        NSMutableArray * IDArray = [NSMutableArray arrayWithCapacity:[regexpResults count]];
        
        for (AGRegexMatch *match in regexpResults) {
            NSString * matchedString = [match groupAtIndex:3];
            if (![IDArray containsObject:matchedString]) {
                [IDArray addObject:matchedString];
            }
        }
        
        //    Determine the server name to use.
        // If the referring URL's path begins with '/zmath', assume we are using a Zentralblatt mirror server before and continue using that.
        // If not, use the default server instead.
        NSString * serverName = [[[self URL] host] lowercaseString];
        if ( [[[self URL] path] hasCaseInsensitivePrefix:@"/ZMATH/zmath"] )
            // some mirrors' paths begin with /ZMATH, add that
            serverName = [serverName stringByAppendingString:@"/ZMATH"];
        NSDictionary *contextInfo = @{@"serverName": serverName};
        
        requests = [BDSKZentralblattParser bibTeXRequestsForZMathIDs:IDArray serverName:serverName];
        
        for (NSURLRequest *request in requests)
            [self addDownloadWithRequest:request contextInfo:contextInfo];
    }
}

- (NSArray *)itemsFromDownload:(BDSKCitationDownload *)download error:(NSError **)outError {
    return [BDSKZentralblattParser itemsFromDownload:download parser:self error:outError];
}

// Turns an array of Zentralblatt Math IDs into an array of NSURLRequest objects for bibtex data.
+ (NSArray *)bibTeXRequestsForZMathIDs:(NSArray *)IDs serverName:(NSString *)serverName {
    
    if (serverName == nil)
        serverName = @"www.zentralblatt-math.org";
    
    // Loop through IDs in batches of ZMATHBATCHSIZE.
    NSUInteger count = [IDs count];
    NSMutableArray * results = [NSMutableArray array];
    NSUInteger firstElement = 0;
    while (firstElement < count) {
        NSRange elementRange = NSMakeRange(firstElement, MIN(ZMATHBATCHSIZE, count - firstElement));
        NSArray * processArray = [IDs subarrayWithRange:elementRange];
        firstElement += ZMATHBATCHSIZE;
        
        // Query ZMath with a POST request
        NSString * URLString = [NSString stringWithFormat:@"https://%@/command/", serverName];
        NSMutableURLRequest * request = [NSMutableURLRequest requestWithURL:[NSURL URLWithString:URLString]];
        [request setHTTPMethod:@"POST"];
        [request setValue:@"application/x-www-form-urlencoded" forHTTPHeaderField:@"Content-type"];
        NSString * queryString = [NSString stringWithFormat:@"type=bibtex&count=100&q=an:%@", [[processArray componentsJoinedByString:@"|an:"] stringByAddingPercentEscapesForQueryTerm]];
        [request setHTTPBody:[queryString dataUsingEncoding:NSUTF8StringEncoding]];
        
        [results addObject:request];
    }  // end of while loop over ZMATHBATCHSIZE element subarrays
    
    return results;
}

// Parses a returned bibTeX string to get an array of BibItems.
+ (NSArray *)itemsFromDownload:(BDSKCitationDownload *)download parser:(BDSKWebParser *)parser error:(NSError **)outError {
    NSString * bibTeXString = [download string];
    
    /*    ZMath sometimes uses \"o for umlauts which is incorrect, fix that by adding brackets around it for the parser to work. Also add brackets to acute and grave accents, so BibDesk translates them to Unicode properly for display */
    AGRegex * umlautFixer = [AGRegex regexWithPattern:@"(\\\\[\"'`][a-zA-Z])" options:AGRegexMultiline];

    bibTeXString = [bibTeXString stringByCollapsingWhitespaceAndNewlinesAndRemovingSurroundingWhitespaceAndNewlines];
    bibTeXString = [umlautFixer replaceWithString:@"{$1}" inString:bibTeXString];
    
    NSArray * results = [parser itemsFromBibTeXString:bibTeXString error:outError];
    NSDictionary *contextInfo = [download contextInfo];
    NSString *serverName = [contextInfo objectForKey:@"serverName"] ?: @"zbmath.org";
    // The extra URL can be passed by the BDSKProjectEuclidParser or BDSKNumdamParser
    NSString * URLString = [contextInfo objectForKey:@"URLString"];
    
    // Add a URL reference to the review's web page to each record.
    for (BibItem * item in results) {
        NSString * ZMathID = [item citeKey];
        NSString * ZMathItemURLString = [NSString stringWithFormat:@"https://%@/search/?format=complete&q=an:%@", serverName, ZMathID];
        if ( URLString )
            [item addURLString:URLString];
        [item addURLString:ZMathItemURLString];
        URLString = nil;
    }
    
    return results;
}

+ (NSString *)name {return @"Zentralblatt Math"; }

+ (NSString *)address { return @"https://zbmath.org/"; }

+ (NSString *)info { return NSLocalizedString(@"Database of Zentralblatt Mathematik with reviews of mathematical papers. Only the first three search results are displayed without a subscription.", @"Description for Zentralblatt Math site."); }

+ (BDSKParserFeature)feature { return BDSKParserFeatureSubscription; }

@end
