//
//  BDSKScriptGroup.m
//  Bibdesk
//
//  Created by Christiaan Hofman on 10/19/06.
/*
 This software is Copyright (c) 2006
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

#import "BDSKScriptGroup.h"
#import "NSAppleEventDescriptor_BDSKExtensions.h"
#import "BDSKBibTeXParser.h"
#import "BDSKStringParser.h"
#import "NSString_BDSKExtensions.h"
#import "NSImage_BDSKExtensions.h"
#import "BDSKAppController.h"
#import "NSError_BDSKExtensions.h"
#import "NSFileManager_BDSKExtensions.h"
#import "NSScanner_BDSKExtensions.h"
#import "BibItem.h"
#import "BDSKPublicationsArray.h"
#import "NSWorkspace_BDSKExtensions.h"
#import "BDSKTask.h"
#import "BDSKMacroResolver.h"
#import "NSObject_BDSKExtensions.h"
#import "NSDate_BDSKExtensions.h"

#define kASSubroutineEvent 'psbr'
#define kASAppleScriptSuite 'ascr'
#define keyASSubroutineName 'snam'

#define APPLESCRIPT_HANDLER_NAME @"main"

#define BDSKScriptGroupRunLoopMode @"BDSKScriptGroupRunLoopMode"

@interface BDSKScriptGroup ()

- (void)handleApplicationWillTerminate:(NSNotification *)aNotification;

- (void)runShellScript;
- (void)runAppleScript;

- (void)scriptDidFinishWithResult:(NSString *)outputString;
- (void)scriptDidFailWithError:(NSError *)error;

@end

#pragma mark -

@implementation BDSKScriptGroup

@synthesize scriptPath, scriptArguments, scriptType;

// old designated initializer
- (instancetype)initWithName:(NSString *)aName;
{
    self = nil;
    return self;
}

- (instancetype)initWithScriptPath:(NSString *)path scriptArguments:(NSString *)arguments;
{
    return [self initWithName:nil scriptPath:path scriptArguments:arguments scriptType:[[NSWorkspace sharedWorkspace] isAppleScriptFileAtPath:path] ? BDSKAppleScriptType : BDSKShellScriptType];
}

// designated initialzer
- (instancetype)initWithName:(NSString *)aName scriptPath:(NSString *)path scriptArguments:(NSString *)arguments scriptType:(BDSKScriptType)type;
{
    NSParameterAssert(path != nil);
    if (aName == nil)
        aName = [[path lastPathComponent] stringByDeletingPathExtension];
    if(self = [super initWithName:aName]){
        scriptPath = path;
        scriptArguments = arguments;
        scriptType = type;
        
        argsArray = nil;
        isRetrieving = NO;
        failedDownload = NO;
        
        workingDirPath = [[[NSFileManager defaultManager] uniqueTemporaryDirectoryURLWithBasename:@""] path];
        [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(handleApplicationWillTerminate:) name:NSApplicationWillTerminateNotification object:nil];
    }
    return self;
}

- (instancetype)initWithDictionary:(NSDictionary *)groupDict {
    NSString *aName = [[groupDict objectForKey:@"group name"] stringByUnescapingGroupPlistEntities];
    NSString *aPath = [[groupDict objectForKey:@"script path"] stringByUnescapingGroupPlistEntities];
    NSString *anArguments = [[groupDict objectForKey:@"script arguments"] stringByUnescapingGroupPlistEntities];
    BDSKScriptType aType = [[groupDict objectForKey:@"script type"] integerValue];
    self = [self initWithName:aName scriptPath:aPath scriptArguments:anArguments scriptType:aType];
    return self;
}

- (NSDictionary *)dictionaryValue {
    NSString *aName = [[[self name] description] stringByEscapingGroupPlistEntities];
    NSString *aPath = [[self scriptPath] stringByEscapingGroupPlistEntities];
    NSString *anArgs = [[self scriptArguments] stringByEscapingGroupPlistEntities];
    NSNumber *aType = [NSNumber numberWithInteger:[self scriptType]];
    return [NSDictionary dictionaryWithObjectsAndKeys:aName, @"group name", aPath, @"script path", anArgs, @"script arguments", aType, @"script type", nil];
}

- (id)copyWithZone:(NSZone *)aZone {
	return [[[self class] alloc] initWithName:name scriptPath:scriptPath scriptArguments:scriptArguments scriptType:scriptType];
}

- (void)dealloc;
{
    [[self class] cancelPreviousPerformRequestsWithTarget:self selector:@selector(refresh) object:nil];
    // should always be on the main thread, see BibDocument, but be sure
    if (workingDirPath) {
        NSFileManager *fm = [NSThread isMainThread] ? [NSFileManager defaultManager] : [[NSFileManager alloc] init];
        [fm cleanupTemporaryDirectoryAtURL:[NSURL fileURLWithPath:workingDirPath isDirectory:YES]];
        workingDirPath = nil;
        [[NSNotificationCenter defaultCenter] removeObserver:self];
    }
    if (currentTask)
        BDSKENSURE_MAIN_THREAD( [currentTask terminate]; );
}

- (NSString *)description;
{
    return [NSString stringWithFormat:@"<%@ %p>: {\n\t\tname: %@\n\tscript path: %@\n }", [self class], self, name, scriptPath];
}

- (void)handleApplicationWillTerminate:(NSNotification *)aNotification{
    [[NSNotificationCenter defaultCenter] removeObserver:self];
    [self stopRetrieving];
    [[NSFileManager defaultManager] cleanupTemporaryDirectoryAtURL:[NSURL fileURLWithPath:workingDirPath isDirectory:YES]];
    workingDirPath = nil;
}

- (void)refreshCoalescing {
    [self performSelectorOnce:@selector(refresh) withObject:nil afterDelay:0.0];
}

#pragma mark Accessors

- (BOOL)isRetrieving { return isRetrieving; }

- (BOOL)failedDownload { return failedDownload; }

- (void)setScriptPath:(NSString *)newPath;
{
    if (newPath != scriptPath) {
		[(BDSKScriptGroup *)[[self undoManager] prepareWithInvocationTarget:self] setScriptPath:scriptPath];
        scriptPath = newPath;
        
        [self refreshCoalescing];
    }
}

- (void)setScriptArguments:(NSString *)newArguments;
{
    if (newArguments != scriptArguments) {
		[(BDSKScriptGroup *)[[self undoManager] prepareWithInvocationTarget:self] setScriptArguments:scriptArguments];
        scriptArguments = newArguments;
        
        argsArray = nil;
        
        [self refreshCoalescing];
    }
}

- (void)setScriptType:(BDSKScriptType)newType;
{
    if (newType != scriptType) {
		[(BDSKScriptGroup *)[[self undoManager] prepareWithInvocationTarget:self] setScriptType:scriptType];
        scriptType = newType;
        
        argsArray = nil;
        
        [self refreshCoalescing];
    }
}

// BDSKGroup overrides

- (NSImage *)icon {
    static NSImage *icon = nil;
    if (icon == nil) {
        NSImage *image = [NSImage imageNamed:@"scriptGroup"];
        icon = [[NSImage alloc] initSmallBitmapWithDrawingHandler:^(NSRect rect){
            [image drawInRect:rect fromRect:NSZeroRect operation:NSCompositingOperationCopy fraction:1.0];
        }];
        [icon setAccessibilityDescription:NSLocalizedString(@"script group", @"Accessibility description")];
    }
    return icon;
}

- (BDSKGroupType)groupType { return BDSKScriptGroupType; }

#pragma mark Running the script

- (void)retrievePublications;
{
    BOOL isDir = NO;
    NSString *standardizedPath = [scriptPath stringByStandardizingPath];
    
    isRetrieving = NO;
    failedDownload = NO;
    
    if([[NSFileManager defaultManager] fileExistsAtPath:standardizedPath isDirectory:&isDir] == NO || isDir){
        NSMutableDictionary *userInfo = [NSMutableDictionary dictionary];
        if (isDir)
            [userInfo setValue:NSLocalizedString(@"Script path points to a directory instead of a file", @"Error description") forKey:NSLocalizedDescriptionKey];
        else
            [userInfo setValue:NSLocalizedString(@"The script path points to a file that does not exist", @"Error description") forKey:NSLocalizedDescriptionKey];
        [userInfo setValue:standardizedPath forKey:NSFilePathErrorKey];
        NSError *error = [NSError localErrorWithCode:kBDSKFileNotFound userInfo:userInfo];
        [self scriptDidFailWithError:error];
        // redraw and stop spinner
        [self notifyUpdate];
    } else if (scriptType == BDSKShellScriptType) {
        [self runShellScript];
    } else if (scriptType == BDSKAppleScriptType) {
        [self runAppleScript];
    }
}

- (void)scriptDidFinishWithResult:(NSString *)outputString;
{
    NSParameterAssert([NSThread isMainThread]);
    NSParameterAssert(NO == failedDownload);
    isRetrieving = NO;
    NSError *error = nil;
    
    NSArray *pubs = nil;
    BDSKStringType type = [outputString contentStringType];
    BOOL isNew = NO;
    if (type == BDSKStringTypeNoKeyBibTeX) {
        outputString = [outputString stringWithPhoneyCiteKeys:[BibItem placeholderCiteKey]];
        type = BDSKStringTypeBibTeX;
        isNew = YES;
    }
    NSMapTable *macros = nil;
    
    if (type == BDSKStringTypeBibTeX) {
        pubs = [BDSKBibTeXParser itemsFromData:[outputString dataUsingEncoding:NSUTF8StringEncoding] macros:&macros filePath:@"" owner:self encoding:NSUTF8StringEncoding error:&error];
        if (isNew || NSNotFound == [pubs indexOfObjectPassingTest:^BOOL(BibItem *pub, NSUInteger i, BOOL *stop){ return nil != [pub dateAdded]; }])
            [BibItem markItemsAsNew:pubs];
    } else if (type != BDSKStringTypeUnknown){
        pubs = [BDSKStringParser itemsFromString:outputString ofType:type error:&error];
    } else {
        error = [NSError localErrorWithCode:kBDSKUnknownError localizedDescription:NSLocalizedString(@"Script did not return BibTeX", @"Error description")];
    }
    if (pubs == nil || [error isLocalErrorWithCode:kBDSKBibTeXParserFailed]) {
        failedDownload = YES;
        [self setErrorMessage:[error localizedDescription]];
        [[self macroResolver] setMacroDefinitions:nil];
        // redraw and stop spinners
        [self notifyUpdate];
    } else {
        [[self macroResolver] setMacroDefinitions:macros];
        [self setPublications:pubs];
    }
}

- (void)scriptDidFailWithError:(NSError *)error;
{
    NSParameterAssert([NSThread isMainThread]);
    isRetrieving = NO;
    failedDownload = YES;
    [self setErrorMessage:[error localizedDescription]];
    [[self macroResolver] setMacroDefinitions:nil];
    // redraw and stop spinners
    [self notifyUpdate];
}

#pragma mark Shell task

// this method is called from the main thread
- (void)stopRetrieving{
    if([currentTask isRunning])
        [currentTask terminate];
    currentTask = nil;
}

- (void)taskFinished:(NSNotification *)aNote
{
    NSParameterAssert([aNote object] == currentTask);
    
    NSNotificationCenter *nc = [NSNotificationCenter defaultCenter];
    [nc removeObserver:self name:NSTaskDidTerminateNotification object:[aNote object]];

    // now that the task is finished, run the special runloop mode (only one source in this mode)
    SInt32 ret;
    
    do {
        
        // handle the source in this mode immediately
        // any nonzero timeout should be sufficient, since the task has completed and flushed the pipe
        ret = CFRunLoopRunInMode((__bridge CFStringRef)BDSKScriptGroupRunLoopMode, 0.1, FALSE);
        
        // should get this immediately
        if (kCFRunLoopRunFinished == ret || kCFRunLoopRunStopped == ret) {
            break;
        }
        
        // hard timeout, since all I get when a task is terminated is kCFRunLoopRunTimedOut
        if (kCFRunLoopRunTimedOut == ret) {
            break;
        }
        
    } while (kCFRunLoopRunHandledSource == ret);

    NSFileHandle *outputFileHandle = [[currentTask standardOutput] fileHandleForReading];
    [nc removeObserver:self name:NSFileHandleReadToEndOfFileCompletionNotification object:outputFileHandle];
    
    NSString *outputString = [[NSString alloc] initWithData:stdoutData encoding:NSUTF8StringEncoding];
    if(outputString == nil)
        outputString = [[NSString alloc] initWithData:stdoutData encoding:[NSString defaultCStringEncoding]];
    
    NSInteger terminationStatus = [currentTask terminationStatus];
    
    currentTask = nil;

    if (terminationStatus != EXIT_SUCCESS || nil == outputString) {
        NSError *error = [NSError localErrorWithCode:kBDSKUnknownError localizedDescription:NSLocalizedString(@"The script did not return any output", @"Error description")];
        [self scriptDidFailWithError:error];
    } else {
        [self scriptDidFinishWithResult:outputString];
    }
}

- (void)stdoutNowAvailable:(NSNotification *)notification {
    NSData *outputData = [[notification userInfo] objectForKey:NSFileHandleNotificationDataItem];
    if ([outputData length])
        stdoutData = [outputData copy];
}

- (void)runShellScript;
{    
    if (stdoutData) {
        stdoutData = nil;
    }
    
    @try{
        if (argsArray == nil)
            argsArray = [[scriptArguments shellScriptArgumentsArray] copy];
    }
    @catch (id exception) {
        NSError *error = [NSError localErrorWithCode:kBDSKParserFailed localizedDescription:NSLocalizedString(@"Error parsing script arguments", @"Error description") localizedRecoverySuggestion:[exception reason]];
        [self scriptDidFailWithError:error];
        
        // !!! early return here
        return;
    }
    
    NSPipe *outputPipe = [NSPipe pipe];

    // ignore SIGPIPE, as it causes a crash (seems to happen if the binaries don't exist and you try writing to the pipe)
    (void) signal(SIGPIPE, SIG_IGN);
        
    currentTask = [[BDSKTask alloc] init];    
    [currentTask setStandardError:[NSFileHandle fileHandleWithStandardError]];
    [currentTask setLaunchPath:[scriptPath stringByStandardizingPath]];
    [currentTask setCurrentDirectoryPath:workingDirPath];
    [currentTask setStandardOutput:outputPipe];
    if ([argsArray count])
        [currentTask setArguments:argsArray];
    
    NSNotificationCenter *nc = [NSNotificationCenter defaultCenter];
    
    NSFileHandle *outputFileHandle = [outputPipe fileHandleForReading];
    [nc addObserver:self selector:@selector(stdoutNowAvailable:) name:NSFileHandleReadToEndOfFileCompletionNotification object:outputFileHandle];
    [outputFileHandle readToEndOfFileInBackgroundAndNotifyForModes:@[BDSKScriptGroupRunLoopMode]];

    [nc addObserver:self selector:@selector(taskFinished:) name:NSTaskDidTerminateNotification object:currentTask];
    
    [currentTask launch];
    isRetrieving = [currentTask isRunning];
    
    if (NO == isRetrieving) {
        NSError *error = [NSError localErrorWithCode:kBDSKUnknownError localizedDescription:NSLocalizedString(@"Failed to launch shell script", @"Error description")];
        [self scriptDidFailWithError:error];
        currentTask = nil;
    }
    
    // redraw and start spinners
    [self notifyUpdate];
}

#pragma mark AppleScript

- (void)applecriptDidFinishWithResult:(NSAppleEventDescriptor *)resultDesc error:(NSError *)error {
    if (error) {
        NSMutableDictionary *userInfo = [NSMutableDictionary dictionary];
        [userInfo setValue:NSLocalizedString(@"Error executing AppleScript", @"Error description") forKey:NSLocalizedDescriptionKey];
        [userInfo setValue:[error localizedRecoverySuggestion] ?: [error localizedDescription] forKey:NSLocalizedRecoverySuggestionErrorKey];
        NSError *theError = [NSError localErrorWithCode:kBDSKAppleScriptError userInfo:userInfo];
        [self scriptDidFailWithError:theError];
    } else {
        NSString *result = [resultDesc stringValue];
        if ([result isKindOfClass:[NSString class]] == NO) {
            NSError *theError = [NSError localErrorWithCode:kBDSKUnknownError localizedDescription:NSLocalizedString(@"The script did not return any output", @"Error description")];
            [self scriptDidFailWithError:theError];
        } else {
            [self scriptDidFinishWithResult:result];
        }
    }
}

- (void)runAppleScript
{
    NSParameterAssert([NSThread isMainThread]);
    NSError *initError = nil;
    
    NSUserAppleScriptTask *script = [[NSUserAppleScriptTask alloc] initWithURL:[NSURL fileURLWithPath:[scriptPath stringByStandardizingPath] isDirectory:NO] error:&initError];
    
    if (initError) {
        NSMutableDictionary *userInfo = [NSMutableDictionary dictionary];
        [userInfo setValue:NSLocalizedString(@"Unable to load AppleScript", @"Error description") forKey:NSLocalizedDescriptionKey];
        [userInfo setValue:[initError localizedRecoverySuggestion] ?: [initError localizedDescription] forKey:NSLocalizedRecoverySuggestionErrorKey];
        NSError *theError = [NSError localErrorWithCode:kBDSKAppleScriptError userInfo:userInfo];
        [self scriptDidFailWithError:theError];
    } else {
        if (argsArray == nil)
            argsArray = [scriptArguments appleScriptArgumentsArray];
        
        NSAppleEventDescriptor *targetAddress = [NSAppleEventDescriptor descriptorWithProcessIdentifier:[[NSProcessInfo processInfo] processIdentifier]];
        NSAppleEventDescriptor *appleEvent = [NSAppleEventDescriptor appleEventWithEventClass:kASAppleScriptSuite eventID:kASSubroutineEvent targetDescriptor:targetAddress returnID:kAutoGenerateReturnID transactionID:kAnyTransactionID];
        [appleEvent setParamDescriptor:[argsArray aeDescriptorValue] forKeyword:keyDirectObject];
        [appleEvent setParamDescriptor:[APPLESCRIPT_HANDLER_NAME aeDescriptorValue] forKeyword:keyASSubroutineName];
        
        [script executeWithAppleEvent:appleEvent completionHandler:^(NSAppleEventDescriptor *result1, NSError *error1){
            if (result1 == nil && error1 && [argsArray count] == 0) {
                dispatch_async(dispatch_get_main_queue(), ^{
                    NSError *initError2 = nil;
                    NSUserAppleScriptTask *script2 = [[NSUserAppleScriptTask alloc] initWithURL:[NSURL fileURLWithPath:[scriptPath stringByStandardizingPath] isDirectory:NO] error:&initError2];
                    if (initError2) {
                        NSMutableDictionary *userInfo = [NSMutableDictionary dictionary];
                        [userInfo setValue:NSLocalizedString(@"Unable to load AppleScript", @"Error description") forKey:NSLocalizedDescriptionKey];
                        [userInfo setValue:[initError2 localizedRecoverySuggestion] ?: [initError2 localizedDescription] forKey:NSLocalizedRecoverySuggestionErrorKey];
                        NSError *theError = [NSError localErrorWithCode:kBDSKAppleScriptError userInfo:userInfo];
                        [self scriptDidFailWithError:theError];
                    } else {
                        [script2 executeWithAppleEvent:nil completionHandler:^(NSAppleEventDescriptor *result2, NSError *error2){
                            dispatch_async(dispatch_get_main_queue(), ^{
                                [self applecriptDidFinishWithResult:result2 error:error2];
                            });
                        }];
                    }
                });
            } else {
                dispatch_async(dispatch_get_main_queue(), ^{
                    [self applecriptDidFinishWithResult:result1 error:error1];
                });
            }
        }];
        
    }
}    

@end
