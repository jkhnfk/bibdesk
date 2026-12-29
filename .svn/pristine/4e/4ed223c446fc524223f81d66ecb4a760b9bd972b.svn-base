//
//  BDSKPreferencePane.h
//  Bibdesk
//
//  Created by Christiaan Hofman on 2/17/09.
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

@class BDSKPreferenceController, BDSKPreferenceRecord;

@interface BDSKPreferencePane : NSViewController {
    __weak BDSKPreferenceController *preferenceController;
    NSUserDefaults *sud;
    NSMutableArray<NSString *> *observedKeys;
    NSMutableDictionary<NSString *, NSArray<NSString *> *> *dependentKeys;
}

- (instancetype)initWithRecord:(BDSKPreferenceRecord *)aRecord forPreferenceController:(BDSKPreferenceController *)aController NS_DESIGNATED_INITIALIZER;

- (instancetype)initWithNibName:(nullable NSString *)nibNameOrNil bundle:(nullable NSBundle *)nibBundleOrNil NS_UNAVAILABLE;
- (nullable instancetype)initWithCoder:(NSCoder *)coder NS_UNAVAILABLE;

@property (nonatomic, readonly) BDSKPreferenceController *preferenceController;

@property (nonatomic, readonly) BDSKPreferenceRecord *record;

@property (nonatomic, readonly) NSString *identifier;
@property (nonatomic, readonly) NSString *label;
@property (nonatomic, readonly) NSString *toolTip;
@property (nonatomic, nullable, readonly) NSImage *icon;
@property (nonatomic, nullable, readonly) NSString *helpAnchor;
@property (nonatomic, nullable, readonly) NSURL *helpURL;
@property (nonatomic, nullable, readonly) NSDictionary<NSString *, id> *initialValues;

// these are sent to the relevant pane(s), usually the selected pane, and by default do nothing

- (void)defaultsDidRevert;

- (void)willShow;
- (void)didShow;
- (void)willHide;
- (void)didHide;
- (void)shouldHideWithReply:(void(^)(BOOL shouldHide))reply;

- (void)addObserverForUserDefaultsKey:(NSString *)key;
- (void)addObserverForUserDefaultsKey:(NSString *)key dependentKeys:(nullable NSArray<NSString *> *)dependentKeys;
- (void)observeValueForUserDefaultsKey:(NSString *)key;

@end

NS_ASSUME_NONNULL_END
