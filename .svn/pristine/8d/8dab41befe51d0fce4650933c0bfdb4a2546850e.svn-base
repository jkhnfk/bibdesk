//
//  BibPref_Export.h
//  Bibdesk
//
//  Created by Adam Maxwell on 05/18/06.
/*
 This software is Copyright (c) 2006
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
#import "BDSKPreferencePane.h"
#import "BDSKOutlineView.h"

NS_ASSUME_NONNULL_BEGIN

typedef NS_ENUM(NSInteger, BDSKTemplateListType) {
    BDSKTemplateListExport = 0,
    BDSKTemplateListService = 1
};

@class BDSKTemplate;

@interface BibPref_Export : BDSKPreferencePane <BDSKOutlineViewDelegate, NSOutlineViewDataSource> {
    BDSKOutlineView *outlineView;
    NSMutableArray<BDSKTemplate *> *itemNodes;
    NSMutableArray<NSString *> *roles;
    NSArray<NSString *> *fileTypes;
    BDSKTemplateListType templatePrefList;
    BDSKTemplate *draggedTemplate;
    NSSegmentedControl *addRemoveButton;
    NSButton *exportRadioButton;
    NSButton *serviceRadioButton;
    NSWindow *chooseMainPageSheet;
    NSPopUpButton *chooseMainPagePopup;
}

@property (nonatomic, nullable, strong) IBOutlet BDSKOutlineView *outlineView;
@property (nonatomic, nullable, strong) IBOutlet NSSegmentedControl *addRemoveButton;
@property (nonatomic, nullable, strong) IBOutlet NSButton *exportRadioButton;
@property (nonatomic, nullable, strong) IBOutlet NSButton *serviceRadioButton;
@property (nonatomic, nullable, strong) IBOutlet NSWindow *chooseMainPageSheet;
@property (nonatomic, nullable, strong) IBOutlet NSPopUpButton *chooseMainPagePopup;

@property (nonatomic) BDSKTemplateListType templatePrefList;

- (IBAction)resetDefaultFiles:(nullable id)sender;

- (IBAction)addRemoveNode:(nullable id)sender;

- (IBAction)changeName:(nullable id)sender;
- (IBAction)changeRole:(nullable id)sender;

- (IBAction)revealInFinder:(nullable id)sender;
- (IBAction)chooseFile:(nullable id)sender;
- (IBAction)chooseFileDoubleAction:(nullable id)sender;

- (IBAction)dismissChooseMainPageSheet:(nullable id)sender;

@end

NS_ASSUME_NONNULL_END
