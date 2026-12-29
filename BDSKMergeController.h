//
//  BDSKMergeController.h
//  BibDesk
//
//  Created by Christiaan Hofman on 05/02/2020.
/*
This software is Copyright (c) 2020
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
#import "BibDocument.h"

NS_ASSUME_NONNULL_BEGIN

@class BibItem;

@interface BDSKMergeController : NSWindowController {
    BibItem *publication;
    BibDocument *document;
    void (^completionHandler)(BOOL, BDSKAutoGenerateStatus);
    
    NSMutableArray<NSDictionary<NSString *, id> *> *overwriteFields;
    NSMutableArray<NSDictionary<NSString *, id> *> *addedFields;
    
    NSTableView *tableView;
    NSButton *selectAllButton;
    
    BOOL displayAddedFields;
}

+ (void)mergePublication:(BibItem *)mergedPub withPublication:(BibItem *)pub fromDocument:(BibDocument *)doc window:(NSWindow *)window completionHandler:(void (^ _Nullable )(BOOL didMerge, BDSKAutoGenerateStatus status))handler;

- (instancetype)initWithPublication:(BibItem *)aPub mergedPublication:(BibItem *)mergedPub fromDocument:(BibDocument *)aDoc completionHandler:(void (^ _Nullable)(BOOL didMerge, BDSKAutoGenerateStatus status))handler NS_DESIGNATED_INITIALIZER;

- (instancetype)initWithWindow:(nullable NSWindow *)window NS_UNAVAILABLE;
- (nullable instancetype)initWithCoder:(NSCoder *)coder NS_UNAVAILABLE;

@property (nonatomic, nullable, strong) IBOutlet NSTableView *tableView;
@property (nonatomic, nullable, strong) IBOutlet NSButton *selectAllButton;

- (IBAction)toggleAll:(nullable id)sender;
- (IBAction)changeDisplayAddedFields:(nullable id)sender;

@property (nonatomic) BOOL displayAddedFields;

@property (nonatomic, readonly) BOOL mayOverwrite;

@property (nonatomic, nullable, readonly) NSArray<NSString *> *currentFields;

- (void)merge;
- (void)mergeOverwriting;

@end

NS_ASSUME_NONNULL_END
