//
//  BDSKLinkedFile.h
//  Bibdesk
//
//  Created by Christiaan Hofman on 11/12/07.
/*
 This software is Copyright (c) 2007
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

@class BDSKLinkedFile;

@protocol BDSKLinkedFileDelegate <NSObject>
- (nullable NSString *)basePathForLinkedFile:(BDSKLinkedFile *)file;
- (void)linkedFileURLChanged:(BDSKLinkedFile *)file;
@end


@interface BDSKLinkedFile : NSObject <NSCopying, NSSecureCoding>

@property (nonatomic, nullable, readonly) NSURL *URL;
@property (nonatomic, readonly, getter=isFile) BOOL file;

// string value to be saved as a field value, base64 encoded data for a local file or an absolute URL string for a remote URL
- (nullable NSString *)stringRelativeToPath:(nullable NSString *)newBasePath;

@property (nonatomic, nullable, readonly) NSURL *displayURL;
@property (nonatomic, nullable, readonly) NSString *path;

@property (nonatomic, nullable, readonly) NSString *stringValue;
@property (nonatomic, nullable, readonly) NSString *bibTeXString;

// the rest is only relevant for local files, but it's safe to call for any linked file object

@property (nonatomic, nullable, readonly) NSString *relativePath;

@property (nonatomic, nullable, weak) id<BDSKLinkedFileDelegate> delegate;

- (void)updateWithPath:(nullable NSString *)aPath;

@property (nonatomic, readonly) BOOL hasSkimNotes;

- (void)updateHasSkimNotes;

@end


@interface BDSKLinkedFile (BDSKLinkedFileCreation)

+ (nullable instancetype)linkedFileWithURL:(NSURL *)aURL delegate:(nullable id<BDSKLinkedFileDelegate>)aDelegate;
+ (nullable instancetype)linkedFileWithBase64String:(NSString *)base64String delegate:(nullable id<BDSKLinkedFileDelegate>)aDelegate;
+ (nullable instancetype)linkedFileWithURLString:(NSString *)aString;

// creates a linked local file or remote URL object depending on the URL
- (nullable instancetype)initWithURL:(NSURL *)aURL delegate:(nullable id<BDSKLinkedFileDelegate>)aDelegate;
// creates a linked local file
- (nullable instancetype)initWithBase64String:(NSString *)base64String delegate:(nullable id<BDSKLinkedFileDelegate>)aDelegate;
// creates a linked remote URL
- (nullable instancetype)initWithURLString:(NSString *)aString;

@end

NS_ASSUME_NONNULL_END
