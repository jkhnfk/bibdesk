//
//  NSColor_BDSKExtensions.m
//  Bibdesk
//
//  Created by Christiaan Hofman on 1/31/09.
/*
 This software is Copyright (c) 2009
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

#import "NSColor_BDSKExtensions.h"
#import "NSString_BDSKExtensions.h"

#if SDK_BEFORE_10_14

@interface NSAppearance (BDSKMojaveDeclarations)
- (NSString *)bestMatchFromAppearancesWithNames:(NSArray *)names;
@end

#endif

BOOL BDSKHasDarkAppearance(id object) {
    if (@available(macOS 10.14, *)) {
        id appearance = nil;
        if (object == nil)
            appearance = [NSAppearance currentAppearance];
        else if ([object respondsToSelector:@selector(effectiveAppearance)])
            appearance = [(id<NSAppearanceCustomization>)object effectiveAppearance];
        return [[appearance bestMatchFromAppearancesWithNames:@[NSAppearanceNameAqua, NSAppearanceNameDarkAqua]] isEqualToString:NSAppearanceNameDarkAqua];
    }
    return NO;
}

@interface BDSKDynamicColor : NSColor {
    NSColor *aquaColor;
    NSColor *darkAquaColor;
}
- (instancetype)initWithAquaColor:(NSColor *)aAquaColor darkAquaColor:(NSColor *)aDarkAquaColor;
@end

@interface BDSKGeneratedDynamicColor : BDSKDynamicColor {
    NSColor *(^colorGenerator)(void);
}
- (instancetype)initWithColorGenerator:(NSColor *(^)(void))aColorGenerator;
@end

#pragma mark -

@implementation NSColor (BDSKExtensions)

+ (NSColor *)newWithColorGenerator:(NSColor *(^)(void))aColorGenerator {
    if (@available(macOS 10.14, *))
        return [[BDSKGeneratedDynamicColor alloc] initWithColorGenerator:aColorGenerator];
    return aColorGenerator();
}

+ (NSColor *)colorWithAquaColor:(NSColor *)aAquaColor darkAquaColor:(NSColor *)aDarkAquaColor {
    if (@available(macOS 10.14, *))
        return [[BDSKDynamicColor alloc] initWithAquaColor:aAquaColor darkAquaColor:aDarkAquaColor];
    return aAquaColor;
}

+ (NSColor *)inheritedStringColorSelected:(BOOL)isSelected {
    static NSColor *colors[2] = {nil, nil};
    NSUInteger i = isSelected ? 1 : 0;
    if (colors[i] == nil) {
        NSColor *color = isSelected ? [NSColor alternateSelectedControlTextColor] : [NSColor controlTextColor];
        colors[i] = [self newWithColorGenerator:^{
                return [color colorWithAlphaComponent:0.6 * [color alphaComponent]];
        }];
    }
    return colors[i];
}

+ (NSColor *)complexStringColorInherited:(BOOL)isInherited selected:(BOOL)isSelected {
    static NSColor *colors[4] = {nil, nil, nil, nil};
    NSUInteger i = (isInherited ? 1 : 0) | (isSelected ? 2 : 0);
    if (colors[i] == nil) {
        if (i == 0) {
            colors[0] = [NSColor systemBlueColor];
        } else {
            NSColor *(^generator)(void) = ^{
                NSColor *color = [NSColor systemBlueColor];
                if (isSelected)
                    color = [color blendedColorWithFraction:0.8 ofColor:[NSColor whiteColor]];
                if (isInherited)
                    color = [color colorWithAlphaComponent:0.6];
                return color;
            };
            colors[i] = [self newWithColorGenerator:generator];
        }
    }
    return colors[i];
}

+ (NSColor *)searchHighlightColor {
    static NSColor *color = nil;
    if (color == nil) {
        if (@available(macOS 10.14, *))
            color = [[BDSKGeneratedDynamicColor alloc] initWithColorGenerator:^{
                return [[NSColor systemYellowColor] colorWithAlphaComponent:0.33333];
            }];
        else
            color = [[NSColor systemYellowColor] colorWithAlphaComponent:0.33333];
    }
    return color;
}

+ (NSArray *)labelColors {
    static NSArray *labelColors = nil;
    if (labelColors == nil)
        labelColors = [[NSArray alloc] initWithObjects:[NSColor systemRedColor], [NSColor systemOrangeColor], [NSColor systemYellowColor], [NSColor systemGreenColor], [NSColor systemBlueColor], [NSColor systemPurpleColor], [NSColor systemGrayColor], nil];
    return labelColors;
}

+ (NSArray *)labelNames {
    static NSArray *labelNames = nil;
    if (labelNames == nil)
        labelNames = [[NSArray alloc] initWithObjects:NSLocalizedString(@"Red", @"Color name"), NSLocalizedString(@"Orange", @"Color name"), NSLocalizedString(@"Yellow", @"Color name"), NSLocalizedString(@"Green", @"Color name"), NSLocalizedString(@"Blue", @"Color name"), NSLocalizedString(@"Purple", @"Color name"), NSLocalizedString(@"Gray", @"Color name"), nil];
    return labelNames;
}

typedef union _BDSKRGBAInt {
    struct {
        uint8_t r;
        uint8_t g;
        uint8_t b;
        uint8_t a;
    } rgba;
    uint32_t uintValue;
} BDSKRGBAInt;

+ (NSColor *)colorWithFourByteString:(NSString *)string {
    NSColor *color = nil;
    if ([NSString isEmptyString:string] == NO) {
        uint32_t label = strtoul([string UTF8String], NULL, 10);
        if (label > 0 && label <= [[self labelColors] count]) {
            color = [[NSColor labelColors] objectAtIndex:label - 1];
        } else {
            BDSKRGBAInt u;
            u.uintValue = CFSwapInt32BigToHost(label);
            color = [NSColor colorWithSRGBRed:u.rgba.r / 255.0 green:u.rgba.g / 255.0 blue:u.rgba.b / 255.0 alpha:u.rgba.a / 255.0];
        }
    }
    return color;
}

- (NSString *)fourByteStringValue {
    NSString *string = nil;
    NSUInteger label = [[NSColor labelColors] indexOfObject:self];
    if (label != NSNotFound) {
        string = [NSString stringWithFormat:@"%lu", (unsigned long)(label + 1)];
    } else {
        NSColor *rgbColor = [self colorUsingColorSpace:[NSColorSpace sRGBColorSpace]];
        if (rgbColor) {
            CGFloat r = 0.0, g = 0.0, b = 0.0, a = 0.0;
            [rgbColor getRed:&r green:&g blue:&b alpha:&a];
            // store a 32 bit color instead of the floating point values
            BDSKRGBAInt u;
            u.rgba.r = (uint32_t)(r * 255);
            u.rgba.g = (uint32_t)(g * 255);
            u.rgba.b = (uint32_t)(b * 255);
            u.rgba.a = (uint32_t)(a * 255);
            if (u.rgba.a > 0)
                string = [NSString stringWithFormat:@"%u", CFSwapInt32HostToBig(u.uintValue)];
        }
    }
    return string;
}

+ (NSString *)nameForFourByteString:(NSString *)string {
    NSString *name = @"";
    if ([NSString isEmptyString:string] == NO) {
        uint32_t label = strtoul([string UTF8String], NULL, 10);
        if (label > 0 && label <= [[self labelNames] count]) {
            name = [[NSColor labelNames] objectAtIndex:label - 1];
        } else if (label > 0) {
            BDSKRGBAInt u;
            u.uintValue = CFSwapInt32BigToHost(label);
            name = [NSString stringWithFormat:@"rgb %c %c %c", u.rgba.r, u.rgba.g, u.rgba.b];
        }
    }
    return name;
}

+ (NSColor *)clearSRGBColor {
    static NSColor *clearSRGBColor = nil;
    if (clearSRGBColor == nil)
        clearSRGBColor = [NSColor colorWithSRGBRed:0.0 green:0.0 blue:0.0 alpha:0.0];
    return clearSRGBColor;
}


- (BOOL)isBlackOrWhiteOrTransparentForMargin:(CGFloat)margin {
    CGFloat l = 0.0, s = 0.0, b = 0.0, a = 0.0;
    [[self colorUsingColorSpaceName:NSCalibratedRGBColorSpace] getHue:NULL saturation:&s brightness:&b alpha:&a];
    l = (1.0 - 0.5 * s) * b;
    return (a < margin || l < margin || l > 1.0 - margin);
}

- (uint32_t)fourByteHSBAValue {
    NSUInteger label = [[NSColor labelColors] indexOfObject:self];
    if (label != NSNotFound)
        return label + 1;
    CGFloat hue = 0.0, saturation = 0.0, brightness = 0.0, alpha = 0.0;
    union _ {
        struct {
            uint8_t h;
            uint8_t s;
            uint8_t b;
            uint8_t a;
        } hsba;
        uint32_t uintValue;
    } u;
    [[self colorUsingColorSpaceName:NSCalibratedRGBColorSpace] getHue:&hue saturation:&saturation brightness:&brightness alpha:&alpha];
    u.hsba.h = (uint8_t)(hue * 255);
    u.hsba.s = (uint8_t)(saturation * 255);
    u.hsba.b = (uint8_t)(brightness * 255);
    u.hsba.a = (uint8_t)(alpha * 255);
    return u.hsba.a == 0 ? 0 : CFSwapInt32HostToBig(u.uintValue);
}

- (NSComparisonResult)colorCompare:(id)other {
    if (NO == [other isKindOfClass:[NSColor class]])
        return NSOrderedAscending;
    uint32_t value1 = [self fourByteHSBAValue];
    uint32_t value2 = [other fourByteHSBAValue];
    if (value1 < value2)
        return NSOrderedAscending;
    else if (value1 > value2)
        return NSOrderedDescending;
    else
        return NSOrderedSame;
}

+ (NSColor *)scriptingRgbaColorWithDescriptor:(NSAppleEventDescriptor *)descriptor {
    if ([descriptor descriptorType] == typeAEList) {
        CGFloat red = 0.0, green = 0.0, blue = 0.0, alpha = 0.0;
        if ([descriptor numberOfItems] > 0)
            red = green = blue = (CGFloat)[[descriptor descriptorAtIndex:1] int32Value] / 65535.0f;
        if ([descriptor numberOfItems] > 2) {
            green = (CGFloat)[[descriptor descriptorAtIndex:2] int32Value] / 65535.0f;
            blue = (CGFloat)[[descriptor descriptorAtIndex:3] int32Value] / 65535.0f;
        }
        if ([descriptor numberOfItems] == 2)
            alpha = (CGFloat)[[descriptor descriptorAtIndex:2] int32Value] / 65535.0f;
        else if ([descriptor numberOfItems] > 3)
            alpha = (CGFloat)[[descriptor descriptorAtIndex:4] int32Value] / 65535.0f;
        else
            alpha= 1.0;
        return [NSColor colorWithCalibratedRed:red green:green blue:blue alpha:alpha];
    } else if ([descriptor descriptorType] == typeEnumerated) {
        switch ([descriptor enumCodeValue]) {
            case BDSKScriptingColorRed: return [NSColor systemRedColor];
            case BDSKScriptingColorOrange: return [NSColor systemOrangeColor];
            case BDSKScriptingColorYellow: return [NSColor systemYellowColor];
            case BDSKScriptingColorGreen: return [NSColor systemGreenColor];
            case BDSKScriptingColorBlue: return [NSColor systemBlueColor];
            case BDSKScriptingColorPurple: return [NSColor systemPurpleColor];
            case BDSKScriptingColorGray: return [NSColor systemGrayColor];
            default: return nil;
        };
    } else {
        NSString *string = nil;
        if ([descriptor descriptorType] == typeObjectSpecifier)
            string = [[descriptor descriptorForKeyword:keyAEKeyData] stringValue];
        else
            string = [descriptor stringValue];
        // Cocoa Scripting defines coercions from string to color for some standard color names
        NSColor *color = string ? [[NSScriptCoercionHandler sharedCoercionHandler] coerceValue:string toClass:[NSColor class]] : nil;
        // We should check the return value, because NSScriptCoercionHandler returns the input when it fails rather than nil, stupid
        return [color isKindOfClass:[NSColor class]] ? color : nil;
    }
}

- (id)scriptingRgbaColorDescriptor {
    NSUInteger i = [[NSColor labelColors] indexOfObject:self];
    if (i != NSNotFound) {
        switch (i) {
            case 0:
                return [NSAppleEventDescriptor descriptorWithEnumCode:BDSKScriptingColorRed];
            case 1:
                return [NSAppleEventDescriptor descriptorWithEnumCode:BDSKScriptingColorOrange];
            case 2:
                return [NSAppleEventDescriptor descriptorWithEnumCode:BDSKScriptingColorYellow];
            case 3:
                return [NSAppleEventDescriptor descriptorWithEnumCode:BDSKScriptingColorGreen];
            case 4:
                return [NSAppleEventDescriptor descriptorWithEnumCode:BDSKScriptingColorBlue];
            case 5:
                return [NSAppleEventDescriptor descriptorWithEnumCode:BDSKScriptingColorPurple];
            case 6:
                return [NSAppleEventDescriptor descriptorWithEnumCode:BDSKScriptingColorGray];
            default:
                return nil;
        }
    }
    
    CGFloat red, green, blue, alpha;
    [[self colorUsingColorSpaceName:NSCalibratedRGBColorSpace] getRed:&red green:&green blue:&blue alpha:&alpha];
    
    NSAppleEventDescriptor *descriptor = [NSAppleEventDescriptor listDescriptor];
    [descriptor insertDescriptor:[NSAppleEventDescriptor descriptorWithInt32:round(65535 * red)] atIndex:1];
    [descriptor insertDescriptor:[NSAppleEventDescriptor descriptorWithInt32:round(65535 * green)] atIndex:2];
    [descriptor insertDescriptor:[NSAppleEventDescriptor descriptorWithInt32:round(65535 * blue)] atIndex:3];
    [descriptor insertDescriptor:[NSAppleEventDescriptor descriptorWithInt32:round(65535 * alpha)] atIndex:4];
    
    return descriptor;
}

@end

#pragma mark -

@implementation BDSKDynamicColor

#define FORWARD( PROP, TYPE ) - (TYPE)PROP { return [[self effectiveColor] PROP]; }

- (instancetype)initWithAquaColor:(NSColor *)aAquaColor darkAquaColor:(NSColor *)aDarkAquaColor {
    self = [super init];
    if (self) {
        aquaColor = aAquaColor;
        darkAquaColor = aDarkAquaColor;
    }
    return self;
}

- (BOOL)isEqual:(id)other {
    if (self == other)
        return YES;
    if ([other isMemberOfClass:[self class]] == NO)
        return NO;
    return [aquaColor isEqual:((BDSKDynamicColor *)other)->aquaColor] && [darkAquaColor isEqual:((BDSKDynamicColor *)other)->darkAquaColor];
}

- (NSUInteger)hash {
    return [aquaColor hash] + 31 * [darkAquaColor hash];
}

- (NSString *)description {
    return [NSString stringWithFormat:@"<%@: light = %@, dark = %@>", [self class], aquaColor, darkAquaColor];
}

- (NSColor *)effectiveColor {
    return BDSKHasDarkAppearance(nil) ? darkAquaColor : aquaColor;
}

- (id)copyWithZone:(NSZone *)zone {
    return self;
}

- (void)encodeWithCoder:(NSCoder *)aCoder {
    [[self effectiveColor] encodeWithCoder:aCoder];
}

- (void)set {
    [[self effectiveColor] set];
}

- (void)setStroke {
    [[self effectiveColor] setStroke];
}

- (void)setFill {
    [[self effectiveColor] setFill];
}

- (void)getWhite:(CGFloat *)white alpha:(CGFloat *)alpha {
    [[self effectiveColor] getWhite:white alpha:alpha];
}

- (void)getRed:(CGFloat *)red green:(CGFloat *)green blue:(CGFloat *)blue alpha:(CGFloat *)alpha {
    [[self effectiveColor] getRed:red green:green blue:blue alpha:alpha];
}

- (void)getHue:(CGFloat *)hue saturation:(CGFloat *)saturation brightness:(CGFloat *)brightness alpha:(CGFloat *)alpha {
    [[self effectiveColor] getHue:hue saturation:saturation brightness:brightness alpha:alpha];
}

- (void)getCyan:(CGFloat *)cyan magenta:(CGFloat *)magenta yellow:(CGFloat *)yellow black:(CGFloat *)black alpha:(CGFloat *)alpha {
    [[self effectiveColor] getCyan:cyan magenta:magenta yellow:yellow black:black alpha:alpha];
}

- (void)getComponents:(CGFloat *)components {
    [[self effectiveColor] getComponents:components];
}

- (NSColor *)colorWithAlphaComponent:(CGFloat)alpha {
    return [[self effectiveColor] colorWithAlphaComponent:alpha];
}

- (NSColor *)blendedColorWithFraction:(CGFloat)fraction ofColor:(NSColor *)color {
    return [[self effectiveColor] blendedColorWithFraction:fraction ofColor:color];
}

- (NSColor *)colorUsingColorSpace:(NSColorSpace *)space {
    return [[self effectiveColor] colorUsingColorSpace:space];
}

- (NSColor *)colorUsingColorSpaceName:(NSString *)name device:(NSDictionary *)deviceDescription {
    return [[self effectiveColor] colorUsingColorSpaceName:name device:deviceDescription];
}

- (NSColor *)colorUsingColorSpaceName:(NSString *)name {
    return [[self effectiveColor] colorUsingColorSpaceName:name];
}

FORWARD(classForCoder, Class)

FORWARD(colorSpace, NSColorSpace *)
FORWARD(colorSpaceName, NSString *)

FORWARD(numberOfComponents, NSInteger)

FORWARD(alphaComponent, CGFloat)
FORWARD(whiteComponent, CGFloat)
FORWARD(redComponent, CGFloat)
FORWARD(greenComponent, CGFloat)
FORWARD(blueComponent, CGFloat)
FORWARD(hueComponent, CGFloat)
FORWARD(saturationComponent, CGFloat)
FORWARD(brightnessComponent, CGFloat)
FORWARD(blackComponent, CGFloat)
FORWARD(cyanComponent, CGFloat)
FORWARD(magentaComponent, CGFloat)
FORWARD(yellowComponent, CGFloat)

@end

@implementation BDSKGeneratedDynamicColor

- (instancetype)initWithColorGenerator:(NSColor *(^)(void))aColorGenerator {
    self = [super init];
    if (self) {
        colorGenerator = [aColorGenerator copy];
    }
    return self;
}

- (BOOL)isEqual:(id)other {
    return self == other;
}

- (NSUInteger)hash {
    return ((NSUInteger(*)(id, SEL))[NSObject instanceMethodForSelector:_cmd])(self, _cmd);
}

- (NSString *)description {
    return [NSString stringWithFormat:@"<%@: %p>", [self class], self];
}

- (NSColor *)effectiveColor {
    if (BDSKHasDarkAppearance(nil)) {
        if (darkAquaColor == nil && colorGenerator)
            darkAquaColor = colorGenerator();
        return darkAquaColor;
    } else {
        if (aquaColor == nil && colorGenerator)
            aquaColor = colorGenerator();
        return aquaColor;
    }
}

@end

