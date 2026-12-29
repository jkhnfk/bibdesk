//
//  BDSKFiler.h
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

#import <Cocoa/Cocoa.h>

NS_ASSUME_NONNULL_BEGIN

extern NSString * const BDSKFilerFileKey;
extern NSString * const BDSKFilerPublicationKey;
extern NSString * const BDSKFilerOldPathKey;
extern NSString * const BDSKFilerNewPathKey;
extern NSString * const BDSKFilerStatusKey;
extern NSString * const BDSKFilerFlagKey;
extern NSString * const BDSKFilerFixKey;

@class BibDocument;

typedef NS_OPTIONS(NSInteger, BDSKFilerError) {
	BDSKFilerErrorNone = 0,
	BDSKFilerErrorSourceFileDoesNotExist = 1 << 0,
	BDSKFilerErrorTargetFileExists = 1 << 1,
	BDSKFilerErrorCannotMoveFile = 1 << 2,
	BDSKFilerErrorCannotRemoveFile = 1 << 3,
    BDSKFilerErrorCannotResolveAlias = 1 << 4,
    BDSKFilerErrorCannotCreateParent = 1 << 5,
    BDSKFilerErrorIncompleteFields = 1 << 6,
    BDSKFilerErrorFileNameTooLong = 1 << 7,
    BDSKFilerErrorCancelled = 1 << 8
};

typedef NS_OPTIONS(NSUInteger, BDSKFilerOptions) {
    BDSKAutoFileOptionGenerate = 1 << 0,
    BDSKAutoFileOptionCheckComplete = 1 << 1,
    BDSKAutoFileOptionUndo = 1 << 2,
    BDSKAutoFileOptionForce = 1 << 3
};

@class BibItem, BDSKLinkedFile;

@interface BDSKFiler : NSWindowController {
    NSProgressIndicator *progressIndicator;
    BOOL filing;
    NSMutableArray<NSDictionary<NSString *, id> *> *pendingFilings;
}

@property (class, nonatomic, readonly) BDSKFiler *sharedFiler;

@property (nonatomic, nullable, strong) IBOutlet NSProgressIndicator *progressIndicator;

- (BOOL)checkPapersFolder;

/*!
	@method		autoFileLinkedFiles:fromDocument:check:actionName:
	@abstract	Main auto-file routine to file papers in the Papers folder according to a generated location.
	@param		papers An array of linked files to be auto-filed.
	@param		doc The parent document of the papers. 
	@param		check Boolean determines whether to move only entries with all necessary fields set. 
    @param      actionName The undo action name to use.
	@discussion	This is the main method that should be used to autofile papers.
It calls the necessary methods to do the move and generates the new locations for the papers. 
*/
- (void)autoFileLinkedFiles:(NSArray<BDSKLinkedFile *> *)papers fromDocument:(BibDocument *)doc check:(BOOL)check actionName:(nullable NSString *)actionName;

/*!
 @method        autoFileItems:forField:fromDocument:check:actionName:
 @abstract      Main auto-file routine to file papers for a field in the Papers folder according to a generated location.
 @param        items An array of publications for which files should be auto-filed.
 @param        field The field whose values should be auto-filed
 @param        doc The parent document of the papers.
 @param        check Boolean determines whether to move only entries with all necessary fields set.
 @param        actionName The undo action name to use.
 @discussion    This is the main method that should be used to autofile papers.
 It calls the necessary methods to do the move and generates the new locations for the papers.
 */
- (void)autoFileItems:(NSArray<BibItem *> *)items forField:(NSString *)field fromDocument:(BibDocument *)doc check:(BOOL)check actionName:(nullable NSString *)actionName;

/*!
	@method		movePapers:forField:fromDocument:options:actionName:
	@abstract	Tries to move list of papers from a document.
	@param		paperInfos A list of info dictionaries containing a BibItem, a BDSKLinkedFile and for non-initial autofiles a target path.
	@param		field The field for which to move the linked files.
	@param		doc The parent document of the papers. 
	@param		options Integer, see the AutoFileOption enum for options. 
    @param      actionName The undo action name to use.
	@discussion This is the core method to move files.
It is undoable, but only moves that were succesfull are registered for undo. 
It can handle aliases and symlinks, also when they occur in the middle of the paths. 
Aliases and symlinks are moved unresolved.
BDSKAutoFileOptionGenerate should be used for initial autofile moves, the new path will be generated.
BDSKAutoFileOptionCheckComplete indicates that for initial moves a check will be done whether all required fields are set.
 BDSKAutoFileOptionUndo is passed when this is called by undo.
BDSKAutoFileOptionForce forces moves, even if there may be problems moving the file.
*/
- (void)movePapers:(NSArray<NSDictionary<NSString *, id> *> *)paperInfos forField:(NSString *)field fromDocument:(BibDocument *)doc options:(BDSKFilerOptions)options actionName:(nullable NSString *)actionName;

/*!
	@method		moveItemAtURL:toURL:ignoring:errorInfo:
	@abstract	Extension to -[NSFileManager moveItemAtURL:toURL:error:] which can handle symlinks and aliases, and allows for forcing a move when otherwise move errors occur.
	@param		fileURL The URL to the file to move.
	@param		newFileURL The URL where the file should move to.
	@param		ignoredError Ignore potential errors that may occur forcing the move.
	@param		errorInfo A dictionary containing information about the problem.
	@discussion -
*/
- (BOOL)moveItemAtURL:(NSURL *)fileURL toURL:(NSURL *)newFileURL ignoring:(BDSKFilerError)ignoredError errorInfo:(NSDictionary<NSString *, id> * _Nullable * _Nullable)errorInfo;

@end

NS_ASSUME_NONNULL_END
