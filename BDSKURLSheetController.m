//
//  BDSKURLSheetController.m
//  Bibdesk
//
//  Created by Christiaan Hofman on 8/17/09.
/*
 This software is Copyright (c) 2009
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

#import "BDSKURLSheetController.h"
#import "NSWindowController_BDSKExtensions.h"
#import "NSURL_BDSKExtensions.h"
#import "NSString_BDSKExtensions.h"
#import "BDSKTouchBarButtonGroup.h"
#import "BDSKBookmark.h"

#define BDSKTouchBarItemIdentifierButtons @"edu.ucsd.mmccrack.bibdesk.touchbar-item.buttons"

@implementation BDSKURLSheetController

@synthesize urlField, okButton, cancelButton;
@dynamic urlString, URL;

- (NSString *)windowNibName {
    return @"BDSKURLSheet";
}

- (NSString *)urlString {
    if (urlField == nil)
        [self window];
    return [urlField stringValue];
}

- (void)setUrlString:(NSString *)newUrlString {
    if (urlField == nil)
        [self window];
    [urlField setStringValue:newUrlString ?: @""];
}

- (NSURL *)URL {
    NSString *urlString = [self urlString];
    if ([NSString isEmptyString:urlString])
        return nil;
    NSURL *url = [NSURL URLWithStringByNormalizingPercentEscapes:urlString];
    if ([url scheme] == nil) {
        if ([urlString isAbsolutePath])
            url = [NSURL fileURLWithPath:urlString];
        else
            url = [NSURL URLWithStringByNormalizingPercentEscapes:[@"https://" stringByAppendingString:urlString]];
    }
    return url;
}

- (void)openBookmark:(id)sender {
    NSURL *url = [sender representedObject];
    if ([url isKindOfClass:[BDSKBookmark class]])
        url = [(BDSKBookmark *)url URL];
    [self setUrlString:[url absoluteString]];
}

#pragma mark Touch Bar

- (NSTouchBar *)makeTouchBar {
    NSTouchBar *touchBar = [[NSTouchBar alloc] init];
    [touchBar setDelegate:self];
    [touchBar setDefaultItemIdentifiers:@[NSTouchBarItemIdentifierFlexibleSpace, BDSKTouchBarItemIdentifierButtons, NSTouchBarItemIdentifierFixedSpaceLarge]];
    return touchBar;
}

- (NSTouchBarItem *)touchBar:(NSTouchBar *)aTouchBar makeItemForIdentifier:(NSString *)identifier {
    NSCustomTouchBarItem *item = nil;
    if ([identifier isEqualToString:BDSKTouchBarItemIdentifierButtons]) {
        item = [[NSCustomTouchBarItem alloc] initWithIdentifier:identifier];
        [(NSCustomTouchBarItem *)item setViewController:[[BDSKTouchBarButtonGroup alloc] initByReferencingButtons:@[okButton, cancelButton]]];
    }
    return item;
}
@end
