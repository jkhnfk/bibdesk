//
//  BDSKPreferenceController.h
//  Bibdesk
//
//  Created by Adam Maxwell on 05/04/06.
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

NS_ASSUME_NONNULL_BEGIN

@class SPUStandardUpdaterController, BDSKPreferenceRecord, BDSKPreferencePane;

@interface BDSKPreferenceController : NSWindowController <NSToolbarDelegate, NSWindowDelegate, NSTouchBarDelegate> {
    NSView *controlView;
    NSButton *revertButton;
    NSButton *revertAllButton;
    NSButton *helpButton;
    NSSegmentedControl *iconsButton;
    NSSegmentedControl *goLeftRightButton;
    NSSearchField *searchField;
    NSTextField *titleField;
    NSButton *tbRevertButton;
    NSButton *tbRevertAllButton;
    NSView *iconView;
    CALayer *spotlightLayer;
    NSTextView *fieldEditor;
    NSMutableArray<NSString *> *categories;
    NSMutableDictionary<NSString *, NSDictionary<NSString *, id> *> *categoryDicts;
    NSMutableDictionary<NSString *, BDSKPreferenceRecord *> *records;
    NSMutableDictionary<NSString *, BDSKPreferencePane *> *panes;
    NSString *selectedPaneIdentifier;
    NSMutableDictionary<NSString *, NSToolbarItem *> *toolbarItems;
    NSString *helpBookName;
    NSMutableDictionary<NSString *, NSString *> *identifierSearchTerms;
    NSMutableDictionary<NSString *, NSButton *> *iconButtons;
    SPUStandardUpdaterController *updaterController;
}

- (instancetype)init NS_DESIGNATED_INITIALIZER;

@property (class, nonatomic, readonly) BDSKPreferenceController *sharedPreferenceController;

@property (nonatomic, nullable, strong) IBOutlet NSView *controlView;
@property (nonatomic, nullable, strong) IBOutlet NSButton *revertButton;
@property (nonatomic, nullable, strong) IBOutlet NSButton *revertAllButton;
@property (nonatomic, nullable, strong) IBOutlet NSButton *helpButton;
@property (nonatomic, nullable, strong) IBOutlet NSSegmentedControl *iconsButton;
@property (nonatomic, nullable, strong) IBOutlet NSSegmentedControl *goLeftRightButton;
@property (nonatomic, nullable, strong) IBOutlet NSSearchField *searchField;
@property (nonatomic, nullable, strong) IBOutlet NSTextField *titleField;
@property (nonatomic, nullable, strong) IBOutlet SPUStandardUpdaterController *updaterController;

- (IBAction)revertPaneDefaults:(nullable id)sender;
- (IBAction)revertAllDefaults:(nullable id)sender;
- (IBAction)showHelp:(nullable id)sender;
- (IBAction)showAll:(id)sender;
- (IBAction)showNextPreviousPane:(nullable id)sender;
- (IBAction)search:(nullable id)sender;
- (IBAction)changeFont:(nullable id)sender;

@property (nonatomic, readonly) NSArray<NSString *> *categories;
- (NSArray<NSString *> *)paneIdentifiersForCategory:(NSString *)category;
@property (nonatomic, readonly) NSArray<NSString *> *allPaneIdentifiers;

@property (nonatomic, readonly) NSString *selectedPaneIdentifier;

- (void)selectPaneWithIdentifier:(NSString *)identifier;

@end


@interface BDSKTitleCell : NSTextFieldCell
@end

NS_ASSUME_NONNULL_END
