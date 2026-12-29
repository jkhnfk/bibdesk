//
//  BDSKLastImportGroup.m
//  Bibdesk
//
//  Created by Christiaan Hofman on 11/30/09.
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

#import "BDSKLastImportGroup.h"
#import "BDSKGroup.h"
#import "BDSKStaticGroup.h"
#import "NSImage_BDSKExtensions.h"


@implementation BDSKLastImportGroup

static NSString *BDSKLastImportLocalizedString = nil;

+ (void)initialize{
    BDSKINITIALIZE;
    BDSKLastImportLocalizedString = [NSLocalizedString(@"Last Import", @"Group name for last import") copy];
}

- (instancetype)initWithLastImport:(NSArray *)array {
	self = [self initWithName:BDSKLastImportLocalizedString publications:array];
	return self;
}

- (NSImage *)icon {
	static NSImage *icon = nil;
    if (icon == nil) {
        icon = [[NSImage alloc] initSmallBitmapWithDrawingHandler:^(NSRect rect){
            [[NSImage imageNamed:NSImageNameFolderSmart] drawInRect:rect fromRect:NSZeroRect operation:NSCompositingOperationSourceOver fraction:1.0];
            [[NSImage imageNamed:@"importBadge"] drawInRect:rect fromRect:NSZeroRect operation:NSCompositingOperationSourceOver fraction:1.0];
        }];
        [icon setAccessibilityDescription:NSLocalizedString(@"last import group", @"Accessibility description")];
    }
    return icon;
}

- (void)setName:(NSString *)newName {}

- (BOOL)isNameEditable { return NO; }

- (BOOL)isEditable { return NO; }

- (BDSKGroupType)groupType { return BDSKLastImportGroupType; }

- (BOOL)isEquivalent:(id)other { return [self isEqual:other]; }

- (NSUInteger)equivalenceHash { return [self hash]; }

@end
