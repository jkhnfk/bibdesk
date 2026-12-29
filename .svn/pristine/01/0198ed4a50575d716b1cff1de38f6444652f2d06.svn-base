//
//  NSFileManager_BDSKExtensions.m
//  Bibdesk
//
//  Created by Adam Maxwell on 07/08/05.
//
/*
 This software is Copyright (c) 2005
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
 
/*
 Some methods in this category are copied from OmniFoundation 
 and are subject to the following licence:
 
 Omni Source License 2007

 OPEN PERMISSION TO USE AND REPRODUCE OMNI SOURCE CODE SOFTWARE

 Omni Source Code software is available from The Omni Group on their 
 web site at http://www.omnigroup.com/www.omnigroup.com. 

 Permission is hereby granted, free of charge, to any person obtaining 
 a copy of this software and associated documentation files (the 
 "Software"), to deal in the Software without restriction, including 
 without limitation the rights to use, copy, modify, merge, publish, 
 distribute, sublicense, and/or sell copies of the Software, and to 
 permit persons to whom the Software is furnished to do so, subject to 
 the following conditions:

 Any original copyright notices and this permission notice shall be 
 included in all copies or substantial portions of the Software.

 THE SOFTWARE IS PROVIDED "AS IS" WITHOUT WARRANTY OF ANY KIND, 
 EXPRESS OR IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF 
 MERCHANTABILITY, FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. 
 IN NO EVENT SHALL THE AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY 
 CLAIM, DAMAGES OR OTHER LIABILITY, WHETHER IN AN ACTION OF CONTRACT, 
 TORT OR OTHERWISE, ARISING FROM, OUT OF OR IN CONNECTION WITH THE 
 SOFTWARE OR THE USE OR OTHER DEALINGS IN THE SOFTWARE.
 */

#import "NSFileManager_BDSKExtensions.h"
#import "BDSKStringConstants.h"
#import "NSURL_BDSKExtensions.h"
#import "BDSKVersionNumber.h"
#import "NSError_BDSKExtensions.h"
#import "NSString_BDSKExtensions.h"
#import "NSArray_BDSKExtensions.h"
#import <SkimNotesBase/SkimNotesBase.h>
#import <CoreServices/CoreServices.h>

#define OPEN_META_TAGS_KEY @"com.apple.metadata:kMDItemOMUserTags"
#define OPEN_META_TAG_TIME_KEY @"com.apple.metadata:kMDItemOMUserTagTime"
#define OPEN_META_RATING_KEY @"com.apple.metadata:kMDItemStarRating"

@implementation NSFileManager (BDSKExtensions)

static NSString *temporaryBaseDirectory = nil;
static NSInteger tempDirectoryRetainCount = 0;

- (NSURL *)applicationSupportDirectoryURL{
    
    static NSURL *applicationSupportDirectoryURL = nil;
    
    if(applicationSupportDirectoryURL == nil){
        NSString *path = [NSSearchPathForDirectoriesInDomains(NSApplicationSupportDirectory, NSUserDomainMask, YES) firstObject];
        
        NSString *appName = [[NSBundle mainBundle] objectForInfoDictionaryKey:(__bridge NSString *)kCFBundleNameKey];
        if(appName == nil)
            [NSException raise:NSObjectNotAvailableException format:NSLocalizedString(@"Unable to find CFBundleIdentifier for %@", @"Exception message"), [NSApp description]];
        
        path = [path stringByAppendingPathComponent:appName];
        applicationSupportDirectoryURL = [[NSURL alloc] initFileURLWithPath:path];
        
        // the call to NSSearchPathForDirectoriesInDomains does not create the directory we're looking for
        static BOOL dirExists = NO;
        if(dirExists == NO){
            BOOL pathIsDir;
            dirExists = [self fileExistsAtPath:path isDirectory:&pathIsDir];
            if(dirExists == NO || pathIsDir == NO)
                [self createDirectoryAtPath:path withIntermediateDirectories:YES attributes:nil error:NULL];
            // make sure it was created
            dirExists = [self fileExistsAtPath:path isDirectory:&pathIsDir];
            NSAssert1(dirExists && pathIsDir, @"Unable to create folder %@", path);
        }
    }
    
    return applicationSupportDirectoryURL;
}

- (NSURL *)applicationsDirectoryURL {
    NSURL *applicationsURL = [self URLForDirectory:NSApplicationDirectory inDomain:NSLocalDomainMask appropriateForURL:nil create:NO error:NULL];
    
    if (applicationsURL == nil) {
        applicationsURL = [NSURL fileURLWithPath:@"/Applications" isDirectory:YES];
        BOOL isDir;
        if ([self fileExistsAtPath:[applicationsURL path] isDirectory:&isDir] == NO || isDir == NO) {
            NSLog(@"The system was unable to find your Applications folder.");
            return nil;
        }
    }
    
    return applicationsURL;
}

- (NSURL *)downloadFolderURL;
{
    return [self URLForDirectory:NSDownloadsDirectory inDomain:NSUserDomainMask appropriateForURL:nil create:NO error:NULL];
}

- (NSURL *)chewableItemsFolderURL {
    // chewable items are automatically cleaned up at restart, and it's hidden from the user
    static NSURL *chewableItemsFolderURL = nil;
    if (chewableItemsFolderURL == nil) {
        FSRef chewableRef;
#pragma clang diagnostic push
#pragma clang diagnostic ignored "-Wdeprecated-declarations"
        if (noErr == FSFindFolder(kUserDomain, kChewableItemsFolderType, TRUE, &chewableRef)) {
            NSURL *chewableURL = CFBridgingRelease(CFURLCreateFromFSRef(kCFAllocatorDefault, &chewableRef));
#pragma clang diagnostic pop
            NSString *appName = [[NSBundle mainBundle] objectForInfoDictionaryKey:(__bridge NSString *)kCFBundleNameKey];
            chewableItemsFolderURL = [[chewableURL URLByAppendingPathComponent:appName isDirectory:YES] copy];
            if ([chewableItemsFolderURL checkResourceIsReachableAndReturnError:NULL] == NO)
                [self createDirectoryAtPath:[chewableItemsFolderURL path] withIntermediateDirectories:NO attributes:nil error:NULL];
        }
    }
    return chewableItemsFolderURL;
}

- (NSURL *)latestLyXPipeURL {
    NSURL *appSupportURL = [self URLForDirectory:NSApplicationSupportDirectory inDomain:NSUserDomainMask appropriateForURL:nil create:NO error:NULL];
    NSDirectoryEnumerator *dirEnum = [self enumeratorAtURL:appSupportURL includingPropertiesForKeys:@[NSURLNameKey, NSURLIsDirectoryKey] options:NSDirectoryEnumerationSkipsSubdirectoryDescendants errorHandler:nil];
    NSURL *lyxPipeURL = nil;
    BDSKVersionNumber *version = nil;
    
    for (NSURL *fileURL in dirEnum) {
        NSNumber *isDir = nil;
        [fileURL getResourceValue:&isDir forKey:NSURLIsDirectoryKey error:NULL];
        if ([isDir boolValue]) {
            NSString *fileName = nil;
            [fileURL getResourceValue:&fileName forKey:NSURLNameKey error:NULL];
            if ([fileName hasPrefix:@"LyX"]) {
                NSURL *pipeURL = [fileURL URLByAppendingPathComponent:@".lyxpipe.in" isDirectory:NO];
                if ([pipeURL checkResourceIsReachableAndReturnError:NULL]) {
                    BDSKVersionNumber *fileVersion = [[BDSKVersionNumber alloc] initWithVersionString:([fileName hasPrefix:@"LyX-"] ? [fileName substringFromIndex:4] : @"")];
                    if (version == nil || [fileVersion compare:version] == NSOrderedDescending) {
                        lyxPipeURL = pipeURL;
                        version = fileVersion;
                    }
                }
            }
        }
    }
    if (lyxPipeURL == nil) {
        NSString *pipePath = [[NSHomeDirectory() stringByAppendingPathComponent:@".lyx"] stringByAppendingPathComponent:@"lyxpipe.in"];
        if ([self fileExistsAtPath:pipePath])
            lyxPipeURL = [NSURL fileURLWithPath:pipePath isDirectory:NO];
    }
    return lyxPipeURL;
}

#define SUPPORT_FILE_REVISIONS_FILENAME @"SupportFileRevisions"

- (void)copyRelativePath:(NSString *)fileName fromURL:(NSURL *)fromURL toURL:(NSURL *)toURL revisionHashes:(NSDictionary *)revisionHashes overwrite:(BOOL)overwrite{
    NSURL *sourceURL = [fromURL URLByAppendingPathComponent:fileName isDirectory:NO];
    BOOL isDir = NO;
    if ([self fileExistsAtPath:[sourceURL path] isDirectory:&isDir] == NO)
        return;
    NSURL *targetURL = [toURL URLByAppendingPathComponent:fileName isDirectory:isDir];
    if (isDir) {
        if ([self fileExistsAtPath:[targetURL path] isDirectory:&isDir] == NO) {
            isDir = [self createDirectoryAtURL:targetURL withIntermediateDirectories:NO attributes:nil error:NULL];
        } else if (isDir && overwrite == NO && revisionHashes == nil) {
            revisionHashes = [NSDictionary dictionaryWithContentsOfURL:[[NSBundle mainBundle] URLForResource:SUPPORT_FILE_REVISIONS_FILENAME withExtension:@"plist"] error:NULL];
        }
        if (isDir) {
            for (NSString *file in [self contentsOfDirectoryAtPath:[sourceURL path] error:NULL]) {
                if ([file hasPrefix:@"."] == NO)
                    [self copyRelativePath:[fileName stringByAppendingPathComponent:file] fromURL:fromURL toURL:toURL revisionHashes:revisionHashes overwrite:overwrite];
            }
        }
    } else {
        if ([targetURL checkResourceIsReachableAndReturnError:NULL]) {
            if (overwrite == NO) {
                if (revisionHashes == nil)
                    revisionHashes = [NSDictionary dictionaryWithContentsOfURL:[[NSBundle mainBundle] URLForResource:SUPPORT_FILE_REVISIONS_FILENAME withExtension:@"plist"] error:NULL];
                NSArray *fileRevisionHashes = [revisionHashes objectForKey:fileName];
                if ([fileRevisionHashes count] == 0 || [fileRevisionHashes containsObject:[targetURL md5Hash]] == NO)
                    return;
            }
            [self removeItemAtURL:targetURL error:NULL];
        }
        [self copyItemAtURL:sourceURL toURL:targetURL error:NULL];
    }
}

- (void)copyFileFromSharedSupportToApplicationSupport:(NSString *)fileName overwrite:(BOOL)overwrite{
    [self copyRelativePath:fileName fromURL:[[NSBundle mainBundle] sharedSupportURL] toURL:[self applicationSupportDirectoryURL] revisionHashes:nil overwrite:overwrite];
}

#pragma mark Temporary files and directories

- (NSURL *)temporaryFileURLWithBasename:(NSString *)fileName {
    if ([NSString isEmptyString:fileName])
        fileName = [NSString uniqueString];
    return [self uniqueFileURLWithName:fileName atURL:[NSURL fileURLWithPath:temporaryBaseDirectory isDirectory:YES] isDirectory:NO];
}

- (NSURL *)desktopFileURLWithBasename:(NSString *)fileName {
    NSString *desktopDirectory = [NSSearchPathForDirectoriesInDomains(NSDesktopDirectory, NSUserDomainMask, YES) firstObject];
    return [self uniqueFileURLWithName:fileName atURL:[NSURL fileURLWithPath:desktopDirectory isDirectory:YES] isDirectory:NO];
}

- (void)retainTemporaryBaseDirectory {
    // 'retain' the temporaryBaseDirectory, and create if necessary
    ++tempDirectoryRetainCount;
    if (temporaryBaseDirectory == nil) {
        NSString *tempDir = NSTemporaryDirectory();
        if (nil == tempDir) {
            fprintf(stderr, "NSTemporaryDirectory() returned nil in retainTemporaryDirectory\n");
            tempDir = @"/tmp";
        }

        // mkdtemp needs a writable string
        char *template = strdup([[tempDir stringByAppendingPathComponent:@"bibdesk.XXXXXX"] fileSystemRepresentation]);

        // use mkdtemp to avoid race conditions
        const char *tempPath = mkdtemp(template);
        
        if (NULL == tempPath) {
            // if this call fails the OS will probably crap out soon, so there's no point in dying gracefully
            perror("mkdtemp failed");
            exit(1);
        }
        
        temporaryBaseDirectory = CFBridgingRelease(CFStringCreateWithFileSystemRepresentation(NULL, tempPath));
        free(template);
            
        assert(NULL != temporaryBaseDirectory);
    }
}

- (void)releaseTemporaryBaseDirectory {
    // 'release' the temporaryBaseDirectory
    --tempDirectoryRetainCount;
    if (tempDirectoryRetainCount == 0) {
        // clean up when done with temp dir; should never be used after this, but set to nil anyway
        if (temporaryBaseDirectory && NO == [self removeItemAtPath:temporaryBaseDirectory error:NULL])
            NSLog(@"Unable to remove temp directory %@", temporaryBaseDirectory);
        temporaryBaseDirectory = nil;
    }
}

- (void)cleanupTemporaryDirectoryAtURL:(NSURL *)dirURL {
    // if dirURL is nil, this is only called to 'release' the temporaryBaseDirectory
    if (dirURL)
        [self removeItemAtURL:dirURL error:NULL];
    [self releaseTemporaryBaseDirectory];
}

- (NSURL *)uniqueTemporaryDirectoryURLWithBasename:(NSString *)baseName {
    // make sure the temporaryBaseDirectory is created, and 'retain' it
    [self retainTemporaryBaseDirectory];
    
    // if baseName is nil, this is only called to 'retain' the temporaryBaseDirectory
    if (baseName == nil)
        return nil;
    
    if ([baseName isEqualToString:@""])
        baseName = [NSString uniqueString];
    
    NSUInteger i = 0;
    NSURL *fileURL = [NSURL fileURLWithPath:[temporaryBaseDirectory stringByAppendingPathComponent:baseName] isDirectory:YES];
    while ([fileURL checkResourceIsReachableAndReturnError:NULL]) {
        fileURL = [NSURL fileURLWithPath:[temporaryBaseDirectory stringByAppendingPathComponent:[NSString stringWithFormat:@"%@-%lu", baseName, (unsigned long)++i]] isDirectory:YES];
    }
    
    if (NO == [self createDirectoryAtURL:fileURL withIntermediateDirectories:NO attributes:nil error:NULL])
        fileURL = nil;
    
    return fileURL;
}

- (NSURL *)uniqueFileURLWithName:(NSString *)fileName atURL:(NSURL *)directoryURL isDirectory:(BOOL)isDirectory {
    // could expand this path?
    NSParameterAssert([directoryURL isFileURL]);
    NSParameterAssert([fileName isAbsolutePath] == NO);
    NSString *baseName = [fileName stringByDeletingPathExtension];
    NSString *extension = [fileName pathExtension];
    
    // optimistically assume we can just return the sender's guess of /directory/filename
    NSURL *fullURL = [directoryURL URLByAppendingPathComponent:fileName isDirectory:NO];
    NSInteger i = 0;
    
    // this method is always invoked from the main thread, but we don't want multiple threads in temporaryBaseDirectory (which may be passed as directory here); could make the lock conditional, but performance isn't a concern here
    @synchronized(self) {
        // if the file exists, try /directory/filename-i.extension
        while([fullURL checkResourceIsReachableAndReturnError:NULL]) {
            NSString *name = [NSString stringWithFormat:@"%@-%lu", baseName, (unsigned long)++i];
            if (extension)
                name = [name stringByAppendingPathExtension:extension];
            fullURL = [directoryURL URLByAppendingPathComponent:name isDirectory:isDirectory];
        }
    }

	return fullURL;
}

- (NSURL *)uniqueFileURL:(NSURL *)fileURL {
    BOOL isDirectory = [[fileURL absoluteString] hasSuffix:@"/"];
    return [self uniqueFileURLWithName:[fileURL lastPathComponent] atURL:[fileURL URLByDeletingLastPathComponent] isDirectory:isDirectory];
}

#pragma mark Creating paths

- (BOOL)createPathToURL:(NSURL *)fileURL attributes:(NSDictionary *)attributes;
    // Creates any directories needed to be able to create a file at the specified path.  Returns NO on failure.
{
    NSString *directory = [[fileURL URLByDeletingLastPathComponent] path];
    BOOL isDir;
    BOOL success = NO;
    if ([directory length] == 0)
        success = YES;
    else if ([self fileExistsAtPath:directory isDirectory:&isDir] == NO)
        success = [self createDirectoryAtPath:directory withIntermediateDirectories:YES attributes:attributes error:NULL];
    else if (isDir)
        success = YES;
    return success;
}

#pragma mark Spotlight support
    
- (NSURL *)spotlightCacheFolderURLByCreating:(NSError **)anError{
    
    NSURL *cacheURL = [self URLForDirectory:NSCachesDirectory inDomain:NSUserDomainMask appropriateForURL:nil create:NO error:NULL];
    cacheURL = [[cacheURL URLByAppendingPathComponent:@"Metadata" isDirectory:YES] URLByAppendingPathComponent:[[NSBundle mainBundle] bundleIdentifier] isDirectory:YES];
    
    BOOL dirExists = YES;
    
    if (NO == [cacheURL checkResourceIsReachableAndReturnError:NULL])
        dirExists = [self createDirectoryAtPath:[cacheURL path] withIntermediateDirectories:YES attributes:nil error:NULL];

    if(dirExists == NO && anError != nil){
        *anError = [NSError errorWithDomain:NSCocoaErrorDomain code:NSFileWriteUnknownError userInfo:[NSDictionary dictionaryWithObjectsAndKeys:[cacheURL path], NSFilePathErrorKey, NSLocalizedString(@"Unable to create the cache directory.", @"Error description"), NSLocalizedDescriptionKey, nil]];
    }
        
    return cacheURL;
}

- (NSURL *)spotlightCacheFileURLWithCiteKey:(NSString *)citeKey;
{
    // We use citeKey as the file's name, since it needs to be unique and static (relatively speaking), so we can overwrite the old cache content with newer content when saving the document.  We replace pathSeparator in paths, as we can't create subdirectories with -[NSDictionary writeToFile:] (currently this is the POSIX path separator).
    NSString *filename = citeKey;
    NSString *pathSeparator = [NSString pathSeparator];
    if([filename rangeOfString:pathSeparator].length){
        NSMutableString *mutableFilename = [filename mutableCopy];
        // replace with % as it can't occur in a cite key, so will still be unique
        [mutableFilename replaceOccurrencesOfString:pathSeparator withString:@"%" options:0 range:NSMakeRange(0, [filename length])];
        filename = mutableFilename;
    }
    
    // return nil in case of an empty/nil path
    return [NSString isEmptyString:filename] ? nil : [[self spotlightCacheFolderURLByCreating:NULL] URLByAppendingPathComponent:[filename stringByAppendingPathExtension:@"bdskcache"] isDirectory:NO];
}

- (BOOL)removeSpotlightCacheFileForCiteKey:(NSString *)citeKey;
{
    NSURL *theURL = [self spotlightCacheFileURLWithCiteKey:citeKey];
    return theURL ? [self removeItemAtURL:theURL error:NULL] : NO;
}

#pragma mark Apple String Encoding

- (BOOL)setAppleStringEncoding:(NSStringEncoding)nsEncoding atURL:(NSURL *)fileURL error:(NSError **)error;
{
    NSParameterAssert(0 != nsEncoding);
    CFStringEncoding cfEncoding = CFStringConvertNSStringEncodingToEncoding(nsEncoding);
    CFStringRef name = CFStringConvertEncodingToIANACharSetName(cfEncoding);
    NSString *encodingString = [NSString stringWithFormat:@"%@;%lu", name, (unsigned long)cfEncoding];
    return [[SKNExtendedAttributeManager sharedNoSplitManager] setExtendedAttributeNamed:@"com.apple.TextEncoding" toValue:[encodingString dataUsingEncoding:NSUTF8StringEncoding] atPath:[fileURL path] options:0 error:error];
}

- (NSStringEncoding)appleStringEncodingAtURL:(NSURL *)fileURL error:(NSError **)error;
{
    NSData *eaData = [[SKNExtendedAttributeManager sharedNoSplitManager] extendedAttributeNamed:@"com.apple.TextEncoding" atPath:[fileURL path] traverseLink:YES error:error];
    NSString *encodingString = nil;
    
    // IANA charset names should be ASCII, but utf-8 is compatible
    /*
     MACINTOSH;0
     UTF-8;134217984
     UTF-8;
     ;3071
     */
    
    if (nil != eaData)
        encodingString = [[NSString alloc] initWithData:eaData encoding:NSUTF8StringEncoding];
    
    // this is not a valid NSStringEncoding
    NSStringEncoding nsEncoding = 0;
    NSArray *array = nil;
    if (encodingString)
        array = [encodingString componentsSeparatedByString:@";"];
    
    // currently only two elements, but may become arbitrarily long in future
    if ([array count] > 1) {
        CFStringEncoding cfEncoding = [[array objectAtIndex:1] integerValue];
        nsEncoding = CFStringConvertEncodingToNSStringEncoding(cfEncoding);
    }
    else if ([array count] > 0) {
        nsEncoding = [NSString encodingForIANACharSetName:[array firstObject]];
    }
    else if (NULL != error && nil != encodingString /* we read something from EA, but couldn't understand it */) {
        *error = [NSError localErrorWithCode:kBDSKStringEncodingError localizedDescription:NSLocalizedString(@"Unable to interpret com.apple.TextEncoding", @"")];
    }
    
    return nsEncoding;
}

@end
