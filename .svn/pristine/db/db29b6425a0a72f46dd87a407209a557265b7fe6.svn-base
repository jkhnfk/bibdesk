//
//  BDSKMacroWindowController.h
//  BibDesk
//
//  Created by Michael McCracken on 2/21/05.
/*
 This software is Copyright (c) 2005
 Michael O. McCracken. All rights reserved.

 Redistribution and use in source and binary forms, with or without
 modification, are permitted provided that the following conditions
 are met:

 - Redistributions of source code must retain the above copyright
   notice, this list of conditions and the following disclaimer.

 - Redistributions in binary form must reproduce the above copyright
    notice, this list of conditions and the following disclaimer in
    the documentation and/or other materials provided with the
    distribution.

 - Neither the name of Michael O. McCracken nor the names of any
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
#import "BDSKTableView.h"

NS_ASSUME_NONNULL_BEGIN

@class BDSKMacroResolver, BDSKTableView, BDSKComplexStringFormatter, BDSKMacro;

@interface BDSKMacroWindowController : NSWindowController <NSTableViewDelegate, NSTableViewDataSource, NSTouchBarDelegate> {
    NSArrayController *arrayController;
    BDSKTableView *tableView;
    NSButton *closeButton;
    NSSegmentedControl *addRemoveButton;
    BDSKMacroResolver *macroResolver;
    NSMutableArray<BDSKMacro *> *macros;
	BDSKComplexStringFormatter *tableCellFormatter;
    BOOL isEditable;
    BOOL showAll;
}

- (instancetype)initWithMacroResolver:(BDSKMacroResolver *)aMacroResolver NS_DESIGNATED_INITIALIZER;

- (nullable instancetype)initWithCoder:(NSCoder *)coder NS_UNAVAILABLE;

@property (nonatomic, nullable, strong) IBOutlet NSArrayController *arrayController;
@property (nonatomic, nullable, strong) IBOutlet BDSKTableView *tableView;
@property (nonatomic, nullable, strong) IBOutlet NSButton *closeButton;
@property (nonatomic, nullable, strong) IBOutlet NSSegmentedControl *addRemoveButton;

@property (nonatomic, readonly) BDSKMacroResolver *macroResolver;

- (NSArray<BDSKMacro *> *)macros;
- (void)setMacros:(NSArray<BDSKMacro *> *)newMacros;
- (NSUInteger)countOfMacros;
- (BDSKMacro *)objectInMacrosAtIndex:(NSUInteger)idx;
- (void)insertObject:(BDSKMacro *)obj inMacrosAtIndex:(NSUInteger)idx;
- (void)removeObjectFromMacrosAtIndex:(NSUInteger)idx;
- (void)replaceObjectInMacrosAtIndex:(NSUInteger)idx withObject:(BDSKMacro *)obj;

- (IBAction)addRemoveMacro:(nullable id)sender;
- (BOOL)addMacrosFromBibTeXString:(NSString *)aString;

- (IBAction)closeAction:(nullable id)sender;

- (IBAction)search:(nullable id)sender;

- (IBAction)changeShowAll:(nullable id)sender;

- (IBAction)editSelectedFieldAsRawBibTeX:(id)sender;

- (IBAction)changeMacro:(nullable id)sender;
- (IBAction)changeDefinition:(nullable id)sender;

- (void)handleMacroChangedNotification:(NSNotification *)notif;
- (void)handleGroupWillBeRemovedNotification:(NSNotification *)notif;

- (void)reloadMacros;

@end

@interface MacroKeyFormatter : NSFormatter
@end

NS_ASSUME_NONNULL_END
