//
//  BDSKMathSciNetParser.m
//  Bibdesk
//
//  Created by Sven-S. Porst on 2009-03-24.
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

#import "BDSKMathSciNetParser.h"
#import "BibItem.h"
#import "NSString_BDSKExtensions.h"
#import "NSURL_BDSKExtensions.h"
#import <AGRegex/AGRegex.h>

#define MSNBATCHSIZE 50u


@implementation BDSKMathSciNetParser

// MathSciNet is mirrored across different servers, don't use the server name to recognise the URL.
// Instead recognise all URLs beginning with 'mathscinet', to match both general MatSciNet URLs like <https://www.ams.org/mathscinet/...>  and MathSciNet reference URLS <https://www.ams.org/mathscinet-getitem?...>.
+ (BOOL)canParseDocument:(DOMDocument *)domDocument fromURL:(NSURL *)url{
    
    if ([[url path] hasCaseInsensitivePrefix:@"mathscinet"] == NO)
        return NO;
    
    AGRegex * MRRegexp = [AGRegex regexWithPattern:@"MR0*([0-9]+)" options:AGRegexMultiline];
    
    return nil != [MRRegexp findInString:[[domDocument documentElement] innerHTML]];
}

// Finds strings of type MR1234567 in the current page.
// Creates a list of their IDs (without leading zeroes), and retrieves the BibItems for them.
// Returns an array with those BibItems.
- (void)startCitationDownloads {

	AGRegex * MRRegexp = [AGRegex regexWithPattern:@"MR0*([0-9]+)" options:AGRegexMultiline];
	NSArray * regexpResults = [MRRegexp findAllInString:[[[self domDocument] documentElement] innerHTML]];
	
    NSArray * requests = nil;
    
    if ([regexpResults count]) {
        NSMutableArray * IDArray = [NSMutableArray arrayWithCapacity:[regexpResults count]];
        
        for (AGRegexMatch * match in regexpResults) {
            NSString * matchedString = [match groupAtIndex:1];
            if (![IDArray containsObject:matchedString]) {
                [IDArray addObject:matchedString];
            }
        }
        
        // Determine the server name to use.
        // If the referring URL's server name contains 'ams', assume we were using a mirror server before and continue using that.
        // If not, we're processing MR IDs not coming from a MathSciNet page and use the default 'ams.org' server.
        NSString * serverName = [[[self URL] host] lowercaseString];
        if ([serverName rangeOfString:@"ams"].location == NSNotFound)
                serverName = @"www.ams.org";
        NSDictionary *contextInfo = @{@"serverName": serverName};
        
        requests = [BDSKMathSciNetParser bibTeXRequestsForMRIDs:IDArray serverName:serverName];
        
        for (NSURLRequest *request in requests)
            [self addDownloadWithRequest:request contextInfo:contextInfo];
    }
}

- (NSArray *)itemsFromDownload:(BDSKCitationDownload *)download error:(NSError **)outError {
    return [BDSKMathSciNetParser itemsFromDownload:download parser:self error:outError];
}

// Turns an array of MR ID numbers into an array of NSURLRequest objects to download the bibTeX citations.
// The serverName argument is used to send requests to the same mirror that was used originally.
+ (NSArray *)bibTeXRequestsForMRIDs:(NSArray *)IDs serverName:(NSString *)serverName {
    
    if (serverName == nil)
           serverName = @"mathscinet.ams.org";
    
    // Loop through IDs in batches of MSNBATCHSIZE. */
    NSUInteger count = [IDs count];
    NSMutableArray * results = [NSMutableArray array];
    NSUInteger firstElement = 0;
    while (firstElement < count) {
        NSRange elementRange = NSMakeRange(firstElement, MIN(MSNBATCHSIZE, count - firstElement));
        NSArray * processArray = [IDs subarrayWithRange:elementRange];
        firstElement += MSNBATCHSIZE;
        
        NSString * queryString = [processArray componentsJoinedByString:@","];
        NSString * URLString = [NSString stringWithFormat:@"https://%@/mathscinet/api/publications/format?formats=bib&ids=%@", serverName, queryString];
        NSURL * bibTeXBatchDownloadURL = [NSURL URLWithString:URLString];
        
        NSURLRequest * request = [NSURLRequest requestWithURL:bibTeXBatchDownloadURL];

        [results addObject:request];
        
    }  // end of while loop over MSNBATCHSIZE element subarrays
    
    return results;
}

// Parses the bibTeX string returned from a request to get an array of BibItems.
+ (NSArray *)itemsFromDownload:(BDSKCitationDownload *)download parser:(BDSKWebParser *)parser error:(NSError **)outError {
    NSError * error = nil;
    
    NSArray *records = [NSJSONSerialization JSONObjectWithData:[download data] options:0 error:NULL];
    
    if ([records isKindOfClass:[NSArray class]] == NO) {
        if (outError != NULL) { *outError = error; }
        return nil;
    }
    
    NSMutableArray * results = [NSMutableArray array];
    
    for (NSDictionary *dict in records) {
        if ([dict isKindOfClass:[NSDictionary class]] == NO)
            continue;
        NSString *bibString = [dict objectForKey:@"bib"];
        if (bibString)
            [results addObjectsFromArray:[parser itemsFromBibTeXString:bibString error:NULL]];
    }
    
    NSDictionary *contextInfo = [download contextInfo];
    NSString *serverName = [contextInfo objectForKey:@"serverName"] ?: @"www.ams.org";
    // The extra URL can be passed by the BDSKProjectEuclidParser or BDSKNumdamParser
    // The extra URL can be passed by the BDSKProjectEuclidParser or BDSKNumdamParser
    NSString * URLString = [[download contextInfo] objectForKey:@"URLString"];
    
    // Add a URL reference pointing to the review's web page to each record.
    for (BibItem * item in results) {
        NSString * MRNumber = [[item citeKey] stringByRemovingPrefix:@"MR"];
        NSString * MRItemURL = [NSString stringWithFormat:@"https://%@/mathscinet-getitem?mr=%@", serverName, MRNumber];
        if ( URLString )
            [item addURLString:URLString];
        [item addURLString:MRItemURL];
        URLString = nil;
    }
    
    return results;
}

+ (NSString *)name { return @"MathSciNet"; }

+ (NSString *)address { return @"https://mathscinet.ams.org/mathscinet/2006/mathscinet/"; }

+ (NSString *)info { return NSLocalizedString(@"Database of Mathematical Reviews by the American Mathematical Society.", @"Description for MathSciNet site"); }

+ (BDSKParserFeature)feature { return BDSKParserFeatureSubscription; }

@end
