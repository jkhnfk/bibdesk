//  BDSKPreviewer.m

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

#import "BDSKPreviewer.h"
#import "BDSKStringConstants.h"
#import "BDSKTeXTask.h"
#import "BDSKAppController.h"
#import "BDSKZoomableTextView.h"
#import "BDSKZoomablePDFView.h"
#import "BibDocument.h"
#import "BibDocument_UI.h"
#import "NSString_BDSKExtensions.h"
#import "NSArray_BDSKExtensions.h"
#import "NSWindowController_BDSKExtensions.h"
#import "BDSKDocumentController.h"
#import "NSImage_BDSKExtensions.h"
#import "NSPrintOperation_BDSKExtensions.h"
#import "BDSKPreferenceController.h"
#import "NSGeometry_BDSKExtensions.h"
#import "NSColor_BDSKExtensions.h"

#define BDSKPreviewPanelFrameAutosaveName @"BDSKPreviewPanel"

enum {
    BDSKPreviewerTabIndexPDF,
    BDSKPreviewerTabIndexLog,
};

static NSData *defaultPDFDataForState(BDSKPreviewState state);

#if SDK_BEFORE_10_14
@interface PDFView (BDSKMojaveDeclarations)
- (void)enablePageShadows:(BOOL)flag;
@end
#endif

@interface BDSKPreviewer () <PDFViewDelegate>

- (void)handleMainDocumentDidChangeNotification:(NSNotification *)notification;
- (void)handleApplicationWillTerminate:(NSNotification *)notification;

@end

@implementation BDSKPreviewer

@synthesize pdfView, logView, tabView, progressIndicator, warningImageView, warningTextField, warningView, indicatorView;
@dynamic visible;

static BDSKPreviewer *sharedPreviewer = nil;

+ (BDSKPreviewer *)sharedPreviewer{
    
    if (sharedPreviewer == nil) {
        sharedPreviewer = [[self alloc] init];
        [[NSNotificationCenter defaultCenter] addObserver:sharedPreviewer
                                                 selector:@selector(handleApplicationWillTerminate:)
                                                     name:NSApplicationWillTerminateNotification
                                                   object:NSApp];
    }
    return sharedPreviewer;
}

- (instancetype)initWithWindow:(NSWindow *)window {
    if(self = [super initWithWindow:nil]){
        // this reflects the currently expected state, not necessarily the actual state
        // it corresponds to the last drawing item added to the mainQueue
        previewState = BDSKPreviewStateUnknown;
        
        // otherwise a document's previewer might mess up the window position of the shared previewer
        [self setShouldCascadeWindows:NO];
        
        texTask = [[BDSKTeXTask alloc] initWithFileName:@"bibpreview"];
        [texTask setDelegate:self];
    }
    return self;
}

// Using isEqual:[BDSKSharedPreviewer sharedPreviewer] will lead to a leak if awakeFromNib is called while +sharedPreviewer is on the stack for the first time, since it calls isSharedPreviewer.  This is readily seen from the backtrace in http://sourceforge.net/tracker/index.php?func=detail&aid=1936951&group_id=61487&atid=497423 although it doesn't fix that problem.
- (BOOL)isSharedPreviewer { return [self isEqual:sharedPreviewer]; }

+ (BOOL)isSharedPreviewerVisible {
    return sharedPreviewer != nil && [sharedPreviewer isWindowVisible];
}

#pragma mark UI setup and display

- (void)windowDidLoad{
    CGFloat pdfScaleFactor = 0.0;
    NSRect rect = [warningImageView bounds];
    NSImage *image = [[NSImage alloc] initBitmapWithSize:rect.size drawingHandler:^(NSRect targetRect){
        [[warningImageView image] drawInRect:targetRect fromRect:NSZeroRect operation:NSCompositingOperationSourceOver fraction:0.7];
    }];
    
    [warningImageView setImage:image];
	
    // we use threads, so better let the progressIndicator also use them
    [progressIndicator setUsesThreadedAnimation:YES];
    
    if([self isSharedPreviewer]){
        
        [self setWindowFrameAutosaveName:BDSKPreviewPanelFrameAutosaveName];
        
        pdfScaleFactor = [[NSUserDefaults standardUserDefaults] doubleForKey:BDSKPreviewPDFScaleFactorKey];
        
        // register to observe when the preview needs to be updated (handle this here rather than on a per document basis as the preview is currently global for the application)
        [[NSNotificationCenter defaultCenter] addObserver:self
                                                 selector:@selector(handleMainDocumentDidChangeNotification:)
                                                     name:BDSKDocumentControllerDidChangeMainDocumentNotification
                                                   object:nil];
    } else {
        // the window may still send windowWillClose: even if it is not shown, why is that?
        [[self window] setDelegate:nil];
        [tabView setDelegate:nil];
        
        [tabView setTabPosition:NSTabPositionNone];
        [tabView setTabViewBorderType:NSTabViewBorderTypeNone];
        [tabView setDrawsBackground:NO];
        NSUInteger i, iMax = [tabView numberOfTabViewItems];
        for (i = 0; i < iMax; i++) {
            NSView *view = [[tabView tabViewItemAtIndex:i] view];
            [[[view subviews] firstObject] setFrame:[view bounds]];
        }
        [tabView removeFromSuperview];
        [tabView setAutoresizingMask:NSViewWidthSizable | NSViewHeightSizable];
        [tabView setTranslatesAutoresizingMaskIntoConstraints:YES];
    }
        
    // empty document to avoid problem when zoom is set to auto
    PDFDocument *pdfDoc = [[PDFDocument alloc] initWithData:defaultPDFDataForState(BDSKPreviewStateUnknown)];
    [pdfView setDocument:pdfDoc];
    
    [pdfView setDisplaysPageBreaks:NO];
    [pdfView setBackgroundColor:[NSColor whiteColor]];
    if (@available(macOS 10.14, *))
        [pdfView enablePageShadows:NO];
    
    // don't reset the scale factor until there's a document loaded, or else we get a huge gray border
    [pdfView setScaleFactor:pdfScaleFactor];
    
    [pdfView setDelegate:self];
    
    [self displayPreviewsForState:BDSKPreviewStateEmpty success:YES];
}

- (NSString *)windowNibName
{
    return @"Previewer";
}

- (void)handleMainDocumentDidChangeNotification:(NSNotification *)notification
{
    BDSKASSERT([self isSharedPreviewer]);
    if([[NSUserDefaults standardUserDefaults] boolForKey:BDSKUsesTeXKey] && [self isWindowVisible])
        [[[NSDocumentController sharedDocumentController] mainDocument] updatePreviewer:self];
}

- (void)updateRepresentedFilename
{
    NSString *path = nil;
	if(previewState == BDSKPreviewStateShowing){
        NSInteger tabIndex = [tabView indexOfTabViewItem:[tabView selectedTabViewItem]];
        if(tabIndex == BDSKPreviewerTabIndexPDF)
            path = [texTask PDFFilePath];
        else
            path = [texTask logFilePath];
    }
    [[self window] setRepresentedFilename:path ?: @""];
}

- (void)tabView:(NSTabView *)tabView didSelectTabViewItem:(NSTabViewItem *)tabViewItem
{
    [self updateRepresentedFilename];
}

- (BOOL)isVisible{
    return [[pdfView window] isVisible] || [[logView window] isVisible];
}

#pragma mark PDFViewDelegate

- (void)PDFViewWillClickOnLink:(PDFView *)sender withURL:(NSURL *)url {
    if ([[url absoluteString] isEqualToString:NSLocalizedString(@"logs", @"Partial preview message")])
        [tabView selectLastTabViewItem:nil];
    else
        [[NSWorkspace sharedWorkspace] openURL:url];
}

#pragma mark Actions

- (IBAction)showWindow:(id)sender{
    BDSKASSERT([self isSharedPreviewer]);
    
	[super showWindow:self];
	
    [[[NSDocumentController sharedDocumentController] mainDocument] updatePreviewer:self];
    
    if(![[NSUserDefaults standardUserDefaults] boolForKey:BDSKUsesTeXKey]){
        NSAlert *alert = [[NSAlert alloc] init];
        [alert setMessageText:NSLocalizedString(@"Previewing is Disabled.", @"Message in alert dialog when showing preview with TeX preview disabled")];
        [alert setInformativeText:NSLocalizedString(@"TeX previewing must be enabled in BibDesk's preferences in order to use this feature.  Would you like to open the preference pane now?", @"Informative text in alert dialog")];
        [alert addButtonWithTitle:NSLocalizedString(@"Yes", @"Button title")];
        [alert addButtonWithTitle:NSLocalizedString(@"No", @"Button title")];
        [alert beginSheetModalForWindow:[self window] completionHandler:^(NSModalResponse returnCode){
            if (returnCode == NSAlertFirstButtonReturn) {
                [[BDSKPreferenceController sharedPreferenceController] showWindow:nil];
                [[BDSKPreferenceController sharedPreferenceController] selectPaneWithIdentifier:@"edu.ucsd.cs.mmccrack.bibdesk.prefpane.TeX"];
            } else {
                [self hideWindow:nil];
            }
        }];
    }
}

// first responder gets this
- (void)printDocument:(id)sender{
    NSInteger tabIndex = [tabView indexOfTabViewItem:[tabView selectedTabViewItem]];
    if (tabIndex == BDSKPreviewerTabIndexPDF)
        [pdfView printSelection:sender];
    else if (tabIndex == BDSKPreviewerTabIndexLog)
        [logView printSelection:sender];
}

#pragma mark Drawing methods

- (void)displayPreviewsForState:(BDSKPreviewState)state success:(BOOL)success{

    NSAssert2([NSThread isMainThread], @"-[%@ %@] must be called from the main thread!", [self class], NSStringFromSelector(_cmd));
    
    // From Shark: if we were waiting before, and we're still waiting, there's nothing to do.  This is a big performance win when scrolling the main tableview selection, primarily because changing the text storage of rtfPreviewView ends up calling fixFontAttributes.  This in turn causes a disk hit at the ATS cache due to +[NSFont coveredCharacterCache], and parsing the binary plist uses lots of memory.
    if (state == previewState && state != BDSKPreviewStateShowing)
        return;
    
    // don't display anything when terminated, loading a PDF in a PDFView while the app terminates can lead to a crash in the async page drawing thread
    if (texTask == nil)
        return;
    
	previewState = state;
		
    // start or stop the spinning wheel
    if(state == BDSKPreviewStateWaiting)
        [progressIndicator startAnimation:nil];
    else
        [progressIndicator stopAnimation:nil];
	
    // if we're offscreen, no point in doing any extra work; we want to be able to reset offscreen though
    if(NO == [self isVisible] && state != BDSKPreviewStateEmpty){
        return;
    }
    
    [warningView setHidden:success];
    
    if (success && state != BDSKPreviewStateWaiting) {
        if ([indicatorView superview])
            [indicatorView removeFromSuperview];
    } else if ([indicatorView superview] == nil) {
        [indicatorView setFrame:[pdfView bounds]];
        [pdfView addSubview:indicatorView positioned:NSWindowAbove relativeTo:nil];
    }
    
    NSString *logString = @"";
    NSData *pdfData = nil;
	
	// get the data to display
	if(state == BDSKPreviewStateShowing){
        
        logString = [texTask logFileString] ?: NSLocalizedString(@"Unable to read log file from TeX run.", @"Preview message");
        
		pdfData = [texTask PDFData];
        if(success == NO || pdfData == nil){
			// show the TeX log file in the view
			NSMutableString *errorString = [NSMutableString string];
			[errorString appendString:NSLocalizedString(@"TeX preview generation failed.  Please review the log below to determine the cause.", @"Preview message")];
			[errorString appendString:@"\n\n"];
            
            // now that we correctly check return codes from the NSTask, users blame us for TeX preview failures that have been failing all along, so we'll try to give them a clue to the error if possible (which may save a LART later on)
            NSSet *standardStyles = [NSSet setWithObjects:@"abbrv", @"acm", @"alpha", @"apalike", @"ieeetr", @"plain", @"siam", @"unsrt", nil];
            NSString *btStyle = [[NSUserDefaults standardUserDefaults] stringForKey:BDSKBibTeXStyleKey];
            if([standardStyles containsObject:btStyle] == NO)
                [errorString appendFormat:NSLocalizedString(@"***** WARNING: You are using a non-standard BibTeX style *****\nThe style \"%@\" may require additional \\usepackage commands to function correctly.\n\n", @"possible cause of TeX failure"), btStyle];
            
			[errorString appendString:logString];
            logString = errorString;
            
		}
        
	}
    
    if(pdfData == nil)
        pdfData = defaultPDFDataForState(state);
	
	BDSKPOSTCONDITION(pdfData != nil);
	
	// draw the PDF preview
    PDFDocument *pdfDocument = [[PDFDocument alloc] initWithData:pdfData];
    [pdfView setDocument:pdfDocument];
    
    NSScrollView *scrollView = [pdfView scrollView];
    NSClipView *clipView = [scrollView contentView];
    NSRect clipRect = [clipView bounds];
    clipRect.origin.y = [clipView isFlipped] ? NSMinY([[scrollView documentView] frame]) : NSMaxY([[scrollView documentView] frame]) - NSHeight(clipRect);
    [clipView scrollPoint:clipRect.origin];
    
	[logView setString:@""];
	[logView setTextContainerInset:NSMakeSize(20,20)];  // pad the edges of the text
    [logView setString:logString];
    
    if([self isSharedPreviewer])
        [self updateRepresentedFilename];
}

#pragma mark TeX Tasks

- (void)updateWithoutBibTeXString{
    [self displayPreviewsForState:BDSKPreviewStateEmpty success:YES];
}

- (void)updateWithBibTeXString:(NSString *)bibStr citeKeys:(NSArray *)citeKeys{
    [texTask cancel];
    
	// this will start the spinning wheel
    [self displayPreviewsForState:BDSKPreviewStateWaiting success:YES];
    // run the tex task in the background
    [texTask runWithBibTeXString:bibStr citeKeys:citeKeys generateType:BDSKGeneratePDF];
}

- (void)texTask:(BDSKTeXTask *)aTexTask finishedWithResult:(BOOL)success{
    // ignore this task if we finished a task that was running when the previews were reset
	if(previewState != BDSKPreviewStateEmpty) {
        // if we didn't have success, the drawing method will show the log file
        [self displayPreviewsForState:BDSKPreviewStateShowing success:success];
    }
}

#pragma mark Cleanup

- (void)windowWillClose:(NSNotification *)notification{
	[self displayPreviewsForState:BDSKPreviewStateEmpty success:YES];
}

- (void)handleApplicationWillTerminate:(NSNotification *)notification{
    BDSKASSERT([self isSharedPreviewer]);
    
	// save the visibility of the previewer
	[[NSUserDefaults standardUserDefaults] setBool:[self isWindowVisible] forKey:BDSKShowingPreviewKey];
    // save the scalefactors of the views
    CGFloat scaleFactor = ([pdfView autoScales] ? 0.0 : [pdfView scaleFactor]);

	if (fabs(scaleFactor - [[NSUserDefaults standardUserDefaults] doubleForKey:BDSKPreviewPDFScaleFactorKey]) > 0.01)
		[[NSUserDefaults standardUserDefaults] setDouble:scaleFactor forKey:BDSKPreviewPDFScaleFactorKey];
    
    // make sure we don't process anything else; the TeX task will take care of its own cleanup
    [texTask terminate];
    texTask = nil;
}

- (void)terminate {
    [texTask terminate];
    texTask = nil;
}

- (void)dealloc{
    // make sure we don't process anything else; the TeX task will take care of its own cleanup
    if (texTask)
        BDSKENSURE_MAIN_THREAD( [texTask terminate]; );
}

@end

static NSData *defaultPDFDataForState(BDSKPreviewState state) {
    static NSArray *defaultPDFDataArray = nil;
    if (defaultPDFDataArray == nil) {
        NSRect rect = NSZeroRect;
        rect.size = [[NSPrintInfo sharedPrintInfo] paperSize];
        
        NSTextView *textView = [[NSTextView alloc] initWithFrame:rect];
        [textView setVerticallyResizable:YES];
        [textView setHorizontallyResizable:NO];
        [textView setTextContainerInset:NSMakeSize(20.0, 20.0)];
        [textView setFont:[NSFont userFontOfSize:0.0]];
        
        NSMutableArray *array = [NSMutableArray array];
        [array addObject:[textView dataWithPDFInsideRect:rect]];
        
        [textView setTextColor:[NSColor grayColor]];
        [textView setString:NSLocalizedString(@"No items are selected.", @"Preview message")];
        [array addObject:[textView dataWithPDFInsideRect:rect]];
        
        [textView setString:[NSLocalizedString(@"Generating preview", @"Preview message") stringByAppendingEllipsis]];
        [array addObject:[textView dataWithPDFInsideRect:rect]];
        
        NSString *string = NSLocalizedString(@"***** ERROR:  unable to create preview *****\n\nsee the logs in the TeX Preview window", @"Preview message");
        NSString *logs = NSLocalizedString(@"logs", @"Partial preview message");
        NSRange range = [string rangeOfString:logs options:NSBackwardsSearch];
        [textView setTextContainerInset:NSMakeSize(20.0, 40.0)];
        [textView setTextColor:[NSColor redColor]];
        [textView setString:string];
        if (range.location != NSNotFound) {
            [[textView textStorage] beginEditing];
            [[textView textStorage] addAttribute:NSLinkAttributeName value:[NSURL URLWithString:logs] range:range];
            [[textView textStorage] addAttribute:NSUnderlineStyleAttributeName value:[NSNumber numberWithInteger:NSUnderlineStyleSingle] range:range];
            [[textView textStorage] endEditing];
        }
        [array addObject:[textView dataWithPDFInsideRect:rect]];
        
        defaultPDFDataArray = [array copy];
    }
    return [defaultPDFDataArray objectAtIndex:state + 1];
}
