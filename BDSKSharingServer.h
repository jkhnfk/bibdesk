//
//  BDSKSharingServer.h
//  Bibdesk
//
//  Created by Adam Maxwell on 04/02/06.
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

#import <Cocoa/Cocoa.h>

NS_ASSUME_NONNULL_BEGIN

extern NSString * const BDSKTXTAuthenticateKey;
extern NSString * const BDSKTXTVersionKey;

extern NSString * const BDSKSharedArchivedDataKey;
extern NSString * const BDSKSharedArchivedMacroDataKey;

extern NSNotificationName const BDSKComputerNameChangedNotification;

extern NSString * const BDSKServiceNameForKeychain;

// implemented by the client
@protocol BDSKSharingClient

- (oneway void)setNeedsUpdate:(BOOL)flag;
- (oneway void)invalidate;

@end

// implemented by the server
@protocol BDSKSharingServer

- (bycopy nullable NSData *)archivedSnapshotOfPublications;
- (oneway void)registerClient:(byref id)clientObject forIdentifier:(bycopy NSString *)identifier version:(bycopy NSString *)version;
- (BOOL)authenticateClientForIdentifier:(bycopy NSString *)identifier withData:(bycopy NSData *)authData;
- (oneway void)removeClientForIdentifier:(bycopy NSString *)identifier;

@end

typedef NS_ENUM(NSInteger, BDSKSharingStatus) {
    BDSKSharingStatusOff,
    BDSKSharingStatusStarting,
    BDSKSharingStatusPublishing,
    BDSKSharingStatusSharing
};

@class BDSKAsyncSharingServer;

@interface BDSKSharingServer : NSObject <NSNetServiceDelegate> {    
    NSNetService *netService;
    BDSKAsyncSharingServer *asyncServer;
    int socketDescriptor;
    BDSKSharingStatus status;
    NSUInteger numberOfConnections;
    NSInteger tryCount;
}

@property (class, nonatomic, readonly) BDSKSharingServer *sharedServer;
// base name for sharing when no pref is provided, the computer name
@property (class, nonatomic, readonly) NSString *defaultSharingName;
// base name for sharing
@property (class, nonatomic, readonly) NSString *sharingName;
// name currently used for sharing
@property (class, nonatomic, nullable, readonly) NSString *currentSharingName;

// actual name used for sharing, unique name based on +sharingName
@property (nonatomic, nullable, readonly) NSString *sharingName;
@property (nonatomic, readonly) BDSKSharingStatus status;
// can be updated on another thread
@property (readonly) NSUInteger numberOfConnections;

- (void)enableSharing;
- (void)disableSharing;
- (void)restartSharingIfNeeded;

@end

NS_ASSUME_NONNULL_END
