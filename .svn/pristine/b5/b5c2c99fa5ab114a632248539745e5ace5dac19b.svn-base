//
//  BDSKProjectEuclidParser.m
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

#import "BDSKProjectEuclidParser.h"
#import "BDSKMathSciNetParser.h"
#import "BDSKZentralblattParser.h"
#import "BibItem.h"
#import "DOMNode_BDSKExtensions.h"
#import "NSURL_BDSKExtensions.h"
#import <AGRegex/AGRegex.h>


@implementation BDSKProjectEuclidParser

// Recognise Project Euclid pages by their server name ending in projecteuclid.org.
+ (BOOL)canParseDocument:(DOMDocument *)domDocument fromURL:(NSURL *)url{
	
    if ([url hasDomain:@"projecteuclid.org"] == NO)
        return NO;
    
    DOMNode * identifier = [[domDocument documentElement] singleNodeForXPath:@".//div[@id='identifier']/p"];

	return identifier != nil;
}

// Find references for Mathematical Reviews and Zentralblatt Math in the page. Then look them up, giving preference to MSN if both are available.
- (void)startCitationDownloads {
    
	DOMNode * identifier = [[[self domDocument] documentElement] singleNodeForXPath:@".//div[@id='identifier']/p"];
	
    NSArray *MRRequests = nil;
    NSArray *ZMathRequests = nil;

    if ( identifier ) {
        
        NSString * identifierString = [identifier textString];
        
        AGRegex * MRRegexp = [AGRegex regexWithPattern:@"MR([1-9][0-9]*)" options:0];
        AGRegex * ZMathRegexp = [AGRegex regexWithPattern:@"Zentralblatt.* ([0-9.]+)" options:0];
        AGRegexMatch * match;
        
        NSString * myMRID = nil;
        NSString * myZMathID = nil;
        
        // find IDs for the item itself
        match = [MRRegexp findInString:identifierString];
        myMRID = [match groupAtIndex:1];
        if (myMRID == nil) {
            match = [ZMathRegexp findInString:identifierString];
            myZMathID = [match groupAtIndex:1];
        }
        
        // Set up arrays for the lists of MathSciNet and Zentralblatt IDs. These will have the ID for the current element at position 0 and contain NSNull when no ID is found for the respective service.
        NSArray * references = [[[self domDocument] documentElement] nodesForXPath:@".//div[@id='references']/div[@class='ref-block']"];
        NSMutableArray * MRIDs = [NSMutableArray arrayWithObjects:myMRID, nil];
        NSMutableArray * ZMathIDs = [NSMutableArray arrayWithObjects:myZMathID, nil];
        
        for (DOMElement * reference in references) {
            NSString * referenceString = [reference textString];

            match = [MRRegexp findInString:referenceString];
            NSString * referenceID = [[match string] substringWithRange:[match rangeAtIndex:1]];
            if (referenceID) {
                [MRIDs addObject:referenceID];
            } else {
                match = [ZMathRegexp findInString:referenceString];
                referenceID = [[match string] substringWithRange:[match rangeAtIndex:1]];
                if (referenceID)
                    [ZMathIDs addObject:referenceID];
            }
        }
        
        AGRegex * ProjectEuclidRegexp = [AGRegex regexWithPattern:@"(https://projecteuclid.org/[^\\s]*)" options:0];
        match = [ProjectEuclidRegexp findInString:identifierString];
        NSString * projectEuclidURLString = [match groupAtIndex:1];
        
        MRRequests = [BDSKMathSciNetParser bibTeXRequestsForMRIDs:MRIDs serverName:nil];
        
        NSString *URLString = myMRID ? projectEuclidURLString : nil;
        for (NSURLRequest *request in MRRequests) {
            NSDictionary *contextInfo = [NSDictionary dictionaryWithObjectsAndKeys:[BDSKMathSciNetParser class], @"parserClass", URLString, @"URLString", nil];
            [self addDownloadWithRequest:request contextInfo:contextInfo];
            URLString = nil;
        }
        
        ZMathRequests = [BDSKZentralblattParser bibTeXRequestsForZMathIDs:ZMathIDs serverName:nil];
        
        URLString = myZMathID ? projectEuclidURLString : nil;
        for (NSURLRequest *request in ZMathRequests) {
            NSDictionary *contextInfo = [NSDictionary dictionaryWithObjectsAndKeys:[BDSKZentralblattParser class], @"parserClass", URLString, @"URLString", nil];
            [self addDownloadWithRequest:request contextInfo:contextInfo];
            URLString = nil;
        }
    }
}

- (NSArray *)itemsFromDownload:(BDSKCitationDownload *)download error:(NSError **)outError {
    Class parserClass = (Class)[[download contextInfo] objectForKey:@"parserClass"];
    
    return [parserClass itemsFromDownload:download parser:self error:outError];
}

+ (NSString *)name {return @"Project Euclid"; }

+ (NSString *)address { return @"https://projecteuclid.org/"; }

+ (NSString *)info { return NSLocalizedString(@"Project Euclid provides a publishing platform for \342\200\230independent and society journals\342\200\231 in mathematics and statistics. BibDesk can provide bibliographic information for its articles if you have access to MathSciNet or Zentralblatt Math.", @"Description for Project Euclid site"); }

+ (BDSKParserFeature)feature { return BDSKParserFeatureSubscription; }

@end

