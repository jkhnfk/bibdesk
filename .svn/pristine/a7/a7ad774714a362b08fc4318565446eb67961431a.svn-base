//
//  BDSKDocumentGroupViewController.m
//  BibDesk
//
//  Created by Christiaan Hofman on 10/04/2026.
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

#import "BDSKDocumentGroupViewController.h"
#import "BibDocument.h"
#import "BibDocument_DataSource.h"
#import "BibDocument_UI.h"
#import "BDSKGroupOutlineView.h"
#import "BDSKTypeSelectHelper.h"
#import "BDSKStringConstants.h"

@implementation BDSKDocumentGroupViewController

@synthesize document, outlineView;

- (NSString *)nibName {
    return @"DocumentGroupView";
}

- (void)viewDidLoad {
    [super viewDidLoad];
    [outlineView setStronglyReferencesItems:YES];
    
    [outlineView setFontNamePreferenceKey:BDSKGroupTableViewFontNameKey];
    [outlineView setFontSizePreferenceKey:BDSKGroupTableViewFontSizeKey];
    
    [outlineView sizeToFit];
    
    BDSKTypeSelectHelper *typeSelectHelper = [[BDSKTypeSelectHelper alloc] init];
    [typeSelectHelper setCyclesSimilarResults:NO];
    [typeSelectHelper setMatchesPrefix:NO];
    [outlineView setTypeSelectHelper:typeSelectHelper];
    
    [outlineView setDelegate:document];
    [outlineView setDataSource:document];
    [[outlineView menu] setDelegate:document];
    
    [outlineView registerForDraggedTypes:@[BDSKPasteboardTypePublications, NSPasteboardTypeURL, NSPasteboardTypeFileURL, NSFilenamesPboardType, NSURLPboardType, NSPasteboardTypeString]];
    
    [outlineView setDraggingSourceOperationMask:NSDragOperationEvery forLocal:YES];
    [outlineView setDraggingSourceOperationMask:NSDragOperationCopy forLocal:NO];
}

- (void)setDocument:(BibDocument *)newDocument {
    if (document != newDocument) {
        if (newDocument == nil) {
            [outlineView setDataSource:newDocument];
            [outlineView setDelegate:newDocument];
            [[outlineView menu] setDelegate:newDocument];
            [outlineView setFontNamePreferenceKey:nil];
            [outlineView setFontSizePreferenceKey:nil];
            [outlineView setTypeSelectHelper:nil];
        }
        document = newDocument;
    }
}

@end
