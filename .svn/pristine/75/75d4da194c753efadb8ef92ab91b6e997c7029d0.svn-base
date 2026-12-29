//
//  BDSKTemplateOptionsViewController.h
//  BibDesk
//
//  Created by Christiaan Hofman on 25/07/2026.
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

#import <Cocoa/Cocoa.h>

NS_ASSUME_NONNULL_BEGIN

@class BDSKToken;

@interface BDSKTemplateOptionsViewController : NSViewController {
    __weak id<NSEditorRegistration> document;
    BOOL editing;
    
    NSDictionary<NSString *, NSArray<NSDictionary<NSString *, NSString *> *> *> *templateOptions;
    
    NSView *fieldOptionsView;
    NSView *appendingOptionsView;
    NSView *fontOptionsView;
    NSView *urlOptionsView;
    NSView *personOptionsView;
    NSView *linkedFileOptionsView;
    NSView *dateOptionsView;
    NSView *numberOptionsView;
    NSView *textOptionsView;
    NSTextField *fieldField;
    NSComboBox *sizeComboBox;
    NSLayoutConstraint *heightConstraint;
    NSLayoutConstraint *widthConstraint;
    NSArray<NSArray<NSView *> *> *optionControls;
    
    NSMutableDictionary *optionsMenuItems;
}

@property (nonatomic, nullable, weak) id<NSEditorRegistration> document;

@property (nonatomic, readonly) NSDictionary<NSString *, NSArray<NSDictionary<NSString *, NSString *> *> *> *templateOptions;

@property (nonatomic, nullable, strong) IBOutlet NSView *fieldOptionsView;
@property (nonatomic, nullable, strong) IBOutlet NSView *appendingOptionsView;
@property (nonatomic, nullable, strong) IBOutlet NSView *fontOptionsView;
@property (nonatomic, nullable, strong) IBOutlet NSView *urlOptionsView;
@property (nonatomic, nullable, strong) IBOutlet NSView *personOptionsView;
@property (nonatomic, nullable, strong) IBOutlet NSView *linkedFileOptionsView;
@property (nonatomic, nullable, strong) IBOutlet NSView *dateOptionsView;
@property (nonatomic, nullable, strong) IBOutlet NSView *numberOptionsView;
@property (nonatomic, nullable, strong) IBOutlet NSView *textOptionsView;
@property (nonatomic, nullable, strong) IBOutlet NSTextField *fieldField;
@property (nonatomic, nullable, strong) IBOutlet NSComboBox *sizeComboBox;
@property (nonatomic, nullable, strong) IBOutlet NSLayoutConstraint *heightConstraint;
@property (nonatomic, nullable, strong) IBOutlet NSLayoutConstraint *widthConstraint;
@property (nonatomic, nullable, strong) IBOutlet NSArray *optionControls;

@property (nonatomic) BOOL showFontOptions;

- (NSUInteger)countOfSizes;
- (NSNumber *)objectInSizesAtIndex:(NSUInteger)idx;

- (NSMenuItem *)menuItemForOption:(NSString *)option token:(BDSKToken *)token;

@end

NS_ASSUME_NONNULL_END
