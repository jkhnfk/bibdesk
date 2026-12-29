//
//  BDSKCharacterConversion.h
//  BibDesk
//
//  Created by Christiaan Hofman on 5/4/05.
/*
 This software is Copyright (c) 2005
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

#import <Cocoa/Cocoa.h>

NS_ASSUME_NONNULL_BEGIN

typedef NS_ENUM(NSInteger, BDSKListType) {
    BDSKListTypeOneWay = 1,
    BDSKListTypeTwoWay = 2
};

@interface BDSKCharacterConversion : NSWindowController <NSTableViewDelegate, NSTableViewDataSource, NSControlTextEditingDelegate, NSTouchBarDelegate> {
    NSPopUpButton *listButton;
    NSTableView *tableView;
    NSSegmentedControl *addRemoveButton;
    NSButton *okButton;
    NSButton *cancelButton;
    NSSet<NSString *> *defaultOneWayRomanSet;
    NSSet<NSString *> *defaultRomanSet;
    NSSet<NSString *> *defaultTexSet;
	NSMutableDictionary<NSString *, NSString *> *oneWayDict;
	NSMutableDictionary<NSString *, NSString *> *twoWayDict;
	NSMutableDictionary<NSString *, NSString *> *currentDict;
	NSMutableArray<NSString *> *currentArray;
	NSMutableSet<NSString *> *romanSet;
	NSMutableSet<NSString *> *texSet;
    NSFormatter *texFormatter;
    NSFormatter *romanFormatter;
	BOOL validRoman;
	BOOL validTex;
}

@property (class, nonatomic, readonly) BDSKCharacterConversion *sharedConversionEditor;

@property (nonatomic, nullable, strong) IBOutlet NSPopUpButton *listButton;
@property (nonatomic, nullable, strong) IBOutlet NSTableView *tableView;
@property (nonatomic, nullable, strong) IBOutlet NSSegmentedControl *addRemoveButton;
@property (nonatomic, nullable, strong) IBOutlet NSButton *okButton;
@property (nonatomic, nullable, strong) IBOutlet NSButton *cancelButton;

- (void)updateDicts;

- (IBAction)changeList:(nullable id)sender;
- (IBAction)addRemove:(nullable id)sender;

- (IBAction)changeRoman:(nullable id)sender;
- (IBAction)changeTex:(nullable id)sender;

@property (nonatomic) BDSKListType listType;
@property (nonatomic, copy) NSDictionary<NSString *, NSString *> *oneWayDict;
@property (nonatomic, copy) NSDictionary<NSString *, NSString *> *twoWayDict;

- (void)updateButtons;
- (BOOL)commitEditing;
- (void)discardEditing;

@end


@interface BDSKRomanCharacterFormatter : NSFormatter
@end


@interface BDSKTeXFormatter : NSFormatter
@end

NS_ASSUME_NONNULL_END
