//
//  BibPref_ScriptHooks.h
//  Bibdesk
//
//  Created by Christiaan Hofman on 17/10/05.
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
#import "BDSKPreferencePane.h"

NS_ASSUME_NONNULL_BEGIN

@class BDSKScriptHookFile;

@interface BibPref_ScriptHooks : BDSKPreferencePane <NSTableViewDelegate, NSTableViewDataSource, NSMenuDelegate> {
    NSTableView *tableView;
    NSSegmentedControl *addRemoveButton;
    NSArray<BDSKScriptHookFile *> *scriptHookFiles;
}

@property (nonatomic, nullable, strong) IBOutlet NSTableView *tableView;
@property (nonatomic, nullable, strong) IBOutlet NSSegmentedControl *addRemoveButton;

@property (nonatomic, readonly) NSArray<BDSKScriptHookFile *> *scriptHookFiles;

- (IBAction)addRemoveScriptHook:(nullable id)sender;
- (void)showOrChooseScriptFile:(nullable id)sender;
- (void)revealScriptFileInFinder:(nullable id)sender;
- (void)removeScriptFile:(nullable id)sender;
- (void)editNewScriptFile:(nullable id)sender;

@end


@interface BDSKScriptHookFile : NSObject {
    NSString *name;
}

- (instancetype)initWithName:(NSString *)aName;

@property (nonatomic, readonly) NSString *name;
@property (nonatomic, nullable, readonly) NSString *localizedName;
@property (nonatomic, nullable, strong) NSString *path;
@property (nonatomic, nullable, readonly) NSString *abbreviatedPath;
@property (nonatomic, nullable, readonly) NSImage *icon;
@property (nonatomic, readonly) NSString *toolTip;

@end

NS_ASSUME_NONNULL_END
