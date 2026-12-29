//
//  BDSKTemplateMenuController.m
//  BibDesk
//
//  Created by Christiaan Hofman on 18/04/2026.
/*
 This software is Copyright (c) 2026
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

#import "BDSKTemplateMenuController.h"
#import "BDSKTemplate.h"
#import "BDSKStringConstants.h"
#import "BibDocument.h"
#import "BibDocument_Actions.h"
#import "BDSKDocumentPreviewController.h"

@implementation BDSKTemplateMenuController

static BDSKTemplateMenuController *sharedController = nil;

+ (BDSKTemplateMenuController *)sharedController {
    if (nil == sharedController)
        (void)[[self alloc] init];
    return sharedController;
}

+ (id)allocWithZone:(NSZone *)zone {
    return sharedController ?: [super allocWithZone:zone];
}

- (void)handleTemplatesChanged:(NSNotification *)notification {
    [updatedMenus removeAllObjects];
}

- (instancetype)init {
    if (sharedController == nil) {
        self = [super init];
        if (self) {
            updatedMenus = [NSHashTable weakObjectsHashTable];
            [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(handleTemplatesChanged:) name:BDSKExportTemplatesChangedNotification object:nil];
        }
        sharedController = self;
    } else if (self != sharedController) {
        BDSKASSERT_NOT_REACHED("shouldn't be able to create multiple instances");
        self = sharedController;
    }
    return self;
}

- (instancetype)initWithCoder:(NSCoder *)coder {
    self = nil;
    return nil;
}

- (void)encodeWithCoder:(NSCoder *)coder {}

- (id)copyWithZone:(NSZone *)zone{ return self; }

- (void)menuNeedsUpdate:(NSMenu *)menu {
    if ([updatedMenus containsObject:menu])
        return;
    
    SEL action = [[menu itemAtIndex:0] action];
    id target = [[menu itemAtIndex:0] target];
    BOOL isCopyAs = action == @selector(copyAsAction:);
    NSArray *styles = isCopyAs ? [BDSKTemplate allStyleNames] : [BDSKTemplate allStyleNamesForFormat:(BDSKTemplateFormatRichText | BDSKTemplateFormatPlainHTML)];
    NSInteger i = [menu numberOfItems];
    while (i--) {
        if ([[menu itemAtIndex:i] isSeparatorItem])
            break;
        [menu removeItemAtIndex:i];
    }
    
    [styles enumerateObjectsUsingBlock:^(NSString *style, NSUInteger idx, BOOL *stop){
        NSMenuItem *item = [menu addItemWithTitle:style action:action keyEquivalent:@""];
        [item setTarget:target];
        [item setTag:isCopyAs ? BDSKDragCopyTemplate + idx : BDSKPreviewDisplayText];
        [item setRepresentedObject:style];
    }];
    
    if ([menu numberOfItems] == 0) {
        NSMenuItem *item = [menu addItemWithTitle:@"" action:action keyEquivalent:@""];
        [item setTarget:target];
        [item setHidden:YES];
    }
    
    [updatedMenus addObject:menu];
}

@end
