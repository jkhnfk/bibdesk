//
//  BDSKSharingClient.m
//  Bibdesk
//
//  Created by Christiaan Hofman on 2/4/08.
/*
 This software is Copyright (c) 2008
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

#import "BDSKSharingClient.h"
#import "BDSKAsyncObject.h"
#import "BDSKSharingServer.h"
#import "BDSKPasswordController.h"
#import "NSData_BDSKExtensions.h"
#import "NSString_BDSKExtensions.h"
#import "BDSKStringConstants.h"

static NSString * const BDSKClientServiceNameForKeychain = @"BibDesk Sharing Access";

// private class for async object. We have it as a separate object so we don't get a retain loop, we remove it from the thread runloop in the client's dealloc
#pragma clang diagnostic push
#pragma clang diagnostic ignored "-Wdeprecated-declarations"
@interface BDSKAsyncSharingClient : BDSKAsyncObject <NSConnectionDelegate> {
#pragma clang diagnostic pop
    NSNetService *service;          // service with information about the remote server (BDSKSharingServer)
    __weak BDSKSharingClient *client;      // the owner of the async client (BDSKSharingClient)
    id remoteServer;                // proxy for the remote sharing server to which we connect
    BOOL needsAuthentication;
    BOOL legacyServer;
    _Atomic(BOOL) authenticationFailed;
    _Atomic(BOOL) canceledAuthentication;
    _Atomic(BOOL) failedDownload;
    NSString *uniqueIdentifier;     // used by the remote server
    NSString *errorMessage;
}

- (instancetype)initWithClient:(BDSKSharingClient *)aClient service:(NSNetService *)aService NS_DESIGNATED_INITIALIZER;
- (instancetype)init NS_UNAVAILABLE;

@property (readonly) BOOL needsAuthentication;
@property (readonly) BOOL authenticationFailed;
@property (readonly) BOOL failedDownload;
@property (copy) NSString *errorMessage;

- (void)retrievePublications;

@end

#pragma mark -

@interface BDSKSharingClient ()

@property (nonatomic, getter=isRetrieving) BOOL retrieving;

@property (nonatomic, strong) NSData *archivedPublications;
@property (nonatomic, strong) NSData *archivedMacros;

@end

#pragma mark -

@implementation BDSKSharingClient

@synthesize needsUpdate, retrieving, archivedPublications, archivedMacros, name;
@dynamic failedDownload, needsAuthentication, authenticationFailed, errorMessage;

#pragma mark Init and dealloc

- (instancetype)initWithService:(NSNetService *)aService {
    NSParameterAssert(aService != nil);
    if(self = [super init]){
        name = [[aService name] copy];
        archivedPublications = nil;
        archivedMacros = nil;
        needsUpdate = YES;
        retrieving = NO;
        asyncClient = [[BDSKAsyncSharingClient alloc] initWithClient:self service:aService];
    }
    return self;
}

- (void)dealloc {
    if (asyncClient)
        BDSKENSURE_MAIN_THREAD( [self terminate]; );
}

- (NSString *)description {
    return [NSString stringWithFormat:@"<%@ %p>: {\n\tneeds update: %@\n\tname: %@\n }", [self class], self, (needsUpdate ? @"yes" : @"no"), name];
}

- (void)terminate {
    [asyncClient stop];
    asyncClient = nil;
}

- (void)retrievePublications {
    [self setRetrieving:YES];
    [asyncClient performSelectorOnLocalThread:@selector(retrievePublications) withObject:nil];
}

- (void)setArchivedPublicationsAndMacros:(NSDictionary *)dictionary {
    [self setArchivedPublications:[dictionary objectForKey:BDSKSharedArchivedDataKey]];
    [self setArchivedMacros:[dictionary objectForKey:BDSKSharedArchivedMacroDataKey]];
    
    [self setNeedsUpdate:NO];
    
    // we need to do this after setting the archivedPublications but before sending the notification
    [self setRetrieving:NO];
    
    [[NSNotificationCenter defaultCenter] postNotificationName:BDSKSharingClientUpdatedNotification object:self];
}

- (BOOL)failedDownload {
    return [asyncClient failedDownload];
}

- (BOOL)needsAuthentication {
    return [asyncClient needsAuthentication];
}

- (BOOL)authenticationFailed {
    return [asyncClient authenticationFailed];
}

- (NSString *)errorMessage {
    return [asyncClient errorMessage];
}

@end

#pragma mark -

@implementation BDSKAsyncSharingClient

@synthesize errorMessage, needsAuthentication;
@dynamic authenticationFailed, failedDownload;

// If we introduce incompatible changes in future, bump this to avoid sharing breakage
// Note we should always support -invalidate, as this can be called when we're not accepted
+ (NSString *)supportedClientProtocolVersion { return @"1"; }

- (instancetype)initWithClient:(BDSKSharingClient *)aClient service:(NSNetService *)aService;
{
    self = [super init];
    if (self) {
        client = aClient; // don't retain since it retains us
        
        service = aService;
        
        // set up flags
        authenticationFailed = NO;
        canceledAuthentication = NO;
        failedDownload = NO;
         
        // set up the authentication flag
        NSData *TXTData = [service TXTRecordData];
        if(TXTData){
            NSDictionary *dict = [NSNetService dictionaryFromTXTRecordData:TXTData];
            needsAuthentication = [[[NSString alloc] initWithData:[dict objectForKey:BDSKTXTAuthenticateKey] encoding:NSUTF8StringEncoding] boolValue];
            legacyServer = [[dict objectForKey:BDSKTXTVersionKey] isEqual:[@"0" dataUsingEncoding:NSUTF8StringEncoding]];
        }else{
            needsAuthentication = NO;
            legacyServer = NO;
        }
        
        // test this to see if we've registered with the remote host
        uniqueIdentifier = nil;
        
        errorMessage = nil;
        
        [self start];
    }
    return self;
}

#pragma mark Accessors

- (BOOL)authenticationFailed {
    return atomic_load(&authenticationFailed) == YES || atomic_load(&canceledAuthentication) == YES;
}

- (BOOL)failedDownload { 
    return atomic_load(&failedDownload) == YES;
}

#pragma mark Authentication

- (NSString *)passwordFromPanel;
{
    if ([NSThread isMainThread] == NO) {
        __block NSString *password = nil;
        dispatch_sync(dispatch_get_main_queue(), ^{ password = [self passwordFromPanel]; });
        return password;
    }
    NSAssert([NSThread isMainThread] == 1, @"password controller must be run from the main thread");
    return [BDSKPasswordController passwordFromPanelWithMessage:[NSString stringWithFormat:NSLocalizedString(@"Enter password for %@", @"Prompt for Password dialog"), [service name]]];
}

- (void)runAuthenticationFailedAlert;
{
    dispatch_sync(dispatch_get_main_queue(), ^{
        NSAlert *alert = [[NSAlert alloc] init];
        [alert setMessageText:NSLocalizedString(@"Authentication Failed", @"Message in alert dialog when authentication failed")];
        [alert setInformativeText:[NSString stringWithFormat:NSLocalizedString(@"Incorrect password for BibDesk Sharing on server %@.  Reselect to try again.", @"Informative text in alert dialog"), [service name]]];
        [alert runModal];
    });
}

- (NSString *)passwordFromKeychain {
    return [BDSKPasswordController
            passwordForKeychainService:BDSKClientServiceNameForKeychain
            account:[service name]
            name:[NSString stringWithFormat:@"%@ - %@", [service name], BDSKServiceNameForKeychain]];
}

- (void)setPasswordFromKeychain:(NSString *)password {
    [BDSKPasswordController
     addOrModifyPassword:password
     forKeychainService:BDSKClientServiceNameForKeychain
     account:[service name]
     name:[NSString stringWithFormat:@"%@ - %@", [service name], BDSKServiceNameForKeychain]];
}

- (BOOL)authenticateIfNeeded:(BOOL)isNew {
    // authenticate to a server of version 1+
    if (needsAuthentication == NO || legacyServer == YES || (isNew == NO && atomic_load(&canceledAuthentication) == NO && atomic_load(&authenticationFailed) == NO)) {
        // no need to authenticate, or legacy server, or we already authenticated
        return YES;
    }
    while ([self shouldKeepRunning] && uniqueIdentifier != nil) {
        NSString *password = nil;
        BOOL fromPanel = NO;
        
        atomic_store(&canceledAuthentication, NO);
        
        if(atomic_load(&authenticationFailed) == NO)
            password = [self passwordFromKeychain];
        
        if ([self shouldKeepRunning] == NO)
            return NO;
        
        if (password == nil) {
            // run the prompt on the main thread
            password = [self passwordFromPanel];
            
            if (password == nil) {
                // canceled by user
                atomic_store(&canceledAuthentication, YES);
                return NO;
            } else {
                fromPanel = YES;
            }
        }
        
        if ([self shouldKeepRunning] == NO || uniqueIdentifier == nil)
            return NO;
        
        BOOL authenticated = NO;
        @try {
            authenticated = [remoteServer authenticateClientForIdentifier:uniqueIdentifier withData:[password  sha1Signature]];
        }
        @catch (id exception) {
            NSLog(@"%@: unable to authenticate with remote server %@", [self class], [service hostName]);
            atomic_store(&authenticationFailed, YES);
            // don't show the alert when we couldn't authenticate when cleaning up
            if ([self shouldKeepRunning])
                [self runAuthenticationFailedAlert];
            return NO;
        }
        
        if (authenticated) {
            // save the valid password in the keychain when we got it from the user
            if (fromPanel)
                [self setPasswordFromKeychain:password];
            return YES;
        } else {
            // set the flag and try again, until we succeed or user cancels
            atomic_store(&authenticationFailed, YES);
        }
    }
    return NO;
}

// this can be called from any thread
- (NSData *)authenticationDataForComponents:(NSArray *)components;
{
    if (needsAuthentication && legacyServer) {
        // legacy server of version 0 expect authentication through this method
        
        NSString *password = nil;
        
        atomic_store(&canceledAuthentication, NO);
        
        if(atomic_load(&authenticationFailed) == NO)
            password = [self passwordFromKeychain];
        
        if(password == nil && [self shouldKeepRunning]){
            
            // run the prompt on the main thread
            password = [self passwordFromPanel];
            
            // retry from the keychain
            if (password){
                // assume we succeeded; the exception handler for the connection will change it back if we fail again
                atomic_store(&authenticationFailed, NO);
                [self setPasswordFromKeychain:password];
            }else{
                // nil return, will throw NSGenericException
                atomic_store(&canceledAuthentication, YES);
            }
        }
        return [password sha1Signature];
    } else {
        // no authentication or server of version 1+
        static NSData *zeroData = nil;
        if (zeroData == nil) {
            // some default value to indicate we're not using this to authenticate
            // empty data is not accepted, even though the docs say it is
            // empty data sha1Signature could come from a legacy client with an empty string as password
            char zero = 0;
            zeroData = [[NSData alloc] initWithBytes:&zero length:1];
        }
        return zeroData;
    }
}

#pragma mark Proxies

- (id <BDSKSharingServer>)remoteServer;
{
    BOOL isNew = NO;
    
    if (remoteServer == nil) {
        
#pragma clang diagnostic push
#pragma clang diagnostic ignored "-Wdeprecated-declarations"
        NSConnection *conn = nil;
        id proxy = nil;
        
        NSPort *sendPort = [[NSSocketPortNameServer sharedInstance] portForName:[service name] host:[service hostName]];
        
        if(sendPort == nil)
            @throw [NSString stringWithFormat:@"%@: unable to look up server %@", NSStringFromSelector(_cmd), [service hostName]];
        @try {
            conn = [NSConnection connectionWithReceivePort:nil sendPort:sendPort];
            [conn setRequestTimeout:60];
            [conn setReplyTimeout:300];
            // legacy server will check password
            [conn setDelegate:self];
            proxy = [conn rootProxy];
        }
        @catch (NSException *exception) {

            [conn setDelegate:nil];
            [conn setRootObject:nil];
            [conn invalidate];
            conn = nil;
            proxy = nil;
            
            if (needsAuthentication && legacyServer) {
                if (atomic_load(&canceledAuthentication) && [[exception name] isEqual:NSGenericException]) {
                    // NSGenericException is thrown when authentication is canceled
                    // don't throw when canceled
                } else if([[exception name] isEqual:NSFailedAuthenticationException]){
                    // flag authentication failures so we get a prompt the next time around (in case our password was wrong)
                    atomic_store(&authenticationFailed, YES);
                    // don't show the alert when we couldn't authenticate when cleaning up
                    if([self shouldKeepRunning])
                        [self runAuthenticationFailedAlert];
                    // unfortunately for newer OS version this exception is not thrown
                    // should we also interpret NSPortTimeoutException as authentication failure?
                } else{
                    @throw [NSString stringWithFormat:@"%@: exception \"%@\" while connecting to remote server %@", NSStringFromSelector(_cmd), exception, [service hostName]];
                }
            } else {
                @throw [NSString stringWithFormat:@"%@: exception \"%@\" while connecting to remote server %@", NSStringFromSelector(_cmd), exception, [service hostName]];
            }
        }
#pragma clang diagnostic pop
        @catch (id exception) {

            [conn setDelegate:nil];
            [conn setRootObject:nil];
            [conn invalidate];
            conn = nil;
            proxy = nil;

            @throw [NSString stringWithFormat:@"%@: exception \"%@\" while connecting to remote server %@", NSStringFromSelector(_cmd), exception, [service hostName]];
        }

        if (proxy != nil) {
            [proxy setProtocolForProxy:@protocol(BDSKSharingServer)];
            
            if(uniqueIdentifier == nil){
                // use uniqueIdentifier as the notification identifier for this host on the other end
                uniqueIdentifier = [NSString uniqueString];
                @try {
                    NSProtocolChecker *checker = [NSProtocolChecker protocolCheckerWithTarget:self protocol:@protocol(BDSKSharingClient)];
                    [proxy registerClient:checker forIdentifier:uniqueIdentifier version:[BDSKAsyncSharingClient supportedClientProtocolVersion]];
                    // mark as not yet authenticated
                    isNew = YES;
                }
                @catch(id exception) {
                    uniqueIdentifier = nil;
                    NSLog(@"%@: unable to register with remote server %@", [self class], [service hostName]);
                    // don't throw; this isn't critical
                }
            }
        }
        
        remoteServer = proxy;
    }
    
    // we may need to authenticate for server of version 1+
    BOOL valid = uniqueIdentifier != nil && [self authenticateIfNeeded:isNew];
    
    return valid ? remoteServer : nil;
}

#pragma mark Local Thread

- (void)retrievePublications;
{
    // set so we don't try calling this multiple times
    atomic_store(&failedDownload, NO);
    
    @autoreleasepool {
        
        NSDictionary *archive = nil;
        @try {
            NSData *proxyData = [[self remoteServer] archivedSnapshotOfPublications];
            
            if([proxyData length] != 0){
                if([proxyData mightBeCompressed])
                    proxyData = [proxyData decompressedData];
                NSError *error = nil;
                archive = [NSPropertyListSerialization propertyListWithData:proxyData options:NSPropertyListImmutable format:NULL error:&error];
                if(error != nil){
                    NSString *errorStr = [NSString stringWithFormat:@"Error reading shared data: %@", error];
                    @throw errorStr;
                }
            }
        }
        @catch(id exception){
            NSLog(@"%@: discarding exception \"%@\" while retrieving publications", [self class], exception);
            atomic_store(&failedDownload, YES);
            [self setErrorMessage:NSLocalizedString(@"Failed to retrieve publications", @"")];
            archive = nil;
        }
        // use the main thread; this avoids an extra (un)archiving between threads and it ends up posting notifications for UI updates
        // this posts a notification that the publications of the client changed, forcing a redisplay of the table cell
        dispatch_sync(dispatch_get_main_queue(), ^{
            [client setArchivedPublicationsAndMacros:archive];
        });
        // the client will reset the isRetriving flag when the data is set
    }
}

#pragma mark | BDSKAsyncObject

- (void)didFinish;
{
    // clean up our remote end
    if (uniqueIdentifier != nil){
        @try {
            [remoteServer removeClientForIdentifier:uniqueIdentifier];
        }
        @catch(id exception) {
            NSLog(@"%@ ignoring exception \"%@\" raised during cleanup", [self class], exception);
        }
    }
    if (remoteServer != nil){
#pragma clang diagnostic push
#pragma clang diagnostic ignored "-Wdeprecated-declarations"
        NSConnection *conn = [remoteServer connectionForProxy];
#pragma clang diagnostic pop
        [conn setDelegate:nil];
        [conn setRootObject:nil];
        [[conn receivePort] invalidate];
        [conn invalidate];
        remoteServer = nil;
    }
}

#pragma mark | BDSKSharingClient

- (oneway void)setNeedsUpdate:(BOOL)flag {
    // don't message the client during cleanup
    if([self shouldKeepRunning]) {
        dispatch_async(dispatch_get_main_queue(), ^{
            [client setNeedsUpdate:flag];
        });
    }
}

- (oneway void)invalidate
{
    // set this to nil so we won't try to get back to the remote server
    uniqueIdentifier = nil;
}

@end
