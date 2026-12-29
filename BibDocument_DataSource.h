//  BibDocument_DataSource.h
//  Created by Michael McCracken on Tue Mar 26 2002.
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
#import "BibDocument.h"
#import "BDSKMainTableView.h"
#import "BDSKGroupOutlineView.h"
#import "BDSKItemPasteboardHelper.h"
#import <FileView/FileView.h>

NS_ASSUME_NONNULL_BEGIN

typedef NS_ENUM(NSInteger, BDSKMoveToTrashOption) {
    BDSKMoveToTrashAsk = -1,
    BDSKMoveToTrashNo = 0,
    BDSKMoveToTrashYes = 1
};

/*! @category  BibDocument(DataSource)
@discussion Additions to BibDocument for handling table views.
*/
@interface BibDocument (DataSource) <BDSKMainTableViewDelegate, BDSKMainTableViewDataSource, BDSKGroupOutlineViewDelegate, BDSKOutlineViewDataSource, FVFileViewDelegate, FVFileViewDataSource, BDSKItemPasteboardHelperDelegate>

- (BOOL)writePublications:(NSArray*)pubs forDragCopyType:(BDSKDragCopyType)dragCopyType toPasteboard:(NSPasteboard*)pboard;
- (BOOL)writePublications:(NSArray*)pubs forDragCopyType:(BDSKDragCopyType)dragCopyType citeString:(nullable NSString *)citeString toPasteboard:(NSPasteboard*)pboard;
- (NSImage *)dragImageForPromisedItemsUsingCiteString:(nullable NSString *)citeString;

@property (nonatomic, readonly) NSDictionary<NSString *, NSNumber *> *currentTableColumnWidthsAndIdentifiers;

- (BOOL)selectItemsInAuxFileURL:(NSURL *)auxURL;

- (void)publication:(BibItem *)publication deleteURLsAtIndexes:(NSIndexSet *)indexSet moveToTrash:(BDSKMoveToTrashOption)moveToTrash;

- (void)updateView:(NSTableCellView *)view forField:(NSString *)field ofItem:(BibItem *)pub;

@end

NS_ASSUME_NONNULL_END

