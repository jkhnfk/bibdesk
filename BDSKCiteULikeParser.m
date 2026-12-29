//
//  BDSKCiteULikeParser.m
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

#import "BDSKCiteULikeParser.h"
#import "BibItem.h"
#import "DOMNode_BDSKExtensions.h"


@implementation BDSKCiteULikeParser

+ (NSString *)citationNodeXPath { return @"./body//div[@id='export']/table//td/a[text()='BibTeX']"; }

+ (NSString *)citationURLStringFromNode:(DOMNode *)node {
    NSMutableString *urlString = [[node stringValueOfAttribute:@"href"] mutableCopy];
    
    [urlString replaceOccurrencesOfString:@"/bibtex_options/" withString:@"/bibtex/" options:NSCaseInsensitiveSearch range:NSMakeRange(0, [urlString length])];
    
    [urlString appendString:@"?do_username_prefix=0&key_type=0&incl_amazon=1&clean_urls=1&smart_wrap=0&q="];
    
    return urlString;
}

+ (NSString *)name { return @"CiteULike"; }

+ (NSString *)address { return @"http://www.citeulike.org/"; }

+ (BDSKParserFeature)feature { return BDSKParserFeaturePublic; }

@end 

