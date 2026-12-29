//
//  BDSKFormatStringFormatter.m
//  Bibdesk
//
//  Created by Christiaan Hofman on 1/19/10.
/*
 This software is Copyright (c) 2010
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

#import "BDSKFormatStringFormatter.h"
#import "BDSKFormatParser.h"


@implementation BDSKFormatStringFormatter

@synthesize formatError;

- (instancetype)initWithField:(NSString *)field {
    // initWithFrame sets up the entire text system for us
    if(self = [super init]){
        BDSKASSERT(field != nil);
        parseField = field;
    }
    return self;
}

- (NSString *)stringForObjectValue:(id)obj{
    return obj;
}

- (NSString *)editingStringForObjectValue:(id)obj {
    // make sure the ivars are up-to-date
    [self attributedStringForObjectValue:obj withDefaultAttributes:nil];
    return obj;
}

- (NSAttributedString *)attributedStringForObjectValue:(id)obj withDefaultAttributes:(NSDictionary *)attrs{
    NSAttributedString *attrString = nil;
    NSString *errorString = nil;
    
    if ([obj isEqualToString:[attributedString string]]) {
        attrString = attributedString;
    } else {
        [BDSKFormatParser validateFormat:&obj attributedFormat:&attrString forField:parseField error:&errorString];
        
        attributedString = attrString;
        formatError = errorString;
    }
    
    return attrString;
}

- (BOOL)getObjectValue:(id *)obj forString:(NSString *)string errorDescription:(NSString **)error{
    *obj = string;
    return YES;
}

- (BOOL)isPartialStringValid:(NSString **)partialStringPtr proposedSelectedRange:(NSRangePointer)proposedSelRangePtr originalString:(NSString *)origString originalSelectedRange:(NSRange)origSelRange errorDescription:(NSString **)error{
    NSString *format = [[self attributedStringForObjectValue:*partialStringPtr withDefaultAttributes:nil] string];
	
	if (NO == [format isEqualToString:*partialStringPtr]) {
		NSUInteger length = [format length];
		*partialStringPtr = format;
		if ([format isEqualToString:origString]) 
			*proposedSelRangePtr = origSelRange;
		else if (NSMaxRange(*proposedSelRangePtr) > length){
			if ((*proposedSelRangePtr).location <= length)
				*proposedSelRangePtr = NSIntersectionRange(*proposedSelRangePtr, NSMakeRange(0, length));
			else
				*proposedSelRangePtr = NSMakeRange(length, 0);
		}
        if (error) *error = formatError;
		return NO;
	} else return YES;
}

@end
