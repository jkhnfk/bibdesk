//
//  BDSKSharingBrowser.m
//  Bibdesk
//
//  Created by Christiaan Hofman on 4/2/06.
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

#import "BDSKSharingBrowser.h"
#import "NSString_BDSKExtensions.h"
#import "BDSKStringConstants.h"
#import "BibDocument_Groups.h"
#import "BDSKSharingClient.h"
#import "NSArray_BDSKExtensions.h"
#import "BDSKSharingServer.h"

#define BDSKEnableSharingWithSelfKey @"BDSKEnableSharingWithSelf"

static char BDSKSharingBrowserDefaultsObservationContext;

// Registered at http://www.dns-sd.org/ServiceTypes.html with TXT keys "txtvers" and "authenticate."
NSString * const BDSKNetServiceDomain = @"_bdsk._tcp.";

@implementation BDSKSharingBrowser

@synthesize sharingClients;
@dynamic browsing;

static BDSKSharingBrowser *sharedBrowser = nil;

// This is the minimal version for the server that we require
// If we introduce incompatible changes in future, bump this to avoid sharing breakage
+ (NSString *)requiredServerProtocolVersion { return @"0"; }

+ (BDSKSharingBrowser *)sharedBrowser{
    if(sharedBrowser == nil)
        sharedBrowser = [[BDSKSharingBrowser alloc] init];
    return sharedBrowser;
}

- (instancetype)init{
    BDSKPRECONDITION(sharedBrowser == nil);
    self = [super init];
    if (self) {
        sharingClients = nil;
        browser = nil;
        unresolvedNetServices = nil;
        undecidedNetServices = nil;
        [[NSUserDefaults standardUserDefaults] addObserver:self forKeyPath:BDSKShouldLookForSharedFilesKey options:0 context:&BDSKSharingBrowserDefaultsObservationContext];
    }
    return self;
}

#pragma mark Reading other data

- (BOOL)shouldAddService:(NSNetService *)aNetService
{
    NSData *TXTData = [aNetService TXTRecordData];
    NSString *version = nil;
    // check the version for compatibility; this is our own versioning system
    // version is [BDSKSharingServer supportedServerProtocolVersion] of the server
    if(TXTData)
        version = [[NSString alloc] initWithData:[[NSNetService dictionaryFromTXTRecordData:TXTData] objectForKey:BDSKTXTVersionKey] encoding:NSUTF8StringEncoding];
    return [version numericCompare:[BDSKSharingBrowser requiredServerProtocolVersion]] != NSOrderedAscending;
}

- (void)netServiceDidResolveAddress:(NSNetService *)aNetService
{    
    // we don't want it to message us again (the shared group will become the delegate)
    [aNetService setDelegate:nil];

    if([self shouldAddService:aNetService]){
        BDSKSharingClient *client = [[BDSKSharingClient alloc] initWithService:aNetService];
        [sharingClients addObject:client];
    }
    
    // remove from the list of unresolved services
    [unresolvedNetServices removeObject:aNetService];
    
    [[NSNotificationCenter defaultCenter] postNotificationName:BDSKSharingClientsChangedNotification object:self];
}

- (void)netService:(NSNetService *)aNetService didNotResolve:(NSDictionary *)errorDict
{
    // do we want to try again, or show the error message?
    [aNetService setDelegate:nil];
    [unresolvedNetServices removeObject:aNetService];
}

- (void)resolveService:(NSNetService *)aNetService {
    if ([undecidedNetServices containsObject:aNetService] == NO)
        // the service was removed in the meantime
        return;
    // In general, we want to ignore our own shared services, although this doesn't cause problems with the run loop anymore (since the DO servers have their own threads)  Since SystemConfiguration guarantees that we have a unique computer name, this should be safe.
    if ([[aNetService name] isEqualToString:[BDSKSharingServer currentSharingName]] && [[NSUserDefaults standardUserDefaults] boolForKey:BDSKEnableSharingWithSelfKey] == NO) {
        switch ([[BDSKSharingServer sharedServer] status]) {
            case BDSKSharingStatusOff:
            case BDSKSharingStatusStarting:
                // we're not sharing, so it can't be ours
                break;
            case BDSKSharingStatusPublishing:
            {
                // we may be sharing, but it may still find a name collision, so check again after a second
                dispatch_after(dispatch_time(DISPATCH_TIME_NOW, NSEC_PER_SEC), dispatch_get_main_queue(), ^{
                    [self resolveService:aNetService];
                });
                return;
            }
            case BDSKSharingStatusSharing:
                // yes, it's our own service, ignore
                [undecidedNetServices removeObject:aNetService];
                return;
        }
    }
    // set as delegate and resolve, so we can find out if this originated from the localhost or a remote machine
    // we can't access TXT records until the service is resolved (this is documented in CFNetService, not NSNetService)
    [aNetService setDelegate:self];
    [aNetService resolveWithTimeout:5.0];
    [undecidedNetServices removeObject:aNetService];
    [unresolvedNetServices addObject:aNetService];
}

- (void)netServiceBrowser:(NSNetServiceBrowser *)aNetServiceBrowser didFindService:(NSNetService *)aNetService moreComing:(BOOL)moreComing 
{
    [undecidedNetServices addObject:aNetService];
    [self resolveService:aNetService];
}

- (void)netServiceBrowser:(NSNetServiceBrowser *)aNetServiceBrowser didRemoveService:(NSNetService *)aNetService moreComing:(BOOL)moreComing
{
    if([undecidedNetServices containsObject:aNetService]){
        [undecidedNetServices removeObject:aNetService];
    }else if([unresolvedNetServices containsObject:aNetService]){
        [aNetService setDelegate:nil];
        [unresolvedNetServices removeObject:aNetService];
    }else{
        NSString *name = [aNetService name];
        
        // find the client we should remove
        for (BDSKSharingClient *client in sharingClients) {
            if ([[client name] isEqualToString:name]) {
                [client terminate];
                [sharingClients removeObject:client];
                [[NSNotificationCenter defaultCenter] postNotificationName:BDSKSharingClientsChangedNotification object:self];
                return;
            }
        }
    }
}

- (BOOL)isBrowsing;
{
    return sharingClients != nil;
}

- (void)handleApplicationWillTerminate:(NSNotification *)note;
{
    [self disableSharedBrowsing];
}

- (void)enableSharedBrowsing;
{
    // only restart when there's a document to display the shared groups, the next document that's opened will otherwise call again if necessary
    if([self isBrowsing] == NO && [[NSApp orderedDocuments] count] > 0){
        sharingClients = [[NSMutableSet alloc] initWithCapacity:5];
        browser = [[NSNetServiceBrowser alloc] init];
        [browser setDelegate:self];
        [browser searchForServicesOfType:BDSKNetServiceDomain inDomain:@""];    
        unresolvedNetServices = [[NSMutableArray alloc] initWithCapacity:5];
        undecidedNetServices = [[NSMutableSet alloc] initWithCapacity:1];
        
        NSNotificationCenter *nc = [NSNotificationCenter defaultCenter];
        [nc postNotificationName:BDSKSharingClientsChangedNotification object:self];
        [nc addObserver:self selector:@selector(handleApplicationWillTerminate:) name:NSApplicationWillTerminateNotification object:nil];
    }
}

- (void)disableSharedBrowsing;
{
    if([self isBrowsing]){
        [sharingClients makeObjectsPerformSelector:@selector(terminate)];
        sharingClients = nil;
        
        browser = nil;
        
        [unresolvedNetServices setValue:nil forKey:@"delegate"];
        unresolvedNetServices = nil;
        
        if ([undecidedNetServices count])
            [[self class] cancelPreviousPerformRequestsWithTarget:self];
        undecidedNetServices = nil;
        
        NSNotificationCenter *nc = [NSNotificationCenter defaultCenter];
        [nc postNotificationName:BDSKSharingClientsChangedNotification object:self];
        [nc removeObserver:self name:NSApplicationWillTerminateNotification object:nil];
    }
}

- (void)restartSharedBrowsingIfNeeded;
{
    if([[NSUserDefaults standardUserDefaults] boolForKey:BDSKShouldLookForSharedFilesKey]){
        [self disableSharedBrowsing];
        [self enableSharedBrowsing];
    }
}

- (void)observeValueForKeyPath:(NSString *)keyPath ofObject:(id)object change:(NSDictionary *)change context:(void *)context {
    if (context == &BDSKSharingBrowserDefaultsObservationContext) {
        if ([[NSUserDefaults standardUserDefaults] boolForKey:BDSKShouldLookForSharedFilesKey])
            [self enableSharedBrowsing];
        else
            [self disableSharedBrowsing];
    } else {
        [super observeValueForKeyPath:keyPath ofObject:object change:change context:context];
    }
}

@end
