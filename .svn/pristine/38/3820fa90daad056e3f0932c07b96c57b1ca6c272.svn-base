//
//  NSAppleEventDescriptor_BDSKExtensions.m
//  Bibdesk
//
//  Created by Christiaan Hofman on 2/8/08.
/*
 This software is Copyright (c) 2008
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

#import "NSAppleEventDescriptor_BDSKExtensions.h"
#import "NSURL_BDSKExtensions.h"

#ifndef kASSubroutineEvent
#define kASSubroutineEvent 'psbr'
#endif
#ifndef kASPrepositionalSubroutine
#define kASPrepositionalSubroutine 'psbr'
#endif
#ifndef kASAppleScriptSuite
#define kASAppleScriptSuite 'ascr'
#endif
#ifndef keyASSubroutineName
#define keyASSubroutineName 'snam'
#endif
#ifndef keyASUserRecordFields
#define keyASUserRecordFields 'usrf'
#endif
#ifndef cMissingValue
#define cMissingValue 'msng'
#endif

@implementation NSAppleEventDescriptor (BDSKExtensions)

// this number types assume the sizes for 64 bits arch types
- (id)objCObjectValue {
    switch ([self descriptorType]) {
        case typeUnicodeText:
        case typeText:
        case typeUTF8Text:
        case typeCString:
            return [self stringValue];
        case typeBoolean:
        case typeTrue:
        case typeFalse:
            return [NSNumber numberWithBool:(BOOL)[self booleanValue]];
        case typeSInt16:
        {
            SInt16 retValue;
            [[self data] getBytes:&retValue length:[[self data] length]];
            return [NSNumber numberWithShort:retValue];
        }
        case typeSInt32:
            return [NSNumber numberWithInt:[self int32Value]];
        case typeSInt64:
        {
            SInt64 retValue;
            [[self data] getBytes:&retValue length:[[self data] length]];
            return [NSNumber numberWithInteger:retValue];
        }
        case typeUInt16:
        {
            UInt16 retValue;
            [[self data] getBytes:&retValue length:[[self data] length]];
            return [NSNumber numberWithUnsignedShort:retValue];
        }
        case typeUInt32:
        {
            UInt32 retValue;
            NSData *data = [[self coerceToDescriptorType:typeUInt32] data];
            [data getBytes:&retValue length:[data length]];
            return [NSNumber numberWithUnsignedInt:retValue];
        }
        case typeUInt64:
        {
            UInt64 retValue;
            [[self data] getBytes:&retValue length:[[self data] length]];
            return [NSNumber numberWithUnsignedInteger:retValue];
        }
        case typeIEEE32BitFloatingPoint:
        {
            Float32 retValue;
            [[self data] getBytes:&retValue length:[[self data] length]];
            return [NSNumber numberWithFloat:retValue];
        }
        case typeIEEE64BitFloatingPoint:
        {
            Float64 retValue;
            [[self data] getBytes:&retValue length:[[self data] length]];
            return [NSNumber numberWithDouble:retValue];
        }
        case type128BitFloatingPoint:
        {
            // we cannot create a NSNumber with a 128 bit floating point (long double)
            Float64 retValue;
            NSData *data = [[self coerceToDescriptorType:typeIEEE64BitFloatingPoint] data];
            [data getBytes:&retValue length:[data length]];
            return [NSNumber numberWithDouble:retValue];
        }
        case typeEnumerated:
        {
            return [NSNumber numberWithUnsignedInt:[self enumCodeValue]];
        }
        case typeType:
        {
            return [NSNumber numberWithUnsignedInt:[self typeCodeValue]];
        }
        case typeLongDateTime:
        {
            return [self dateValue];
        }
        case typeAEList:
        {
            NSMutableArray *array = [NSMutableArray array];
            NSInteger i, iMax = [self numberOfItems];
            for (i = 1; i <= iMax; i++)
                [array addObject:[[self descriptorAtIndex:i] objCObjectValue]];
            return array;
        }
        case typeAERecord:
        {
            NSMutableDictionary *dict = [NSMutableDictionary dictionary];
            id key, value;
            NSInteger i, iMax = [self numberOfItems];
            for (i = 1; i <= iMax; i++) {
                AEKeyword keyword = [self keywordForDescriptorAtIndex:i];
                if (keyword == keyASUserRecordFields) {
                    NSAppleEventDescriptor *listDescriptor = [self descriptorAtIndex:i];
                    NSInteger j, jMax = [listDescriptor numberOfItems];
                    for (j = 1; j <= jMax; j++) {
                        key = [[listDescriptor descriptorAtIndex:j] objCObjectValue];
                        value = [[listDescriptor descriptorAtIndex:++j] objCObjectValue];
                        [dict setObject:value forKey:key];
                    }
                } else {
                    key = [NSNumber numberWithUnsignedInt:keyword];
                    value = [[self descriptorAtIndex:i] objCObjectValue];
                    [dict setObject:value forKey:key];
                }
            }
            return dict;
        }
        case typeNull:
            return [NSNull null];
        case typeFileURL:
        case typeAlias:
        case typeFSRef:
        case typeBookmarkData:
        case 'fss ':
            return [self fileURLValue];
        case typeObjectSpecifier:
            return [NSScriptObjectSpecifier objectSpecifierWithDescriptor:self];
        default:
            return self;
    }
}

- (NSAppleEventDescriptor *)aeDescriptorValue {
    return self;
}

@end

#pragma mark -

@implementation NSObject (BDSKNSAppleEventDescriptor)

- (NSAppleEventDescriptor *)aeDescriptorValue {
    NSAppleEventDescriptor *desc = nil;
    if ([self conformsToProtocol:@protocol(NSFastEnumeration)]) {
        desc = [NSAppleEventDescriptor listDescriptor];
        NSInteger i = 1;
        for (id obj in (id<NSFastEnumeration>)self)
            [desc insertDescriptor:[obj aeDescriptorValue] atIndex:i++];
    } else if ([self respondsToSelector:@selector(objectSpecifier)]) {
        desc = [[self objectSpecifier] descriptor];
    }
    return desc ?: [NSAppleEventDescriptor descriptorWithString:[self description]];
}

@end

#pragma mark -

@interface NSDictionary (BDSKNSAppleEventDescriptor)
- (NSAppleEventDescriptor *)aeDescriptorValue;
@end

@implementation NSDictionary (BDSKNSAppleEventDescriptor)

- (NSAppleEventDescriptor *)aeDescriptorValue {
    NSAppleEventDescriptor *desc = [NSAppleEventDescriptor recordDescriptor];;
    NSMutableArray *userFields = [NSMutableArray array];
    for (id key in self) {
        if ([key isKindOfClass:[NSNumber class]]) {
            [desc setDescriptor:[[self objectForKey:key] aeDescriptorValue] forKeyword:[(NSNumber *)key unsignedIntValue]];
        } else if ([key isKindOfClass:[NSString class]]) {
            [userFields addObject:key];
            [userFields addObject:[self objectForKey:key]];
        }
    }
    if ([userFields count] > 0)
        [desc setDescriptor:[userFields aeDescriptorValue]
                       forKeyword:keyASUserRecordFields];
    return desc;
}

@end

#pragma mark -

@interface NSString (BDSKNSAppleEventDescriptor)
- (NSAppleEventDescriptor *)aeDescriptorValue;
@end

@implementation NSString (BDSKNSAppleEventDescriptor)

- (NSAppleEventDescriptor *)aeDescriptorValue {
    return [NSAppleEventDescriptor descriptorWithString:self];
}

@end

#pragma mark -

@interface NSNumber (BDSKNSAppleEventDescriptor)
- (NSAppleEventDescriptor *)aeDescriptorValue;
@end

@implementation NSNumber (BDSKNSAppleEventDescriptor)

static Class BOOLNumberClass = Nil;

+ (void)load {
    if (BOOLNumberClass == Nil) {
        BOOLNumberClass = [@NO class];
        if (BOOLNumberClass == [[NSNumber numberWithChar:0] class])
            BOOLNumberClass = Nil;
    }
}

- (NSAppleEventDescriptor *)aeDescriptorValue {
    const char *type = [self objCType];
    if (0 == strcmp(type, @encode(char))) {
        // a BOOL is just a typedef'd signed char
        // we can only know from the concrete NSNumber subclass
        if ([self isMemberOfClass:BOOLNumberClass]) {
            return [NSAppleEventDescriptor descriptorWithBoolean:[self boolValue]];
        } else {
            SInt16 val = [self charValue];
            return [NSAppleEventDescriptor descriptorWithDescriptorType:typeSInt16 bytes:&val length:sizeof(val)];
        }
    } else if (0 == strcmp(type, @encode(BOOL))) {
        // we would not get here, as a BOOL will match @encode(char)
        return [NSAppleEventDescriptor descriptorWithBoolean:[self boolValue]];
    } else if (0 == strcmp(type, @encode(short))) {
        SInt16 val = [self shortValue];
        return [NSAppleEventDescriptor descriptorWithDescriptorType:typeSInt16 bytes:&val length:sizeof(val)];
    } else if (0 == strcmp(type, @encode(int))) {
        SInt32 val = [self intValue];
        return [NSAppleEventDescriptor descriptorWithDescriptorType:typeSInt32 bytes:&val length:sizeof(val)];
    } else if (0 == strcmp(type, @encode(long))) {
        SInt64 val = [self longValue];
        return [NSAppleEventDescriptor descriptorWithDescriptorType:typeSInt64 bytes:&val length:sizeof(val)];
    } else if (0 == strcmp(type, @encode(long long))) {
        SInt64 val = [self longLongValue];
        return [NSAppleEventDescriptor descriptorWithDescriptorType:typeSInt64 bytes:&val length:sizeof(val)];
    } else if (0 == strcmp(type, @encode(unsigned char))) {
        UInt16 val = [self unsignedCharValue];
        return [NSAppleEventDescriptor descriptorWithDescriptorType:typeUInt16 bytes:&val length:sizeof(val)];
    } else if (0 == strcmp(type, @encode(unsigned short))) {
        UInt16 val = [self unsignedShortValue];
        return [NSAppleEventDescriptor descriptorWithDescriptorType:typeUInt16 bytes:&val length:sizeof(val)];
    } else if (0 == strcmp(type, @encode(unsigned int))) {
        UInt32 val = [self unsignedIntValue];
        return [NSAppleEventDescriptor descriptorWithDescriptorType:typeUInt32 bytes:&val length:sizeof(val)];
    } else if (0 == strcmp(type, @encode(unsigned long))) {
        UInt64 val = [self unsignedLongValue];
        return [NSAppleEventDescriptor descriptorWithDescriptorType:typeUInt64 bytes:&val length:sizeof(val)];
    } else if (0 == strcmp(type, @encode(unsigned long long))) {
        UInt64 val = [self unsignedLongLongValue];
        return [NSAppleEventDescriptor descriptorWithDescriptorType:typeUInt64 bytes:&val length:sizeof(val)];
    } else if (0 == strcmp(type, @encode(float))) {
        Float32 val = [self floatValue];
        return [NSAppleEventDescriptor descriptorWithDescriptorType:typeIEEE32BitFloatingPoint bytes:&val length:sizeof(val)];
    } else if (0 == strcmp(type, @encode(double))) {
        Float64 val = [self doubleValue];
        return [NSAppleEventDescriptor descriptorWithDescriptorType:typeIEEE64BitFloatingPoint bytes:&val length:sizeof(val)];
    } else {
        // just use the largest size available
        Float64 val = [self doubleValue];
        return [NSAppleEventDescriptor descriptorWithDescriptorType:typeIEEE64BitFloatingPoint bytes:&val length:sizeof(val)];
    }
}

@end

#pragma mark -

@interface NSNull (BDSKNSAppleEventDescriptor)
- (NSAppleEventDescriptor *)aeDescriptorValue;
@end

@implementation NSNull (BDSKNSAppleEventDescriptor)

- (NSAppleEventDescriptor *)aeDescriptorValue {
    return [NSAppleEventDescriptor descriptorWithTypeCode:cMissingValue];
}

@end

@interface NSURL (BDSKNSAppleEventDescriptor)
- (NSAppleEventDescriptor *)aeDescriptorValue;
@end

@implementation NSURL (BDSKNSAppleEventDescriptor)

- (NSAppleEventDescriptor *)aeDescriptorValue {
    if ([self isFileURL])
        return [NSAppleEventDescriptor descriptorWithFileURL:self];
    else
        return [NSAppleEventDescriptor descriptorWithString:[self absoluteString]];
}

@end

#pragma mark -

@interface NSDate (BDSKNSAppleEventDescriptor)
- (NSAppleEventDescriptor *)aeDescriptorValue;
@end

@implementation NSDate (BDSKNSAppleEventDescriptor)

- (NSAppleEventDescriptor *)aeDescriptorValue {
    return [NSAppleEventDescriptor descriptorWithDate:self];
}

@end
