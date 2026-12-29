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

#import <Foundation/Foundation.h>
#include <CoreFoundation/CoreFoundation.h>
#include <CoreServices/CoreServices.h>
#include <QuickLook/QuickLook.h>
#import "BDSKSyntaxHighlighter.h"

/* -----------------------------------------------------------------------------
   Generate a preview for file

   This function's job is to create preview for designated file
   ----------------------------------------------------------------------------- */

OSStatus GeneratePreviewForURL(void *thisInterface, QLPreviewRequestRef preview, CFURLRef url, CFStringRef contentTypeUTI, CFDictionaryRef options)
{
    OSStatus err = noErr;
    
    @autoreleasepool {

        if (UTTypeEqual(CFSTR("net.sourceforge.bibdesk.bdskcache"), contentTypeUTI)) {
            
            CFBundleRef bundle = QLPreviewRequestGetGeneratorBundle(preview);
            CFURLRef templateURL = CFBundleCopyResourceURL(bundle, CFSTR("BibDeskQuickLook"), CFSTR("html"), NULL);
            NSString *path = templateURL ? (NSString *)CFBridgingRelease(CFURLCopyFileSystemPath(templateURL, kCFURLPOSIXPathStyle)) : nil;

            if (templateURL) CFRelease(templateURL);
            
            if (nil == path) {
                return fnfErr;
            }
            
            NSMutableString *string = [[NSMutableString alloc] initWithContentsOfFile:path encoding:NSUTF8StringEncoding error:NULL];
            
            NSMutableDictionary *mdItem = [[NSMutableDictionary alloc] initWithContentsOfURL:(__bridge NSURL *)url];
            
            // if we don't have a URL, show something useful (this is multivalued, but it uses the fallback case)
            NSArray *whereFrom = [mdItem objectForKey:(__bridge NSString *)kMDItemWhereFroms];
            if ([whereFrom count] == 0)
                [mdItem setObject:@"No URL" forKey:(__bridge NSString *)kMDItemWhereFroms];
            
            NSDate *date = [mdItem objectForKey:@"net_sourceforge_bibdesk_publicationdate"];
            if (date) {
                NSDateFormatter *formatter = [[NSDateFormatter alloc] init];
                [formatter setDateStyle:NSDateFormatterLongStyle];
                NSString *dateString = [formatter stringFromDate:date];
                if (dateString)
                    [mdItem setObject:dateString forKey:@"net_sourceforge_bibdesk_publicationdate"];
            }
            
            NSArray *keys = [mdItem allKeys];
            for (NSString *key in keys) {
                NSRange r = [string rangeOfString:key options:NSLiteralSearch|NSCaseInsensitiveSearch];
                if (r.length) {
                    id obj = [mdItem objectForKey:key];
                    NSString *value = nil;
                    
                    if ([key isEqualToString:(__bridge NSString *)kMDItemAuthors] && [obj respondsToSelector:@selector(componentsJoinedByString:)])
                        value = [obj componentsJoinedByString:@" and "];
                    else if ([key isEqualToString:(__bridge NSString *)kMDItemEditors] && [obj respondsToSelector:@selector(componentsJoinedByString:)])
                        value = [obj componentsJoinedByString:@" and "];
                    else if ([key isEqualToString:(__bridge NSString *)kMDItemWhereFroms] && [obj respondsToSelector:@selector(lastObject)])
                        value = [obj lastObject];
                    else if ([key isEqualToString:@"net_sourceforge_bibdesk_owningfilepath"])
                        value = [[NSURL fileURLWithPath:obj] absoluteString];
                    
                    // fallback
                    if (nil == value)
                        value = [obj description];
                    
                    // now replace this and future occurrences of the string
                    [string replaceOccurrencesOfString:key withString:value options:NSCaseInsensitiveSearch|NSLiteralSearch range:NSMakeRange(r.location, [string length] - r.location)];
                }
            }
                
            NSDictionary *properties = [[NSDictionary alloc] initWithObjectsAndKeys:@"text/html", kQLPreviewPropertyMIMETypeKey, @"utf-8", kQLPreviewPropertyTextEncodingNameKey, nil];
            CFDataRef data = CFBridgingRetain([string dataUsingEncoding:NSUTF8StringEncoding]);
            if (nil != data) {
                QLPreviewRequestSetDataRepresentation(preview, data, kUTTypeHTML, (__bridge CFDictionaryRef)properties);
                CFRelease(data);
            } else{
                err = 1;
            }
            
        } else if (UTTypeEqual(CFSTR("net.sourceforge.bibdesk.bdsksearch"), contentTypeUTI)) {
            
            NSMutableAttributedString *attributedString = [[NSMutableAttributedString alloc] init];
            NSAttributedString *attrString;
            
            NSFont *keyFont = [NSFont userFixedPitchFontOfSize:11.0];
            NSFont *valueFont = [NSFont userFixedPitchFontOfSize:12.0];
            NSDictionary *keyAttrs = [NSDictionary dictionaryWithObjectsAndKeys:keyFont, NSFontAttributeName, nil];
            NSDictionary *valueAttrs = [NSDictionary dictionaryWithObjectsAndKeys:valueFont, NSFontAttributeName, nil];
            NSDictionary *dictionary = [NSDictionary dictionaryWithContentsOfURL:(__bridge NSURL *)url error:NULL];
            NSArray *keys = [NSArray arrayWithObjects:@"name", @"type", @"database", @"host", @"port", @"search term", nil];
            for (NSString *key in keys) {
                NSString *value = [dictionary objectForKey:key];
                if (value == nil)
                    continue;
                NSMutableString *label = [NSMutableString string];
                [label appendString:[key capitalizedString]];
                [label appendString:@":"];
                while ([label length] < 13)
                    [label appendString:@" "];
                value = [value stringByAppendingString:@"\n"];
                attrString = [[NSAttributedString alloc] initWithString:label attributes:keyAttrs];
                [attributedString appendAttributedString:attrString];
                attrString = [[NSAttributedString alloc] initWithString:value attributes:valueAttrs];
                [attributedString appendAttributedString:attrString];
            }
            
            [attributedString fixAttributesInRange:NSMakeRange(0, [attributedString length])];
            
            CFDataRef data = CFBridgingRetain([attributedString RTFFromRange:NSMakeRange(0, [attributedString length]) documentAttributes:[NSDictionary dictionaryWithObjectsAndKeys:NSRTFTextDocumentType, NSDocumentTypeDocumentAttribute, nil]]);
            
            if (data) {
                QLPreviewRequestSetDataRepresentation(preview, data, kUTTypeRTF, NULL);
                CFRelease(data);
            } else {
                err = 2;
            }
            
        } else if (UTTypeConformsTo(contentTypeUTI, kUTTypePlainText)) {
            
            NSStringEncoding usedEncoding;
            NSString *btString = [[NSString alloc] initWithContentsOfURL:(__bridge NSURL *)url usedEncoding:&usedEncoding error:NULL];
            if (nil == btString)
                btString = [[NSString alloc] initWithContentsOfURL:(__bridge NSURL *)url encoding:[NSString defaultCStringEncoding] error:NULL];
            if (nil == btString)
                btString = [[NSString alloc] initWithContentsOfURL:(__bridge NSURL *)url encoding:NSISOLatin1StringEncoding error:NULL];
            
            if (btString) {
                if (UTTypeEqual(CFSTR("org.tug.tex.bibtex"), contentTypeUTI)) {
                    CFDataRef data = CFBridgingRetain([BDSKSyntaxHighlighter RTFDataWithBibTeXString:btString]);
                    if (data) {
                        QLPreviewRequestSetDataRepresentation(preview, data, kUTTypeRTF, NULL);
                        CFRelease(data);
                    } else {
                        err = 2;
                    }
                }
                else {
                    // some other plain text type...
                    CFDataRef data = CFBridgingRetain([btString dataUsingEncoding:NSUnicodeStringEncoding]);
                    // encoding must be a CF encoding
                    NSNumber *encoding = [NSNumber numberWithUnsignedInteger:CFStringConvertNSStringEncodingToEncoding(NSUnicodeStringEncoding)];
                    NSDictionary *properties = [[NSDictionary alloc] initWithObjectsAndKeys:encoding, kQLPreviewPropertyStringEncodingKey, nil];
                    if (data) {
                        QLPreviewRequestSetDataRepresentation(preview, data, kUTTypePlainText, (__bridge CFDictionaryRef)properties);
                        CFRelease(data);
                    } else {
                        err = 2;
                    }
                }
                
            } else {
                err = 3;
            }
        }

    }
    
    return err;
}

void CancelPreviewGeneration(void* thisInterface, QLPreviewRequestRef preview)
{
    // implement only if supported
}
