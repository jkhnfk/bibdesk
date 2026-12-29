//
//  BDSKIUCrParser.m
//  BibDesk
//
//  Created by Christiaan on 12/02/2018.
/*
 This software is Copyright (c) 2018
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

#import "BDSKIUCrParser.h"
#import "DOMNode_BDSKExtensions.h"


@implementation BDSKIUCrParser

+ (NSString *)citationNodeXPath { return @"./body//table[@class='citation']//td/input[@name='cnor' and string-length(@value)!=0]"; }

+ (NSString *)citationURLStringFromNode:(DOMNode *)node {
    NSString *cnorValue = [node stringValueOfAttribute:@"value"];
    return [@"//scripts.iucr.org/cgi-bin/biblio?Action=download&saveas=BIBTeX&cnor=" stringByAppendingString:cnorValue];
}

+ (NSString *)name { return @"IUCr"; }

+ (NSString *)address { return @"https://iucr.org/"; }

+ (NSString *)info { return NSLocalizedString(@"IUCr portal.  Browsing and abstracts are free but full text requires a subscription.", @"Description for IUCr site"); }

+ (BDSKParserFeature)feature { return BDSKParserFeatureSubscription; }

@end
