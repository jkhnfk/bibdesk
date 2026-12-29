//
//  BDSKSharingServer.m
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

#import "BDSKSharingServer.h"
#import "BDSKSharingBrowser.h"
#import "BDSKPasswordController.h"
#import "BDSKSharingClient.h"
#import <SystemConfiguration/SystemConfiguration.h>
#import "BDSKStringConstants.h"
#import "NSString_BDSKExtensions.h"
#import "NSArray_BDSKExtensions.h"
#import "NSData_BDSKExtensions.h"
#import "BibItem.h"
#import "BibDocument.h"
#import "BDSKAsyncObject.h"
#import "BDSKPublicationsArray.h"
#import "BDSKMacroResolver.h"
#import "NSObject_BDSKExtensions.h"
#import "NSPointerFunctions_BDSKExtensions.h"

#include <sys/socket.h>
#include <netinet/in.h>
#include <unistd.h>

#define MAX_TRY_COUNT 20

#define BDSKDisableRemoteChangeNotificationsKey @"BDSKDisableRemoteChangeNotifications"
#define BDSKSharingServerMaxConnectionsKey @"BDSKSharingServerMaxConnections"

static char BDSKSharingServerDefaultsObservationContext;

static BDSKSharingServer *sharedServer = nil;

// TXT record keys
NSString * const BDSKTXTAuthenticateKey = @"authenticate";
NSString * const BDSKTXTVersionKey = @"txtvers";

NSString * const BDSKSharedArchivedDataKey = @"publications_v1";
NSString * const BDSKSharedArchivedMacroDataKey = @"macros_v1";

NSNotificationName const BDSKComputerNameChangedNotification = @"BDSKComputerNameChangedNotification";
CFStringRef BDSKComputerNameChangedKey = NULL;

NSString * const BDSKServiceNameForKeychain = @"BibDesk Sharing";

static SCDynamicStoreRef dynamicStore = NULL;
// convert this to an NSNotification
static void SCDynamicStoreChanged(SCDynamicStoreRef store, CFArrayRef changedKeys, void *info)
{
    @autoreleasepool {
        CFIndex cnt = CFArrayGetCount(changedKeys);
        CFStringRef key;
        while(cnt--){
            key = CFArrayGetValueAtIndex(changedKeys, cnt);
            if (key && BDSKComputerNameChangedKey && CFEqual(key, BDSKComputerNameChangedKey))
                dispatch_async(dispatch_get_main_queue(), ^{ [[NSNotificationCenter defaultCenter] postNotificationName:BDSKComputerNameChangedNotification object:nil]; });
        }
    }
}

@interface NSConnection (BDSKPrivateDeclarations)
- (id)keyedRootObject;
@end

#pragma mark -

#pragma clang diagnostic push
#pragma clang diagnostic ignored "-Wdeprecated-declarations"
@interface BDSKConnectedClient : NSObject <NSConnectionDelegate> {
    NSConnection *connection;
    id proxy;
    BOOL authenticated;
    BOOL legacyAuthentication;
}

- (instancetype)initWithConnection:(NSConnection *)aConnection NS_DESIGNATED_INITIALIZER;
- (instancetype)init NS_UNAVAILABLE;

@property (nonatomic, readonly) NSConnection *connection;
@property (nonatomic, strong) id proxy;
@property (nonatomic, getter=isAuthenticated) BOOL authenticated;

- (void)invalidate;

@end
#pragma clang diagnostic pop

#pragma mark -

#pragma clang diagnostic push
#pragma clang diagnostic ignored "-Wdeprecated-declarations"
@interface BDSKAsyncSharingServer : BDSKAsyncObject <NSConnectionDelegate> {
    __weak BDSKSharingServer *sharingServer;
    NSString *sharingName;
    NSInteger tryCount;
    NSConnection *connection;
    NSMutableArray *connectedClients;
    NSMutableDictionary *registeredClients;
}
#pragma clang diagnostic pop

- (instancetype)initWithSharingName:(NSString *)aSharingName tryCount:(NSInteger)tryCount forSharingServer:(BDSKSharingServer *)aSharingServer NS_DESIGNATED_INITIALIZER;
- (instancetype)init NS_UNAVAILABLE;

- (void)notifyClientsOfChange;

@end

#pragma mark -

@interface BDSKSharingServer ()

@property (nonatomic) BDSKSharingStatus status;
@property NSUInteger numberOfConnections;

@end

#pragma mark -

@implementation BDSKSharingServer

@synthesize status, numberOfConnections;
@dynamic sharingName;

+ (void)initialize;
{
    BDSKINITIALIZE;
    
    // Ensure that computer name changes are propagated as future clients connect to a document.  Also, note that the OS will change the computer name to avoid conflicts by appending "(2)" or similar to the previous name, which is likely the most common scenario.
    CFAllocatorRef alloc = CFAllocatorGetDefault();
    CFRetain(alloc); // make sure this is maintained for the life of the program
    SCDynamicStoreContext SCNSObjectContext = {
        0,                         // version
        NULL,                   // any NSCF type
        NULL,
        NULL,
        NULL
    };
    CFBundleRef mainBundle = CFBundleGetMainBundle();
    if (NULL == mainBundle) {
        fprintf(stderr, "Unable to get main bundle; this should never happen\n");
    }
    else {
        CFStringRef bundleID = CFBundleGetIdentifier(mainBundle);
        dynamicStore = SCDynamicStoreCreate(alloc, bundleID, &SCDynamicStoreChanged, &SCNSObjectContext);
        CFRunLoopSourceRef rlSource = SCDynamicStoreCreateRunLoopSource(alloc, dynamicStore, 0);
        CFRunLoopAddSource(CFRunLoopGetCurrent(), rlSource, kCFRunLoopCommonModes);
        CFRelease(rlSource);
        
        // use SCDynamicStore keys as NSNotification names; don't release them
        BDSKComputerNameChangedKey = SCDynamicStoreKeyCreateComputerName(alloc);
        
        BDSKASSERT(BDSKComputerNameChangedKey != NULL);
            
        CFArrayRef keys = CFArrayCreate(kCFAllocatorDefault, (const void**)&BDSKComputerNameChangedKey, 1, &kCFTypeArrayCallBacks);
        if(SCDynamicStoreSetNotificationKeys(dynamicStore, keys, NULL) == FALSE)
            fprintf(stderr, "unable to register for dynamic store notifications.\n");
        CFRelease(keys);
    }
}

+ (NSString *)defaultSharingName;
{
    return CFBridgingRelease(SCDynamicStoreCopyComputerName(dynamicStore, NULL));
}

// base name for sharing (also used for storing remote host names in keychain)
+ (NSString *)sharingName;
{
    // docs say to use computer name instead of host name http://developer.apple.com/qa/qa2001/qa1228.html
    NSString *sharingName = [[NSUserDefaults standardUserDefaults] stringForKey:BDSKSharingNameKey];
    BDSKASSERT(dynamicStore);
    // default to the computer name as set in sys prefs (sharing)
    if([NSString isEmptyString:sharingName])
        sharingName = [self defaultSharingName];
    BDSKPOSTCONDITION(sharingName);
    return sharingName;
}

+ (NSString *)currentSharingName;
{
    return [sharedServer sharingName];
}

// If we introduce incompatible changes in future, bump this to avoid sharing breakage
+ (NSString *)supportedServerProtocolVersion { return @"1"; }

+ (BDSKSharingServer *)sharedServer;
{
    if(sharedServer == nil)
        sharedServer = [[self alloc] init];
    return sharedServer;
}

- (instancetype)init {
    self = [super init];
    if (self) {
        [[NSUserDefaults standardUserDefaults] addObserver:self forKeyPath:BDSKShouldShareFilesKey options:0 context:&BDSKSharingServerDefaultsObservationContext];
    }
    return self;
}

- (NSString *)sharingName {
    return [netService name];
}

- (void)handleQueuedDataChanged;
{
    // not the default connection here; we want to call our background thread, but only if it's running
    // add a hidden pref in case this traffic turns us into a bad network citizen; manual updates will still work
    if([asyncServer shouldKeepRunning] && [[NSUserDefaults standardUserDefaults] boolForKey:BDSKDisableRemoteChangeNotificationsKey] == 0){
        [asyncServer performSelectorOnLocalThread:@selector(notifyClientsOfChange) withObject:nil];
    }    
}

// we'll get these notifications on the main thread, and pass off to our secondary thread to handle; they're queued to reduce network traffic
- (void)queueDataChangedNotification:(NSNotification *)note;
{
    SEL theSEL = @selector(handleQueuedDataChanged);
    [self performSelectorOnce:theSEL withObject:nil afterDelay:5.0];
}

//  handle changes from the OS
- (void)handleComputerNameChangedNotification:(NSNotification *)note;
{
    // if we're using the computer name, restart sharing so the name propagates correctly; avoid conflicts with other users' share names
    if ([NSString isEmptyString:[[NSUserDefaults standardUserDefaults] stringForKey:BDSKSharingNameKey]])
        [self restartSharingIfNeeded];
}

// handle changes from prefs
- (void)handleSharingPasswordChangedNotification:(NSNotification *)note;
{
    [self restartSharingIfNeeded];
}

- (int)dummyPort {
    // keep track of this so we can close it when we stop the net service
    socketDescriptor = -1;
    struct sockaddr_in serverAddress;
    socklen_t namelen = sizeof(serverAddress);
    
    socketDescriptor = socket(AF_INET, SOCK_STREAM, 0);
    if (socketDescriptor <= 0)
        return 0;
    
    memset(&serverAddress, 0, sizeof(serverAddress));
    serverAddress.sin_family = AF_INET;
    serverAddress.sin_addr.s_addr = htonl(INADDR_ANY);
    serverAddress.sin_port = 0; // allows the kernel to choose the port for us.
    
    if(bind(socketDescriptor, (struct sockaddr *)&serverAddress, sizeof(serverAddress)) < 0) {
        close(socketDescriptor);
        socketDescriptor = -1;
        return 0;
    }
    
    // Find out what port number was chosen for us.
    if(getsockname(socketDescriptor, (struct sockaddr *)&serverAddress, &namelen) < 0) {
        close(socketDescriptor);
        socketDescriptor = -1;
        return 0;
    }
    
    return ntohs(serverAddress.sin_port);
}

- (NSNetService *)newNetServiceWithSharingName:(NSString *)aSharingName port:(int)port {
    // if we could find no port number, create a dummy socket from traditional BSD socket calls
    if (port == 0) {
        port = [self dummyPort];
        if (port == 0)
            return nil;
    }
    
    NSNetService *aNetService = [[NSNetService alloc] initWithDomain:@"" type:BDSKNetServiceDomain name:aSharingName port:port];
    [aNetService setDelegate:self];
    NSDictionary *dictionary = @{BDSKTXTVersionKey:
        [BDSKSharingServer supportedServerProtocolVersion],
                                 BDSKTXTAuthenticateKey: [[NSUserDefaults standardUserDefaults] stringForKey:BDSKSharingRequiresPasswordKey]};
    [aNetService setTXTRecordData:[NSNetService dataFromTXTRecordDictionary:dictionary]];
    
    return aNetService;
}

- (void)_enableSharing
{
    BDSKASSERT(status == BDSKSharingStatusOff);
    
    asyncServer = [[BDSKAsyncSharingServer alloc] initWithSharingName:[BDSKSharingServer sharingName] tryCount:tryCount forSharingServer:self];
    // the netService is created in the callback
    
    [self setStatus:BDSKSharingStatusStarting];
}

- (void)enableSharing
{
    // cancel possible delayed restart
    [[self class] cancelPreviousPerformRequestsWithTarget:self selector:@selector(enableSharing) object:nil];
    
    // only restart when there's something to share, the next document that's opened will otherwise call again if necessary
    if(status == BDSKSharingStatusOff && [[NSApp orderedDocuments] count] > 0){
        // we're not yet sharing and we've got something to share
        
        tryCount = 0;
        [self _enableSharing];
    }
}

- (void)disableSharing
{
    // cancel possible delayed restart
    [[self class] cancelPreviousPerformRequestsWithTarget:self selector:@selector(enableSharing) object:nil];
    // cancel possible update notifications
    [[self class] cancelPreviousPerformRequestsWithTarget:self selector:@selector(handleQueuedDataChanged) object:nil];
    
    if (status != BDSKSharingStatusOff) {
        [netService setDelegate:nil];
        [netService stop];
        netService = nil;
        
        if(socketDescriptor > 0)
            close(socketDescriptor);
        socketDescriptor = -1;
        
        [asyncServer stop];
        asyncServer = nil;
        
        // unregister for notifications
        NSNotificationCenter *nc = [NSNotificationCenter defaultCenter];
        
        [nc removeObserver:self name:BDSKComputerNameChangedNotification object:nil];
        [nc removeObserver:self name:BDSKSharingPasswordChangedNotification object:nil];
        [nc removeObserver:self name:BDSKDocumentControllerAddDocumentNotification object:nil];
        [nc removeObserver:self name:BDSKDocumentControllerRemoveDocumentNotification object:nil];                                                       
        [nc removeObserver:self name:BDSKDocumentDidAddItemNotification object:nil];
        [nc removeObserver:self name:BDSKDocumentDidRemoveItemNotification object:nil];
        [nc removeObserver:self name:NSApplicationWillTerminateNotification object:nil];
        
        NSUserDefaults *sud = [NSUserDefaults standardUserDefaults];
        [sud removeObserver:self forKeyPath:BDSKSharingNameKey context:&BDSKSharingServerDefaultsObservationContext];
        [sud removeObserver:self forKeyPath:BDSKSharingRequiresPasswordKey context:&BDSKSharingServerDefaultsObservationContext];
        
        [self setStatus:BDSKSharingStatusOff];
    }
}

- (void)restartSharingIfNeeded;
{
    if([[NSUserDefaults standardUserDefaults] boolForKey:BDSKShouldShareFilesKey]){
        [self disableSharing];
        [self performSelector:@selector(enableSharing) withObject:nil afterDelay:3.0];
    }
}

- (void)asyncServer:(BDSKAsyncSharingServer *)aServer didSetupWithSharingName:(NSString *)aSharingName tryCount:(NSInteger)aTryCount port:(int)port {
    BDSKASSERT(aServer == asyncServer || asyncServer == nil);
    // the service was able to register the port
    
    tryCount = aTryCount;
    
    BDSKPRECONDITION(netService == nil);
    
    // lazily instantiate the NSNetService object that will advertise on our behalf
    netService = [self newNetServiceWithSharingName:aSharingName port:port];
    
    BDSKPOSTCONDITION(netService != nil);
    
    if (netService) {
        // our DO server will also use Bonjour, but this gives us a browseable name
        [netService publishWithOptions:NSNetServiceNoAutoRename];
        
        // register for notifications
        NSNotificationCenter *nc = [NSNotificationCenter defaultCenter];
        
        BDSKASSERT(BDSKComputerNameChangedNotification);
        
        [nc addObserver:self
               selector:@selector(handleComputerNameChangedNotification:)
                   name:BDSKComputerNameChangedNotification
                 object:nil];
        
        [nc addObserver:self
               selector:@selector(handleSharingPasswordChangedNotification:)
                   name:BDSKSharingPasswordChangedNotification
                 object:nil];
        
        [nc addObserver:self
               selector:@selector(queueDataChangedNotification:)
                   name:BDSKDocumentControllerAddDocumentNotification
                 object:nil];

        [nc addObserver:self
               selector:@selector(queueDataChangedNotification:)
                   name:BDSKDocumentControllerRemoveDocumentNotification
                 object:nil];
                     
        [nc addObserver:self
               selector:@selector(queueDataChangedNotification:)
                   name:BDSKDocumentDidAddItemNotification
                 object:nil];

        [nc addObserver:self
               selector:@selector(queueDataChangedNotification:)
                   name:BDSKDocumentDidRemoveItemNotification
                 object:nil];
        
        [nc addObserver:self
               selector:@selector(handleApplicationWillTerminate:)
                   name:NSApplicationWillTerminateNotification
                 object:nil];
        
        NSUserDefaults *sud = [NSUserDefaults standardUserDefaults];
        [sud addObserver:self forKeyPath:BDSKSharingNameKey options:0 context:&BDSKSharingServerDefaultsObservationContext];
        
        [sud addObserver:self forKeyPath:BDSKSharingRequiresPasswordKey options:0 context:&BDSKSharingServerDefaultsObservationContext];
        
    } else {
        [self disableSharing];
    }
}

- (void)asyncServerDidFailToSetup:(BDSKAsyncSharingServer *)aServer {
    BDSKASSERT(aServer == asyncServer || asyncServer == nil);
    // the service was not able to register the port
    
    // shouldn't happen
    if (asyncServer != aServer)
        [aServer stop];
    
    [self disableSharing];
}

- (void)netServiceWillPublish:(NSNetService *)sender
{
    [self setStatus:BDSKSharingStatusPublishing];
}

- (void)netServiceDidPublish:(NSNetService *)sender
{
    [self setStatus:BDSKSharingStatusSharing];
}

- (void)netService:(NSNetService *)sender didNotPublish:(NSDictionary *)errorDict
{
    NSInteger err = [[errorDict objectForKey:NSNetServicesErrorCode] integerValue];
    
    [self disableSharing];
    
    // if we have a name collision, restart with another name
    if (err == NSNetServicesCollisionError && ++tryCount < MAX_TRY_COUNT) {
        [self _enableSharing];
    }
    
    if (status == BDSKSharingStatusOff) {
        // we did not restart, either we had another error, or we tried too many times
        
        NSString *errorMessage = nil;
        switch(err){
            case NSNetServicesUnknownError:
                errorMessage = NSLocalizedString(@"Unknown net services error", @"Error description");
                break;
            case NSNetServicesCollisionError:
                errorMessage = NSLocalizedString(@"Net services collision error", @"Error description");
                break;
            case NSNetServicesNotFoundError:
                errorMessage = NSLocalizedString(@"Net services not found error", @"Error description");
                break;
            case NSNetServicesActivityInProgress:
                errorMessage = NSLocalizedString(@"Net services reports activity in progress", @"Error description");
                break;
            case NSNetServicesBadArgumentError:
                errorMessage = NSLocalizedString(@"Net services bad argument error", @"Error description");
                break;
            case NSNetServicesCancelledError:
                errorMessage = NSLocalizedString(@"Cancelled net service", @"Error description");
                break;
            case NSNetServicesInvalidError:
                errorMessage = NSLocalizedString(@"Net services invalid error", @"Error description");
                break;
            case NSNetServicesTimeoutError:
                errorMessage = NSLocalizedString(@"Net services timeout error", @"Error description");
                break;
            default:
                errorMessage = NSLocalizedString(@"Unrecognized error code from net services", @"Error description");
                break;
        }
        
        NSLog(@"-[%@ %@] reports \"%@\"", [self class], NSStringFromSelector(_cmd), errorMessage);
        
        NSString *errorDescription = NSLocalizedString(@"Unable to Share Bibliographies Using Bonjour", @"Error description");
        NSString *recoverySuggestion = NSLocalizedString(@"You may wish to disable and re-enable sharing in BibDesk's preferences to see if the error persists.", @"Error informative text");
        NSError *error = [NSError errorWithDomain:NSCocoaErrorDomain code:err userInfo:@{NSLocalizedDescriptionKey: errorDescription, NSLocalizedFailureReasonErrorKey: errorMessage, NSLocalizedRecoverySuggestionErrorKey: recoverySuggestion}];
        
        // show the error in a modal dialog
        [NSApp presentError:error];
    }
}

- (void)handleApplicationWillTerminate:(NSNotification *)note;
{
    [self disableSharing];
}

- (void)observeValueForKeyPath:(NSString *)keyPath ofObject:(id)object change:(NSDictionary *)change context:(void *)context {
    if (context == &BDSKSharingServerDefaultsObservationContext) {
        NSString *key = [keyPath substringFromIndex:7];
        if ([key isEqualToString:BDSKShouldShareFilesKey]) {
            if ([[NSUserDefaults standardUserDefaults] boolForKey:BDSKShouldShareFilesKey])
                [self enableSharing];
            else
                [self disableSharing];
        } else if ([key isEqualToString:BDSKSharingNameKey] ||
                   [key isEqualToString:BDSKSharingRequiresPasswordKey]) {
            [self restartSharingIfNeeded];
        }
    } else {
        [super observeValueForKeyPath:keyPath ofObject:object change:change context:context];
    }
}

@end

#pragma mark -

@implementation BDSKAsyncSharingServer

// This is the minimal version for the client that we require
// If we introduce incompatible changes in future, bump this to avoid sharing breakage
+ (NSString *)requiredClientProtocolVersion { return @"0"; }

- (instancetype)initWithSharingName:(NSString *)aSharingName tryCount:(NSInteger)aTryCount forSharingServer:(BDSKSharingServer *)aSharingServer
{
    self = [super init];
    if (self) {
        sharingServer = aSharingServer;
        sharingName = aSharingName;
        tryCount = aTryCount;
        connectedClients = [[NSMutableArray alloc] init];
        registeredClients = [[NSMutableDictionary alloc] init];
        [self start];
    }   
    return self;
}

#pragma mark Main Thread

- (void)stop {
    [sharingServer setNumberOfConnections:0];
    [super stop];
}

#pragma mark Local Thread

#pragma mark | Async Object

- (void)didSetup
{
    // setup our DO server that will handle requests for publications and passwords
    BOOL success = NO;
    NSPort *receivePort = [NSSocketPort port];
    for (; tryCount < MAX_TRY_COUNT; tryCount++) {
        NSString *name = tryCount == 0 ? sharingName : [NSString stringWithFormat:@"%@-%ld", sharingName, (long)tryCount];
        int port = 0;
        @try {
    #pragma clang diagnostic push
    #pragma clang diagnostic ignored "-Wdeprecated-declarations"
            if([[NSSocketPortNameServer sharedInstance] registerPort:receivePort name:name] == NO)
                @throw [NSString stringWithFormat:@"*** BDSKAsyncSharingServer: Unable to register, socket port = %p, name = '%@'", receivePort, name];
            // find out what port was chosen for us
            struct sockaddr *address = (struct sockaddr *)[[(NSSocketPort *)receivePort address] bytes];
            if(address->sa_family == AF_INET)
                port = ntohs(((struct sockaddr_in *)address)->sin_port);
            else if(address->sa_family == AF_INET6)
                port = ntohs(((struct sockaddr_in6 *)address)->sin6_port);

            connection = [[NSConnection alloc] initWithReceivePort:receivePort sendPort:nil];
            NSProtocolChecker *checker = [NSProtocolChecker protocolCheckerWithTarget:self protocol:@protocol(BDSKSharingServer)];
            [connection setRootObject:checker];
            
            // so we get connection:shouldMakeNewConnection: messages
            [connection setDelegate:self];
    #pragma clang diagnostic pop
            success = YES;
            sharingName = name;
            dispatch_async(dispatch_get_main_queue(), ^{
                if ([self shouldKeepRunning])
                    [sharingServer asyncServer:self didSetupWithSharingName:name tryCount:tryCount port:port];
            });
            break;
        }
        @catch(id exception) {
            NSLog(@"%@", exception);
        }
    }
    if (success == NO) {
        // the callback from the server should stop the async server
        sharingName = nil;
        [receivePort invalidate];
        dispatch_async(dispatch_get_main_queue(), ^{
            if ([self shouldKeepRunning])
                [sharingServer asyncServerDidFailToSetup:self];
        });
    }
}

- (void)didFinish
{
    if (connection == nil)
        return;
    
    [[self class] cancelPreviousPerformRequestsWithTarget:self];
    
    [connectedClients makeObjectsPerformSelector:@selector(invalidate)];
    [connectedClients removeAllObjects];
    [registeredClients removeAllObjects];
    
#pragma clang diagnostic push
#pragma clang diagnostic ignored "-Wdeprecated-declarations"
    if (sharingName)
        [[NSSocketPortNameServer sharedInstance] removePortForName:sharingName];
#pragma clang diagnostic pop
    [[connection receivePort] invalidate];
    [connection setDelegate:nil];
    [connection setRootObject:nil];
    [connection invalidate];
    connection = nil;
}

- (void)removeUnregisteredClient:(BDSKConnectedClient *)client {
    if ([connectedClients containsObject:client] && [client proxy] == nil) {
        [client invalidate];
        [connectedClients removeObject:client];
    }
}

#pragma mark | NSConnection delegate

#pragma clang diagnostic push
#pragma clang diagnostic ignored "-Wdeprecated-declarations"
- (BOOL)connection:(NSConnection *)parentConnection shouldMakeNewConnection:(NSConnection *)newConnection
#pragma clang diagnostic pop
{
    // set the child connection's delegate so we get authentication messages
    // this hidden pref will be zero by default, but we'll add a limit here just in case it's needed
    static NSUInteger maxConnections = 0;
    if(maxConnections == 0)
        maxConnections = MAX(20, [[NSUserDefaults standardUserDefaults] integerForKey:BDSKSharingServerMaxConnectionsKey]);
    
    BOOL allowConnection = [registeredClients count] < maxConnections;
    if(allowConnection){
        BDSKConnectedClient *client = [[BDSKConnectedClient alloc] initWithConnection:newConnection];
        if ([[NSUserDefaults standardUserDefaults] boolForKey:BDSKSharingRequiresPasswordKey])
            [newConnection setDelegate:client];
        else
            [newConnection setDelegate:self];
        [connectedClients addObject:client];
        [self performSelector:@selector(removeUnregisteredClient:) withObject:client afterDelay:300.0];
    } else {
        NSLog(@"*** WARNING *** Maximum number of sharing clients (%ld) exceeded.", (long)maxConnections);
        NSLog(@"Use `defaults write %@ BDSKSharingServerMaxConnections N` to change the limit to N.", [[NSBundle mainBundle] bundleIdentifier]);
    }
    return allowConnection;
}

// this delegate method is only used when we don't authenticate
- (BOOL)authenticateComponents:(NSArray *)components withData:(NSData *)authenticationData
{
    return YES;
}

#pragma mark | BDSKSharingServer

- (oneway void)registerClient:(byref id)clientObject forIdentifier:(bycopy NSString *)identifier version:(bycopy NSString *)version;
{
    NSParameterAssert(clientObject != nil && identifier != nil && version != nil);
    
#pragma clang diagnostic push
#pragma clang diagnostic ignored "-Wdeprecated-declarations"
    NSConnection *clientConnection = [clientObject connectionForProxy];
#pragma clang diagnostic pop
    BDSKConnectedClient *client = nil;
    for (client in connectedClients)
        if ([client connection] == clientConnection) break;
    
    // we don't register clients that have a version we don't support
    // version is [BDSKSharingClientServer supportedClientProtocolVersion] from the client
    if(client == nil){
        // should never happen
        client = [[BDSKConnectedClient alloc] initWithConnection:clientConnection];
        [client setProxy:clientObject];
        [client invalidate];
    }else if([version numericCompare:[BDSKAsyncSharingServer requiredClientProtocolVersion]] == NSOrderedAscending){
        [[self class] cancelPreviousPerformRequestsWithTarget:self selector:@selector(removeUnregisteredClient:) object:client];
        [client invalidate];
        [connectedClients removeObject:client];
    }else{
        [[self class] cancelPreviousPerformRequestsWithTarget:self selector:@selector(removeUnregisteredClient:) object:client];
        [clientObject setProtocolForProxy:@protocol(BDSKSharingClient)];
        [client setProxy:clientObject];
        [registeredClients setObject:client forKey:identifier];
        if ([self shouldKeepRunning])
            [sharingServer setNumberOfConnections:[registeredClients count]];
    }
}

- (BOOL)authenticateClientForIdentifier:(bycopy NSString *)identifier withData:(bycopy NSData *)authData {
    BOOL status = YES;
    if([[NSUserDefaults standardUserDefaults] boolForKey:BDSKSharingRequiresPasswordKey]){
        NSData *myPasswordHashed = [[BDSKPasswordController passwordForKeychainService:BDSKServiceNameForKeychain account:nil name:nil] sha1Signature];
        status = [authData isEqual:myPasswordHashed];
        if (status)
            [[registeredClients objectForKey:identifier] setAuthenticated:YES];
    }
    return status;
}

- (oneway void)removeClientForIdentifier:(bycopy NSString *)identifier;
{
    NSParameterAssert(identifier != nil);
    BDSKConnectedClient *client = [registeredClients objectForKey:identifier];
    if (client) {
        [[self class] cancelPreviousPerformRequestsWithTarget:self selector:@selector(removeUnregisteredClient:) object:client];
        [registeredClients removeObjectForKey:identifier];
        [connectedClients removeObject:client];
        [[client connection] invalidate];
    }
    if ([self shouldKeepRunning])
        [sharingServer setNumberOfConnections:[registeredClients count]];
}

- (void)notifyClientsOfChange;
{
    // here is where we notify other hosts that something changed
    for (NSString *key in [registeredClients allKeys]) {
        
        id proxyObject = [[registeredClients objectForKey:key] proxy];
        
        @try {
            [proxyObject setNeedsUpdate:YES];
        }
        @catch (id exception) {
            NSLog(@"server: \"%@\" trying to reach host %p", exception, proxyObject);
            // since it's not accessible, remove it from future notifications (we know it has this key)
            [self removeClientForIdentifier:key];
        }
    }
}

- (bycopy NSData *)archivedSnapshotOfPublications
{
    __block NSDictionary *pubsAndMacros = nil;
    
    dispatch_sync(dispatch_get_main_queue(), ^{
        NSHashTable *allPubs = [[NSHashTable alloc] initWithPointerFunctions:[NSPointerFunctions itemEqualityPointerFunctions] capacity:0];
        NSMutableDictionary *allMacros = [[NSMutableDictionary alloc] init];
        for (BibDocument *doc in [NSApp orderedDocuments]) {
            for (BibItem *pub in [doc publications])
                [allPubs addObject:pub];
            NSMapTable *macroDefs = [[doc macroResolver] macroDefinitions];
            for (NSString *key in macroDefs)
                [allMacros setObject:[macroDefs objectForKey:key] forKey:key];
        }
        NSData *pubsData = [NSKeyedArchiver archivedDataWithRootObject:[allPubs allObjects] requiringSecureCoding:YES error:NULL];
        if ([pubsData length]) {
            NSData *macrosData = [NSKeyedArchiver archivedDataWithRootObject:allMacros requiringSecureCoding:YES error:NULL];
            if ([macrosData length] == 0)
                macrosData = nil;
            pubsAndMacros = [[NSDictionary alloc] initWithObjectsAndKeys:pubsData, BDSKSharedArchivedDataKey, macrosData, BDSKSharedArchivedDataKey, nil];
        }
    });
    
    NSData *dataToSend = nil;
    if ([pubsAndMacros objectForKey:BDSKSharedArchivedDataKey]) {
        NSError *error = nil;
        dataToSend = [NSPropertyListSerialization dataWithPropertyList:pubsAndMacros format:NSPropertyListBinaryFormat_v1_0 options:0 error:&error];
        if(error != nil){
            NSLog(@"Error serializing publications for sharing: %@", error);
        } else {
            // Omni's bzip2 method caused a hang when I tried it, but -compressedData produced a 50% size decrease
            @try{ dataToSend = [dataToSend compressedData]; }
            @catch(id exception){ NSLog(@"Ignoring exception %@ raised while compressing data to share.", exception); }
        }
    }
    
    return dataToSend;
}

@end

#pragma mark -

@implementation BDSKConnectedClient

@synthesize connection, proxy, authenticated;

#pragma clang diagnostic push
#pragma clang diagnostic ignored "-Wdeprecated-declarations"
- (instancetype)initWithConnection:(NSConnection *)aConnection {
#pragma clang diagnostic pop
    self = [super init];
    if (self) {
        connection = aConnection;
    }
    return self;
}

// this is the delegate only when we need authentication
- (BOOL)authenticateComponents:(NSArray *)components withData:(NSData *)authenticationData {
    static NSData *zeroData = nil;
    if (zeroData == nil) {
        // this is send by the sharing client when not using this to authenticate
        char zero = 0;
        zeroData = [[NSData alloc] initWithBytes:&zero length:1];
    }
    // legacy clients use this method to authenticate
    if ([authenticationData isEqual:zeroData] == NO && [self isAuthenticated] == NO) {
        NSData *myPasswordHashed = [[BDSKPasswordController passwordForKeychainService:BDSKServiceNameForKeychain account:nil name:nil] sha1Signature];
        if ([authenticationData isEqual:myPasswordHashed])
            [self setAuthenticated:YES];
        legacyAuthentication = YES;
    }
    return YES;
}

#pragma clang diagnostic push
#pragma clang diagnostic ignored "-Wdeprecated-declarations"
- (BOOL)connection:(NSConnection *)aConnection handleRequest:(NSDistantObjectRequest *)doRequest {
    // accept all messages from the server protocol
    // but archivedSnapshotOfPublications only when authenticated
    // and simulate authentication failure for the rootObject for legacy client
    if ([self isAuthenticated] == NO) {
        SEL aSelector = [[doRequest invocation] selector];
        if (aSelector == @selector(archivedSnapshotOfPublications)){
            [doRequest replyWithException:[NSException exceptionWithName:NSFailedAuthenticationException reason:@"Client was not authenticated" userInfo:nil]];
            return YES;
        } else if (legacyAuthentication && (aSelector == @selector(keyedRootObject) || aSelector == @selector(rootObject))){
            [doRequest replyWithException:[NSException exceptionWithName:NSFailedAuthenticationException reason:@"Client was not authenticated" userInfo:nil]];
            return YES;
        }
    }
    return NO;
}
#pragma clang diagnostic pop

- (void)invalidate {
    @try {
        [proxy invalidate];
    }
    @catch (id exception) {
        NSLog(@"%@: ignoring exception \"%@\" raised while invalidating client %p", [self class], exception, proxy);
    }
    @try {
        [connection invalidate];
    }
    @catch (id exception) {
        NSLog(@"%@: ignoring exception \"%@\" raised while invalidating connection to client %p", [self class], exception, proxy);
    }
}

@end
