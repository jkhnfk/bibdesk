//
//  BDSKMASParser.m
//  Bibdesk
//
//  Created by Christiaan Hofman on 1/9/12.
/*
 This software is Copyright (c) 2012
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

#import "BDSKMASParser.h"
#import "BibItem.h"
#import "NSString_BDSKExtensions.h"
#import <AGRegex/AGRegex.h>


@implementation BDSKMASParser

+ (NSString *)citationNodeXPath { return @"./body//a[starts-with(@href,'../../UserInput/EditPublication?id=') or starts-with(@href,'Publication/') or starts-with(@href,'/Publication/')]"; }

+ (NSString *)citationURLStringFromNode:(DOMNode *)node {
    NSString *href = [(DOMElement *)node getAttribute:@"href"];
    
    NSString *pattern = @"^\\.\\./\\.\\./UserInput/EditPublication\\?id\\=([0-9]+)$";
    if ([href hasPrefix:@"Publication/"])
        pattern = @"^Publication/([0-9]+)/";
    else if ([href hasPrefix:@"/Publication/"])
        pattern = @"^/Publication/([0-9]+)/";
    
    AGRegex *idRegex = [AGRegex regexWithPattern:pattern];
    AGRegexMatch *match = [idRegex findInString:href];
    
    return match == nil ? nil : [NSString stringWithFormat:@"/%@.bib?type=2&format=0", [match groupAtIndex:1]];
}

- (NSString *)bibTeXStringFromDownload:(BDSKCitationDownload *)download {
    return [[super bibTeXStringFromDownload:download] stringWithPhoneyCiteKeys:[BibItem defaultCiteKey]];
}

+ (NSString *)name { return @"MAS"; }

+ (NSString *)address { return @"https://academic.microsoft.com/"; }

+ (NSString *)info { return NSLocalizedString(@"Microsoft Academic Search (MAS) is a free academic search engine developed by Microsoft Research.", @"Description for the MAS microformat"); }

+ (BDSKParserFeature)feature { return BDSKParserFeaturePublic; }

@end
