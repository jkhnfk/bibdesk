//
//  BDSKDOIParser.m
//  Bibdesk
//
//  Created by Christiaan Hofman on 8/11/16.
/*
 This software is Copyright (c) 2016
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

#import "BDSKDOIParser.h"
#import "BDSKBibTeXParser.h"
#import "NSURL_BDSKExtensions.h"
#import "NSError_BDSKExtensions.h"
#import "BibItem.h"
#import "BDSKDownloader.h"
#import "NSString_BDSKExtensions.h"
#import <AGRegex/AGRegex.h>

@implementation BDSKDOIParser

+ (BOOL)canParseString:(NSString *)string{
    AGRegex *doiRegex = [AGRegex regexWithPattern:@"^(doi:|https?://(dx\\.)?doi\\.org/)?10\\.[0-9]{4,}(\\.[0-9]+)*/\\S+$" options:AGRegexCaseInsensitive];
    return [doiRegex findInString:string] != nil;
}

// See https://www.crossref.org/blog/turning-dois-into-formatted-citations/

+ (NSArray *)itemsFromString:(NSString *)itemString error:(NSError **)outError{
    return [self itemsFromString:itemString owner:nil error:outError];
}

+ (NSURLRequest *)requestForDOIString:(NSString *)doi {
    NSURL *baseURL = nil;
    
    if ([doi rangeOfString:@"://"].location == NSNotFound) {
        // DOI manual says this is a safe URL to resolve with for the foreseeable future
        baseURL = [NSURL URLWithString:@"https://doi.org/"];
        // remove any text prefix, which is not required for a valid DOI, but may be present; DOI starts with "10"
        // http://www.doi.org/handbook_2000/enumeration.html#2.2
        NSRange range = [doi rangeOfString:@"10."];
        if (range.location != NSNotFound)
            doi = [doi substringFromIndex:range.location];
        doi = [doi stringByAddingPercentEscapesForPath];
    }
    
    NSURL *doiURL = [[NSURL URLWithStringByNormalizingPercentEscapes:doi baseURL:baseURL] absoluteURL];
    NSMutableURLRequest *request = [NSMutableURLRequest requestWithURL:doiURL cachePolicy:NSURLRequestUseProtocolCachePolicy timeoutInterval:10.0];
    [request setValue:@"application/x-bibtex, text/bibliography;style=bibtex;q=0.5" forHTTPHeaderField:@"Accept"];
    
    return request;
}

+ (NSArray *)itemsFromData:(NSData *)data encodingName:(NSString *)encodingName owner:(id<BDSKOwner>)owner{
    BibItem *item = nil;
    if (data) {
        NSString *bibtexString = nil;
        NSStringEncoding encoding = [NSString encodingForIANACharSetName:encodingName] ?: NSUTF8StringEncoding;
        bibtexString = [[[NSString alloc] initWithData:data encoding:encoding] stringByRemovingSurroundingWhitespace];
        if (bibtexString && [BDSKBibTeXParser canParseString:bibtexString]) {
            NSError *error = nil;
            item = [[BDSKBibTeXParser itemsFromString:bibtexString owner:owner error:&error] firstObject];
            if ([error isLocalErrorWithCode:kBDSKBibTeXParserFailed])
                item = nil;
            
        }
    }
    return item ? @[item] : nil;
}

+ (NSArray *)itemsFromString:(NSString *)itemString owner:(id<BDSKOwner>)owner error:(NSError **)outError{
    NSURLRequest *request = [self requestForDOIString:itemString];
    NSURLResponse *response = nil;
    NSData *btData = [[BDSKDownloader sharedDownloader] downloadDataWithRequest:request returningResponse:&response error:NULL];
    NSArray *items = [self itemsFromData:btData encodingName:[response textEncodingName] owner:owner];

    if (items == nil && outError) *outError = [NSError localErrorWithCode:kBDSKParserFailed localizedDescription:NSLocalizedString(@"Unable to get bibtex data for DOI", @"Error description")];
    
    return items;
}

+ (void)itemsFromString:(NSString *)itemString owner:(id<BDSKOwner>)owner completionHandler:(void (^)(NSArray<BibItem *> *publications))completionHandler {
    NSURLRequest *request = [self requestForDOIString:itemString];
    [[BDSKDownloader sharedDownloader] downloadDataWithRequest:request completionHandler:^(NSData *data, NSURLResponse *response, NSError *error){
        completionHandler([self itemsFromData:data encodingName:[response textEncodingName] owner:owner]);
    }];
}

@end
