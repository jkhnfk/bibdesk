//
//  BDSKNumdamParser.m
//  Bibdesk
//
//  Created by Sven-S. Porst on 2009-04-08.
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

#import "BDSKNumdamParser.h"
#import "BDSKMathSciNetParser.h"
#import "BDSKZentralblattParser.h"
#import "BibItem.h"
#import "DOMNode_BDSKExtensions.h"
#import "NSURL_BDSKExtensions.h"
#import <AGRegex/AGRegex.h>


@implementation BDSKNumdamParser

// Recognise Numdam pages by their server name ending in numdam.org.
+ (BOOL)canParseDocument:(DOMDocument *)domDocument fromURL:(NSURL *)url{
    
    if ([url hasDomain:@"numdam.org"] == NO)
        return NO;
    
    DOMNode * tableCell = [[domDocument documentElement] singleNodeForXPath:@".//td[@id='contenu']"];

    return tableCell != nil;
}

// Find references from Zentralblatt Math referred to by the page. Then look them up. Insert link to NUMDAM in the item's own record.
// (Support for MatSciNet is currently commented out as their lookup script requires online-style MR1234567 identifiers and NUMDAM uses paper-style identifiers a la 16,957b.)
- (void)startCitationDownloads {
    
    DOMNode * tableCell = [[[self domDocument] documentElement] singleNodeForXPath:@".//td[@id='contenu']"];
    NSString * content = [tableCell textContent];
    
    NSArray * rawReferences = [content componentsSeparatedByString:@"\n"];
    
    // NSMutableArray * MRReferences = [NSMutableArray arrayWithCapacity:[rawReferences count]];
    NSMutableArray * ZMathReferences = [NSMutableArray arrayWithCapacity:[rawReferences count]];
    
    // MR Regexp should cover things like  MR 16,957b / MR 46 #912. Spaces are normal for main item and non-breaking for bibliography items.
    // AGRegex * MRRegexp = [AGRegex regexWithPattern:@"MR[ \302\240]([0-9#,a-zA-Z: ]*[0-9a-z])" options:0];
    
    // Zbl Regexp should cover things like  Zbl 0374.57002. Spaces are normal for main item and non-breaking for bibliography items.
    AGRegex * ZMathRegexp = [AGRegex regexWithPattern:@"Zbl[ \302\240]([0-9]+\\.[0-9]+)" options:0];
    AGRegexMatch * match;
    
    
    // BOOL firstMRIDIsOwnId = NO; // to know whether the initial BibItem is for this item later on
    BOOL firstZMathIDIsOwnId = NO; // to know whether the initial BibItem is for this item later on
    BOOL inReferences = NO;
    for (NSString *item in rawReferences) {
        if ([item rangeOfString:@"References"].location != NSNotFound) { inReferences = YES; }
        /*
         match = [MRRegexp findInString:item];
         NSObject * MRID = nil;
         if (match) {
         NSUInteger count;
         MRID = [[match groupAtIndex:1] stringByReplacingOccurrencesOfString:@" #" withString:@":" options:NSLiteralSearch replacements:&count];
         }
         */
        
        match = [ZMathRegexp findInString:item];
        NSObject * ZMathID = nil;
        if (match) {
            ZMathID = [match groupAtIndex:1];
        }
        
        /*
         if (MRID) {
         [MRReferences addObject:MRID];
         if ( !inReferences ) {
         firstMRIDIsOwnId = YES;
         inReferences = YES;
         }
         } else
         */
        if (ZMathID) {
            [ZMathReferences addObject:ZMathID];
            if ( !inReferences ) {
                firstZMathIDIsOwnId = YES;
                inReferences = YES;
            }
        }
    }
    
    NSString * URLString = nil;
    AGRegex * URLRegexp = [AGRegex regexWithPattern:@"stable URL: ([a-zA-Z0-9:=./?_]*)" options:0];
    match = [URLRegexp findInString:content];
    if ([match count] >= 2)
        URLString = [match groupAtIndex:1];
    
    /*
     NSArray * MRRequests = [BDSKMathSciNetParser bibTeXRequestsForMRIDs:ZMathReferences serverName:nil];
     
     for (NSURLRequest *request in MRRequests) {
     NSDictionary *contextInfo = [NSDictionary dictionaryWithObjectsAndKeys:[BDSKMathSciNetParser class], @"parserClass", firstMRIDIsOwnId ? URLString : nil, @"URLString", nil];
     [self addDownloadWithRequest:request contextInfo:contextInfo];
     firstMRIDIsOwnId = NO;
     }
     */
    
    NSArray * ZMathRequests = [BDSKZentralblattParser bibTeXRequestsForZMathIDs:ZMathReferences serverName:nil];
    
    for (NSURLRequest *request in ZMathRequests) {
        NSDictionary *contextInfo = [NSDictionary dictionaryWithObjectsAndKeys:[BDSKZentralblattParser class], @"parserClass", firstZMathIDIsOwnId ? URLString : nil, @"URLString", nil];
        [self addDownloadWithRequest:request contextInfo:contextInfo];
        firstZMathIDIsOwnId = NO;
    }
}

- (NSArray *)itemsFromDownload:(BDSKCitationDownload *)download error:(NSError **)outError {
    Class parserClass = (Class)[[download contextInfo] objectForKey:@"parserClass"];
    
    return [parserClass itemsFromDownload:download parser:self error:outError];
}

+ (NSString *)name { return @"NUMDAM"; }

+ (NSString *)address { return @"http://www.numdam.org/"; }

+ (NSString *)info { return NSLocalizedString(@"NUMDAM (Num\303\251risation de documents anciens math\303\251matiques) provides digital versions of old mathematical papers. The site itself is public but BibDesk\342\200\231s support for it requires access to the Zentralblatt Math service.", @"Description for NUMDAM site"); }

+ (BDSKParserFeature)feature { return BDSKParserFeatureSubscription; }

@end

