//
//  BDSKTeXTask.m
//  Bibdesk
//
//  Created by Christiaan Hofman on 6/8/05.
//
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

#import "BDSKTeXTask.h"
#import "NSFileManager_BDSKExtensions.h"
#import "BDSKStringConstants.h"
#import "BDSKAppController.h"
#import "NSString_BDSKExtensions.h"
#import "BDSKPreferenceController.h"

typedef NS_OPTIONS(NSUInteger, BDSKGeneratedType) {
	BDSKGeneratedNoneMask = 0,
	BDSKGeneratedAMSRefsLaTeXMask = 1 << BDSKGenerateAMSRefsLaTeX,
	BDSKGeneratedLaTeXMask = 1 << BDSKGenerateLaTeX,
    BDSKGeneratedAnyLaTeXMask = BDSKGeneratedAMSRefsLaTeXMask | BDSKGeneratedLaTeXMask,
	BDSKGeneratedPDFMask = 1 << BDSKGeneratePDF,
};

@interface BDSKTaskAndGeneratedType : NSObject {
    NSTask *task;
    BDSKGeneratedType generatedType;
}
- (instancetype)initWithTask:(NSTask *)aTask generatedType:(BDSKGeneratedType)type NS_DESIGNATED_INITIALIZER;
@property (nonatomic, readonly) NSTask *task;
@property (nonatomic, readonly) BDSKGeneratedType generatedType;
@end

#pragma mark -

@interface BDSKTeXPath : NSObject
{
    NSString *fullPathWithoutExtension;
}
- (instancetype)initWithBasePath:(NSString *)fullPath NS_DESIGNATED_INITIALIZER;
- (instancetype)init NS_UNAVAILABLE;
@property (nonatomic, readonly) NSString *baseNameWithoutExtension;
@property (nonatomic, readonly) NSString *workingDirectory;
@property (nonatomic, readonly) NSString *texFilePath;
@property (nonatomic, readonly) NSString *bibFilePath;
@property (nonatomic, readonly) NSString *bblFilePath;
@property (nonatomic, readonly) NSString *pdfFilePath;
@property (nonatomic, readonly) NSString *logFilePath;
@property (nonatomic, readonly) NSString *blgFilePath;
@property (nonatomic, readonly) NSString *auxFilePath;
@end

#pragma mark -

@interface BDSKTeXTask ()

- (NSArray *)helperFileURLs;

- (void)writeHelperFiles;
- (BOOL)writeTeXFileForCiteKeys:(NSArray *)citeKeys isLTB:(BOOL)ltb;
- (BOOL)writeBibTeXFile:(NSString *)bibStr;

- (void)removeFilesFromPreviousRun;

- (void)addTaskForGeneratedType:(BDSKGeneratedType)type;

- (BOOL)invokePendingTasks;

- (void)checkTeXPaths;

@end

@implementation BDSKTeXTask

@synthesize delegate;
@dynamic logFileString, laTeXString, PDFData, logFilePath, laTeXFilePath, PDFFilePath, processing;

+ (void)initialize
{
    BDSKINITIALIZE;
    
    [[NSFileManager defaultManager] copyFileFromSharedSupportToApplicationSupport:@"previewTemplate.tex" overwrite:NO];
}

- (instancetype)init{
    return [self initWithFileName:@"tmpbib"];
}

- (instancetype)initWithFileName:(NSString *)fileName{
    self = [super init];
    if (self) {
		
		NSFileManager *fm = [NSFileManager defaultManager];
        NSURL *dirURL = [fm uniqueTemporaryDirectoryURLWithBasename:fileName];
        NSParameterAssert([dirURL checkResourceIsReachableAndReturnError:NULL]);
		texTemplateURL = [[[fm applicationSupportDirectoryURL] URLByAppendingPathComponent:@"previewtemplate.tex" isDirectory:NO] copy];
        
		NSURL *fileURL = [dirURL URLByAppendingPathComponent:fileName isDirectory:NO];
        texPath = [[BDSKTeXPath alloc] initWithBasePath:[fileURL path]];
        
        environment = [[[NSProcessInfo processInfo] environment] copy];
        
        // some users set BIBINPUTS in environment.plist, which will break our preview unless they added "." to the path (bug #1471984)
        NSString *bibinputs = [environment objectForKey:@"BIBINPUTS"];
        if (bibinputs != nil) {
            NSMutableDictionary *env = [environment mutableCopy];
            [env setObject:[NSString stringWithFormat:@"%@:%@", bibinputs, [texPath workingDirectory]] forKey:@"BIBINPUTS"];
            environment = [env copy];
        }
        
		[self writeHelperFiles];
		
		delegate = nil;
        currentTask = nil;
        pendingTasks = [[NSMutableArray alloc] init];
        generatedDataMask = BDSKGeneratedNoneMask;
	}
	return self;
}

- (void)dealloc{
    if (texPath) {
        NSFileManager *fm = [NSThread isMainThread] ? [NSFileManager defaultManager] : [[NSFileManager alloc] init];
        [fm cleanupTemporaryDirectoryAtURL:[NSURL fileURLWithPath:[texPath workingDirectory] isDirectory:YES]];
        texPath = nil;
    }
}

- (NSString *)description{
    NSMutableString *temporaryDescription = [[NSMutableString alloc] initWithString:[super description]];
    [temporaryDescription appendFormat:@" {\nivars:\n\tdelegate = \"%@\"\n\tfile name = \"%@\"\n\ttemplate = \"%@\"\n\tTeX file = \"%@\"\n\tBibTeX file = \"%@\"\n\tTeX binary path = %@\n\tBibTeX binary path = %@\n\tEncoding = \"%@\"\n\tBibTeX style = \"%@\"\n\tHelper files = %@\n\nenvironment:\n\tSHELL = \"%@\"\n\tBIBINPUTS = \"%@\"\n\tBSTINPUTS = \"%@\"\n\tTEXINPUTS = \"%@\"\n\tTEXCONFIG = \"%@\"\n\tTEXMFCONFIG = \"%@\"\n\tPATH = \"%@\" }", delegate, [texPath baseNameWithoutExtension], [texTemplateURL path], [texPath texFilePath], [texPath bibFilePath], [[NSUserDefaults standardUserDefaults] objectForKey:BDSKTeXBinPathKey], [[NSUserDefaults standardUserDefaults] objectForKey:BDSKBibTeXBinPathKey], [NSString localizedNameOfStringEncoding:[[NSUserDefaults standardUserDefaults] integerForKey:BDSKTeXPreviewFileEncodingKey]], [[NSUserDefaults standardUserDefaults] objectForKey:BDSKBibTeXStyleKey], [[self helperFileURLs] description], [environment objectForKey:@"SHELL"], [environment objectForKey:@"BIBINPUTS"], [environment objectForKey:@"BSTINPUTS"], [environment objectForKey:@"TEXINPUTS"], [environment objectForKey:@"TEXCONFIG"], [environment objectForKey:@"TEXMFCONFIG"], [environment objectForKey:@"PATH"]];
    NSString *description = [temporaryDescription copy];
    return description;
}

- (void)cancel {
    [[NSNotificationCenter defaultCenter] removeObserver:self name:NSTaskDidTerminateNotification object:[currentTask task]];
    [[currentTask task] terminate];
    currentTask = nil;
    [pendingTasks removeAllObjects];
}

- (void)terminate {
    [self cancel];
    pendingTasks = nil;
    [[NSFileManager defaultManager] cleanupTemporaryDirectoryAtURL:[NSURL fileURLWithPath:[texPath workingDirectory] isDirectory:YES]];
    texPath = nil;
}

#pragma mark TeX Tasks

- (BOOL)runWithBibTeXString:(NSString *)bibStr citeKeys:(NSArray *)citeKeys generateType:(BDSKGenerateType)generateType{
    static BOOL didCheckTeXPaths = NO;
    if (didCheckTeXPaths == NO) {
        didCheckTeXPaths = YES;
        [self checkTeXPaths];
    }
    
    generatedDataMask = BDSKGeneratedNoneMask;
    
    BOOL success = [self writeTeXFileForCiteKeys:citeKeys isLTB:generateType == BDSKGenerateAMSRefsLaTeX] && [self writeBibTeXFile:bibStr];
    
    if (success) {
        NSParameterAssert([pendingTasks count] == 0);
        
        // nuke the log files in case the run fails without generating new ones (not very likely)
        [self removeFilesFromPreviousRun];
        
        // tasks are launched from the end of pendingTasks, so we add them in opposite order
        // final task generates the requested type, can be pdflatex or bibtex
        [self addTaskForGeneratedType:1 << generateType];
        if (generateType == BDSKGeneratePDF) {
            // pdflatex
            [self addTaskForGeneratedType:BDSKGeneratedNoneMask];
            // bibtex
            [self addTaskForGeneratedType:BDSKGeneratedLaTeXMask];
        }
        // pdflatex
        [self addTaskForGeneratedType:BDSKGeneratedNoneMask];
        
        success = [self invokePendingTasks];
    } else {
        [delegate texTask:self finishedWithResult:success];
    }
    
    return success;
}

#pragma mark Data accessors

- (NSString *)logFileString{
    NSString *logString = nil;
    NSString *blgString = nil;
    // @@ unclear if log files will always be written with ASCII encoding
    // these will be nil if the file doesn't exist
    logString = [NSString stringWithContentsOfFile:[texPath logFilePath] encoding:NSASCIIStringEncoding error:NULL];
    blgString = [NSString stringWithContentsOfFile:[texPath blgFilePath] encoding:NSASCIIStringEncoding error:NULL];
    
    NSMutableString *toReturn = [NSMutableString string];
    [toReturn setString:@"---------- TeX log file ----------\n"];
    [toReturn appendFormat:@"File: \"%@\"\n", [texPath logFilePath]];
    [toReturn appendFormat:@"%@\n\n", logString];
    [toReturn appendString:@"---------- BibTeX log file -------\n"];
    [toReturn appendFormat:@"File: \"%@\"\n", [texPath blgFilePath]];
    [toReturn appendFormat:@"%@\n\n", blgString];
    [toReturn appendString:@"---------- BibDesk info ----------\n"];
    [toReturn appendString:[self description]];
    return toReturn;
}    

// the .bbl file contains either a LaTeX style bilbiography or an Amsrefs ltb style bibliography
// which one was generated depends on the generatedType argument, and can be seen from the generatedDataMask flag
- (NSString *)laTeXString{
    NSString *string = nil;
    if ((generatedDataMask & BDSKGeneratedAnyLaTeXMask)) {
        string = [NSString stringWithContentsOfFile:[texPath bblFilePath] encoding:[[NSUserDefaults standardUserDefaults] integerForKey:BDSKTeXPreviewFileEncodingKey] error:NULL];
        NSUInteger start, end;
        if ((generatedDataMask & BDSKGeneratedLaTeXMask)) {
            start = [string rangeOfString:@"\\bibitem"].location;
            end = [string rangeOfString:@"\\end{thebibliography}" options:NSBackwardsSearch].location;
        } else {
            start = [string rangeOfString:@"\\bib{"].location;
            end = [string rangeOfString:@"\\end{biblist}" options:NSBackwardsSearch].location;
        }
        if (start != NSNotFound && end != NSNotFound)
            string = [string substringWithRange:NSMakeRange(start, end - start)];
    }
    return string;
}

- (NSData *)PDFData{
    return (generatedDataMask & BDSKGeneratedPDFMask) ? [NSData dataWithContentsOfFile:[texPath pdfFilePath]] : nil;
}

- (NSString *)logFilePath{
    return [texPath logFilePath];
}

- (NSString *)laTeXFilePath{
    return (generatedDataMask & BDSKGeneratedAnyLaTeXMask) ? [texPath bblFilePath] : nil;
}

- (NSString *)PDFFilePath{
    return (generatedDataMask & BDSKGeneratedPDFMask) ? [texPath pdfFilePath] : nil;
}

- (BOOL)isProcessing{
    return currentTask != nil;
}

#pragma mark Private

- (NSArray *)helperFileURLs{
    NSFileManager *fm = [NSFileManager defaultManager];
    NSURL *appSupportURL = [fm applicationSupportDirectoryURL];
    NSArray *contents = [fm contentsOfDirectoryAtURL:appSupportURL includingPropertiesForKeys:@[NSURLIsDirectoryKey] options:NSDirectoryEnumerationSkipsHiddenFiles error:NULL];
    NSSet *helperTypes = [NSSet setWithObjects:@"cfg", @"sty", @"bst", nil];
    NSMutableArray *helperFileURLs = [NSMutableArray array];
    
	// copy all user helper files from application support
	for (NSURL *url in contents) {
        NSNumber *isDir = nil;
        [url getResourceValue:&isDir forKey:NSURLIsDirectoryKey error:NULL];
		if ([isDir boolValue] == NO && [helperTypes containsObject:[[url pathExtension]lowercaseString]])
            [helperFileURLs addObject:url];
    }
    return helperFileURLs;
}

- (void)writeHelperFiles{
    NSURL *dstDirURL = [NSURL fileURLWithPath:[texPath workingDirectory] isDirectory:YES];
    NSFileManager *fm = [NSFileManager defaultManager];
    
    for (NSURL *srcURL in [self helperFileURLs]) {
        NSURL *dstURL = [dstDirURL URLByAppendingPathComponent:[srcURL lastPathComponent] isDirectory:NO];
        NSError *error;
        if (NO == [fm copyItemAtURL:srcURL toURL:dstURL error:&error])
            NSLog(@"unable to copy helper file %@ to %@; error %@", [srcURL path], [dstURL path], [error localizedDescription]);
    }
}

- (BOOL)writeTeXFileForCiteKeys:(NSArray *)citeKeys isLTB:(BOOL)ltb{
    
    NSMutableString *texFile = nil;
    NSString *style = [[NSUserDefaults standardUserDefaults] stringForKey:BDSKBibTeXStyleKey];
    NSStringEncoding encoding = [[NSUserDefaults standardUserDefaults] integerForKey:BDSKTeXPreviewFileEncodingKey];
    NSError *error = nil;
    BOOL didWrite = NO;

	if (ltb) {
		texFile = [[NSMutableString alloc] initWithString:@"\\documentclass{article}\n\\usepackage{amsrefs}\n\\begin{document}\n\\nocite{*}\n\\bibliography{<<File>>}\n\\end{document}\n"];
	} else {
		texFile = [[NSMutableString alloc] initWithContentsOfURL:texTemplateURL encoding:encoding error:&error];
    }
    
    if (nil != texFile) {
        
        NSString *keys = citeKeys ? [citeKeys componentsJoinedByString:@","] : @"*";
        
        [texFile replaceOccurrencesOfString:@"<<File>>" withString:[texPath baseNameWithoutExtension] options:NSCaseInsensitiveSearch range:NSMakeRange(0,[texFile length])];
        [texFile replaceOccurrencesOfString:@"<<Style>>" withString:style options:NSCaseInsensitiveSearch range:NSMakeRange(0,[texFile length])];
        if ([texFile rangeOfString:@"<<CiteKeys>>"].length)
            [texFile replaceOccurrencesOfString:@"<<CiteKeys>>" withString:keys options:NSCaseInsensitiveSearch range:NSMakeRange(0,[texFile length])];
        else
            [texFile replaceOccurrencesOfString:@"\\nocite{*}" withString:[NSString stringWithFormat:@"\\nocite{%@}", keys] options:NSCaseInsensitiveSearch range:NSMakeRange(0,[texFile length])];
        
        // overwrites the old tmpbib.tex file, replacing the previous bibliographystyle
        didWrite = [[texFile dataUsingEncoding:encoding] writeToFile:[texPath texFilePath] atomically:YES];
        if(NO == didWrite)
            NSLog(@"error writing TeX file with encoding %@ for task %@", [NSString localizedNameOfStringEncoding:encoding], self);
	
    } else {
        NSLog(@"Unable to read preview template using encoding %@ for task %@", [NSString localizedNameOfStringEncoding:encoding], self);
        NSLog(@"Foundation reported error %@", error);
    }
    
	return didWrite;
}

- (BOOL)writeBibTeXFile:(NSString *)bibStr{
    
    NSStringEncoding encoding = [[NSUserDefaults standardUserDefaults] integerForKey:BDSKTeXPreviewFileEncodingKey];
    NSError *error;
    NSMutableString *bibTemplate = [[NSMutableString alloc] init];
    
    if ([[NSUserDefaults standardUserDefaults] boolForKey:BDSKShouldShareFilesKey]) {
        // this should likely be the same encoding as our other files; presumably it's here because the user can have a default @preamble or something that's relevant?
        NSURL *templateURL = [[[NSFileManager defaultManager] applicationSupportDirectoryURL] URLByAppendingPathComponent:@"template.txt" isDirectory:NO];
        bibTemplate = [[NSMutableString alloc] initWithContentsOfURL:templateURL encoding:encoding error:&error];
        [bibTemplate appendString:@"\n"];
        
        if (nil == bibTemplate) {
            NSLog(@"unable to read file %@ in task %@", [templateURL path], self);
            NSLog(@"Foundation reported error %@", error);
            bibTemplate = [[NSMutableString alloc] init];
        }
    }
    
    [bibTemplate appendString:bibStr];
    [bibTemplate appendString:@"\n"];
    
    BOOL didWrite;
    didWrite = [bibTemplate writeToFile:[texPath bibFilePath] atomically:NO encoding:encoding error:&error];
    if(NO == didWrite) {
        NSLog(@"error writing BibTeX file with encoding %@ for task %@", [NSString localizedNameOfStringEncoding:encoding], self);
        NSLog(@"Foundation reported error %@", error);
    }
	
	return didWrite;
}

- (void)removeFilesFromPreviousRun{
    NSArray *filesToRemove = [NSArray arrayWithObjects:[texPath blgFilePath], [texPath logFilePath], [texPath bblFilePath], [texPath auxFilePath], [texPath pdfFilePath], nil];
    NSFileManager *fm = [NSFileManager defaultManager];
    
    for (NSString *path in filesToRemove)
        [fm removeItemAtPath:path error:NULL];
}

- (void)addTaskForGeneratedType:(BDSKGeneratedType)type {
    NSString *commandKey = nil;
    NSString *extraArg = nil;
    
    if ((type & BDSKGeneratedAnyLaTeXMask)) {
        // This task runs bibtex on our bib file 
        commandKey = BDSKBibTeXBinPathKey;
    } else {
        // This task runs latex on our tex file 
        commandKey = BDSKTeXBinPathKey;
        extraArg = @"-interaction=batchmode";
    }
    
    NSString *command = [[NSUserDefaults standardUserDefaults] stringForKey:commandKey];
    NSString *binPath = command;
    NSMutableArray *arguments = [NSMutableArray array];
    NSUInteger spaceIdx = [command rangeOfString:@" "].location;
    if (spaceIdx != NSNotFound) {
        binPath = [command substringToIndex:spaceIdx];
        [arguments addObjectsFromArray:[[command substringFromIndex:spaceIdx + 1] shellScriptArgumentsArray]];
    }
    if (extraArg && [arguments containsObject:extraArg] == NO)
        [arguments insertObject:extraArg atIndex:0];
    [arguments addObject:[texPath baseNameWithoutExtension]];
    
    // make sure the PATH environment variable is set correctly, including the path for the TeX installation
    NSMutableDictionary *env = [environment mutableCopy];
    NSString *path = [environment objectForKey:@"PATH"];
    NSString *binDir = [binPath stringByDeletingLastPathComponent];
    if ([[path componentsSeparatedByString:@":"] containsObject:binDir] == NO)
        [env setObject:[path stringByAppendingFormat:@":%@", binDir] forKey:@"PATH"];
    
    NSTask *task = [[NSTask alloc] init];
    [task setCurrentDirectoryPath:[texPath workingDirectory]];
    [task setLaunchPath:binPath];
    [task setArguments:arguments];
    [task setEnvironment:env];
    [task setStandardOutput:[NSFileHandle fileHandleWithNullDevice]];
    [task setStandardError:[NSFileHandle fileHandleWithNullDevice]];
    
    BDSKTaskAndGeneratedType *taskAndType = [[BDSKTaskAndGeneratedType alloc] initWithTask:task generatedType:type];
    [pendingTasks addObject:taskAndType];
}

- (void)taskFinished:(NSNotification *)notification{
    NSParameterAssert([notification object] == [currentTask task]);
    [[NSNotificationCenter defaultCenter] removeObserver:self name:NSTaskDidTerminateNotification object:[notification object]];
    [self invokePendingTasks];
}

- (BOOL)invokePendingTasks {
    // initially currentTask is nil, which gives success = YES and leaves generatedDataMask unchanged
    BOOL success = ([[currentTask task] terminationStatus] == 0);
    if (success)
        generatedDataMask |= [currentTask generatedType];
    else
        // avoid launching the remaining tasks; note failure and bail out
        [pendingTasks removeAllObjects];
    
    if ([pendingTasks count] > 0) {
        // previous task succeeded, if present, so run the next one
        currentTask = [pendingTasks lastObject];
        [pendingTasks removeLastObject];
        
        @try {
            [[currentTask task] launch];
            
            [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(taskFinished:) name:NSTaskDidTerminateNotification object:[currentTask task]];
        }
        @catch (id e) {
            currentTask = nil;
            [pendingTasks removeAllObjects];
            success = NO;
            [delegate texTask:self finishedWithResult:success];
        }
    } else {
        // this was the final task in the queue, or the previous one failed
        currentTask = nil;
        [delegate texTask:self finishedWithResult:success];
    }
    return success;
}

- (void)checkTeXPaths {
    NSUserDefaults *sud = [NSUserDefaults standardUserDefaults];
    NSFileManager *fm = [NSFileManager defaultManager];
    NSString *library = [NSSearchPathForDirectoriesInDomains(NSLibraryDirectory, NSLocalDomainMask, YES) lastObject];
    NSString *newTexbinPath = [NSString pathWithComponents:@[library, @"TeX", @"texbin"]];
    NSString *oldTexbinPath = @"/usr/texbin/";
    BOOL isDir = NO;
    
    if ([fm fileExistsAtPath:newTexbinPath isDirectory:&isDir] && isDir) {
        NSString *texCmdPath = [sud stringForKey:BDSKTeXBinPathKey];
        NSString *bibtexCmdPath = [sud stringForKey:BDSKBibTeXBinPathKey];
        
        if ([texCmdPath hasPrefix:oldTexbinPath])
            texCmdPath = [newTexbinPath stringByAppendingPathComponent:[texCmdPath substringFromIndex:[oldTexbinPath length]]];
        else
            texCmdPath = nil;
        if ([bibtexCmdPath hasPrefix:oldTexbinPath])
            bibtexCmdPath = [newTexbinPath stringByAppendingPathComponent:[bibtexCmdPath substringFromIndex:[oldTexbinPath length]]];
        else
            bibtexCmdPath = nil;
        
        if (texCmdPath || bibtexCmdPath) {
            
            NSAlert *alert = [[NSAlert alloc] init];
            [alert setMessageText:NSLocalizedString(@"TeX installation changed", @"Message in alert dialog when detecting old texbin")];
            [alert setInformativeText:NSLocalizedString(@"Your TeX preferences need to be adjusted for new Apple requirements. Would you like to change your TeX programs to their new location in /Library/TeX/texbin, or set them manually in the Preferences?", @"Informative text in alert dialog")];
            [alert addButtonWithTitle:NSLocalizedString(@"Change", @"Button title")];
            [alert addButtonWithTitle:NSLocalizedString(@"Go to Preferences", @"Button title")];
            [alert addButtonWithTitle:NSLocalizedString(@"Cancel", @"Button title")];
            NSInteger rv = [alert runModal];
            
            if (rv == NSAlertFirstButtonReturn) {
                if (texCmdPath)
                    [sud setObject:texCmdPath forKey:BDSKTeXBinPathKey];
                if (bibtexCmdPath)
                    [sud setObject:bibtexCmdPath forKey:BDSKBibTeXBinPathKey];
            } else if (rv == NSAlertSecondButtonReturn) {
                [[BDSKPreferenceController sharedPreferenceController] showWindow:nil];
                [[BDSKPreferenceController sharedPreferenceController] selectPaneWithIdentifier:@"edu.ucsd.cs.mmccrack.bibdesk.prefpane.TeX"];
            }
        }
    }
}

@end

#pragma mark -

@implementation BDSKTeXPath

@dynamic baseNameWithoutExtension, workingDirectory, texFilePath, bibFilePath, bblFilePath, pdfFilePath, logFilePath, blgFilePath, auxFilePath;

- (instancetype)initWithBasePath:(NSString *)fullPath;
{
    self = [super init];
    if (self) {
        // this gives e.g. /tmp/preview/bibpreview, where bibpreview is the basename of all files, and /tmp/preview is the working directory
        fullPathWithoutExtension = [[fullPath stringByStandardizingPath] copy];
        NSParameterAssert(fullPathWithoutExtension);
    }
    return self;
}

- (NSString *)baseNameWithoutExtension { return [fullPathWithoutExtension lastPathComponent]; }
- (NSString *)workingDirectory { return [fullPathWithoutExtension stringByDeletingLastPathComponent]; }
- (NSString *)texFilePath { return [fullPathWithoutExtension stringByAppendingPathExtension:@"tex"]; }
- (NSString *)bibFilePath { return [fullPathWithoutExtension stringByAppendingPathExtension:@"bib"]; }
- (NSString *)bblFilePath { return [fullPathWithoutExtension stringByAppendingPathExtension:@"bbl"]; }
- (NSString *)pdfFilePath { return [fullPathWithoutExtension stringByAppendingPathExtension:@"pdf"]; }
- (NSString *)logFilePath { return [fullPathWithoutExtension stringByAppendingPathExtension:@"log"]; }
- (NSString *)blgFilePath { return [fullPathWithoutExtension stringByAppendingPathExtension:@"blg"]; }
- (NSString *)auxFilePath { return [fullPathWithoutExtension stringByAppendingPathExtension:@"aux"]; }

@end

#pragma mark -

@implementation BDSKTaskAndGeneratedType

@synthesize task, generatedType;

- (instancetype)init {
    return [self initWithTask:nil generatedType:BDSKGeneratedNoneMask];
}

- (instancetype)initWithTask:(NSTask *)aTask generatedType:(BDSKGeneratedType)type {
    self = [super init];
    if (self) {
        task = aTask;
        generatedType = type;
    }
    return self;
}

@end
