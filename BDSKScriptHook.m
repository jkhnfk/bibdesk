//
//  BDSKScriptHook.m
//  Bibdesk
//
//  Created by Christiaan Hofman on 17/10/05.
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

#import "BDSKScriptHook.h"
#import "NSString_BDSKExtensions.h"
#import "BDSKStringConstants.h"
#import "NSAppleEventDescriptor_BDSKExtensions.h"

// these correspond to the script codes in the .sdef file
#define kBDSKBibdeskSuite                'BDSK'
#define kBDSKPerformBibdeskAction        'pAct'
#define kBDSKPrepositionForScriptHook    'fshk'

#define MAX_RUNNING_SCRIPT_HOOKS    100

NSString * const BDSKScriptHookNameChangeField = @"Change Field";
NSString * const BDSKScriptHookNameCloseEditorWindow = @"Close Editor Window";
NSString * const BDSKScriptHookNameAddFile = @"Add File or URL";
NSString * const BDSKScriptHookNameRemoveFile = @"Remove File or URL";
NSString * const BDSKScriptHookNameWillAutoFile = @"Will Auto File";
NSString * const BDSKScriptHookNameDidAutoFile = @"Did Auto File";
NSString * const BDSKScriptHookNameWillGenerateCiteKey = @"Will Generate Cite Key";
NSString * const BDSKScriptHookNameDidGenerateCiteKey = @"Did Generate Cite Key";
NSString * const BDSKScriptHookNameImportPublications = @"Import Publications";
NSString * const BDSKScriptHookNameWillDeletePublications = @"Will Delete Publications";
NSString * const BDSKScriptHookNameSaveDocument = @"Save Document";
NSString * const BDSKScriptHookNameOpenDocument = @"Open Document";
NSString * const BDSKScriptHookNameRevertDocument = @"Revert Document";

@implementation BDSKScriptHook

@synthesize name, uniqueID, field, oldValues, values, cancelled, document, script;

static NSMutableDictionary *scriptHooks = nil;

+ (BDSKScriptHook *)scriptHookWithUniqueID:(NSString *)uniqueID {
    return [scriptHooks objectForKey:uniqueID];
}

+ (BDSKScriptHook *)newWithName:(NSString *)name {
    if (name == nil)
        return nil;
    // Safety call in case a script generates a loop
    if ([scriptHooks count] >= MAX_RUNNING_SCRIPT_HOOKS) {
        [NSException raise:NSRangeException format:@"Too many script hooks are running. There may be a loop."];
        return nil;
    }
    // We could also build a cache of scripts for each name.
    NSString *path = [[[NSUserDefaults standardUserDefaults] dictionaryForKey:BDSKScriptHooksKey] objectForKey:name];
    NSUserAppleScriptTask *script = nil;
    
    if ([NSString isEmptyString:path]) {
        return nil; // no script hook with this name set in the prefs
    } else if (![[NSFileManager defaultManager] fileExistsAtPath:path]) {
        NSLog(@"No script file found for script hook %@.", name);
        return nil;
    } else {
        NSError *error = nil;
        script = [[NSUserAppleScriptTask alloc] initWithURL:[NSURL fileURLWithPath:path isDirectory:NO] error:&error];
        if (script == nil) {
            NSLog(@"Error creating AppleScript: %@", error);
            return nil;
        }
    }
    
    BDSKScriptHook *scriptHook = [[BDSKScriptHook alloc] initWithName:name script:script];
    
    return scriptHook;
}

// old designated initializer, shouldn't be used
- (instancetype)init {
    self = nil;
	return self;
}

// designated initializer
- (instancetype)initWithName:(NSString *)aName script:(NSUserAppleScriptTask *)aScript {
    self = [super init];
    if (self) {
        uniqueID = [NSString uniqueString];
        name = aName;
        script = aScript;
        field = nil;
        oldValues = nil;
        values = nil;
        cancelled = NO;
        document = nil;
	}
	return self;
}

- (NSString *)description {
    return [NSString stringWithFormat:@"<%@: name=%@, uniqueID=%@>", [self class], name, uniqueID];
}

- (void)runWithPublications:(NSArray *)items completionHandler:(void (^)(BOOL cancelled))handler {
    BDSKPRECONDITION(script != nil);
    
    NSAppleEventDescriptor *targetAddress = [NSAppleEventDescriptor descriptorWithProcessIdentifier:[[NSProcessInfo processInfo] processIdentifier]];
    NSAppleEventDescriptor *appleEvent = [NSAppleEventDescriptor appleEventWithEventClass:kBDSKBibdeskSuite eventID:kBDSKPerformBibdeskAction targetDescriptor:targetAddress returnID:kAutoGenerateReturnID transactionID:kAnyTransactionID];
    [appleEvent setParamDescriptor:[items ?: [NSNull null] aeDescriptorValue] forKeyword:keyDirectObject];
    [appleEvent setParamDescriptor:[self aeDescriptorValue] forKeyword:kBDSKPrepositionForScriptHook];

    if (scriptHooks == nil)
        scriptHooks = [[NSMutableDictionary alloc] init];
    [scriptHooks setObject:self forKey:uniqueID];
    
    [script executeWithAppleEvent:appleEvent completionHandler:^(NSAppleEventDescriptor *result, NSError *error){
        if (error)
            NSLog(@"Error executing %@: %@", self, error);
        dispatch_async(dispatch_get_main_queue(), ^{
            // cleanup
            [scriptHooks removeObjectForKey:uniqueID];
            if (handler) handler(cancelled);
        });
    }];
}

@end
