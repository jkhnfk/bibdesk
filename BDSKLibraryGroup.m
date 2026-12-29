//
//  BDSKLibraryGroup.m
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

#import "BDSKLibraryGroup.h"
#import "NSImage_BDSKExtensions.h"
#import "BibItem.h"
#import "BibDocument.h"
#import "BDSKPublicationsArray.h"


@implementation BDSKLibraryGroup

- (instancetype)init {
	return [self initWithName:NSLocalizedString(@"Library", @"Group name for library")];
}

- (NSImage *)icon {
    static NSImage *icon = nil;
    if (icon == nil) {
        NSImage *image = [NSImage imageNamed:@"libraryGroup"];
        icon = [[NSImage alloc] initSmallBitmapWithDrawingHandler:^(NSRect rect){
            [image drawInRect:rect fromRect:NSZeroRect operation:NSCompositingOperationCopy fraction:1.0];
        }];
        [icon setAccessibilityDescription:NSLocalizedString(@"library group", @"Accessibility description")];
    }
    return icon;
}

- (BOOL)containsItem:(BibItem *)item {
    return [[item owner] isEqual:[self document]];
}

- (BDSKGroupType)groupType { return BDSKLibraryGroupType; }

- (BOOL)allowsRemoval { return YES; }

- (NSArray *)publications {
    return [[self document] publications];
}

@end
