//
//  BDSKTypeNameFormatter.m
//  BibDesk
//
//  Created by Michael McCracken on Sat Sep 27 2003.
/*
 This software is Copyright (c) 2003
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

//
//  File Description: BDSKFieldNameFormatter
//
//  This is a formatter that makes sure you can't enter invalid field names.
//



#import "BDSKTypeNameFormatter.h"
#import "NSString_BDSKExtensions.h"


@implementation BDSKTypeNameFormatter

@synthesize allowsEmptyString;

- (NSString *)stringForObjectValue:(id)obj{
    return obj;
}

- (BOOL)getObjectValue:(id *)obj forString:(NSString *)string errorDescription:(NSString **)error{
    if (allowsEmptyString == NO && [NSString isEmptyString:string]){
        if(error) *error = NSLocalizedString(@"Empty type names are not allowed.", @"Error description");
        return NO;
    }
    NSRange r = [string rangeOfCharacterFromSet:[[BDSKTypeManager sharedManager] invalidFieldNameCharacterSet]];
    if ( r.location != NSNotFound) {
        if (error) *error = NSLocalizedString(@"The type name contains an invalid character", @"field name warning");
        return NO;
    }
    *obj = [string entryType];
    return YES;
}

// This is currently the same deal as what we check for in cite-keys, but in a different class
// because that may change.

- (BOOL)isPartialStringValid:(NSString **)partialStringPtr proposedSelectedRange:(NSRangePointer)proposedSelRangePtr originalString:(NSString *)origString originalSelectedRange:(NSRange)origSelRange errorDescription:(NSString **)error {
    NSString *partialString = *partialStringPtr;
    NSCharacterSet *invalidSet = [[BDSKTypeManager sharedManager] invalidFieldNameCharacterSet];
    NSIndexSet *indexes = [partialString indexesOfCharactersInSet:invalidSet];
    if ([indexes count]) {
        if ([indexes count] < [partialString length]) {
            NSMutableString *new = [partialString mutableCopy];
            [new deleteCharactersAtIndexes:indexes];
            *partialStringPtr = new;
            if (proposedSelRangePtr->length > 0)
                proposedSelRangePtr->length -= [indexes countOfIndexesInRange:*proposedSelRangePtr];
            if (proposedSelRangePtr->location > 0)
                proposedSelRangePtr->location -= [indexes countOfIndexesInRange:NSMakeRange(0, proposedSelRangePtr->location)];
        } else {
            *partialStringPtr = origString;
            *proposedSelRangePtr = origSelRange;
        }
        if (error) *error = NSLocalizedString(@"The type name contains an invalid character", @"field name warning");
        return NO;
    }
    if ( [partialString rangeOfCharacterFromSet:[NSCharacterSet uppercaseLetterCharacterSet]].location != NSNotFound) {
        // this is a BibDesk requirement, since we expect type names to be lowercase
        *partialStringPtr = [partialString entryType];
        return NO;
    }
    else return YES;
}


@end
