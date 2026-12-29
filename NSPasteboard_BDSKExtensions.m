//
//  NSPasteboard_BDSKExtensions.m
//  Bibdesk
//
//  Created by Christiaan Hofman on 10/13/12.
/*
 This software is Copyright (c) 2012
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

#import "NSPasteboard_BDSKExtensions.h"
#import "BDSKStringParser.h"
#import "WebURLsWithTitles.h"
#import "NSURL_BDSKExtensions.h"

#define WebURLsWithTitlesPboardType @"WebURLsWithTitlesPboardType"
#define BDSKPasteboardTypeURLName @"public.url-name"

@implementation BDSKURL

+ (id)allocWithZone:(NSZone *)zone {
    return (id)[NSURL allocWithZone:zone];
}

+ (NSArray *)readableTypesForPasteboard:(NSPasteboard *)pasteboard {
    return @[NSPasteboardTypeURL, NSPasteboardTypeFileURL];
}

@end

#pragma mark -

@implementation NSPasteboard (BDSKExtensions)

- (BOOL)writeURLs:(NSArray *)URLs names:(NSArray *)names {
    NSMutableArray *items = [NSMutableArray array];
    NSUInteger i, urlCount = [URLs count], namesCount = [names count];
    
    for (i = 0; i < urlCount; i++) {
        
        NSURL *theURL = [URLs objectAtIndex:i];
        NSPasteboardItem *item = [[NSPasteboardItem alloc] init];
        
        [item setString:[theURL absoluteString] forType:[theURL isFileURL] ? NSPasteboardTypeFileURL : NSPasteboardTypeURL];
        [item setString:[theURL absoluteString] forType:NSPasteboardTypeString];
        if (i < namesCount)
            [item setString:[names objectAtIndex:i] forType:BDSKPasteboardTypeURLName];
        
        [items addObject:item];
    }
    
    if ([items count] > 0)
        if ([self writeObjects:items]) {
            Class WebURLsWithTitlesClass = NSClassFromString(@"WebURLsWithTitles");
            if (urlCount == namesCount && [[self pasteboardItems] count] == urlCount &&
                WebURLsWithTitlesClass != Nil && [WebURLsWithTitlesClass respondsToSelector:@selector(writeURLs:andTitles:toPasteboard:)]) {
                // This uses the old NSPasteboard API, which writes to the first pasteboard item
                // writeURLs:andTitles:toPasteboard: checks explicitly for WebURLsWithTitlesPboardType, so we need to add it first
                [self addTypes:@[WebURLsWithTitlesPboardType] owner:nil];
                [WebURLsWithTitlesClass writeURLs:URLs andTitles:names toPasteboard:self];
            }
            return YES;
        }
    return NO;
}

- (NSArray *)readURLNames {
    Class WebURLsWithTitlesClass = NSClassFromString(@"WebURLsWithTitles");
    if ([self canReadItemWithDataConformingToTypes:@[BDSKPasteboardTypeURLName]]) {
        NSMutableArray *names = [NSMutableArray array];
        for (NSPasteboardItem *item in [self pasteboardItems]) {
            NSString *name = [item stringForType:BDSKPasteboardTypeURLName];
            if (name)
                [names addObject:name];
        }
        if ([names count] > 0)
            return names;
    } else if ([self canReadItemWithDataConformingToTypes:@[WebURLsWithTitlesPboardType]] &&
        WebURLsWithTitlesClass != Nil && [WebURLsWithTitlesClass respondsToSelector:@selector(titlesFromPasteboard:)]) {
        return [WebURLsWithTitlesClass titlesFromPasteboard:self];
    }
    return nil;
}

static inline BOOL fileConformsToTypes(NSString *filename, NSArray *types) {
    NSWorkspace *ws = [NSWorkspace sharedWorkspace];
    NSString *fileType = [ws typeOfFile:filename error:NULL];
    for (NSString *type in types) {
        if ([ws type:fileType conformsToType:type])
            return YES;
    }
    return NO;
}

- (BOOL)canReadFileURLOfTypes:(NSArray *)types {
    if ([self canReadObjectForClasses:@[[NSURL class]] options:[NSDictionary dictionaryWithObjectsAndKeys:@YES, NSPasteboardURLReadingFileURLsOnlyKey, types, NSPasteboardURLReadingContentsConformToTypesKey, nil]])
        return YES;
    if ([[self types] containsObject:NSFilenamesPboardType]) {
        if (types == nil)
            return YES;
        for (NSString *filename in [self propertyListForType:NSFilenamesPboardType]) {
            if (fileConformsToTypes([filename stringByExpandingTildeInPath], types))
                return YES;
        }
    }
    return NO;
}

- (NSArray *)readFileURLsOfTypes:(NSArray *)types {
    NSArray *fileURLs = [self readObjectsForClasses:@[[NSURL class]] options:[NSDictionary dictionaryWithObjectsAndKeys:@YES, NSPasteboardURLReadingFileURLsOnlyKey, types, NSPasteboardURLReadingContentsConformToTypesKey, nil]];
    if ([fileURLs count] == 0) {
        fileURLs = nil;
        if ([[self types] containsObject:NSFilenamesPboardType]) {
            NSArray *filenames = [self propertyListForType:NSFilenamesPboardType];
            if ([filenames count]  > 0) {
                NSMutableArray *files = [NSMutableArray array];
                for (NSString *filename in filenames) {
                    NSString *file = [filename stringByExpandingTildeInPath];
                    if (types == nil || fileConformsToTypes(file, types))
                        [files addObject:[NSURL fileURLWithPath:file isDirectory:NO]];
                }
                if ([files count] > 0)
                    fileURLs = files;
            }
        }
    }
    return fileURLs;
}

- (BOOL)canReadURL {
    return [self canReadObjectForClasses:@[[BDSKURL class]] options:@{}] ||
           [self canReadItemWithDataConformingToTypes:@[NSURLPboardType, NSFilenamesPboardType]];
}

- (NSArray *)readURLs {
    NSArray *URLs = [self readObjectsForClasses:@[[BDSKURL class]] options:@{}];
    if ([URLs count] == 0) {
        URLs = nil;
        NSString *type = [self availableTypeFromArray:@[NSURLPboardType, NSFilenamesPboardType, WebURLsWithTitlesPboardType,]];
        if ([type isEqualToString:NSURLPboardType]) {
            URLs = [NSArray arrayWithObjects:[NSURL URLFromPasteboard:self], nil];
        } else if ([type isEqualToString:NSFilenamesPboardType]) {
            NSArray *filenames = [self propertyListForType:NSFilenamesPboardType];
            if ([filenames count]  > 0) {
                NSMutableArray *files = [NSMutableArray array];
                for (NSString *filename in filenames)
                    [files addObject:[NSURL fileURLWithPath:[filename stringByExpandingTildeInPath] isDirectory:NO]];
                URLs = files;
            }
        } else  if ([type isEqualToString:WebURLsWithTitlesPboardType]) {
            Class WebURLsWithTitlesClass = NSClassFromString(@"WebURLsWithTitles");
            if (WebURLsWithTitlesClass != Nil && [WebURLsWithTitlesClass respondsToSelector:@selector(titlesFromPasteboard:)])
                URLs = [WebURLsWithTitlesClass URLsFromPasteboard:self];
        }
    }
    return URLs;
}

@end
