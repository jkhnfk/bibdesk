//  BDSKComplexStringFormatter.m

//  Created by Michael McCracken on Mon Jul 22 2002.
/*
 This software is Copyright (c) 2002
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

#import "BDSKComplexStringFormatter.h"
#import "BDSKComplexString.h"
#import "NSString_BDSKExtensions.h"
#import "NSError_BDSKExtensions.h"
#import "BDSKMacroResolver.h"
#import "BDSKComplexStringEditor.h"
#import "NSColor_BDSKExtensions.h"

@implementation BDSKComplexStringFormatter

@synthesize editAsComplexString;

- (instancetype)init {
    return [self initWithMacroResolver:nil];
}

- (instancetype)initWithMacroResolver:(BDSKMacroResolver *)aMacroResolver {
    self = [super init];
    if (self) {
		editAsComplexString = NO;
		macroResolver = aMacroResolver;
        complexStringEditor = nil;
    }
    return self;
}

- (id)copyWithZone:(NSZone *)zone {
    return [[[self class] alloc] initWithMacroResolver:macroResolver];
}

- (void)dealloc {
    // should not happen
    if ([complexStringEditor isAttached])
        [complexStringEditor remove];
}

#pragma mark Implementation of formatter methods

- (NSString *)stringForObjectValue:(id)obj {
    return obj;
}

- (NSString *)editingStringForObjectValue:(id)obj {
	NSString *string = [self stringForObjectValue:obj];
	if ([obj isComplex])
        editAsComplexString = YES;
    editedValue  = obj;
    return editAsComplexString && [NSString isEmptyAsComplexString:string] == NO ? [string stringAsBibTeXString] : string;
}

- (NSAttributedString *)attributedStringForObjectValue:(id)obj withDefaultAttributes:(NSDictionary *)defaultAttrs{

    if ([obj isComplex] == NO && [obj isInherited] == NO)
        return nil;
    
	NSColor *color = nil;
    BOOL isSelected = [[defaultAttrs objectForKey:NSForegroundColorAttributeName] isEqual:[NSColor alternateSelectedControlTextColor]];
    if ([obj isComplex])
        color = [NSColor complexStringColorInherited:[obj isInherited] selected:isSelected];
    else if ([obj isInherited])
        color = [NSColor inheritedStringColorSelected:isSelected];
    if (color) {
        NSMutableDictionary *attrs = [[NSMutableDictionary alloc] initWithDictionary:defaultAttrs];
        [attrs setObject:color forKey:NSForegroundColorAttributeName];
        defaultAttrs = attrs;
    }
    
    return [[NSAttributedString alloc] initWithString:[obj expandedString] attributes:defaultAttrs];
}

- (BOOL)getObjectValue:(id *)obj forString:(NSString *)aString errorDescription:(NSString **)error{
    
    NSString *string = aString;
    // convert newlines to a single space, then collapse (mainly for paste/drag text, RFE #1457532)
    if([string rangeOfCharacterFromSet:[NSCharacterSet newlineCharacterSet]].length){
        string = [string stringByReplacingCharactersInSet:[NSCharacterSet newlineCharacterSet] withString:@" "];
        string = [string stringByCollapsingAndTrimmingCharactersInSet:[NSCharacterSet whitespaceCharacterSet]];
    }
    // remove control and other non-characters (mainly for paste/drag text, BUG #1481675)
    string = [string stringByReplacingCharactersInSet:[NSCharacterSet controlCharacterSet] withString:@""];
    string = [string stringByReplacingCharactersInSet:[NSCharacterSet illegalCharacterSet] withString:@""];
    
    if (editAsComplexString) {
        NSError *complexError = nil;
        string = [NSString stringWithBibTeXString:string macroResolver:macroResolver error:&complexError];
        if (string == nil && error)
            *error = [complexError localizedDescription];
    } else if ([string isStringTeXQuotingBalancedWithBraces:YES connected:NO] == NO) {
        string = nil;
        if (error)
            *error = NSLocalizedString(@"Unbalanced braces", @"error description");
    }
    
    if ([string isEqualAsComplexString:editedValue])
        string = editedValue;
    
    if (string == nil)
        return NO;
    else if (obj)
        *obj = string;
    return YES;
}

#pragma mark Complex string editor

- (void)setEditAsComplexString:(BOOL)flag {
    if (flag != editAsComplexString) {
        editAsComplexString = flag;
        if (editAsComplexString == NO && [complexStringEditor isAttached])
            [complexStringEditor remove];
    }
}

- (void)didStartEditor:(NSText *)textObj {
    if (editAsComplexString) {
        if (complexStringEditor == nil)
            complexStringEditor = [[BDSKComplexStringEditor alloc] initWithFormatter:self];
        [complexStringEditor attachToEditor:textObj];
    }
}

@end
