//
//  BDSKFileMatcher.h
//  Bibdesk
//
//  Created by Adam Maxwell on 02/09/07.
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

#import <Cocoa/Cocoa.h>
#import <Quartz/Quartz.h>
#import <stdatomic.h>

NS_ASSUME_NONNULL_BEGIN

@class BDSKOutlineView, BDSKTreeNode, BibItem;

@interface BDSKFileMatcher : NSWindowController <NSOutlineViewDelegate, NSOutlineViewDataSource, QLPreviewPanelDataSource, QLPreviewPanelDelegate>
{
    BDSKOutlineView *outlineView;
    NSProgressIndicator *progressIndicator;
    NSTextField *statusField;
    NSButton *abortButton;
    NSButton *configureButton;
    
    NSMutableArray<BDSKTreeNode *> *matches;
    dispatch_group_t group;
    _Atomic(BOOL) shouldAbort;
    
    BOOL documentWasRemoved;
}

@property (class, nonatomic, readonly) BDSKFileMatcher *sharedFileMatcher;

@property (nonatomic, nullable, strong) IBOutlet BDSKOutlineView *outlineView;
@property (nonatomic, nullable, strong) IBOutlet NSProgressIndicator *progressIndicator;
@property (nonatomic, nullable, strong) IBOutlet NSTextField *statusField;
@property (nonatomic, nullable, strong) IBOutlet NSButton *abortButton;
@property (nonatomic, nullable, strong) IBOutlet NSButton *configureButton;

- (void)matchFiles:(NSArray<NSURL *> *)absoluteURLs withPublications:(nullable NSArray<BibItem *> *)pubs;

- (IBAction)openAction:(nullable id)sender;
- (IBAction)abort:(nullable id)sender;
- (IBAction)configure:(nullable id)sender;
- (IBAction)previewAction:(nullable id)sender;

@end

NS_ASSUME_NONNULL_END
