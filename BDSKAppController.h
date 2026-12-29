//  BDSKAppController.h

//  Created by Michael McCracken on Sat Jan 19 2002.
/*
 This software is Copyright (c) 2002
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

NS_ASSUME_NONNULL_BEGIN

@interface BDSKAppController : NSObject <NSApplicationDelegate, NSMenuDelegate> {
    NSMenu *columnsMenu;
    NSMenu *groupSortMenu;
    NSMenu *groupFieldMenu;
    NSMenu *historyMenu;
    NSMenu *shareMenu;
    BOOL templatedCopyMenuNeeedsUpdate;
    BOOL previewDisplayMenuNeeedsUpdate;
    BOOL sidePreviewDisplayMenuNeeedsUpdate;
}

@property (nonatomic, nullable, strong) IBOutlet NSMenu *columnsMenu;
@property (nonatomic, nullable, strong) IBOutlet NSMenu *groupSortMenu;
@property (nonatomic, nullable, strong) IBOutlet NSMenu *groupFieldMenu;
@property (nonatomic, nullable, strong) IBOutlet NSMenu *historyMenu;
@property (nonatomic, nullable, strong) IBOutlet NSMenu *shareMenu;

- (IBAction)visitWebSite:(nullable id)sender;
- (IBAction)visitWiki:(nullable id)sender;
- (IBAction)reportBug:(nullable id)sender;
- (IBAction)requestFeature:(nullable id)sender;

- (IBAction)toggleShowingErrorPanel:(nullable id)sender;
- (IBAction)toggleShowingPreviewPanel:(nullable id)sender;

- (IBAction)showReadMeFile:(nullable id)sender;
- (IBAction)showRelNotes:(nullable id)sender;

- (IBAction)clearHistory:(nullable id)sender;
- (IBAction)toggleHistoryByDate:(nullable id)sender;

- (IBAction)toggleShowingOrphanedFilesPanel:(nullable id)sender;

@end

NS_ASSUME_NONNULL_END
