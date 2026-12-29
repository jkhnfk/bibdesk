//
//  NSPointerFunctions_BDSKExtensions.m
//  BibDesk
//
//  Created by Christiaan Hofman on 01/01/2024.
/*
 This software is Copyright (c) 2006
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

#import "NSPointerFunctions_BDSKExtensions.h"
#import "NSObject_BDSKExtensions.h"
#import "BibItem.h"
#import "CFString_BDSKExtensions.h"

static BOOL caseInsensitiveStringEqual(const void *item1, const void *item2, NSUInteger (*size)(const void *item))
{
    BDSKASSERT([(__bridge id)item1 isKindOfClass:[NSString class]] && [(__bridge id)item2 isKindOfClass:[NSString class]]);
    return CFStringCompare(item1, item2, kCFCompareCaseInsensitive | kCFCompareNonliteral) == kCFCompareEqualTo;
}

static NSUInteger caseInsensitiveStringHash(const void *item, NSUInteger (*size)(const void *item))
{
    BDSKASSERT([(__bridge id)item isKindOfClass:[NSString class]]);
    return BDCaseInsensitiveStringHash(item);
}

static BOOL BibItemEqual(const void *item1, const void *item2, NSUInteger (*size)(const void *item))
{
    BDSKASSERT([(__bridge id)item1 isKindOfClass:[BibItem class]] && [(__bridge id)item2 isKindOfClass:[BibItem class]]);
    return ([(__bridge BibItem *)item1 isEqualToItem:(__bridge BibItem *)item2]);
}

static NSUInteger BibItemEqualityHash(const void *item, NSUInteger (*size)(const void *item))
{
    BDSKASSERT([(__bridge id)item isKindOfClass:[BibItem class]]);
    return BDCaseInsensitiveStringHash((__bridge CFStringRef)[(__bridge BibItem *)item citeKey]);
}

static BOOL BDSKEquivalent(const void *item1, const void *item2, NSUInteger (*size)(const void *item))
{
    return ([(__bridge id)item1 isEquivalent:(__bridge id)item2]);
}

static NSUInteger BDSKEquivalenceHash(const void *item, NSUInteger (*size)(const void *item))
{
    return [(__bridge id)item equivalenceHash];
}

static NSUInteger floatSizeFunction(const void *item) { return sizeof(CGFloat); }

static NSString *floatDescriptionFunction(const void *item) { return [NSString stringWithFormat:@"%f", *(CGFloat *)item]; }

@implementation NSPointerFunctions (BDSKExtensions)

+ (NSPointerFunctions *)strongObjectPointerFunctions {
    NSPointerFunctions *pointerFunctions = [self pointerFunctionsWithOptions:NSPointerFunctionsStrongMemory | NSPointerFunctionsObjectPersonality];
    return pointerFunctions;
}

+ (NSPointerFunctions *)caseInsensitiveStringPointerFunctions {
    NSPointerFunctions *pointerFunctions = [self pointerFunctionsWithOptions:NSPointerFunctionsStrongMemory | NSPointerFunctionsObjectPersonality];
    [pointerFunctions setIsEqualFunction:&caseInsensitiveStringEqual];
    [pointerFunctions setHashFunction:&caseInsensitiveStringHash];
    return pointerFunctions;
}

+ (NSPointerFunctions *)itemEqualityPointerFunctions {
    NSPointerFunctions *pointerFunctions = [self pointerFunctionsWithOptions:NSPointerFunctionsStrongMemory | NSPointerFunctionsObjectPersonality];
    [pointerFunctions setIsEqualFunction:&BibItemEqual];
    [pointerFunctions setHashFunction:&BibItemEqualityHash];
    return pointerFunctions;
}

+ (NSPointerFunctions *)equivalencePointerFunctions {
    NSPointerFunctions *pointerFunctions = [self pointerFunctionsWithOptions:NSPointerFunctionsStrongMemory | NSPointerFunctionsObjectPersonality];
    [pointerFunctions setIsEqualFunction:&BDSKEquivalent];
    [pointerFunctions setHashFunction:&BDSKEquivalenceHash];
    return pointerFunctions;
}

+ (NSPointerFunctions *)floatPointerFunctions {
    NSPointerFunctions *pointerFunctions = [self pointerFunctionsWithOptions:NSPointerFunctionsMallocMemory | NSPointerFunctionsCopyIn | NSPointerFunctionsStructPersonality];
    [pointerFunctions setSizeFunction:floatSizeFunction];
    [pointerFunctions setDescriptionFunction:floatDescriptionFunction];
    return pointerFunctions;
}

@end
