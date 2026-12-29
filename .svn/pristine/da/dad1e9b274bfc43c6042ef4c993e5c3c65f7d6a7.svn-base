//
//  BDSKGoogleScholarParser.m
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

#import "BDSKGoogleScholarParser.h"
#import "DOMNode_BDSKExtensions.h"


@implementation BDSKGoogleScholarParser

+ (NSString *)citationNodeXPath { return @"./body//a[contains(text(),'BibTeX')]"; }

+ (BOOL)canParseDocument:(DOMDocument *)domDocument fromURL:(NSURL *)url{
    // !!! other countries end up with e.g. scholar.google.be; checking for scholar.google.com may fail in those cases
    // also some sites access google scholar via an ezproxy, so the suffix could be quite complex
    if (NO == [[[url host] lowercaseString] hasPrefix:@"scholar.google."])
        return NO;
    
    DOMNode *node = [[domDocument documentElement] singleNodeForXPath:[self citationNodeXPath]];
    
    return node != nil;
}

+ (NSString *)name {return @"Google Scholar"; }

+ (NSString *)address { return @"https://scholar.google.com/"; }

+ (NSString *)info { return NSLocalizedString(@"Google\342\200\231s attempt to provide a universal search for and in research related literature. Please go to \342\200\230Scholar Settings\342\200\231 and set the \342\200\230Bibliography manager\342\200\231 option to \342\200\230Show links to import citations into BibTeX\342\200\231 for it to work.", @"Description for Google Scholar site"); }

+ (BDSKParserFeature)feature { return BDSKParserFeaturePublic; }

@end 

