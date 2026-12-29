//  BDSKDocumentController.m

//  Created by Christiaan Hofman on 5/31/06.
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

#import "BDSKDocumentController.h"
#import "BDSKStringConstants.h"
#import "BDSKStringEncodingManager.h"
#import "BibDocument.h"
#import "BibDocument_Groups.h"
#import "BibDocument_UI.h"
#import "NSTask_BDSKExtensions.h"
#import "NSArray_BDSKExtensions.h"
#import "NSWorkspace_BDSKExtensions.h"
#import "BDSKTemplate.h"
#import "NSString_BDSKExtensions.h"
#import "NSError_BDSKExtensions.h"
#import "BDSKSearchGroup.h"
#import "BDSKGroupsArray.h"
#import "NSFileManager_BDSKExtensions.h"
#import "BDSKTemplateDocument.h"
#import "BDSKTask.h"
#import "BDSKOpenAccessoryViewController.h"
#import "NSURL_BDSKExtensions.h"
#import "NSScriptCommand_BDSKExtensions.h"
#import "BibItem.h"

#define BDSKOpenTypeKey @"OpenType"
#define BDSKEncodingKey @"Encoding"
#define BDSKFilterKey   @"Filter"

#define BDSKDuplicateKey @"Duplicate"

enum {
    BDSKOpenDefault,
    BDSKOpenUsingPhonyCiteKeys,
    BDSKOpenUsingFilter,
    BDSKOpenTemplate
};

@interface NSDocumentController (BDSKDeprecated)
// we don't want this to be flagged as deprecated, because Apple's replacement using UTIs is too buggy, and there's no replacement for this method
- (NSArray *)fileExtensionsFromType:(NSString *)documentTypeName;
@end

@interface NSDocumentController (BDSKSierraDeclarations)
- (IBAction)newWindowForTab:(id)sender;
@end

@interface BDSKDocumentController ()
- (void)handleWindowDidBecomeMainNotification:(NSNotification *)notification;
@end

@implementation BDSKDocumentController

@synthesize autosavesInPlace, mainDocument;

- (instancetype)init {
    if ((self = [super init]) && didInitialize == NO) {
		[[NSNotificationCenter defaultCenter] addObserver:self
                                                 selector:@selector(handleWindowDidBecomeMainNotification:)
                                                     name:NSWindowDidBecomeMainNotification
                                                   object:nil];
        openType = BDSKOpenDefault;
        
        customOpenSettings = [[NSMutableDictionary alloc] init];
        
        didInitialize = YES;
        
        // we must set this now, as the system may check it very early
        // defaults may not have been registered at this point
        // but the default value is 0, so that is equivalenty to not being set
        autosavesInPlace = 0 == [[NSUserDefaults standardUserDefaults] integerForKey:BDSKAutosaveOptionKey];
    }
    return self;
}

- (BibDocument *)currentBibliographyDocumentAndDisplay:(BOOL)display error:(NSError **)outError {
    // try the subject of the current script command first
    id document = [[[NSScriptCommand currentCommand] subjectSpecifier] objectsByEvaluatingSpecifier];
    if ([document isKindOfClass:[BibDocument class]] == NO) {
        // try the main document first
        document = [self mainDocument];
        if ([document isKindOfClass:[BibDocument class]] == NO) {
            document = nil;
            for (document in [NSApp orderedDocuments])
                if ([document isKindOfClass:[BibDocument class]]) break;
        }
    }
    if (document == nil)
        document = [self openUntitledDocumentAndDisplay:display error:outError];
    else if (display)
        [document showWindows];
    return document;
}

- (void)handleWindowDidBecomeMainNotification:(NSNotification *)notification{
    id currentDocument = [self currentDocument];
    if ([currentDocument isKindOfClass:[BibDocument class]] == NO)
        mainDocument = [[NSApp orderedDocuments] firstObject];
    if(currentDocument && [currentDocument isEqual:mainDocument] == NO){
        mainDocument = currentDocument;
        [[NSNotificationCenter defaultCenter] postNotificationName:BDSKDocumentControllerDidChangeMainDocumentNotification object:self];
    }
}

- (void)addDocument:(id)aDocument{
    [super addDocument:aDocument];
    if(mainDocument == nil){
        mainDocument = [[NSApp orderedDocuments] firstObject];
        [[NSNotificationCenter defaultCenter] postNotificationName:BDSKDocumentControllerDidChangeMainDocumentNotification object:aDocument];
    }
    [[NSNotificationCenter defaultCenter] postNotificationName:BDSKDocumentControllerAddDocumentNotification object:aDocument];
}

- (void)removeDocument:(id)aDocument{
    id doc = aDocument;
    [super removeDocument:aDocument];
    if([mainDocument isEqual:doc]){
        mainDocument = [[NSApp orderedDocuments] firstObject];
        [[NSNotificationCenter defaultCenter] postNotificationName:BDSKDocumentControllerDidChangeMainDocumentNotification object:doc];
    }
    [[NSNotificationCenter defaultCenter] postNotificationName:BDSKDocumentControllerRemoveDocumentNotification object:doc];
}

- (NSStringEncoding)lastSelectedEncodingForURL:(NSURL *)aURL {
    NSNumber *encoding = [[customOpenSettings objectForKey:aURL] objectForKey:BDSKEncodingKey];
    return encoding ? [encoding unsignedIntegerValue] : BDSKNoStringEncoding;
}

- (NSInteger)lastSelectedOpenTypeForURL:(NSURL *)aURL {
    NSNumber *type = [[customOpenSettings objectForKey:aURL] objectForKey:BDSKOpenTypeKey];
    return type ? [type integerValue] : BDSKOpenDefault;
}

- (NSString *)lastSelectedFilterForURL:(NSURL *)aURL {
    return [[customOpenSettings objectForKey:aURL] objectForKey:BDSKFilterKey];
}

- (void)willDuplicateTemplate:(BOOL)isTemplate withEncoding:(NSStringEncoding)encoding {
    NSDictionary *options = [[NSDictionary alloc] initWithObjectsAndKeys:[NSNumber numberWithUnsignedInteger:isTemplate ? BDSKOpenTemplate : BDSKOpenDefault], BDSKOpenTypeKey, [NSNumber numberWithUnsignedInteger:encoding], BDSKEncodingKey, nil];
    [customOpenSettings setObject:options forKey:BDSKDuplicateKey];
}

- (void)noteNewRecentDocument:(NSDocument *)aDocument{
    
    // may need to revisit this for new document classes
    
    if ([aDocument respondsToSelector:@selector(documentStringEncoding)]) {
        BDSKPRECONDITION([aDocument isKindOfClass:[BibDocument class]]);
        
        NSStringEncoding encoding = [(BibDocument *)aDocument documentStringEncoding];
        
        // only add it to the list of recent documents if it can be opened without manually selecting an encoding
        if(encoding == NSASCIIStringEncoding || encoding == [BDSKStringEncodingManager defaultEncoding])
            [super noteNewRecentDocument:aDocument]; 

    }
}

- (IBAction)openDocumentUsingPhonyCiteKeys:(id)sender {
    openType = BDSKOpenUsingPhonyCiteKeys;
    [self openDocument:sender];
}

- (IBAction)openDocumentUsingFilter:(id)sender {
    openType = BDSKOpenUsingFilter;
    [self openDocument:sender];
}

- (IBAction)newTemplateDocument:(id)sender {
    openType = BDSKOpenTemplate;
    [self newDocument:sender];
}

- (IBAction)openTemplateDocument:(id)sender {
    openType = BDSKOpenTemplate;
    [self openDocument:sender];
}

- (IBAction)newTemplateWindowForTab:(id)sender {
    if ([self respondsToSelector:@selector(newWindowForTab:)]) {
        openType = BDSKOpenTemplate;
        [self newWindowForTab:sender];
    }
}

- (BDSKOpenAccessoryViewController *)accessoryControllerForOpenPanel:(NSOpenPanel *)openPanel types:(NSArray **)types {
    NSView *accessoryView = nil;
    BDSKOpenAccessoryViewController *accessoryController = nil;
    
    switch (openType) {
        case BDSKOpenUsingPhonyCiteKeys:
            *types = @[@"bib"];
        case BDSKOpenDefault:
            accessoryController = [[BDSKOpenAccessoryViewController alloc] init];
            accessoryView = [accessoryController openTextEncodingAccessoryView];
            break;
        case BDSKOpenUsingFilter:
            *types = nil;
            accessoryController = [[BDSKOpenAccessoryViewController alloc] init];
            accessoryView = [accessoryController openUsingFilterAccessoryView];
            break;
        case BDSKOpenTemplate:
            *types = @[@"txt", @"rtf"];
            break;
    }
    if (accessoryController) {
        [accessoryController setEncoding:[BDSKStringEncodingManager defaultEncoding]];
        [openPanel setAccessoryView:accessoryView];
        if (openType == BDSKOpenUsingFilter)
            [openPanel setAccessoryViewDisclosed:YES];
    }
    return accessoryController;
}

- (void)openPanel:(NSOpenPanel *)openPanel usingAccessoryController:(BDSKOpenAccessoryViewController *)accessoryController openType:(NSInteger)anOpenType didEndWithResult:(NSInteger)result {
    if (result == NSModalResponseOK) {
        NSMutableDictionary *options = [NSMutableDictionary dictionaryWithObject:[NSNumber numberWithInteger:anOpenType] forKey:BDSKOpenTypeKey];
        
        if (accessoryController) {
            [options setObject:[NSNumber numberWithUnsignedInteger:[accessoryController encoding]] forKey:BDSKEncodingKey]; 
            if (anOpenType == BDSKOpenUsingFilter)
                [options setObject:[accessoryController filterCommand] forKey:BDSKFilterKey];
        } 
        
        for (NSURL *url in [openPanel URLs])
            [customOpenSettings setObject:options forKey:url];
    }
}

- (NSInteger)runModalOpenPanel:(NSOpenPanel *)openPanel forTypes:(NSArray *)extensions {
    BDSKOpenAccessoryViewController *accessoryController = [self accessoryControllerForOpenPanel:openPanel types:&extensions];
    
    NSInteger result = [super runModalOpenPanel:openPanel forTypes:extensions];
    
    [self openPanel:openPanel usingAccessoryController:accessoryController openType:openType didEndWithResult:result];
    
    // reset this in case this was called from openDocumentUsingPhonyCiteKeys:, openDocumentUsingFilter:, or openTemplateDocument:
    openType = BDSKOpenDefault;
    
    return result;
}

- (void)beginOpenPanel:(NSOpenPanel *)openPanel forTypes:(NSArray *)inTypes completionHandler:(void (^)(NSInteger result))completionHandler {
    BDSKOpenAccessoryViewController *accessoryController = [self accessoryControllerForOpenPanel:openPanel types:&inTypes];
    NSInteger currentOpenType = openType;
    
    // reset this in case this was called from openDocumentUsingPhonyCiteKeys:, openDocumentUsingFilter:, or openTemplateDocument:
    openType = BDSKOpenDefault;
    
    [super beginOpenPanel:openPanel forTypes:inTypes completionHandler:^(NSModalResponse result){
            [self openPanel:openPanel usingAccessoryController:accessoryController openType:currentOpenType didEndWithResult:result];
            // delay resetting openType for openTemplateDocument: as the New Document button may be pressed
            if (result == NSModalResponseCancel && currentOpenType == BDSKOpenTemplate) {
                openType = BDSKOpenTemplate;
                dispatch_async(dispatch_get_main_queue(), ^{ openType = BDSKOpenDefault; });
            }
            completionHandler(result);
        }];
}

- (id)makeUntitledDocumentOfType:(NSString *)type error:(NSError **)outError {
    id document = [super makeUntitledDocumentOfType:type error:outError];
    // reset this in case this was called from newTemplateDocumentType:
    openType = BDSKOpenDefault;
    return document;
}

- (id)makeDocumentWithContentsOfURL:(NSURL *)absoluteURL ofType:(NSString *)typeName error:(NSError **)outError {
    id doc = nil;
    NSInteger currentOpenType = [self lastSelectedOpenTypeForURL:absoluteURL];
    if (currentOpenType == BDSKOpenUsingPhonyCiteKeys || currentOpenType == BDSKOpenUsingFilter) {
        NSStringEncoding encoding = [self lastSelectedEncodingForURL:absoluteURL];
        NSString *filteredString = nil;
        
        if (currentOpenType == BDSKOpenUsingPhonyCiteKeys) {
            NSError *error = nil;
            filteredString = [[NSString stringWithContentsOfURL:absoluteURL encoding:encoding error:&error] stringWithPhoneyCiteKeys:[BibItem placeholderCiteKey]];
            if ([NSString isEmptyString:filteredString] && outError)
                *outError = error ?: [NSError localErrorWithCode:kBDSKDocumentOpenError localizedDescription:NSLocalizedString(@"Unable To Open With Phony Cite Keys", @"Error description")];
        } else {
            NSString *filter = [self lastSelectedFilterForURL:absoluteURL];
            if ([NSString isEmptyString:filter]) {
                filteredString = [NSString stringWithContentsOfURL:absoluteURL encoding:encoding error:NULL];
            } else {
                NSData *filteredData = [BDSKTask outputDataFromTaskWithLaunchPath:@"/bin/sh" arguments:@[@"-c", filter] inputData:[NSData dataWithContentsOfURL:absoluteURL]];
                filteredString = [[NSString alloc] initWithData:filteredData encoding:encoding];
            }
            if ([NSString isEmptyString:filteredString] && outError) {
                *outError = [NSError localErrorWithCode:kBDSKDocumentOpenError localizedDescription:NSLocalizedString(@"Unable To Open With Filter", @"Error description") localizedRecoverySuggestion:NSLocalizedString(@"Unable to read the file correctly. Please ensure that the shell command specified for filtering is correct by testing it in Terminal.app.", @"Error description")];
            }
        }
        if ([NSString isEmptyString:filteredString] == NO) {
            NSString *tmpFileName = [[[absoluteURL lastPathComponent] stringByDeletingPathExtension] stringByAppendingPathExtension:@"bib"];
            NSURL *tmpFileURL = [[NSFileManager defaultManager] temporaryFileURLWithBasename:tmpFileName];
            
            if ([filteredString writeToURL:tmpFileURL atomically:YES encoding:encoding error:outError]) {
                if ((doc = [self makeDocumentForURL:nil withContentsOfURL:tmpFileURL ofType:BDSKBibTeXDocumentType error:outError])) {
                    NSArray *displayNames = [[self documents] valueForKey:@"displayName"];
                    NSString *displayName = [tmpFileName stringByDeletingPathExtension];
                    NSInteger i = 1;
                    while ([displayNames containsObject:displayName])
                        displayName = [NSString stringWithFormat:@"%@ %ld", [tmpFileName stringByDeletingPathExtension], ++i];
                    [doc setDisplayName:displayName];
                    [(BibDocument *)doc markAsImported];
                }
                [[NSFileManager defaultManager] removeItemAtPath:[tmpFileURL path] error:NULL];
            }
        }
    } else {
        doc = [super makeDocumentWithContentsOfURL:[absoluteURL filePathURL] ofType:typeName error:outError];
    }
    return doc;
}

- (void)openDocumentWithContentsOfURL:(NSURL *)absoluteURL display:(BOOL)displayDocument completionHandler:(void (^)(NSDocument *document, BOOL documentWasAlreadyOpen, NSError *error))completionHandler {
    
    // Get the search string keyword if available (Spotlight passes this)
    NSAppleEventDescriptor *event = [[NSAppleEventManager sharedAppleEventManager] currentAppleEvent];
    NSString *searchString = nil;
    
    if([event eventID] == kAEOpenDocuments) {
        searchString = [[event descriptorForKeyword:keyAESearchText] stringValue];
        if ([searchString length] < 2){
            searchString = nil;
        } else {
            if ([searchString length] > 2 && [searchString characterAtIndex:0] == '"' && [searchString characterAtIndex:[searchString length] - 1] == '"') {
                //strip quotes
                searchString = [searchString substringWithRange:NSMakeRange(1, [searchString length] - 2)];
            } else {
                // strip extra search criteria
                NSRange range = [searchString rangeOfString:@":"];
                if (range.location != NSNotFound) {
                    range = [searchString rangeOfCharacterFromSet:[NSCharacterSet whitespaceCharacterSet] options:NSBackwardsSearch range:NSMakeRange(0, range.location)];
                    if (range.location != NSNotFound && range.location > 0)
                        searchString = [searchString substringWithRange:NSMakeRange(0, range.location)];
                }
            }
        }
    }
    
    NSString *theUTI = [[NSWorkspace sharedWorkspace] typeOfFile:[[[absoluteURL path] stringByStandardizingPath] stringByResolvingSymlinksInPath] error:NULL];
    
    if ([theUTI isEqualToUTI:@"net.sourceforge.bibdesk.bdskcache"]) {
        
        NSDictionary *dictionary = [NSDictionary dictionaryWithContentsOfURL:absoluteURL error:NULL];
        NSURL *fileURL = [NSURL fileURLWithAliasData:[dictionary valueForKey:@"FileAlias"] bookmarkData:[dictionary valueForKey:@"FileBookmark"]];
        
        // if the alias didn't work, let's see if we have a filepath key...
        if (fileURL == nil) {
            NSString *path = [dictionary valueForKey:@"net_sourceforge_bibdesk_owningfilepath"];
            if (path)
                fileURL = [NSURL fileURLWithPath:path isDirectory:NO];
        }
        
        if (fileURL != nil) {
            
            NSDictionary *options = [customOpenSettings objectForKey:absoluteURL];
            if (options)
                [customOpenSettings setObject:options forKey:fileURL];
            NSString *citeKey = [dictionary objectForKey:@"net_sourceforge_bibdesk_citekey"];
            
            // use a local variable in case it wasn't passed in, so we can always log this failure
            [super openDocumentWithContentsOfURL:fileURL display:displayDocument completionHandler:^(NSDocument *document, BOOL documentWasAlreadyOpen, NSError *error){
                [customOpenSettings removeObjectForKey:fileURL];
                if (document == nil) {
                    NSLog(@"document at URL %@ failed to open for reason: %@", fileURL, [error localizedFailureReason]);
                } else if(displayDocument) {
                    if (citeKey == nil || NO == [(BibDocument *)document selectItemsForCiteKeys:@[citeKey] selectLibrary:YES])
                        NSBeep();
                    if ([NSString isEmptyString:searchString] == NO)
                        [(BibDocument *)document setSearchString:searchString];
                }
                if (completionHandler)
                    completionHandler(document, documentWasAlreadyOpen, error);
            }];
            
        } else if (completionHandler) {
            NSError *error = [NSError errorWithDomain:NSCocoaErrorDomain code:NSFileNoSuchFileError userInfo:@{NSLocalizedDescriptionKey:NSLocalizedString(@"Unable to find the file associated with this item.", @"Error description")}];
            completionHandler(nil, NO, error);
        }
        
        [customOpenSettings removeObjectForKey:absoluteURL];

    } else if ([theUTI isEqualToUTI:@"net.sourceforge.bibdesk.bdsksearch"]) {
        
        BDSKSearchGroup *group = [[BDSKSearchGroup alloc] initWithURL:absoluteURL];
        
        if (nil == group) {
            NSLog(@"Unable to instantiate BDSKSearchGroup from URL %@", absoluteURL);
            if (completionHandler) {
                NSError *error = [NSError localErrorWithCode:kBDSKPropertyListDeserializationFailed localizedDescription:NSLocalizedString(@"Unable to read this file as a search group property list", @"error when opening search group file")];
                completionHandler(nil, NO, error);
            }
            
        } else {
            NSError *error = nil;
            NSArray *documents = [[self documents] copy];
            // try the main document first
            BibDocument *document = [self currentBibliographyDocumentAndDisplay:displayDocument error:&error];
            
            [[document groups] addChildGroup:group];
            if ([[[document windowControllers] firstObject] isWindowLoaded])
                [document selectGroup:group];
            
            if (completionHandler)
                completionHandler(document, [documents containsObject:document], error);
        }
        
        [customOpenSettings removeObjectForKey:absoluteURL];

    } else {
        
        BOOL shouldReportTempCiteKeys = displayDocument && [self lastSelectedOpenTypeForURL:absoluteURL] == BDSKOpenUsingPhonyCiteKeys;
        
        [super openDocumentWithContentsOfURL:absoluteURL display:displayDocument completionHandler:^(NSDocument *document, BOOL documentWasAlreadyOpen, NSError *error){
            [customOpenSettings removeObjectForKey:absoluteURL];
            if ([NSString isEmptyString:searchString] == NO && [document respondsToSelector:@selector(setSearchString:)])
                [(BibDocument *)document setSearchString:searchString];
            if (shouldReportTempCiteKeys)
                [(BibDocument *)document reportTemporaryCiteKeysForNewDocument:YES];
            if (completionHandler)
                completionHandler(document, documentWasAlreadyOpen, error);
        }];
        
    }
}

- (id)duplicateDocumentWithContentsOfURL:(NSURL *)absoluteURL copying:(BOOL)duplicateByCopying displayName:(NSString *)displayNameOrNil error:(NSError * *)outError {
    NSDictionary *options = [customOpenSettings objectForKey:BDSKDuplicateKey];
    if (options) {
        [customOpenSettings setObject:options forKey:absoluteURL];
        [customOpenSettings removeObjectForKey:BDSKDuplicateKey];
    }
    id doc = [super duplicateDocumentWithContentsOfURL:absoluteURL copying:duplicateByCopying displayName:displayNameOrNil error:outError];
    return doc;
}

#pragma mark Document types

- (NSString *)defaultType {
    if (openType == BDSKOpenTemplate)
        return BDSKTextTemplateDocumentType;
    return [super defaultType];
}

- (NSArray *)fileExtensionsFromType:(NSString *)documentTypeName
{
    NSArray *fileExtensions = [super fileExtensionsFromType:documentTypeName];
    if([fileExtensions count] == 0){
    	NSString *fileExtension = [[BDSKTemplate templateForStyle:documentTypeName] fileExtension];
        if(fileExtension != nil)
            fileExtensions = @[fileExtension];
    }
	return fileExtensions;
}

- (NSString *)typeForContentsOfURL:(NSURL *)inAbsoluteURL error:(NSError **)outError {
    if ([self lastSelectedOpenTypeForURL:inAbsoluteURL] == BDSKOpenTemplate)
        return [[inAbsoluteURL pathExtension] isCaseInsensitiveEqual:@"rtf"] ? BDSKRichTextTemplateDocumentType : BDSKTextTemplateDocumentType;
    return [super typeForContentsOfURL:inAbsoluteURL error:outError];
}

- (Class)documentClassForType:(NSString *)documentTypeName
{
    Class docClass = [super documentClassForType:documentTypeName];
	if ([documentTypeName isEqualToString:BDSKTextTemplateDocumentType] || [documentTypeName isEqualToString:BDSKRichTextTemplateDocumentType])
        docClass = [BDSKTemplateDocument class];
    else if (docClass == Nil && [[BDSKTemplate allStyleNames] containsObject:documentTypeName])
        docClass = [BibDocument class];
    return docClass;
}

- (NSString *)displayNameForType:(NSString *)documentTypeName{
    NSString *displayName = nil;
    if([documentTypeName isEqualToString:BDSKMinimalBibTeXDocumentType])
        displayName = NSLocalizedString(@"Minimal BibTeX", @"Popup menu title for Minimal BibTeX");
    else if([documentTypeName isEqualToString:[BDSKTemplate defaultStyleNameForFileType:@"html"]])
        displayName = @"HTML";
    else if([documentTypeName isEqualToString:[BDSKTemplate defaultStyleNameForFileType:@"rss"]])
        displayName = @"RSS";
    else if([documentTypeName isEqualToString:[BDSKTemplate defaultStyleNameForFileType:@"rtf"]])
        displayName = NSLocalizedString(@"Rich Text (RTF)", @"Popup menu title for Rich Text (RTF)");
    else if([documentTypeName isEqualToString:[BDSKTemplate defaultStyleNameForFileType:@"rtfd"]])
        displayName = NSLocalizedString(@"Rich Text with Graphics (RTFD)", @"Popup menu title for Rich Text (RTFD)");
    else if([documentTypeName isEqualToString:[BDSKTemplate defaultStyleNameForFileType:@"doc"]])
        displayName = NSLocalizedString(@"Word Format (Doc)", @"Popup menu title for Word Format (Doc)");
    else if ([[BDSKTemplate allStyleNames] containsObject:documentTypeName])
        displayName = documentTypeName;
    else
        displayName = [super displayNameForType:documentTypeName];
    return displayName;
}

@end
