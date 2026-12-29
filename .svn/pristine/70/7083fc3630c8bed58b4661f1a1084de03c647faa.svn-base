//
//  BibPref_Sharing.m
//  BibDesk
//
//  Created by Adam Maxwell on Fri Mar 31 2006.
//  Copyright (c) 2006 Adam R. Maxwell. All rights reserved.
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

#import "BibPref_Sharing.h"
#import "BDSKStringConstants.h"
#import "BDSKSharingBrowser.h"
#import "BDSKSharingServer.h"
#import "BDSKPasswordController.h"

static char BDSKSharingServerObservationContext;

@interface BibPref_Sharing ()
- (void)handleComputerNameChanged:(NSNotification *)aNotification;
- (void)updateSharingUI;
@end


@implementation BibPref_Sharing

@synthesize enableBrowsingButton, enableSharingButton, usePasswordButton, passwordField, sharedNameField, statusField, usedNameField, statusImageView;
@dynamic password;

- (void)viewDidLoad {
    [super viewDidLoad];
    
    [self handleComputerNameChanged:nil];
    [self updateSharingUI];
    
    [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(handleComputerNameChanged:) name:BDSKComputerNameChangedNotification object:nil];
    
    [self addObserverForUserDefaultsKey:BDSKShouldShareFilesKey];
    
    [[BDSKSharingServer sharedServer] addObserver:self forKeyPath:@"status" options:0 context:&BDSKSharingServerObservationContext];
    [[BDSKSharingServer sharedServer] addObserver:self forKeyPath:@"numberOfConnections" options:0 context:&BDSKSharingServerObservationContext];
}

- (NSString *)password {
    // avoid accessing the keychain before it will be displayed to the user
    if (didDisplay == NO)
        return @"";
    NSString *password = [BDSKPasswordController passwordForKeychainService:BDSKServiceNameForKeychain account:nil name:nil];
    return password ?: @"";
}

- (void)setPassword:(NSString *)password {
    if ([BDSKPasswordController addOrModifyPassword:password ?: @"" forKeychainService:BDSKServiceNameForKeychain account:nil name:nil])
        [[NSNotificationCenter defaultCenter] postNotificationName:BDSKSharingPasswordChangedNotification object:nil];
}

- (void)willShow {
    if (didDisplay == NO) {
        [self willChangeValueForKey:@"password"];
        didDisplay = YES;
        [self didChangeValueForKey:@"password"];
    }
}

- (void)defaultsDidRevert {
    // always clear the password, as that's not set in our prefs, and always send the notifications
    [self setPassword:@""];
    // reset UI, but only if we loaded the nib
    if ([self isViewLoaded]) {
        [passwordField setStringValue:@""];
        [self updateSharingUI];
    }
}

- (void)updateSharingUI {
    BDSKSharingServer *server = [BDSKSharingServer sharedServer];
    NSString *statusMessage = nil;
    NSString *sharingName = nil;
    NSString *imageName = nil;
    if ([sud boolForKey:BDSKShouldShareFilesKey] == NO) {
        statusMessage = NSLocalizedString(@"Off", @"Bonjour sharing is off status message");
        imageName = NSImageNameStatusUnavailable;
    } else if ([server status] == BDSKSharingStatusOff) {
        statusMessage = NSLocalizedString(@"Standby", @"Bonjour sharing is standby status message");
        imageName = NSImageNameStatusPartiallyAvailable;
    } else if ([server status] < BDSKSharingStatusSharing) {
        statusMessage = NSLocalizedString(@"Starting", @"Bonjour sharing is starting up status message");
        imageName = NSImageNameStatusPartiallyAvailable;
    } else {
        NSUInteger number = [server numberOfConnections];
        if (number == 1)
            statusMessage = NSLocalizedString(@"On, 1 user connected", @"Bonjour sharing is on status message, single connection");
        else
            statusMessage = [NSString stringWithFormat:NSLocalizedString(@"On, %lu users connected", @"Bonjour sharing is on status message, zero or multiple connections"), (unsigned long)number];
        imageName = NSImageNameStatusAvailable;
        sharingName = [server sharingName];
    }
    [statusField setStringValue:statusMessage];
    [statusImageView setImage:[NSImage imageNamed:imageName]];
    [usedNameField setStringValue:sharingName ?: @""];
}

- (void)handleComputerNameChanged:(NSNotification *)aNotification {
    [[sharedNameField cell] setPlaceholderString:[BDSKSharingServer defaultSharingName]];
}

- (void)observeValueForUserDefaultsKey:(NSString *)key {
    [self updateSharingUI];
}

- (void)observeValueForKeyPath:(NSString *)keyPath ofObject:(id)object change:(NSDictionary<NSKeyValueChangeKey,id> *)change context:(void *)context {
    if (context == &BDSKSharingServerObservationContext) {
        if ([NSThread isMainThread])
            [self updateSharingUI];
        else
            dispatch_async(dispatch_get_main_queue(), ^{ [self updateSharingUI]; });
    } else {
        [super observeValueForKeyPath:keyPath ofObject:object change:change context:context];
    }
}

@end
