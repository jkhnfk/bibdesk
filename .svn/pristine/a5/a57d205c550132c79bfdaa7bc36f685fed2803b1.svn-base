//  BibAuthor.h

//  Created by Michael McCracken on Wed Dec 19 2001.
/*
 This software is Copyright (c) 2001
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

/*! @header BibAuthor.h
    @discussion declares an interface to author model objects
*/
#import <Cocoa/Cocoa.h>

NS_ASSUME_NONNULL_BEGIN

@class BibItem;

typedef NS_OPTIONS(NSUInteger, BDSKAuthorDisplay) {
    BDSKAuthorDisplayFirstName = 1 << 0,
    BDSKAuthorDisplayAbbreviateFirstName = 1 << 1,
    BDSKAuthorDisplayLastNameFirst = 1 << 2
};

/*!
    @class BibAuthor
    @abstract Modeling authors as objects that can have interesting relationships
    @discussion none.
*/
@interface BibAuthor : NSObject <NSCopying, NSSecureCoding> {
    NSString *originalName;
    NSString *name;
    NSString *firstName;
    NSString *vonPart;
    NSString *lastName;
    NSString *jrPart;
    NSString *fullLastName;
    NSString *normalizedName;
    NSString *sortableName;
    NSString *abbreviatedName;
    NSString *abbreviatedNormalizedName;
    NSString *unpunctuatedAbbreviatedNormalizedName;
    __weak BibItem *publication;
    NSString *field;
   
@private
    NSArray<NSString *> *firstNames;  // always non-nil
    NSString *fuzzyName;  // always non-nil
    NSUInteger equivalenceHash;
}

+ (BibAuthor *)authorWithName:(NSString *)name;
@property (class, nonatomic, readonly) BibAuthor *emptyAuthor;
+ (BibAuthor *)authorWithVCardRepresentation:(NSData *)vCard;

- (instancetype)initWithName:(NSString *)aName publication:(nullable BibItem *)aPub forField:(nullable NSString *)aField NS_DESIGNATED_INITIALIZER;
- (instancetype)initWithCoder:(NSCoder *)coder NS_DESIGNATED_INITIALIZER;
- (instancetype)init NS_UNAVAILABLE;

- (NSComparisonResult)compare:(BibAuthor *)otherAuth;
- (BOOL)isEquivalent:(id)other;

@property (nonatomic, readonly) NSUInteger equivalenceHash;

/*!
    @method     sortCompare:
    @abstract   Used for comparing authors based on "Lastname Firstname" with no comma separator, von part, or jr part.  From user feedback, it appears that
                "de Wit" should be sorted with "Witten", not with "Dewar."  Used for tableview sorting.
    @discussion (comprehensive description)
    @param      otherAuth (description)
    @result     (description)
*/
- (NSComparisonResult)sortCompare:(BibAuthor *)otherAuth;

// The basic parts as interpreted by btparse
@property (nonatomic, nullable, readonly) NSString *firstName;
@property (nonatomic, nullable, readonly) NSString *vonPart;
@property (nonatomic, nullable, readonly) NSString *lastName;
@property (nonatomic, nullable, readonly) NSString *jrPart;

// name used to create the BibAuthor instance
@property (nonatomic, readonly) NSString *originalName;

// First von Last, Jr
@property (nonatomic, readonly) NSString *name;
// von Last, Jr, First
@property (nonatomic, readonly) NSString *normalizedName;
// According to user preferences
@property (nonatomic, readonly) NSString *displayName;
// von Last, Jr
@property (nonatomic, readonly) NSString *fullLastName;
// Last First
@property (nonatomic, readonly) NSString *sortableName;
// F. von Last, Jr
@property (nonatomic, readonly) NSString *abbreviatedName;
// von Last, Jr, F.
@property (nonatomic, readonly) NSString *abbreviatedNormalizedName;
// von Last F Jr
@property (nonatomic, readonly) NSString *unpunctuatedAbbreviatedNormalizedName;

@property (nonatomic, readonly) NSArray<NSString *> *firstNames;

- (NSXMLElement *)MODSXMLElementWithRole:(NSString *)rel;

@property (nonatomic, nullable, weak) BibItem *publication;

@property (nonatomic, nullable, readonly) NSString *field;

@property (nonatomic, nullable, readonly) NSData *imageData;
@property (nonatomic, nullable, readonly) NSData *vCardRepresentation;

@end


@interface NSArray (BibAuthorMultipleCompare)
- (NSComparisonResult)sortCompareToAuthorArray:(NSArray<BibAuthor *> *)other;
@end

NS_ASSUME_NONNULL_END
