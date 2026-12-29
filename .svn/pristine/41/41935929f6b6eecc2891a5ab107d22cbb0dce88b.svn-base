//
//  DOMNode_BDSKExtensions.m
//  BibDesk
//
//  Created by Christiaan on 18/08/2018.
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

#import "DOMNode_BDSKExtensions.h"
#import "NSString_BDSKExtensions.h"

@implementation DOMNode (BDSKExtensions)

- (NSArray *)nodesForXPath:(NSString *)xpath {
    DOMXPathResult *result = [[self ownerDocument] evaluate:xpath contextNode:self resolver:nil type:DOM_ORDERED_NODE_ITERATOR_TYPE inResult:nil];
    DOMNode *node = [result iterateNext];
    NSMutableArray *nodes = nil;
    
    if (node) {
        nodes = [NSMutableArray array];
        do {
            [nodes addObject:node];
        } while ((node = [result iterateNext]));
    }
    
    return nodes;
}

- (DOMNode *)singleNodeForXPath:(NSString *)xpath {
    DOMXPathResult *result = [[self ownerDocument] evaluate:xpath contextNode:self resolver:nil type:DOM_ANY_UNORDERED_NODE_TYPE inResult:nil];
    return [result singleNodeValue];
}

- (NSArray *)nodesForXPathExpression:(DOMXPathExpression *)xpathExpression {
    DOMXPathResult *result = [xpathExpression evaluate:self type:DOM_ORDERED_NODE_ITERATOR_TYPE inResult:nil];
    DOMNode *node = [result iterateNext];
    NSMutableArray *nodes = nil;
    
    if (node) {
        nodes = [NSMutableArray array];
        do {
            [nodes addObject:node];
        } while ((node = [result iterateNext]));
    }
    
    return nodes;
}

- (DOMNode *)singleNodeForXPathExpression:(DOMXPathExpression *)xpathExpression {
    DOMXPathResult *result = [xpathExpression evaluate:self type:DOM_ANY_UNORDERED_NODE_TYPE inResult:nil];
    return [result singleNodeValue];
}

// DOM keeps all spaces and newlines as in the html, rather than as they are interpreted
- (NSString *)textString {
    return [[self textContent] stringByCollapsingWhitespaceAndNewlinesAndRemovingSurroundingWhitespaceAndNewlines] ?: @"";
}

static inline BOOL isIgnorableMathJax(DOMNode *node) {
    if ([node nodeType] == DOM_TEXT_NODE)
        return NO;
    if ([node nodeType] != DOM_ELEMENT_NODE)
        return YES;
    if ([[node nodeName] isCaseInsensitiveEqual:@"span"] == NO)
        return NO;
    NSString *classAttr = [node stringValueOfAttribute:@"class"];
    return [classAttr hasCaseInsensitivePrefix:@"mathjax"] || [classAttr hasCaseInsensitivePrefix:@"descriptor"];
}

- (NSString *)stringValuePreservingMathJaxNoTrim {
    DOMNodeList *children = [self childNodes];
    NSUInteger i, iMax = [children length];
    
    if (iMax == 0)
        return [[self textContent] stringByCollapsingWhitespaceAndNewlines] ?: @"";
    
    NSMutableString *string = [NSMutableString string];
    
    for (i = 0; i < iMax; i++) {
        DOMNode *node = [children item:i];
        if (isIgnorableMathJax(node)) continue;
        NSString *name = [node nodeType] == DOM_ELEMENT_NODE ? [node nodeName] : nil;
        if ([name isCaseInsensitiveEqual:@"br"]) {
            [string appendString:@"\n"];
        } else {
            NSString *s = [node stringValuePreservingMathJaxNoTrim];
            if ([s length]) {
                if ([name isCaseInsensitiveEqual:@"script"] == NO)
                     [string appendString:s];
                else if ([[node stringValueOfAttribute:@"type"] isCaseInsensitiveEqual:@"math/tex"])
                     [string appendFormat:@"$%@$", s];
            }
        }
    }
    return string;
}

- (NSString *)stringValuePreservingMathJax {
    return [[self stringValuePreservingMathJaxNoTrim] stringByRemovingSurroundingWhitespace];
}

- (NSString *)stringValueOfAttribute:(NSString *)attrName {
    return nil;
}

@end

@interface DOMElement (BDSKExtensions)
@end

@implementation DOMElement (BDSKExtensions)

- (NSString *)stringValueOfAttribute:(NSString *)attrName {
    return[(DOMElement *)self getAttribute:attrName];
}

@end
