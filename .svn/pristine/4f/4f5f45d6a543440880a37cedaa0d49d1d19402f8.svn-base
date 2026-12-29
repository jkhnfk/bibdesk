//
//  BDSKSharedGroup.m
//  Bibdesk
//
//  Created by Adam Maxwell on 04/03/06.
/*
 This software is Copyright (c) 2006
 Adam Maxwell. All rights reserved.
 
 Redistribution and use in source and binary forms, with or without
 modification, are permitted provided that the following conditions
 are met:
 
 - Redistributions of source code must retain the above copyright
 notice, this list of conditions and the following disclaimer.
 
 - Redistributions in binary form must reproduce the above copyright
 notice, this list of conditions and the following disclaimer in
 the documentation and/or other materials provided with the
 distribution.
 
 - Neither the name of Adam Maxwell nor the names of any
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

#import "BDSKSharedGroup.h"
#import "BDSKSharingClient.h"
#import "NSArray_BDSKExtensions.h"
#import "NSImage_BDSKExtensions.h"
#import "BDSKPublicationsArray.h"
#import "BDSKMacroResolver.h"
#import "BibItem.h"
#import "NSPointerFunctions_BDSKExtensions.h"
#import "BDSKComplexString.h"

@implementation BDSKSharedGroup

@synthesize client;
@dynamic needsUpdate;

#pragma mark Class methods

// Cached icons

+ (NSImage *)icon {
    static NSImage *icon = nil;
    if (icon == nil) {
        NSImage *image = [NSImage imageNamed:NSImageNameBonjour];
        icon = [[NSImage alloc] initSmallBitmapWithDrawingHandler:^(NSRect rect){
            [image drawInRect:rect fromRect:NSZeroRect operation:NSCompositingOperationCopy fraction:1.0];
        }];
        [icon setAccessibilityDescription:NSLocalizedString(@"shared group", @"Accessibility description")];
    }
    return icon;
}

+ (NSImage *)lockedIcon {
    static NSImage *lockedIcon = nil;
    if (lockedIcon == nil) {
        NSImage *image = [NSImage imageNamed:NSImageNameBonjour];
        NSImage *badge = [NSImage imageNamed:@"lockedBadge"];
        lockedIcon = [[NSImage alloc] initSmallBitmapWithDrawingHandler:^(NSRect rect){
            [image drawInRect:rect fromRect:NSZeroRect operation:NSCompositingOperationCopy fraction:1.0];
            [badge drawInRect:NSMakeRect(0.5 * NSWidth(rect), 0.0, 0.5 * NSWidth(rect), 0.5 * NSHeight(rect)) fromRect:NSZeroRect operation:NSCompositingOperationSourceOver fraction:1.0];
        }];
        [lockedIcon setAccessibilityDescription:NSLocalizedString(@"shared group", @"Accessibility description")];
    }
    return lockedIcon;
}

+ (NSImage *)unlockedIcon {
    static NSImage *unlockedIcon = nil;
    if (unlockedIcon == nil) {
        NSImage *image = [NSImage imageNamed:NSImageNameBonjour];
        NSImage *badge = [NSImage imageNamed:@"unlockedBadge"];
        unlockedIcon = [[NSImage alloc] initSmallBitmapWithDrawingHandler:^(NSRect rect){
            [image drawInRect:rect fromRect:NSZeroRect operation:NSCompositingOperationCopy fraction:1.0];
            [badge drawInRect:NSMakeRect(0.5 * NSWidth(rect), 0.0, 0.5 * NSWidth(rect), 0.5 * NSHeight(rect)) fromRect:NSZeroRect operation:NSCompositingOperationSourceOver fraction:1.0];
        }];
        [unlockedIcon setAccessibilityDescription:NSLocalizedString(@"shared group", @"Accessibility description")];
    }
    return unlockedIcon;
}

#pragma mark Init and dealloc

// old designated initializer
- (instancetype)initWithName:(NSString *)aName;
{
    self = nil;
    return self;
}

// designated initializer
- (instancetype)initWithClient:(BDSKSharingClient *)aClient;
{
    NSParameterAssert(aClient != nil);
    self = [super initWithName:[aClient name]];
    if (self) {

        client = aClient;
        
        [self handleClientUpdatedNotification:nil];
        
        [[NSNotificationCenter defaultCenter] addObserver:self
               selector:@selector(handleClientUpdatedNotification:)
	               name:BDSKSharingClientUpdatedNotification
                 object:client];
    }
    
    return self;
}

- (id)copyWithZone:(NSZone *)aZone {
	return [(BDSKSharedGroup *)[[self class] alloc] initWithClient:client];
}

// Logging

- (NSString *)description;
{
    return [NSString stringWithFormat:@"<%@ %p>: {\n\tneeds update: %@\n\tname: %@\n }", [self class], self, ([self needsUpdate] ? @"yes" : @"no"), name];
}

- (BOOL)shouldRetrievePublications {
    return [self isRetrieving] == NO && ([self needsUpdate] || (publications == nil && [client failedDownload] == NO));
}

- (void)retrievePublications {
    [client retrievePublications];
    // redraw, and start spinner
    dispatch_async(dispatch_get_main_queue(), ^{ [self notifyUpdate]; });
}

// BDSKGroup overrides

- (NSImage *)icon {
    if ([client needsAuthentication] == NO)
        return [[self class] icon];
    else if ([self publications] == nil || [client authenticationFailed])
        return [[self class] lockedIcon];
    else
        return [[self class] unlockedIcon];
}

- (BOOL)isRetrieving { return [client isRetrieving]; }

- (BOOL)failedDownload { return [client failedDownload]; }

- (BOOL)needsUpdate { return [client needsUpdate]; }

- (BDSKGroupType)groupType { return BDSKSharedGroupType; }

- (NSString *)errorMessage { return [client errorMessage]; }

#pragma mark notification handlers

- (void)handleClientUpdatedNotification:(NSNotification *)notification {
    [self willChangeValueForKey:@"icon"];
    
    NSData *pubsArchive = [client archivedPublications];
    NSData *macrosArchive = [client archivedMacros];
    NSArray *pubs = nil;
    NSMapTable *macros = nil;
    
    if (pubsArchive) {
        BDSKKeyedUnarchiver *unarchiver = [[BDSKKeyedUnarchiver alloc] initForReadingFromData:pubsArchive error:NULL];
        [unarchiver setMacroResolverForComplexString:[self macroResolver]];
        @try{ pubs = [unarchiver decodeObjectOfClasses:[NSSet setWithObjects:[NSArray class], [BibItem class], nil] forKey:NSKeyedArchiveRootObjectKey]; }
        @catch(id e) {}
        [unarchiver finishDecoding];
    }
    if (macrosArchive) {
        BDSKKeyedUnarchiver *unarchiver = [[BDSKKeyedUnarchiver alloc] initForReadingFromData:pubsArchive error:NULL];
        [unarchiver setMacroResolverForComplexString:[self macroResolver]];
        NSDictionary *dict = nil;
        @try{ dict = [unarchiver decodeObjectOfClasses:[NSSet setWithObjects:[NSDictionary class], [NSString class], nil] forKey:NSKeyedArchiveRootObjectKey]; }
        @catch(id e) {}
        [unarchiver finishDecoding];
        if (dict) {
            macros = [[NSMapTable alloc] initWithKeyPointerFunctions:[NSPointerFunctions caseInsensitiveStringPointerFunctions] valuePointerFunctions:[NSPointerFunctions strongObjectPointerFunctions] capacity:0];
            [dict enumerateKeysAndObjectsUsingBlock:^(NSString *key, NSString *value, BOOL *stop){
                [macros setObject:[dict objectForKey:key] forKey:key];
            }];
        }
    }
    
    [[self macroResolver] setMacroDefinitions:macros];
    [self setPublications:pubs];
    
    [self didChangeValueForKey:@"icon"];
}

@end
