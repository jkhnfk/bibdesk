//
//  BDSKButtonBar.h
//  Bibdesk
//
//  Created by Christiaan Hofman on 12/2/09.
/*
 This software is Copyright (c) 2009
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

@class BDSKImagePopUpButton;

@interface BDSKButtonBar : NSView {
    NSMutableArray<NSButton *> *buttons;
    NSMutableArray<NSButton *> *cachededButtons;
    NSButton *addButton;
    NSButton *removeButton;
    BOOL hasAddButton, hasRemoveButton;
    BDSKImagePopUpButton *overflowButton;
    __weak id target;
    SEL action;
    BOOL needsTile;
}

@property (nonatomic, nullable, weak) id target;
@property (nonatomic, nullable) SEL action;

@property (nonatomic) BOOL hasAddButton, hasRemoveButton;

@property (nonatomic, readonly) NSArray<NSButton *> *buttons;

@property (nonatomic, nullable, readonly) NSButton *addButton;
@property (nonatomic, nullable, readonly) NSButton *removeButton;

- (void)addButtonWithIdentifier:(NSString *)identifier title:(NSString *)title;
- (void)removeButtonWithIdentifier:(NSString *)identifier reuse:(BOOL)reuse;

@property (nonatomic, nullable, weak) NSString *selectedIdentifier;

- (void)tile;

@end

NS_ASSUME_NONNULL_END
