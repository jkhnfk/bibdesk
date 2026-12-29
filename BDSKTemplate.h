//
//  BDSKTemplate.h
//  Bibdesk
//
//  Created by Adam Maxwell on 05/23/06.
/*
 This software is Copyright (c) 2006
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
#import "BDSKTreeNode.h"

NS_ASSUME_NONNULL_BEGIN

typedef NS_OPTIONS(NSUInteger, BDSKTemplateFormat) {
    BDSKTemplateFormatUnknown = 0,
    BDSKTemplateFormatText = 1 << 0, // generic plain text template
    BDSKTemplateFormatPlainHTML = 1 << 1, // HTML template edited as plain text
    BDSKTemplateFormatPlainText = BDSKTemplateFormatText | BDSKTemplateFormatPlainHTML, // any plain text template
    BDSKTemplateFormatRichHTML = 1 << 2, // HTML template edited as wysiwyg
    BDSKTemplateFormatRTF = 1 << 3,
    BDSKTemplateFormatRTFD = 1 << 4,
    BDSKTemplateFormatDoc = 1 << 5,
    BDSKTemplateFormatDocx = 1 << 6,
    BDSKTemplateFormatOdt = 1 << 7,
    BDSKTemplateFormatWebArchive = 1 << 8,
    BDSKTemplateFormatRichText = BDSKTemplateFormatRichHTML | BDSKTemplateFormatRTF | BDSKTemplateFormatRTFD | BDSKTemplateFormatDoc | BDSKTemplateFormatDocx | BDSKTemplateFormatOdt | BDSKTemplateFormatWebArchive // Any rich text template
};

extern NSString * const BDSKTemplateRoleKey;
extern NSString * const BDSKTemplateNameKey;
extern NSString * const BDSKTemplateFileURLKey;
extern NSString * const BDSKTemplateRoleAccessory;
extern NSString * const BDSKTemplateRoleMainPage;
extern NSString * const BDSKTemplateRoleDefaultItem;
extern NSString * const BDSKTemplateRoleScript;

// concrete subclass with specific accessors for the template tree
@interface BDSKTemplate : BDSKTreeNode

@property (class, nonatomic, readonly) NSString *localizedAccessoryString;
@property (class, nonatomic, readonly) NSString *localizedMainPageString;
@property (class, nonatomic, readonly) NSString *localizedDefaultItemString;
@property (class, nonatomic, readonly) NSString *localizedScriptString;

+ (NSString *)localizedRoleString:(NSString *)string; 
+ (NSString *)unlocalizedRoleString:(NSString *)string; 

// all templates
@property (class, nonatomic, null_resettable, copy) NSArray<BDSKTemplate *> *exportTemplates;
@property (class, nonatomic, null_resettable, copy) NSArray<BDSKTemplate *> *serviceTemplates;

// known export style names
@property (class, nonatomic, readonly) NSArray<NSString *> *allStyleNames;
@property (class, nonatomic, readonly) NSString *defaultPreviewTemplateName;
+ (NSArray<NSString *> *)allStyleNamesForFormat:(BDSKTemplateFormat)format;
+ (nullable NSString *)defaultStyleNameForFileType:(NSString *)fileType;

// export templates
+ (nullable BDSKTemplate *)templateForStyle:(NSString *)styleName;

+ (BDSKTemplate *)templateWithName:(NSString *)name mainPageURL:(NSURL *)fileURL;
+ (BDSKTemplate *)templateWithString:(NSString *)string fileType:(NSString *)fileType;
+ (BDSKTemplate *)templateWithAttributedString:(NSAttributedString *)attributedString fileType:(NSString *)fileType;

// service templates
@property (class, nonatomic, readonly) BDSKTemplate *templateForCiteService;
@property (class, nonatomic, readonly) BDSKTemplate *templateForTextService;
@property (class, nonatomic, readonly) BDSKTemplate *templateForRTFService;

// top-level template accessors

@property (nonatomic, readonly) BDSKTemplateFormat templateFormat, templateFormatNoUI;
@property (nonatomic, nullable, readonly) NSString *fileExtension;
@property (nonatomic, nullable, readonly) NSAttributedStringDocumentType documentType;

@property (nonatomic, nullable, readonly) NSString *mainPageString;
- (nullable NSAttributedString *)mainPageAttributedStringWithDocumentAttributes:(NSDictionary * _Nullable * _Nullable)docAttributes;
@property (nonatomic, nullable, readonly) NSString *scriptPath;

// returns the contents of a child for the given type or of the default template
// (pass nil for the type if you explicitly desire the default template content)
// encoding should be either Unicode, UTF-8, or defaultCStringEncoding
- (nullable NSString *)stringForType:(NSString *)type;
- (nullable NSAttributedString *)attributedStringForType:(NSString *)type;

@property (nonatomic, nullable, readonly) NSURL *mainPageTemplateURL;
@property (nonatomic, nullable, readonly) NSURL *defaultItemTemplateURL;

@property (nonatomic, readonly) BOOL hasMainPageTemplateURL;

- (nullable NSURL *)templateURLForType:(NSString *)pubType;

@property (nonatomic, nullable, readonly) NSArray<NSURL *> *accessoryFileURLs;
@property (nonatomic, nullable, readonly) NSURL *scriptURL;

// child template accessors
@property (nonatomic, nullable, strong) NSURL *representedFileURL;

@property (nonatomic, nullable, readonly) NSURL *representedFileURLNoUI;

// other methods
- (BOOL)addChildWithURL:(NSURL *)fileURL role:(NSString *)role;
- (nullable instancetype)childForRole:(NSString *)role;

@end

NS_ASSUME_NONNULL_END
