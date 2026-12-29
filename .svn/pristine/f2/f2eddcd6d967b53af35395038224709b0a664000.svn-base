//
//  BDSKPasswordController.m
//  BibDesk
//
//  Created by Adam Maxwell on Sat Apr 1 2006.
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


#import "BDSKPasswordController.h"
#import <Security/Security.h>


@implementation BDSKPasswordController

@synthesize passwordField, statusField;

static inline void logError(NSString *action, OSStatus err) {
    if (err != errSecSuccess && err != errSecItemNotFound && err != errSecUserCanceled)
        NSLog(@"Error %d occurred %@ password: %@", (int)err, action, CFBridgingRelease(SecCopyErrorMessageString(err, NULL)));
}

+ (NSString *)passwordForKeychainService:(NSString *)service account:(NSString *)account name:(NSString *)name {
    // use the service name to get password from keychain and hash it with sha1 for comparison purposes
    NSString *passwordString = nil;
    CFTypeRef passwordData = nil;
    OSStatus err;
    CFMutableDictionaryRef query = CFDictionaryCreateMutable(kCFAllocatorDefault, 0, &kCFTypeDictionaryKeyCallBacks, &kCFTypeDictionaryValueCallBacks);
    
    CFDictionarySetValue(query, kSecClass, kSecClassGenericPassword);
    CFDictionarySetValue(query, kSecReturnData, kCFBooleanTrue);
    CFDictionarySetValue(query, kSecAttrService, (__bridge CFStringRef)service);
    if (account)
        CFDictionarySetValue(query, kSecAttrAccount, (__bridge CFStringRef)account);
    
    // see if the password exists in the keychain
    err = SecItemCopyMatching(query, &passwordData);
    if (err == errSecItemNotFound && name) {
        // see if an item in the old format exists
        CFDictionarySetValue(query, kSecAttrService, (__bridge CFStringRef)name);
        CFDictionaryRemoveValue(query, kSecAttrAccount);
        err = SecItemCopyMatching(query, &passwordData);
        if (err == errSecSuccess) {
            // item in old format exists, update to new format
            CFMutableDictionaryRef attributes = CFDictionaryCreateMutable(kCFAllocatorDefault, 0, &kCFTypeDictionaryKeyCallBacks, &kCFTypeDictionaryValueCallBacks);
            CFDictionarySetValue(attributes, kSecAttrService, (__bridge CFStringRef)service);
            CFDictionarySetValue(attributes, kSecAttrAccount, (__bridge CFStringRef)(account ?: NSUserName()));
            CFDictionarySetValue(attributes, kSecAttrLabel, (__bridge CFStringRef)name);
            CFDictionaryRemoveValue(query, kSecReturnData);
            SecItemUpdate(query, attributes);
            CFRelease(attributes);
        }
    }
    CFRelease(query);
    
    if (err == errSecSuccess) {
        passwordString = [[NSString alloc] initWithData:CFBridgingRelease(passwordData) encoding:NSUTF8StringEncoding];
    } else {
        logError(@"getting", err);
    }
    
    return passwordString;
}

+ (BOOL)addOrModifyPassword:(NSString *)password forKeychainService:(NSString *)service account:(NSString *)account name:(NSString *)name {
    OSStatus err;
    CFMutableDictionaryRef query = CFDictionaryCreateMutable(kCFAllocatorDefault, 0, &kCFTypeDictionaryKeyCallBacks, &kCFTypeDictionaryValueCallBacks);
    CFMutableDictionaryRef attributes = CFDictionaryCreateMutable(kCFAllocatorDefault, 0, &kCFTypeDictionaryKeyCallBacks, &kCFTypeDictionaryValueCallBacks);
    
    // first try to update an existing item
    CFDictionarySetValue(query, kSecClass, kSecClassGenericPassword);
    CFDictionarySetValue(query, kSecAttrService, (__bridge CFStringRef)service);
    if (account)
        CFDictionarySetValue(query, kSecAttrAccount, (__bridge CFStringRef)account);
    
    CFDictionarySetValue(attributes, kSecValueData, (__bridge CFDataRef)[password dataUsingEncoding:NSUTF8StringEncoding]);
    
    err = SecItemUpdate(query, attributes);
    
    logError(@"updating", err);
    
    if (err == errSecItemNotFound) {
        CFDictionarySetValue(attributes, kSecAttrService, (__bridge CFStringRef)service);
        CFDictionarySetValue(attributes, kSecAttrAccount, (__bridge CFStringRef)(account ?: NSUserName()));
        
        if (name) {
            // see if an item in the old format exists
            CFDictionarySetValue(attributes, kSecAttrLabel, (__bridge CFStringRef)name);
            
            CFDictionarySetValue(query, kSecAttrService, (__bridge CFStringRef)name);
            CFDictionaryRemoveValue(query, kSecAttrAccount);
            
            err = SecItemUpdate(query, attributes);
            
            logError(@"updating", err);
        }
        
        if (err == errSecItemNotFound) {
            // password not yet on keychain, so add it
            CFDictionarySetValue(attributes, kSecClass, kSecClassGenericPassword);
            
            err = SecItemAdd(attributes, NULL);
            
            logError(@"adding", err);
        }
    }
    CFRelease(query);
    CFRelease(attributes);
    
    return (err == errSecSuccess);
}

+ (NSString *)passwordForKeychainServer:(NSString *)server port:(NSInteger)port account:(NSString *)account {
    // use the service name to get password from keychain and hash it with sha1 for comparison purposes
    NSString *passwordString = nil;
    CFTypeRef passwordData = nil;
    CFMutableDictionaryRef query = CFDictionaryCreateMutable(kCFAllocatorDefault, 0, &kCFTypeDictionaryKeyCallBacks, &kCFTypeDictionaryValueCallBacks);
    OSStatus err;
    
    CFDictionarySetValue(query, kSecClass, kSecClassInternetPassword);
    CFDictionarySetValue(query, kSecReturnData, kCFBooleanTrue);
    CFDictionarySetValue(query, kSecAttrServer, (__bridge CFStringRef)server);
    CFDictionarySetValue(query, kSecAttrAccount, (__bridge CFStringRef)account);
    if (port != 0)
        CFDictionarySetValue(query, kSecAttrPort, (__bridge CFNumberRef)[NSNumber numberWithInteger:port]);
    
    // see if the password exists in the keychain
    err = SecItemCopyMatching(query, &passwordData);
    
    if (err == errSecSuccess) {
        passwordString = [[NSString alloc] initWithData:CFBridgingRelease(passwordData) encoding:NSUTF8StringEncoding];
    } else {
        logError(@"getting", err);
    }
    CFRelease(query);
    
    return passwordString;
}

+ (BOOL)addOrModifyPassword:(NSString *)password forKeychainServer:(NSString *)server port:(NSInteger)port account:(NSString *)account {
    OSStatus err;
    CFMutableDictionaryRef query = CFDictionaryCreateMutable(kCFAllocatorDefault, 0, &kCFTypeDictionaryKeyCallBacks, &kCFTypeDictionaryValueCallBacks);
    CFMutableDictionaryRef attributes = CFDictionaryCreateMutable(kCFAllocatorDefault, 0, &kCFTypeDictionaryKeyCallBacks, &kCFTypeDictionaryValueCallBacks);
    
    // first try to update an existing item
    CFDictionarySetValue(query, kSecClass, kSecClassInternetPassword);
    CFDictionarySetValue(query, kSecAttrServer, (__bridge CFStringRef)server);
    CFDictionarySetValue(query, kSecAttrAccount, (__bridge CFStringRef)account);
    if (port != 0)
        CFDictionarySetValue(query, kSecAttrPort, (__bridge CFNumberRef)[NSNumber numberWithInteger:port]);
    
    CFDictionarySetValue(attributes, kSecValueData, (__bridge CFDataRef)[password dataUsingEncoding:NSUTF8StringEncoding]);
    
    err = SecItemUpdate(query, attributes);
    
    logError(@"updating", err);
    
    if (err == errSecItemNotFound) {
        // password not yet on keychain, so add it
        CFDictionarySetValue(attributes, kSecClass, kSecClassInternetPassword);
        CFDictionarySetValue(attributes, kSecAttrServer, (__bridge CFStringRef)server);
        CFDictionarySetValue(attributes, kSecAttrAccount, (__bridge CFStringRef)account);
        if (port != 0)
            CFDictionarySetValue(attributes, kSecAttrPort, (__bridge CFNumberRef)[NSNumber numberWithInteger:port]);
        CFDictionarySetValue(attributes, kSecAttrProtocol, kSecAttrProtocolHTTPS);
        CFDictionarySetValue(attributes, kSecAttrType, (__bridge CFNumberRef)[NSNumber numberWithUnsignedInt:'BDsg']);
        
        err = SecItemAdd(attributes, NULL);
        
        logError(@"adding", err);
    }
    CFRelease(query);
    CFRelease(attributes);
    
    return (err == errSecSuccess);
}

- (NSString *)runModalWithMessage:(NSString *)status {
    NSString *password = nil;
    [self window]; // load window before seting the status
    [statusField setStringValue:status];
    if (NSModalResponseOK == [NSApp runModalForWindow:[self window]]) {
        password = [passwordField stringValue];
        NSParameterAssert(password != nil);
    }
    [[self window] orderOut:self];
    
    if (password == nil)
        return nil;
    return password;
}

+ (NSString *)passwordFromPanelWithMessage:(NSString *)status {
    BDSKPasswordController *pwc = [[self alloc] initWithWindowNibName:@"BDSKPasswordController"];
    return [pwc runModalWithMessage:status];
}

- (IBAction)buttonAction:(id)sender {    
    [NSApp stopModalWithCode:[sender tag]];
}

@end
