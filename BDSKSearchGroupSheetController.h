//
//  BDSKSearchGroupSheetController.h
//  Bibdesk
//
//  Created by Adam Maxwell on 12/26/06.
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

#import <Cocoa/Cocoa.h>

NS_ASSUME_NONNULL_BEGIN

@class BDSKServerInfo, BDSKMutableServerInfo;

@interface BDSKSearchGroupSheetController : NSWindowController <NSTouchBarDelegate> {
    NSUndoManager *undoManager;
    BDSKMutableServerInfo *serverInfo;
    BDSKServerInfo *originalServerInfo;
    
    BOOL custom;
    BOOL editable;
    BOOL resettable;
    
    NSPopUpButton *serverPopup;
    
    NSTextField *nameField;
    NSTextField *addressField;
    NSTextField *portField;
    NSTextField *databaseField;
    NSSecureTextField *passwordField;
    NSTextField *userField;
    NSPopUpButton *syntaxPopup;
    NSComboBox *encodingComboBox;
    NSButton *removeDiacriticsButton;
    NSButton *liteButton;
    
    NSButton *editButton;
    NSButton *addRemoveButton;
    
    NSView *serverView;
    NSButton *revealButton;
    
    NSButton *okButton;
    NSButton *cancelButton;
    
    NSLayoutConstraint *bottomConstraint;

    NSObjectController *objectController;
}

- (instancetype)initWithServerInfo:(nullable BDSKServerInfo *)aServerInfo NS_DESIGNATED_INITIALIZER;

- (nullable instancetype)initWithCoder:(NSCoder *)coder NS_UNAVAILABLE;

@property (nonatomic, nullable, strong) IBOutlet NSPopUpButton *serverPopup;
@property (nonatomic, nullable, strong) IBOutlet NSTextField *nameField;
@property (nonatomic, nullable, strong) IBOutlet NSTextField *addressField;
@property (nonatomic, nullable, strong) IBOutlet NSTextField *portField;
@property (nonatomic, nullable, strong) IBOutlet NSTextField *databaseField;
@property (nonatomic, nullable, strong) IBOutlet NSSecureTextField *passwordField;
@property (nonatomic, nullable, strong) IBOutlet NSTextField *userField;
@property (nonatomic, nullable, strong) IBOutlet NSPopUpButton *syntaxPopup;
@property (nonatomic, nullable, strong) IBOutlet NSComboBox *encodingComboBox;
@property (nonatomic, nullable, strong) IBOutlet NSButton *removeDiacriticsButton;
@property (nonatomic, nullable, strong) IBOutlet NSButton *liteButton;
@property (nonatomic, nullable, strong) IBOutlet NSButton *editButton;
@property (nonatomic, nullable, strong) IBOutlet NSButton *addRemoveButton;
@property (nonatomic, nullable, strong) IBOutlet NSView *serverView;
@property (nonatomic, nullable, strong) IBOutlet NSButton *revealButton;
@property (nonatomic, nullable, strong) IBOutlet NSButton *okButton;
@property (nonatomic, nullable, strong) IBOutlet NSButton *cancelButton;
@property (nonatomic, nullable, strong) IBOutlet NSLayoutConstraint *bottomConstraint;
@property (nonatomic, nullable, strong) IBOutlet NSObjectController *objectController;

- (IBAction)selectPredefinedServer:(nullable id)sender;
- (IBAction)selectSyntax:(nullable id)sender;

- (IBAction)addRemoveServer:(nullable id)sender;
- (IBAction)editServer:(nullable id)sender;
- (IBAction)resetServers:(nullable id)sender;

- (IBAction)toggle:(nullable id)sender;

@property (nonatomic, getter=isCustom) BOOL custom;
@property (nonatomic, getter=isEditable) BOOL editable;
@property (nonatomic, getter=isResettable) BOOL resettable;

@property (nonatomic, readonly) NSArray<NSString *> *databases;
@property (nonatomic, readonly) NSArray<NSString *> *recordSyntaxes;

@property (nonatomic, copy) BDSKServerInfo *serverInfo;

- (IBAction)selectPredefinedServer:(nullable id)sender;

- (BOOL)commitEditing;

@property (nonatomic, readonly) NSUndoManager *undoManager;

@end

NS_ASSUME_NONNULL_END
