//
//  BDSKStatusBar.h
//  Bibdesk
//
//  Created by Christiaan Hofman on 3/11/05.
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

typedef NS_ENUM(NSInteger, BDSKProgressIndicatorStyle) {
   BDSKProgressIndicatorStyleNone = 0,
   BDSKProgressIndicatorStyleIndeterminate = 1,
   BDSKProgressIndicatorStyleDeterminate = 2
};

@class BDSKStatusBar;

@protocol BDSKStatusBarDelegate <NSObject>
@optional
- (nullable NSString *)statusBar:(BDSKStatusBar *)statusBar toolTipForIdentifier:(NSString *)identifier;
@end

@class BDSKStatusBarIcon;

@interface BDSKStatusBar : NSView {
	id textCell;
    NSTextField *textField;
	NSImageCell *iconCell;
	NSProgressIndicator *progressIndicator;
	NSMutableArray<BDSKStatusBarIcon *> *icons;
    NSLayoutConstraint *leadingConstraint;
    NSLayoutConstraint *trailingConstraint;
    NSLayoutConstraint *bottomConstraint;
    NSLayoutConstraint *progressTrailingConstraint;
	__weak id<BDSKStatusBarDelegate> delegate;
    CGFloat leftMargin;
    CGFloat rightMargin;
    BOOL animating;
}

- (void)toggleBelowView:(nullable NSView *)view animate:(BOOL)animate;

@property (nonatomic, nullable, strong) IBOutlet NSLayoutConstraint *bottomConstraint;

@property (nonatomic, readonly, getter=isVisible) BOOL visible;

@property (nonatomic, nullable, strong) NSString *stringValue;

@property (nonatomic, nullable, strong) NSFont *font;

@property (nonatomic) NSTextAlignment alignment;

@property (nonatomic) CGFloat leftMargin;
@property (nonatomic) CGFloat rightMargin;

@property (nonatomic, nullable, readonly) NSProgressIndicator *progressIndicator;

@property (nonatomic) BDSKProgressIndicatorStyle progressIndicatorStyle;
@property (nonatomic) double progressIndicatorValue;

@property (nonatomic, readonly) NSArray<NSString *> *iconIdentifiers;
- (void)addIcon:(NSImage *)icon withIdentifier:(NSString *)identifier;
- (void)addIcon:(NSImage *)icon withIdentifier:(NSString *)identifier toolTip:(nullable NSString *)toolTip;
- (void)removeIconWithIdentifier:(NSString *)identifier;

- (NSString *)view:(NSView *)view stringForToolTip:(NSToolTipTag)tag point:(NSPoint)point userData:(nullable void *)userData;
- (void)rebuildToolTips;

@property (nonatomic, nullable, weak) id<BDSKStatusBarDelegate> delegate;

@end

NS_ASSUME_NONNULL_END
