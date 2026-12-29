//
//  BDSKTypeTemplate.m
//  Bibdesk
//
//  Created by Christiaan Hofman on 10/9/07.
/*
 This software is Copyright (c) 2007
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

#import "BDSKTypeTemplate.h"
#import "BDSKToken.h"
#import "BDSKTypeManager.h"
#import "BDSKStringConstants.h"
#import "NSColor_BDSKExtensions.h"

NSNotificationName const BDSKTemplateDidChangeNotification = @"BDSKTemplateDidChangeNotification";

@implementation BDSKTypeTemplate

@synthesize pubType, included, defaultTemplate, requiredTokens, optionalTokens, itemTemplate;
@dynamic textColor, string;

+ (NSSet *)keyPathsForValuesAffectingValueForKey:(NSString *)key {
    NSSet *keyPaths = [super keyPathsForValuesAffectingValueForKey:key];
    if ([key isEqualToString:@"textColor"])
        keyPaths = [keyPaths setByAddingObjectsFromSet:[NSSet setWithObjects:@"itemTemplate", @"included", @"defaultTemplate", nil]];
    return keyPaths;
}

- (instancetype)initWithPubType:(NSString *)aPubType {
    self = [super init];
    if (self) {
        pubType = aPubType;
        itemTemplate = [[NSArray alloc] init];
        requiredTokens = nil;
        optionalTokens = nil;
    }
    return self;
}

#pragma mark Accessors

- (NSColor *)textColor {
    if ([[self itemTemplate] count] > 0)
        return [NSColor labelColor];
    else if ([self isIncluded] || [self isDefaultTemplate])
        return [NSColor systemRedColor];
    else
        return [NSColor disabledControlTextColor];
}

- (void)setItemTemplate:(NSArray *)newItemTemplate {
    if (itemTemplate != newItemTemplate) {
        itemTemplate = [[NSArray alloc] initWithArray:newItemTemplate];
    }
}

- (NSString *)string {
    NSMutableString *string = [NSMutableString string];
    
    for (id token in itemTemplate) {
        if ([token isKindOfClass:[BDSKToken class]])
            [string appendString:[token string]];
        else if ([token isKindOfClass:[NSString class]])
            [string appendString:token];
    }
    
    return string;
}

- (NSAttributedString *)attributedStringWithDefaultAttributes:(NSDictionary *)attributes {
    NSMutableAttributedString *attrString = [[NSMutableAttributedString alloc] init];
    
    for (id token in itemTemplate) {
        if ([token isKindOfClass:[BDSKToken class]])
            [attrString appendAttributedString:[token attributedStringWithDefaultAttributes:attributes]];
        else if ([token isKindOfClass:[NSString class]])
            [attrString appendAttributedString:[[NSAttributedString alloc] initWithString:token attributes:attributes]];
    }
    [attrString fixAttributesInRange:NSMakeRange(0, [attrString length])];
    
    return attrString;
}

@end
