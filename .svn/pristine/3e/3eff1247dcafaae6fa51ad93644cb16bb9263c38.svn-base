//
//  BDSKFiler.m
//  BibDesk
//
//  Created by Michael McCracken on Fri Apr 30 2004.
/*
 This software is Copyright (c) 2004
 Michael O. McCracken. All rights reserved.

 Redistribution and use in source and binary forms, with or without
 modification, are permitted provided that the following conditions
 are met:

 - Redistributions of source code must retain the above copyright
   notice, this list of conditions and the following disclaimer.

 - Redistributions in binary form must reproduce the above copyright
    notice, this list of conditions and the following disclaimer in
    the documentation and/or other materials provided with the
    distribution.

 - Neither the name of Michael O. McCracken nor the names of any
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

#import "BDSKFiler.h"
#import "BDSKStringConstants.h"
#import "BibItem.h"
#import "BDSKScriptHook.h"
#import "BibDocument.h"
#import "NSFileManager_BDSKExtensions.h"
#import "BDSKLinkedFile.h"
#import "BDSKPreferenceController.h"
#import "BDSKFilerErrorController.h"
#import "NSString_BDSKExtensions.h"
#import "NSURL_BDSKExtensions.h"

#define BDSKFilerErrorDomain @"BDSKFilerErrorDomain"

NSString * const BDSKFilerFileKey = @"file";
NSString * const BDSKFilerPublicationKey = @"publication";
NSString * const BDSKFilerOldPathKey = @"oldPath";
NSString * const BDSKFilerNewPathKey = @"path";
NSString * const BDSKFilerStatusKey = @"status";
NSString * const BDSKFilerFlagKey = @"flag";
NSString * const BDSKFilerFixKey = @"fix";

@implementation BDSKFiler

@synthesize progressIndicator;

static BDSKFiler *sharedFiler = nil;

+ (BDSKFiler *)sharedFiler{
	if (sharedFiler == nil)
		sharedFiler = [[BDSKFiler alloc] init];
	return sharedFiler;
}

- (instancetype)initWithWindow:(NSWindow *)window {
    BDSKPRECONDITION(sharedFiler == nil);
    self = [super initWithWindow:nil];
    return self;
}

- (NSString *)windowNibName {
    return @"AutoFileProgress";
}

#pragma mark Auto file methods

- (BOOL)checkPapersFolder {
	NSString *papersFolderPath = [[NSUserDefaults standardUserDefaults] stringForKey:BDSKPapersFolderPathKey];

	if (NO == [NSString isEmptyString:papersFolderPath]) {
        NSFileManager *fm = [NSFileManager defaultManager];
        BOOL isDir, exists;
        
        papersFolderPath = [[[NSURL fileURLWithPath:[papersFolderPath stringByStandardizingPath] isDirectory:YES] fileURLByResolvingAliases] path];
        exists = [fm fileExistsAtPath:papersFolderPath isDirectory:&isDir];
        if (exists == NO)
            isDir = exists = [fm createDirectoryAtPath:papersFolderPath withIntermediateDirectories:YES attributes:nil error:NULL];
        
        if (exists == NO || isDir == NO) {
            // The directory isn't there or isn't a directory, so pop up an alert.
            NSAlert *alert = [[NSAlert alloc] init];
            [alert setMessageText:NSLocalizedString(@"Papers Folder doesn't exist", @"Message in alert dialog when unable to find Papers Folder")];
            [alert setInformativeText:NSLocalizedString(@"The Papers Folder you've chosen either doesn't exist or isn't a folder. Any files you have dragged in will be linked to in their original location. Press \"Go to Preferences\" to set the Papers Folder.", @"Informative text in alert dialog")];
            [alert addButtonWithTitle:NSLocalizedString(@"OK", @"Button title")];
            [alert addButtonWithTitle:NSLocalizedString(@"Go to Preferences", @"Button title")];
            if ([alert runModal] == NSAlertSecondButtonReturn){
                [[BDSKPreferenceController sharedPreferenceController] showWindow:self];
                [[BDSKPreferenceController sharedPreferenceController] selectPaneWithIdentifier:@"edu.ucsd.cs.mmccrack.bibdesk.prefpane.autofile"];
            }
            return NO;
        }
	}
    return YES;
}

- (void)autoFileLinkedFiles:(NSArray *)papers fromDocument:(BibDocument *)doc check:(BOOL)check actionName:(NSString *)actionName {
    if ([self checkPapersFolder] == NO)
        return;
    
    BDSKFilerOptions options = BDSKAutoFileOptionGenerate;
    if (check) options |= BDSKAutoFileOptionCheckComplete;
    
    NSMutableArray *paperInfos = [NSMutableArray arrayWithCapacity:[papers count]];
    for (BDSKLinkedFile *file in papers)
        [paperInfos addObject:[NSDictionary dictionaryWithObjectsAndKeys:file, BDSKFilerFileKey, [file delegate], BDSKFilerPublicationKey, nil]];
    
    [self movePapers:paperInfos forField:BDSKLocalFileString fromDocument:doc options:options actionName:actionName];
}

- (void)autoFileItems:(NSArray *)items forField:(NSString *)field fromDocument:(BibDocument *)doc check:(BOOL)check actionName:(NSString *)actionName {
    if ([self checkPapersFolder] == NO)
        return;
    
    BDSKFilerOptions options = BDSKAutoFileOptionGenerate;
    if (check) options |= BDSKAutoFileOptionCheckComplete;
    
    NSMutableArray *paperInfos = [NSMutableArray arrayWithCapacity:[items count]];
    for (BibItem *item in items)
        [paperInfos addObject:@{BDSKFilerPublicationKey:item}];
    
    [self movePapers:paperInfos forField:field fromDocument:doc options:options actionName:actionName];
}

- (void)queuePendingFiling:(void (^)(void))pending {
    if (pendingFilings == nil)
        pendingFilings = [[NSMutableArray alloc] init];
    [pendingFilings addObject:[pending copy]];
}

- (void)runPendingFilingIfNeeded {
    if ([pendingFilings count] > 0) {
        dispatch_async(dispatch_get_main_queue(), (dispatch_block_t)[pendingFilings firstObject]);
        [pendingFilings removeObjectAtIndex:0];
    }
}

- (void)movePapers:(NSArray *)paperInfos forField:(NSString *)field fromDocument:(BibDocument *)doc options:(BDSKFilerOptions)options actionName:(NSString *)actionName {
    NSInteger numberOfPapers = [paperInfos count];
    
    if (numberOfPapers == 0)
        return;
    
    if (filing) {
        [self queuePendingFiling:^{
            [self movePapers:paperInfos forField:field fromDocument:doc options:options actionName:actionName];
        }];
        return;
    }
    
    filing = YES;
    
    NSMutableArray *fileInfoDicts = [NSMutableArray arrayWithCapacity:numberOfPapers];
    NSMutableArray *errorInfoDicts = [NSMutableArray arrayWithCapacity:5];
    
    BOOL isLinkedFiles = [field isEqualToString:BDSKLocalFileString];
    
	if (numberOfPapers > 1) {
        [self window];
		[progressIndicator setMaxValue:numberOfPapers];
		[progressIndicator setDoubleValue:0.0];
        [[self window] orderFront:nil];
	}
	
    __weak __block void (^weakFilePaperInfo)(NSInteger);
    void (^filePaperInfo)(NSInteger);
    
    weakFilePaperInfo = filePaperInfo = ^(NSInteger i){
        
        if (i < numberOfPapers) {
            // file the i'th paper
            
            id paperInfo = [paperInfos objectAtIndex:i];
            BDSKLinkedFile *file = [paperInfo valueForKey:BDSKFilerFileKey];
            BibItem *pub = [paperInfo valueForKey:BDSKFilerPublicationKey] ?: [file delegate];
            BDSKFilerError ignoredError = (options & BDSKAutoFileOptionForce) ? [[paperInfo valueForKey:BDSKFilerFlagKey] integerValue] : BDSKFilerErrorNone;
            NSString *oldPath = nil;
            NSString *newPath = nil;
            
            BDSKASSERT(pub != nil);
            
            if ((options & BDSKAutoFileOptionGenerate) == 0) // new path provided, e.g. undo
                newPath = [paperInfo valueForKey:BDSKFilerNewPathKey];
            else if (isLinkedFiles) // initial auto file of file
                newPath = [[pub suggestedURLForLinkedFile:file] path];
            else // initial auto file of field
                newPath = [[pub suggestedURLForField:field] path];
            if (isLinkedFiles)
                oldPath = [file path];
            else if ((options & BDSKAutoFileOptionUndo))
                oldPath = [paperInfo valueForKey:BDSKFilerOldPathKey];
            else
                oldPath = [[pub localFileURLForField:field] path];
        
            if (numberOfPapers > 1) {
                [progressIndicator incrementBy:1.0];
                [progressIndicator displayIfNeeded];
            }
        
            if ([NSString isEmptyString:oldPath]) {
                
                if (isLinkedFiles)
                    [pub removeFileToBeFiled:file];
                
            } else {
            
                NSMutableDictionary *info = [NSMutableDictionary dictionaryWithCapacity:7];
                [info setValue:pub forKey:BDSKFilerPublicationKey];
                [info setValue:file forKey:BDSKFilerFileKey];
                [info setValue:oldPath forKey:BDSKFilerOldPathKey];
                [info setValue:newPath forKey:BDSKFilerNewPathKey];
                
                if ((options & BDSKAutoFileOptionCheckComplete) && (ignoredError & BDSKFilerErrorIncompleteFields) == 0 && NO == (isLinkedFiles ? [pub canSetURLForLinkedFile:file] : [pub canSetURLForField:field])) {
                    
                    [info setValue:NSLocalizedString(@"Incomplete information to generate file name.",@"") forKey:BDSKFilerStatusKey];
                    [info setValue:[NSNumber numberWithInteger:ignoredError | BDSKFilerErrorIncompleteFields] forKey:BDSKFilerFlagKey];
                    [info setValue:NSLocalizedString(@"Move anyway.",@"") forKey:BDSKFilerFixKey];
                    [errorInfoDicts addObject:info];
                    
                } else if ((ignoredError & BDSKFilerErrorFileNameTooLong) == 0 && [[newPath lastPathComponent] length] > 255) {
                    
                    [info setValue:NSLocalizedString(@"The file name is too long.",@"") forKey:BDSKFilerStatusKey];
                    [info setValue:[NSNumber numberWithInteger:ignoredError | BDSKFilerErrorFileNameTooLong] forKey:BDSKFilerFlagKey];
                    [info setValue:NSLocalizedString(@"Move anyway.",@"") forKey:BDSKFilerFixKey];
                    [errorInfoDicts addObject:info];
                    
                } else if ([NSString isEmptyString:newPath] || [oldPath isEqualToString:newPath]) {
                    
                    if (isLinkedFiles)
                        [pub removeFileToBeFiled:file];
                    else if ([field isEqualToString:BDSKLocalUrlString])
                        [pub setLocalUrlNeedsToBeFiled:NO];
                    
                } else {
                    
                    void (^strongFilePaperInfo)(NSInteger) = weakFilePaperInfo;
                    
                    [doc runScriptHookWithName:BDSKScriptHookNameWillAutoFile
                        forPublications:@[pub]
                        field:field oldValues:@[oldPath] newValues:@[newPath]
                        completionHandler:^(BOOL cancelled){
                        
                        NSDictionary *errorInfo = nil;

                        if (cancelled && (ignoredError & BDSKFilerErrorCancelled) == 0) {
                            
                            [info setValue:NSLocalizedString(@"The move was cancelled.",@"") forKey:BDSKFilerStatusKey];
                            [info setValue:[NSNumber numberWithInteger:ignoredError | BDSKFilerErrorCancelled] forKey:BDSKFilerFlagKey];
                            [info setValue:NSLocalizedString(@"Move anyway.",@"") forKey:BDSKFilerFixKey];
                            [errorInfoDicts addObject:info];

                        } else if (NO == [self moveItemAtURL:[NSURL fileURLWithPath:oldPath isDirectory:NO] toURL:[NSURL fileURLWithPath:newPath isDirectory:NO] ignoring:ignoredError errorInfo:&errorInfo]){
                            
                            [info addEntriesFromDictionary:errorInfo];
                            [errorInfoDicts addObject:info];
                            
                        } else {
                            
                            // switch them as this is used in undo
                            [info setValue:oldPath forKey:BDSKFilerNewPathKey];
                            [info setValue:newPath forKey:BDSKFilerOldPathKey];
                            [fileInfoDicts addObject:info];
                            
                            if (isLinkedFiles) {
                                // this should implicitly notify the pub of a file change
                                [file updateWithPath:newPath];
                            }
                            
                            [doc runScriptHookWithName:BDSKScriptHookNameDidAutoFile
                                forPublications:@[pub]
                                field:field oldValues:@[oldPath] newValues:@[newPath]];
                            
                        }
                        
                        // we always do this even when it failed, to avoid retrying at every edit
                        if (isLinkedFiles)
                            [pub removeFileToBeFiled:file];
                        
                        // file the next one, or finish
                        strongFilePaperInfo(i + 1);
                    }];
                    // filing the next one is done in the completion handler
                    return;
                }
            }
            
            // file the next one, or finish
            weakFilePaperInfo(i + 1);

        } else {
            // we've exhauster the paperInfos array, finish up
            
            if (numberOfPapers > 1)
                [[self window] orderOut:nil];
            
            if ([fileInfoDicts count] > 0) {
                if (isLinkedFiles == NO && (options & BDSKAutoFileOptionUndo) == 0) {
                    // for initial changes to local file fields, set the field now,
                    // so it will be in the same undo group
                    // if this is not an initial move, undo should take care of this
                    for (NSDictionary *info in fileInfoDicts) {
                        // the paths were exchanged for undo
                        [[info objectForKey:BDSKFilerPublicationKey] setField:field toURLValue:[NSURL fileURLWithPath:[info objectForKey:BDSKFilerOldPathKey] isDirectory:NO]];
                    }
                }
                
                [[[doc undoManager] prepareWithInvocationTarget:self] movePapers:fileInfoDicts forField:field fromDocument:doc options:BDSKAutoFileOptionUndo actionName:nil];
                if (actionName)
                    [[doc undoManager] setActionName:actionName];
            }
            
            if ([errorInfoDicts count] > 0) {
                BDSKFilerErrorController *errorController = [[BDSKFilerErrorController alloc] initWithErrors:errorInfoDicts forField:field options:options actionName:actionName];
                [doc addWindowController:errorController];
                [errorController showWindow:nil];
            }
            
            filing = NO;
            
            [self runPendingFilingIfNeeded];
            
            // this balances the copy, avoids a retain cycle
            weakFilePaperInfo = nil;
        }
    };
    
    // file the first paper, this will recursively call the next one
    filePaperInfo(0);
}

#define BDSKFilerErrorFileResolution (1 << 9)

- (BOOL)moveItemAtURL:(NSURL *)fileURL toURL:(NSURL *)newFileURL ignoring:(BDSKFilerError)ignoredError errorInfo:(NSDictionary<NSString *, id> **)errorInfo{
    NSFileManager *fm = [NSFileManager defaultManager];
    NSURL *resolvedURL = nil;
    NSURL *resolvedNewURL = nil;
    NSString *status = nil;
    NSString *fix = nil;
    BDSKFilerError statusFlag = BDSKFilerErrorNone;
    BOOL ignoreMove = NO;
    
    if ((ignoredError & BDSKFilerErrorFileResolution)) {
        // no need to resolve aliases and check for existence
        resolvedURL = fileURL;
        resolvedNewURL = newFileURL;
    } else {
        // filemanager needs aliases resolved for moving and existence checks
        // ...however we want to move aliases, not their targets
        // so we resolve aliases in the path to the containing folder
        resolvedNewURL = [newFileURL fileURLByResolvingAliasesInContainer];
        resolvedURL = [fileURL fileURLByResolvingAliasesInContainer];
        if (resolvedNewURL == nil || resolvedURL == nil) {
            status = NSLocalizedString(@"Unable to resolve aliases in path.", @"AutoFile error message");
            statusFlag = BDSKFilerErrorCannotResolveAlias;
        }else if([resolvedNewURL checkResourceIsReachableAndReturnError:NULL]){
            if([resolvedURL checkResourceIsReachableAndReturnError:NULL]){
                if((ignoredError & BDSKFilerErrorTargetFileExists) != 0){
                    NSURL *backupURL = [fm desktopFileURLWithBasename:[resolvedNewURL lastPathComponent]];
                    if(NO == [self moveItemAtURL:resolvedNewURL toURL:backupURL ignoring:BDSKFilerErrorFileResolution errorInfo:NULL] &&
                        [resolvedNewURL checkResourceIsReachableAndReturnError:NULL] &&
                        ![fm removeItemAtURL:resolvedNewURL error:NULL]){
                        status = NSLocalizedString(@"Unable to remove existing file at target location.", @"AutoFile error message");
                        statusFlag = BDSKFilerErrorTargetFileExists | BDSKFilerErrorCannotRemoveFile;
                        // cleanup: move back backup
                        if(![fm moveItemAtURL:backupURL toURL:resolvedNewURL error:NULL] && [resolvedNewURL checkResourceIsReachableAndReturnError:NULL]){
                            [fm removeItemAtURL:backupURL error:NULL];
                        }
                    }
                }else{
                    if([fm isDeletableFileAtPath:[resolvedNewURL path]]){
                        status = NSLocalizedString(@"File exists at target location.", @"AutoFile error message");
                        fix = NSLocalizedString(@"Overwrite existing file.", @"AutoFile fix");
                    }else{
                        status = NSLocalizedString(@"Undeletable file exists at target location.", @"AutoFile error message");
                    }
                    statusFlag = BDSKFilerErrorTargetFileExists;
                }
            }else if((ignoredError & BDSKFilerErrorSourceFileDoesNotExist) != 0){
                ignoreMove = YES;
            }else{
                status = NSLocalizedString(@"Original file does not exist, file exists at target location.", @"AutoFile error message");
                fix = NSLocalizedString(@"Use existing file at target location.", @"AutoFile fix");
                statusFlag = BDSKFilerErrorSourceFileDoesNotExist | BDSKFilerErrorTargetFileExists;
            }
        }else if(NO == [resolvedURL checkResourceIsReachableAndReturnError:NULL]){
            status = NSLocalizedString(@"Original file does not exist.", @"AutoFile error message");
            statusFlag = BDSKFilerErrorSourceFileDoesNotExist;
        }else if((ignoredError & BDSKFilerErrorCannotMoveFile) == 0 && NO == [fm isDeletableFileAtPath:[resolvedURL path]]){
            status = NSLocalizedString(@"Unable to move read-only file.", @"AutoFile error message");
            fix = NSLocalizedString(@"Copy original file.", @"AutoFile fix");
            statusFlag = BDSKFilerErrorCannotMoveFile;
        }
    }
    if(statusFlag == BDSKFilerErrorNone && ignoreMove == NO){
        // create parent directories if necessary (OmniFoundation)
        if (NO == [fm createPathToURL:resolvedNewURL attributes:nil]) {
            status = NSLocalizedString(@"Unable to create parent directory.", @"AutoFile error message");
            statusFlag = BDSKFilerErrorCannotCreateParent;
        }else{
            NSString *fileType = [[fm attributesOfItemAtPath:[resolvedURL path] error:NULL] fileType];
            if([fileType isEqualToString:NSFileTypeDirectory] && [[NSWorkspace sharedWorkspace] isFilePackageAtPath:[resolvedURL path]] == NO && ignoredError != BDSKFilerErrorCannotMoveFile &&
               [[NSUserDefaults standardUserDefaults] boolForKey:BDSKWarnOnMoveFolderKey]){
                NSAlert *alert = [[NSAlert alloc] init];
                [alert setMessageText:NSLocalizedString(@"Really Move Folder?", @"Message in alert dialog when trying to auto file a folder")];
                [alert setInformativeText:[NSString stringWithFormat:NSLocalizedString(@"AutoFile is about to move the folder \"%@\" to \"%@\". Do you want to move the folder?", @"Informative text in alert dialog"), [fileURL path], [newFileURL path]]];
                [alert addButtonWithTitle:NSLocalizedString(@"Move", @"Button title")];
                [alert addButtonWithTitle:NSLocalizedString(@"Don't Move", @"Button title")];
                [alert setShowsSuppressionButton:YES];
                ignoreMove = (NSAlertSecondButtonReturn == [alert runModal]);
                if([[alert suppressionButton] state] == NSControlStateValueOn)
                    [[NSUserDefaults standardUserDefaults] setBool:NO forKey:BDSKWarnOnMoveFolderKey];
            }
            if(ignoreMove){
                status = NSLocalizedString(@"Shouldn't move folder.", @"AutoFile error message");
                fix = NSLocalizedString(@"Move anyway.", @"AutoFile fix");
                statusFlag = BDSKFilerErrorCannotMoveFile;
            }else if([fileType isEqualToString:NSFileTypeSymbolicLink]){
                // unfortunately NSFileManager cannot reliably move symlinks...
                NSString *pathContent = [fm destinationOfSymbolicLinkAtPath:[resolvedURL path] error:NULL];
                if([pathContent isAbsolutePath] == NO){// it links to a relative path
                    pathContent = [[[[resolvedURL URLByDeletingLastPathComponent] URLByAppendingPathComponent:pathContent isDirectory:NO] URLByStandardizingPath] path];
                    pathContent = [pathContent relativePathFromPath:[[resolvedNewURL path] stringByDeletingLastPathComponent]];
                }
                if(NO == [fm createSymbolicLinkAtURL:resolvedNewURL withDestinationURL:[NSURL fileURLWithPath:pathContent isDirectory:NO] error:NULL]){
                    status = NSLocalizedString(@"Unable to move symbolic link.", @"AutoFile error message");
                    statusFlag = BDSKFilerErrorCannotMoveFile;
                }else if(NO == [fm removeItemAtURL:resolvedURL error:NULL] && (ignoredError & BDSKFilerErrorCannotRemoveFile) == 0){
                    status = NSLocalizedString(@"Unable to remove original.", @"AutoFile error message");
                    fix = NSLocalizedString(@"Copy original file.", @"AutoFile fix");
                    statusFlag = BDSKFilerErrorCannotRemoveFile;
                    //cleanup: remove new file
                    [fm removeItemAtURL:resolvedNewURL error:NULL];
                }
            }else if([fm moveItemAtURL:resolvedURL toURL:resolvedNewURL error:NULL]){
                if([[resolvedURL pathExtension] isCaseInsensitiveEqual:@"pdf"]){
                    NSURL *notesURL = [[resolvedURL URLByDeletingPathExtension] URLByAppendingPathExtension:@"skim"];
                    NSURL *newNotesURL = [[resolvedNewURL URLByDeletingPathExtension] URLByAppendingPathExtension:@"skim"];
                    if([notesURL checkResourceIsReachableAndReturnError:NULL] && [newNotesURL checkResourceIsReachableAndReturnError:NULL] == NO){
                        [fm moveItemAtURL:notesURL toURL:newNotesURL error:NULL];
                    }
                }
            }else if([resolvedNewURL checkResourceIsReachableAndReturnError:NULL]){ // error remove original file
                if((ignoredError & BDSKFilerErrorCannotRemoveFile) == 0){
                    status = NSLocalizedString(@"Unable to remove original file.", @"AutoFile error message");
                    fix = NSLocalizedString(@"Copy original file.", @"AutoFile fix");
                    statusFlag = BDSKFilerErrorCannotRemoveFile;
                    // cleanup: move back
                    if(![fm moveItemAtURL:resolvedNewURL toURL:resolvedURL error:NULL] && [resolvedURL checkResourceIsReachableAndReturnError:NULL]){
                        [fm removeItemAtURL:resolvedNewURL error:NULL];
                    }
                }
            }else{ // other error while moving file
                status = NSLocalizedString(@"Unable to move file.", @"AutoFile error message");
                statusFlag = BDSKFilerErrorCannotMoveFile;
            }
        }
    }
    
    if(statusFlag != BDSKFilerErrorNone){
        if(errorInfo)
            *errorInfo = [NSDictionary dictionaryWithObjectsAndKeys:[NSNumber numberWithInteger:ignoredError | statusFlag], BDSKFilerFlagKey, status, BDSKFilerStatusKey, fix, BDSKFilerFixKey, nil];
        return NO;
    }
    return YES;
}

@end
