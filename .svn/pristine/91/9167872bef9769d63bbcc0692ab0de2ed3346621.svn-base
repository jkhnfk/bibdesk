//
//  BDSKFilerErrorController.h
//  Bibdesk
//
//  Created by Christiaan Hofman on 1/23/10.
/*
 This software is Copyright (c) 2010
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
 
 - Neither the name of Michael McCracken nor the names of any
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

@interface BDSKFilerErrorController : NSWindowController <NSTableViewDelegate, NSTableViewDataSource, NSTouchBarDelegate> {
    NSTableView *tv;
    NSTextField *infoTextField;
    NSImageView *iconView;
    NSButton *forceCheckButton;
    NSMenu *contextMenu;
    NSButton *doneButton;
    NSButton *tryAgainButton;
    NSButton *dumpButton;

    NSString *fieldName;
    NSInteger options;
    NSString *actionName;
    
	NSArray<NSDictionary<NSString *, id> *> *errorInfoDicts;
}

- (instancetype)initWithErrors:(NSArray<NSDictionary<NSString *, id> *> *)infoDicts forField:(NSString *)field options:(NSInteger)masks actionName:(nullable NSString *)actionName NS_DESIGNATED_INITIALIZER;

- (instancetype)initWithWindow:(nullable NSWindow *)window NS_UNAVAILABLE;
- (nullable instancetype)initWithCoder:(NSCoder *)coder NS_UNAVAILABLE;

@property (nonatomic, nullable, strong) IBOutlet NSTableView *tv;
@property (nonatomic, nullable, strong) IBOutlet NSTextField *infoTextField;
@property (nonatomic, nullable, strong) IBOutlet NSImageView *iconView;
@property (nonatomic, nullable, strong) IBOutlet NSButton *forceCheckButton;
@property (nonatomic, nullable, strong) IBOutlet NSMenu *contextMenu;
@property (nonatomic, nullable, strong) IBOutlet NSButton *doneButton;
@property (nonatomic, nullable, strong) IBOutlet NSButton *tryAgainButton;
@property (nonatomic, nullable, strong) IBOutlet NSButton *dumpButton;

- (IBAction)done:(nullable id)sender;
- (IBAction)tryAgain:(nullable id)sender;
- (IBAction)dump:(nullable id)sender;
- (IBAction)selectAll:(nullable id)sender;
- (IBAction)showFile:(nullable id)sender;

- (NSArray<NSDictionary<NSString *, id> *> *)errorInfoDicts;
- (NSUInteger)countOfErrorInfoDicts;
- (NSDictionary<NSString *, id> *)objectInErrorInfoDictsAtIndex:(NSUInteger)index;

@end

NS_ASSUME_NONNULL_END
