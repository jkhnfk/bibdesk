//
//  BDSKGroup.h
//  Bibdesk
//
//  Created by Christiaan Hofman on 8/11/05.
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

typedef NS_OPTIONS(NSUInteger, BDSKGroupType) {
    BDSKLibraryGroupType = 1 << 0,
    BDSKStaticGroupType = 1 << 1,
    BDSKSmartGroupType = 1 << 2,
    BDSKCategoryGroupType = 1 << 3,
    BDSKLastImportGroupType = 1 << 4,
    BDSKWebGroupType = 1 << 5,
    BDSKSearchGroupType = 1 << 6,
    BDSKSharedGroupType = 1 << 7,
    BDSKURLGroupType = 1 << 8,
    BDSKScriptGroupType = 1 << 9,
    BDSKExternalGroupType = BDSKWebGroupType | BDSKSearchGroupType | BDSKSharedGroupType | BDSKURLGroupType | BDSKScriptGroupType,
    BDSKLibraryParentGroupType = 1 << 10,
    BDSKStaticParentGroupType = 1 << 11,
    BDSKSmartParentGroupType = 1 << 12,
    BDSKCategoryParentGroupType = 1 << 13,
    BDSKExternalParentGroupType = 1 << 14,
    BDSKParentGroupType = BDSKLibraryParentGroupType | BDSKStaticParentGroupType | BDSKSmartParentGroupType | BDSKCategoryParentGroupType | BDSKExternalParentGroupType,
    BDSKRemovableGroupType = BDSKStaticGroupType | BDSKSmartGroupType | BDSKWebGroupType | BDSKSearchGroupType | BDSKURLGroupType | BDSKScriptGroupType,
    BDSKTempRemovableGroupType = BDSKWebGroupType | BDSKSearchGroupType,
};

@class BibItem, BibDocument, BDSKMacroResolver, BDSKParentGroup;

// NSSecureCoding is used only to save the group selection of non-external groups
// NSSecureCoding support is presently limited, in particular it is not supported for external groups

@interface BDSKGroup : NSObject <NSCopying, NSSecureCoding> {
	id name;
	NSInteger count;
    __weak BDSKParentGroup *parent;
    __weak BibDocument *document;
    NSString *uniqueID;
}

/*!
	@method initWithName:
	@abstract Initializes and returns a new group instance with a name and count. 
	@discussion This is the designated initializer. 
	@param aName The name for the group.
*/
- (instancetype)initWithName:(NSString *)aName NS_DESIGNATED_INITIALIZER;

- (instancetype)initWithDictionary:(NSDictionary<NSString *, id> *)groupDict;

- (instancetype)initWithCoder:(NSCoder *)decoder NS_DESIGNATED_INITIALIZER;

- (BOOL)isEquivalent:(id)other;

@property (nonatomic, readonly) NSUInteger equivalenceHash;

@property (nonatomic, readonly) NSDictionary<NSString *, id> *dictionaryValue;

@property (nonatomic, readonly) NSString *uniqueID;

@property (nonatomic, readonly) id name;
@property (nonatomic, nullable, readonly) NSString *label;
@property (nonatomic) NSInteger count;
@property (nonatomic, nullable, readonly) NSImage *icon;

@property (nonatomic, readonly) BDSKGroupType groupType;

@property (nonatomic, readonly, getter=isNameEditable) BOOL nameEditable;
@property (nonatomic, readonly, getter=isEditable) BOOL editable;
@property (nonatomic, readonly) BOOL allowsRemoval;
@property (nonatomic, readonly) BOOL failedDownload;
@property (nonatomic, readonly, getter=isRetrieving) BOOL retrieving;
@property (nonatomic, readonly) BOOL displayAsColor;

@property (nonatomic, readonly) NSString *displayName;

@property (nonatomic, nullable, readonly) NSString *errorMessage;

@property (nonatomic, nullable, weak) BDSKParentGroup *parent;

@property (nonatomic, nullable, weak) BibDocument *document;

@property (nonatomic, nullable, readonly) BDSKMacroResolver *macroResolver;

@property (nonatomic, nullable, readonly) NSArray<BibItem *> *publications;

- (BOOL)containsItem:(BibItem *)item;

@end


@protocol BDSKMutableGroup <NSObject>

@property (nonatomic, strong) NSString *name;
@property (nonatomic, nullable, readonly) NSUndoManager *undoManager;

@end


@interface BDSKMutableGroup : BDSKGroup <BDSKMutableGroup>
@end

NS_ASSUME_NONNULL_END
