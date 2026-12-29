//
//  BDSKItemPasteboardHelper.m
//
//  Created by Christiaan Hofman on 13/10/06.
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

#import "BDSKItemPasteboardHelper.h"
#import "BDSKTeXTask.h"
#import "BibItem.h"
#import "NSArray_BDSKExtensions.h"
#import "NSPasteboard_BDSKExtensions.h"
#import <Quartz/Quartz.h>

#define TYPES_KEY @"types"
#define DRAGCOPYTYPE_KEY @"dragCopyType"
#define ITEMS_KEY @"items"
#define ARCHIVEDDATA_KEY @"archivedData"
#define BIBTEXSTRING_KEY @"bibTeXString"
#define CITEKEYS_KEY @"citeKeys"
#define TEXTASKRESULT_KEY @"texTaskResult"


@interface BDSKItemPasteboardHelper () <BDSKTeXTaskDelegate>

- (BOOL)pasteboardIsValid:(NSPasteboard *)pboard;
- (void)setPromisedTypes:(NSMutableArray *)types items:(NSArray *)items dragCopyType:(BDSKDragCopyType)dragCopyType forPasteboard:(NSPasteboard *)pboard;
- (void)removePromisedType:(NSString *)type forPasteboard:(NSPasteboard *)pboard;
- (void)removePromisedTypesForPasteboard:(NSPasteboard *)pboard;
- (void)startTeXTaskForPasteboard:(NSPasteboard *)pboard;
- (void)terminateTeXTasks;

@end

@implementation BDSKItemPasteboardHelper

@synthesize delegate;

- (void)dealloc {
    // we should have already cleared everything in the final call to removePromisedTypesForPasteboard:
    [self terminateTeXTasks];
}

- (void)setDelegate:(id<BDSKItemPasteboardHelperDelegate>)newDelegate {
    if (newDelegate != delegate) {
        if (delegate) {
            [promisedPboardTypes enumerateKeysAndObjectsUsingBlock:^(NSString *name, NSMutableDictionary *dict, BOOL *stop){
                NSArray *items = [dict objectForKey:ITEMS_KEY];
                if (items) {
                    NSArray *types = [dict objectForKey:TYPES_KEY];
                    if ([types containsObject:BDSKPasteboardTypePublications]) {
                        NSData *data = [BibItem archivedPublications:items];
                        if (data)
                            [dict setObject:data forKey:ARCHIVEDDATA_KEY];
                    }
                    if ([types containsObject:NSPasteboardTypePDF] || [types containsObject:NSPasteboardTypeRTF] || [types containsObject:NSPasteboardTypeString]) {
                        // the remaining type needs a texTask
                        // get intermediate data so we don't need the delegate and the items
                        NSString *bibString = nil;
                        bibString = [delegate pasteboardHelper:self bibTeXStringForItems:items];
                        if (bibString != nil) {
                            [dict setObject:bibString forKey:BIBTEXSTRING_KEY];
                            [dict setObject:[items valueForKey:@"citeKey"] forKey:CITEKEYS_KEY];
                        }
                    }
                    [dict removeObjectForKey:ITEMS_KEY];
                }
            }];
        }
        delegate = newDelegate;
        if (delegate == nil && promisedPboardTypes == nil)
            [self terminateTeXTasks];
    }
}

#pragma mark Promising and adding data

- (void)writeItems:(NSArray *)items textRepresentation:(id)text forDragCopyType:(BDSKDragCopyType)dragCopyType toPasteboard:(NSPasteboard *)pboard {
    
    NSMutableArray *types = [NSMutableArray arrayWithObjects:BDSKPasteboardTypePublications, nil];
    
    switch (dragCopyType) {
        case BDSKDragCopyPDF:
            [types addObject:NSPasteboardTypePDF];
            break;
        case BDSKDragCopyRTF:
            [types addObject:NSPasteboardTypeRTF];
            break;
        case BDSKDragCopyLaTeX:
        case BDSKDragCopyLTB:
            [types addObject:NSPasteboardTypeString];
            break;
        default:
            break;
    }
    
    [pboard clearContents];
    
    BDSKASSERT([promisedPboardTypes objectForKey:[pboard name]] == nil);
    
    [self setPromisedTypes:types items:items dragCopyType:dragCopyType forPasteboard:pboard];
        
    if (dragCopyType == BDSKDragCopyURL)
        [pboard writeURLs:[items valueForKey:@"bdskURL"] names:[items valueForKey:@"citeKey"]];
    else if (text)
        [pboard writeObjects:@[text]];
    
    NSPasteboardItem *item = [[pboard pasteboardItems] firstObject];;
    if (item == nil) {
        item = [[NSPasteboardItem alloc] init];
        [item setDataProvider:self forTypes:types];
        [pboard writeObjects:@[item]];
    } else {
        [item setDataProvider:self forTypes:types];
    }
}

#pragma mark NSPasteboardItemDataProvider protocol methods

// we generate PDF, RTF, LaTeX, LTB, and archived items data only when they are dropped or pasted
- (void)pasteboard:(NSPasteboard *)pboard item:(NSPasteboardItem *)item provideDataForType:(NSString *)type {

    if ([NSThread isMainThread] == NO) {
        dispatch_sync(dispatch_get_main_queue(), ^{
            [self pasteboard:pboard item:item provideDataForType:type];
        });
        return;
    }
    
    NSData *data = nil;
    NSString *string = nil;
    NSString *pbName = [pboard name];
    NSMutableDictionary *dict = [self pasteboardIsValid:pboard] ? [promisedPboardTypes objectForKey:pbName] : nil;
    NSArray *items = [dict objectForKey:ITEMS_KEY];
    
    if ([type isEqualToString:BDSKPasteboardTypePublications]) {
        if (items) {
            data = [BibItem archivedPublications:items];
        } else {
            data = [dict objectForKey:ARCHIVEDDATA_KEY];
        }
    } else if (dict) {
        id result = [dict objectForKey:TEXTASKRESULT_KEY];
        
        if (result == nil) {
            if ([texTasks objectForKey:pbName] == nil)
                [self startTeXTaskForPasteboard:pboard];
            
            if (generatorCount++ == 0 && [delegate respondsToSelector:@selector(pasteboardHelperWillBeginGenerating:)])
                [delegate pasteboardHelperWillBeginGenerating:self];
            
            NSDate *start = [[NSDate alloc] init];
            while ([texTasks objectForKey:pbName] && [promisedPboardTypes objectForKey:pbName] == dict) {
                NSDate *next = [[NSDate alloc] initWithTimeIntervalSinceNow:0.1];
                if ([next timeIntervalSinceDate:start] > 60.0) {
                    break;
                }
                [[NSRunLoop currentRunLoop] runMode:NSDefaultRunLoopMode beforeDate:next];
            }
            
            result = [dict objectForKey:TEXTASKRESULT_KEY];
            
            if (--generatorCount == 0 && [delegate respondsToSelector:@selector(pasteboardHelperDidEndGenerating:)])
                [delegate pasteboardHelperDidEndGenerating:self];
        }
        
        if ([result isKindOfClass:[NSString class]])
            string = result;
        else
            data = result;
    }
    
    if (string) {
        [item setString:string forType:type];
    } else if (data) {
        [item setData:data forType:type];
    } else {
        [item setData:[NSData data] forType:type];
        NSBeep();
    }
    
    [self removePromisedType:type forPasteboard:pboard];
}

- (void)pasteboardFinishedWithDataProvider:(NSPasteboard *)pboard {
    BDSKENSURE_MAIN_THREAD( [self removePromisedTypesForPasteboard:pboard]; );
}

#pragma mark Promised items

- (NSArray *)promisedItemsForPasteboard:(NSPasteboard *)pboard {
    return [self pasteboardIsValid:pboard] ? [[promisedPboardTypes objectForKey:[pboard name]] objectForKey:ITEMS_KEY] : nil;
}

#pragma mark Private

- (BOOL)pasteboardIsValid:(NSPasteboard *)pboard
{
    // see bug #1791132 https://sourceforge.net/tracker/index.php?func=detail&aid=1791132&group_id=61487&atid=497423
    // the system pboard server seems to go down periodically, which gives us various objectForKey:nil exceptions
    static BOOL didAlert = NO;
    BOOL isValid = (nil != [pboard name]);
    
    // only show the panel once; this may be called when closing/quitting after seeing the warning
    if (NO == didAlert && NO == isValid) {
        NSAlert *alert = [[NSAlert alloc] init];
        [alert setMessageText:NSLocalizedString(@"Unable to access clipboard", @"alert title for system problem")];
        [alert setInformativeText:NSLocalizedString(@"The system clipboard is not working.  If restarting your system does not solve this problem, please report a bug using BibDesk's Help menu.", @"error message when copy/paste fails")];
        [alert runModal];
        didAlert = YES;
    }
    else if (NO == isValid) {
        // more subtle reminder in case the user ignores the warning
        NSBeep();
    }
    return isValid;
}

- (void)setPromisedTypes:(NSMutableArray *)types items:(NSArray *)items dragCopyType:(BDSKDragCopyType)dragCopyType forPasteboard:(NSPasteboard *)pboard {
    if ([self pasteboardIsValid:pboard]) {
        NSMutableDictionary *dict = [NSMutableDictionary dictionaryWithObjectsAndKeys:types, TYPES_KEY, [NSNumber numberWithInteger:dragCopyType], DRAGCOPYTYPE_KEY, nil];
        if (pboard == [NSPasteboard generalPasteboard]) {
            // Save intermediate data for the clipboard, as the items may change before pasting
            NSString *bibString = [delegate pasteboardHelper:self bibTeXStringForItems:items];
            if (bibString != nil) {
                [dict setObject:bibString forKey:BIBTEXSTRING_KEY];
                [dict setObject:[items valueForKey:@"citeKey"] forKey:CITEKEYS_KEY];
            }
            NSData *data = [BibItem archivedPublications:items];
            if (data != nil)
                [dict setObject:data forKey:ARCHIVEDDATA_KEY];
        } else {
            [dict setObject:items forKey:ITEMS_KEY];
        }
        if (promisedPboardTypes == nil) {
            promisedPboardTypes = [[NSMutableDictionary alloc] initWithCapacity:2];
            // we should stay around as pboard owner until all types are delivered or cleared
            // we use promisedPboardTypes != nil to signal that we retain ourselves
            strongSelf = self;
        }
        [promisedPboardTypes setObject:dict forKey:[pboard name]];
        if ([types count] > 1 && pboard == [NSPasteboard generalPasteboard])
            [self startTeXTaskForPasteboard:pboard];
    }
}

- (void)removePromisedType:(NSString *)type forPasteboard:(NSPasteboard *)pboard {
    if ([self pasteboardIsValid:pboard]) {
        NSString *pbName = [pboard name];
        NSMutableDictionary *dict = [promisedPboardTypes objectForKey:pbName];
        if (dict) {
            NSMutableArray *types = [dict objectForKey:TYPES_KEY];
            [types removeObject:type];
            if ([type isEqualToString:BDSKPasteboardTypePublications]) {
                [dict removeObjectForKey:ARCHIVEDDATA_KEY];
            } else {
                BDSKTeXTask *currentTask = [texTasks objectForKey:pbName];
                if (currentTask) {
                    if (currentTask == texTask)
                        [currentTask cancel];
                    else
                        [currentTask terminate];
                    [texTasks removeObjectForKey:pbName];
                }
                [dict removeObjectForKey:TEXTASKRESULT_KEY];
                [dict removeObjectForKey:BIBTEXSTRING_KEY];
                [dict removeObjectForKey:CITEKEYS_KEY];
            }
            if ([types count] == 0)
                [self removePromisedTypesForPasteboard:pboard];
        }
    }
}

- (void)removePromisedTypesForPasteboard:(NSPasteboard *)pboard {
    if ([self pasteboardIsValid:pboard]) {
        NSString *pbName = [pboard name];
        BDSKTeXTask *currentTask = [texTasks objectForKey:pbName];
        if (currentTask) {
            if (currentTask == texTask)
                [currentTask cancel];
            else
                [currentTask terminate];
            [texTasks removeObjectForKey:pbName];
        }
        [promisedPboardTypes removeObjectForKey:pbName];
        if ([promisedPboardTypes count] == 0 && promisedPboardTypes != nil) {
            if (delegate == nil)
                [self terminateTeXTasks];
            promisedPboardTypes = nil;
            // we used promisedPboardTypes != nil to signal we retained ourselves
            // see setPromisedTypes:items:dragCopyType:forPasteboard:
            strongSelf = nil;
        }
    }
}

- (void)startTeXTaskForPasteboard:(NSPasteboard *)pboard {
    NSDictionary *dict = [promisedPboardTypes objectForKey:[pboard name]];
    
    NSString *bibString = [dict objectForKey:BIBTEXSTRING_KEY];
    NSArray *citeKeys = [dict objectForKey:CITEKEYS_KEY];
    if (bibString == nil && citeKeys == nil) {
        NSArray *items = [dict objectForKey:ITEMS_KEY];
        if (items != nil) {
            bibString = [delegate pasteboardHelper:self bibTeXStringForItems:items];
            citeKeys = [items valueForKey:@"citeKey"];
        }
    }
    
    BDSKGenerateType generatedType = BDSKDragCopyPDF;
    switch ([[dict objectForKey:DRAGCOPYTYPE_KEY] integerValue]) {
        case BDSKDragCopyLaTeX : generatedType = BDSKGenerateLaTeX; break;
        case BDSKDragCopyLTB : generatedType = BDSKGenerateAMSRefsLaTeX; break;
        default: break;
    }
    
    BDSKTeXTask *currentTask = nil;
    
    if (texTask && [[texTasks allValues] containsObject:texTask] == NO) {
        currentTask = texTask;
    } else {
        currentTask = [[BDSKTeXTask alloc] initWithFileName:@"bibcopy"];
        [currentTask setDelegate:self];
        if (texTask == nil)
            texTask = currentTask;
    }
    
    if (texTasks == nil)
        texTasks = [[NSMutableDictionary alloc] init];
    [texTasks setObject:currentTask forKey:[pboard name]];
    
    [currentTask runWithBibTeXString:bibString citeKeys:citeKeys generateType:generatedType];
}

- (void)terminateTeXTasks {
    [[texTasks allValues] makeObjectsPerformSelector:@selector(terminate)];
    if (texTask && [[texTasks allValues] containsObject:texTask] == NO)
        [texTask terminate];
    texTasks = nil;
    texTask = nil;
}

- (void)texTask:(BDSKTeXTask *)aTexTask finishedWithResult:(BOOL)success {
    NSString *pbName = [[texTasks allKeysForObject:aTexTask] firstObject];
    if (pbName) {
        NSMutableDictionary *dict = [promisedPboardTypes objectForKey:pbName];
        BDSKDragCopyType dragCopyType = [[dict objectForKey:DRAGCOPYTYPE_KEY] integerValue];
        id result = nil;
        if (dragCopyType == BDSKDragCopyLaTeX || dragCopyType == BDSKDragCopyLTB) {
            result = [aTexTask laTeXString];
        } else {
            result = [aTexTask PDFData];
            if (dragCopyType == BDSKDragCopyRTF && result) {
                PDFDocument *pdfDoc = [[PDFDocument alloc] initWithData:result];
                NSUInteger i, count = [pdfDoc pageCount];
                NSMutableAttributedString *attrString = [[NSMutableAttributedString alloc] init];
                [attrString beginEditing];
                for (i = 0; i < count; i++) {
                    if (i > 0)
                        [[attrString mutableString] appendString:@"\n"];
                    NSAttributedString *pageString = [[pdfDoc pageAtIndex:i] attributedString];
                    if (pageString)
                        [attrString appendAttributedString:pageString];
                }
                [attrString endEditing];
                result = [attrString RTFFromRange:NSMakeRange(0, [attrString length]) documentAttributes:@{NSDocumentTypeDocumentAttribute:NSRTFTextDocumentType}];
            }
        }
        [dict setObject:result ?: [NSData data] forKey:TEXTASKRESULT_KEY];
        [texTasks removeObjectForKey:pbName];
    }
}

@end

