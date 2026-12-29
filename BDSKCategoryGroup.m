//
//  BDSKCategoryGroup.m
//  Bibdesk
//
//  Created by Christiaan Hofman on 10/21/06.
/*
 This software is Copyright (c) 2005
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

#import "BDSKCategoryGroup.h"
#import "BibItem.h"
#import "BibAuthor.h"
#import "BDSKTypeManager.h"
#import "BDSKStringConstants.h"
#import "NSString_BDSKExtensions.h"
#import "NSImage_BDSKExtensions.h"
#import "NSColor_BDSKExtensions.h"
#import <QuartzCore/QuartzCore.h>


@implementation BDSKCategoryGroup

@synthesize key;
@dynamic name, empty;

// designated initializer
- (instancetype)initWithName:(id)aName key:(NSString *)aKey {
    BOOL isString = [aName isKindOfClass:[NSString class]];
    self = [super initWithName:isString ? aName : @""];
    if (self) {
        if (isString == NO)
            name = [aName copy];
        key = [aKey copy];
    }
    return self;
}

// super's designated initializer
- (instancetype)initWithName:(NSString *)aName {
    self = nil;
    return self;
}

- (instancetype)initWithDictionary:(NSDictionary *)groupDict {
    id aName = [[groupDict objectForKey:@"group name"] stringByUnescapingGroupPlistEntities];
    NSString *aKey = [[groupDict objectForKey:@"key"] stringByUnescapingGroupPlistEntities];
    if ([aKey isPersonField])
        aName = [BibAuthor authorWithName:aName];
    self = [self initWithName:aName key:aKey];
    return self;
}

- (NSDictionary *)dictionaryValue {
    id aName = [self name];
    NSString *aKey = [[self key] stringByEscapingGroupPlistEntities];
    if ([aName isKindOfClass:[BibAuthor class]])
        aName = [aName originalName];
    aName = [aName stringByEscapingGroupPlistEntities];
    return [NSDictionary dictionaryWithObjectsAndKeys:aName, @"group name", aKey, @"key", nil];
}

- (instancetype)initWithCoder:(NSCoder *)decoder {
    self = [super initWithCoder:decoder];
    if (self) {
        key = [decoder decodeObjectOfClass:[NSString class] forKey:@"key"];
    }
    return self;
}

- (void)encodeWithCoder:(NSCoder *)coder {
    [super encodeWithCoder:coder];
    [coder encodeObject:key forKey:@"key"];
}

+ (BOOL)supportsSecureCoding { return YES; }

- (id)copyWithZone:(NSZone *)aZone {
	return [[[self class] alloc] initWithName:name key:key];
}

// name can change, but key doesn't change, and it's also required for equality
// but having a lot of groups with the same hash leads to problems in the outline view's internal hash table
- (NSUInteger)hash {
    return [key hash] + 31 * [[self name] hash];
}

- (BOOL)isEqual:(id)other {
	if (self == other)
		return YES;
	if (NO == [other isMemberOfClass:[self class]]) 
		return NO;
    if ([[self key] isEqualToString:[other key]] == NO && ([self key] != nil || [other key] != nil))
        return NO;
	return [[self name] isEqual:[(BDSKGroup *)other name]];
}

- (NSString *)description {
    return [NSString stringWithFormat:@"%@, key=\"%@\"", [super description], key];
}

- (BOOL)containsItem:(BibItem *)item {
	if ([[item owner] isEqual:[self document]] == NO)
        return NO;
    if (key == nil)
		return YES;
	return [[item groupsForField:key] containsObject:name];
}

// accessors

- (NSImage *)icon {
    static NSImage *icon = nil;
    if (icon == nil) {
        NSImage *smartFolderImage = [NSImage imageNamed:NSImageNameFolderSmart];
        CIFilter *hueAdjustFilter = [CIFilter filterWithName:@"CIHueAdjust"];
        CIFilter *colorControlsFilter = [CIFilter filterWithName:@"CIColorControls"];
        if (@available(macOS 11.0, *))
            [hueAdjustFilter setValue:@2.4 forKey:@"inputAngle"];
        else
            [hueAdjustFilter setValue:@2.7 forKey:@"inputAngle"];
        [colorControlsFilter setDefaults];
        [colorControlsFilter setValue:@1.5 forKey:@"inputSaturation"];
        [colorControlsFilter setValue:@0.3 forKey:@"inputBrightness"];
        icon = [[NSImage alloc] initSmallBitmapWithDrawingHandler:^(NSRect rect){
            CGImageRef cgImage = [smartFolderImage CGImageForProposedRect:&rect context:[NSGraphicsContext currentContext] hints:nil];
            CIImage *ciImage = [CIImage imageWithCGImage:cgImage];
            [hueAdjustFilter setValue:ciImage forKey:@"inputImage"];
            [colorControlsFilter setValue:[hueAdjustFilter valueForKey:@"outputImage"] forKey:@"inputImage"];
            ciImage = [colorControlsFilter valueForKey:@"outputImage"];
            [ciImage drawInRect:rect fromRect:NSRectFromCGRect([ciImage extent]) operation:NSCompositingOperationSourceOver fraction:1.0];
        }];
        [icon setAccessibilityDescription:NSLocalizedString(@"field group", @"Accessibility description")];
    }
    return icon;
}

- (void)setName:(id)newName {
    if (name != newName) {
        name = newName;
    }
}

- (BDSKGroupType)groupType { return BDSKCategoryGroupType; }

- (NSString *)displayName {
    if ([self displayAsColor])
        return [NSColor nameForFourByteString:name];
    else
        return [[self name] description];
}

- (BOOL)isNameEditable { return [self displayAsColor] == NO; }

- (BOOL)isEditable {
    return [key isPersonField];
}

- (BOOL)allowsRemoval {
    return [key isSingleValuedGroupField] == NO && [key isEqualToString:BDSKPubTypeString] == NO;
}

- (BOOL)isEmpty { return NO; }

- (BOOL)displayAsColor {
    return [key isEqualToString:BDSKColorLabelString] || [key isEqualToString:BDSKColorString];
}

@end

#pragma mark -

@implementation BDSKEmptyGroup

- (NSImage *)icon {
    static NSImage *icon = nil;
    if (icon == nil) {
        NSImage *genericIcon = [super icon];
        NSImage *questionMark = [[NSWorkspace sharedWorkspace] iconForFileType:NSFileTypeForHFSTypeCode(kQuestionMarkIcon)];
        icon = [[NSImage alloc] initSmallBitmapWithDrawingHandler:^(NSRect rect){
            [genericIcon drawInRect:rect fromRect:NSZeroRect operation:NSCompositingOperationCopy fraction:1.0];
            [questionMark drawInRect:NSMakeRect(6.0 * NSWidth(rect) / 32.0, 2.0 * NSHeight(rect) / 32.0, 20.0 * NSWidth(rect) / 32.0, 20.0 * NSHeight(rect) / 32.0) fromRect:NSZeroRect operation:NSCompositingOperationPlusDarker fraction:0.8];
        }];
        [icon setAccessibilityDescription:NSLocalizedString(@"field group", @"Accessibility description")];
    }
    return icon;
}

- (NSString *)displayName {
    return [NSString stringWithFormat:NSLocalizedString(@"Empty %@", @""), key];
}

- (BOOL)containsItem:(BibItem *)item {
	return [[item groupsForField:key] count] == 0;
}

- (BOOL)isNameEditable { return NO; }

- (BOOL)isEditable { return NO; }

- (BOOL)allowsRemoval { return NO; }

- (BOOL)isEmpty { return YES; }

- (BOOL)displayAsColor { return NO; }

@end
