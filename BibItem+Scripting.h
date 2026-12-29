//
//  BibItemClassDescription.h
//  BibDesk
//
//  Created by Sven-S. Porst on Sat Jul 10 2004.
/*
 This software is Copyright (c) 2004
 Sven-S. Porst. All rights reserved.
 
 Redistribution and use in source and binary forms, with or without
 modification, are permitted provided that the following conditions
 are met:
 
 - Redistributions of source code must retain the above copyright
 notice, this list of conditions and the following disclaimer.
 
 - Redistributions in binary form must reproduce the above copyright
 notice, this list of conditions and the following disclaimer in
 the documentation and/or other materials provided with the
 distribution.
 
 - Neither the name of Sven-S. Porst nor the names of any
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
#import <Foundation/Foundation.h>
#import "BibItem.h"
#import "BDSKField.h"

NS_ASSUME_NONNULL_BEGIN

@interface BibItem (Scripting) 

- (nullable BDSKField *)valueInBibFieldsWithName:(NSString *)name;
@property (nonatomic, readonly) NSArray<BDSKField *> *bibFields;

@property (nonatomic, readonly) NSArray<BibAuthor *> *scriptingAuthors;
- (BibAuthor*)valueInScriptingAuthorsWithName:(NSString*)name;

@property (nonatomic, readonly) NSArray<BibAuthor *> *scriptingEditors;
- (nullable BibAuthor *)valueInScriptingEditorsWithName:(NSString *)name;

@property (nonatomic, readonly) NSArray<NSURL *> *linkedFiles;
- (void)insertObject:(NSURL *)newURL inLinkedFilesAtIndex:(NSUInteger)idx;
- (void)removeObjectFromLinkedFilesAtIndex:(NSUInteger)idx;

@property (nonatomic, readonly) NSArray<NSString *> *linkedURLs;
- (void)insertObject:(NSString *)newURLString inLinkedURLsAtIndex:(NSUInteger)idx;
- (void)removeObjectFromLinkedURLsAtIndex:(NSUInteger)idx;

@property (nonatomic, readonly) id uniqueID;

@property (nonatomic, nullable, readonly) id scriptingDocument;
@property (nonatomic, nullable, readonly) id group;

@property (nonatomic, readonly, getter=isExternal) BOOL external;

@property (nonatomic, strong) NSString *scriptingCiteKey;

@property (nonatomic, strong) NSString*scriptingTitle;

// wrapping original methods 
@property (nonatomic, nullable, readonly) NSDate *scriptingDate;
@property (nonatomic, nullable, readonly) NSDate *scriptingDateAdded;
@property (nonatomic, nullable, readonly) NSDate *scriptingDateModified;

@property (nonatomic, nullable, copy) NSColor *scriptingColor;

// more (pseudo) accessors for key-value coding
@property (nonatomic, nullable, copy) NSString *remoteURLString;
@property (nonatomic, nullable, copy) NSString *localURLString;

@property (nonatomic, nullable, strong) NSString *abstract;
@property (nonatomic, nullable, strong) NSString *annotation;

@property (nonatomic, nullable, copy) NSString *rssDescription;

@property (nonatomic, readonly) NSString *rssString;
@property (nonatomic, readonly) NSString *risString;

@property (nonatomic, readonly) NSTextStorage *styledTextValue;

@property (nonatomic, strong) NSString *keywordsString;

@property (nonatomic) NSInteger scriptingRating;

@property (nonatomic, readonly) NSScriptObjectSpecifier *objectSpecifier;

@property (nonatomic, nullable, strong) BibItem *scriptingCrossrefParent;

- (void)handleShowScriptCommand:(NSScriptCommand *)command;
- (nullable id)handleAutoFileScriptCommand:(NSScriptCommand *)command;
- (nullable id)handleDownloadScriptCommand:(NSScriptCommand *)command;

@end

NS_ASSUME_NONNULL_END
