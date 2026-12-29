//
// BDSKStringParser.h
// Bibdesk
//
// Created by Adam Maxwell on 02/07/06.
/*
 This software is Copyright (c) 2006
 Adam Maxwell. All rights reserved.
 
 Redistribution and use in source and binary forms, with or without
 modification, are permitted provided that the following conditions
 are met:
 
 - Redistributions of source code must retain the above copyright
 notice, this list of conditions and the following disclaimer.
 
 - Redistributions in binary form must reproduce the above copyright
 notice, this list of conditions and the following disclaimer in
 the documentation and/or other materials provided with the
 distribution.
 
 - Neither the name of Adam Maxwell nor the names of any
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

#import "BDSKStringParser.h"
#import "NSError_BDSKExtensions.h"
#import "BDSKBibTeXParser.h"
#import "BDSKPubMedParser.h"
#import "BDSKRISParser.h"
#import "BDSKMARCParser.h"
#import "BDSKReferenceMinerParser.h"
#import "BDSKJSTORParser.h"
#import "BDSKWebOfScienceParser.h"
#import "BDSKDublinCoreXMLParser.h"
#import "BDSKPRISMParser.h"
#import "BDSKReferParser.h"
#import "BDSKMODSParser.h"
#import "BDSKSciFinderParser.h"
#import "BDSKPubMedXMLParser.h"
#import "BDSKDOIParser.h"
#import "BDSKErrorObjectController.h"
#import "NSString_BDSKExtensions.h"
#import "NSURL_BDSKExtensions.h"
#import "BibItem.h"

@implementation BDSKStringParser

static Class classForType(BDSKStringType stringType)
{
    switch(stringType){
		case BDSKStringTypePubMed:          return [BDSKPubMedParser class];
		case BDSKStringTypeRIS:             return [BDSKRISParser class];
		case BDSKStringTypeMARC:            return [BDSKMARCParser class];
		case BDSKStringTypeReferenceMiner:  return [BDSKReferenceMinerParser class];
		case BDSKStringTypeJSTOR:           return [BDSKJSTORParser class];
        case BDSKStringTypeWOS:             return [BDSKWebOfScienceParser class];
        case BDSKStringTypeDublinCore:      return [BDSKDublinCoreXMLParser class];
        case BDSKStringTypePRISM:           return [BDSKPRISMParser class];
        case BDSKStringTypeRefer:           return [BDSKReferParser class];
        case BDSKStringTypeMODS:            return [BDSKMODSParser class];
        case BDSKStringTypeSciFinder:       return [BDSKSciFinderParser class];
        case BDSKStringTypePubMedXML:       return [BDSKPubMedXMLParser class];
        case BDSKStringTypeDOI:             return [BDSKDOIParser class];
        default:                            return Nil;
    }
}

+ (BOOL)canParseString:(NSString *)string ofType:(BDSKStringType)stringType{
    if (stringType == BDSKStringTypeUnknown)
        stringType = [string contentStringType];
    Class parserClass = classForType(stringType);
    BDSKASSERT(parserClass == Nil || [parserClass conformsToProtocol:@protocol(BDSKStringParser)]);
    return [parserClass canParseString:string];
}

+ (NSArray *)itemsFromString:(NSString *)string ofType:(BDSKStringType)stringType error:(NSError **)outError{
    if (stringType == BDSKStringTypeUnknown)
        stringType = [string contentStringType];
    BDSKASSERT(stringType != BDSKStringTypeBibTeX);
    BDSKASSERT(stringType != BDSKStringTypeNoKeyBibTeX);
    Class parserClass = classForType(stringType);
    BDSKASSERT(parserClass == Nil || [parserClass conformsToProtocol:@protocol(BDSKStringParser)]);
    if (Nil == parserClass && outError){
        *outError = [NSError localErrorWithCode:kBDSKParserUnsupported localizedDescription:NSLocalizedString(@"Unsupported or invalid format", @"error when parsing text fails") localizedRecoverySuggestion:NSLocalizedString(@"BibDesk was not able to determine the syntax of this data.  It may be incorrect or an unsupported type of text.", @"error description when parsing text fails")];
    }
    return [parserClass itemsFromString:string error:outError];
}

+ (NSArray *)itemsFromString:(NSString *)string ofType:(BDSKStringType)type owner:(id <BDSKOwner>)owner error:(NSError **)outError {
    NSArray *newPubs = nil;
    NSError *parseError = nil;
    
    // @@ BDSKStringParser doesn't handle any BibTeX types, so it's not really useful as a funnel point for any string type, since each usage requires special casing for BibTeX.
    if(BDSKStringTypeUnknown == type)
        type = [string contentStringType];
    
    if(type == BDSKStringTypeBibTeX){
        newPubs = [BDSKBibTeXParser itemsFromString:string owner:owner error:&parseError];
    }else if(type == BDSKStringTypeNoKeyBibTeX){
        newPubs = [BDSKBibTeXParser itemsFromString:[string stringWithPhoneyCiteKeys:[BibItem placeholderCiteKey]] owner:owner error:&parseError];
    }else if(type == BDSKStringTypeDOI){
        newPubs = [BDSKDOIParser itemsFromString:string owner:owner error:&parseError];
	}else{
        // this will create the NSError if the type is unrecognized
        newPubs = [self itemsFromString:string ofType:type error:&parseError];
    }
    
    if([parseError isLocalErrorWithCode:kBDSKBibTeXParserFailed]){
        NSMutableDictionary *userInfo = [NSMutableDictionary dictionary];
        [userInfo setValue:NSLocalizedString(@"Error Reading String", @"Message in alert dialog when failing to parse dropped or copied string") forKey:NSLocalizedDescriptionKey];
        [userInfo setValue:NSLocalizedString(@"There was a problem inserting the data. Do you want to ignore this data, open a window containing the data to edit it and remove the errors, or keep going and use everything that BibDesk could parse?\n(It's likely that choosing \"Keep Going\" will lose some data.)", @"Informative text in alert dialog") forKey:NSLocalizedRecoverySuggestionErrorKey];
        [userInfo setValue:[BDSKErrorObjectController sharedErrorObjectController] forKey:NSRecoveryAttempterErrorKey];
        [userInfo setValue:@[NSLocalizedString(@"Cancel", @"Button title"), NSLocalizedString(@"Keep going", @"Button title"), NSLocalizedString(@"Edit data", @"Button title")] forKey:NSLocalizedRecoveryOptionsErrorKey];
        [userInfo setValue:parseError forKey:NSUnderlyingErrorKey];
        NSError *error = [NSError localErrorWithCode:kBDSKBibTeXParserFailed userInfo:userInfo];
        parseError = error;
    }
    
	if(type == BDSKStringTypeNoKeyBibTeX && parseError == nil){
        // return an error when we inserted temporary keys, let the caller decide what to do with it
        // don't override a parseError though, as that is probably more relevant
        parseError = [NSError localErrorWithCode:kBDSKHadMissingCiteKeys localizedDescription:NSLocalizedString(@"Temporary Cite Keys", @"Error description")];
    }
    
	if(outError) *outError = parseError;
    return newPubs;
}

@end


@implementation NSString (BDSKStringParserExtensions)

- (BDSKStringType)contentStringType{
    if([BDSKBibTeXParser canParseString:self])
        return BDSKStringTypeBibTeX;
    if([BDSKReferenceMinerParser canParseString:self])
        return BDSKStringTypeReferenceMiner;
    if([BDSKPubMedParser canParseString:self])
        return BDSKStringTypePubMed;
    if([BDSKRISParser canParseString:self])
        return BDSKStringTypeRIS;
    if([BDSKMARCParser canParseString:self])
        return BDSKStringTypeMARC;
    if([BDSKJSTORParser canParseString:self])
        return BDSKStringTypeJSTOR;
    if([BDSKWebOfScienceParser canParseString:self])
        return BDSKStringTypeWOS;
    if([BDSKBibTeXParser canParseStringAfterFixingKeys:self])
        return BDSKStringTypeNoKeyBibTeX;
    if([BDSKReferParser canParseString:self])
        return BDSKStringTypeRefer;
    if([BDSKMODSParser canParseString:self])
        return BDSKStringTypeMODS;
    if([BDSKSciFinderParser canParseString:self])
        return BDSKStringTypeSciFinder;
    if([BDSKPubMedXMLParser canParseString:self])
        return BDSKStringTypePubMedXML;
    if([BDSKPRISMParser canParseString:self])
        return BDSKStringTypePRISM;
    if([BDSKDOIParser canParseString:self])
        return BDSKStringTypeDOI;
	// don't check DC, as the check is too unreliable
    return BDSKStringTypeUnknown;
}

@end
