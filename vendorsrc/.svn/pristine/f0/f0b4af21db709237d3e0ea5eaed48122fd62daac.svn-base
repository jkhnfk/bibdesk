//
//  FVIcon.m
//  FileViewTest
//
//  Created by Adam Maxwell on 08/31/07.
/*
 This software is Copyright (c) 2007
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

#import "FVIcon.h"
#import "FVImageIcon.h"
#import "FVFinderIcon.h"
#import "FVPDFIcon.h"
#import "FVTextIcon.h"
#import "FVQuickLookIcon.h"
#import "FVWebViewIcon.h"
#import "FVMovieIcon.h"
#import "FVIcon_Private.h"

#pragma mark FVIcon abstract class

@interface FVPlaceholderIcon : FVIcon 
@end

// FVIcon abstract class stuff
static Class FVIconClass = Nil;
static NSURL *_missingFileURL = nil;

@implementation FVIcon

+ (void)initialize
{
    FVINITIALIZE(FVIcon);
    
    FVIconClass = self;
    
    _missingFileURL = [[NSURL alloc] initWithString:@"x-missing-file://localhost/missing"];
    [self _initializeCategory];
}

+ (id)allocWithZone:(NSZone *)aZone
{
    static FVPlaceholderIcon *_placeholderIcon = nil;
    static dispatch_once_t onceToken = 0;
    if (FVIconClass == self) {
        dispatch_once(&onceToken, ^{
            _placeholderIcon = [FVPlaceholderIcon alloc];
        });
        return _placeholderIcon;
    } else {
        return [super allocWithZone:aZone];
    }
}

// we only want to encode the public superclass
- (Class)classForCoder { return FVIconClass; }

// these methods are all required
- (void)drawInRect:(NSRect)dstRect ofContext:(CGContextRef)context { [self doesNotRecognizeSelector:_cmd]; }
- (void)renderForSize:(NSSize)size { [self doesNotRecognizeSelector:_cmd]; }

@end


@implementation FVIcon (Extended)

// not all subclasses can release resources, and others may not be fully initialized
- (BOOL)canReleaseResources { return NO; }

// implement trivially so these are safe to call on the abstract class
- (void)releaseResources { /* do nothing */ }
- (BOOL)needsRenderForSize:(NSSize)size { return NO; }
- (void)recache { /* do nothing */ }

// this method is optional; some subclasses may not have a fast path
- (void)fastDrawInRect:(NSRect)dstRect ofContext:(CGContextRef)context { [self drawInRect:dstRect ofContext:context]; }

@end


@implementation FVIcon (Pages)

- (NSUInteger)pageCount { return 1; }
- (NSUInteger)currentPageIndex { return 1; }
- (void)showNextPage { /* do nothing */ }
- (void)showPreviousPage { /* do nothing */ }
- (void)showFirstPage { /* do nothing */ }
- (void)showLastPage { /* do nothing */ }

@end


@implementation FVIcon (Creation)

+ (NSURL *)missingFileURL;
{
    return _missingFileURL;
}

+ (BOOL)isMissingFileURL:(NSURL *)aURL;
{
    return [[aURL scheme] isEqualToString:@"x-missing-file"];
}

+ (id)iconWithURL:(NSURL *)representedURL;
{
    return [[self alloc] initWithURL:representedURL];
}

// subclass responsibility, in particular FVPlaceholderIcon
- (id)initWithURL:(NSURL *)representedURL;
{
    [self doesNotRecognizeSelector:_cmd];
    return nil;
}

@end


@implementation FVPlaceholderIcon

/*- (id)retain { return self; }

- (id)autorelease { return self; }

- (oneway void)release {}

- (NSUInteger)retainCount { return NSUIntegerMax; }
 */

- (id)initWithURL:(NSURL *)representedURL;
{
    NSParameterAssert(nil != representedURL);
    
    // newWithURLScheme: requires a scheme, so there's not much we can do without it
    if ([FVIcon isMissingFileURL:representedURL] || nil == [representedURL scheme]) {
        return (id)[FVFinderIcon newMissing];
    }
    else if (NO == [representedURL isFileURL]) {
        // FVWebViewIcon may be disabled, and does only support regular schemess
        // return a Finder scheme based icon in that case
        if ([FVWebViewIcon canInitWithURL:representedURL withType:nil])
            return (id)[[FVWebViewIcon alloc] initWithURL:representedURL drawsLinkBadge:NO];
        else
            return (id)[FVFinderIcon newWithURLScheme:[representedURL scheme]];
    }
    
    NSURL *resolvedURL = nil;
    BOOL isLink = NO;
    CFTypeRef theUTI = NULL;
    
    if (CFURLCopyResourcePropertyForKey((__bridge CFURLRef)representedURL, kCFURLTypeIdentifierKey, &theUTI, NULL)) {
        isLink = UTTypeConformsTo(theUTI, kUTTypeResolvable);
        /*
         For a link/alias, get the target's UTI in order to determine which concrete subclass to create.
         Subclasses that are file-based are poassed whether to draw a link badge
         and are passed the resolved URL in order to actually load the file's content.
         */
        if (isLink) {
            if (UTTypeConformsTo(theUTI, kUTTypeSymLink)) {
                resolvedURL = [representedURL URLByResolvingSymlinksInPath];
                if ([resolvedURL isEqual:representedURL])
                    resolvedURL = nil;
            } else if (UTTypeConformsTo(theUTI, kUTTypeAliasFile)) {
                CFDataRef bookmark = CFURLCreateBookmarkDataFromFile(NULL, (__bridge CFURLRef)representedURL, NULL);
                if (bookmark) {
                    CFURLRef targetURL = CFURLCreateByResolvingBookmarkData(NULL, bookmark, kCFURLBookmarkResolutionWithoutUIMask, NULL, NULL, NULL, NULL);
                    if (CFURLIsFileReferenceURL(targetURL)) {
                        resolvedURL = (NSURL *)CFBridgingRelease(CFURLCreateFilePathURL(NULL, targetURL, NULL));
                        CFRelease(targetURL);
                    } else {
                        resolvedURL = (NSURL *)CFBridgingRelease(targetURL);
                    }
                }
            }
            // don't change the UTI if it couldn't be resolved; in that case, we should just show a finder icon
            if (resolvedURL) {
                CFRelease(theUTI);
                theUTI = NULL;
                CFURLCopyResourcePropertyForKey((__bridge CFURLRef)resolvedURL, kCFURLTypeIdentifierKey, &theUTI, NULL);
            }
        }
    } else if ([representedURL checkResourceIsReachableAndReturnError:NULL] == NO) {
        // return missing file icon if we can't find the file
        return (id)[FVFinderIcon newMissing];
    }
    
    if (resolvedURL == nil)
        resolvedURL = representedURL;

    // limit FVTextIcon to < 20 MB files; layout is really slow with large files
    const UInt64 maximumTextDataSize = 20 * 1024 * 1024;
    
    /*
     Limit FVImageIcon to < 250 MB files; resampling is expensive (using CG to resample requires a
     limit of ~50 MB, but we can get away with larger sizes using vImage and tiling).
     */
    const UInt64 maximumImageDataSize = 250 * 1024 * 1024;
    
    UInt64 dataPhysicalSize = 0;
    
    CFTypeRef number = NULL;
    if (CFURLCopyResourcePropertyForKey((__bridge CFURLRef)resolvedURL, kCFURLFileSizeKey, &number, NULL) && number != NULL) {
        CFNumberGetValue(number, kCFNumberSInt64Type, &dataPhysicalSize);
        CFRelease(number);
    }

    FVIcon *anIcon = nil;
    NSString *type = (__bridge NSString *)theUTI;
    
    /*
     Problems here.  TextMate claims a lot of plain text types but doesn't declare a UTI for any of them, 
     so I end up with a dynamic UTI, and Spotlight/Quick Look ignore the files since they have no idea of
     conformance to plain text.  That's broken behavior on TextMate's part, and it sucks for my purposes. 
     Additionally, files that are named "README" are public.data, but actually plain text files.  Since 
     LS doesn't sniff types, we'll just try to open anything that's equal (not conforming) to public.data.
     */
    if ((NULL == theUTI || UTTypeEqual(theUTI, kUTTypeData)) && dataPhysicalSize < maximumTextDataSize && [FVTextIcon canInitWithURL:resolvedURL withType:nil]) {
        anIcon = [[FVTextIcon alloc] initWithURL:resolvedURL drawsLinkBadge:isLink];
    }
    else if ([FVPDFIcon canInitWithURL:resolvedURL withType:type]) {
        anIcon = [[FVPDFIcon alloc] initWithURL:resolvedURL drawsLinkBadge:isLink];
    }
    else if ([FVPostScriptIcon canInitWithURL:resolvedURL withType:type]) {
        anIcon = [[FVPostScriptIcon alloc] initWithURL:resolvedURL drawsLinkBadge:isLink];
    }
    else if ([FVPDFDIcon canInitWithURL:resolvedURL withType:type]) {
        anIcon = [[FVPDFDIcon alloc] initWithURL:resolvedURL drawsLinkBadge:isLink];
    }
    else if ([FVLPDFIcon canInitWithURL:resolvedURL withType:type]) {
        anIcon = [[FVLPDFIcon alloc] initWithURL:resolvedURL drawsLinkBadge:isLink];
    }
    else if (dataPhysicalSize < maximumImageDataSize && [FVImageIcon canInitWithURL:resolvedURL withType:type]) {
        // Acorn's type conforms to public.image but can't be opened by ImageIO, so have to make an additional check for cases like this.
        anIcon = [[FVImageIcon alloc] initWithURL:resolvedURL drawsLinkBadge:isLink];
    }
    else if ([FVMovieIcon canInitWithURL:resolvedURL withType:type]) {
        anIcon = [[FVMovieIcon alloc] initWithURL:resolvedURL drawsLinkBadge:isLink];
    }
    else if ([FVWebViewIcon canInitWithURL:resolvedURL withType:type]) {
        anIcon = [[FVWebViewIcon alloc] initWithURL:resolvedURL drawsLinkBadge:isLink];
    }
    else if (dataPhysicalSize < maximumTextDataSize && [FVTextIcon canInitWithURL:resolvedURL withType:type]) {
        anIcon = [[FVTextIcon alloc] initWithURL:resolvedURL drawsLinkBadge:isLink isPlainText:(UTTypeConformsTo(theUTI, kUTTypePlainText))];
    }
    
    // In case some subclass returns nil, fall back to Quick Look.  If disabled, it returns nil.
    if (nil == anIcon && [FVQuickLookIcon canInitWithURL:resolvedURL withType:type])
        anIcon = [[FVQuickLookIcon alloc] initWithURL:resolvedURL drawsLinkBadge:isLink];
    
    if (nil == anIcon)
        anIcon = [FVFinderIcon newWithURL:resolvedURL drawsLinkBadge:isLink];
    
    if (theUTI) CFRelease(theUTI);
    
    return (id)anIcon;
}

@end
