//  BDSKDocumentController.h

//  Created by Christiaan Hofman on 5/31/06.
/*
 This software is Copyright (c) 2006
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

@class BDSKEncodingPopUpButton;
@class BibDocument;

@interface BDSKDocumentController : NSDocumentController {
    BOOL didInitialize;
    
    BOOL autosavesInPlace;
    
    id mainDocument;
    
    NSMutableDictionary<id, NSDictionary<NSString *, id> *> *customOpenSettings;
    
    NSInteger openType;
}

@property (nonatomic, readonly) BOOL autosavesInPlace;

@property (nonatomic, nullable, readonly) id mainDocument;

- (nullable BibDocument *)currentBibliographyDocumentAndDisplay:(BOOL)display error:(NSError **)outError;

- (NSStringEncoding)lastSelectedEncodingForURL:(NSURL *)aURL;

- (void)willDuplicateTemplate:(BOOL)isTemplate withEncoding:(NSStringEncoding)encoding;

- (IBAction)openDocumentUsingFilter:(nullable id)sender;
- (IBAction)openDocumentUsingPhonyCiteKeys:(id)sender;

- (IBAction)newTemplateDocument:(nullable id)sender;
- (IBAction)openTemplateDocument:(nullable id)sender;

- (IBAction)newTemplateWindowForTab:(nullable id)sender;

@end

NS_ASSUME_NONNULL_END
