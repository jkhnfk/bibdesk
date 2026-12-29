//  BDSKPreviewer.h

//  Created by Michael McCracken on Tue Jan 29 2002.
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

/*! @header BDSKPreviewer.h
    @discussion Contains class declaration for the Tex task manager and preview window.
*/

#import <Cocoa/Cocoa.h>
#import "BDSKTeXTask.h"

NS_ASSUME_NONNULL_BEGIN

@class BDSKZoomableTextView, BDSKZoomablePDFView, BDSKTeXTask;

typedef NS_ENUM(NSInteger, BDSKPreviewState) {
	BDSKPreviewStateUnknown = -1,
	BDSKPreviewStateEmpty   =  0,
	BDSKPreviewStateWaiting =  1,
	BDSKPreviewStateShowing =  2
};

/*!
    @class BDSKPreviewer
    @abstract TeX task manager and preview window controller
    @discussion ...
*/
@interface BDSKPreviewer : NSWindowController <BDSKTeXTaskDelegate> {
    BDSKZoomablePDFView *pdfView;
    BDSKZoomableTextView *logView;
    NSTabView *tabView;
    NSProgressIndicator *progressIndicator;
    NSImageView *warningImageView;
    NSTextField *warningTextField;
    NSView *warningView;
    NSView *indicatorView;
    
    BDSKPreviewState previewState;
    BDSKTeXTask *texTask;
}

/*!
    @method sharedPreviewer
    @abstract accesses the single object
	@result Pointer to the single BDSKPreviewer instance.
*/
@property (class, nonatomic, readonly) BDSKPreviewer *sharedPreviewer;
@property (class, nonatomic, readonly, getter=isSharedPreviewerVisible) BOOL sharedPreviewerVisible;

@property (nonatomic, retain) IBOutlet BDSKZoomablePDFView *pdfView;
@property (nonatomic, nullable, strong) IBOutlet BDSKZoomableTextView *logView;
@property (nonatomic, nullable, strong) IBOutlet NSTabView *tabView;
@property (nonatomic, nullable, strong) IBOutlet NSProgressIndicator *progressIndicator;
@property (nonatomic, nullable, strong) IBOutlet NSImageView *warningImageView;
@property (nonatomic, nullable, strong) IBOutlet NSTextField *warningTextField;
@property (nonatomic, nullable, strong) IBOutlet NSView *warningView;
@property (nonatomic, nullable, strong) IBOutlet NSView *indicatorView;

- (void)terminate;

@property (nonatomic, readonly, getter=isVisible) BOOL visible;

/*!
 @method updateWithBibTeXString:citeKeys:
    @abstract Given a BibTeX string, generates the PDF data and updates the previews
    @discussion Takes the bibtex string, runs aproprate TeX tasks, and loads the resulting PDF into their views.
		This is the main method to be called from outside.
    @param bibStr The bibtex string source
    @param citeKeys The cite keys of the items
*/
- (void)updateWithBibTeXString:(NSString *)bibStr citeKeys:(NSArray<NSString *> *)citeKeys;

/*!
 @method updateWithoutBibTeXString
    @abstract Reset the previews to their default state.
    @discussion Shows the nopreview message.
 */
- (void)updateWithoutBibTeXString;

/*!
    @method     displayPreviewsForState:
    @abstract   This will draw the previews or message in the appropriate views.
    @discussion This method sets the state flag and puts -performDrawingForState: on the main queue for drawing.
	@param		state An integer indicating the preview state for which to draw.
*/
- (void)displayPreviewsForState:(BDSKPreviewState)state success:(BOOL)success;

@end

NS_ASSUME_NONNULL_END
