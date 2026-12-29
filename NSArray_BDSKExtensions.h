//
//  NSArray_BDSKExtensions.h
//  Bibdesk
//
//  Created by Adam Maxwell on 12/21/05.
/*
 This software is Copyright (c) 2005
 Adam Maxwell. All rights reserved.
 
 Redistribution and use in source and binary forms, with or without
 modification, are permitted provided that the following conditions
 are met:
 
 - Redistributions of source code must retain the above copyright
 notice, this list of conditions and the following disclaimer.
 
 - Redistributions in binary form must reproduce the above copyright
 notice, this list of conditions and the following disclaimer in
 the documentation and/or other materials provided with the
 distribution.
 
 - Neither the name of Adam Maxwell nor the names of any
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

@interface NSArray (BDSKExtensions)

@property (nonatomic, readonly) id nonEmpty;

@property (nonatomic, nullable, readonly) id secondObject;
@property (nonatomic, nullable, readonly) id thirdObject;
@property (nonatomic, nullable, readonly) id fourthObject;
@property (nonatomic, nullable, readonly) id fifthObject;
@property (nonatomic, nullable, readonly) id sixthObject;
@property (nonatomic, nullable, readonly) id seventhObject;
@property (nonatomic, nullable, readonly) id eighthObject;
@property (nonatomic, nullable, readonly) id ninthObject;
@property (nonatomic, nullable, readonly) id tenthObject;

@property (nonatomic, readonly) NSArray *firstOneObjects;
@property (nonatomic, readonly) NSArray *firstTwoObjects;
@property (nonatomic, readonly) NSArray *firstThreeObjects;
@property (nonatomic, readonly) NSArray *firstFourObjects;
@property (nonatomic, readonly) NSArray *firstFiveObjects;
@property (nonatomic, readonly) NSArray *firstSixObjects;
@property (nonatomic, readonly) NSArray *lastOneObjects;
@property (nonatomic, readonly) NSArray *arrayDroppingFirstObject;
@property (nonatomic, readonly) NSArray *arrayDroppingLastObject;

@property (nonatomic, readonly) NSArray *arraySortedByAuthor;
@property (nonatomic, readonly) NSArray *arraySortedByAuthorOrEditor;
@property (nonatomic, readonly) NSArray *arraySortedByTitle;

@property (nonatomic, readonly) NSString *componentsJoinedByComma;
@property (nonatomic, readonly) NSString *componentsJoinedByAnd;
@property (nonatomic, readonly) NSString *componentsJoinedByForwardSlash;
@property (nonatomic, readonly) NSString *componentsJoinedBySemicolon;
@property (nonatomic, readonly) NSString *componentsJoinedByDefaultJoinString;
@property (nonatomic, readonly) NSString *componentsJoinedByCommaAndAnd;
@property (nonatomic, readonly) NSString *componentsJoinedByCommaAndOnlyAnd;
@property (nonatomic, readonly) NSString *componentsJoinedByCommaAndAmpersand;
@property (nonatomic, readonly) NSString *componentsJoinedByCommaAndOnlyAmpersand;
@property (nonatomic, readonly) NSString *componentsWithEtAlAfterOne;
@property (nonatomic, readonly) NSString *componentsJoinedByAndWithSingleEtAlAfterTwo;
@property (nonatomic, readonly) NSString *componentsJoinedByCommaAndAndWithSingleEtAlAfterThree;
@property (nonatomic, readonly) NSString *componentsJoinedByCommaAndOnlyAndWithSingleEtAlAfterThree;
@property (nonatomic, readonly) NSString *componentsJoinedByAndWithEtAlAfterTwo;
@property (nonatomic, readonly) NSString *componentsJoinedByCommaAndAndWithEtAlAfterThree;
@property (nonatomic, readonly) NSString *componentsJoinedByCommaAndOnlyAndWithEtAlAfterThree;
@property (nonatomic, readonly) NSString *componentsJoinedByAmpersandWithSingleEtAlAfterTwo;
@property (nonatomic, readonly) NSString *componentsJoinedByCommaAndAmpersandWithSingleEtAlAfterFive;
@property (nonatomic, readonly) NSString *componentsJoinedByCommaAndAmpersandWithEtAlAfterSix;
@property (nonatomic, readonly) NSString *componentsJoinedByCommaWithEtAlAfterSix;
@property (nonatomic, readonly) NSString *prefixesJoinedWithPlusAfterThree;

@property (nonatomic, readonly) NSArray<NSArray<NSNumber *> *> *indexRanges;
@property (nonatomic, readonly) NSArray<NSString *> *indexRangeStrings;

- (NSArray *)arrayByRemovingObject:(id)anObject;

- (NSIndexSet *)indexesOfObjectsIdenticalTo:(NSArray *)objects;
- (NSArray *)objectsAtIndexSpecifiers:(NSArray *)indexes;

- (id)sortedArrayUsingMergesortWithDescriptors:(NSArray<NSSortDescriptor *> *)sortDescriptors;

@end

@interface NSMutableArray (BDSKExtensions)

- (void)addNonDuplicateObjectsFromArray:(NSArray *)otherArray;

- (void)sortUsingSelector:(SEL)comparator ascending:(BOOL)ascend;

- (void)mergeSortUsingDescriptors:(NSArray<NSSortDescriptor *> *)sortDescriptors;

@end

NS_ASSUME_NONNULL_END
