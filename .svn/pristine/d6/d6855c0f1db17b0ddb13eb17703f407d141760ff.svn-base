//
//  BDSKInspireParser.m
//  Bibdesk
//
//  Created by Christiaan Hofman on 5/24/08.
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

#import "BDSKInspireParser.h"
#import "DOMNode_BDSKExtensions.h"
#import "NSURL_BDSKExtensions.h"
#import "NSError_BDSKExtensions.h"
#import "BibItem.h"
#import "BDSKStringConstants.h"


@implementation BDSKInspireParser

+ (BOOL)canParseDocument:(DOMDocument *)domDocument fromURL:(NSURL *)url {
    return [[[url host] lowercaseString] isEqualToString:@"inspirehep.net"] &&
            [url hasFirstPathComponent:@"literature"] &&
            ([[url query] length] > 0 || [[url path] length] > 12);
}

+ (BOOL)shouldMonitorURL:(NSURL *)url {
    return [[[url host] lowercaseString] isEqualToString:@"inspirehep.net"];
}

- (void)startCitationDownloads {
    NSMutableString *downloadURLString = [[[self URL] absoluteString] mutableCopy];
    NSUInteger idx = [downloadURLString rangeOfString:@"/literature"].location;

    if (idx != NSNotFound) {
        [downloadURLString insertString:@"/api" atIndex:idx];
        NSURL *downloadURL = [NSURL URLWithString:downloadURLString];
        NSMutableURLRequest *request = [NSMutableURLRequest requestWithURL:downloadURL];
        [request setValue:@"application/x-bibtex" forHTTPHeaderField:@"Accept"];
        
        [self addDownloadWithRequest:request contextInfo:nil];
    }
}

+ (NSString *)name {return @"INSPIRE"; }

+ (NSString *)address { return @"https://inspirehep.net/"; }

+ (NSString *)info { return NSLocalizedString(@"INSPIRE database of literature on particle physics.", @"Description for INSPIRE site"); }

+ (BDSKParserFeature)feature { return BDSKParserFeaturePublic; }

@end 
