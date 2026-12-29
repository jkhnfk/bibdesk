//
//  BDSKJSTORWebParser.m
//  Bibdesk
//
//  Created by Douglas Stebila on 5/18/10.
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

#import "BDSKJSTORWebParser.h"
#import "NSURL_BDSKExtensions.h"
#import <AGRegex/AGRegex.h>


@implementation BDSKJSTORWebParser

+ (BOOL)canParseDocument:(DOMDocument *)domDocument fromURL:(NSURL *)url{
    
    if ([url hasDomain:@"jstor.org"] == NO)
        return NO;
    
    AGRegex *absRegex = [AGRegex regexWithPattern:@"^/stable/[0-9]+"];
	BOOL isAbstract = ([absRegex findInString:[url path]] != nil);
	
	return isAbstract;
	
}

- (void)startCitationDownloads {
    
	// extract JSTOR article number
	AGRegex *jstorRegex = [AGRegex regexWithPattern:@"^/stable/([0-9]+)"];
	AGRegexMatch *jstorMatch = [jstorRegex findInString:[[self URL] path]];
	
    if ([jstorMatch count] == 2) {
        
        NSString *jstorNumber = [jstorMatch groupAtIndex:1];
        NSURL *url = [self URL];
        
        // download BibTeX data
        NSURL *bibtexURL = [NSURL URLWithString:[@"/citation/text/" stringByAppendingString:jstorNumber] relativeToURL:url];
        
        NSURLRequest *request = [NSURLRequest requestWithURL:bibtexURL];
        
        [self addDownloadWithRequest:request contextInfo:nil];
    }
}

- (NSString *)bibTeXStringFromDownload:(BDSKCitationDownload *)download {
    NSString *bibtexString = [download string];
    
    // remove characters before the first @ symbol
    NSRange range = [bibtexString rangeOfString:@"@"];
    
    if (range.location == NSNotFound)
        return nil;
    
    return [bibtexString substringFromIndex:range.location];
}

+ (NSString *)name { return @"JSTOR"; }

+ (NSString *)address { return @"https://www.jstor.org/"; }

+ (NSString *)info { return NSLocalizedString(@"JSTOR archives.", @"Description for JSTOR site"); }

+ (BDSKParserFeature)feature { return BDSKParserFeatureSubscription; }

@end
