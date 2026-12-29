// BDSKMainTableView.h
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
#import "BDSKTableView.h"

NS_ASSUME_NONNULL_BEGIN

@protocol BDSKMainTableViewDelegate <BDSKTableViewDelegate>
@optional
- (NSDictionary<NSString *, NSNumber *> *)defaultColumnWidthsForTableView:(NSTableView *)aTableView;
- (void)tableView:(NSTableView *)aTableView openParentForItemAtRow:(NSInteger)rowIndex;
- (nullable NSColor *)tableView:(NSTableView *)aTableView highlightColorForRow:(NSInteger)rowIndex;
@end


@protocol BDSKMainTableViewDataSource <BDSKTableViewDataSource>
@optional
- (void)tableView:(NSTableView *)aTableView alternateDeleteRowsWithIndexes:(NSIndexSet *)rowIndexes;
- (BOOL)tableView:(NSTableView *)aTableView canAlternateDeleteRowsWithIndexes:(NSIndexSet *)rowIndexes;
- (void)tableView:(NSTableView *)aTableView alternateCutRowsWithIndexes:(NSIndexSet *)rowIndexes;
@end


@interface BDSKMainTableView : BDSKTableView
{
    NSInteger lastMouseDownRow;
    NSInteger lastMouseDownColumn;
    BOOL ignoreMovedColumn;
}

@property (nonatomic, readonly) NSInteger lastMouseDownRow;
@property (nonatomic, readonly) NSInteger lastMouseDownColumn;

- (void)setupTableColumnsWithIdentifiers:(NSArray<NSString *> *)identifiers;
@property (nonatomic, readonly) NSMenu *columnsMenu;
- (void)addTableColumnWithIdentifier:(NSString *)identifier;
- (void)removeTableColumnWithIdentifier:(NSString *)identifier;
- (void)updateTableColumnTypes;

- (nullable NSImage *)cellImageForField:(NSString *)field;

- (nullable NSTableCellView *)makeViewForTableColumn:(NSTableColumn *)tableColumn owner:(nullable id)owner;

@property (nonatomic, readonly) NSArray<NSString *> *tableColumnIdentifiers;
- (void)scrollRowToCenter:(NSUInteger)row;

- (void)alternateDelete:(nullable id)sender;
- (void)alternateCut:(nullable id)sender;

@property (nonatomic, readonly) BOOL canAlternateDelete;
@property (nonatomic, readonly) BOOL canAlternateCut;

@property (nullable, weak) id<BDSKMainTableViewDelegate> delegate;
@property (nullable, weak) id <BDSKMainTableViewDataSource> dataSource;

@end


typedef NS_ENUM(NSInteger, BDSKColumnType) {
    BDSKColumnTypeText,
    BDSKColumnTypeImage,
    BDSKColumnTypeLinkedFile,
    BDSKColumnTypeRating,
    BDSKColumnTypeBoolean,
    BDSKColumnTypeTriState,
    BDSKColumnTypeCrossref,
    BDSKColumnTypeImportOrder,
    BDSKColumnTypeRelevance,
    BDSKColumnTypeColor
};

@interface BDSKTableColumn : NSTableColumn {
    BDSKColumnType columnType;
}
@property (nonatomic) BDSKColumnType columnType;
@end


@interface BDSKMainTableHeaderView : NSTableHeaderView
@end

NS_ASSUME_NONNULL_END
