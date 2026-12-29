//
//  NSURL_BDSKExtensions.m
//  Bibdesk
//
//  Created by Adam Maxwell on 12/19/05.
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

#import "NSURL_BDSKExtensions.h"
#import "NSString_BDSKExtensions.h"
#import "CFString_BDSKExtensions.h"
#import "NSImage_BDSKExtensions.h"
#import "NSAppleEventDescriptor_BDSKExtensions.h"
#import <FileView/FileView.h>
#import "NSWorkspace_BDSKExtensions.h"
#import <SkimNotesBase/SkimNotesBase.h>
#import "NSFileManager_BDSKExtensions.h"
#import "NSAttributedString_BDSKExtensions.h"
#import <CommonCrypto/CommonDigest.h>

#define OPEN_META_TAGS_KEY @"com.apple.metadata:kMDItemOMUserTags"
#define OPEN_META_RATING_KEY @"com.apple.metadata:kMDItemStarRating"

@implementation NSURL (BDSKExtensions)

- (NSURL *)fileURLByResolvingAliasesStrictly:(BOOL)strict {
    NSCParameterAssert([self isFileURL]);
    
    NSURL *fileURL = self;
    
    // make sure we have a file path URL, make sure we have ownership
    if ([self isFileReferenceURL]) {
        fileURL = [self filePathURL];
        // this happens for invalid file reference URLs
        if (fileURL == nil)
            return nil;
    }
    
    NSMutableArray *strippedComponents = [NSMutableArray array];
    NSString *lastPathComponent;
    
    NSDictionary *properties = nil;
    NSArray *linkKeys = @[NSURLIsAliasFileKey, NSURLIsSymbolicLinkKey];
    BOOL isAlias = NO, isSymLink = NO, didResolve = NO, doesNotExist = NO;
    
    // remove path components until we have a resolvable URL; in the common case, this returns true immediately
    while ([fileURL checkResourceIsReachableAndReturnError:NULL] == NO) {
        // returns empty string if there was nothing to copy
        lastPathComponent = [fileURL lastPathComponent];
        
        if([NSString isEmptyString:lastPathComponent] == NO)
            [strippedComponents addObject:lastPathComponent];
        
        fileURL = [fileURL URLByDeletingLastPathComponent];
    }
    
    // remainder of this code assumes that fileURL is non-NULL, which should always be true
    NSCParameterAssert(fileURL != nil);
    
    // now we have an array of stripped components, and an alias-free file URL to use as a base
    // start resolving the resulting FSRef at each step, then append components when available
    NSUInteger idx = [strippedComponents count];
    while (1) {
        
        isAlias = isSymLink = didResolve = NO;
        if (doesNotExist == NO) {
            properties = [fileURL resourceValuesForKeys:linkKeys error:NULL];
            if (properties == nil) {
                fileURL = nil;
                break;
            }
            isAlias = [[properties objectForKey:NSURLIsAliasFileKey] boolValue];
            isSymLink = [[properties objectForKey:NSURLIsSymbolicLinkKey] boolValue];
        }
        
        if (isSymLink) {
            NSURL *oldURL = fileURL;
            fileURL = [fileURL URLByResolvingSymlinksInPath];
            // avoid being stuck in a loop when the symlink does not resolve
            didResolve = fileURL != nil && NO == [fileURL isEqual:oldURL];
            
            if (fileURL == nil) break;
        } else if (isAlias) {
            fileURL = [NSURL URLByResolvingAliasFileAtURL:fileURL options:strict ? NSURLBookmarkResolutionWithoutUI : 0 error:NULL];
            
            if (fileURL == nil) break;
            
            didResolve = YES;
        }
        
        if (didResolve == NO) {
            // if there are no more components, we're done, otherwise get next component
            if (idx == 0) break;
            idx--;
            
            fileURL = [fileURL URLByAppendingPathComponent:[strippedComponents objectAtIndex:idx] isDirectory:idx > 0];
        }
        
        // see if the currently resolved file exists
        if (doesNotExist == NO && [fileURL isFileReferenceURL] == NO && [fileURL checkResourceIsReachableAndReturnError:NULL] == NO) {
            // file does not exist
            if (strict) {
                // give up
                fileURL = nil;
                break;
            } else {
                // append any unresolvable path components to the resolved directory.
                doesNotExist = YES;
            }
        }
    }
    
    if ([fileURL isFileReferenceURL])
        fileURL = [fileURL filePathURL];
    
    return fileURL;
}

- (NSURL *)fileURLByStrictlyResolvingAliases {
    return [self fileURLByResolvingAliasesStrictly:YES];
}

- (NSURL *)fileURLByResolvingAliases {
    return [self fileURLByResolvingAliasesStrictly:NO];
}

- (NSURL *)fileURLByResolvingAliasesInContainer {
    return [[[self URLByDeletingLastPathComponent] fileURLByResolvingAliasesStrictly:NO] URLByAppendingPathComponent:[self lastPathComponent] isDirectory:[[self absoluteString] hasSuffix:@"/"]];
}

+ (NSURL *)fileURLWithAliasData:(NSData *)aliasData bookmarkData:(NSData *)bmData allowUI:(BOOL)allowUI {
    NSURL *fileURL = nil;
    if ([bmData length]) {
        NSURLBookmarkResolutionOptions options = allowUI ? 0 : NSURLBookmarkResolutionWithoutUI | NSURLBookmarkResolutionWithoutMounting;
        fileURL = [[NSURL URLByResolvingBookmarkData:bmData options:options relativeToURL:nil bookmarkDataIsStale:NULL error:NULL] filePathURL];
    } else if ([aliasData length]) {
        CFIndex len = CFDataGetLength((__bridge CFDataRef)aliasData);
#pragma clang diagnostic push
#pragma clang diagnostic ignored "-Wdeprecated-declarations"
        Handle handle = NewHandle(len);
        if (handle != NULL && len > 0) {
            HLock(handle);
            memmove((void *)*handle, (const void *)CFDataGetBytePtr((__bridge CFDataRef)aliasData), len);
            HUnlock(handle);
            FSRef fileRef;
            Boolean wasChanged;
            if (noErr == FSResolveAliasWithMountFlags(NULL, (AliasHandle)handle, &fileRef, &wasChanged, allowUI ? 0 : kResolveAliasFileNoUI))
                fileURL = CFBridgingRelease(CFURLCreateFromFSRef(kCFAllocatorDefault, &fileRef));
            DisposeHandle(handle);
        }
#pragma clang diagnostic pop
    }
    return fileURL;
}

+ (NSURL *)fileURLWithAliasData:(NSData *)aliasData bookmarkData:(NSData *)bmData {
    return [self fileURLWithAliasData:aliasData bookmarkData:bmData allowUI:YES];
}

+ (NSURL *)fileURLNoUIWithAliasData:(NSData *)aliasData bookmarkData:(NSData *)bmData {
    return [self fileURLWithAliasData:aliasData bookmarkData:bmData allowUI:NO];
}

+ (NSURL *)URLWithStringByNormalizingPercentEscapes:(NSString *)string;
{
    return [self URLWithStringByNormalizingPercentEscapes:string baseURL:nil];
}

+ (NSURL *)URLWithStringByNormalizingPercentEscapes:(NSString *)string baseURL:(NSURL *)baseURL;
{
    if([NSString isEmptyString:string])
       return nil;
    
    return [NSURL URLWithString:[string stringByAddingMinimalPercentEscapes] relativeToURL:baseURL];
}

// these characters are not valid in any part of a URL; taken from CFURL.c, sURLValidCharacters[] array
+ (NSCharacterSet *)illegalURLCharacterSet;
{
    static NSCharacterSet *charSet = nil;
    if(charSet == nil){
        NSMutableCharacterSet *validSet = (NSMutableCharacterSet *)[NSMutableCharacterSet characterSetWithCharactersInString:@"!$"];
        [validSet addCharactersInRange:NSMakeRange('&', 22)]; // '&' - ';'
        [validSet addCharactersInString:@"="];
        [validSet addCharactersInRange:NSMakeRange('?', 28)]; // '?' - 'Z'
        [validSet addCharactersInString:@"_"];
        [validSet addCharactersInRange:NSMakeRange('a', 26)]; // 'a' - 'z'
        [validSet addCharactersInString:@"~"];
        charSet = [[validSet invertedSet] copy];
    }
    return charSet;
}

- (BOOL)canConnect {
    // @@ Deprecated API
#pragma clang diagnostic push
#pragma clang diagnostic ignored "-Wdeprecated-declarations"
    CFNetDiagnosticRef diagnostic = CFNetDiagnosticCreateWithURL(kCFAllocatorDefault, (__bridge CFURLRef)self);
    
    CFStringRef details;
    CFNetDiagnosticStatus status = CFNetDiagnosticCopyNetworkStatusPassively(diagnostic, &details);
    CFRelease(diagnostic);
    
    BOOL canConnect = kCFNetDiagnosticConnectionUp == status;
    if (NO == canConnect)
        NSLog(@"%@", details);
    if (details) CFRelease(details);
#pragma clang diagnostic pop
    
    return canConnect;
}

- (BOOL)hasDomain:(NSString *)domain {
    NSString *host = [[self host] lowercaseString];
    domain = [domain lowercaseString];
    return [host isEqualToString:domain] || [host hasSuffix:[@"." stringByAppendingString:domain]];
}

- (BOOL)hasFirstPathComponent:(NSString *)pathComponent {
    NSString *path = [[self path] lowercaseString];
    pathComponent = [pathComponent lowercaseString];
    return [path isEqualToString:[@"/" stringByAppendingString:pathComponent]] || [path hasPrefix:[NSString stringWithFormat:@"/%@/", pathComponent]];
}

#pragma mark Skim Notes

- (NSArray *)SkimNotes {
    NSArray *array = nil;
    if ([self isFileURL]) {
        NSFileManager *fm = [NSFileManager defaultManager];
        NSWorkspace *ws = [NSWorkspace sharedWorkspace];
        NSString *theUTI = [ws typeOfFile:[[[self path] stringByStandardizingPath] stringByResolvingSymlinksInPath] error:NULL];
        if ([ws type:theUTI conformsToType:@"net.sourceforge.skim-app.pdfd"])
            array = [fm readSkimNotesFromPDFBundleAtURL:self error:NULL];
        else if ([ws type:theUTI conformsToType:@"net.sourceforge.skim-app.skimnotes"])
            array = [fm readSkimNotesFromSkimFileAtURL:self error:NULL];
        else
            array = [fm readSkimNotesFromExtendedAttributesAtURL:self error:NULL];
    }
    return array;
}

- (NSString *)textSkimNotes {
    NSString *string = nil;
    if ([self isFileURL]) {
        NSFileManager *fm = [NSFileManager defaultManager];
        NSWorkspace *ws = [NSWorkspace sharedWorkspace];
        NSString *theUTI = [ws typeOfFile:[[[self path] stringByStandardizingPath] stringByResolvingSymlinksInPath] error:NULL];
        if ([ws type:theUTI conformsToType:@"net.sourceforge.skim-app.pdfd"])
            string = [fm readSkimTextNotesFromPDFBundleAtURL:self error:NULL];
        else
            string = [fm readSkimTextNotesFromExtendedAttributesAtURL:self error:NULL];
        if (string == nil) {
            NSArray *notes = [self SkimNotes];
            if (notes)
                string = SKNSkimTextNotes(notes);
        }
    }
    return string;
}

- (NSAttributedString *)richTextSkimNotes {
    NSData *data = nil;
    if ([self isFileURL]) {
        NSFileManager *fm = [NSFileManager defaultManager];
        NSWorkspace *ws = [NSWorkspace sharedWorkspace];
        NSString *theUTI = [ws typeOfFile:[[[self path] stringByStandardizingPath] stringByResolvingSymlinksInPath] error:NULL];
        if ([ws type:theUTI conformsToType:@"net.sourceforge.skim-app.pdfd"])
            data = [fm readSkimRTFNotesFromPDFBundleAtURL:self error:NULL];
        else
            data = [fm readSkimRTFNotesFromExtendedAttributesAtURL:self error:NULL];
        if (data == nil) {
            NSArray *notes = [self SkimNotes];
            if (notes)
                data = SKNSkimRTFNotes(notes);
        }
    }
    return data ? [[NSAttributedString alloc] initWithRTF:data documentAttributes:NULL] : nil;
}

#pragma mark Metadata

- (NSInteger)finderLabel{
    return [FVFinderLabel finderLabelForURL:self];
}

- (void)setFinderLabel:(NSInteger)label{
    if (label < 0 || label > 7) label = 0;
    [FVFinderLabel setFinderLabel:label forURL:self];
}

// Support for Open Meta tags and rating
// These are just definitions for special EA names and the format of their values
// They're saved as serialized property list values, which is the same as SKNExtendedAttributeManager does without splitting and compression
// See http://code.google.com/p/openmeta/ for some documentation and sample code
// Probably we should not write them, because really the com.apple.metadata domain is private to Apple, http://ironicsoftware.com/community/comments.php?DiscussionID=632&amp;page=1

- (NSArray *)openMetaTags{
    return [[SKNExtendedAttributeManager sharedNoSplitManager] propertyListFromExtendedAttributeNamed:OPEN_META_TAGS_KEY atPath:[self path] traverseLink:YES error:NULL] ?: @[];
}

- (double)openMetaRating{
    return [[[SKNExtendedAttributeManager sharedNoSplitManager] propertyListFromExtendedAttributeNamed:OPEN_META_RATING_KEY atPath:[self path] traverseLink:YES error:NULL] doubleValue];
}

- (NSData *)md5Hash {
    NSData *data = [NSData dataWithContentsOfURL:self];
    CC_MD5_CTX md5context;
    NSUInteger signatureLength = CC_MD5_DIGEST_LENGTH;
    unsigned char signature[signatureLength];
    NSUInteger blockSize = 4096;
    char buffer[blockSize];
    NSUInteger length = [data length];
    NSRange range = NSMakeRange(0, MIN(blockSize, length));
    
    CC_MD5_Init(&md5context);
    while (range.length > 0) {
        [data getBytes:buffer range:range];
        CC_MD5_Update(&md5context, (const void *)buffer, (CC_LONG)range.length);
        range.location = NSMaxRange(range);
        range.length = MIN(blockSize, length - range.location);
    }
    CC_MD5_Final(signature, &md5context);
    
    return [NSData dataWithBytes:signature length:signatureLength];
}

#pragma mark Templating

- (NSAttributedString *)linkedText {
    return [[NSAttributedString alloc] initWithString:[self absoluteString] attributeName:NSLinkAttributeName attributeValue:self];
}

- (NSAttributedString *)linkedFileName {
    return [[NSAttributedString alloc] initWithString:([self isFileURL] ? [[NSFileManager defaultManager] displayNameAtPath:[self path]] : [self absoluteString]) attributeName:NSLinkAttributeName attributeValue:self];
}

static NSString *fileTypeOfURL(NSURL *url) {
    NSString *type = nil;
    if ([url isFileURL]) {
        type = [[NSWorkspace sharedWorkspace] typeOfFile:[url path] error:NULL];
    } else {
        NSString *scheme = [url scheme];
        if ([scheme isCaseInsensitiveEqual:@"http"] || [scheme isCaseInsensitiveEqual:@"https"])
            type = NSFileTypeForHFSTypeCode(kInternetLocationHTTPIcon);
        else if ([scheme isCaseInsensitiveEqual:@"ftp"])
            type = NSFileTypeForHFSTypeCode(kInternetLocationFTPIcon);
        else if ([scheme isCaseInsensitiveEqual:@"mailto"])
            type = NSFileTypeForHFSTypeCode(kInternetLocationMailIcon);
        else if ([scheme isCaseInsensitiveEqual:@"news"])
            type = NSFileTypeForHFSTypeCode(kInternetLocationNewsIcon);
        else
            type = NSFileTypeForHFSTypeCode(kInternetLocationGenericIcon);
    }
    return type ?: @"";
}

static NSFileWrapper *fileWrapperForFileType(NSString *type) {
    static NSMutableDictionary *typeIconWrappers = nil;
    NSFileWrapper *wrapper = [typeIconWrappers objectForKey:type];
    if (wrapper == nil) {
        NSImage *image = [[NSWorkspace sharedWorkspace] iconForFileType:type];
        if (image == nil)
            image = [[NSWorkspace sharedWorkspace] iconForFileType:NSFileTypeForHFSTypeCode(kGenericDocumentIcon)];
        if (typeIconWrappers == nil)
            typeIconWrappers = [[NSMutableDictionary alloc] init];
        NSString *name = [type stringByAppendingPathExtension:@"tiff"];
        wrapper = [[NSFileWrapper alloc] initRegularFileWithContents:[image TIFFRepresentation]];
        [wrapper setFilename:name];
        [wrapper setPreferredFilename:name];
        [typeIconWrappers setObject:wrapper forKey:type];
    }
    return wrapper;
}

static NSFileWrapper *smallFileWrapperForFileType(NSString *type) {
    static NSMutableDictionary *typeIconWrappers = nil;
    NSFileWrapper *wrapper = [typeIconWrappers objectForKey:type];
    if (wrapper == nil) {
        NSImage *fileImage = [[NSWorkspace sharedWorkspace] iconForFileType:type];
        if (fileImage == nil)
            fileImage = [[NSWorkspace sharedWorkspace] iconForFileType:NSFileTypeForHFSTypeCode(kGenericDocumentIcon)];
        NSImage *image = [[NSImage alloc] initBitmapWithSize:NSMakeSize(16.0, 16.0) drawingHandler:^(NSRect rect){
            [fileImage drawInRect:NSMakeRect(0.0, 0.0, 16.0, 16.0) fromRect:NSZeroRect operation:NSCompositingOperationCopy fraction:1.0];
        }];
        if (typeIconWrappers == nil)
            typeIconWrappers = [[NSMutableDictionary alloc] init];
        NSString *name = [type stringByAppendingPathExtension:@"tiff"];
        wrapper = [[NSFileWrapper alloc] initRegularFileWithContents:[image TIFFRepresentation]];
        [wrapper setFilename:name];
        [wrapper setPreferredFilename:name];
        [typeIconWrappers setObject:wrapper forKey:type];
    }
    return wrapper;
}

- (NSAttributedString *)icon {
    NSAttributedString *attrString = nil;
    NSFileWrapper *wrapper = fileWrapperForFileType(fileTypeOfURL(self));
    if (wrapper) {
        NSTextAttachment *attachment = [[NSTextAttachment alloc] initWithFileWrapper:wrapper];
        attrString = [NSAttributedString attributedStringWithAttachment:attachment];
    }
    return attrString;
}

- (NSAttributedString *)smallIcon {
    NSAttributedString *attrString = nil;
    NSFileWrapper *wrapper = smallFileWrapperForFileType(fileTypeOfURL(self));
    if (wrapper) {
        NSTextAttachment *attachment = [[NSTextAttachment alloc] initWithFileWrapper:wrapper];
        attrString = [NSAttributedString attributedStringWithAttachment:attachment];
    }
    return attrString;
}

- (NSAttributedString *)linkedIcon {
    NSMutableAttributedString *attrString = nil;
    NSFileWrapper *wrapper = fileWrapperForFileType(fileTypeOfURL(self));
    if (wrapper) {
        NSTextAttachment *attachment = [[NSTextAttachment alloc] initWithFileWrapper:wrapper];
        attrString = [[NSAttributedString attributedStringWithAttachment:attachment] mutableCopy];
    }
    [attrString addAttribute:NSLinkAttributeName value:self range:NSMakeRange(0, [attrString length])];
    return attrString;
}

- (NSAttributedString *)linkedSmallIcon {
    NSMutableAttributedString *attrString = nil;
    NSFileWrapper *wrapper = smallFileWrapperForFileType(fileTypeOfURL(self));
    if (wrapper) {
        NSTextAttachment *attachment = [[NSTextAttachment alloc] initWithFileWrapper:wrapper];
        attrString = [[NSAttributedString attributedStringWithAttachment:attachment] mutableCopy];
        
    }
    [attrString addAttribute:NSLinkAttributeName value:self range:NSMakeRange(0, [attrString length])];
    return attrString;
}

- (NSTextStorage *)styledTextSkimNotes {
    NSAttributedString *richTextSkimNotes = [self richTextSkimNotes];
    return richTextSkimNotes ? [[NSTextStorage alloc] initWithAttributedString:richTextSkimNotes] : nil;
}

- (NSArray *)scriptingSkimNotes {
    NSMutableArray *notes = [NSMutableArray array];
    for (NSDictionary *aNote in [self SkimNotes]) {
        NSMutableDictionary *note = [aNote mutableCopy];
        id value;
        if ((value = [note objectForKey:@"bounds"])) {
            NSRect nsBounds = NSRectFromString(value);
            Rect qdBounds;
            qdBounds.left = round(NSMinX(nsBounds));
            qdBounds.bottom = round(NSMinY(nsBounds));
            qdBounds.right = round(NSMaxX(nsBounds));
            qdBounds.top = round(NSMaxY(nsBounds));
            [note setValue:[NSData dataWithBytes:&qdBounds length:sizeof(Rect)] forKey:@"bounds"];
        }
        if ((value = [note objectForKey:@"pageIndex"])) {
            [note setValue:[NSNumber numberWithUnsignedInteger:[value unsignedIntegerValue] + 1] forKey:@"pageIndex"];
        }
        if ((value = [note objectForKey:@"borderStyle"])) {
            NSString *style = nil;
            switch ([value integerValue]) {
                case kPDFBorderStyleSolid: style = @"solid"; break;
                case kPDFBorderStyleDashed: style = @"dashed"; break;
                case kPDFBorderStyleBeveled: style = @"beveled"; break;
                case kPDFBorderStyleInset: style = @"inset"; break;
                case kPDFBorderStyleUnderline: style = @"underline"; break;
            }
            [note setValue:style forKey:@"borderStyle"];
        }
        if ((value = [note objectForKey:@"startPoint"])) {
            NSPoint nsPoint = NSPointFromString(value);
            Point qdPoint;
            qdPoint.h = round(nsPoint.x);
            qdPoint.v = round(nsPoint.y);
            [note setValue:[NSData dataWithBytes:&qdPoint length:sizeof(Point)] forKey:@"startPoint"];
        }
        if ((value = [note objectForKey:@"endPoint"])) {
            NSPoint nsPoint = NSPointFromString(value);
            Point qdPoint;
            qdPoint.h = round(nsPoint.x);
            qdPoint.v = round(nsPoint.y);
            [note setValue:[NSData dataWithBytes:&qdPoint length:sizeof(Point)] forKey:@"endPoint"];
        }
        if ((value = [note objectForKey:@"startLineStyle"])) {
            NSString *style = nil;
            switch ([value integerValue]) {
                case kPDFLineStyleNone: style = @"none"; break;
                case kPDFLineStyleSquare: style = @"square"; break;
                case kPDFLineStyleCircle: style = @"circle"; break;
                case kPDFLineStyleDiamond: style = @"diamond"; break;
                case kPDFLineStyleOpenArrow: style = @"open arrow"; break;
                case kPDFLineStyleClosedArrow: style = @"closed arrow"; break;
            }
            [note setValue:style forKey:@"startLineStyle"];
        }
        if ((value = [note objectForKey:@"endLineStyle"])) {
            NSString *style = nil;
            switch ([value integerValue]) {
                case kPDFLineStyleNone: style = @"none"; break;
                case kPDFLineStyleSquare: style = @"square"; break;
                case kPDFLineStyleCircle: style = @"circle"; break;
                case kPDFLineStyleDiamond: style = @"diamond"; break;
                case kPDFLineStyleOpenArrow: style = @"open arrow"; break;
                case kPDFLineStyleClosedArrow: style = @"closed arrow"; break;
            }
            [note setValue:style forKey:@"endLineStyle"];
        }
        if ((value = [note objectForKey:@"iconType"])) {
            NSString *style = nil;
            switch ([value integerValue]) {
                case kPDFTextAnnotationIconComment: style = @"comment"; break;
                case kPDFTextAnnotationIconKey: style = @"key"; break;
                case kPDFTextAnnotationIconNote: style = @"note"; break;
                case kPDFTextAnnotationIconHelp: style = @"help"; break;
                case kPDFTextAnnotationIconNewParagraph: style = @"new paragraph"; break;
                case kPDFTextAnnotationIconParagraph: style = @"paragraph"; break;
                case kPDFTextAnnotationIconInsert: style = @"insert"; break;
            }
            [note setValue:style forKey:@"iconType"];
        }
        if ((value = [note objectForKey:@"text"])) {
            [note setValue:[[NSTextStorage alloc] initWithAttributedString:value] forKey:@"text"];
        }
        if ((value = [note objectForKey:@"image"])) {
            [note setValue:[NSAppleEventDescriptor descriptorWithDescriptorType:typeTIFF data:[value TIFFRepresentation]] forKey:@"image"];
        }
        if ((value = [note objectForKey:@"pointLists"])) {
            NSMutableArray *pathList = [NSMutableArray array];
            for (NSArray *path in value) {
                NSMutableArray *points = [NSMutableArray array];
                for (NSString *pointString in path) {
                    NSPoint nsPoint = NSPointFromString(pointString);
                    Point qdPoint;
                    qdPoint.h = round(nsPoint.x);
                    qdPoint.v = round(nsPoint.y);
                    [points addObject:[NSData dataWithBytes:&qdPoint length:sizeof(Point)]];
                }
                [pathList addObject:points];
            }
            [note setValue:pathList forKey:@"pointLists"];
        }
        if ((value = [note objectForKey:@"quadrilateralPoints"])) {
            NSMutableArray *pathList = [NSMutableArray array];
            NSMutableArray *points = [NSMutableArray array];
            for (NSString *pointString in value) {
                NSPoint nsPoint = NSPointFromString(pointString);
                Point qdPoint;
                qdPoint.h = round(nsPoint.x);
                qdPoint.v = round(nsPoint.y);
                [points addObject:[NSData dataWithBytes:&qdPoint length:sizeof(Point)]];
                if ([points count] == 4) {
                    [pathList addObject:points];
                    points = [NSMutableArray array];
                }
            }
            [note setValue:nil forKey:@"quadrilateralPoints"];
            [note setValue:pathList forKey:@"pointLists"];
        }
        [notes addObject:note];
    }
    return notes;
}

@end
