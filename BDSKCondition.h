//
//  BDSKCondition.h
//  Bibdesk
//
//  Created by Christiaan Hofman on 17/3/05.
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

// this should correspond to the tags of the items in the popup
typedef NS_ENUM(NSInteger, BDSKStringComparison) {
	BDSKGroupContain = 0,
	BDSKGroupNotContain,
	BDSKContain,
	BDSKNotContain,
	BDSKEqual,
	BDSKNotEqual,
	BDSKStartWith,
	BDSKEndWith,
	BDSKSmaller,
	BDSKLarger
};

// this should correspond to the tags of the items in the popup
typedef NS_ENUM(NSInteger, BDSKAttachmentComparison) {
	BDSKCountEqual = 0,
	BDSKCountNotEqual,
	BDSKCountLarger,
	BDSKCountSmaller,
	BDSKAttachmentContain,
	BDSKAttachmentNotContain,
	BDSKAttachmentStartWith,
	BDSKAttachmentEndWith
};

// this should correspond to the tags of the items in the popup
typedef NS_ENUM(NSInteger, BDSKDateComparison) {
    BDSKToday = 0, 
    BDSKYesterday, 
    BDSKThisWeek, 
    BDSKLastWeek, 
    BDSKExactly, 
    BDSKInLast, 
    BDSKNotInLast, 
    BDSKBetween, 
    BDSKDate, 
    BDSKAfterDate, 
    BDSKBeforeDate, 
    BDSKInDateRange,
    BDSKThisSession
};

typedef NS_ENUM(NSInteger, BDSKPeriod) {
    BDSKPeriodDay = 1,
    BDSKPeriodWeek,
    BDSKPeriodMonth,
    BDSKPeriodYear
};

typedef NS_ENUM(NSInteger, BDSKConditionKeyType) {
    BDSKConditionKeyDate,
    BDSKConditionKeyAttachment,
    BDSKConditionKeyString,
    BDSKConditionKeyBoolean,
    BDSKConditionKeyTriState,
    BDSKConditionKeyRating,
    BDSKConditionKeyColor
};

@protocol BDSKSmartGroup;
@class BibItem, BibAuthor;

@interface BDSKCondition : NSObject <NSCopying, NSMutableCopying, NSSecureCoding> {
	NSString *key;
    BDSKConditionKeyType keyType;
	BDSKStringComparison stringComparison;
	BDSKAttachmentComparison attachmentComparison;
	BDSKDateComparison dateComparison;
	NSString *stringValue;
    NSInteger countValue;
    NSInteger numberValue;
    NSInteger andNumberValue;
    BDSKPeriod periodValue;
    NSDate *dateValue;
    NSDate *toDateValue;
    BibAuthor *authorValue;
    __weak id<BDSKSmartGroup> group;
	NSDate *cachedStartDate;
	NSDate *cachedEndDate;
	NSTimer *cacheTimer;
}

@property (class, nonatomic, readonly) NSString *dictionaryVersion;

- (instancetype)init NS_DESIGNATED_INITIALIZER;
- (instancetype)initWithCoder:(NSCoder *)coder NS_DESIGNATED_INITIALIZER;
- (instancetype)initWithDictionary:(NSDictionary<NSString *, id> *)dictionary;

@property (nonatomic, readonly) NSDictionary<NSString *, id> *dictionaryValue;

- (BOOL)isSatisfiedByItem:(BibItem *)item;

// Generic accessors
@property (nonatomic, null_resettable, strong) NSString *key;
@property (nonatomic, readonly) BDSKConditionKeyType keyType;

// String accessors
@property (nonatomic) BDSKStringComparison stringComparison;
@property (nonatomic, null_resettable, strong) NSString *stringValue;

// Attachment accessors
@property (nonatomic) BDSKAttachmentComparison attachmentComparison;
@property (nonatomic) NSInteger countValue;

// Date accessors
@property (nonatomic) BDSKDateComparison dateComparison;
@property (nonatomic) NSInteger numberValue;
@property (nonatomic) NSInteger andNumberValue;
@property (nonatomic) BDSKPeriod periodValue;
@property (nonatomic, nullable, strong) NSDate *dateValue;
@property (nonatomic, nullable, strong) NSDate *toDateValue;

- (void)setDefaultComparison;
- (void)setDefaultValue;

@property (nonatomic, nullable, weak) id<BDSKSmartGroup> group;

@property (nonatomic, readonly) NSString *defaultName;

@end

@interface BDSKMutableCondition : BDSKCondition
@end

BDSKConditionKeyType BDSKKeyType(NSString *key);

NS_ASSUME_NONNULL_END
