//
//  BDSKPreviewProvider.m
//  BibDeskQuickLookPreview
//
//  Created by Christiaan Hofman on 22/05/2026.
/*
 This software is Copyright (c) 2026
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

#import "BDSKPreviewProvider.h"
#import "BDSKSyntaxHighlighter.h"


@implementation BDSKPreviewProvider

/*

 Use a QLPreviewProvider to provide data-based previews.
 
 To set up your extension as a data-based preview extension:

 - Modify the extension's Info.plist by setting
   <key>QLIsDataBasedPreview</key>
   <true/>
 
 - Add the supported content types to QLSupportedContentTypes array in the extension's Info.plist.

 - Change the NSExtensionPrincipalClass to this class.
   e.g.
   <key>NSExtensionPrincipalClass</key>
   <string>PreviewProvider</string>
 
 - Implement providePreviewForFileRequest:completionHandler:
 
 */

- (void)providePreviewForFileRequest:(QLFilePreviewRequest *)request completionHandler:(void (^)(QLPreviewReply * reply, NSError * error))handler
{
    NSURL *fileURL = [request fileURL];
    UTType *type = nil;
    CGSize contentSize = CGSizeMake(800, 800);
    QLPreviewReply *reply = nil;
    
    [fileURL getResourceValue:&type forKey:NSURLContentTypeKey error:NULL];
    
    if ([type conformsToType:[UTType typeWithIdentifier:@"net.sourceforge.bibdesk.bdskcache"]]) {
        
        reply = [[QLPreviewReply alloc] initWithDataOfContentType:UTTypeHTML contentSize:contentSize dataCreationBlock:^NSData *(QLPreviewReply *replyToUpdate, NSError **error) {
            
            NSURL *templateURL = [[NSBundle mainBundle] URLForResource:@"BibDeskQuickLook" withExtension:@"html"];
            NSMutableString *string = [[NSMutableString alloc] initWithContentsOfURL:templateURL encoding:NSUTF8StringEncoding error:NULL];
            NSMutableDictionary *mdItem = [[NSMutableDictionary alloc] initWithContentsOfURL:fileURL];
            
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
                
            NSData *data = [string dataUsingEncoding:NSUTF8StringEncoding];
            
            [replyToUpdate setStringEncoding:NSUTF8StringEncoding];
            
            return data;
        }];
        
    } else if ([type conformsToType:[UTType typeWithIdentifier:@"net.sourceforge.bibdesk.bdsksearch"]]) {
        
        reply = [[QLPreviewReply alloc] initWithDataOfContentType:UTTypeRTF contentSize:contentSize dataCreationBlock:^NSData *(QLPreviewReply *replyToUpdate, NSError **error) {
            
            NSMutableAttributedString *attributedString = [[NSMutableAttributedString alloc] init];
            NSAttributedString *attrString;
            
            NSFont *keyFont = [NSFont userFixedPitchFontOfSize:11.0];
            NSFont *valueFont = [NSFont userFixedPitchFontOfSize:12.0];
            NSDictionary *keyAttrs = [NSDictionary dictionaryWithObjectsAndKeys:keyFont, NSFontAttributeName, nil];
            NSDictionary *valueAttrs = [NSDictionary dictionaryWithObjectsAndKeys:valueFont, NSFontAttributeName, nil];
            NSDictionary *dictionary = [NSDictionary dictionaryWithContentsOfURL:fileURL error:NULL];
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
            
            NSData *data = [attributedString RTFFromRange:NSMakeRange(0, [attributedString length]) documentAttributes:@{NSDocumentTypeDocumentAttribute:NSRTFTextDocumentType}];
            
            return data;
        }];
        
    } else if ([type conformsToType:[UTType typeWithIdentifier:@"org.tug.tex.bibtex"]]) {
        
        reply = [[QLPreviewReply alloc] initWithDataOfContentType:UTTypeRTF contentSize:contentSize dataCreationBlock:^NSData *(QLPreviewReply *replyToUpdate, NSError **error) {
            
            NSStringEncoding usedEncoding;
            NSString *btString = [[NSString alloc] initWithContentsOfURL:fileURL usedEncoding:&usedEncoding error:NULL];
            if (nil == btString)
                btString = [[NSString alloc] initWithContentsOfURL:fileURL encoding:[NSString defaultCStringEncoding] error:NULL];
            if (nil == btString)
                btString = [[NSString alloc] initWithContentsOfURL:fileURL encoding:NSISOLatin1StringEncoding error:NULL];
            
            if (btString) {
                NSData *data = [BDSKSyntaxHighlighter RTFDataWithBibTeXString:btString];
                
                return data;
            }
            return nil;
        }];
        
    } else if ([type conformsToType:UTTypePlainText]) {
        
        reply = [[QLPreviewReply alloc] initWithDataOfContentType:UTTypeUTF8PlainText contentSize:contentSize dataCreationBlock:^NSData *(QLPreviewReply *replyToUpdate, NSError **error) {
            
            NSStringEncoding usedEncoding;
            NSString *btString = [[NSString alloc] initWithContentsOfURL:fileURL usedEncoding:&usedEncoding error:NULL];
            if (nil == btString)
                btString = [[NSString alloc] initWithContentsOfURL:fileURL encoding:[NSString defaultCStringEncoding] error:NULL];
            if (nil == btString)
                btString = [[NSString alloc] initWithContentsOfURL:fileURL encoding:NSISOLatin1StringEncoding error:NULL];
            
            if (btString) {
                NSData *data = [btString dataUsingEncoding:NSUTF8StringEncoding];
                
                [replyToUpdate setStringEncoding:NSUTF8StringEncoding];
                
                return data;
            }
            return nil;
        }];
        
    }
    
    handler(reply, nil);
}

@end

