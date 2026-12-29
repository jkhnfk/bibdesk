// BDSKComplexString.m
// Created by Michael McCracken, 2004
/*
 This software is Copyright (c) 2004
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

#import "BDSKComplexString.h"
#import "NSString_BDSKExtensions.h"
#import "BDSKStringNode.h"
#import "BDSKMacroResolver.h"
#import "NSError_BDSKExtensions.h"
#import "NSCharacterSet_BDSKExtensions.h"
#import "BDSKConverter.h"

static NSCharacterSet *macroCharSet = nil;
static Class BDSKComplexStringClass = Nil;

/* BDSKComplexString is a string that may be a concatenation of strings, 
    some of which are macros.
   It's a concrete subclass of NSString, which means it can be used 
    anywhere an NSString can.
   The string always has an expandedValue, which is treated as the 
    actual value if you treat it as an NSString. That value
    is either the expanded value or the value of the macro itself. */

@interface BDSKComplexString : NSString {
  NSArray *nodes;			/* an array of BDSKStringNodes. */

  __weak BDSKMacroResolver *macroResolver;
  
  BOOL isComplex;
  BOOL isInherited;
  
  NSString *expandedString;
  unsigned long long modification;
  unsigned long long defaultModification;
}
- (instancetype)initWithNodes:(NSArray *)nodesArray macroResolver:(BDSKMacroResolver *)aMacroResolver isComplex:(BOOL)aIsComplex isInherited:(BOOL)aIsInherited;
@property (nonatomic, nullable, readonly) BDSKMacroResolver *macroResolver;
@end

#pragma mark -
#pragma mark Private complex string expansion

static inline
NSString *__BDStringCreateByCopyingExpandedValue(NSArray *nodes, BDSKMacroResolver *macroResolver)
{
    if ([nodes count] == 1 && [(BDSKStringNode *)[nodes objectAtIndex:0] type] != BDSKStringNodeMacro)
        return [[(BDSKStringNode *)[nodes objectAtIndex:0] value] copy];
    
    // Resizing can be a performance hit, but we can't safely use a fixed-size mutable string
    NSMutableString *mutStr = [[NSMutableString alloc] init];
    NSString *nodeVal, *expandedValue;
    
    for (BDSKStringNode *node in nodes) {
        nodeVal = node->value;
        if(node->type == BDSKStringNodeMacro){
            expandedValue = [macroResolver valueOfMacro:nodeVal];
            if(expandedValue == nil && macroResolver != [BDSKMacroResolver defaultMacroResolver])
                expandedValue = [[BDSKMacroResolver defaultMacroResolver] valueOfMacro:nodeVal];
            if(expandedValue)
                nodeVal = expandedValue;
        }
        [mutStr appendString:nodeVal];
    }
    
    BDSKPOSTCONDITION(0 != [mutStr length]);
    
    return mutStr;
}

static inline
NSArray *__BDStringCreateNodesFromBibTeXString(NSString *btstring, NSError **outError)
{
	NSMutableArray *returnNodes = [[NSMutableArray alloc] initWithCapacity:5];
	BDSKStringNode *node = nil;
    NSScanner *sc = [[NSScanner alloc] initWithString:btstring];
    [sc setCharactersToBeSkipped:nil];
    NSString *s = nil;
    NSInteger nesting;
    unichar ch;
    NSError *error = nil;
    
    NSCharacterSet *bracesCharSet = [NSCharacterSet curlyBraceCharacterSet];
	[BDSKComplexString class]; // make sure the class is initialized
    
    while (error == nil && NO == [sc isAtEnd]) {
        ch = [btstring characterAtIndex:[sc scanLocation]];
        if (ch == '{') {
            // a brace-quoted string, we look for the corresponding closing brace
            NSMutableString *nodeStr = [[NSMutableString alloc] initWithCapacity:10];
            [sc setScanLocation:[sc scanLocation] + 1];
            nesting = 1;
            while (nesting > 0 && ![sc isAtEnd]) {
                if ([sc scanUpToCharactersFromSet:bracesCharSet intoString:&s])
                    [nodeStr appendString:s];
                if ([sc isAtEnd]) break;
                if ([btstring characterAtIndex:[sc scanLocation] - 1] != '\\') {
                    // we found an unquoted brace
                    ch = [btstring characterAtIndex:[sc scanLocation]];
                    if (ch == '}') {
                        --nesting;
                    } else {
                        ++nesting;
                    }
                    if (nesting > 0) // we don't include the outer braces
                        [nodeStr appendCharacter:ch];
                }
                [sc setScanLocation:[sc scanLocation] + 1];
            }
            if (nesting > 0) {
                error = [NSError localErrorWithCode:kBDSKComplexStringError localizedDescription:[NSString stringWithFormat:NSLocalizedString(@"Unbalanced string: [%@]", @"error description"), nodeStr]];
            } else {
                node = [[BDSKStringNode alloc] initWithString:nodeStr];
                [returnNodes addObject:node];
            }
        }
        else if (ch == '"') {
            // a doublequote-quoted string
            NSMutableString *nodeStr = [[NSMutableString alloc] initWithCapacity:10];
            [sc setScanLocation:[sc scanLocation] + 1];
            nesting = 1;
            while (nesting > 0 && ![sc isAtEnd]) {
                if ([sc scanUpToString:@"\"" intoString:&s])
                    [nodeStr appendString:s];
                if (![sc isAtEnd]) {
                    if ([btstring characterAtIndex:[sc scanLocation] - 1] == '\\')
                        [nodeStr appendString:@"\""];
                    else
                        nesting = 0;
                    [sc setScanLocation:[sc scanLocation] + 1];
                }
            }
            // we don't accept unbalanced braces, as we always quote with braces
            // do we want to be more permissive and try to use "-quoted fields?
            if (nesting > 0 || ![nodeStr isStringTeXQuotingBalancedWithBraces:YES connected:NO]) {
                error = [NSError localErrorWithCode:kBDSKComplexStringError localizedDescription:[NSString stringWithFormat:NSLocalizedString(@"Unbalanced string: [%@]", @"error description"), nodeStr]];
            } else {
                node = [[BDSKStringNode alloc] initWithString:nodeStr];
                [returnNodes addObject:node];
            }
        }
        else if ([[NSCharacterSet decimalDigitCharacterSet] characterIsMember:ch]) {
            // this should be all numbers
            [sc scanCharactersFromSet:[NSCharacterSet decimalDigitCharacterSet] intoString:&s];
            node = [[BDSKStringNode alloc] initWithType:BDSKStringNodeNumber value:s];
			[returnNodes addObject:node];
        }
        else if ([macroCharSet characterIsMember:ch]) {
            // a macro
            if ([sc scanCharactersFromSet:macroCharSet intoString:&s]) {
				node = [[BDSKStringNode alloc] initWithType:BDSKStringNodeMacro value:s];
                [returnNodes addObject:node];
			}
        }
        else if (ch == '#') {
            // we found 2 # or a # at the beginning
            error = [NSError localErrorWithCode:kBDSKComplexStringError localizedDescription:NSLocalizedString(@"Invalid first character in component", @"error description")];
        }
        else {
            error = [NSError localErrorWithCode:kBDSKComplexStringError localizedDescription:NSLocalizedString(@"Invalid first character in component", @"error description")];
        }
        
        if (error == nil) {
            // look for the next #-character, removing spaces around it
            [sc scanCharactersFromSet:[NSCharacterSet whitespaceAndNewlineCharacterSet] intoString:NULL];
            if (![sc isAtEnd]) {
                if (![sc scanString:@"#" intoString:NULL]) {
                    error = [NSError localErrorWithCode:kBDSKComplexStringError localizedDescription:NSLocalizedString(@"Missing # character", @"error description")];
                } else {
                    [sc scanCharactersFromSet:[NSCharacterSet whitespaceAndNewlineCharacterSet] intoString:NULL];
                    if ([sc isAtEnd]) {
                        // we found a # at the end
                        error = [NSError localErrorWithCode:kBDSKComplexStringError localizedDescription:NSLocalizedString(@"Empty component", @"error description")];
                    }
                }
            }
        }
    }
    
    if (error) {
        if (outError) *outError = error;
        return nil;
    } else {
        return returnNodes;
    }
}

static inline
BOOL __BDStringNodesMatch(NSArray *sourceNodes, NSArray *targetNodes, NSStringCompareOptions opts, NSUInteger idx, NSString **prefix, NSString **suffix) {
    NSUInteger i, tNum = [targetNodes count];
    
    for (i = 0; i < tNum; i++) {
        BDSKStringNode *sourceNode = [sourceNodes objectAtIndex:idx + i];
        BDSKStringNode *targetNode = [targetNodes objectAtIndex:i];

        if ([sourceNode type] != [targetNode type])
            return NO;
        
        NSString *source = [sourceNode value];
        NSString *target = [targetNode value];
        NSUInteger sLen = [source length];
        NSUInteger tLen = [target length];
        
        if (sLen < tLen)
            return NO;
        
        BOOL start = i == 0;
        BOOL end = i == tNum - 1;
        if ([sourceNode type] != BDSKStringNodeString || sLen == tLen) {
            start = end = NO;
        } else if ((opts & NSAnchoredSearch)) {
            if ((opts & NSBackwardsSearch))
                end = NO;
            else
                start = NO;
        }
        
        NSRange range;
        if (start)
            range = NSMakeRange(sLen - tLen, tLen);
        else if (end)
            range = NSMakeRange(0, tLen);
        else
            range = NSMakeRange(0, sLen);
        
        if ([source compare:target options:opts range:range] != NSOrderedSame)
            return NO;
        
        if (prefix && start) *prefix = [source substringToIndex:range.location];
        if (suffix && end) *suffix =  [source substringFromIndex:NSMaxRange(range)];
    }
    return YES;
}

static inline
void __BDStringNodesInsertString(NSMutableArray *nodes, NSString *string, NSUInteger i) {
    BDSKStringNode *node = [[BDSKStringNode alloc] initWithString:string];
    [nodes insertObject:node atIndex:i];
}

static inline
void __BDStringJoinStringNodes(NSMutableArray *nodes) {
    NSInteger i, max = [nodes count];
    for (i = 0; i < max; i++) {
        BDSKStringNode *node = [nodes objectAtIndex:i];
        if ([node type] == BDSKStringNodeString) {
            NSMutableString *s = nil;
            NSInteger j;
            for (j = i + 1; j < max; j++) {
                BDSKStringNode *nextNode = [nodes objectAtIndex:j];
                if ([nextNode type] != BDSKStringNodeString)
                    break;
                if (s == nil)
                    s = [[node value] mutableCopy];
                [s appendString:[nextNode value]];
            }
            if ([s length] == 0 && (s || [[node value] length] == 0)) {
                if (j - i == max) j--;
                [nodes removeObjectsInRange:NSMakeRange(i, j - i)];
                max -= j - i;
            } else if (s) {
                [nodes removeObjectsInRange:NSMakeRange(i, j - i)];
                __BDStringNodesInsertString(nodes, s, i);
                max -= j - i - 1;
                i++;
            } else {
                i++;
            }
        }
    }
}

@implementation BDSKComplexString

@synthesize macroResolver;

+ (void)initialize{
    
    BDSKINITIALIZE;
    
    NSMutableCharacterSet *tmpSet = [[NSMutableCharacterSet alloc] init];
    [tmpSet addCharactersInRange:NSMakeRange(48,10)]; // 0-9
    [tmpSet addCharactersInRange:NSMakeRange(65,26)]; // A-Z
    [tmpSet addCharactersInRange:NSMakeRange(97,26)]; // a-z
    [tmpSet addCharactersInString:@"!$&*+-./:;<>?[]^_`|"]; // see the btparse documentation
    macroCharSet = [tmpSet copy];
    
    BDSKComplexStringClass = self;

}

/* designated initializer */
- (instancetype)initWithNodes:(NSArray *)nodesArray macroResolver:(BDSKMacroResolver *)aMacroResolver isComplex:(BOOL)aIsComplex isInherited:(BOOL)aIsInherited {
    BDSKASSERT([nodesArray count] > 0);
    self = [super init];
    if (self) {
        nodes = [nodesArray copy];
        // we don't retain, as the macroResolver might retain us as a macro value
        macroResolver = (aMacroResolver == [BDSKMacroResolver defaultMacroResolver]) ? nil : aMacroResolver;
        isComplex = aIsComplex;
        isInherited = aIsInherited;
        expandedString = nil;
        modification = 0;
        defaultModification = 0;
    }
    return self;
}

- (instancetype)initWithNodes:(NSArray *)nodesArray macroResolver:(BDSKMacroResolver *)aMacroResolver{
    return [self initWithNodes:nodesArray macroResolver:aMacroResolver isComplex:YES isInherited:NO];
}

- (id)copyWithZone:(NSZone *)zone{
    return self;
}

/* NSCoding protocol */

/* In fixing bug #1460089, experiment shows that we need to override -classForKeyedArchiver, since NSArchiver seems to encode NSString subclasses as NSStrings.  

With that change, our NSCoding methods get called, but calling -[super initWithCoder:] causes an NSInvalidArgumentException since it apparently calls -initWithCharactersNoCopy:length:freeWhenDone: on the abstract NSString class:

#2	0x92a6a208 in -[NSString initWithCharactersNoCopy:length:freeWhenDone:]
#3	0x92a69c8c in -[NSString initWithString:]
#4	0x929840d0 in -[NSString initWithCoder:]
#5	0x0002a16c in -[BDSKComplexString initWithCoder:] at StringCoder.m:35

Rather than relying on the same call sequence to be used, I think we should ignore super's implementation.
*/

- (Class)classForCoder { return BDSKComplexStringClass; }
- (Class)classForArchiver { return BDSKComplexStringClass; }
- (Class)classForKeyedArchiver { return BDSKComplexStringClass; }

- (instancetype)initWithCoder:(NSCoder *)coder{
    if([coder allowsKeyedCoding]){
        self = [self initWithNodes:[coder decodeObjectOfClasses:[NSSet setWithObjects:[NSArray class], [BDSKStringNode class], nil] forKey:@"nodes"] macroResolver:[coder macroResolverForComplexString] isComplex:[coder decodeBoolForKey:@"complex"] isInherited:[coder decodeBoolForKey:@"inherited"]];
    } else {
        self = [NSKeyedUnarchiver unarchivedObjectOfClass:[NSString class] fromData:[coder decodeDataObject] error:NULL];
    }
    return self;
}

- (void)encodeWithCoder:(NSCoder *)coder{
    if([coder allowsKeyedCoding]){
        BDSKASSERT([coder isKindOfClass:[NSKeyedArchiver class]]);
        [coder encodeObject:nodes forKey:@"nodes"];
        [coder encodeBool:isComplex forKey:@"complex"];
        [coder encodeBool:isInherited forKey:@"inherited"];
    } else {
        [coder encodeDataObject:[NSKeyedArchiver archivedDataWithRootObject:self requiringSecureCoding:YES error:NULL]];
    }
}

+ (BOOL)supportsSecureCoding { return YES; }

- (id)replacementObjectForPortCoder:(NSPortCoder *)encoder
{
    return [encoder isByref] ? ((id (*)(id, SEL, id))[NSObject instanceMethodForSelector:_cmd])(self, _cmd, encoder) : self;
}

#pragma mark overridden NSString Methods

/* A bunch of methods that have to be overridden in a concrete subclass of NSString */

- (NSUInteger)length{
    return [[self expandedString] length];
}

- (unichar)characterAtIndex:(NSUInteger)idx{
    return [[self expandedString] characterAtIndex:idx];
}

/* Overridden NSString performance methods */

- (void)getCharacters:(unichar *)buffer{
    return [[self expandedString] getCharacters:buffer];
}

- (void)getCharacters:(unichar *)buffer range:(NSRange)aRange{
    return [[self expandedString] getCharacters:buffer range:aRange];
}

/* do not override super's implementation of -isEqual:
- (BOOL)isEqual:(NSString *)other { return [super isEqual:other]; }
*/

#pragma mark overridden methods from the BDSKComplexStringExtensions

- (BOOL)isComplex {
    return isComplex;
}

- (BOOL)isInherited {
    return isInherited;
}

- (NSArray *)nodes{
    return nodes;
}

- (NSString *)inheritedString {
    return [[BDSKComplexString alloc] initWithNodes:nodes macroResolver:macroResolver isComplex:isComplex isInherited:YES];
}

- (BOOL)isEqualAsComplexString:(NSString *)other{
	if ([self isComplex] != [other isComplex])
        return NO;
    else if ([self isComplex])
		return [nodes isEqualToArray:[other nodes]];
	else
		return [self isEqualToString:other];
}

- (NSComparisonResult)compareAsComplexString:(NSString *)other options:(NSStringCompareOptions)mask{
	if ([self isComplex]) {
		if (NO == [other isComplex])
			return NSOrderedDescending;
		
		NSArray *otherNodes = [other nodes];
        NSUInteger i, count = MIN([nodes count], [otherNodes count]);
		
		for (i = 0; i < count; i++) {
			NSComparisonResult comp = [[nodes objectAtIndex:i] compareNode:[otherNodes objectAtIndex:i] options:mask];
			if (comp != NSOrderedSame)
				return comp;
		}
		if (count > [otherNodes count])
			return NSOrderedAscending;
		if (count > [nodes count])
			return NSOrderedDescending;
		return NSOrderedSame;
	}
    if ([other isComplex])
        return NSOrderedAscending;
	return [self compare:other options:mask];
}

- (NSString *)expandedString {
    if (expandedString == nil ||
        (macroResolver != nil && modification != [macroResolver modification]) ||
        (isComplex && defaultModification != [[BDSKMacroResolver defaultMacroResolver] modification])) {
        expandedString = __BDStringCreateByCopyingExpandedValue(nodes, macroResolver);
        if (macroResolver)
            modification = [macroResolver modification];
        defaultModification = [[BDSKMacroResolver defaultMacroResolver] modification];
    }
    return expandedString;
}

// Returns the bibtex value of the string.
- (NSString *)stringAsBibTeXString{
    NSMutableString *retStr = [NSMutableString string];
        
    for (BDSKStringNode *valNode in nodes) {
        if ([retStr length]){
            [retStr appendString:@" # "];
        }
        if([valNode type] == BDSKStringNodeString){
            [retStr appendString:@"{"];
            [retStr appendString:[valNode value]];
            [retStr appendString:@"}"];
        }else{
            [retStr appendString:[valNode value]];
        }
    }
    
    return retStr; 
}

- (BOOL)hasSubstring:(NSString *)target options:(NSStringCompareOptions)opts{
	if ([self isComplex] == NO)
		return [[(BDSKStringNode *)[nodes firstObject] value] hasSubstring:target options:opts];
	
	NSArray *targetNodes;
	
    NSInteger tNum = [target isComplex] ? [[target nodes] count] : 1;
	NSInteger max = [nodes count] - tNum;
    BOOL back = 0 != (opts & NSBackwardsSearch);
    BOOL anchored = 0 != (opts & NSAnchoredSearch);
	NSInteger i;
    
    if (max < 0)
        return NO;
    
    if ([target isComplex] == NO) {
        for (i = back ? max : 0; i <= max && i >= 0; back ? i-- : i++) {
            BDSKStringNode *node = [nodes objectAtIndex:i];
            if ([node type] == BDSKStringNodeString &&
                [[node value] rangeOfString:target options:opts].location != NSNotFound)
                return YES;
            if (anchored) break;
        }
    } else {
        targetNodes = [target nodes];
        for (i = back ? max : 0; i <= max && i >= 0; back ? i-- : i++) {
            if (__BDStringNodesMatch(nodes, targetNodes, opts, i, NULL, NULL))
                return YES;
            if (anchored) break;
        }
    }
	
	return NO;
}

- (NSString *)stringByReplacingOccurrencesOfString:(NSString *)target withString:(NSString *)replacement options:(NSStringCompareOptions)opts replacements:(NSUInteger *)number{
	NSArray *targetNodes;
	NSArray *replNodes;
	NSMutableArray *newNodes;
	NSString *newString;
	
	NSUInteger num = 0;
    NSInteger tNum = [target isComplex] ? [[target nodes] count] : 1;
	NSInteger rNum;
	NSInteger max = [nodes count] - tNum;
    BOOL back = 0 != (opts & NSBackwardsSearch);
    BOOL anchored = 0 != (opts & NSAnchoredSearch);
	NSInteger i;
	
	if ([self isInherited] || max < 0) {
		if (number) *number = 0;
		return self;
	}
	
    newNodes = [nodes mutableCopy];
    
    if ([target isComplex] == NO) {
        
        for (i = back ? max : 0; i <= max && i >= 0; back ? i-- : i++) {
            BDSKStringNode *node = [newNodes objectAtIndex:i];
            if ([node type] == BDSKStringNodeString) {
                NSUInteger n = 0;
                NSString *string = [[node value] stringByReplacingOccurrencesOfString:target withString:replacement options:opts replacements:&n];
                if (n > 0) {
                    replNodes = [string nodes];
                    [newNodes replaceObjectsInRange:NSMakeRange(i, 1) withObjectsFromArray:replNodes];
                    if (back == NO) {
                        rNum = [replNodes count];
                        i += rNum - 1;
                        max += rNum - 1;
                    }
                    num += n;
                }
            }
            if (anchored) break;
        }
        
    } else {
        
        targetNodes = [target nodes];
        replNodes = [replacement nodes];
        rNum = [replNodes count];
        
        for (i = back ? max : 0; i <= max && i >= 0; back ? i-- : i++) {
            NSString *prefix = nil;
            NSString *suffix = nil;
            if (__BDStringNodesMatch(newNodes, targetNodes, opts, i, &prefix, &suffix)) {
                [newNodes replaceObjectsInRange:NSMakeRange(i, tNum) withObjectsFromArray:replNodes];
                if (suffix) {
                    __BDStringNodesInsertString(newNodes, suffix, i + rNum);
                    if (back == NO) max++;
                }
                if (prefix) {
                    __BDStringNodesInsertString(newNodes, prefix, i);
                    i++;
                    if (back == NO) max++;
                }
                if (back) {
                    i -= tNum - 1;
                } else {
                    i += rNum - 1;
                    max += rNum - tNum;
                }
                num++;
            }
            if (anchored) break;
        }
    }
	
	if (num) {
        __BDStringJoinStringNodes(newNodes);
        if ([newNodes count] == 1 && [(BDSKStringNode *)[newNodes firstObject] type] == BDSKStringNodeString)
            newString = [(BDSKStringNode *)[newNodes firstObject] value];
        else
            newString = [BDSKComplexString stringWithNodes:newNodes macroResolver:macroResolver];
	} else {
		newString = self;
	} 
	
	if (number) *number = num;
	return newString;
}

- (NSString *)complexStringByAppendingString:(NSString *)string{
	NSString *newString = nil;
    if ([self isComplex] == NO) {
        newString = [[(BDSKStringNode *)[nodes firstObject] value] complexStringByAppendingString:string];
    } else if ([string isEqualAsComplexString:@""]) {
        newString = self;
    } else {
        NSMutableArray *mutableNodes = [nodes mutableCopy];
        BDSKStringNode *lastNode = [nodes lastObject];
        if ([string isComplex]) {
            NSMutableArray *newNodes = [[string nodes] mutableCopy];
            BDSKStringNode *firstNode = [newNodes firstObject];
            if (lastNode && [lastNode type] == BDSKStringNodeString && firstNode && [firstNode type] == BDSKStringNodeString) {
                __BDStringNodesInsertString(newNodes, [[lastNode value] stringByAppendingString:[firstNode value]], 0);
                [newNodes removeObjectAtIndex:1];
                [mutableNodes removeLastObject];
            }
            [mutableNodes addObjectsFromArray:newNodes];
        } else {
            if (lastNode && [lastNode type] == BDSKStringNodeString) {
                string = [[lastNode value] stringByAppendingString:string];
                [mutableNodes removeLastObject];
            }
            __BDStringNodesInsertString(mutableNodes, string, [mutableNodes count]);
        }
        newString = [BDSKComplexString stringWithNodes:mutableNodes macroResolver:macroResolver];
    }
    return newString;
}

- (NSString *)stringByTeXifyingString {
    if ([self isComplex] == NO)
        return [super stringByTeXifyingString];
    
    if ([nodes count] == 1)
        return self;
    
    NSString *string = nil;
    NSMutableArray *copiedNodes = [[NSMutableArray alloc] initWithCapacity:[nodes count]];
    BOOL changed = NO;
    
    for (BDSKStringNode *node in nodes) {
        BDSKStringNode *newNode = nil;
        if ([node type] == BDSKStringNodeString) {
            string = [[node value] stringByTeXifyingString];
            if (string != [node value]) {
                newNode = [[BDSKStringNode alloc] initWithString:string];
                changed = YES;
            }
        }
        [copiedNodes addObject:newNode ?: node];
    }
    
    if (changed)
        string = [[BDSKComplexString alloc] initWithNodes:copiedNodes macroResolver:macroResolver];
    else
        string = self;
    
    return string;
}

- (NSString *)stringByDeTeXifyingString {
    if ([self isComplex] == NO)
        return [super stringByDeTeXifyingString];
    
    if ([nodes count] == 1)
        return self;
    
    NSString *string = nil;
    NSMutableArray *copiedNodes = [[NSMutableArray alloc] initWithCapacity:[nodes count]];
    BOOL changed = NO;
    
    for (BDSKStringNode *node in nodes) {
        BDSKStringNode *newNode = nil;
        if ([node type] == BDSKStringNodeString) {
            string = [[node value] stringByDeTeXifyingString];
            if (string != [node value]) {
                newNode = [[BDSKStringNode alloc] initWithString:string];
                changed = YES;
            }
        }
        [copiedNodes addObject:newNode ?: node];
    }
    
    if (changed)
        string = [[BDSKComplexString alloc] initWithNodes:copiedNodes macroResolver:macroResolver];
    else
        string = self;
    
    return string;
}

@end

#pragma mark -

@implementation NSString (BDSKComplexStringExtensions)

- (instancetype)initWithNodes:(NSArray *)nodesArray macroResolver:(BDSKMacroResolver *)aMacroResolver{
    if ([nodesArray count] == 1 && [(BDSKStringNode *)[nodesArray objectAtIndex:0] type] == BDSKStringNodeString) {
        self = [self initWithString:[(BDSKStringNode *)[nodesArray objectAtIndex:0] value]];
    } else { 
        self = nil;
        if ([nodesArray count])
            self = [[BDSKComplexString alloc] initWithNodes:nodesArray macroResolver:aMacroResolver];
    }
    return self;
}

- (instancetype)initWithBibTeXString:(NSString *)btstring macroResolver:(BDSKMacroResolver *)theMacroResolver error:(NSError **)outError {
	btstring = [btstring stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
    
    if([btstring length] == 0){
        // if the string was whitespace only, it becomes empty.
        // empty strings are a special case, they are not complex.
        // CMH: an empty bibtex string is really invalid, so shouldn't we return nil?
        return self = [self initWithString:@""];
    }
    
    NSArray *returnNodes = __BDStringCreateNodesFromBibTeXString(btstring, outError);
    if (returnNodes) {
        self = [self initWithNodes:returnNodes macroResolver:theMacroResolver];
    } else {
        self = nil;
    }
    
    return self;
}

+ (instancetype)stringWithBibTeXString:(NSString *)btstring macroResolver:(BDSKMacroResolver *)theMacroResolver error:(NSError **)outError{
    return [[self alloc] initWithBibTeXString:btstring macroResolver:theMacroResolver error:outError];
}

+ (instancetype)stringWithNodes:(NSArray *)nodesArray macroResolver:(BDSKMacroResolver *)theMacroResolver{
    return [[self alloc] initWithNodes:nodesArray macroResolver:theMacroResolver];
}

- (BOOL)isComplex{
	return NO;
}

- (BOOL)isInherited{
	return NO;
}

- (NSArray *)nodes{
    return @[[[BDSKStringNode alloc] initWithString:self]];
}

+ (BOOL)isEmptyAsComplexString:(NSString *)aString{
    return aString == nil || [aString isEqualAsComplexString:@""];
}

- (BOOL)isEqualAsComplexString:(NSString *)other{
	// we can assume that we are not complex, as BDSKComplexString overrides this
	if ([other isComplex])
		return NO;
	return [self isEqualToString:other];
}

- (NSComparisonResult)compareAsComplexString:(NSString *)other{
	return [self compareAsComplexString:other options:0];
}

- (NSComparisonResult)compareAsComplexString:(NSString *)other options:(NSStringCompareOptions)mask{
	if ([other isComplex])
		return NSOrderedAscending;
	return [self compare:other options:mask];
}

- (NSString *)stringAsBibTeXString{
    NSMutableString *mutableString = [NSMutableString stringWithCapacity:[self length] + 2];
    [mutableString appendString:@"{"];
    [mutableString appendString:self];
    [mutableString appendString:@"}"];
	return mutableString;
}

- (NSString *)expandedString{
    return self;
}

- (NSString *)inheritedString {
    return [[BDSKComplexString alloc] initWithNodes:[self nodes] macroResolver:nil isComplex:NO isInherited:YES];
}

- (BOOL)hasSubstring:(NSString *)target options:(NSStringCompareOptions)opts{
	if ([target isComplex])
		return NO;
	return [self rangeOfString:target options:opts].location != NSNotFound;
}

- (NSString *)stringByReplacingOccurrencesOfString:(NSString *)target withString:(NSString *)replacement options:(NSStringCompareOptions)opts replacements:(NSUInteger *)number{
	if ([target isComplex] || [self length] < [target length]) {// we need this last check for anchored search
		if (number) *number = 0;
		return self;
	}
    
	if ([replacement isComplex]) {
        
        NSMutableArray *nodes = [[NSMutableArray alloc] init];
        NSArray *replNodes = [replacement nodes];
        
        BOOL back = 0 != (opts & NSBackwardsSearch);
        BOOL anchored = 0 != (opts & NSAnchoredSearch);
        NSInteger i = back ? [self length] : 0;
        NSInteger end = back ? 0 : [self length];
        NSUInteger num = 0;
        NSRange range = [self rangeOfString:target options:opts];
        
        if (range.location == NSNotFound) {
            if (number) *number = 0;
            return self;
        }
        
        while (range.location != NSNotFound) {
            NSInteger j = back ? NSMaxRange(range) : range.location;
            if (j != i)
                __BDStringNodesInsertString(nodes, [self substringWithRange:NSMakeRange(MIN(i, j), ABS(j - i))], back ? 0 : [nodes count]);
            [nodes replaceObjectsInRange:NSMakeRange(back ? 0 : [nodes count], 0) withObjectsFromArray:replNodes];
            num++;
            i = back ? range.location : NSMaxRange(range);
            if (anchored) break;
            range =  [self rangeOfString:target options:opts range:NSMakeRange(MIN(i, end), ABS(end - i))];
        }
        if (i != end)
            __BDStringNodesInsertString(nodes, [self substringWithRange:NSMakeRange(MIN(i, end), ABS(end - i))], back ? 0 : [nodes count]);
        
        __BDStringJoinStringNodes(nodes);
        
        NSString *newString = [BDSKComplexString stringWithNodes:nodes macroResolver:[(BDSKComplexString *)replacement macroResolver]];
        if (number) *number = num;
        return newString;
        
    } else {
        
        NSRange searchRange;
        
        if ((opts & NSAnchoredSearch)) {
            // search at beginning or end of the string, force only a single replacement
            if ((opts & NSBackwardsSearch))
                searchRange = NSMakeRange([self length] - [target length], [target length]);
            else
                searchRange = NSMakeRange(0, [target length]);
        } else {
            searchRange = NSMakeRange(0, [self length]);
        }
        
        NSMutableString *newString = [self mutableCopy];
        NSUInteger num = [newString replaceOccurrencesOfString:target withString:replacement options:opts range:searchRange];
        
        if (number) *number = num;
        if (num > 0) {
            return newString;
        } else {
            return self;
        }
    }
}

- (NSString *)complexStringByAppendingString:(NSString *)string{
    NSString *newString = nil;
    if ([self isEqualToString:@""]) {
        newString = string;
    } else if ([string isComplex]) {
        NSMutableArray *nodes = [[string nodes] mutableCopy];
        BDSKStringNode *node = [nodes firstObject];
        if (node && [node type] == BDSKStringNodeString) {
            __BDStringNodesInsertString(nodes, [self stringByAppendingString:[node value]], 0);
            [nodes removeObjectAtIndex:1];
        } else {
            __BDStringNodesInsertString(nodes, self, 0);
        }
        newString = [BDSKComplexString stringWithNodes:nodes macroResolver:[(BDSKComplexString *)string macroResolver]];
	} else {
        newString = [self stringByAppendingString:string];
    }
    return newString;
}

@end

#pragma mark -
 
@implementation NSCoder (BDSKComplexString)
- (BDSKMacroResolver *)macroResolverForComplexString { return nil; }
@end

@implementation BDSKKeyedUnarchiver
@synthesize macroResolverForComplexString;
@end
