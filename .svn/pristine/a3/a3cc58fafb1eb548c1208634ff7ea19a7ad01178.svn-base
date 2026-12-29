//
//  BDSKAuthenticationController.m
//  BibDesk
//
//  Created by Christiaan Hofman on 09/07/2019.
/*
 This software is Copyright (c) 2019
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

#import "BDSKAuthenticationController.h"
#import "NSString_BDSKExtensions.h"
#import "NSWindowController_BDSKExtensions.h"


@implementation BDSKAuthenticationController

@synthesize mainLabelField, smallLabelField, separateRealmLabelField, passwordField, userField, rememberButton;

- (NSString *)windowNibName { return @"AuthenticationPanel"; }

- (void)adjustSizeOfTextField:(NSTextField *)textField {
    NSRect windowFrame = [[self window] frame];
    NSRect frame = [textField frame];
    NSSize bestSize = [[textField cell] cellSizeForBounds:NSMakeRect(0.0, 0.0, NSWidth(frame), 10000.0)];
    float heightDelta = bestSize.height - NSHeight(frame);
    frame.size.height += heightDelta;
    frame.origin.y -= heightDelta;
    [textField setFrame:frame];
    windowFrame.size.height += heightDelta;
    [[self window] setFrame:windowFrame display:NO];
}

- (void)setUpForChallenge:(NSURLAuthenticationChallenge *)challenge {
    NSWindow *window = [self window];
    NSURLProtectionSpace *space = [challenge protectionSpace];
    NSString *host = [space host];
    NSString *realm = [space realm] ?: @"";
    BOOL realmNameIsSimple = [realm rangeOfCharacterFromSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]].location == NSNotFound;
    NSString *message;
    
    if ([space port] != 0)
        host = [host stringByAppendingFormat:@":%ld", (long)[space port]];
    
    if ([challenge previousFailureCount] == 0) {
        if ([space isProxy])
            message = [NSString stringWithFormat:NSLocalizedString(@"To view this page, you must log in to the %@ proxy server %@.", "prompt string in authentication panel"), [space proxyType], host];
        else if (realmNameIsSimple)
            message = [NSString stringWithFormat:NSLocalizedString(@"To view this page, you must log in to area \"%@\" on %@.", @"prompt string in authentication panel"), realm, host];
        else
            message = [NSString stringWithFormat:NSLocalizedString(@"To view this page, you must log in to this area on %@:", @"prompt string in authentication panel"), host];
    } else {
        if ([space isProxy])
            message = [NSString stringWithFormat:NSLocalizedString(@"The user name or password you entered for the %@ proxy server %@ was incorrect. Make sure you’re entering them correctly, and then try again.", @"prompt string in authentication panel"), [space proxyType], host];
        else if (realmNameIsSimple)
            message = [NSString stringWithFormat:NSLocalizedString(@"The user name or password you entered for area \"%@\" on %@ was incorrect. Make sure you’re entering them correctly, and then try again.", @"prompt string in authentication panel"), realm, host];
        else
            message = [NSString stringWithFormat:NSLocalizedString(@"The user name or password you entered for this area on %@ was incorrect. Make sure you’re entering them correctly, and then try again.", @"prompt string in authentication panel"), host];
    }
    
    if ([space isProxy] == NO && realmNameIsSimple == NO) {
        [separateRealmLabelField setHidden:NO];
        [separateRealmLabelField setStringValue:realm];
        [separateRealmLabelField setAutoresizingMask:NSViewMinYMargin | NSViewWidthSizable];
        [self adjustSizeOfTextField:separateRealmLabelField];
        [separateRealmLabelField setAutoresizingMask:NSViewMaxYMargin | NSViewWidthSizable];
    } else {
        // In the proxy or "simple" realm name case, we need to hide the 'separateRealmLabel'
        // and move the rest of the contents up appropriately to fill the space.
        NSRect mainLabelFrame = [mainLabelField frame];
        NSRect realmFrame = [separateRealmLabelField frame];
        NSRect smallLabelFrame = [smallLabelField frame];
        
        // Find the distance between the 'smallLabel' and the label above it, initially the 'separateRealmLabel'.
        // Then, find the current distance between 'smallLabel' and 'mainLabel'.  The difference between
        // these two is how much shorter the panel needs to be after hiding the 'separateRealmLabel'.
        CGFloat smallLabelMargin = NSMinY(realmFrame) - NSMaxY(smallLabelFrame);
        CGFloat smallLabelToMainLabel = NSMinY(mainLabelFrame) - NSMaxY(smallLabelFrame);
        CGFloat deltaMargin = smallLabelToMainLabel - smallLabelMargin;
        
        [separateRealmLabelField setHidden:YES];
        NSRect windowFrame = [[self window] frame];
        windowFrame.size.height -= deltaMargin;
        [[self window] setFrame:windowFrame display:NO];
    }
    
    [mainLabelField setStringValue:message];
    [self adjustSizeOfTextField:mainLabelField];
    
    if ([space receivesCredentialSecurely] || [[space protocol] isCaseInsensitiveEqual:@"https"])
        [smallLabelField setStringValue:
         NSLocalizedString(@"Your login information will be sent securely.", @"message in authentication panel")];
    else
        [smallLabelField setStringValue:
         NSLocalizedString(@"Your password will be sent unencrypted.", @"message in authentication panel")];
    
    if ([[challenge proposedCredential] user] != nil) {
        [userField setStringValue:[[challenge proposedCredential] user]];
        [window setInitialFirstResponder:passwordField];
    } else {
        [userField setStringValue:@""];
        [window setInitialFirstResponder:userField];
    }
}

- (NSURLCredential *)credential {
    return [NSURLCredential credentialWithUser:[userField stringValue] ?: @"" password:[passwordField stringValue] ?: @"" persistence:([rememberButton state] == NSControlStateValueOn) ? NSURLCredentialPersistencePermanent : NSURLCredentialPersistenceForSession];
}

- (void)runAuthentication:(NSURLAuthenticationChallenge *)challenge window:(NSWindow *)window completionHandler:(void (^)(NSURLSessionAuthChallengeDisposition disposition, NSURLCredential *credential))completionHandler {
    [self setUpForChallenge:challenge];
    
    if (window) {
        usingSheet = YES;
        [self beginSheetModalForWindow:window completionHandler:^(NSModalResponse result){
            if (result == NSModalResponseOK)
                completionHandler(NSURLSessionAuthChallengeUseCredential, [self credential]);
            else
                completionHandler(NSURLSessionAuthChallengePerformDefaultHandling, nil);
        }];
    } else {
        usingSheet = NO;
        if ([NSApp runModalForWindow:[self window]] == NSModalResponseOK)
            completionHandler(NSURLSessionAuthChallengeUseCredential, [self credential]);
        else
            completionHandler(NSURLSessionAuthChallengePerformDefaultHandling, nil);
    }
}

- (IBAction)dismiss:(id)sender {
    if (usingSheet) {
        [super dismiss:sender];
    } else {
        [NSApp stopModalWithCode:[sender tag]];
        [[self window] orderOut:self];
    }
}

@end

@implementation BDSKNonBlockingPanel

- (BOOL)_blocksActionWhenModal:(SEL)theAction
{
    // This override of a private AppKit method allows the user to quit when a login dialog
    // is onscreen, which is nice in general but in particular prevents pathological cases
    // like 3744583 from requiring a Force Quit.
    //
    // It would be nice to allow closing the individual window as well as quitting the app when
    // a login sheet is up, but this _blocksActionWhenModal: mechanism doesn't support that.
    // This override matches those in NSOpenPanel and NSToolbarConfigPanel.
    if (theAction == @selector(terminate:)) {
        return NO;
    }
    return YES;
}

@end
