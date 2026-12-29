//
//  NSFont_BDSKExtensions.m
//  Bibdesk
//
//  Created by Christiaan Hofman on 2/17/10.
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

#import "NSFont_BDSKExtensions.h"
#import "NSObject_BDSKExtensions.h"
#import "BDSKStringConstants.h"


@implementation NSFont (BDSKExtensions)

- (CGFloat)defaultViewLineHeight {
    static NSTextFieldCell *cell = nil;
    if (cell == nil)
        cell = [[NSTextFieldCell alloc] init];
    [cell setFont:self];
    return [cell cellSize].height;
}

+ (NSFont *)fontForDefaultsNameKey:(NSString *)nameKey sizeKey:(NSString *)sizeKey {
    NSUserDefaults *sud = [NSUserDefaults standardUserDefaults];
    NSString *fontName = [sud stringForKey:nameKey];
    CGFloat pointSize = [sud doubleForKey:sizeKey];
    NSFont *font = nil;
    // use 12 as default for the system font, as fontWithName:size: does, unlike systemFontOfSize:
    if ([fontName hasPrefix:@"_system_font_"]) {
        if ([fontName isEqualToString:@"_system_font_"]) {
            font =  [NSFont systemFontOfSize:pointSize > 0 ? pointSize : 12.0];
        } else if ([fontName isEqualToString:@"_system_font_b"]) {
            font =  [NSFont boldSystemFontOfSize:pointSize > 0 ? pointSize : 12.0];
        } else {
            NSString *familyName = [[NSFont systemFontOfSize:0.0] familyName];
            NSFontTraitMask traits = 0;
            NSInteger weight = 5;
            NSInteger i, nameLength = [fontName length];
            for (i = 13; i < nameLength; i++) {
                unichar ch = [fontName characterAtIndex:i];
                if ([[NSCharacterSet decimalDigitCharacterSet] characterIsMember:ch])
                    break;
                switch (ch) {
                    case 'b': traits |= NSBoldFontMask;       break;
                    case 'i': traits |= NSItalicFontMask;     break;
                    case 'e': traits |= NSExpandedFontMask;   break;
                    case 'n': traits |= NSNarrowFontMask;     break;
                    case 'c': traits |= NSCondensedFontMask;  break;
                    case 'm': traits |= NSCompressedFontMask; break;
                    case 's': traits |= NSSmallCapsFontMask;  break;
                    case 'p': traits |= NSPosterFontMask;     break;
                    default: break;
                }
            }
            if (i < nameLength)
                weight = [[fontName substringFromIndex:i] integerValue] ?: 5;
            // weight 4 indicates Light SF font, see next method
            if (weight == 4 && [familyName isEqualToString:@".AppleSystemUIFont"])
                font = [NSFont fontWithName:(traits & NSItalicFontMask) ? @".AppleSystemUIFontLightItalic" : (traits & NSCondensedFontMask) ? @".AppleSystemUIFontCondensed-Light" : @".AppleSystemUIFontLight" size:pointSize];
            else if (weight == 4 && [familyName isEqualToString:@"Helvetica Neue"])
                font = [NSFont fontWithName:(traits & NSItalicFontMask) ? @"HelveticaNeue-LightItalic" : @"HelveticaNeue-Light" size:pointSize];
            else
                font = [[NSFontManager sharedFontManager] fontWithFamily:familyName traits:traits weight:weight size:pointSize];
            // for some reason NSFontManager ignores the condensed trait in the method above
            if ((traits & NSCondensedFontMask) != 0)
                font = [[NSFontManager sharedFontManager] convertFont:font toHaveTrait:NSCondensedFontMask];
        }
    } else if (fontName) {
        font = [self fontWithName:fontName size:pointSize];
    }
    return font ?: [nameKey isEqualToString:BDSKEditorFontNameKey] ? [NSFont userFontOfSize:pointSize > 0 ? pointSize : 12.0] : [NSFont systemFontOfSize:pointSize > 0 ? pointSize : 12.0];
}

- (void)setDefaultsForNameKey:(NSString *)nameKey sizeKey:(NSString *)sizeKey {
    static NSDictionary *systemFontNames = nil;
    static NSSet *systemFontFamilyNames = nil;
    if (systemFontNames == nil) {
        NSFont *systemFont = [NSFont systemFontOfSize:0.0];
        NSString *boldSystemFontName = [[NSFont boldSystemFontOfSize:0.0] fontName];
        systemFontNames = [[NSDictionary alloc] initWithObjectsAndKeys:@"_system_font_", [systemFont fontName], @"_system_font_b", boldSystemFontName, nil];
        NSString *familyName = [systemFont familyName];
        if ([familyName isEqualToString:@".AppleSystemUIFont"])
            systemFontFamilyNames = [[NSSet alloc] initWithObjects:familyName, @".SF NS Text", @".SF NS Display", nil];
        else
            systemFontFamilyNames = [[NSSet alloc] initWithObjects:familyName, nil];
    }
    NSString *fontName = [self fontName];
    NSString *defaultName = [systemFontNames objectForKey:fontName];
    if (defaultName) {
        fontName = defaultName;
    } else if ([systemFontFamilyNames containsObject:[self familyName]]) {
        NSFontManager *fm = [NSFontManager sharedFontManager];
        NSInteger weight = [fm weightOfFont:self];
        NSFontTraitMask traits = [fm traitsOfFont:self];
        // in SF and Helvetica Neue, Light and Thin both have weight 3, so we use 4 for Light to distinguish
        if (weight == 3 && ([[self familyName] isEqualToString:@".AppleSystemUIFont"] || [[self familyName] isEqualToString:@"Helvetica Neue"]) && [fontName containsString:@"Light"])
            weight = 4;
        fontName = @"_system_font_";
        // don't add "b", as that overrides the weight
        if ((traits & NSItalicFontMask))
            fontName = [fontName stringByAppendingString:@"i"];
        if ((traits & NSExpandedFontMask))
            fontName = [fontName stringByAppendingString:@"e"];
        if ((traits & NSNarrowFontMask))
            fontName = [fontName stringByAppendingString:@"n"];
        if ((traits & NSCondensedFontMask))
            fontName = [fontName stringByAppendingString:@"c"];
        if ((traits & NSCompressedFontMask))
            fontName = [fontName stringByAppendingString:@"m"];
        if ((traits & NSSmallCapsFontMask))
            fontName = [fontName stringByAppendingString:@"s"];
        if ((traits & NSPosterFontMask))
            fontName = [fontName stringByAppendingString:@"p"];
        if (weight != 5)
            fontName = [fontName stringByAppendingFormat:@"%ld", (long)weight];
    }
    NSUserDefaults *sud = [NSUserDefaults standardUserDefaults];
    [sud setDouble:[self pointSize] forKey:sizeKey];
    [sud setObject:fontName forKey:nameKey];
}

- (NSString *)localizedFontName {
    static NSDictionary *systemFontNames = nil;
    if (systemFontNames == nil) {
        NSFontManager *fm = [NSFontManager sharedFontManager];
        NSString *systemFamily = [[NSFont systemFontOfSize:0.0] familyName];
        if ([[fm availableFontFamilies] containsObject:systemFamily]) {
            systemFontNames = [[NSDictionary alloc] init];
        } else {
            NSMutableDictionary *tmpDict = [[NSMutableDictionary alloc] init];
            NSString *systemFontName = [[NSFont systemFontOfSize:0.0] fontName];
            NSString *boldSystemFontName = [[NSFont boldSystemFontOfSize:0.0] fontName];
            NSString *baseFontName = NSLocalizedString(@"System Font", @"font name");
            NSArray *systemFamilies = nil;
            if ([systemFamily isEqualToString:@".AppleSystemUIFont"])
                systemFamilies = [[NSArray alloc] initWithObjects:systemFamily, @".SF NS Text", @".SF NS Display", nil];
            else
                systemFamilies = [[NSArray alloc] initWithObjects:systemFamily, nil];
            for (NSString *aSystemFamily in systemFamilies) {
                for (NSArray *fontInfo in [fm availableMembersOfFontFamily:aSystemFamily]) {
                    NSString *fontName = [fontInfo objectAtIndex:0];
                    NSMutableArray *names = [NSMutableArray arrayWithObjects:baseFontName, nil];
                    NSString *name = [fm localizedNameForFamily:aSystemFamily face:[fontInfo objectAtIndex:1]];
                    if (name) {
                        [names addObject:name];
                    } else {
                        NSInteger traits = [[fontInfo objectAtIndex:3] integerValue];
                        BOOL isItalic = 0 != (traits & NSItalicFontMask);
                        BOOL isCondensed = 0 != (traits & NSCondensedFontMask);
                        if (isCondensed)
                            [names addObject:NSLocalizedString(@"Condensed", @"font typeface")];
                        switch ([[fontInfo objectAtIndex:2] integerValue]) {
                            case 1: [names addObject:NSLocalizedString(@"UltraLight", @"font typeface")]; break;
                            case 2: [names addObject:NSLocalizedString(@"Thin", @"font typeface")]; break;
                            case 3: [names addObject:NSLocalizedString(@"Light", @"font typeface")]; break;
                            case 4: [names addObject:NSLocalizedString(@"Book", @"font typeface")]; break;
                            case 5: break;
                            case 6: [names addObject:NSLocalizedString(@"Medium", @"font typeface")]; break;
                            case 7: [names addObject:NSLocalizedString(@"DemiBold", @"font typeface")]; break;
                            case 8: [names addObject:NSLocalizedString(@"SemiBold", @"font typeface")]; break;
                            case 9: [names addObject:NSLocalizedString(@"Bold", @"font typeface")]; break;
                            case 10: [names addObject:NSLocalizedString(@"ExtraBold", @"font typeface")]; break;
                            case 11: [names addObject:NSLocalizedString(@"Heavy", @"font typeface")]; break;
                            case 12: [names addObject:NSLocalizedString(@"Black", @"font typeface")]; break;
                            case 13: [names addObject:NSLocalizedString(@"UltraBlack", @"font typeface")]; break;
                            case 14: [names addObject:NSLocalizedString(@"ExtraBlack", @"font typeface")]; break;
                            default: break;
                        }
                        if (isItalic)
                            [names addObject:NSLocalizedString(@"Italic", @"font typeface")];
                    }
                    [tmpDict setObject:[names componentsJoinedByString:@" "] forKey:fontName];
                    if ([systemFontName isEqualToString:fontName])
                        systemFontName = nil;
                    if ([boldSystemFontName isEqualToString:fontName])
                        boldSystemFontName = nil;
                }
            }
            if (systemFontName)
                [tmpDict setObject:baseFontName forKey:systemFontName];
            if (boldSystemFontName)
                [tmpDict setObject:[NSString stringWithFormat:@"%@ %@", baseFontName, NSLocalizedString(@"Bold", @"font typeface")] forKey:boldSystemFontName];
            systemFontNames = [tmpDict copy];
        }
    }
    return [systemFontNames objectForKey:[self fontName]] ?: [self displayName];
}

- (NSFont *)demiFont {
    static NSMutableDictionary *demiFonts = nil;
    NSFont *font = [demiFonts objectForKey:self];
    if (font == nil) {
        font = self;
        NSFontManager *fm = [NSFontManager sharedFontManager];
        NSInteger weight = [fm weightOfFont:font];
        while (weight < 8) {
            NSFont *bolderFont = [fm convertWeight:YES ofFont:font];
            NSInteger bolderWeight = [fm weightOfFont:bolderFont];
            if (bolderWeight > 9 || bolderWeight == weight)
                break;
            font = bolderFont;
            weight = bolderWeight;
        }
        if (demiFonts == nil)
            demiFonts = [[NSMutableDictionary alloc] init];
        [demiFonts setObject:font forKey:self];
    }
    return font;
}

- (NSFont *)smallerFont {
    static NSMutableDictionary *smallerFonts = nil;
    NSFont *smallerFont = [smallerFonts objectForKey:self];
    if (smallerFont == nil) {
        smallerFont = [[NSFontManager sharedFontManager] convertFont:self toSize:[self pointSize] - 2.0];
        if (smallerFonts == nil)
            smallerFonts = [[NSMutableDictionary alloc] init];
        [smallerFonts setObject:smallerFont forKey:self];
    }
    return smallerFont;
}

@end
