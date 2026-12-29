//
//  FVFileView.m
//  FileView
//
//  Created by Adam Maxwell on 06/23/07.
/*
 This software is Copyright (c) 2007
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

#import "FVFileView.h"
#import "FVFinderLabel.h"
#import "FVPreviewer.h"

#import <WebKit/WebKit.h>

#import "FVIcon.h"
#import "FVArrowButton.h"
#import "FVUtilities.h"
#import "FVOperationQueue.h"
#import "FVIconOperation.h"
#import "FVDownload.h"
#import "FVProgressIndicator.h"
#import "FVSlider.h"
#import "FVColorMenuView.h"
#import "FVAccessibilityIconElement.h"

#import <Quartz/Quartz.h>

#import <sys/stat.h>
#import <sys/time.h>
#import <pthread.h>
#include <sys/attr.h>
#include <unistd.h>

// draws grid and margin frames
#define DEBUG_GRID 0

static NSString *FVWeblocFilePboardType = @"CorePasteboardFlavorType 0x75726C20";

static char _FVFileViewContentObservationContext;

#define SELECTIONINDEXES_BINDING_NAME  @"selectionIndexes"
#define CONTENT_BINDING_NAME           @"content"
#define ICONSCALE_BINDING_NAME         @"iconScale"
#define MINICONSCALE_BINDING_NAME      @"minIconScale"
#define MAXICONSCALE_BINDING_NAME      @"maxIconScale"
#define DISPLAYMODE_BINDING_NAME       @"displayMode"
#define EDITABLE_BINDING_NAME          @"editable"
#define ALLOWSDOWNLOADING_BINDING_NAME @"allowsDownloading"
#define BACKGROUNDCOLOR_BINDING_NAME   @"backgroundColor"
#define TEXTCOLOR_BINDING_NAME         @"textColor"
#define SUBTITLECOLOR_BINDING_NAME     @"subtitleColor"
#define FONT_BINDING_NAME              @"font"
#define SUBTITLEFONT_BINDING_NAME      @"subtitleFont"

// it's important that DEFAULT_PADDING.height >= TEXT_OFFSET - HIGHLIGHT_INSET
#define DEFAULT_ICON_SIZE ((NSSize) { 64.0, 64.0 })
#define DEFAULT_PADDING   ((NSSize) { 10.0, 8.0 })
#define DEFAULT_MARGIN    ((NSSize) { 4.0, 8.0 })
#define PADDING_STRETCH   ((CGFloat) 4.0)
#define TEXT_OFFSET       ((CGFloat) 4.0)
#define HIGHLIGHT_INSET   ((CGFloat) -4.0)

// the minimum scale used when auto-scaling in column or row mode
#define MIN_AUTO_ICON_SCALE ((CGFloat) 0.125)

// check the icon cache every five minutes and get rid of stale icons
#define ZOMBIE_TIMER_INTERVAL 60.0

// time interval for indeterminate download progress indicator updates
#define PROGRESS_TIMER_INTERVAL (floor(NSAppKitVersionNumber) > NSAppKitVersionNumber10_15 ? 0.1 : 1.0/24.0)

#if !defined(MAC_OS_X_VERSION_10_12) || MAC_OS_X_VERSION_MAX_ALLOWED < MAC_OS_X_VERSION_10_12
#define NSTextAlignmentCenter NSCenterTextAlignment
#define NSCompositingOperationSourceOver NSCompositeSourceOver
#define NSEventMaskScrollWheel NSScrollWheelMask
#define NSEventTypeKeyDown NSKeyDown
#define NSEventModifierFlagCommand NSCommandKeyMask
#define NSEventModifierFlagShift NSShiftKeyMask
#define NSEventModifierFlagOption NSAlternateKeyMask
#endif

typedef NS_ENUM(NSUInteger, FVHighlightStyle) {
    FVHighlightStyleBordered,
    FVHighlightStyleUnbordered,
    FVHighlightStyleTranslucent
};

@interface _FVURLInfo : NSObject
{
@public;
    NSString   *_name;
    NSUInteger  _label;
    BOOL        _isFile;
}
- (id)initWithURL:(NSURL *)aURL;
@property (nonatomic, readonly) NSString *name;
@property (nonatomic, readonly) NSUInteger label;
@property (nonatomic, readonly) BOOL isFile;
@end

#pragma mark -

@interface _FVControllerFileKey : NSObject
{
@public;
    char            *_filePath;
    NSUInteger       _hash;
    struct timespec  _mtimespec;
}
+ (id)newWithURL:(NSURL *)aURL;
- (id)initWithURL:(NSURL *)aURL;
@end

#pragma mark -

@protocol FVDisplayViewDelegate
- (void)displayView:(FVDisplayView *)view drawRect:(NSRect)rect;
@end

@interface FVDisplayView : NSView {
    __weak id<FVDisplayViewDelegate> _delegate;
}
@property (nonatomic, weak) id<FVDisplayViewDelegate> delegate;
@end

#pragma mark -

@interface FVBackgroundView : NSView {
    NSColor *_backgroundColor;
}
@property (nonatomic, strong) NSColor *backgroundColor;
@end

#pragma mark -

@interface FVHighlightView : NSView {
    NSArray *_highlightRects;
    FVHighlightStyle _highlightStyle;
    CGLayerRef _layer;
}
@property (nonatomic, copy) NSArray *highlightRects;
@property (nonatomic) FVHighlightStyle highlightStyle;
- (void)setHighlightStyleFromBackgroundColor:(NSColor *)color;
@end

#pragma mark -

@interface FVRubberBandView : NSView
@end

#pragma mark -

@interface FVDropHighlightView : FVDisplayView {
    NSUInteger      _dropIndex;
    FVDropOperation _dropOperation;
    BOOL            _dragHasURLs;
}
@property (nonatomic) NSUInteger dropIndex;
@property (nonatomic) FVDropOperation dropOperation;
@property (nonatomic) BOOL dragHasURLs;
@end

#pragma mark -

@interface FVFileView (FVDelegateDeclarations) <FVDownloadDelegate, QLPreviewPanelDataSource, QLPreviewPanelDelegate, FVDisplayViewDelegate>
@end

#if !defined(MAC_OS_X_VERSION_10_7) || MAC_OS_X_VERSION_MAX_ALLOWED < MAC_OS_X_VERSION_10_7

typedef NS_ENUM(NSInteger, NSScrollerStyle) {
   NSScrollerStyleLegacy,
   NSScrollerStyleOverlay
};

@interface NSScroller (FVLionDeclarations)
- (NSScrollerStyle)scrollerStyle;
@end

@interface NSScrollView (FVLionDeclarations)
- (NSScrollerStyle)scrollerStyle;
@end

@interface NSView (FVLionDeclarations)
- (NSSize)convertSizeToBacking:(NSSize)size;
@end

#endif

#if defined(MAC_OS_X_VERSION_10_7) && MAC_OS_X_VERSION_MIN_REQUIRED >= MAC_OS_X_VERSION_10_7
@interface FVFileView (FVLionDeclarations) <NSDraggingSource>
@end
#endif

#if !defined(MAC_OS_X_VERSION_10_10) || MAC_OS_X_VERSION_MAX_ALLOWED < MAC_OS_X_VERSION_10_10

@interface NSColor (FVYosemiteDeclarations)
- (NSColor *)labelColor;
- (NSColor *)secondaryLabelColor;
- (NSColor *)tertiaryLabelColor;
@end

typedef NS_ENUM(NSInteger, NSAccessibilityOrientation) {
    NSAccessibilityOrientationUnknown,
    NSAccessibilityOrientationVertical,
    NSAccessibilityOrientationHorizontal
};

#endif

#if !defined(MAC_OS_X_VERSION_10_10) || MAC_OS_X_VERSION_MAX_ALLOWED < MAC_OS_X_VERSION_10_10

@interface NSView (FVMojaveDeclarations)
- (void)viewDidChangeEffectiveAppearance;
@end

#endif

@interface NSColor (FVPrivateDeclarations)
- (BOOL)_getSemanticallyEquivalentVisualEffectMaterial:(NSInteger *)material;
@end

#pragma mark -

@interface FVFileView ()
// wrapper that calls bound array or datasource transparently; for internal use
// clients should access the datasource or bound array directly
- (NSURL *)URLAtIndex:(NSUInteger)anIndex;

@property (nonatomic, readonly) NSUInteger numberOfIcons;

@property (nonatomic, copy) NSArray *iconURLs;

@property (nonatomic, readonly) FVHighlightStyle highlightStyle;

// only declare methods here to shut the compiler up if we can't rearrange
- (FVIcon *)iconAtIndex:(NSUInteger)anIndex;
- (FVIcon *)_cachedIconForURL:(NSURL *)aURL;
- (void)_getDisplayName:(NSString **)name label:(NSUInteger *)label isFile:(BOOL *)isFile forURL:(NSURL *)aURL;
- (NSSize)_paddingForScale:(CGFloat)scale;
- (void)_recalculateGridSize;
- (void)_reloadIcons;
- (void)_resetViewLayout;
- (void)_resetTrackingRectsAndToolTips;
- (void)_getRangeOfRows:(NSRange *)rowRange columns:(NSRange *)columnRange inRect:(NSRect)aRect;
- (void)_showArrowsForIconAtIndex:(NSUInteger)anIndex;
- (void)_hideArrows;
- (void)_cancelDownloads;
- (void)_downloadURLAtIndex:(NSUInteger)anIndex replace:(BOOL)replace;
- (void)_handleFinderLabelChanged:(NSNotification *)note;
- (void)_updateBinding:(NSString *)binding;
- (void)_setSelectionIndexes:(NSIndexSet *)indexSet;
- (void)_previewURLs:(NSArray *)iconURLs;
- (void)_previewURL:(NSURL *)aURL forIconInRect:(NSRect)iconRect;
- (void)_stopPreviewing;
- (void)_updatePreviewer;
- (void)handlePreviewerWillClose:(NSNotification *)aNote;
- (void)_updateHighlightRects;

@end

#pragma mark -

@implementation FVFileView

@synthesize iconURLs=_orderedURLs;
@synthesize selectionIndexes=_selectionIndexes;
@dynamic iconScale;
@synthesize maxIconScale=_maxScale;
@synthesize minIconScale=_minSize;
@dynamic displayMode;
@synthesize numberOfRows=_numberOfRows;
@synthesize numberOfColumns=_numberOfColumns;
@dynamic editable;
@dynamic allowsDownloading;
@dynamic backgroundColor;
@dynamic textColor;
@dynamic subtitleColor;
@dynamic font;
@dynamic subtitleFont;
@synthesize dataSource=_dataSource;
@synthesize delegate=_delegate;
@dynamic numberOfIcons;

+ (void)initialize 
{
    FVINITIALIZE(FVFileView);
    
    // binding an NSSlider in IB 3 results in a crash on 10.4
    [self exposeBinding:ICONSCALE_BINDING_NAME];
    [self exposeBinding:MINICONSCALE_BINDING_NAME];
    [self exposeBinding:MAXICONSCALE_BINDING_NAME];
    [self exposeBinding:DISPLAYMODE_BINDING_NAME];
    [self exposeBinding:EDITABLE_BINDING_NAME];
    [self exposeBinding:ALLOWSDOWNLOADING_BINDING_NAME];
    [self exposeBinding:CONTENT_BINDING_NAME];
    [self exposeBinding:SELECTIONINDEXES_BINDING_NAME];
    [self exposeBinding:BACKGROUNDCOLOR_BINDING_NAME];
    [self exposeBinding:TEXTCOLOR_BINDING_NAME];
    [self exposeBinding:SUBTITLECOLOR_BINDING_NAME];
    [self exposeBinding:FONT_BINDING_NAME];
    [self exposeBinding:SUBTITLEFONT_BINDING_NAME];
    
    // Hidden pref; 10.7 and later http://mjtsai.com/blog/2012/03/12/qlenabletextselection/
    [[NSUserDefaults standardUserDefaults] setBool:YES forKey:@"QLEnableTextSelection"];
}

#if !defined(MAC_OS_X_VERSION_10_7) || MAC_OS_X_VERSION_MIN_REQUIRED < MAC_OS_X_VERSION_10_7
+ (NSColor *)defaultBackgroundColor
{
    NSColor *color = nil;
    
    // Magic source list color: http://lists.apple.com/archives/cocoa-dev/2008/Jun/msg02138.html
    if (floor(NSAppKitVersionNumber) > NSAppKitVersionNumber10_6) {
        // !!! return nil for 10.7 and later to deal with gradient colors
    } else if ([NSOutlineView instancesRespondToSelector:@selector(setSelectionHighlightStyle:)]) {
        NSOutlineView *outlineView = [[NSOutlineView alloc] initWithFrame:NSMakeRect(0,0,1,1)];
        [outlineView setSelectionHighlightStyle:NSTableViewSelectionHighlightStyleSourceList];
        color = [outlineView backgroundColor];
    }
    else {
        // from Mail.app on 10.4
        CGFloat red = (231.0f/255.0f), green = (237.0f/255.0f), blue = (246.0f/255.0f);
        color = [[NSColor colorWithCalibratedRed:red green:green blue:blue alpha:1.0] colorUsingColorSpaceName:NSDeviceRGBColorSpace];
    }
    return color;
}
#endif

+ (BOOL)accessInstanceVariablesDirectly { return NO; }

- (void)_commonInit {
    NSRect frame = [self bounds];
    
    if (_backgroundView == nil) {
        _backgroundView = [[FVBackgroundView alloc] initWithFrame:frame];
#if !defined(MAC_OS_X_VERSION_10_7) || MAC_OS_X_VERSION_MIN_REQUIRED < MAC_OS_X_VERSION_10_7
        [_backgroundView setBackgroundColor:[[self class] defaultBackgroundColor]];
#endif
        [_backgroundView setAutoresizingMask:NSViewWidthSizable | NSViewHeightSizable];
        [self addSubview:_backgroundView];
    }
    
    if (_highlightView == nil) {
        _highlightView = [[FVHighlightView alloc] initWithFrame:frame];
        [_highlightView setAutoresizingMask:NSViewWidthSizable | NSViewHeightSizable];
        [self addSubview:_highlightView];
    }
    [_highlightView setHighlightStyleFromBackgroundColor:[_backgroundView backgroundColor]];
    
    if (_contentView == nil) {
        _contentView = [[FVDisplayView alloc] initWithFrame:frame];
        [_contentView setAutoresizingMask:NSViewWidthSizable | NSViewHeightSizable];
        [self addSubview:_contentView];
    }
    [_contentView setDelegate:self];
    
    // Icons keyed by URL; may contain icons that are no longer displayed.  Keeping this as primary storage means that
    // rearranging/reloading is relatively cheap, since we don't recreate all FVIcon instances every time -reload is called.
    _iconCache = [[NSMutableDictionary alloc] init];
    // Icons keyed by URL that aren't in the current datasource; this is purged and repopulated every ZOMBIE_TIMER_INTERVAL
    _zombieIconCache = [[NSMutableDictionary alloc] init];
    _iconSize = DEFAULT_ICON_SIZE;
    _fvFlags.displayMode = FVDisplayModeGrid;
    _padding = [self _paddingForScale:1.0];
    _lastMouseDownLocInView = NSZeroPoint;
    // the next two are set to an illegal combination to indicate that no drop is in progress
    _fvFlags.isRescaling = NO;
    _fvFlags.scheduledEndFastScroling = NO;
    _fvFlags.controllingSharedPreviewer = NO;
    _fvFlags.controllingQLPreviewPanel = NO;
    _selectionIndexes = [[NSIndexSet alloc] init];
    _lastClickedIndex = NSNotFound;
    _rubberBandView = nil;
    _fvFlags.isMouseDown = NO;
    _fvFlags.isEditable = NO;
    _numberOfColumns = 1;
    _numberOfRows = 1;
    
    /*
     Arrays associate FVIcon <--> NSURL in view order.  This is primarily because NSURL is a slow and expensive key 
     for NSDictionary since it copies strings to compute -hash instead of storing it inline; as a consequence, 
     calling [_iconCache objectForKey:[_datasource URLAtIndex:]] is a memory and CPU hog.  We use parallel arrays 
     instead of one array filled with NSDictionaries because there will only be two, and this is less memory and fewer calls.
     */
    _orderedIcons = [[NSMutableArray alloc] init];
   
    // created lazily in case it's needed (only if using a datasource)
    _orderedURLs = nil;
    
    // only created when datasource is set
    _orderedSubtitles = nil;
    
    // created lazily when URLs are loaded
    _accessibilityIcons = nil;
    
    /*
     This avoids doing file operations on every URL while drawing, just to get the name and label.  
     This table is purged by -reload, so we can use pointer keys and avoid hashing NSURL instances
     (and avoid copying keys).
     */
    _infoTable = [[NSMapTable alloc] initWithKeyOptions:NSPointerFunctionsObjectPointerPersonality | NSPointerFunctionsStrongMemory valueOptions:NSPointerFunctionsObjectPersonality | NSPointerFunctionsStrongMemory capacity:0];
    
    // I'm not removing the timer in viewWillMoveToSuperview:nil because we may need to free up that memory, and the frequency is so low that it's insignificant overhead
    CFAbsoluteTime fireTime = CFAbsoluteTimeGetCurrent() + ZOMBIE_TIMER_INTERVAL;
    // runloop will retain this timer, but we'll retain it too and release in -dealloc
    _zombieTimer = FVCreateWeakTimerWithTimeInterval(ZOMBIE_TIMER_INTERVAL, fireTime, self, @selector(_zombieTimerFired:));
    CFRunLoopAddTimer(CFRunLoopGetCurrent(), _zombieTimer, kCFRunLoopDefaultMode);
    
    _lastOrigin = NSZeroPoint;
    _timeOfLastOrigin = CFAbsoluteTimeGetCurrent();
    _trackingAreas = [[NSMutableArray alloc] init];
    
    if (_titleCell == nil) {
        _titleCell = [[NSTextFieldCell alloc] initTextCell:@""];
        [_titleCell setFont:[NSFont systemFontOfSize:12.0]];
        [_titleCell setTextColor:[NSColor respondsToSelector:@selector(labelColor)] ? [NSColor labelColor] : [NSColor darkGrayColor]];
        [_titleCell setLineBreakMode:NSLineBreakByTruncatingTail];
        [_titleCell setAlignment:NSTextAlignmentCenter];
    }
    
    if (_subtitleCell == nil) {
        _subtitleCell = [[NSTextFieldCell alloc] initTextCell:@""];
        [_subtitleCell setFont:[NSFont systemFontOfSize:10.0]];
        [_subtitleCell setTextColor:[NSColor respondsToSelector:@selector(secondaryLabelColor)] ? [NSColor secondaryLabelColor] : [NSColor grayColor]];
        [_subtitleCell setLineBreakMode:NSLineBreakByTruncatingTail];
        [_subtitleCell setAlignment:NSTextAlignmentCenter];
    }
    
    _leftArrow = nil;
    _rightArrow = nil;
    
    _minScale = 0.5;
    _maxScale = 16.0;
    
    // this is created lazily when needed
    _sliderWindow = nil;
    // always initialize this to nil
    _topSliderArea = nil;
    _bottomSliderArea = nil;

    // array of FVDownload instances
    _downloads = nil;
    
    // a dictionary of progress indicators
    _progressIndicators = nil;

    // set of _FVFileKey instances
    _modificationSet = [NSMutableSet new];
    _modificationLock = [NSLock new];
    
    _operationQueue = [FVOperationQueue new];
    
    _contentBinding = nil;
    
    _fvFlags.updatingFromSlider = NO;
    
    _fvFlags.needsReload = NO;
    
    // for the arrow animations
    [self setWantsLayer:YES];
    
    [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(_handleFinderLabelChanged:) name:FVFinderLabelDidChangeNotification object:nil];
}

#pragma mark NSView overrides

- (id)initWithFrame:(NSRect)frame {
    self = [super initWithFrame:frame];
    if (self) {
        [self _commonInit];
    }
    return self;
}

- (id)initWithCoder:(NSCoder *)coder
{
    self = [super initWithCoder:coder];
    if (self) {
        _backgroundView = [coder decodeObjectForKey:@"backgroundView"];
        _highlightView = [coder decodeObjectForKey:@"highlightView"];
        _contentView = [coder decodeObjectForKey:@"contentView"];
        _titleCell = [coder decodeObjectForKey:@"titleCell"];
        _subtitleCell = [coder decodeObjectForKey:@"subtitleCell"];
        for (NSView *view in [[self subviews] copy]) {
            if (view != _backgroundView && view != _highlightView && view != _contentView)
                [view removeFromSuperview];
        }
        [self _commonInit];
    }
    return self;
}

- (void)encodeWithCoder:(NSCoder *)coder
{
    [super encodeWithCoder:coder];
    [coder encodeConditionalObject:_backgroundView forKey:@"backgroundView"];
    [coder encodeConditionalObject:_highlightView forKey:@"highlightView"];
    [coder encodeConditionalObject:_contentView forKey:@"contentView"];
    [coder encodeObject:_titleCell forKey:@"titleCell"];
    [coder encodeObject:_subtitleCell forKey:@"subtitleCell"];
}

- (void)dealloc
{
    CFRunLoopTimerInvalidate(_zombieTimer);
    CFRelease(_zombieTimer);
    _zombieTimer = NULL;
    // this variable is accessed in super's dealloc, so set it to NULL
    _trackingAreas = nil;
    _topSliderArea = nil;
    _bottomSliderArea = nil;
    // takes care of the timer as well
    [self _cancelDownloads];
    [_operationQueue terminate];
}

- (BOOL)isFlipped { return YES; }

#pragma mark API

- (void)setBackgroundColor:(NSColor *)backgroundColor;
{
    [_backgroundView setBackgroundColor:backgroundColor];
    [_highlightView setHighlightStyleFromBackgroundColor:backgroundColor];
}

- (NSColor *)backgroundColor;
{
    return [_backgroundView backgroundColor];
}

- (void)setTextColor:(NSColor *)aColor;
{
    [_titleCell setTextColor:aColor];
}

- (NSColor *)textColor
{
    return [_titleCell textColor];
}

- (void)setSubtitleColor:(NSColor *)aColor;
{
    [_subtitleCell setTextColor:aColor];
}

- (NSColor *)subtitleColor
{
    return [_subtitleCell textColor];
}

- (void)setFont:(NSFont *)aFont
{
    [_titleCell setFont:aFont];
}

- (NSFont *)font
{
    return [_titleCell font];
}

- (void)setSubtitleFont:(NSFont *)aFont
{
    [_subtitleCell setFont:aFont];
}

- (NSFont *)subtitleFont
{
    return [_subtitleCell font];
}

// scrollPositionAsPercentage borrowed and modified from the Omni frameworks
- (NSPoint)scrollPercentage;
{
    NSRect bounds = [self bounds];
    NSScrollView *enclosingScrollView = [self enclosingScrollView];
    
    // avoid returning a struct from a nil message
    if (nil == enclosingScrollView)
        return NSZeroPoint;
    
    NSRect documentVisibleRect = [enclosingScrollView documentVisibleRect];
    
    NSPoint scrollPosition;
    
    // Vertical position
    if (NSHeight(documentVisibleRect) >= NSHeight(bounds)) {
        scrollPosition.y = 0.0; // We're completely visible
    } else {
        scrollPosition.y = (NSMinY(documentVisibleRect) - NSMinY(bounds)) / (NSHeight(bounds) - NSHeight(documentVisibleRect));
        scrollPosition.y = fmax(scrollPosition.y, 0.0);
        scrollPosition.y = fmin(scrollPosition.y, 1.0);
    }
    
    // Horizontal position
    if (NSWidth(documentVisibleRect) >= NSWidth(bounds)) {
        scrollPosition.x = 0.0; // We're completely visible
    } else {
        scrollPosition.x = (NSMinX(documentVisibleRect) - NSMinX(bounds)) / (NSWidth(bounds) - NSWidth(documentVisibleRect));
        scrollPosition.x = fmax(scrollPosition.x, 0.0);
        scrollPosition.x = fmin(scrollPosition.x, 1.0);
    }
    
    return scrollPosition;
}

- (void)setScrollPercentage:(NSPoint)scrollPosition;
{
    NSRect bounds = [self bounds];
    NSScrollView *enclosingScrollView = [self enclosingScrollView];
    
    // do nothing if we don't have a scrollview
    if (nil == enclosingScrollView)
        return;
    
    NSRect desiredRect = [enclosingScrollView documentVisibleRect];
    
    // Vertical position
    if (NSHeight(desiredRect) < NSHeight(bounds)) {
        scrollPosition.y = fmax(scrollPosition.y, 0.0);
        scrollPosition.y = fmin(scrollPosition.y, 1.0);
        desiredRect.origin.y = round(NSMinY(bounds) + scrollPosition.y * (NSHeight(bounds) - NSHeight(desiredRect)));
        if (NSMinY(desiredRect) < NSMinY(bounds))
            desiredRect.origin.y = NSMinY(bounds);
        else if (NSMaxY(desiredRect) > NSMaxY(bounds))
            desiredRect.origin.y = NSMaxY(bounds) - NSHeight(desiredRect);
    }
    
    // Horizontal position
    if (NSWidth(desiredRect) < NSWidth(bounds)) {
        scrollPosition.x = fmax(scrollPosition.x, 0.0);
        scrollPosition.x = fmin(scrollPosition.x, 1.0);
        desiredRect.origin.x = round(NSMinX(bounds) + scrollPosition.x * (NSWidth(bounds) - NSWidth(desiredRect)));
        if (NSMinX(desiredRect) < NSMinX(bounds))
            desiredRect.origin.x = NSMinX(bounds);
        else if (NSMaxX(desiredRect) > NSMaxX(bounds))
            desiredRect.origin.x = NSMaxX(bounds) - NSHeight(desiredRect);
    }
    
    [self scrollPoint:desiredRect.origin];
}

- (void)_setIconScale:(double)scale;
{
    if (_fvFlags.displayMode == FVDisplayModeGrid) {
        [self setIconScale:scale];
        [self _updateBinding:ICONSCALE_BINDING_NAME];
    }
}

- (void)_rescaleComplete;
{
    NSUInteger scrollIndex = [_selectionIndexes firstIndex];
    if (NSNotFound != scrollIndex) {
        // this won't necessarily trigger setNeedsDisplay:, which we need unconditionally
        [self scrollRectToVisible:[self _rectOfIconAtIndex:scrollIndex]];
    }
    [_contentView setNeedsDisplay:YES];
    _fvFlags.isRescaling = NO;
}

- (void)setIconScale:(double)scale;
{
    if (_fvFlags.displayMode == FVDisplayModeGrid) {
        FVAPIAssert(scale > 0, @"scale must be greater than zero");
        _iconSize.width = DEFAULT_ICON_SIZE.width * scale;
        _iconSize.height = DEFAULT_ICON_SIZE.height * scale;
        
        // arrows out of place now, they will be added again when required when resetting the tracking rects
        [self _hideArrows];
        
        NSPoint scrollPoint = [self scrollPercentage];
        
        // the full view will likely need repainting, this also recalculates the grid
        [self _resetViewLayout];
        
        [self setScrollPercentage:scrollPoint];
        
        // Schedule a reload so we always have the correct quality icons, but don't do it while scaling in response to a slider.
        // This will also scroll to the first selected icon; maintaining scroll position while scaling is too jerky.
        if (NO == _fvFlags.isRescaling) {
            _fvFlags.isRescaling = YES;
            // this is only sent in the default runloop mode, so it's not sent during event tracking
            [self performSelector:@selector(_rescaleComplete) withObject:nil afterDelay:0.0];
        }
        
        if (_fvFlags.updatingFromSlider == NO)
            [[_sliderWindow slider] setDoubleValue:log([self iconScale])];
    }
}

- (double)iconScale;
{
    return _iconSize.width / DEFAULT_ICON_SIZE.width;
}

- (void)setMaxIconScale:(double)scale { 
    _maxScale = scale; 
    [[_sliderWindow slider] setMaxValue:log(scale)];
    if ([self iconScale] > scale && scale > 0 && _fvFlags.displayMode != FVDisplayModeGrid)
        [self setIconScale:scale];
}

- (void)setMinIconScale:(double)scale { 
    _minScale = scale; 
    [[_sliderWindow slider] setMinValue:log(scale)];
    if ([self iconScale] < scale && scale > 0 && _fvFlags.displayMode != FVDisplayModeGrid)
        [self setIconScale:scale];
}

- (void)_registerForDraggedTypes
{
    if (_fvFlags.isEditable && _dataSource) {
        const SEL selectors[] = 
        { 
            @selector(fileView:insertURLs:atIndexes:forDrop:dropOperation:), 
            @selector(fileView:replaceURLAtIndex:withURL:forDrop:dropOperation:),
            @selector(fileView:moveURLsAtIndexes:toIndex:forDrop:dropOperation:),
            @selector(fileView:deleteURLsAtIndexes:) 
        };
        NSUInteger i, iMax = sizeof(selectors) / sizeof(SEL);
        for (i = 0; i < iMax; i++)
            FVAPIAssert1([_dataSource respondsToSelector:selectors[i]], @"datasource must implement %@", NSStringFromSelector(selectors[i]));

        [self registerForDraggedTypes:[NSArray arrayWithObjects:NSFilenamesPboardType, NSURLPboardType, FVWeblocFilePboardType, (NSString *)kUTTypeURL, (NSString *)kUTTypeUTF8PlainText, NSStringPboardType, nil]];
    } else {
        [self unregisterDraggedTypes];
    }
}

- (void)_setDisplayMode:(FVDisplayMode)mode {
    if (_fvFlags.displayMode != mode) {
        [self setDisplayMode:mode];
        [self _updateBinding:DISPLAYMODE_BINDING_NAME];
    }
}

- (void)setDisplayMode:(FVDisplayMode)mode {
    if (_fvFlags.displayMode != mode) {
        _fvFlags.displayMode = mode;
        
        // arrows out of place now, they will be added again when required when resetting the tracking rects
        [self _hideArrows];
        
        if (_sliderWindow) {
            if (_fvFlags.displayMode == FVDisplayModeGrid) {
                [[_sliderWindow slider] setDoubleValue:log([self iconScale])];
            } else {
                [_sliderWindow orderOut:nil];
                _sliderWindow = nil;
            }
        }
        
        NSPoint scrollPoint = [self scrollPercentage];
        
        // the full view will likely need repainting, this also recalculates the grid
        [self _resetViewLayout];
        
        [self setScrollPercentage:scrollPoint];
        
        [self _resetTrackingRectsAndToolTips];
    }
}

- (FVDisplayMode)displayMode {
    return _fvFlags.displayMode;
}

- (void)setDataSource:(id<FVFileViewDataSource>)obj;
{
    // I was asserting these conditions, but that crashes the IB simulator if you set a datasource in IB.  Setting datasource to nil in case of failure avoids other exceptions later (notably in FVViewController).
    BOOL failed = NO;
    if (obj && [obj respondsToSelector:@selector(numberOfURLsInFileView:)] == NO) {
        FVLog(@"*** ERROR *** datasource %@ must implement %@", obj, NSStringFromSelector(@selector(numberOfURLsInFileView:)));
        failed = YES;
    }
    if (obj && [obj respondsToSelector:@selector(fileView:URLAtIndex:)] == NO) {
        FVLog(@"*** ERROR *** datasource %@ must implement %@", obj, NSStringFromSelector(@selector(fileView:URLAtIndex:)));
        failed = YES;
    }
    if (failed) obj = nil;
    
    _dataSource = obj;
    
    [_operationQueue cancel];
    
    [self _cancelDownloads];

    _orderedSubtitles = [obj respondsToSelector:@selector(fileView:subtitleAtIndex:)] ? [[NSMutableArray alloc] init] : nil;
    
    // convenient time to do this, although the timer would also handle it
    [_iconCache removeAllObjects];
    [_zombieIconCache removeAllObjects];
    
    // not critical; just avoid blocking here...
    if ([_modificationLock tryLock]) {
        [_modificationSet removeAllObjects];
        [_modificationLock unlock];
    }
    
    // datasource may implement subtitles, which affects our drawing layout (padding height)
    [self reloadIcons];
}

- (BOOL)isEditable 
{ 
    return _fvFlags.isEditable;
}

- (void)setEditable:(BOOL)flag 
{
    if (_fvFlags.isEditable != flag) {
        _fvFlags.isEditable = flag;
        
        [self _registerForDraggedTypes];
    }
}

- (BOOL)allowsDownloading 
{
    return _downloads != NULL;
}

- (void)setAllowsDownloading:(BOOL)flag
{
    if (flag && _downloads == nil) {
        _downloads = [[NSMutableArray alloc] init];
    } else if (flag == NO && _downloads != nil) {
        [self _cancelDownloads];
        _downloads = nil;
    }
}

- (void)_setSelectionIndexes:(NSIndexSet *)indexSet {
    [self setSelectionIndexes:indexSet];
    [self _updateBinding:SELECTIONINDEXES_BINDING_NAME];
}

- (void)setSelectionIndexes:(NSIndexSet *)indexSet;
{
    FVAPIAssert(nil != indexSet, @"index set must not be nil");
    if (indexSet != _selectionIndexes) {
        _selectionIndexes = [[NSIndexSet alloc] initWithIndexSet:indexSet];
        
        [self _updateHighlightRects];
        
        NSAccessibilityPostNotification(NSAccessibilityUnignoredAncestor(self), NSAccessibilityFocusedUIElementChangedNotification);
        
        if (_fvFlags.controllingSharedPreviewer || _fvFlags.controllingQLPreviewPanel)
            [self _updatePreviewer];
    }
}

- (void)setIconURLs:(NSArray *)array
{
    if (_orderedURLs != array) {
        _orderedURLs = [[NSMutableArray alloc] initWithArray:array];
    }
}

#pragma mark Binding/datasource wrappers

- (FVIcon *)iconAtIndex:(NSUInteger)anIndex { 
    FVAPIAssert(anIndex < [_orderedIcons count], @"invalid icon index requested; likely missing a call to -reloadIcons");
    return [_orderedIcons objectAtIndex:anIndex]; 
}

- (NSString *)subtitleAtIndex:(NSUInteger)anIndex { 
    // _orderedSubtitles is nil if the datasource doesn't implement the optional method
    if (_orderedSubtitles) FVAPIAssert(anIndex < [_orderedSubtitles count], @"invalid subtitle index requested; likely missing a call to -reloadIcons");
    return [_orderedSubtitles objectAtIndex:anIndex]; 
}

- (NSArray *)iconsAtIndexes:(NSIndexSet *)indexes { 
    FVAPIAssert([indexes lastIndex] < [self numberOfIcons], @"invalid number of icons requested; likely missing a call to -reloadIcons");
    return [_orderedIcons objectsAtIndexes:indexes]; 
}

/*
 Wrap datasource/bindings and return [FVIcon missingFileURL] when the datasource or bound array 
 returns nil or NSNull, or else we end up with exceptions everywhere.
 */

- (NSURL *)URLAtIndex:(NSUInteger)anIndex {
    NSParameterAssert(anIndex < [self numberOfIcons]);
    NSURL *aURL = [_orderedURLs objectAtIndex:anIndex];
    if (__builtin_expect(nil == aURL || [NSNull null] == (id)aURL, 0))
        aURL = [FVIcon missingFileURL];
    return aURL;
}

- (NSUInteger)numberOfIcons { return [_orderedURLs count]; }

- (void)_getDisplayName:(NSString **)name label:(NSUInteger *)label isFile:(BOOL *)isFile forURL:(NSURL *)aURL;
{
    _FVURLInfo *info = [_infoTable objectForKey:aURL];
    if (nil == info) {
        info = [[_FVURLInfo alloc] initWithURL:aURL];
        [_infoTable setObject:info forKey:aURL];
    }
    if (name) *name = [info name];
    if (label) *label = [info label];
    if (isFile) *isFile = [info isFile];
}

- (FVIcon *)_cachedIconForURL:(NSURL *)aURL;
{
    NSParameterAssert([aURL isKindOfClass:[NSURL class]]);
    FVIcon *icon = [_iconCache objectForKey:aURL];
    
    // try zombie cache first
    if (nil == icon) {
        icon = [_zombieIconCache objectForKey:aURL];
        if (icon) {
            [_iconCache setObject:icon forKey:aURL];
            [_zombieIconCache removeObjectForKey:aURL];
        }
    }
    
    // still no icon, so make a new one and cache it
    if (nil == icon) {
        icon = [[FVIcon alloc] initWithURL:aURL];
        [_iconCache setObject:icon forKey:aURL];
    }
    return icon;
}

- (NSArray *)_selectedURLs
{
    NSMutableArray *array = [NSMutableArray array];
    NSUInteger idx = [_selectionIndexes firstIndex];
    while (NSNotFound != idx) {
        [array addObject:[self URLAtIndex:idx]];
        idx = [_selectionIndexes indexGreaterThanIndex:idx];
    }
    return array;
}

#pragma mark Binding support

- (void)bind:(NSString *)binding toObject:(id)observable withKeyPath:(NSString *)keyPath options:(NSDictionary *)options;
{
    if ([binding isEqualToString:CONTENT_BINDING_NAME]) {
     
        FVAPIAssert3(nil == _contentBinding, @"attempt to bind %@ to %@ when bound to %@", keyPath, observable, [_contentBinding objectForKey:NSObservedObjectKey]);
        
        // keep a record of the observervable object for unbinding; this is strictly for observation, not a manual binding
        _contentBinding = [[NSDictionary alloc] initWithObjectsAndKeys:observable, NSObservedObjectKey, [keyPath copy], NSObservedKeyPathKey, [options copy], NSOptionsKey, nil];
        [observable addObserver:self forKeyPath:keyPath options:0 context:&_FVFileViewContentObservationContext];
        [self observeValueForKeyPath:keyPath ofObject:observable change:nil context:&_FVFileViewContentObservationContext];
    }
    else {
        // ??? the IB inspector doesn't show values properly unless I call super for that case as well
        [super bind:binding toObject:observable withKeyPath:keyPath options:options];
    }
}

- (void)unbind:(NSString *)binding
{
    if ([binding isEqualToString:CONTENT_BINDING_NAME]) {
        FVAPIAssert2(nil != _contentBinding, @"%@: attempt to unbind %@ when unbound", self, binding);
        
#if !defined(MAC_OS_X_VERSION_10_7) || MAC_OS_X_VERSION_MIN_REQUIRED < MAC_OS_X_VERSION_10_7
        if (![NSObject instancesRespondToSelector:@selector(removeObserver:forKeyPath:context:)])
            [[_contentBinding objectForKey:NSObservedObjectKey] removeObserver:self forKeyPath:[_contentBinding objectForKey:NSObservedKeyPathKey]];
        else
#endif
        [[_contentBinding objectForKey:NSObservedObjectKey] removeObserver:self forKeyPath:[_contentBinding objectForKey:NSObservedKeyPathKey] context:&_FVFileViewContentObservationContext];
        _contentBinding = nil;
        
        [self setIconURLs:nil];
        [self reloadIcons];
        [self setSelectionIndexes:[NSIndexSet indexSet]];
    }
    else {
        [super unbind:binding];
        [self reloadIcons];
    }
}

- (NSDictionary *)infoForBinding:(NSString *)binding;
{
    return [binding isEqualToString:CONTENT_BINDING_NAME] ? _contentBinding : [super infoForBinding:binding];
}

- (Class)valueClassForBinding:(NSString *)binding
{
    if ([binding isEqualToString:CONTENT_BINDING_NAME])
        return [NSArray class];
    else if ([binding isEqualToString:SELECTIONINDEXES_BINDING_NAME])
        return [NSIndexSet class];
    else if ([binding isEqualToString:ICONSCALE_BINDING_NAME] || [binding isEqualToString:MINICONSCALE_BINDING_NAME] || [binding isEqualToString:MAXICONSCALE_BINDING_NAME] || [binding isEqualToString:DISPLAYMODE_BINDING_NAME] || [binding isEqualToString:EDITABLE_BINDING_NAME] || [binding isEqualToString:ALLOWSDOWNLOADING_BINDING_NAME])
        return [NSNumber class];
    else if ([binding isEqualToString:BACKGROUNDCOLOR_BINDING_NAME] || [binding isEqualToString:TEXTCOLOR_BINDING_NAME] || [binding isEqualToString:SUBTITLECOLOR_BINDING_NAME])
        return [NSColor class];
    else if ([binding isEqualToString:FONT_BINDING_NAME] || [binding isEqualToString:SUBTITLEFONT_BINDING_NAME])
        return [NSFont class];
    else
        return [super valueClassForBinding:binding];
}

- (void)observeValueForKeyPath:(NSString *)keyPath ofObject:(id)object change:(NSDictionary *)change context:(void *)context
{    
    if (context == &_FVFileViewContentObservationContext) {
        NSParameterAssert([keyPath isEqualToString:[_contentBinding objectForKey:NSObservedKeyPathKey]]);
        NSParameterAssert(object == [_contentBinding objectForKey:NSObservedObjectKey]);
        
        id observedArray = [[_contentBinding objectForKey:NSObservedObjectKey] valueForKeyPath:[_contentBinding objectForKey:NSObservedKeyPathKey]];
        if (NSIsControllerMarker(observedArray) == NO) {
            NSDictionary *options = [_contentBinding objectForKey:NSOptionsKey];
            NSValueTransformer *transformer = [options objectForKey:NSValueTransformerBindingOption];
            if (transformer == nil) {
                NSString *transformerName = [options objectForKey:NSValueTransformerNameBindingOption];
                if (transformerName)
                    transformer = [NSValueTransformer valueTransformerForName:transformerName];
            }
            if (transformer)
                observedArray = [transformer transformedValue:observedArray];
            
            [self setIconURLs:observedArray];
            [self reloadIcons];
        }
        else {
            NSDictionary *options = [_contentBinding objectForKey:NSOptionsKey];
            if (observedArray == NSMultipleValuesMarker)
                observedArray = [options objectForKey:NSMultipleValuesPlaceholderBindingOption];
            else if (observedArray == NSNoSelectionMarker)
                observedArray = [options objectForKey:NSNoSelectionPlaceholderBindingOption];
            else if (observedArray == NSNotApplicableMarker)
                observedArray = [options objectForKey:NSNotApplicablePlaceholderBindingOption];
            if (observedArray) {
                if ([observedArray isEqual:[NSNull null]])
                    observedArray = nil;
                [self setIconURLs:observedArray];
                [self reloadIcons];
            }
        }
    }
    else {
        // not our context, so use super's implementation; documentation is totally wrong on this
        // http://lists.apple.com/archives/cocoa-dev/2008/Oct/msg01096.html
        [super observeValueForKeyPath:keyPath ofObject:object change:change context:context];
    }
}

- (void)_updateBinding:(NSString *)binding {
    NSDictionary *info = [self infoForBinding:binding];
    if (info) {
        id value = [self valueForKey:binding];
        id observable = [info objectForKey:NSObservedObjectKey];
        NSString *keyPath = [info objectForKey:NSObservedKeyPathKey];
        NSDictionary *options = [info objectForKey:NSOptionsKey];
        NSValueTransformer *transformer = [options objectForKey:NSValueTransformerBindingOption];
        if (transformer == nil || [transformer isEqual:[NSNull null]]) {
            NSString *transformerName = [options objectForKey:NSValueTransformerNameBindingOption];
            if (transformerName && [transformer isEqual:[NSNull null]] == NO)
                transformer = [NSValueTransformer valueTransformerForName:transformerName];
        }
        if (transformer && [transformer isEqual:[NSNull null]] == NO)
            value = [transformer reverseTransformedValue:value];
        
        [observable setValue:value forKeyPath:keyPath];
    }
}

#pragma mark View and Window notifications

- (void)_handleSuperviewDidResize:(NSNotification *)notification {
    NSScrollView *scrollView = [self enclosingScrollView];
    NSView *sender = [notification object];
    if (scrollView && sender == [self superview]) {
        [self _recalculateGridSize];
        [_backgroundView setFrame:[[scrollView contentView] frame]];
    }
    else if (scrollView == nil && sender == self) {
        [self _recalculateGridSize];
    }
}

- (void)viewWillMoveToSuperview:(NSView *)newSuperview
{
    [super viewWillMoveToSuperview:newSuperview];
    
    // mmalc's example unbinds here for a nil superview, but that causes problems if you remove the view and add it back in later (and also can cause crashes as a side effect, if we're not careful with the datasource)
    if (nil == newSuperview) {
        for (NSString *binding in [self exposedBindings]) {
            if (nil != [self infoForBinding:binding])
                [self unbind:binding];
        }
        
        if ([[_sliderWindow parentWindow] isEqual:[self window]]) {
            [_sliderWindow orderOut:nil];
        }
        
        [_operationQueue cancel];
        
        [[NSNotificationCenter defaultCenter] removeObserver:self name:FVPreviewerWillCloseNotification object:nil];
    }
    
    if (nil == [self superview])
        [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(handlePreviewerWillClose:) name:FVPreviewerWillCloseNotification object:nil];
    else
        [[NSNotificationCenter defaultCenter] removeObserver:self name:NSViewFrameDidChangeNotification object:nil];

    if ([_backgroundView superview] != self && [self superview] != newSuperview) {
        [_backgroundView setFrame:[self bounds]];
        [self addSubview:_backgroundView positioned:NSWindowBelow relativeTo:nil];
    }
    
}

- (void)viewDidMoveToSuperview {
    [super viewDidMoveToSuperview];
    
    NSView *superview = [self superview];
    
    // this can be send in a dealloc when the view hierarchy is decomposed
    if (superview) {
        NSScrollView *scrollView = [self enclosingScrollView];
        NSView *observedView = scrollView ? superview : self;
        
        [self _recalculateGridSize];
        
        [[self window] invalidateCursorRectsForView:self];
        if ([self window] && [[self window] isKeyWindow] == NO)
            [self resetCursorRects];
        
        if (scrollView && [_backgroundView superview] != scrollView) {
            [_backgroundView setFrame:[[scrollView contentView] frame]];
            [scrollView addSubview:_backgroundView positioned:NSWindowBelow relativeTo:[scrollView contentView]];
        }
        
        [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(_handleSuperviewDidResize:) name:NSViewFrameDidChangeNotification object:observedView];
    }
}

- (void)viewWillMoveToWindow:(NSWindow *)newWindow {
    NSWindow *window = [self window];
    if (newWindow == nil && [[_sliderWindow parentWindow] isEqual:window]) {
        [_sliderWindow orderOut:nil];
    }
    [super viewWillMoveToWindow:newWindow];
}

#pragma mark Layout

- (CGFloat)_columnWidth { return _iconSize.width + _padding.width; }

- (CGFloat)_rowHeight { return _iconSize.height + _padding.height; }

// overall borders around the view
- (CGFloat)_leftMargin { return floor( _padding.width / 2 ) + DEFAULT_MARGIN.width; }

- (CGFloat)_rightMargin { return ceil( _padding.width / 2 ) + DEFAULT_MARGIN.width; }

- (CGFloat)_topMargin { return DEFAULT_MARGIN.height; }

- (CGFloat)_bottomMargin { return _padding.height; }

- (CGFloat)_textHeight;
{
    CGFloat textHeight = [_titleCell cellSize].height;
    if ([_dataSource respondsToSelector:@selector(fileView:subtitleAtIndex:)])
        textHeight += [_subtitleCell cellSize].height;
    return textHeight;
}

- (NSSize)_paddingForScale:(CGFloat)scale;
{
    NSSize size = DEFAULT_PADDING;
    // ??? magic number here... using a fixed padding looked funny at some sizes, so this is now adjustable
    CGFloat extraPadding = round( PADDING_STRETCH * scale );
    size.width += extraPadding;
    size.height += extraPadding + [self _textHeight];
    return size;
}

// This is the square rect the icon is drawn in.  It doesn't include padding, so rects aren't contiguous.
// Caller is responsible for any centering before drawing.
- (NSRect)_rectOfIconInRow:(NSUInteger)row column:(NSUInteger)column;
{
    NSRect rect = [self bounds];
    rect.origin.x += [self _leftMargin] + [self _columnWidth] * column;
    rect.origin.y += [self _topMargin] + [self _rowHeight] * row;
    rect.size = _iconSize;
    return rect;
}

- (NSRect)_rectOfIconAtIndex:(NSUInteger)anIndex;
{
    NSUInteger r, c;
    if ([self _getGridRow:&r column:&c ofIndex:anIndex])
        return [self _rectOfIconInRow:r column:c];
    return NSZeroRect;
}

- (NSRect)_rectOfTextForIconRect:(NSRect)iconRect;
{
    // add a couple of points between the icon and text, which is useful if we're drawing a Finder label
    // don't draw all the way into the padding vertically, so we don't draw over the selection highlight of the next icon
    NSRect textRect = NSMakeRect(NSMinX(iconRect), NSMaxY(iconRect) + TEXT_OFFSET, NSWidth(iconRect), [self _textHeight]);
    // allow the text rect to extend outside the grid cell
    return NSInsetRect(textRect, -_padding.width / 3.0, 0.0);
}

- (void)_setNeedsDisplayForIconInRow:(NSUInteger)row column:(NSUInteger)column {
    NSRect dirtyRect = [self _rectOfIconInRow:row column:column];
    // extend the icon rect to account for shadow in case text is narrower than the icon
    // extend downward to account for the text area
    dirtyRect = NSUnionRect(NSInsetRect(dirtyRect, -ceil(2.0 * [self iconScale]), -ceil([self iconScale])), [self _rectOfTextForIconRect:dirtyRect]);
    [_contentView setNeedsDisplayInRect:dirtyRect];
}

#pragma mark Drawing layout

- (void)_getIconSize:(NSSize *)iconSize padding:(NSSize *)padding fittingContentWidth:(CGFloat)width {
    // calculate the column width, inverting the calculation of the frame width
    // make sure fractional widths won't bring back scrollers
    CGFloat colWidth = ( floor(width) - 2 * DEFAULT_MARGIN.width ) / _numberOfColumns;
    // guess the iconScale, ignoring the rounding of the variable padding as that can't be inverted
    CGFloat iconScale = fmax( MIN_AUTO_ICON_SCALE, ( colWidth - DEFAULT_PADDING.width ) / ( DEFAULT_ICON_SIZE.width + PADDING_STRETCH ));
    *padding = [self _paddingForScale:iconScale];
    // recalculate exactly based on this padding
    iconScale = fmax( MIN_AUTO_ICON_SCALE, floor( colWidth - padding->width ) / DEFAULT_ICON_SIZE.width );
    *iconSize = NSMakeSize(iconScale * DEFAULT_ICON_SIZE.width, iconScale * DEFAULT_ICON_SIZE.height);
}

- (void)_getIconSize:(NSSize *)iconSize padding:(NSSize *)padding fittingContentHeight:(CGFloat)height {
    // calculate the row height, inverting the calculation of the frame height
    // make sure fractional heights won't bring back scrollers
    CGFloat rowHeight = ( floor(height) - DEFAULT_MARGIN.height ) / _numberOfRows;
    // guess the iconScale, ignoring the rounding of the variable padding as that can't be inverted
    CGFloat iconScale = fmax( MIN_AUTO_ICON_SCALE, ( rowHeight - DEFAULT_PADDING.height - [self _textHeight] ) / ( DEFAULT_ICON_SIZE.height + PADDING_STRETCH ) );
    *padding = [self _paddingForScale:iconScale];
    // recalculate exactly based on this padding
    iconScale = fmax( MIN_AUTO_ICON_SCALE, floor( rowHeight - padding->height ) / DEFAULT_ICON_SIZE.height );
    *iconSize = NSMakeSize(iconScale * DEFAULT_ICON_SIZE.width, iconScale * DEFAULT_ICON_SIZE.height);
}

- (void)_getColumns:(NSUInteger *)numberOfColumns rows:(NSUInteger *)numberOfRows fittingContentWidth:(CGFloat)width {
    *numberOfColumns = MAX( 1,  MIN( (NSInteger)[self numberOfIcons], (NSInteger)floor( ( width - 2 * DEFAULT_MARGIN.width ) / [self _columnWidth] ) ) );
    *numberOfRows = ( [self numberOfIcons]  + *numberOfColumns - 1 ) / *numberOfColumns;
}

static CGFloat _scrollerWidthForScroller(NSScroller *scroller) {
    if ([scroller respondsToSelector:@selector(scrollerStyle)] && [scroller scrollerStyle] == NSScrollerStyleOverlay)
        return 0.0;
    return [[scroller class] scrollerWidthForControlSize:[scroller controlSize]];
}

static NSSize _contentSizeForScrollViewHavingVerticalScroller(NSScrollView *scrollView, CGFloat minWidth, BOOL hasVerticalScroller) {
    // NSScrollView does not have a method to get the content size for arbitrary controlSize, so we substract the scroller widths ourselves
    NSSize contentSize = [[scrollView class] contentSizeForFrameSize:[scrollView frame].size hasHorizontalScroller:NO hasVerticalScroller:NO borderType:[scrollView borderType]];
    if (hasVerticalScroller)
        contentSize.width -= _scrollerWidthForScroller([scrollView verticalScroller]);
    // if the icons reach the minimum size, we should have a horizontal scroller if it's available
    if ([scrollView hasHorizontalScroller] && contentSize.width < minWidth)
        contentSize.height -= _scrollerWidthForScroller([scrollView horizontalScroller]);
    return contentSize;
}

static NSSize _contentSizeForScrollViewHavingHorizontalScroller(NSScrollView *scrollView, CGFloat minHeight, BOOL hasHorizontalScroller) {
    // NSScrollView does not have a method to get the content size for arbitrary controlSize, so we substract the scroller widths ourselves
    NSSize contentSize = [[scrollView class] contentSizeForFrameSize:[scrollView frame].size hasHorizontalScroller:NO hasVerticalScroller:NO borderType:[scrollView borderType]];
    if (hasHorizontalScroller)
        contentSize.height -= _scrollerWidthForScroller([scrollView horizontalScroller]);
    // if the icons reach the minimum size, we should have a vertical scroller if it's available
    if ([scrollView hasVerticalScroller] && contentSize.height < minHeight)
        contentSize.width -= _scrollerWidthForScroller([scrollView verticalScroller]);
    return contentSize;
}

- (void)_recalculateGridSize
{
    NSScrollView *scrollView = [self enclosingScrollView];
    NSSize contentSize = scrollView ? [scrollView contentSize] : [self bounds].size;
    BOOL autoHidesScrollers = NO;
    if ([scrollView respondsToSelector:@selector(scrollerStyle)] == NO || [scrollView scrollerStyle] == NSScrollerStyleLegacy)
        autoHidesScrollers = [scrollView autohidesScrollers];
    
    if (_fvFlags.displayMode == FVDisplayModeColumn) {
        
        _numberOfColumns = 1;
        _numberOfRows = [self numberOfIcons];
        
        NSSize iconSize = _iconSize;
        NSSize padding = _padding;
        
        // if we have an auto-hiding vertical scroller, we may or may not have scroll bars, which affects the effective width
        if (autoHidesScrollers && [scrollView hasVerticalScroller]) {
            // the frame width for the MIN_AUTO_SCALE
            CGFloat minWidth = ceil( [self _paddingForScale:MIN_AUTO_ICON_SCALE].width + MIN_AUTO_ICON_SCALE * DEFAULT_ICON_SIZE.width + 2 * DEFAULT_MARGIN.width );
            
            // first assume we need a vertical scroller...
            contentSize = _contentSizeForScrollViewHavingVerticalScroller(scrollView, minWidth, YES);
            [self _getIconSize:&iconSize padding:&padding fittingContentWidth:contentSize.width];
            
            if (contentSize.height > ceil( (iconSize.height + padding.height) * _numberOfRows + DEFAULT_MARGIN.height )) {
                // we have sufficient height to fit all icons, so recalculate without vertical scroller
                contentSize = _contentSizeForScrollViewHavingVerticalScroller(scrollView, minWidth, NO);
                [self _getIconSize:&iconSize padding:&padding fittingContentWidth:contentSize.width];
                
                if (_numberOfRows > 0 && contentSize.height < ceil( (iconSize.height + padding.height) * _numberOfRows + DEFAULT_MARGIN.height )) {
                    // the height with this wider icons becomes too much, so we now recalculate by fitting the height, still without vertical scroller
                    // this should come out in between the previous two calculations
                    [self _getIconSize:&iconSize padding:&padding fittingContentHeight:contentSize.height];
                }
            }
            
        } else {
        
            [self _getIconSize:&iconSize padding:&padding fittingContentWidth:contentSize.width];
            
        }
        
        if (NSEqualSizes(iconSize, _iconSize) == NO) {
            [self willChangeValueForKey:@"iconScale"];
            _iconSize = iconSize;
            [self didChangeValueForKey:@"iconScale"];
        }
        
        _padding = padding;
        
    } else if (_fvFlags.displayMode == FVDisplayModeRow) {
        
        _numberOfColumns = [self numberOfIcons];
        _numberOfRows = 1;
        
        NSSize iconSize = _iconSize;
        NSSize padding = _padding;
        
        // if we have an auto-hiding horizontal scroller, we may or may not have scroll bars, which affects the effective height
        if (autoHidesScrollers && [scrollView hasHorizontalScroller]) {
            // the frame height for the MIN_AUTO_SCALE
            CGFloat minHeight = ceil( [self _paddingForScale:MIN_AUTO_ICON_SCALE].height + MIN_AUTO_ICON_SCALE * DEFAULT_ICON_SIZE.height + DEFAULT_MARGIN.height );
            
            // first assume we need a horizontal scroller...
            contentSize = _contentSizeForScrollViewHavingHorizontalScroller(scrollView, minHeight, YES);
            [self _getIconSize:&iconSize padding:&padding fittingContentHeight:contentSize.height];
            
            if (contentSize.width > ceil( (iconSize.width + padding.width) * _numberOfColumns + 2 * DEFAULT_MARGIN.width )) {
                // we have sufficient width to fit all icons, so recalculate without horizontal scroller
                contentSize = _contentSizeForScrollViewHavingHorizontalScroller(scrollView, minHeight, NO);
                [self _getIconSize:&iconSize padding:&padding fittingContentHeight:contentSize.height];
                
                if (_numberOfColumns > 0 && contentSize.width < ceil( (iconSize.width + padding.width) * _numberOfColumns + 2 * DEFAULT_MARGIN.width )) {
                    // the width with this wider icons becomes too much, so we now recalculate by fitting the width, still without horizontal scroller
                    // this should come out in between the previous two calculations
                    [self _getIconSize:&iconSize padding:&padding fittingContentWidth:contentSize.width];
                }
            }
            
        } else {
        
            [self _getIconSize:&iconSize padding:&padding fittingContentHeight:contentSize.height];
            
        }
        
        if (NSEqualSizes(iconSize, _iconSize) == NO) {
            [self willChangeValueForKey:@"iconScale"];
            _iconSize = iconSize;
            [self didChangeValueForKey:@"iconScale"];
        }
        
        _padding = padding;
        
    } else {
        
        NSUInteger numberOfColumns = _numberOfColumns;
        NSUInteger numberOfRows = _numberOfRows;
        
        _padding = [self _paddingForScale:[self iconScale]];
        
        // if we have an auto-hiding vertical scroller, we may or may not have scroll bars, which affects the effective width
        if (autoHidesScrollers && [scrollView hasVerticalScroller]) {
            // the frame width for a single column
            CGFloat minWidth = ceil( [self _columnWidth] + 2 * DEFAULT_MARGIN.width );
            
            // first assume we don't need a vertical scroller...
            contentSize = _contentSizeForScrollViewHavingVerticalScroller(scrollView, minWidth, NO);
            [self _getColumns:&numberOfColumns rows:&numberOfRows fittingContentWidth:contentSize.width];
            
            if (contentSize.height < ceil( [self _rowHeight] * numberOfRows + DEFAULT_MARGIN.height )) {
                // we have insufficient height to fit all icons, so recalculate with vertical scroller
                contentSize = _contentSizeForScrollViewHavingVerticalScroller(scrollView, minWidth, YES);
                [self _getColumns:&numberOfColumns rows:&numberOfRows fittingContentWidth:contentSize.width];
            }
            
        } else {
            
            [self _getColumns:&numberOfColumns rows:&numberOfRows fittingContentWidth:contentSize.width];
            
        }
        
        _numberOfColumns = numberOfColumns;
        _numberOfRows = numberOfRows;
    }
    
    if (scrollView) {
        NSRect frame = NSZeroRect;
        frame.size.width = fmax(contentSize.width, ceil( [self _columnWidth] * _numberOfColumns + 2 * DEFAULT_MARGIN.width ));
        frame.size.height = fmax(contentSize.height, ceil( [self _rowHeight] * _numberOfRows + DEFAULT_MARGIN.height ));
        if (NSEqualRects([self frame], frame) == NO) {
            [super setFrame:frame];
            [scrollView reflectScrolledClipView:[scrollView contentView]];
            contentSize = [scrollView contentSize];
            // make sure the scrollView did not hide a scroller unexpectedly and we get too small
            if (contentSize.width > NSWidth(frame) || contentSize.height > NSHeight(frame)) {
                if (contentSize.width > NSWidth(frame))
                    frame.size.width = contentSize.width;
                if (contentSize.height > NSHeight(frame))
                    frame.size.height = contentSize.height;
                [super setFrame:frame];
            }
        }
        
    }
    
    [self _updateHighlightRects];
}

- (NSUInteger)_indexForGridRow:(NSUInteger)rowIndex column:(NSUInteger)colIndex;
{
    // nc * (r-1) + c
    // assumes all slots are filled, so check numberOfIcons before returning a value
    NSUInteger fileIndex = rowIndex * [self numberOfColumns] + colIndex;
    return fileIndex >= [self numberOfIcons] ? NSNotFound : fileIndex;
}

- (BOOL)_getGridRow:(NSUInteger *)rowIndex column:(NSUInteger *)colIndex ofIndex:(NSUInteger)anIndex;
{
    if (anIndex >= [self numberOfIcons])
        return NO;
    
    NSUInteger cMax = [self numberOfColumns], rMax = [self numberOfRows];
    
    if (0 == cMax || 0 == rMax)
        return NO;
    
    NSUInteger r = anIndex / cMax;
    NSUInteger c = anIndex - r * cMax;
    
    if (r < rMax) {
        if (NULL != rowIndex)
            *rowIndex = r;
        if (NULL != colIndex)
            *colIndex = c;
        return YES;
    }
    return NO;
}

// This returns NO when the drop operation is NULL and the point is in between rows/column
- (BOOL)_getGridRow:(NSUInteger *)rowIndex column:(NSUInteger *)colIndex dropOperation:(FVDropOperation *)dropOp atPoint:(NSPoint)point;
{
    // column width is padding + icon width
    // row height is padding + icon width
    NSInteger idx, nc = [self numberOfColumns], nr = [self numberOfRows];
    CGFloat columnWidth = [self _columnWidth];
    CGFloat rowHeight = [self _rowHeight];
    CGFloat start;
    BOOL isColumn = (_fvFlags.displayMode == FVDisplayModeColumn);
    // with a drop operation, drop between rows in column mode, and between columns otherwise
    
    if (nc == 0 || nr == 0)
        return NO;
    
    start = [self _leftMargin];
    
    if (point.x <= start) {
        if (dropOp == NULL || isColumn)
            return NO;
        if (colIndex)
            *colIndex = 0;
        *dropOp = FVDropBefore;
    } else {
        
        for (idx = 0; idx < nc; idx++, start += columnWidth) {
            if (point.x < (start + _iconSize.width)) {
                if (colIndex)
                    *colIndex = idx;
                if (dropOp && isColumn == NO)
                    *dropOp = FVDropOn;
                break;
            } else if (point.x <= (start + columnWidth)) {
                if (dropOp == NULL || isColumn)
                    return NO;
                if (colIndex)
                    *colIndex = idx;
                *dropOp = FVDropAfter;
                break;
            }
        }
        
        if (idx == nc)
            return NO;
    }
    
    start = [self _topMargin];
    
    if (point.y <= start) {
        if (dropOp == NULL || isColumn == NO)
            return NO;
        if (rowIndex)
            *rowIndex = 0;
        *dropOp = FVDropBefore;
    } else {
        
        for (idx = 0; idx < nr; idx++, start += rowHeight) {
            
            if (point.y < (start + _iconSize.height)) {
                if (rowIndex)
                    *rowIndex = idx;
                if (dropOp && isColumn)
                    *dropOp = FVDropOn;
                break;
            } else if (point.y <= (start + rowHeight)) {
                if (dropOp == NULL || isColumn == NO)
                    return NO;
                if (rowIndex)
                    *rowIndex = idx;
                *dropOp = FVDropAfter;
                break;
            }
        }
        
        if (idx == nr)
            return NO;
    }
    
    return YES;
}

// This is only used for hit testing in the icons, so we should ignore padding
- (BOOL)_getGridRow:(NSUInteger *)rowIndex column:(NSUInteger *)colIndex atPoint:(NSPoint)point;
{
    return [self _getGridRow:rowIndex column:colIndex dropOperation:NULL atPoint:point];
}

- (NSUInteger)_indexAtPoint:(NSPoint)point dropOperation:(FVDropOperation *)dropOp;
{
    NSUInteger r, c;
    if ([self _getGridRow:&r column:&c dropOperation:dropOp atPoint:point])
        return [self _indexForGridRow:r column:c];
    else
        return NSNotFound;
}

- (NSUInteger)_indexAtPoint:(NSPoint)point
{
    return [self _indexAtPoint:point dropOperation:NULL];
}

#pragma mark Slider

- (void)_sliderAction:(id)sender {
    if (_fvFlags.displayMode == FVDisplayModeGrid) {
        _fvFlags.updatingFromSlider = YES;
        [self _setIconScale:exp([sender doubleValue])];
        _fvFlags.updatingFromSlider = NO;
    }
}

- (FVSliderWindow *)_sliderWindow {
    if (_sliderWindow == nil && _fvFlags.displayMode == FVDisplayModeGrid) {
        _sliderWindow = [[FVSliderWindow alloc] init];
        FVSlider *slider = [_sliderWindow slider];
        [slider setMaxValue:log(_maxScale)];
        [slider setMinValue:log(_minScale)];
        [slider setDoubleValue:log([self iconScale])];
        [slider setAction:@selector(_sliderAction:)];
        [slider setTarget:self];
    }
    return _sliderWindow;
}

#define MIN_SLIDER_WIDTH     ((CGFloat) 50.0)
#define MAX_SLIDER_WIDTH     ((CGFloat) 200.0)
#define SLIDER_HEIGHT        ((CGFloat) 15.0)
#define TOP_SLIDER_OFFSET    ((CGFloat) 1.0)
#define BOTTOM_SLIDER_OFFSET ((CGFloat) 19.0)

- (NSRect)_topSliderRect
{
    NSRect r = [self visibleRect];
    CGFloat w = fmax( MIN_SLIDER_WIDTH, fmin( MAX_SLIDER_WIDTH, ceil( 0.4 * NSWidth(r) ) ) );
    r.origin.x = floor(NSMidX(r) - 0.5 * w);
    r.origin.y += TOP_SLIDER_OFFSET;
    r.size.width = w;
    r.size.height = SLIDER_HEIGHT;
    return r;
}

- (NSRect)_bottomSliderRect
{
    NSRect r = [self visibleRect];
    CGFloat w = fmax( MIN_SLIDER_WIDTH, fmin( MAX_SLIDER_WIDTH, ceil( 0.4 * NSWidth(r) ) ) );
    r.origin.x = floor(NSMidX(r) - 0.5 * w);
    r.origin.y += NSHeight(r) - BOTTOM_SLIDER_OFFSET;
    r.size.width = w;
    r.size.height = SLIDER_HEIGHT;
    return r;
}

#pragma mark Layout and content updating

- (void)_removeAllTrackingRects
{
    if (_trackingAreas) {
        for (NSTrackingArea *area in _trackingAreas)
            [self removeTrackingArea:area];
        [_trackingAreas removeAllObjects];
    }
    if (_topSliderArea) {
        [self removeTrackingArea:_topSliderArea];
        _topSliderArea = nil;
    }
    if (_bottomSliderArea) {
        [self removeTrackingArea:_bottomSliderArea];
        _bottomSliderArea = nil;
    }
}

// We assume that all existing tracking rects and tooltips have been removed prior to invoking this method, so don't call it directly.  Use -[NSWindow invalidateCursorRectsForView:] instead.
- (void)_resetTrackingRectsAndToolTips
{    
    // no guarantee that we have a window, in which case these will all be wrong
    if (nil != [self window]) {
        NSRect visibleRect = [self visibleRect];
        NSUInteger r, rMin = 0, rMax = [self numberOfRows];
        NSUInteger c, cMin = 0, cMax = [self numberOfColumns];
        NSUInteger i, iMin = 0, iMax = [self numberOfIcons];
        NSPoint mouseLoc = [self convertPoint:[[self window] mouseLocationOutsideOfEventStream] fromView:nil];
        NSUInteger mouseIndex = NSNotFound;
        NSTrackingAreaOptions options = NSTrackingMouseEnteredAndExited | NSTrackingActiveInActiveApp;
        
        for (r = rMin, i = iMin; r < rMax; r++) 
        {
            for (c = cMin; c < cMax && i < iMax; c++, i++) 
            {
                NSRect iconRect = [self _rectOfIconInRow:r column:c];
                NSRect rect = NSIntersectionRect(visibleRect, iconRect);
                
                if (NSIsEmptyRect(rect) == NO) {
                    // Finder doesn't show buttons unless it's the front app.  If Finder is the front app, it shows them for any window, regardless of main/key state, so we'll do the same.
                    NSTrackingArea *area = [[NSTrackingArea alloc] initWithRect:rect options:options owner:self userInfo:nil];
                    [self addTrackingArea:area];
                    [_trackingAreas addObject:area];
                    
                    // don't pass the URL as owner, as it's not retained; use the delegate method instead
                    [self addToolTipRect:rect owner:self userData:(void *)i];
                }
                
                rect = NSIntersectionRect(visibleRect, [self _rectOfTextForIconRect:iconRect]);
                
                if (NSIsEmptyRect(rect) == NO) {
                    [self addToolTipRect:rect owner:self userData:(void *)(i + iMax)];
                }
            }
        }    
        
        FVIcon *anIcon = mouseIndex == NSNotFound ? nil : [self iconAtIndex:mouseIndex];
        if ([anIcon pageCount] > 1)
            [self _showArrowsForIconAtIndex:mouseIndex];
        else
            [self _hideArrows];
        
        if (_fvFlags.displayMode == FVDisplayModeGrid) {
            NSRect sliderRect = NSIntersectionRect([self _topSliderRect], visibleRect);
            _topSliderArea = [[NSTrackingArea alloc] initWithRect:sliderRect options:options owner:self userInfo:nil];
            [self addTrackingArea:_topSliderArea];
            sliderRect = NSIntersectionRect([self _bottomSliderRect], visibleRect);
            if ([self mouse:mouseLoc inRect:sliderRect])
                options |= NSTrackingAssumeInside;
            else
                options &= ~NSTrackingAssumeInside;
            _bottomSliderArea = [[NSTrackingArea alloc] initWithRect:sliderRect options:options owner:self userInfo:nil];
            [self addTrackingArea:_bottomSliderArea];
        }
    }
}

// Here again, use -[NSWindow invalidateCursorRectsForView:] instead of calling this directly.
- (void)_discardTrackingRectsAndToolTips
{
    [self _removeAllTrackingRects];
    [self removeAllToolTips];   
}

/*  
   10.4 docs say "You need never invoke this method directly; it's invoked automatically before the receiver's cursor rectangles are reestablished using resetCursorRects."
   10.5 docs say "You need never invoke this method directly; neither is it typically invoked during the invalidation of cursor rectangles. [...] This method is invoked just before the receiver is removed from a window and when the receiver is deallocated."
 
   This is a pretty radical change that makes -discardCursorRects sound pretty useless.  Maybe that explains why cursor rects have always sucked in Apple's apps and views?  Anyway, I'm explicitly discarding before resetting, just to be safe.  I'm also telling the window to invalidate cursor rects for this view explicitly whenever the grid changes due to number of icons or resize.  Even though I don't use cursor rects right now, this is a convenient funnel point for tracking rect handling.
 
   It is important to note that discardCursorRects /has/ to be safe during dealloc (hence the _trackingAreas is explicitly set to NULL).
 
 */
- (void)discardCursorRects
{
    [super discardCursorRects];
    [self _discardTrackingRectsAndToolTips];
}

// automatically invoked as needed after -[NSWindow invalidateCursorRectsForView:]
- (void)resetCursorRects
{
    [super resetCursorRects];
    [self _discardTrackingRectsAndToolTips];
    [self _resetTrackingRectsAndToolTips];
}

- (void)updateTrackingAreas
{
    [super updateTrackingAreas];
    [self _discardTrackingRectsAndToolTips];
    [self _resetTrackingRectsAndToolTips];
}

- (NSRect)_rectOfProgressIndicatorForIconAtIndex:(NSUInteger)anIndex;
{
    NSRect frame = [self _rectOfIconAtIndex:anIndex];
    if (NSEqualRects(frame, NSZeroRect) == NO) {
        NSPoint center = NSMakePoint(NSMidX(frame), NSMidY(frame));
        
        CGFloat size = NSHeight(frame) / 2;
        frame.size.height = size;
        frame.size.width = size;
        frame.origin.x = center.x - NSWidth(frame) / 2;
        frame.origin.y = center.y - NSHeight(frame) / 2;
    }
    return frame;
}

- (void)_updateProgressIndicatorFrames;
{
    if ([_progressIndicators count]) {
        [_progressIndicators enumerateKeysAndObjectsUsingBlock:^(NSURL *url, FVProgressIndicator *progressIndicator, BOOL *stop){
            [progressIndicator setFrame:[self _rectOfProgressIndicatorForIconAtIndex:[progressIndicator indexInView]]];
        }];
    }
}

- (void)_updateProgressIndicatorIndexes;
{
    if ([_progressIndicators count]) {
        [[_progressIndicators copy] enumerateKeysAndObjectsUsingBlock:^(NSURL *url, FVProgressIndicator *progressIndicator, BOOL *stop){
            NSUInteger anIndex = [progressIndicator indexInView];
            if ([_orderedURLs containsObject:url] == NO) {
                [self removeProgressIndicatorForURL:url atIndex:anIndex];
            } else {
                NSUInteger movedIndex = [progressIndicator movedIndexInView];
                if (movedIndex != NSNotFound && movedIndex < [self numberOfIcons] && [[self URLAtIndex:movedIndex] isEqual:url])
                    [progressIndicator setIndexInView:movedIndex];
                else if (anIndex >= [self numberOfIcons] || [[self URLAtIndex:anIndex] isEqual:url] == NO)
                    [progressIndicator setIndexInView:[_orderedURLs indexOfObject:url]];
                // frame will be updated from _resetViewLayout
            }
        }];
    }
}

- (void)_updateDownloadIndexes;
{
    if ([_downloads count]) {
        for (FVDownload *download in _downloads) {
            NSUInteger anIndex = [download indexInView];
            NSUInteger movedIndex = [download movedIndexInView];
            NSURL *url = [download downloadURL];
            if (movedIndex != NSNotFound && movedIndex < [self numberOfIcons] && [[self URLAtIndex:movedIndex] isEqual:url]) {
                [download setIndexInView:movedIndex];
            } else if (anIndex >= [self numberOfIcons] || [[self URLAtIndex:anIndex] isEqual:url] == NO) {
                anIndex = [_orderedURLs indexOfObject:url];
                if (anIndex != NSNotFound)
                    [download setIndexInView:anIndex];
            }
        }
    }
}

- (void)_resetViewLayout;
{
    // When the tracking rects are active while the view is layed out, mouseEntered may be called even if the mouse does not move.  So we remove them before doing the layout.  We will reinstall them at the end of this method.
    [self _discardTrackingRectsAndToolTips];
    
    // Problem exposed in BibDesk: select all, scroll halfway down in file pane, then change selection to a single row.  FVFileView content didn't update correctly, even though reloadIcons was called.  Logging drawRect: indicated that the wrong region was being updated, but calling _recalculateGridSize here fixed it.
    [self _recalculateGridSize];
    
    // We may have to change the frames of the progress indicators.
    [self _updateProgressIndicatorFrames];
    
    // grid may have changed, so do a full redisplay
#if DEBUG_GRID
    [self setNeedsDisplay:YES];
#endif
    [_contentView setNeedsDisplay:YES];
    
    /* 
     Any time the number of icons or scale changes, cursor rects are garbage and need to be reset.  The approved way to do this is by calling invalidateCursorRectsForView:, and the docs say to never invoke -[NSView resetCursorRects] manually.  Unfortunately, tracking rects are still active even though the window isn't key, and we show buttons for non-key windows.  As a consequence, if the number of icons just changed from (say) 3 to 1 in a non-key view, it can receive mouseEntered: events for the now-missing icons.  Possibly we don't need to reset cursor rects since they only change for the key window, but we'll reset everything manually just in case.  Allow NSWindow to handle it if the window is key.
     */
    NSWindow *window = [self window];
    [window invalidateCursorRectsForView:self];
    if ([window isKeyWindow] == NO)
        [self resetCursorRects];
}

static inline bool __equal_timespecs(const struct timespec *ts1, const struct timespec *ts2)
{
    return ts1->tv_nsec == ts2->tv_nsec && ts1->tv_sec == ts2->tv_sec;
}

- (void)_recacheIconsWithInfo:(NSDictionary *)info
{
    @autoreleasepool {
        // if there's ever any contention, don't block
        if ([_modificationLock tryLock]) {

            NSArray *orderedIcons = [info objectForKey:@"orderedIcons"];
            NSArray *orderedURLs = [info objectForKey:@"orderedURLs"];
            NSParameterAssert([orderedIcons count] == [orderedURLs count]);
            
            NSUInteger cnt = [orderedURLs count];
            NSNull *nsnull = [NSNull null];
            bool redisplay = false;
            while (cnt--) {
                id aURL = [orderedURLs objectAtIndex:cnt];
                FVIcon *icon = [orderedIcons objectAtIndex:cnt];
                if (aURL != nsnull && [aURL isFileURL]) {
                    _FVControllerFileKey *newKey = [_FVControllerFileKey newWithURL:aURL];
                    _FVControllerFileKey *oldKey = [_modificationSet member:newKey];
                    /*
                     Check to see if the icon has cached resources calling recache.  This is of marginal
                     benefit, since recache should be cheap in that case, but avoids redisplay.  We can't
                     use it to avoid the stat() call, since otherwise the modification set doesn't get
                     populated with initial values.
                     */
                    if (oldKey && __equal_timespecs(&newKey->_mtimespec, &oldKey->_mtimespec) == false && [icon canReleaseResources]) {
                        [[orderedIcons objectAtIndex:cnt] recache];
                        [_modificationSet removeObject:oldKey];
                        redisplay = true;
                    }
                    [_modificationSet addObject:newKey];
                }
            }

            [_modificationLock unlock];
            
            /*
             When the view calls -recache on an icon, it has to reload the controller as well.
             In this case, we know that the URL itself is the same, but the underlying data
             has changed.  Consequently, setNeedsDisplay:YES should be sufficient.
             */
            if (redisplay)
                dispatch_async(dispatch_get_main_queue(), ^{ [_contentView setNeedsDisplay:YES]; });
            
        }
        else {
    #if DEBUG
            // keep an eye out for this; it gets hit with the test program during view setup
            FVLog(@"FileView: called %@ while another call was in progress.", NSStringFromSelector(_cmd));
    #endif
        }
    }
}

- (void)_recacheIconsInBackgroundIfNeeded
{
    if ([_orderedURLs count]) {
        NSArray *orderedIcons = [[NSArray alloc] initWithArray:_orderedIcons copyItems:NO];
        NSArray *orderedURLs = [[NSArray alloc] initWithArray:_orderedURLs copyItems:NO];
        NSDictionary *info = [NSDictionary dictionaryWithObjectsAndKeys:orderedIcons, @"orderedIcons", orderedURLs, @"orderedURLs", nil];
        [NSThread detachNewThreadSelector:@selector(_recacheIconsWithInfo:) toTarget:self withObject:info];
    }
}

- (void)_reloadIcons;
{
    BOOL isBound = nil != _contentBinding;
    
    if (NO == isBound) {
        [self willChangeValueForKey:@"iconURLs"];
        if (nil == _orderedURLs)
            _orderedURLs = [[NSMutableArray alloc] init];
        else
            [_orderedURLs removeAllObjects];
    }
    
    [_orderedIcons removeAllObjects];
    [_orderedSubtitles removeAllObjects];
    
    [_infoTable removeAllObjects];
    
    // datasource URL method
    SEL URLSel = @selector(fileView:URLAtIndex:);
    id (*URLAtIndex)(id, SEL, id, NSUInteger);
    URLAtIndex = (id (*)(id, SEL, id, NSUInteger))[(id)_dataSource methodForSelector:URLSel];
    
    // -[NSCFArray objectAtIndex:] (do /not/ use +[NSMutableArray instanceMethodForSelector:]!)
    SEL objectSel = @selector(objectAtIndex:);
    id (*objectAtIndex)(id, SEL, NSUInteger);
    objectAtIndex = (id (*)(id, SEL, NSUInteger))[_orderedIcons methodForSelector:objectSel];
    
    // -[FVViewController _cachedIconForURL:]
    SEL cachedIconSel = @selector(_cachedIconForURL:);
    id (*cachedIcon)(id, SEL, id);
    cachedIcon = (id (*)(id, SEL, id))[self methodForSelector:cachedIconSel];
    
    // -[NSCFArray insertObject:atIndex:] (do /not/ use +[NSMutableArray instanceMethodForSelector:]!)
    SEL insertSel = @selector(insertObject:atIndex:);
    void (*insertObjectAtIndex)(id, SEL, id, NSUInteger);
    insertObjectAtIndex = (void (*)(id, SEL, id, NSUInteger))[_orderedIcons methodForSelector:insertSel];
    
    // datasource subtitle method; may result in a NULL IMP (in which case _orderedSubtitles is nil)
    SEL subtitleSel = @selector(fileView:subtitleAtIndex:);
    id (*subtitleAtIndex)(id, SEL, id, NSUInteger) = NULL;
    if ([(id)_dataSource respondsToSelector:subtitleSel])
        subtitleAtIndex = (id (*)(id, SEL, id, NSUInteger))[(id)_dataSource methodForSelector:subtitleSel];
    
    NSUInteger i, iMax = isBound ? [_orderedURLs count] : [_dataSource numberOfURLsInFileView:self];
    
    for (i = 0; i < iMax; i++) {
        NSURL *aURL = isBound ? objectAtIndex(_orderedURLs, objectSel, i) : URLAtIndex(_dataSource, URLSel, self, i);
        if (__builtin_expect(nil == aURL || [NSNull null] == (id)aURL, 0))
            aURL = [FVIcon missingFileURL];
        NSParameterAssert(nil != aURL && [NSNull null] != (id)aURL);
        FVIcon *icon = cachedIcon(self, cachedIconSel, aURL);
        NSParameterAssert(nil != icon);
        if (NO == isBound)
            insertObjectAtIndex(_orderedURLs, insertSel, aURL, i);
        insertObjectAtIndex(_orderedIcons, insertSel, icon, i);
        if (_orderedSubtitles && subtitleAtIndex)
            insertObjectAtIndex(_orderedSubtitles, insertSel, subtitleAtIndex(_dataSource, subtitleSel, self, i), i);
    }
    
    if (NO == isBound)
        [self didChangeValueForKey:@"iconURLs"];
    
    NSUInteger accessibilityCount = [_accessibilityIcons count];
    
    if (accessibilityCount < iMax) {
        if (nil == _accessibilityIcons)
            _accessibilityIcons = [[NSMutableArray alloc] init];
        // -[NSCFArray addObject:] (do /not/ use +[NSMutableArray instanceMethodForSelector:]!)
        SEL addSel = @selector(addObject:);
        void (*addObject)(id, SEL, id);
        addObject = (void (*)(id, SEL, id))[_accessibilityIcons methodForSelector:addSel];
        for (i = accessibilityCount; i < iMax; i++) {
            FVAccessibilityIconElement *element = [[FVAccessibilityIconElement alloc] initWithIndex:i parent:self];
            addObject(_accessibilityIcons, addSel, element);
        }
    } else if (accessibilityCount > iMax) {
        [_accessibilityIcons removeObjectsInRange:NSMakeRange(iMax, accessibilityCount - iMax)];
    }
}

- (void)reloadIcons;
{
    [self _reloadIcons];
    
    // Follow NSTableView's example and clear selection outside the current range of indexes
    NSUInteger lastSelIndex = [_selectionIndexes lastIndex], numIcons = [self numberOfIcons];
    if (NSNotFound != lastSelIndex && lastSelIndex >= numIcons) {
        NSMutableIndexSet *newSelIndexes = [_selectionIndexes mutableCopy];
        [newSelIndexes removeIndexesInRange:NSMakeRange(numIcons, lastSelIndex + 1 - numIcons)];
        [self _setSelectionIndexes:newSelIndexes];
    }
    else if (_fvFlags.controllingSharedPreviewer || _fvFlags.controllingQLPreviewPanel) {
        // Content or ordering of selection (may) have changed, so reload any previews
        // Only modify the previewer if this view is controlling it, though!
        [self _updatePreviewer];
    }
    
    [self _updateProgressIndicatorIndexes];
    
    [self _updateDownloadIndexes];
    
    [self _resetViewLayout];
    
    _fvFlags.needsReload = NO;
}

- (void)_handleFinderLabelChanged:(NSNotification *)note {
    NSURL *url = [note object];
    if ([_infoTable objectForKey:url]) {
        [_infoTable removeObjectForKey:url];
        [_contentView setNeedsDisplay:YES];
    }
}

#pragma mark Highlight view updates

- (void)_updateHighlightRects {
    NSMutableArray *highlightRects = nil;
    
    if ([_selectionIndexes count]) {
        highlightRects = [NSMutableArray array];
        [_selectionIndexes enumerateIndexesUsingBlock:^(NSUInteger i, BOOL *stop){
            NSRect highlightRect = [self _rectOfIconAtIndex:i];
            if (NSIsEmptyRect(highlightRect) == NO) {
                highlightRect = NSInsetRect(highlightRect, HIGHLIGHT_INSET, HIGHLIGHT_INSET);
                [highlightRects addObject:[NSValue valueWithRect:highlightRect]];
            }
        }];
    }
    
    [_highlightView setHighlightRects:highlightRects];
}

#pragma mark Cache thread

- (void)_enqueueReleaseOperationForIcons:(NSArray *)icons;
{    
    NSUInteger i, iMax = [icons count];
    NSMutableArray *operations = [[NSMutableArray alloc] initWithCapacity:iMax];
    FVIcon *icon;
    for (i = 0; i < iMax; i++) {
        icon = [icons objectAtIndex:i];
        if ([icon canReleaseResources]) {
            FVReleaseOperation *op = [[FVReleaseOperation alloc] initWithIcon:icon view:nil];
            [op setQueuePriority:FVOperationQueuePriorityLow];
            [operations addObject:op];
        }
    }
    if ([operations count])
        [_operationQueue addOperations:operations];
}

- (void)_enqueueRenderOperationForIcons:(NSArray *)icons withPriority:(FVOperationQueuePriority)priority;
{    
    NSUInteger i, iMax = [icons count];
    NSMutableArray *operations = [[NSMutableArray alloc] initWithCapacity:iMax];
    FVIcon *icon;
    NSSize size = [self respondsToSelector:@selector(convertSizeToBacking:)] ? [self convertSizeToBacking:_iconSize] : _iconSize;
    for (i = 0; i < iMax; i++) {
        icon = [icons objectAtIndex:i];
        if ([icon needsRenderForSize:size]) {
            FVRenderOperation *op = [[FVRenderOperation alloc] initWithIcon:icon view:self size:size];
            [op setQueuePriority:priority];
            [operations addObject:op];
        }
    }
    if ([operations count])
        [_operationQueue addOperations:operations];
}

- (void)iconUpdated:(FVIcon *)updatedIcon;
{
    NSUInteger i, iMax = [self numberOfIcons];
    
    // If 20 icons are displayed and only 5 updated, there's no need to redraw all 20.  Geometry calculations are much faster than redrawing, in general.
    for (i = 0; i < iMax; i++) {
        if ([self iconAtIndex:i] == updatedIcon) {
            NSUInteger r, c;
            if ([self _getGridRow:&r column:&c ofIndex:i])
                [self _setNeedsDisplayForIconInRow:r column:c];
        }
    }
}

// -drawRect: uses -releaseResources on icons that aren't visible but present in the datasource, so we just need a way to cull icons that are cached but not currently in the datasource.
- (void)_zombieTimerFired:(CFRunLoopTimerRef)timer
{
    NSMutableSet *iconURLsToKeep = [NSMutableSet setWithArray:_orderedURLs];        

    // find any icons in _zombieIconCache that we want to move back to _iconCache (may never be hit...)
    NSMutableSet *toRemove = [NSMutableSet setWithArray:[_zombieIconCache allKeys]];
    [toRemove intersectSet:iconURLsToKeep];
    
    for (NSURL *aURL in toRemove) {
        NSParameterAssert([_iconCache objectForKey:aURL] == nil);
        [_iconCache setObject:[_zombieIconCache objectForKey:aURL] forKey:aURL];
        [_zombieIconCache removeObjectForKey:aURL];
    }

    // now remove the remaining undead...
    [_zombieIconCache removeAllObjects];

    // now find stale keys in _iconCache
    toRemove = [NSMutableSet setWithArray:[_iconCache allKeys]];
    [toRemove minusSet:iconURLsToKeep];
    
    // anything remaining in toRemove is not present in the dataSource, so transfer from _iconCache to _zombieIconCache
    for (NSURL *aURL in toRemove) {
        [_zombieIconCache setObject:[_iconCache objectForKey:aURL] forKey:aURL];
        [_iconCache removeObjectForKey:aURL];
    }
}

#pragma mark Drawing

// no save/restore needed because of when these are called in -drawRect: (this is why they're private)

- (void)_drawDropHighlight
{
    CGFloat lineWidth = 2.0;
    NSBezierPath *p;
    NSRect aRect = NSZeroRect;
    BOOL isColumn = (_fvFlags.displayMode == FVDisplayModeColumn);
    NSUInteger dropIndex = [_dropHighlightView dropIndex];
    FVDropOperation dropOp = [_dropHighlightView dropOperation];
    
    switch (dropOp) {
        case FVDropOn:
            if (dropIndex == NSNotFound) {
                aRect = [self visibleRect];
            } else {
                aRect = NSInsetRect([self _rectOfIconAtIndex:dropIndex], HIGHLIGHT_INSET, HIGHLIGHT_INSET);
            }
            break;
        case FVDropBefore:
            if (dropIndex != NSNotFound) {
                aRect = [self _rectOfIconAtIndex:dropIndex];
                // aRect size is 6, and should be centered between icons
                if (isColumn) {
                    aRect.origin.y -= 6.0;
                    aRect.size.height = 6.0;
                } else {
                    aRect.origin.x -= _padding.width / 2 + 3.0;
                    aRect.size.width = 6.0;
                }
            }
            break;
        case FVDropAfter:
            if (dropIndex != NSNotFound) {
                aRect = [self _rectOfIconAtIndex:dropIndex];
                // aRect size is 6, and should be centered between icons
                if (isColumn) {
                    aRect.origin.y += _iconSize.height + _padding.height - 6.0;
                    aRect.size.height = 6.0;
                } else {
                    aRect.origin.x += _iconSize.width + _padding.width / 2 - 3.0;
                    aRect.size.width = 6.0;
                }
            }
            break;
        default:
            break;
    }
    
    if (NSIsEmptyRect(aRect) == NO) {
        aRect = [self centerScanRect:aRect];
        
        [[[NSColor alternateSelectedControlColor] colorWithAlphaComponent:0.2] setFill];
        [[[NSColor alternateSelectedControlColor] colorWithAlphaComponent:0.8] setStroke];
        
        if (dropOp == FVDropOn) {
            // it's either a drop on the whole table or on top of a cell
            p = [NSBezierPath bezierPathWithRoundedRect:NSInsetRect(aRect, 0.5 * lineWidth, 0.5 * lineWidth) xRadius:7 yRadius:7];
            [p fill];
        }
        else if (isColumn) {
            // similar to NSTableView's between-row drop indicator
            CGFloat radius = NSHeight(aRect) / 2;
            NSPoint point = NSMakePoint(NSMaxX(aRect), NSMidY(aRect));
            p = [NSBezierPath bezierPath];
            [p appendBezierPathWithArcWithCenter:point radius:radius startAngle:-180 endAngle:180];
            point.x = NSMinX(aRect);
            [p appendBezierPathWithArcWithCenter:point radius:radius startAngle:0 endAngle:360];
        }
        else {
            // similar to NSTableView's between-row drop indicator
            CGFloat radius = NSWidth(aRect) / 2;
            NSPoint point = NSMakePoint(NSMidX(aRect), NSMaxY(aRect));
            p = [NSBezierPath bezierPath];
            [p appendBezierPathWithArcWithCenter:point radius:radius startAngle:-90 endAngle:270];
            point.y = NSMinY(aRect);
            [p appendBezierPathWithArcWithCenter:point radius:radius startAngle:90 endAngle:450];
        }
        [p setLineWidth:lineWidth];
        [p stroke];
        [p setLineWidth:1.0];
    }
}

#define DROP_MESSAGE_MIN_FONTSIZE ((CGFloat) 8.0)
#define DROP_MESSAGE_MAX_INSET    ((CGFloat) 20.0)

- (NSMutableAttributedString *)_dropMessageWithFontSize:(CGFloat)fontSize
{
    NSBundle *bundle = [NSBundle bundleForClass:[FVFileView class]];
    NSString *message = NSLocalizedStringFromTableInBundle(@"Drop Files Here", @"FileView", bundle, @"placeholder message for empty file view");
    NSMutableParagraphStyle *ps = [[NSParagraphStyle defaultParagraphStyle] mutableCopy];
    [ps setAlignment:NSTextAlignmentCenter];
    NSDictionary *attributes = [NSDictionary dictionaryWithObjectsAndKeys:[NSFont boldSystemFontOfSize:fontSize], NSFontAttributeName, ps, NSParagraphStyleAttributeName, nil];
    NSMutableAttributedString *attrString = [[NSMutableAttributedString alloc] initWithString:message attributes:attributes];
    
    return attrString;
}

static NSArray * _wordsFromAttributedString(NSAttributedString *attributedString)
{
    NSString *string = [attributedString string];
    
    CFStringTokenizerRef tokenizer = CFStringTokenizerCreate(NULL, (CFStringRef)string, CFRangeMake(0, [string length]), kCFStringTokenizerUnitWord, NULL);
    NSMutableArray *words = [NSMutableArray array];
    while (kCFStringTokenizerTokenNone != CFStringTokenizerAdvanceToNextToken(tokenizer)) {
        CFStringRef word = CFStringTokenizerCopyCurrentTokenAttribute(tokenizer, kCFStringTokenizerAttributeLatinTranscription);
        if (word) {
            [words addObject:(__bridge id)word];
            CFRelease(word);
        }
    }
    CFRelease(tokenizer);
    return words;
}

- (CGFloat)_widthOfLongestWordInDropMessage
{
    NSMutableAttributedString *message = [self _dropMessageWithFontSize:DROP_MESSAGE_MIN_FONTSIZE];
    NSString *word;
    NSArray *words = _wordsFromAttributedString(message);
    NSUInteger i, wordCount = [words count];
    CGFloat width = 0;
    for (i = 0; i < wordCount; i++) {
        word = [words objectAtIndex:i];
        [[message mutableString] setString:word];
        width = fmax(width, NSWidth([message boundingRectWithSize:NSMakeSize(CGFLOAT_MAX, CGFLOAT_MAX) options:NSStringDrawingUsesLineFragmentOrigin]));
    }
    return ceil(width);
}

- (void)_drawDropMessage;
{
    CGFloat minWidth = [self _widthOfLongestWordInDropMessage];    
    NSRect visibleRect = [self visibleRect];
    CGFloat containerInset = (NSWidth(visibleRect) - minWidth) / 2.0;
    containerInset = fmin(containerInset, DROP_MESSAGE_MAX_INSET);
    NSRect containerRect = containerInset > 0 ? [self centerScanRect:NSInsetRect(visibleRect, containerInset, containerInset)] : visibleRect;
    NSColor *color = [NSColor respondsToSelector:@selector(tertiaryLabelColor)] ? [NSColor tertiaryLabelColor] : [NSColor lightGrayColor];
    
    // avoid drawing text right up to the path at small widths (inset < 20)
    NSRect pathRect;
    if (containerInset < DROP_MESSAGE_MAX_INSET)
        pathRect = NSInsetRect(containerRect, -2, -2);
    else
        pathRect = NSInsetRect(visibleRect, DROP_MESSAGE_MAX_INSET, DROP_MESSAGE_MAX_INSET);
    
    // negative inset at small view widths may extend outside the view; in that case, don't draw the path
    if (NSContainsRect(visibleRect, pathRect)) {
        NSBezierPath *path = [NSBezierPath bezierPathWithRoundedRect:[self centerScanRect:pathRect] xRadius:10 yRadius:10];
        CGFloat pattern[2] = { 12.0, 6.0 };
        
        // This sets all future paths to have a dash pattern, and it's not affected by save/restore gstate on Tiger.  Lame.
        CGFloat previousLineWidth = [path lineWidth];
        // ??? make this a continuous function of width <= 3
        [path setLineWidth:(NSWidth(containerRect) > 100 ? 3.0 : 2.0)];
        [path setLineDash:pattern count:2 phase:0.0];
        [color setStroke];
        [path stroke];
        [path setLineWidth:previousLineWidth];
        [path setLineDash:NULL count:0 phase:0.0];
    }
    
    CGFloat fontSize = 24.0;
    NSMutableAttributedString *message = [self _dropMessageWithFontSize:fontSize];
    CGFloat singleLineHeight = NSHeight([message boundingRectWithSize:containerRect.size options:0]);
    
    // NSLayoutManager's defaultLineHeightForFont doesn't include padding that NSStringDrawing uses
    NSRect r = [message boundingRectWithSize:containerRect.size options:NSStringDrawingUsesLineFragmentOrigin];
    NSUInteger wordCount = [_wordsFromAttributedString(message) count];
    
    // reduce font size until we have no more than wordCount lines
    while (fontSize > DROP_MESSAGE_MIN_FONTSIZE && NSHeight(r) > wordCount * singleLineHeight) {
        fontSize -= 1.0;
        [message addAttribute:NSFontAttributeName value:[NSFont boldSystemFontOfSize:fontSize] range:NSMakeRange(0, [message length])];
        singleLineHeight = NSHeight([message boundingRectWithSize:containerRect.size options:0]);
        r = [message boundingRectWithSize:containerRect.size options:NSStringDrawingUsesLineFragmentOrigin];
    }
    containerRect.origin.y = (NSHeight(containerRect) - NSHeight(r)) / 2;
    
    // draw nothing if words are broken across lines, or the font size is too small
    if (fontSize >= DROP_MESSAGE_MIN_FONTSIZE && NSHeight(r) <= wordCount * singleLineHeight) {
        [message addAttribute:NSForegroundColorAttributeName value:color range:NSMakeRange(0, [message length])];
        [message drawWithRect:containerRect options:NSStringDrawingUsesLineFragmentOrigin];
    }
}

// redraw at full quality after a resize
- (void)viewDidEndLiveResize {
    [super viewDidEndLiveResize];
    [_contentView setNeedsDisplay:YES];
}

// only invoked when autoscrolling or in response to user action
- (NSRect)adjustScroll:(NSRect)proposedVisibleRect
{
    NSRect r = [super adjustScroll:proposedVisibleRect];
    _timeOfLastOrigin = CFAbsoluteTimeGetCurrent();
    _lastOrigin = [self visibleRect].origin;
    return r;
}

// positive = scroller moving down
// negative = scroller moving upward
- (CGFloat)_scrollVelocity
{
    return ([self visibleRect].origin.y - _lastOrigin.y) / (CFAbsoluteTimeGetCurrent() - _timeOfLastOrigin);
}

// This method is conservative.  It doesn't test icon rects for intersection in the rect argument, but simply estimates the maximum range of rows and columns required for complete drawing in the given rect.  Hence, it can't be used for determining rubber band selection indexes or anything requiring a precise range (this is why it's private), but it's guaranteed to be fast.
- (void)_getRangeOfRows:(NSRange *)rowRange columns:(NSRange *)columnRange inRect:(NSRect)aRect;
{
    NSUInteger rmin, rmax, cmin, cmax;
    
    NSRect bounds = [self bounds];
    
    // account for padding around edges of the view
    bounds.origin.x += [self _leftMargin];
    bounds.origin.y += [self _topMargin];
    
    rmin = (NSMinY(aRect) - NSMinY(bounds)) / [self _rowHeight];
    rmax = (NSMaxY(aRect) - NSMinY(bounds)) / [self _rowHeight];
    // add 1 to account for integer truncation
    rmax = MIN(rmax + 1, [self numberOfRows]);
    
    cmin = (NSMinX(aRect) - NSMinX(bounds)) / [self _columnWidth];
    cmax = (NSMaxX(aRect) - NSMinX(bounds)) / [self _columnWidth];
    // add 1 to account for integer truncation
    cmax = MIN(cmax + 1, [self numberOfColumns]);

    rowRange->location = rmin;
    rowRange->length = rmax - rmin;
    columnRange->location = cmin;
    columnRange->length = cmax - cmin; 
}

- (BOOL)_isFastScrolling { return ABS([self _scrollVelocity]) > 10000.0f; }

- (void)_scheduleIconsInRange:(NSRange)indexRange;
{
    NSMutableIndexSet *visibleIndexes = [NSMutableIndexSet indexSetWithIndexesInRange:indexRange];

    // this method is now called with only the icons being drawn, not necessarily everything that's visible; we need to compute visibility to avoid calling -releaseResources on the wrong icons
    NSRange visRows, visCols;
    [self _getRangeOfRows:&visRows columns:&visCols inRect:[self visibleRect]];
    NSUInteger iMin, iMax = [self numberOfIcons];
    
    // _indexForGridRow:column: returns NSNotFound if we're in a short row (empty column)
    iMin = [self _indexForGridRow:visRows.location column:visCols.location];
    if (NSNotFound == iMin)
        iMin = [self numberOfIcons];
    else
        iMax = MIN([self numberOfIcons], iMin + visRows.length * [self numberOfColumns]);
    
    if (iMax > iMin)
        [visibleIndexes addIndexesInRange:NSMakeRange(iMin, iMax - iMin)];
    
    // Queuing will call needsRenderForSize: after initial display has taken place, since it may flush the icon's cache
    // this isn't obvious from the method name; it all takes place in a single op to avoid locking twice
    
    // enqueue visible icons with high priority
    NSArray *iconsToRender = [self iconsAtIndexes:visibleIndexes];
    [self _enqueueRenderOperationForIcons:iconsToRender withPriority:FVOperationQueuePriorityHigh];
    
    // Call this only for icons that we're not going to display "soon."  The problem with this approach is that if you only have a single icon displayed at a time (say in a master-detail view), FVIcon cache resources will continue to be used up since each one is cached and then never touched again (if it doesn't show up in this loop, that is).  We handle this by using a timer that culls icons which are no longer present in the datasource.  I suppose this is only a symptom of the larger problem of a view maintaining a cache of model objects...but expecting a client to be aware of our caching strategy and icon management is a bit much.  
    
    // Don't release resources while scrolling; caller has already checked -inLiveResize and _fvFlags.isRescaling for us

    if (NO == [self _isFastScrolling]) {
        
        // make sure we don't call this on any icons that we just added to the render queue
        NSMutableIndexSet *unusedIndexes = [NSMutableIndexSet indexSetWithIndexesInRange:NSMakeRange(0, [self numberOfIcons])];
        [unusedIndexes removeIndexes:visibleIndexes];
        
        // If scrolling quickly, avoid releasing icons that may become visible
        CGFloat velocity = [self _scrollVelocity];
        
        if (ABS(velocity) > 10.0f && [unusedIndexes count] > 0) {
            // going down: don't release anything between end of visible range and the last icon
            // going up: don't release anything between the first icon and the start of visible range
            if (velocity > 0) { 
                [unusedIndexes removeIndexesInRange:NSMakeRange([visibleIndexes lastIndex], [self numberOfIcons] - [visibleIndexes lastIndex])];
            }
            else {
                [unusedIndexes removeIndexesInRange:NSMakeRange(0, [visibleIndexes firstIndex])];
            }
        }

        if ([unusedIndexes count]) {
            // Since the same FVIcon instance is returned for duplicate URLs, the same icon instance may receive -renderOffscreenForSize; and -releaseResources in the same pass if it represents a visible icon and a hidden icon.
            NSSet *renderSet = [[NSSet alloc] initWithArray:iconsToRender];
            NSMutableArray *unusedIcons = [[self iconsAtIndexes:unusedIndexes] mutableCopy];
            NSUInteger i = [unusedIcons count];
            while (i--) {
                FVIcon *anIcon = [unusedIcons objectAtIndex:i];
                if ([renderSet containsObject:anIcon])
                    [unusedIcons removeObjectAtIndex:i];
            }
            [self _enqueueReleaseOperationForIcons:unusedIcons];
        }
        
    }
}

// redraw at full quality after fast scrolling
- (void)_viewDidEndFastScrolling {
    [_contentView setNeedsDisplay:YES];
    _fvFlags.scheduledEndFastScroling = NO;
}

enum { FVDrawIcon = 1<<0, FVDrawText = 1<<1, FVDrawSelected = 1<<2 };

- (void)_drawIconsInRows:(NSRange)rows columns:(NSRange)columns drawOption:(NSUInteger)drawOption
{
    BOOL drawView = (drawOption & FVDrawSelected) == 0;
    BOOL isResizing = drawView && ([self inLiveResize] || _fvFlags.isRescaling);
    
    NSUInteger r, rMin = rows.location, rMax = NSMaxRange(rows);
    NSUInteger c, cMin = columns.location, cMax = NSMaxRange(columns);
    NSUInteger i;
        
    NSGraphicsContext *ctxt = [NSGraphicsContext currentContext];
    CGContextRef cgContext = [ctxt graphicsPort];
    CGContextSetBlendMode(cgContext, kCGBlendModeNormal);
    
    // don't limit quality based on scrolling unless we really need to
    if (isResizing) {
        CGContextSetInterpolationQuality(cgContext, kCGInterpolationNone);
        CGContextSetShouldAntialias(cgContext, false);
    }
    else if (_iconSize.height <= 256) {
        CGContextSetInterpolationQuality(cgContext, kCGInterpolationDefault);
        CGContextSetShouldAntialias(cgContext, true);
    }
    else {
        CGContextSetInterpolationQuality(cgContext, kCGInterpolationHigh);
        CGContextSetShouldAntialias(cgContext, true);
    }
            
    // we should use the fast path when scrolling at small sizes; PDF sucks in that case...
    
    BOOL useFastDrawingPath = (isResizing || (drawView && [self _isFastScrolling] && _iconSize.height <= 256));
    
    // redraw at high quality after scrolling
    if (useFastDrawingPath && NO == _fvFlags.scheduledEndFastScroling && [self _isFastScrolling]) {
        _fvFlags.scheduledEndFastScroling = YES;
        [self performSelector:@selector(_viewDidEndFastScrolling) withObject:nil afterDelay:0 inModes:[NSArray arrayWithObject:NSDefaultRunLoopMode]];
    }
    
    // shadow needs to be scaled as the icon scale changes to approximate the IconServices shadow
    CGFloat shadowBlur = 2.0 * [self iconScale];
    CGSize shadowOffset = CGSizeMake(0.0, -[self iconScale]);
    CGColorRef shadowColor = NULL;
    
    // iterate each row/column to see if it's in the dirty rect, and evaluate the current cache state
    for (r = rMin; r < rMax; r++) 
    {
        for (c = cMin; c < cMax; c++) 
        {
            i = [self _indexForGridRow:r column:c];

            // if we're creating a drag image, only draw selected icons
            if (NSNotFound != i && (drawView || [_selectionIndexes containsIndex:i])) {
            
                NSRect fileRect = [self _rectOfIconInRow:r column:c];
                
                // allow some extra for the shadow (-5)
                NSRect textRect = [self _rectOfTextForIconRect:fileRect];
                // always draw icon and text together, as they may overlap due to shadow and finder label, and redrawing a part may look odd
                BOOL willDrawIcon = drawView == NO || [_contentView needsToDrawRect:NSUnionRect(NSInsetRect(fileRect, -2.0 * [self iconScale], -[self iconScale]), textRect)];
                                
                if (willDrawIcon) {

                    if ((FVDrawIcon & drawOption)) {
                        FVIcon *image = [self iconAtIndex:i];
                        
                        // note that iconRect will be transformed for a flipped context
                        NSRect iconRect = fileRect;
                        
                        if (shadowColor == NULL) {
                            CGColorSpaceRef cspace = CGColorSpaceCreateDeviceRGB();
                            CGFloat shadowComponents[] = { 0, 0, 0, 0.4 };
                            shadowColor = CGColorCreate(cspace, shadowComponents);
                            CGColorSpaceRelease(cspace);
                        }
                        
                        CGContextSaveGState(cgContext);
                        
                        // draw a shadow behind the image/page
                        CGContextSetShadowWithColor(cgContext, shadowOffset, shadowBlur, shadowColor);
                        
                        // possibly better performance by caching all bitmaps in a flipped state, but bookkeeping is a pain
                        CGContextTranslateCTM(cgContext, 0, NSMaxY(iconRect));
                        CGContextScaleCTM(cgContext, 1, -1);
                        iconRect.origin.y = 0;
                        
                        // Note: don't use integral rects here to avoid res independence issues (on Tiger, centerScanRect: just makes an integral rect).  The icons may create an integral bitmap context, but it'll still be drawn into this rect with correct scaling.
                        iconRect = [self centerScanRect:iconRect];
                        
                        if (useFastDrawingPath)
                            [image fastDrawInRect:iconRect ofContext:cgContext];
                        else
                            [image drawInRect:iconRect ofContext:cgContext];

                        CGContextRestoreGState(cgContext);
                    }
                    
                    if ((FVDrawText & drawOption)) {
                        CGContextSaveGState(cgContext);
                        
                        textRect = [self centerScanRect:NSInsetRect(textRect, -2.0, 0.0)];
                        
                        NSString *name, *subtitle = [self subtitleAtIndex:i];
                        NSUInteger label;
                        BOOL isFile;
                        NSURL *aURL = [self URLAtIndex:i];
                        [self _getDisplayName:&name label:&label isFile:&isFile forURL:aURL];
                        CGFloat titleHeight = [_titleCell cellSize].height;
                        
                        // for remote URLs the information is probably in the tail
                        [_titleCell setLineBreakMode:isFile ? NSLineBreakByTruncatingTail : NSLineBreakByTruncatingHead];
                        [_titleCell setStringValue:name ?: @""];
                        if (label > 0) {
                            NSRect labelRect = [self centerScanRect:NSInsetRect(textRect, 2.0, 0.0)];
                            
                            labelRect.size.height = titleHeight;
                            [FVFinderLabel drawFinderLabelHighlight:label inRect:labelRect];
                            
                            // labeled title uses white text for greater contrast; inset horizontally because of the rounded end caps
                            [_titleCell setBackgroundStyle:NSBackgroundStyleDark];
                            [_titleCell drawWithFrame:NSInsetRect(textRect, titleHeight / 2.0, 0.0) inView:self];
                            [_titleCell setBackgroundStyle:NSBackgroundStyleLight];
                        }
                        else {
                            [_titleCell drawWithFrame:textRect inView:self];
                        }
                        
                        if (subtitle) {
                            textRect.origin.y += titleHeight;
                            textRect.size.height -= titleHeight;
                            [_subtitleCell setStringValue:subtitle];
                            [_subtitleCell drawWithFrame:textRect inView:self];
                        }
                        CGContextRestoreGState(cgContext);
                    }
                } 
#if DEBUG_GRID
                if (drawView) {
                    [NSGraphicsContext saveGraphicsState];
                    if ((c + r) % 2)
                        [[NSColor redColor] setFill];
                    else
                        [[NSColor greenColor] setFill];
                    NSFrameRect(NSMakeRect(DEFAULT_MARGIN.width + [self _columnWidth] * c, DEFAULT_MARGIN.height + [self _rowHeight] * r, [self _columnWidth], [self _rowHeight]));
                    [[NSColor blueColor] setFill];
                    NSFrameRect(NSUnionRect(NSInsetRect(fileRect, -shadowBlur, 0.0), NSInsetRect(textRect, 2.0, 0.0)));
                    [NSGraphicsContext restoreGraphicsState];
                }
#endif
            }
        }
    }
    
    CGColorRelease(shadowColor);
}

- (void)_drawIconsInRect:(NSRect)rect;
{
    // Only iterate icons in the visible range, since we know the overall geometry
    NSRange rowRange, columnRange;
    [self _getRangeOfRows:&rowRange columns:&columnRange inRect:rect];
    
    NSUInteger iMin, iMax = [self numberOfIcons];
    
    // _indexForGridRow:column: returns NSNotFound if we're in a short row (empty column)
    iMin = [self _indexForGridRow:rowRange.location column:columnRange.location];
    if (NSNotFound == iMin)
        iMin = [self numberOfIcons];
    else
        iMax = MIN([self numberOfIcons], iMin + rowRange.length * [self numberOfColumns]);
    
    // only draw icons if we actually have some in this rect
    if (iMax > iMin) {
        [self _drawIconsInRows:rowRange columns:columnRange drawOption:FVDrawIcon | FVDrawText];
        
        // avoid hitting the cache thread while a live resize is in progress, but allow cache updates while scrolling
        // use the same range criteria that we used in iterating icons
        if (NO == [self inLiveResize] && NO == _fvFlags.isRescaling)
            [self _scheduleIconsInRange:NSMakeRange(iMin, iMax - iMin)];
    }
    else if (0 == iMax && [self isEditable]) {
        [[NSGraphicsContext currentContext] setShouldAntialias:YES];
        [self _drawDropMessage];
    }
}

- (void)drawRect:(NSRect)rect;
{
#if DEBUG_GRID
    [[NSColor grayColor] set];
    NSRect r = NSInsetRect([self bounds], [self _leftMargin], [self _topMargin]);
    r.size.width += [self _leftMargin] - [self _rightMargin];
    r.size.height += [self _topMargin] - [self _bottomMargin];
    NSFrameRect(r);
#endif
}

- (void)displayView:(FVDisplayView *)view drawRect:(NSRect)rect
{
    if (view == _contentView)
        [self _drawIconsInRect:rect];
    else if (view == _dropHighlightView)
        [self _drawDropHighlight];
}

#pragma mark Modifying URLs

- (void)_resetAfterChange:(BOOL)didChange
{
    if (didChange == NO)
        _fvFlags.needsReload = NO;
    else if (_fvFlags.needsReload)
        [self reloadIcons];
    
    if ([_progressIndicators count])
        [[_progressIndicators allValues] setValue:[NSNumber numberWithUnsignedInteger:NSNotFound] forKey:@"movedIndexInView"];
    if ([_downloads count])
        [_downloads setValue:[NSNumber numberWithUnsignedInteger:NSNotFound] forKey:@"movedIndexInView"];
}

- (BOOL)_moveURLsAtIndexes:(NSIndexSet *)indexSet toIndex:(NSUInteger)anIndex forDrop:(id <NSDraggingInfo>)info dropOperation:(FVDropOperation)operation
{
    if ([[self dataSource] respondsToSelector:@selector(fileView:moveURLsAtIndexes:toIndex:forDrop:dropOperation:)] == NO)
        return NO;
    
    [_progressIndicators enumerateKeysAndObjectsUsingBlock:^(NSURL *url, FVProgressIndicator *progressIndicator, BOOL *stop){
        NSUInteger currentIndex = [progressIndicator indexInView];
        if ([[self URLAtIndex:currentIndex] isEqual:url]) {
            NSUInteger numBefore = [indexSet countOfIndexesInRange:NSMakeRange(0, currentIndex)];
            NSUInteger movedIndex = currentIndex;
            if ([indexSet containsIndex:currentIndex])
                movedIndex = anIndex - [indexSet countOfIndexesInRange:NSMakeRange(0, anIndex)] + numBefore;
            else
                movedIndex = currentIndex < anIndex ? currentIndex - numBefore : currentIndex - numBefore + [indexSet count];
            if (movedIndex != currentIndex)
                [progressIndicator setMovedIndexInView:movedIndex];
        }
    }];
    
    for (FVDownload *download in _downloads) {
        NSUInteger currentIndex = [download indexInView];
        if ([[self URLAtIndex:currentIndex] isEqual:[download downloadURL]]) {
            NSUInteger numBefore = [indexSet countOfIndexesInRange:NSMakeRange(0, currentIndex)];
            NSUInteger movedIndex = currentIndex;
            if ([indexSet containsIndex:currentIndex])
                movedIndex = anIndex - [indexSet countOfIndexesInRange:NSMakeRange(0, anIndex)] + numBefore;
            else
                movedIndex = currentIndex < anIndex ? currentIndex - numBefore : currentIndex - numBefore + [indexSet count];
            if (movedIndex != currentIndex)
                [download setMovedIndexInView:movedIndex];
        }
    }
    
    _fvFlags.needsReload = YES;
    
    BOOL didMove = [[self dataSource] fileView:self moveURLsAtIndexes:indexSet toIndex:anIndex forDrop:info dropOperation:operation];
    
    [self _resetAfterChange:didMove];
    
    return didMove;
}

- (BOOL)_replaceURLAtIndex:(NSUInteger)anIndex withURL:(NSURL *)newURL forDrop:(id <NSDraggingInfo>)info dropOperation:(FVDropOperation)operation;
{
    if ([[self dataSource] respondsToSelector:@selector(fileView:replaceURLAtIndex:withURL:forDrop:dropOperation:)] == NO)
        return NO;
    
    _fvFlags.needsReload = YES;
    
    BOOL didReplace = [[self dataSource] fileView:self replaceURLAtIndex:anIndex withURL:newURL forDrop:info dropOperation:operation];
    
    if (didReplace == NO)
        _fvFlags.needsReload = NO;
    else if (_fvFlags.needsReload)
        [self reloadIcons];
    
    return didReplace;
}

- (BOOL)_insertURLs:(NSArray *)absoluteURLs atIndexes:(NSIndexSet *)indexSet forDrop:(id <NSDraggingInfo>)info dropOperation:(FVDropOperation)operation
{
    if ([[self dataSource] respondsToSelector:@selector(fileView:insertURLs:atIndexes:forDrop:dropOperation:)] == NO)
        return NO;
    
    [_progressIndicators enumerateKeysAndObjectsUsingBlock:^(NSURL *url, FVProgressIndicator *progressIndicator, BOOL *stop){
        NSUInteger currentIndex = [progressIndicator indexInView];
        if ([[self URLAtIndex:currentIndex] isEqual:url] && currentIndex >= [indexSet firstIndex])
            [progressIndicator setMovedIndexInView:currentIndex + [absoluteURLs count]];
    }];
    
    for (FVDownload *download in _downloads) {
        NSUInteger currentIndex = [download indexInView];
        if ([[self URLAtIndex:currentIndex] isEqual:[download downloadURL]] && currentIndex >= [indexSet firstIndex])
            [download setMovedIndexInView:currentIndex + [absoluteURLs count]];
    }
    
    _fvFlags.needsReload = YES;
    
    BOOL didInsert = YES;
    // this datasource method used to return void
    if (0 == strcmp([[(id)[self dataSource] methodSignatureForSelector:@selector(fileView:insertURLs:atIndexes:forDrop:dropOperation:)] methodReturnType], @encode(void)))
        [[self dataSource] fileView:self insertURLs:absoluteURLs atIndexes:indexSet forDrop:info dropOperation:operation];
    else
        didInsert = [[self dataSource] fileView:self insertURLs:absoluteURLs atIndexes:indexSet forDrop:info dropOperation:operation];
    
    [self _resetAfterChange:didInsert];
    
    return didInsert;
}

- (BOOL)_deleteURLsAtIndexes:(NSIndexSet *)indexSet
{
    if ([[self dataSource] respondsToSelector:@selector(fileView:deleteURLsAtIndexes:)] == NO)
        return NO;
    
    [_progressIndicators enumerateKeysAndObjectsUsingBlock:^(NSURL *url, FVProgressIndicator *progressIndicator, BOOL *stop){
        NSUInteger currentIndex = [progressIndicator indexInView];
        if ([[self URLAtIndex:currentIndex] isEqual:url] && currentIndex > [indexSet firstIndex])
            [progressIndicator setMovedIndexInView:currentIndex - [indexSet countOfIndexesInRange:NSMakeRange(0, currentIndex)]];
    }];
    
    for (FVDownload *download in _downloads) {
        NSUInteger currentIndex = [download indexInView];
        if ([[self URLAtIndex:currentIndex] isEqual:[download downloadURL]] && currentIndex > [indexSet firstIndex])
            [download setMovedIndexInView:currentIndex - [indexSet countOfIndexesInRange:NSMakeRange(0, currentIndex)]];
    }
    
    BOOL deleteSelected = [indexSet isEqual:_selectionIndexes];
    
    _fvFlags.needsReload = YES;
    
    BOOL didDelete = [[self dataSource] fileView:self deleteURLsAtIndexes:indexSet];
    
    if (deleteSelected && didDelete)
        [self _setSelectionIndexes:[NSIndexSet indexSet]];
    
    [self _resetAfterChange:didDelete];
    
    return didDelete;
}


#pragma mark Drag source

#if defined(MAC_OS_X_VERSION_10_7) && MAC_OS_X_VERSION_MIN_REQUIRED >= MAC_OS_X_VERSION_10_7

- (NSDragOperation)draggingSession:(NSDraggingSession *)session sourceOperationMaskForDraggingContext:(NSDraggingContext)context
{
    NSDragOperation mask = NSDragOperationCopy | NSDragOperationLink;
    if (context == NSDraggingContextWithinApplication)
        mask |= NSDragOperationMove;
    else if ([self isEditable])
        mask |= NSDragOperationDelete;
    return mask;
}

- (void)draggingSession:(NSDraggingSession *)session endedAtPoint:(NSPoint)screenPoint operation:(NSDragOperation)operation
{
    // only called if we originated the drag, so the row/column must be valid
    if ((operation & NSDragOperationDelete) != 0 && operation != NSDragOperationEvery && [self isEditable]) {
        [self _deleteURLsAtIndexes:_selectionIndexes];
    }
}

- (void)dragSelectionForEvent:(NSEvent *)event
{
    NSMutableArray *dragItems = [NSMutableArray array];
    NSPoint origin = [self bounds].origin;
    NSUInteger i = [_selectionIndexes firstIndex];
    while (i != NSNotFound) {
        NSUInteger r, c;
        [self _getGridRow:&r column:&c ofIndex:i];
        
        NSRect iconRect = [self _rectOfIconInRow:r column:c];
        NSRect textRect = [self _rectOfTextForIconRect:iconRect];
        iconRect = NSInsetRect(NSIntegralRect(iconRect), HIGHLIGHT_INSET, HIGHLIGHT_INSET);
        textRect =  NSIntegralRect(textRect);
        NSRect imageRect = NSUnionRect(iconRect, textRect);
        
        NSURL *dragURL = [self URLAtIndex:i];
        if ([dragURL baseURL])
            dragURL = [dragURL absoluteURL];
        NSDraggingItem *dragItem = [[NSDraggingItem alloc] initWithPasteboardWriter:dragURL];
        [dragItem setDraggingFrame:imageRect];
        [dragItem setImageComponentsProvider:^{
            NSMutableArray *imageComponents = [NSMutableArray array];
            
            NSAffineTransform *transform = [NSAffineTransform transform];
            [transform translateXBy:origin.x - NSMinX(iconRect) yBy:origin.y - NSMinY(iconRect)];
            
            NSImage *image = [[NSImage alloc] initWithSize:iconRect.size];
            [image lockFocusFlipped:YES];
            [transform concat];
            FVRunWithAppearance(self, ^{
                [self _drawIconsInRows:NSMakeRange(r, 1) columns:NSMakeRange(c, 1) drawOption:FVDrawIcon | FVDrawSelected];
            });
            [image unlockFocus];
            
            NSRect rect = iconRect;
            rect.origin = NSMakePoint(NSMinX(iconRect) - NSMinX(imageRect), NSMaxY(imageRect) - NSMaxY(iconRect));
            
            NSDraggingImageComponent *component = [[NSDraggingImageComponent alloc] initWithKey:NSDraggingImageComponentIconKey];
            [component setContents:image];
            [component setFrame:rect];
            [imageComponents addObject:component];
            
            transform = [NSAffineTransform transform];
            [transform translateXBy:origin.x - NSMinX(textRect) yBy:origin.y - NSMinY(textRect)];
            
            image = [[NSImage alloc] initWithSize:textRect.size];
            [image lockFocusFlipped:YES];
            [transform concat];
            FVRunWithAppearance(self, ^{
                [self _drawIconsInRows:NSMakeRange(r, 1) columns:NSMakeRange(c, 1) drawOption:FVDrawText | FVDrawSelected];
            });
            [image unlockFocus];
            
            rect = textRect;
            rect.origin = NSMakePoint(NSMinX(textRect) - NSMinX(imageRect), NSMaxY(imageRect) - NSMaxY(textRect));
            
            component = [[NSDraggingImageComponent alloc] initWithKey:NSDraggingImageComponentLabelKey];
            [component setContents:image];
            [component setFrame:rect];
            [imageComponents addObject:component];
            
            return imageComponents;
        }];
        [dragItems addObject:dragItem];

        i = [_selectionIndexes indexGreaterThanIndex:i];
    }
    
    [self beginDraggingSessionWithItems:dragItems event:event source:self];
}

#else

- (void)draggedImage:(NSImage *)image endedAt:(NSPoint)screenPoint operation:(NSDragOperation)operation;
{
    // only called if we originated the drag, so the row/column must be valid
    if ((operation & NSDragOperationDelete) != 0 && operation != NSDragOperationEvery && [self isEditable]) {
        [self _deleteURLsAtIndexes:_selectionIndexes];
    }
}

- (NSDragOperation)draggingSourceOperationMaskForLocal:(BOOL)isLocal
{
    // Adding NSDragOperationLink for non-local drags gives us behavior similar to the NSDocument proxy icon, allowing the receiving app to decide what is appropriate; hence, in Finder it now defaults to alias, and you can use option to force a copy.
    NSDragOperation mask = NSDragOperationCopy | NSDragOperationLink;
    if (isLocal)
        mask |= NSDragOperationMove;
    else if ([self isEditable])
        mask |= NSDragOperationDelete;
    return mask;
}

- (void)dragSelectionForEvent:(NSEvent *)event;
{
    NSPasteboard *pboard = [NSPasteboard pasteboardWithName:NSDragPboard];
    [pboard clearContents];
    if (NO == FVWriteURLsToPasteboard(pboard, [self _selectedURLs]))
        return;
    
    NSUInteger r, c, cMin = NSUIntegerMax, cMax = 0, rMin = NSUIntegerMax, rMax = 0;
    NSUInteger i = [_selectionIndexes firstIndex];
    while (i != NSNotFound) {
        [self _getGridRow:&r column:&c ofIndex:i];
        cMin = MIN(cMin, c);
        cMax = MAX(cMax, c);
        rMin = MIN(rMin, r);
        rMax = MAX(rMax, r);
        i = [_selectionIndexes indexGreaterThanIndex:i];
    }
    
    NSRect rect = NSZeroRect;
    for (r = rMin, c = cMin; r <= rMax && c <= cMax;) {
        NSRect iconRect = [self _rectOfIconInRow:r column:c];
        NSRect textRect = [self _rectOfTextForIconRect:iconRect];
        iconRect = NSUnionRect(NSInsetRect(NSIntegralRect(iconRect), HIGHLIGHT_INSET, HIGHLIGHT_INSET), NSIntegralRect(textRect));
        rect = NSUnionRect(rect, iconRect);
        if (r >= rMax && c >= cMax)
            break;
        r = rMax;
        c = cMax;
    }
    
    NSRect bounds = [self bounds];
    
    NSImage *newImage = [[NSImage alloc] initWithSize:bounds.size];
    [newImage lockFocusFlipped:YES];
    FVRunWithAppearance(self, ^{
        [self _drawIconsInRows:NSMakeRange(rMin, rMax + 1 - rMin) columns:NSMakeRange(cMin, cMax + 1 - cMax) drawOption:FVDrawIcon | FVDrawText | FVDrawSelected];
    });
    [newImage unlockFocus];
    
    // redraw with transparency, so it's easier to see a target
    NSPoint drawPoint = NSMakePoint(NSMinX(bounds) - NSMinX(rect), NSMaxY(rect) - NSMaxY(bounds));
    NSImage *dragImage = [[NSImage alloc] initWithSize:rect.size];
    [dragImage lockFocus];
    [newImage drawAtPoint:drawPoint fromRect:NSZeroRect operation:NSCompositeCopy fraction:0.7];
    [dragImage unlockFocus];
    
    NSPoint dragPoint = NSMakePoint(NSMinX(rect), NSMaxY(rect));
    
    [self dragImage:dragImage at:dragPoint offset:NSZeroSize event:event pasteboard:pboard source:self slideBack:YES];
}

#endif

#pragma mark Drop target

- (void)setDropIndex:(NSUInteger)anIndex dropOperation:(FVDropOperation)anOperation
{
    [_dropHighlightView setDropIndex:anIndex];
    [_dropHighlightView setDropOperation:anOperation];
}

- (BOOL)wantsPeriodicDraggingUpdates { return NO; }

- (NSDragOperation)draggingUpdated:(id <NSDraggingInfo>)sender
{
    NSPoint dragLoc = [self convertPoint:[sender draggingLocation] fromView:nil];
    NSPoint p = dragLoc;
    NSDragOperation dragOp = [sender draggingSourceOperationMask] & ~NSDragOperationMove;
    BOOL isCopy = [self allowsDownloading] && dragOp == NSDragOperationCopy;
    NSUInteger insertIndex, firstIndex, endIndex;
    NSUInteger dropIndex = NSNotFound;
    FVDropOperation dropOp = FVDropBefore;
    
    // First determine the drop location, drop between rows in column mode, and between columns otherwise
    dropIndex = [self _indexAtPoint:p dropOperation:&dropOp];
    // Check whether the index is not NSNotFound, because the grid cell can be empty
    if (dropIndex == NSNotFound)
        dropOp = FVDropOn;
    
    // We won't reset the drop location info when we propose NSDragOperationNone, because the delegate may want to override our decision, we will reset it at the end
    
    if ([_dropHighlightView dragHasURLs] == NO) {
        // We have to make sure the pasteboard really has a URL here, since most NSStrings aren't valid URLs, but the delegate may accept other types
        dragOp = NSDragOperationNone;
    }
    else if (isCopy) {
        // Should be a no-op
        dragOp = NSDragOperationCopy;
    }
    else if ([[sender draggingSource] isEqual:self]) {
        // invalidate some local drags, otherwise make sure we use a Move operation
        if (FVDropOn == dropOp) {
            // drop on the whole view (add operation) or an icon (replace operation) makes no sense for a local drag, but the delegate may override
            dragOp = NSDragOperationNone;
        } 
        else {
            // inserting inside the block we're dragging doesn't make sense; this does allow dropping a disjoint selection at some locations within the selection; the delegate may override
            insertIndex = FVDropAfter == dropOp ? dropIndex + 1 : dropIndex;
            firstIndex = [_selectionIndexes firstIndex], endIndex = [_selectionIndexes lastIndex] + 1;
            if ([_selectionIndexes containsIndexesInRange:NSMakeRange(firstIndex, endIndex - firstIndex)] &&
                insertIndex >= firstIndex && insertIndex <= endIndex) {
                dragOp = NSDragOperationNone;
            } 
            else {
                dragOp = NSDragOperationMove;
            }
        }
    }
    else {
        dragOp = NSDragOperationLink;
    }
    
    [_dropHighlightView setDropIndex:dropIndex];
    [_dropHighlightView setDropOperation:dropOp];
    
    // we allow the delegate to change the dropIndex and dropOperation as NSTableView does
    if ([[self delegate] respondsToSelector:@selector(fileView:validateDrop:proposedIndex:proposedDropOperation:proposedDragOperation:)])
        dragOp = [[self delegate] fileView:self validateDrop:sender proposedIndex:dropIndex proposedDropOperation:dropOp proposedDragOperation:dragOp];
    
    // make sure we're consistent, also see comment above
    if (dragOp == NSDragOperationNone) {
        [_dropHighlightView setDropIndex:NSNotFound];
        [_dropHighlightView setDropOperation:FVDropAfter];
    }
    
    [_dropHighlightView setNeedsDisplay:YES];
    return dragOp;
}

// this is called as soon as the mouse is moved to start a drag, or enters the window from outside
- (NSDragOperation)draggingEntered:(id <NSDraggingInfo>)sender
{
    if (_dropHighlightView == nil) {
        _dropHighlightView = [[FVDropHighlightView alloc] initWithFrame:[_contentView bounds]];
        [_dropHighlightView setDelegate:self];
        [_contentView addSubview:_dropHighlightView];
    }
    // !!! this is quite expensive to call repeatedly in -draggingUpdated
    [_dropHighlightView setDragHasURLs:FVPasteboardHasURL([sender draggingPasteboard])];
    return [self draggingUpdated:sender];
}

- (void)draggingExited:(id <NSDraggingInfo>)sender
{
    [_dropHighlightView removeFromSuperview];
    _dropHighlightView = nil;
    if (_fvFlags.needsReload)
        [self reloadIcons];
}

// only invoked if performDragOperation returned YES
- (void)concludeDragOperation:(id <NSDraggingInfo>)sender;
{
    [_dropHighlightView removeFromSuperview];
    _dropHighlightView = nil;
}

static NSURL *makeCopyOfFileAtURL(NSURL *fileURL) {
    NSFileManager *fm = [NSFileManager defaultManager];
    NSString *path = [fileURL path];
    NSString *basePath = [path stringByDeletingPathExtension];
    NSString *ext = [path pathExtension];
    NSUInteger i = 0;
    NSString *newPath = nil;
    
    do {
        newPath = [[NSString stringWithFormat:@"%@-%lu", basePath, (unsigned long)++i] stringByAppendingPathExtension:ext];
    } while ([fm fileExistsAtPath:newPath]);
    
    if ([fm copyItemAtPath:path toPath:newPath error:NULL]) {
        return [NSURL fileURLWithPath:newPath];
    } else {
        return nil;
    }
}

- (BOOL)performDragOperation:(id <NSDraggingInfo>)sender
{
    NSPasteboard *pboard = [sender draggingPasteboard];
    NSDragOperation dragOp = [sender draggingSourceOperationMask] & ~NSDragOperationMove;
    BOOL isCopy = [self allowsDownloading] && dragOp == NSDragOperationCopy;
    BOOL isMove = [[sender draggingSource] isEqual:self] && isCopy == NO;
    BOOL didPerform = NO;
    NSArray *draggedURLs = isMove ? nil : FVURLsFromPasteboard(pboard);
    NSArray *allURLs = draggedURLs;
    NSMutableArray *downloads = nil;
    NSUInteger insertIndex = 0;
    NSUInteger dropIndex = [_dropHighlightView dropIndex];
    FVDropOperation dropOp = [_dropHighlightView dropOperation];
    
    if (FVDropBefore == dropOp) {
        insertIndex = dropIndex;
    } else if (FVDropAfter == dropOp) {
        insertIndex = dropIndex + 1;
    } else if (dropIndex == NSNotFound) {
        insertIndex = [self numberOfIcons];
    } else {
        insertIndex = dropIndex;
        if ([allURLs count] > 1)
            allURLs = [NSArray arrayWithObject:[allURLs objectAtIndex:0]];
    }
    
    if (isCopy) {
        NSMutableArray *copiedURLs = [NSMutableArray array];
        NSUInteger i = insertIndex;
        
        downloads = [NSMutableArray array];
        
        for (NSURL *aURL in allURLs) {
            NSURL *realURL = aURL;
            if ([aURL isFileURL])
                realURL = makeCopyOfFileAtURL(aURL);
            else if ([self allowsDownloading])
                [downloads addObject:[NSDictionary dictionaryWithObjectsAndKeys:aURL, @"URL", [NSNumber numberWithUnsignedInteger:i], @"index", nil]];
            if (realURL) {
                [copiedURLs addObject:realURL];
                i++;
            }
        }
        allURLs = copiedURLs;
    }
    
    if (isMove) {
        
        didPerform = [self _moveURLsAtIndexes:_selectionIndexes toIndex:insertIndex forDrop:sender dropOperation:dropOp];
        
    } else if (FVDropBefore == dropOp || FVDropAfter == dropOp || NSNotFound == dropIndex) {
        
        // drop on the whole view
        NSIndexSet *insertSet = [NSIndexSet indexSetWithIndexesInRange:NSMakeRange(insertIndex, [allURLs count])];
        didPerform = [self _insertURLs:allURLs atIndexes:insertSet forDrop:sender dropOperation:dropOp];
        
    }
    else {
        // we're targeting a particular cell, make sure that cell is a legal replace operation
        
        NSURL *aURL = [allURLs lastObject];
        
        // only drop a single file on a given cell!
        
        if (nil == aURL && [[pboard types] containsObject:NSFilenamesPboardType]) {
            aURL = [NSURL fileURLWithPath:[[pboard propertyListForType:NSFilenamesPboardType] lastObject]];
        }
        if (aURL)
            didPerform = [self _replaceURLAtIndex:dropIndex withURL:aURL forDrop:sender dropOperation:dropOp];
    }
    
    if ([downloads count]) {
        for (NSDictionary *dl in downloads) {
            NSUInteger anIndex = [[dl objectForKey:@"index"] unsignedIntegerValue];
            NSURL *aURL = [dl objectForKey:@"URL"];
            if (anIndex < [self numberOfIcons] && [aURL isEqual:[self URLAtIndex:anIndex]])
                [self _downloadURLAtIndex:anIndex replace:YES];
        }
    }
    
    // if we return NO, concludeDragOperation doesn't get called
    [_dropHighlightView removeFromSuperview];
    _dropHighlightView = nil;
    
    // reload is handled in concludeDragOperation:
    return didPerform;
}

#pragma mark Event handling

- (BOOL)acceptsFirstResponder { return YES; }

- (BOOL)canBecomeKeyView { return YES; }

- (void)scrollWheel:(NSEvent *)event
{
    // Run in NSEventTrackingRunLoopMode for scroll wheel events, in order to avoid continuous tracking/tooltip rect resets while scrolling.
    while ((event = [NSApp nextEventMatchingMask:NSEventMaskScrollWheel untilDate:[NSDate dateWithTimeIntervalSinceNow:0.5] inMode:NSEventTrackingRunLoopMode dequeue:YES]))
        [super scrollWheel:event];
}

- (void)_updateButtonsForIcon:(FVIcon *)anIcon;
{
    NSUInteger curPage = [anIcon currentPageIndex];
    [_leftArrow setEnabled:curPage != 1];
    [_rightArrow setEnabled:curPage != [anIcon pageCount]];
}

- (void)_redisplayIconAfterPageChanged:(FVIcon *)anIcon
{
    [self _updateButtonsForIcon:anIcon];
    NSUInteger r, c;
    // _getGridRow should always succeed; either arrow frame would work here, since both are in the same icon
    if ([self _getGridRow:&r column:&c atPoint:[_leftArrow frame].origin]) {
        NSSize size = [self respondsToSelector:@selector(convertSizeToBacking:)] ? [self convertSizeToBacking:_iconSize] : _iconSize;
        // render immediately so the placeholder path doesn't draw
        if ([anIcon needsRenderForSize:size])
            [anIcon renderForSize:size];
        [self _setNeedsDisplayForIconInRow:r column:c];
    }    
}

- (void)arrowAction:(id)sender
{
    FVIcon *anIcon = [[sender cell] representedObject];
    if (anIcon) {
        if ([[sender cell] tag] == FVArrowRight)
            [anIcon showNextPage];
        else
            [anIcon showPreviousPage];
        [self _redisplayIconAfterPageChanged:anIcon];
    }
}

- (void)_showArrowsForIconAtIndex:(NSUInteger)anIndex
{
    // this can happen if we screwed up in managing cursor rects
    NSParameterAssert(anIndex < [self numberOfIcons]);
    NSRect iconRect = [self _rectOfIconAtIndex:anIndex];
    
    if (NSIsEmptyRect(iconRect) == NO) {
    
        FVIcon *anIcon = [self iconAtIndex:anIndex];
        
        if ([anIcon pageCount] > 1) {
            
            if (_leftArrow == nil) {
                _leftArrow = [[FVArrowButton alloc] init];
                [[_leftArrow cell] setTag:FVArrowLeft];
                [_leftArrow setTarget:self];
                [_leftArrow setAction:@selector(arrowAction:)];
                
                _rightArrow = [[FVArrowButton alloc] init];
                [[_rightArrow cell] setTag:FVArrowRight];
                [_rightArrow setTarget:self];
                [_rightArrow setAction:@selector(arrowAction:)];
            }
            
            if ([_leftArrow alphaValue] > 0.0 && anIcon != [[_leftArrow cell] representedObject]) {
                [_leftArrow setAlphaValue:0.0];
                [_rightArrow setAlphaValue:0.0];
            }
        
            // determine a min/max size for the arrow buttons
            CGFloat side, sep;
            side = round(0.2 * NSHeight(iconRect));
            side = fmax(fmin(side, 32.0), 10.0);
            sep = fmin(0.5 * side - 4.0, 4.0);
            // 2 pixels between arrows horizontally, and 4 pixels between bottom of arrow and bottom of iconRect
            NSRect arrowFrame = NSMakeRect(ceil(NSMidX(iconRect) + 0.5 * sep), NSMaxY(iconRect) - side - sep, side, side);
            [_rightArrow setFrame:arrowFrame];
            arrowFrame.origin.x -= side + sep;
            [_leftArrow setFrame:arrowFrame];
            
            [[_leftArrow cell] setRepresentedObject:anIcon];
            [[_rightArrow cell] setRepresentedObject:anIcon];
            
            // set enabled states
            [self _updateButtonsForIcon:anIcon];  
            
            [self addSubview:_leftArrow];
            [self addSubview:_rightArrow];
            
            if ([_leftArrow alphaValue] < 1.0) {
                [NSAnimationContext runAnimationGroup:^(NSAnimationContext *context){
                    [context setTimingFunction:[CAMediaTimingFunction functionWithName:kCAMediaTimingFunctionEaseInEaseOut]];
                    [[_leftArrow animator] setAlphaValue:1.0];
                    [[_rightArrow animator] setAlphaValue:1.0];
                } completionHandler:^{}];
            }
        }
    }
}

- (void)_hideArrows
{
    if ([[_leftArrow cell] representedObject]) {
        [[_leftArrow cell] setRepresentedObject:nil];
        [[_rightArrow cell] setRepresentedObject:nil];
        [NSAnimationContext runAnimationGroup:^(NSAnimationContext *context){
            [context setTimingFunction:[CAMediaTimingFunction functionWithName:kCAMediaTimingFunctionEaseInEaseOut]];
            [[_leftArrow animator] setAlphaValue:0.0];
            [[_rightArrow animator] setAlphaValue:0.0];
        } completionHandler:^{
            if ([[_leftArrow cell] representedObject] == nil) {
                [_leftArrow removeFromSuperview];
                [_rightArrow removeFromSuperview];
            }
        }];
    }
}

- (void)mouseEntered:(NSEvent *)event;
{
    NSTrackingArea *area = [event trackingArea];
    
    if ([_trackingAreas containsObject:area]) {
        NSRect rect = [area rect];
        NSUInteger idx = [self _indexAtPoint:NSMakePoint(NSMidX(rect), NSMidY(rect))];
        if (idx != NSNotFound)
            [self _showArrowsForIconAtIndex:idx];
    } else if (_fvFlags.displayMode == FVDisplayModeGrid && ([area isEqual:_topSliderArea] || [area isEqual:_bottomSliderArea])) {
        
        if ([_sliderWindow parentWindow] == nil) {
            NSRect sliderRect = [area isEqual:_bottomSliderArea] ? [self _bottomSliderRect] : [self _topSliderRect];
            sliderRect = [self convertRect:sliderRect toView:nil];
#if defined(MAC_OS_X_VERSION_10_7) && MAC_OS_X_VERSION_MIN_REQUIRED >= MAC_OS_X_VERSION_10_7
            sliderRect = [[self window] convertRectToScreen:sliderRect];
#else
            sliderRect.origin = [[self window] convertBaseToScreen:sliderRect.origin];
#endif
            // looks cool to use -animator here, but makes it hard to hit...
            if (NSEqualRects([[self _sliderWindow] frame], sliderRect) == NO)
                [_sliderWindow setFrame:sliderRect display:NO];
            
            [_sliderWindow fadeIn:self];
            [[self window] addChildWindow:_sliderWindow ordered:NSWindowAbove];
#if defined(MAC_OS_X_VERSION_10_9) && MAC_OS_X_VERSION_MAX_ALLOWED >= MAC_OS_X_VERSION_10_9
            if (floor(NSAppKitVersionNumber) > NSAppKitVersionNumber10_8)
                NSAccessibilityPostNotificationWithUserInfo(NSAccessibilityUnignoredAncestor(self), NSAccessibilityLayoutChangedNotification, [NSDictionary dictionaryWithObjectsAndKeys:NSAccessibilityUnignoredChildren([NSArray arrayWithObjects:_sliderWindow, nil]), NSAccessibilityUIElementsKey, nil]);
#endif
        }
    }
    
    // !!! calling this before adding buttons seems to disable the tooltip on 10.4; what does it do on 10.5?
    [super mouseEntered:event];
}

- (void)mouseExited:(NSEvent *)event;
{
    [super mouseExited:event];
    [self _hideArrows];
}

- (void)_openURLs:(NSArray *)URLs
{
    for (NSURL *aURL in URLs) {
        if ([FVIcon isMissingFileURL:aURL] == NO &&
            ([[self delegate] respondsToSelector:@selector(fileView:shouldOpenURL:)] == NO ||
             [[self delegate] fileView:self shouldOpenURL:aURL] == YES))
            [[NSWorkspace sharedWorkspace] openURL:aURL];
    }
}

- (NSString *)view:(NSView *)view stringForToolTip:(NSToolTipTag)tag point:(NSPoint)point userData:(void *)userData
{
    NSUInteger i = (NSUInteger)userData;
    BOOL isTitle = NO;
    if (i >= [self numberOfIcons]) {
        i = i % [self numberOfIcons];
        isTitle = YES;
    }
    
    NSURL *theURL = [self URLAtIndex:i];
    NSString *name = nil;
    if ([theURL isFileURL]) {
        [theURL getResourceValue:&name forKey:NSURLLocalizedNameKey error:NULL];
        if (name == nil)
            name = [theURL lastPathComponent];
    } else if ([FVIcon isMissingFileURL:theURL]) {
        name = [theURL lastPathComponent];
    } else {
#if defined(MAC_OS_X_VERSION_10_9) && MAC_OS_X_VERSION_MIN_REQUIRED >= MAC_OS_X_VERSION_10_9
        name = [[theURL absoluteString] stringByRemovingPercentEncoding];
#else
        name = [[theURL absoluteString] stringByReplacingPercentEscapesUsingEncoding:NSUTF8StringEncoding];
#endif
    }
    if (isTitle && [_dataSource respondsToSelector:@selector(fileView:subtitleAtIndex:)]) {
        NSString *subtitle = [self subtitleAtIndex:i];
        if (subtitle)
            name = [name stringByAppendingFormat:@"\n%@", subtitle];
    }
    return name;
}

// this method and shouldDelayWindowOrderingForEvent: are overriden to allow dragging from the view without making our window key
- (BOOL)acceptsFirstMouse:(NSEvent *)event
{
    return ([self _indexAtPoint:[self convertPoint:[event locationInWindow] fromView:nil]] != NSNotFound);
}

- (BOOL)shouldDelayWindowOrderingForEvent:(NSEvent *)event
{
    return ([self _indexAtPoint:[self convertPoint:[event locationInWindow] fromView:nil]] != NSNotFound);
}

- (void)keyDown:(NSEvent *)event
{
    NSString *chars = [event characters];
    if ([chars length] == 0) {
        // no character, so pass it to the next responder
        [super keyDown:event];
    } else if ([chars characterAtIndex:0] == 0x0020) {
        if (([event modifierFlags] & NSEventModifierFlagShift) != 0)
            [[self enclosingScrollView] pageUp:self];
        else
            [[self enclosingScrollView] pageDown:self];
    } else {
        [self interpretKeyEvents:[NSArray arrayWithObject:event]];
    }
}

- (void)mouseDown:(NSEvent *)event
{
    _fvFlags.isMouseDown = YES;
    
    NSPoint p = [event locationInWindow];
    p = [self convertPoint:p fromView:nil];
    _lastMouseDownLocInView = p;

    NSUInteger flags = [event modifierFlags];
    NSUInteger r, c, i;
    
    // mark this icon for highlight if necessary
    if ([self _getGridRow:&r column:&c atPoint:p]) {
        
        // remember _indexForGridRow:column: returns NSNotFound if you're in an empty slot of an existing row/column, but that's a deselect event so we still need to remove all selection indexes and mark for redisplay
        i = [self _indexForGridRow:r column:c];
        
        NSMutableIndexSet *newSelection = nil;
        
        if ([_selectionIndexes containsIndex:i] == NO) {
            
            // deselect all if modifier key was not pressed, or i == NSNotFound
            if ((flags & (NSEventModifierFlagCommand | NSEventModifierFlagShift)) == 0 || NSNotFound == i)
                newSelection = [[NSMutableIndexSet alloc] init];
            else
                newSelection = [_selectionIndexes mutableCopy];
            
            // if there's an icon in this cell, add to the current selection (which we may have just reset)
            if (NSNotFound != i) {
                // add a single index for an unmodified or cmd-click
                // add a single index for shift click only if there is no current selection
                if ((flags & NSEventModifierFlagShift) == 0 || [newSelection count] == 0) {
                    [newSelection addIndex:i];
                }
                else if ((flags & NSEventModifierFlagShift) != 0) {
                    // Shift-click extends by a region; this is equivalent to iPhoto's grid view.  Finder treats shift-click like cmd-click in icon view, but we have a fixed layout, so this behavior is convenient and will be predictable.
                    
                    // at this point, we know that [_selectionIndexes count] > 0
                    NSParameterAssert([newSelection count]);
                    
                    NSUInteger start = [newSelection firstIndex];
                    NSUInteger end = [newSelection lastIndex];

                    if (i < start) {
                        [newSelection addIndexesInRange:NSMakeRange(i, start - i)];
                    }
                    else if (i > end) {
                        [newSelection addIndexesInRange:NSMakeRange(end + 1, i - end)];
                    }
                    else if (NSNotFound != _lastClickedIndex) {
                        // This handles the case of clicking in a deselected region between two selected regions.  We want to extend from the last click to the current one, instead of randomly picking an end to start from.
                        if (_lastClickedIndex > i)
                            [newSelection addIndexesInRange:NSMakeRange(i, _lastClickedIndex - i)];
                        else
                            [newSelection addIndexesInRange:NSMakeRange(_lastClickedIndex + 1, i - _lastClickedIndex)];
                    }
                }
            }
        }
        else if ((flags & NSEventModifierFlagCommand) != 0) {
            // cmd-clicked a previously selected index, so remove it from the selection
            newSelection = [_selectionIndexes mutableCopy];
            [newSelection removeIndex:i];
        }
        
        if (newSelection) {
            [self _setSelectionIndexes:newSelection];
        }
        
        // always reset this
        _lastClickedIndex = i;
        
        // change selection first, as Finder does
        if ([event clickCount] > 1 && i != NSNotFound) {
            if (flags & NSEventModifierFlagOption) {
                NSURL *aURL = [self URLAtIndex:i];
                if (aURL && NO == [FVIcon isMissingFileURL:aURL])
                    [self _previewURL:aURL forIconInRect:[self _rectOfIconInRow:r column:c]];
            } else {
                [self openSelectedURLs:self];
            }
        }
        
    }
    else if ([_selectionIndexes count]) {
        // deselect all, since we had a previous selection and clicked on a non-icon area
        [self _setSelectionIndexes:[NSIndexSet indexSet]];
    }
    else {
        [super mouseDown:event];
    }    
}

static NSRect _rectWithCorners(const NSPoint aPoint, const NSPoint bPoint) {
    NSRect rect;
    rect.origin.x = fmin(aPoint.x, bPoint.x);
    rect.origin.y = fmin(aPoint.y, bPoint.y);
    rect.size.width = fmax(3.0, fmax(aPoint.x, bPoint.x) - NSMinX(rect));
    rect.size.height = fmax(3.0, fmax(aPoint.y, bPoint.y) - NSMinY(rect));
    return rect;
}

- (NSIndexSet *)_allIndexesInRubberBandRect:(NSRect)rect
{
    NSMutableIndexSet *indexSet = [NSMutableIndexSet indexSet];
    
    // do a fast check to avoid hit testing every icon in the grid
    NSRange rowRange, columnRange;
    [self _getRangeOfRows:&rowRange columns:&columnRange inRect:rect];
            
    // this is a useful test to see exactly what _getRangeOfRows:columns:inRect: is giving us
    /*
     // _indexForGridRow:column: returns NSNotFound if we're in a short row (empty column)
     NSUInteger iMin = [self _indexForGridRow:rowRange.location column:columnRange.location];
     if (NSNotFound == iMin)
     iMin = 0;
     
     NSUInteger i, j = iMin, nc = [self numberOfColumns];
     for (i = 0; i < rowRange.length; i++) {
         [indexSet addIndexesInRange:NSMakeRange(j, columnRange.length)];
         j += nc;
     }
     return indexSet;
    */
    
    NSUInteger r, rMax = NSMaxRange(rowRange);
    NSUInteger c, cMax = NSMaxRange(columnRange);
    
    NSUInteger idx;
    
    // now iterate each row/column to see if it intersects the rect
    for (r = rowRange.location; r < rMax; r++) 
    {
        for (c = columnRange.location; c < cMax; c++) 
        {    
            if (NSIntersectsRect([self _rectOfIconInRow:r column:c], rect)) {
                idx = [self _indexForGridRow:r column:c];
                if (NSNotFound != idx)
                    [indexSet addIndex:idx];
            }
        }
    }
    
    return indexSet;
}

- (void)mouseUp:(NSEvent *)event
{
    _fvFlags.isMouseDown = NO;
    if (_rubberBandView) {
        [_rubberBandView removeFromSuperview];
        _rubberBandView = nil;
    }
}

- (void)mouseDragged:(NSEvent *)event
{
    // in mouseDragged:, we're either tracking an arrow button, drawing a rubber band selection, or initiating a drag
    
    NSPoint p = [self convertPoint:[event locationInWindow] fromView:nil];
    NSUInteger i = [self _indexAtPoint:p];
    
    // _fvFlags.isMouseDown tells us if the mouseDown: event originated in this view; if not, just ignore it
    if (_fvFlags.isMouseDown == NO)
        return;
    
    if (nil == _rubberBandView && NSNotFound != i) {
        // No previous rubber band selection, so check to see if we're dragging an icon at this point.
        // The condition is also false when we're getting a repeated call to mouseDragged: for rubber band drawing.
        
        NSIndexSet *selectionIndexes = nil;
                
        // we may have a selection based on a previous rubber band, but only use that if we dragged one of the icons in it
        selectionIndexes = [self selectionIndexes];
        if ([selectionIndexes containsIndex:i] == NO) {
            selectionIndexes = nil;
            [self _setSelectionIndexes:[NSIndexSet indexSet]];
        }
        
        // not using a rubber band, so select and use the clicked URL if available (mouseDown: should have already done this)
        if (0 == [selectionIndexes count] && NSNotFound != i) {
            selectionIndexes = [NSIndexSet indexSetWithIndex:i];
            [self _setSelectionIndexes:selectionIndexes];
        }
        
        // if we have anything to drag, start a drag session
        if ([selectionIndexes count]) {
            
            // add all URLs (file and other schemes)
            // Finder will create weblocs for us unless schemes are mixed (gives a stupid file busy error message)
            
            [self dragSelectionForEvent:event];
            
            [self _hideArrows];
        }
        else {
            [super mouseDragged:event];
        }
        
    }
    else {   
        
        // no icons to drag, so we must draw the rubber band rectangle
        NSRect rubberBandRect = NSIntersectionRect(_rectWithCorners(_lastMouseDownLocInView, p), [self bounds]);
        [self _setSelectionIndexes:[self _allIndexesInRubberBandRect:rubberBandRect]];
        if (_rubberBandView == nil)
            _rubberBandView = [[FVRubberBandView alloc] initWithFrame:NSZeroRect];
#if !defined(MAC_OS_X_VERSION_10_7) || MAC_OS_X_VERSION_MIN_REQUIRED < MAC_OS_X_VERSION_10_7
        if (NO == [self respondsToSelector:@selector(backingAlignedRect:options:)])
            rubberBandRect = [self centerScanRect:NSInsetRect(rubberBandRect, 0.5, 0.5)];
        else
#endif
        rubberBandRect = [self backingAlignedRect:rubberBandRect options:NSAlignMinXInward | NSAlignMaxXInward | NSAlignMinYInward | NSAlignMaxYInward];
        [_rubberBandView setFrame:rubberBandRect];
        if ([_rubberBandView superview] == nil)
            [_contentView addSubview:_rubberBandView];
        [self autoscroll:event];
        [super mouseDragged:event];
    }
}

- (void)magnifyWithEvent:(NSEvent *)theEvent;
{
    CGFloat dz = [theEvent deltaZ];
    dz = dz > 0 ? fmin(0.2, dz) : fmax(-0.2, dz);
    [self _setIconScale:fmax(0.1, [self iconScale] + 0.5 * dz)];
}

#pragma mark User interaction

- (void)scrollItemAtIndexToVisible:(NSUInteger)anIndex
{
    NSRect rect = [self _rectOfIconAtIndex:anIndex];
    if (NSIsEmptyRect(rect) == NO)
        [self scrollRectToVisible:rect];
}

// override to select the first or last item when (back)tabbing into the file view
- (BOOL)becomeFirstResponder {
    if ([super becomeFirstResponder]) {
        if (YES) {
            NSUInteger idx = NSNotFound, numIcons = [self numberOfIcons];
            if (numIcons > 0) {
                switch ([[self window] keyViewSelectionDirection]) {
                    case NSSelectingNext:
                        idx = 0;
                        break;
                    case NSSelectingPrevious:
                        idx = numIcons - 1;
                        break;
                    default:
                        break;
                }
                if (idx != NSNotFound) {
                    [self scrollItemAtIndexToVisible:idx];
                    [self _setSelectionIndexes:[NSIndexSet indexSetWithIndex:idx]];
                }
            }
        }
        return YES;
    } else {
        return NO;
    }
}

- (void)moveUp:(id)sender;
{
    NSUInteger curIdx = [_selectionIndexes firstIndex];
    NSUInteger next = (NSNotFound == curIdx || curIdx < [self numberOfColumns]) ? 0 : curIdx - [self numberOfColumns];
    if (next >= [self numberOfIcons]) {
        NSBeep();
    }
    else {
        [self scrollItemAtIndexToVisible:next];
        [self _setSelectionIndexes:[NSIndexSet indexSetWithIndex:next]];
    }
}

- (void)moveDown:(id)sender;
{
    NSUInteger curIdx = [_selectionIndexes firstIndex];
    NSUInteger next = NSNotFound == curIdx ? 0 : curIdx + [self numberOfColumns];
    if ([self numberOfIcons] == 0) {
        NSBeep();
    }
    else {
        if (next >= [self numberOfIcons])
            next = [self numberOfIcons] - 1;

        [self scrollItemAtIndexToVisible:next];
        [self _setSelectionIndexes:[NSIndexSet indexSetWithIndex:next]];
    }
}

- (void)moveRight:(id)sender;
{
    [self selectNextIcon:self];
}

- (void)moveLeft:(id)sender;
{
    [self selectPreviousIcon:self];
}

- (void)insertTab:(id)sender;
{
    NSUInteger curIdx = [_selectionIndexes lastIndex], numIcons = [self numberOfIcons];
    
    if (numIcons > 0 && curIdx != numIcons - 1)
        [self selectNextIcon:self];
    else
        [[self window] selectNextKeyView:self]; 
}

- (void)insertBacktab:(id)sender;
{
    NSUInteger curIdx = [_selectionIndexes firstIndex];
    
    if ([self numberOfIcons] > 0 && curIdx != 0)
        [self selectPreviousIcon:self];
    else
        [[self window] selectPreviousKeyView:self]; 
}

- (void)moveToBeginningOfLine:(id)sender;
{
    if ([_selectionIndexes count] == 1) {
        FVIcon *anIcon = [self iconAtIndex:[_selectionIndexes firstIndex]];
        if ([anIcon currentPageIndex] > 1) {
            [anIcon showPreviousPage];
            [self _redisplayIconAfterPageChanged:anIcon];
        }
    }
}

- (void)moveToEndOfLine:(id)sender;
{
    if ([_selectionIndexes count] == 1) {
        FVIcon *anIcon = [self iconAtIndex:[_selectionIndexes firstIndex]];
        if ([anIcon currentPageIndex] < [anIcon pageCount]) {
            [anIcon showNextPage];
            [self _redisplayIconAfterPageChanged:anIcon];
        }
    }
}

- (void)moveToBeginningOfDocument:(id)sender;
{
    if ([_selectionIndexes count] == 1) {
        FVIcon *anIcon = [self iconAtIndex:[_selectionIndexes firstIndex]];
        if ([anIcon currentPageIndex] > 1) {
            [anIcon showFirstPage];
            [self _redisplayIconAfterPageChanged:anIcon];
        }
    }
}

- (void)moveToEndOfDocument:(id)sender;
{
    if ([_selectionIndexes count] == 1) {
        FVIcon *anIcon = [self iconAtIndex:[_selectionIndexes firstIndex]];
        if ([anIcon currentPageIndex] < [anIcon pageCount]) {
            [anIcon showLastPage];
            [self _redisplayIconAfterPageChanged:anIcon];
        }
    }
}

- (void)insertNewline:(id)sender;
{
    if ([_selectionIndexes count])
        [self openSelectedURLs:sender];
}

- (void)deleteForward:(id)sender;
{
    [self delete:self];
}

- (void)deleteBackward:(id)sender;
{
    [self delete:self];
}

- (void)scrollToBeginningOfDocument:(id)sender {
    NSRect bounds = [self bounds];
    [self scrollRectToVisible:NSMakeRect(NSMinX(bounds), NSMinY(bounds), 1.0, 1.0)];
}

- (void)scrollToEndOfDocument:(id)sender {
    NSRect bounds = [self bounds];
    [self scrollRectToVisible:NSMakeRect(NSMaxX(bounds) - 1.0, NSMaxY(bounds) - 1.0, 1.0, 1.0)];
}

- (void)scrollPageUp:(id)sender {
    [[self enclosingScrollView] pageUp:sender];
}

- (void)scrollPageDown:(id)sender {
    [[self enclosingScrollView] pageDown:sender];
}

- (void)_selectFirstVisibleIcon {
    NSRect rect = [self visibleRect];
    NSRange rowRange, columnRange;
    
    [self _getRangeOfRows:&rowRange columns:&columnRange inRect:[self visibleRect]];
    
    NSUInteger r, rMax = NSMaxRange(rowRange);
    NSUInteger c, cMax = NSMaxRange(columnRange);
    NSUInteger idx;
    
    // now iterate each row/column to see if it intersects the rect
    for (r = rowRange.location; r < rMax; r++)  {
        for (c = columnRange.location; c < cMax; c++) {    
            if (NSIntersectsRect([self _rectOfIconInRow:r column:c], rect)) {
                idx = [self _indexForGridRow:r column:c];
                if (NSNotFound != idx) {
                    [self _setSelectionIndexes:[NSIndexSet indexSetWithIndex:idx]];
                    return;
                }
            }
        }
    }
}

- (void)pageUp:(id)sender {
    [[self enclosingScrollView] pageUp:sender];
    [self _selectFirstVisibleIcon];
}

- (void)pageDown:(id)sender {
    [[self enclosingScrollView] pageDown:sender];
    [self _selectFirstVisibleIcon];
}

- (void)changeFont:(id)sender {
    if (_fvFlags.displayMode != FVDisplayModeGrid) {
        NSBeep();
        return;
    }
    switch ([sender currentFontAction]) {
        case NSSizeUpFontAction:
            if ([self iconScale] < [self maxIconScale])
                [self zoomIn:sender];
            else
                NSBeep();
            break;
        case NSSizeDownFontAction:
            if ([self iconScale] > [self minIconScale])
                [self zoomOut:sender];
            else
                NSBeep();
            break;
        default:
            break;
    }
}

// scrollRectToVisible doesn't scroll the entire rect to visible
- (BOOL)scrollRectToVisible:(NSRect)aRect
{
    NSRect visibleRect = [self visibleRect];
    BOOL didScroll = NO;
    if (NSContainsRect(visibleRect, aRect) == NO) {
        
        CGFloat heightDifference = NSHeight(visibleRect) - NSHeight(aRect);
        if (heightDifference > 0) {
            // scroll to a rect equal in height to the visible rect but centered on the selected rect
            aRect = NSInsetRect(aRect, 0.0, -(heightDifference / 2.0));
        } else {
            // force the top of the selectionRect to the top of the view
            aRect.size.height = NSHeight(visibleRect);
        }
        didScroll = [super scrollRectToVisible:aRect];
    }
    return didScroll;
}  

- (IBAction)selectPreviousIcon:(id)sender;
{
    NSUInteger curIdx = [_selectionIndexes firstIndex];
    NSUInteger previous = NSNotFound, numIcons = [self numberOfIcons];
    
    if (numIcons > 0) {
        if (NSNotFound != curIdx && curIdx > 0)
            previous = curIdx - 1;
        else
            previous = numIcons - 1;
        
        [self scrollItemAtIndexToVisible:previous];
        [self _setSelectionIndexes:[NSIndexSet indexSetWithIndex:previous]];
    }
}

- (IBAction)selectNextIcon:(id)sender;
{
    NSUInteger curIdx = [_selectionIndexes lastIndex];
    NSUInteger next = NSNotFound, numIcons = [self numberOfIcons];
    
    if (numIcons > 0) {
        if (NSNotFound != curIdx && curIdx + 1 < numIcons) 
            next = curIdx + 1;
        else
            next = 0;
        
        [self scrollItemAtIndexToVisible:next];
        [self _setSelectionIndexes:[NSIndexSet indexSetWithIndex:next]];
    }
}

- (IBAction)revealInFinder:(id)sender
{
    [[NSWorkspace sharedWorkspace] selectFile:[[[self _selectedURLs] lastObject] path] inFileViewerRootedAtPath:@""];
}

- (IBAction)openSelectedURLs:(id)sender
{
    [self _openURLs:[self _selectedURLs]];
}

- (IBAction)zoomIn:(id)sender;
{
    [self _setIconScale:fmin([self maxIconScale], [self iconScale] * sqrt(2.0))];
}

- (IBAction)zoomOut:(id)sender;
{
    [self _setIconScale:fmax([self minIconScale], [self iconScale] * sqrt(0.5))];
}

- (IBAction)displayGrid:(id)sender;
{
    [self _setDisplayMode:FVDisplayModeGrid];
}

- (IBAction)displayColumn:(id)sender;
{
    [self _setDisplayMode:FVDisplayModeColumn];
}

- (IBAction)displayRow:(id)sender;
{
    [self _setDisplayMode:FVDisplayModeRow];
}

- (IBAction)previewAction:(id)sender;
{
    if (_fvFlags.controllingSharedPreviewer || _fvFlags.controllingQLPreviewPanel) {
        [self _stopPreviewing];
    }
    else if ([_selectionIndexes count] == 1) {
        NSRect rect = [self _rectOfIconAtIndex:[_selectionIndexes lastIndex]];
        [self _previewURL:[[self _selectedURLs] lastObject] forIconInRect:rect];
    }
    else {
        [self _previewURLs:[self _selectedURLs]];
    }
}

- (IBAction)delete:(id)sender;
{
    if (NO == [self isEditable] || NO == [self _deleteURLsAtIndexes:_selectionIndexes])
        NSBeep();
}

- (IBAction)selectAll:(id)sender;
{
    [self _setSelectionIndexes:[NSIndexSet indexSetWithIndexesInRange:NSMakeRange(0, [self numberOfIcons])]];
}

- (IBAction)deselectAll:(id)sender;
{
    [self _setSelectionIndexes:[NSIndexSet indexSet]];
}

- (IBAction)copy:(id)sender;
{
    NSPasteboard *pboard = [NSPasteboard generalPasteboard];
    if (NO == FVWriteURLsToPasteboard(pboard, [self _selectedURLs]))
        NSBeep();
}

- (IBAction)cut:(id)sender;
{
    [self copy:sender];
    [self delete:sender];
}

- (IBAction)paste:(id)sender;
{
    if ([self isEditable]) {
        NSArray *URLs = FVURLsFromPasteboard([NSPasteboard generalPasteboard]);
        if ([URLs count] == 0 || NO == [self _insertURLs:URLs atIndexes:[NSIndexSet indexSetWithIndexesInRange:NSMakeRange([self numberOfIcons], [URLs count])] forDrop:nil dropOperation:FVDropOn])
            NSBeep();
    }
    else NSBeep();
}

- (IBAction)reloadSelectedIcons:(id)sender;
{
    [[self iconsAtIndexes:[self selectionIndexes]] makeObjectsPerformSelector:@selector(recache)];
    // ensure consistency between URL and icon, since this will require re-reading the URL from disk/net
    [self reloadIcons];
}

#pragma mark Context menu

- (BOOL)validateMenuItem:(NSMenuItem *)anItem
{
    NSURL *aURL = [[self _selectedURLs] lastObject];  
    SEL action = [anItem action];
    
    // generally only check this for actions that are dependent on single selection
    BOOL isMissing = [FVIcon isMissingFileURL:aURL];
    BOOL isEditable = [self isEditable];
    NSUInteger selectionCount = [_selectionIndexes count];
    
    if (action == @selector(zoomIn:)) {
        return _fvFlags.displayMode == FVDisplayModeGrid && [self iconScale] < [self maxIconScale];
    } else if (action == @selector(zoomOut:)) {
        return _fvFlags.displayMode == FVDisplayModeGrid && [self iconScale] > [self minIconScale];
    } else if (action == @selector(displayGrid:)) {
        [anItem setState:_fvFlags.displayMode == FVDisplayModeGrid ? NSOnState : NSOffState];
        return YES;
    } else if (action == @selector(displayColumn:)) {
        [anItem setState:_fvFlags.displayMode == FVDisplayModeColumn ? NSOnState : NSOffState];
        return YES;
    } else if (action == @selector(displayRow:)) {
        [anItem setState:_fvFlags.displayMode == FVDisplayModeRow ? NSOnState : NSOffState];
        return YES;
    } else if (action == @selector(revealInFinder:)) {
        return [aURL isFileURL] && [_selectionIndexes count] == 1 && NO == isMissing;
    } else if (action == @selector(openSelectedURLs:) || action == @selector(copy:)) {
        return selectionCount > 1 || (selectionCount == 1 && NO == isMissing);
    } else if (action == @selector(delete:) || action == @selector(cut:)) {
        return isEditable && selectionCount > 0;
    } else if (action == @selector(selectAll:)) {
        return ([self numberOfIcons] > 0);
    } else if (action == @selector(previewAction:)) {
        return selectionCount > 1 || (selectionCount == 1 && NO == isMissing);
    } else if (action == @selector(paste:)) {
        return isEditable;
    } else if (action == @selector(submenuAction:)) {
        return selectionCount > 1 || (selectionCount == 1 && [aURL isFileURL]);
    } else if (action == @selector(changeFinderLabel:) || [anItem tag] == FVChangeLabelMenuItemTag) {
        
        BOOL enabled = NO;
        NSInteger state = NSOffState;

        // if multiple selection, enable unless all the selected URLs are missing or non-files
        if (selectionCount > 1) {
            for (NSURL *url in [self _selectedURLs]) {
                // if we find a single file URL that isn't the missing file URL, enable the menu
                if ([FVIcon isMissingFileURL:url] == NO && [url isFileURL])
                    enabled = YES;
            }
        }
        else if (selectionCount == 1 && NO == isMissing && [aURL isFileURL]) {
            
            NSInteger label = [FVFinderLabel finderLabelForURL:aURL];
            // 10.4
            if (label == [anItem tag])
                state = NSOnState;
            
            // 10.5+
            if ([anItem respondsToSelector:@selector(setView:)])
                [(FVColorMenuView *)[anItem view] selectLabel:label];
            
            enabled = YES;
        }
        
        // no effect on menu items with a custom view
        [anItem setState:state];
        return enabled;
    }
    else if (action == @selector(downloadSelectedLink:) || action == @selector(downloadCopyOfSelectedLink:)) {
        if ([self allowsDownloading]) {
            BOOL alreadyDownloading = nil != [_progressIndicators objectForKey:aURL];
            // don't check reachability; just handle the error if it fails
            return isMissing == NO && isEditable && selectionCount == 1 && [aURL isFileURL] == NO && FALSE == alreadyDownloading;
        } else return NO;
    }
    else if (action == @selector(reloadSelectedIcons:)) {
        return selectionCount > 0;
    }
    
    // need to handle print: and other actions
    return (action && [self respondsToSelector:action]);
}

- (NSMenu *)menuForIconAtIndex:(NSUInteger)idx
{
    NSMenu *menu = [[[self class] defaultMenu] copy];
    
    // Finder changes selection only if the clicked item isn't in the current selection
    if (menu && NO == [_selectionIndexes containsIndex:idx])
        [self _setSelectionIndexes:idx == NSNotFound ? [NSIndexSet indexSet] : [NSIndexSet indexSetWithIndex:idx]];

    // remove disabled items and double separators
    NSUInteger i = [menu numberOfItems];
    BOOL wasSeparator = YES;
    while (i--) {
        NSMenuItem *menuItem = [menu itemAtIndex:i];
        if ([menuItem tag] == FVChangeLabelMenuItemTag && [menuItem respondsToSelector:@selector(setView:)])
            [(FVColorMenuView *)[menuItem view] setTarget:self];
        if ([menuItem isSeparatorItem]) {
            // see if this is a double separator, if so remove it
            if (wasSeparator)
                [menu removeItemAtIndex:i];
            wasSeparator = YES;
        } else if ([self validateMenuItem:menuItem]) {
            if ([menuItem submenu] && [self validateMenuItem:[[menuItem submenu] itemAtIndex:0]] == NO) {
                // disabled submenu item
                [menu removeItemAtIndex:i];
            } else {
                // valid menu item, keep it, and it wasn't a separator
                wasSeparator = NO;
            }
        } else {
            // disabled menu item
            [menu removeItemAtIndex:i];
        }
    }
    // remove a separator at index 0
    if ([menu numberOfItems] > 0 && [[menu itemAtIndex:0] isSeparatorItem])
        [menu removeItemAtIndex:0];
        
    if ([[self delegate] respondsToSelector:@selector(fileView:willPopUpMenu:onIconAtIndex:)])
        [[self delegate] fileView:self willPopUpMenu:menu onIconAtIndex:idx];
    
    if ([menu numberOfItems] == 0)
        menu = nil;

    return menu;
}

- (NSMenu *)menuForEvent:(NSEvent *)event
{
    _lastMouseDownLocInView = [self convertPoint:[event locationInWindow] fromView:nil];
    
    NSUInteger idx = [self _indexAtPoint:_lastMouseDownLocInView];
    
    return [self menuForIconAtIndex:idx];
}

// sender must respond to -tag, and may respond to -enclosingMenuItem
- (IBAction)changeFinderLabel:(id)sender;
{
    // Sender tag corresponds to the Finder label integer
    NSInteger label = [sender tag];
    FVAPIAssert1(label >=0 && label <= 7, @"invalid label %ld (must be between 0 and 7)", (long)label);
    
    NSArray *selectedURLs = [self _selectedURLs];
    NSUInteger i, iMax = [selectedURLs count];
    for (i = 0; i < iMax; i++)
        [FVFinderLabel setFinderLabel:label forURL:[selectedURLs objectAtIndex:i]];
}

static void addFinderLabelsToSubmenu(NSMenu *submenu)
{
    NSInteger i = 0;
    NSRect iconRect = NSZeroRect;
    iconRect.size = NSMakeSize(12, 12);
    NSBezierPath *clipPath = [NSBezierPath bezierPathWithRoundedRect:iconRect xRadius:3.0 yRadius:3.0];
    
    for (i = 0; i < 8; i++) {
        NSMenuItem *anItem = [submenu addItemWithTitle:[FVFinderLabel localizedNameForLabel:i] action:@selector(changeFinderLabel:) keyEquivalent:@""];
        [anItem setTag:i];
        
        NSImage *image = [[NSImage alloc] initWithSize:iconRect.size];
        [image lockFocus];
        
        // round off the corners of the swatches, but don't draw the full rounded ends
        [clipPath addClip];
        [FVFinderLabel drawFinderLabel:i inRect:iconRect];
        
        if (i > 0) {
            // stroke clip path for a subtle border; stroke is wide enough to display a thin line inside the clip region
            [[NSColor darkGrayColor] setStroke];
            [clipPath stroke];
        }
        [image unlockFocus];
        [anItem setImage:image];
    }
}

+ (NSMenu *)defaultMenu
{
    static NSMenu *sharedMenu = nil;
    if (nil == sharedMenu) {
        NSMenuItem *anItem;
        
        sharedMenu = [[NSMenu alloc] initWithTitle:@""];
        NSBundle *bundle = [NSBundle bundleForClass:[FVFileView class]];
        
        anItem = [sharedMenu addItemWithTitle:NSLocalizedStringFromTableInBundle(@"Quick Look", @"FileView", bundle, @"context menu title") action:@selector(previewAction:) keyEquivalent:@""];
        [anItem setTag:FVQuickLookMenuItemTag];
        anItem = [sharedMenu addItemWithTitle:NSLocalizedStringFromTableInBundle(@"Open", @"FileView", bundle, @"context menu title") action:@selector(openSelectedURLs:) keyEquivalent:@""];
        [anItem setTag:FVOpenMenuItemTag];
        anItem = [sharedMenu addItemWithTitle:NSLocalizedStringFromTableInBundle(@"Reveal in Finder", @"FileView", bundle, @"context menu title") action:@selector(revealInFinder:) keyEquivalent:@""];
        [anItem setTag:FVRevealMenuItemTag];
        anItem = [sharedMenu addItemWithTitle:NSLocalizedStringFromTableInBundle(@"Reload", @"FileView", bundle, @"context menu title") action:@selector(reloadSelectedIcons:) keyEquivalent:@""];
        [anItem setTag:FVReloadMenuItemTag];        
        
        [sharedMenu addItem:[NSMenuItem separatorItem]];
        
        anItem = [sharedMenu addItemWithTitle:NSLocalizedStringFromTableInBundle(@"Remove", @"FileView", bundle, @"context menu title") action:@selector(delete:) keyEquivalent:@""];
        [anItem setTag:FVRemoveMenuItemTag];
        
        // Finder labels: submenu on 10.4, NSView on 10.5
        if ([anItem respondsToSelector:@selector(setView:)])
            [sharedMenu addItem:[NSMenuItem separatorItem]];
        anItem = [sharedMenu addItemWithTitle:NSLocalizedStringFromTableInBundle(@"Set Finder Label", @"FileView", bundle, @"context menu title") action:NULL keyEquivalent:@""];
        [anItem setTag:FVChangeLabelMenuItemTag];
        
        if ([anItem respondsToSelector:@selector(setView:)]) {
            FVColorMenuView *view = [FVColorMenuView menuView];
            [view setTarget:nil];
            [view setAction:@selector(changeFinderLabel:)];
            [anItem setView:view];
        }
        else {
            NSMenu *submenu = [[NSMenu alloc] initWithTitle:@""];
            [anItem setSubmenu:submenu];
            addFinderLabelsToSubmenu(submenu);
        }
        
        anItem = [sharedMenu addItemWithTitle:NSLocalizedStringFromTableInBundle(@"Download and Replace", @"FileView", bundle, @"context menu title") action:@selector(downloadSelectedLink:) keyEquivalent:@""];
        [anItem setTag:FVDownloadMenuItemTag];
        
        anItem = [sharedMenu addItemWithTitle:NSLocalizedStringFromTableInBundle(@"Download and Add", @"FileView", bundle, @"context menu title") action:@selector(downloadCopyOfSelectedLink:) keyEquivalent:@""];
        [anItem setTag:FVDownloadCopyMenuItemTag];
        
        [sharedMenu addItem:[NSMenuItem separatorItem]];
        
        anItem = [sharedMenu addItemWithTitle:NSLocalizedStringFromTableInBundle(@"Zoom In", @"FileView", bundle, @"context menu title") action:@selector(zoomIn:) keyEquivalent:@""];
        [anItem setTag:FVZoomInMenuItemTag];
        anItem = [sharedMenu addItemWithTitle:NSLocalizedStringFromTableInBundle(@"Zoom Out", @"FileView", bundle, @"context menu title") action:@selector(zoomOut:) keyEquivalent:@""];
        [anItem setTag:FVZoomOutMenuItemTag];
        
        [sharedMenu addItem:[NSMenuItem separatorItem]];
        
        anItem = [sharedMenu addItemWithTitle:NSLocalizedStringFromTableInBundle(@"Grid", @"FileView", bundle, @"context menu title") action:@selector(displayGrid:) keyEquivalent:@""];
        [anItem setTag:FVGridMenuItemTag];
        anItem = [sharedMenu addItemWithTitle:NSLocalizedStringFromTableInBundle(@"Column", @"FileView", bundle, @"context menu title") action:@selector(displayColumn:) keyEquivalent:@""];
        [anItem setTag:FVColumnMenuItemTag];
        anItem = [sharedMenu addItemWithTitle:NSLocalizedStringFromTableInBundle(@"Row", @"FileView", bundle, @"context menu title") action:@selector(displayRow:) keyEquivalent:@""];
        [anItem setTag:FVRowMenuItemTag];

    }
    return sharedMenu;
}

#pragma mark Download support

- (void)downloadUpdated:(FVDownload *)download
{    
    [self updateProgressIndicator:[download currentProgress] forURL:[download downloadURL] atIndex:[download indexInView]];
}

- (void)download:(FVDownload *)download setDestinationWithSuggestedFilename:(NSString *)filename;
{
    NSString *fullPath = nil;
    if ([[self delegate] respondsToSelector:@selector(fileView:downloadDestinationWithSuggestedFilename:)])
        fullPath = [[[self delegate] fileView:self downloadDestinationWithSuggestedFilename:filename] path];
    
    if (nil == fullPath)
        fullPath = [NSTemporaryDirectory() stringByAppendingPathComponent:filename];
    
    [download setFileURL:[NSURL fileURLWithPath:fullPath]];
}

- (void)downloadFinished:(FVDownload *)download
{
    NSUInteger idx = [download indexInView];
    NSURL *currentURL = [self URLAtIndex:idx];
    NSURL *downloadURL = [download downloadURL];
    BOOL replace = [download replace];
    NSURL *dest = [download fileURL];
    // things could have been rearranged since the download was started, so don't replace the wrong one
    if (nil != dest) {
        if (NO == [currentURL isEqual:downloadURL]) {
            idx = [self numberOfIcons];
            while (idx-- > 0) {
                currentURL = [self URLAtIndex:idx];
                if ([currentURL isEqual:downloadURL])
                    break;
            }
        }
        if ([currentURL isEqual:downloadURL] && [self isEditable]) {
            NSArray *urls = [NSArray arrayWithObject:dest];
            NSIndexSet *indexes = [NSIndexSet indexSetWithIndex:idx];
            if (replace == NO) {
                [self _insertURLs:urls atIndexes:indexes forDrop:nil dropOperation:FVDropBefore];
            } else if ([self _replaceURLAtIndex:idx withURL:dest forDrop:nil dropOperation:FVDropOn]) {
                NSUInteger r, c;
                if ([self _getGridRow:&r column:&c ofIndex:idx])
                    [self _setNeedsDisplayForIconInRow:r column:c];
            }
        }
    }
    [self removeProgressIndicatorForURL:[download downloadURL] atIndex:[download indexInView]];
    [_downloads removeObject:download];
}

- (void)downloadFailed:(FVDownload *)download
{
    [self removeProgressIndicatorForURL:[download downloadURL] atIndex:[download indexInView]];
    [_downloads removeObject:download];
}

- (NSWindow *)downloadWindowForSheet:(FVDownload *)download
{
    return [self window];
}

- (void)_cancelDownloads;
{
    [_downloads makeObjectsPerformSelector:@selector(cancel)];
    for (FVDownload *download in _downloads)
        [self removeProgressIndicatorForURL:[download downloadURL] atIndex:[download indexInView]];
    [_downloads removeAllObjects];
}

- (void)_downloadURLAtIndex:(NSUInteger)anIndex replace:(BOOL)replace;
{
    if ([self allowsDownloading]) {
        NSURL *theURL = [self URLAtIndex:anIndex];
        if ([[self delegate] respondsToSelector:@selector(fileView:shouldDownloadURL:atIndex:replace:)] == NO ||
            [[self delegate] fileView:self shouldDownloadURL:theURL atIndex:anIndex replace:replace] == YES) {
            FVDownload *download = [[FVDownload alloc] initWithDownloadURL:theURL indexInView:anIndex replace:replace];
            [_downloads addObject:download];
            [download setDelegate:self];
            [download start];
        }
    }
}

- (void)downloadSelectedLink:(id)sender
{
    if ([self allowsDownloading]) {
        // validation ensures that we have a single selection, and that there is no current download with this URL
        NSUInteger selIndex = [_selectionIndexes firstIndex];
        if (NSNotFound != selIndex)
            [self _downloadURLAtIndex:selIndex replace:YES];
    }
}

- (void)downloadCopyOfSelectedLink:(id)sender
{
    if ([self allowsDownloading]) {
        // validation ensures that we have a single selection, and that there is no current download with this URL
        NSUInteger selIndex = [_selectionIndexes firstIndex];
        if (NSNotFound != selIndex)
            [self _downloadURLAtIndex:selIndex replace:NO];
    }
}

- (void)updateProgressIndicator:(double)progress forURL:(NSURL *)aURL atIndex:(NSUInteger)anIndex {
    FVProgressIndicator *progressIndicator = [_progressIndicators objectForKey:aURL];
    if (progressIndicator == nil) {
        progressIndicator = [[FVProgressIndicator alloc] init];
        [progressIndicator setIndexInView:anIndex];
        if (_progressIndicators == nil)
            _progressIndicators = [[NSMutableDictionary alloc] init];
        [_progressIndicators setObject:progressIndicator forKey:aURL];
        [progressIndicator setFrame:[self _rectOfProgressIndicatorForIconAtIndex:anIndex]];
        if (progress < 0.0) {
            [progressIndicator setStyle:FVProgressIndicatorIndeterminate];
            [progressIndicator setCurrentProgress:0.0];
        } else {
            [progressIndicator setStyle:FVProgressIndicatorDeterminate];
            [progressIndicator setCurrentProgress:progress];
        }
        [_contentView addSubview:progressIndicator];
    } else {
        if (anIndex != [progressIndicator indexInView]) {
            [progressIndicator setIndexInView:anIndex];
            [progressIndicator setFrame:[self _rectOfProgressIndicatorForIconAtIndex:anIndex]];
        }
        if (progress < 0.0) {
            [progressIndicator setStyle:FVProgressIndicatorIndeterminate];
            [progressIndicator setCurrentProgress:0.0];
        } else {
            [progressIndicator setStyle:FVProgressIndicatorDeterminate];
            [[progressIndicator animator] setCurrentProgress:progress];
        }
    }
}

- (void)removeProgressIndicatorForURL:(NSURL *)aURL atIndex:(NSUInteger)anIndex {
    [[_progressIndicators objectForKey:aURL] removeFromSuperview];
    [_progressIndicators removeObjectForKey:aURL];
}

- (void)resetProgressIndicators {
    if ([_progressIndicators count] > 0) {
        [[_progressIndicators allValues] makeObjectsPerformSelector:@selector(removeFromSuperview)];
        [_progressIndicators removeAllObjects];
    }
    for (FVDownload *download in _downloads) {
        [self updateProgressIndicator:[download currentProgress] forURL:[download downloadURL] atIndex:[download indexInView]];
    }
}

#pragma mark Quick Look support

- (void)handlePreviewerWillClose:(NSNotification *)aNote
{
    /*
     Necessary to reset in case of the window close button, which doesn't go through
     our action methods.
     */
    _fvFlags.controllingSharedPreviewer = NO;
}

- (void)_previewURLs:(NSArray *)iconURLs
{
    if (_fvFlags.controllingQLPreviewPanel) {
        if ([FVPreviewer isPreviewing]) {
            [[FVPreviewer sharedPreviewer] stopPreviewing];
        }
        [[QLPreviewPanel sharedPreviewPanel] reloadData];
        [[QLPreviewPanel sharedPreviewPanel] refreshCurrentPreviewItem];
    }
    else {
        if ([FVPreviewer isPreviewing]) {
            [[FVPreviewer sharedPreviewer] stopPreviewing];
        }
        if ([[self window] firstResponder] != self) {
            [[self window] makeFirstResponder:self];
            if ([[QLPreviewPanel sharedPreviewPanel] isVisible])
                [[QLPreviewPanel sharedPreviewPanel] updateController];
        }
        [[QLPreviewPanel sharedPreviewPanel] makeKeyAndOrderFront:nil];
    }
}

- (void)_previewURL:(NSURL *)aURL forIconInRect:(NSRect)iconRect
{
#if !defined(MAC_OS_X_VERSION_10_7) || MAC_OS_X_VERSION_MIN_REQUIRED < MAC_OS_X_VERSION_10_7
    if ([FVPreviewer useQuickLookForURL:aURL] == NO) {
        iconRect = [self convertRect:iconRect toView:nil];
        iconRect.origin = [[self window] convertBaseToScreen:iconRect.origin];
        if (_fvFlags.controllingQLPreviewPanel) {
            iconRect = [[QLPreviewPanel sharedPreviewPanel] frame];
            [[QLPreviewPanel sharedPreviewPanel] performSelector:@selector(orderOut:) withObject:nil afterDelay:0.0];
        }
        if ([[FVPreviewer sharedPreviewer] isPreviewing] && _fvFlags.controllingSharedPreviewer == NO) {
            [[FVPreviewer sharedPreviewer] stopPreviewing];
        }
        [[FVPreviewer sharedPreviewer] setWebViewContextMenuDelegate:[self delegate]];
        [[FVPreviewer sharedPreviewer] previewURL:aURL forIconInRect:iconRect];    
        _fvFlags.controllingSharedPreviewer = YES;
    }
    else
#endif
    if (_fvFlags.controllingQLPreviewPanel) {
        if ([FVPreviewer isPreviewing]) {
            [[FVPreviewer sharedPreviewer] stopPreviewing];
        }
        [[QLPreviewPanel sharedPreviewPanel] reloadData];
        [[QLPreviewPanel sharedPreviewPanel] refreshCurrentPreviewItem];
    }
    else {
        if ([FVPreviewer isPreviewing]) {
            [[FVPreviewer sharedPreviewer] stopPreviewing];
        }
        if ([[self window] firstResponder] != self) {
            [[self window] makeFirstResponder:self];
            if ([[QLPreviewPanel sharedPreviewPanel] isVisible])
                [[QLPreviewPanel sharedPreviewPanel] updateController];
        }
        [[QLPreviewPanel sharedPreviewPanel] makeKeyAndOrderFront:nil];
    }
}

- (void)_stopPreviewing
{
    if ([FVPreviewer isPreviewing]) {
        [[FVPreviewer sharedPreviewer] stopPreviewing];
    }
    else if (_fvFlags.controllingQLPreviewPanel) {
        [[QLPreviewPanel sharedPreviewPanel] orderOut:nil];
        [[QLPreviewPanel sharedPreviewPanel] setDataSource:nil];
        [[QLPreviewPanel sharedPreviewPanel] setDelegate:nil];
    }
}

- (void)_updatePreviewer
{
    // reload might result in an empty view...
    if ([_selectionIndexes count] == 0) {
        [self _stopPreviewing];
    }
    else if ([_selectionIndexes count] == 1) {
        NSRect rect = [self _rectOfIconAtIndex:[_selectionIndexes firstIndex]];
        if (NSIsEmptyRect(rect) == NO)
            [self _previewURL:[self URLAtIndex:[_selectionIndexes firstIndex]] forIconInRect:rect];
    }
    else {
        [self _previewURLs:[self _selectedURLs]];
    }
}

- (BOOL)_tryToPerform:(SEL)aSelector inViewAndDescendants:(NSView *)aView
{
    if ([aView isHiddenOrHasHiddenAncestor])
        return NO;
    
    /*
     Since WebView returns YES from tryToPerform:@selector(pageDown:), but actually does nothing,
     we have to find an enclosing scrollview.  This sucks, but it'll at least work for anything
     in FVPreviewer.
     */
    if ([aView enclosingScrollView] && [[aView enclosingScrollView] tryToPerform:aSelector with:nil])
        return YES;
    
    for (NSView *aSubview in [aView subviews]) {
        if ([aSubview isHiddenOrHasHiddenAncestor])
            continue;
        if ([self _tryToPerform:aSelector inViewAndDescendants:aSubview])
            return YES;
    }
    return NO;
}

- (void)doCommandBySelector:(SEL)aSelector
{
    NSWindow *previewWindow = nil;
    
    if (aSelector == @selector(pageUp:) || aSelector == @selector(pageDown:)) {
        /*
         When you show a Quick Look panel in Finder, arrow keys control Finder icon navigation,
         but page up/page down control the Quick Look panel.  Since the QL panel actually appears
         to intercept pageUp:/pageDown: without sending them to the delegate, this code is 
         currently only called on FVPreviewer.
         
         Implementing pageUp:/pageDown: in FVPreviewer and walking the responder chain
         led to an infinite loop with the PDFView.  Walking subviews is slightly unpleasant, but
         it doesn't (and shouldn't) crash.
         */        
        if ([FVPreviewer isPreviewing])
            previewWindow = [[FVPreviewer sharedPreviewer] window];
        else if (_fvFlags.controllingQLPreviewPanel)
            previewWindow = [QLPreviewPanel sharedPreviewPanel];
    }
    if (previewWindow == nil || [self _tryToPerform:aSelector inViewAndDescendants:[previewWindow contentView]] == NO)
        [super doCommandBySelector:aSelector];
}

// gets sent while doing keyboard navigation when the panel is up
- (BOOL)previewPanel:(QLPreviewPanel *)panel handleEvent:(NSEvent *)event;
{
    /*
     This works fine if navigating icons via the FileView with arrow keys, but breaks
     down when navigating BibDesk's tableview with arrow keys and the QL panel, since in that
     case the delegate should be the table's delegate.  FVPreviewer works better in that case,
     since it doesn't frob the responder chain like QLPreviewPanel.  This is enough of an edge 
     case that it's not worth a great deal of trouble, though.
     */
    if ([event type] == NSEventTypeKeyDown) {
        [self interpretKeyEvents:[NSArray arrayWithObject:event]];
        return YES;
    }
    return NO;
}

- (BOOL)acceptsPreviewPanelControl:(QLPreviewPanel *)panel;
{
    return YES;
}

- (void)beginPreviewPanelControl:(QLPreviewPanel *)panel;
{
    _fvFlags.controllingQLPreviewPanel = YES;
    [[QLPreviewPanel sharedPreviewPanel] setDataSource:self];
    [[QLPreviewPanel sharedPreviewPanel] setDelegate:self];
    [[QLPreviewPanel sharedPreviewPanel] reloadData];
}

- (void)endPreviewPanelControl:(QLPreviewPanel *)panel;
{
    _fvFlags.controllingQLPreviewPanel = NO;
    [[QLPreviewPanel sharedPreviewPanel] setDataSource:nil];
    [[QLPreviewPanel sharedPreviewPanel] setDelegate:nil];
}

- (NSInteger)numberOfPreviewItemsInPreviewPanel:(QLPreviewPanel *)panel;
{
    return [[self _selectedURLs] count];
}

- (id <QLPreviewItem>)previewPanel:(QLPreviewPanel *)panel previewItemAtIndex:(NSInteger)idx;
{
    return [[self _selectedURLs] objectAtIndex:idx];
}

- (NSRect)previewPanel:(QLPreviewPanel *)panel sourceFrameOnScreenForPreviewItem:(id <QLPreviewItem>)item;
{
    NSRect iconRect = NSZeroRect;
    NSUInteger i = [_orderedURLs indexOfObject:item];
    if (i != NSNotFound) {
        iconRect = [self _rectOfIconAtIndex:i];
        if (NSIsEmptyRect(iconRect) == NO) {
            iconRect = [self convertRect:iconRect toView:nil];
#if defined(MAC_OS_X_VERSION_10_7) && MAC_OS_X_VERSION_MIN_REQUIRED >= MAC_OS_X_VERSION_10_7
            iconRect = [[self window] convertRectToScreen:iconRect];
#else
            iconRect.origin = [[self window] convertBaseToScreen:iconRect.origin];
#endif
        }
    }
    return iconRect;
}

- (NSImage *)previewPanel:(QLPreviewPanel *)panel transitionImageForPreviewItem:(id <QLPreviewItem>)item contentRect:(NSRect *)contentRect {
    NSImage *image = nil;
    NSUInteger i = [_orderedURLs indexOfObject:item];
    if (i != NSNotFound) {
        NSRect iconRect = NSMakeRect(0.0, 0.0, ceil(_iconSize.width), ceil(_iconSize.height));
        image = [[NSImage alloc] initWithSize:iconRect.size];
        [image lockFocus];
        [[self iconAtIndex:i] drawInRect:iconRect ofContext:[[NSGraphicsContext currentContext] graphicsPort]];
        [image unlockFocus];
    }
    return image;
}

#pragma mark Accessibility

- (BOOL)isAccessibilityElement {
    return YES;
}

- (NSString *)accessibilityRole {
    return NSAccessibilityGridRole;
}

- (NSString *)accessibilityRoleDescription {
    return NSAccessibilityRoleDescription(NSAccessibilityGridRole, nil);
}

- (NSArray *)accessibilityChildren {
    return _accessibilityIcons;
}

- (NSArray *)accessibilityVisibleChildren {
    NSMutableArray *children = [NSMutableArray array];
    NSScrollView *scrollView = [self enclosingScrollView];
    NSRect visibleRect = [scrollView documentView] == self ? [scrollView documentVisibleRect] : [self visibleRect];
    NSUInteger i, count = [self numberOfIcons];
    for (i = 0; i < count; i++) {
        if (NSIntersectsRect([self _rectOfIconAtIndex:i], visibleRect))
            [children addObject:[_accessibilityIcons objectAtIndex:i]];
    }
    return NSAccessibilityUnignoredChildren(children);
}

- (NSArray *)accessibilitySelectedChildren {
    NSMutableArray *children = [NSMutableArray array];
    NSUInteger i = [_selectionIndexes firstIndex];
    while (i != NSNotFound) {
        [children addObject:[_accessibilityIcons objectAtIndex:i]];
        i = [_selectionIndexes indexGreaterThanIndex:i];
    }
    return NSAccessibilityUnignoredChildren(children);
}

- (void)setAccessibilitySelectedChildren:(NSArray *)elements {
    NSMutableIndexSet *indexes = [NSMutableIndexSet indexSet];
    for (FVAccessibilityIconElement *element in elements)
        [indexes addIndex:[element index]];
    [self setSelectionIndexes:indexes];
}

- (NSInteger)accessibilityRowCount {
    return _numberOfRows;
}

- (NSInteger)accessibilityColumnCount {
    return _numberOfColumns;
}

- (BOOL)isAccessibilityOrderedByRow {
    return _fvFlags.displayMode != FVDisplayModeColumn;
}

#pragma clang diagnostic push
#pragma clang diagnostic ignored "-Wpartial-availability"
- (NSAccessibilityOrientation)accessibilityOrientation {
    return _fvFlags.displayMode == FVDisplayModeRow ? NSAccessibilityOrientationHorizontal : NSAccessibilityOrientationVertical;
}
#pragma clang diagnostic pop

#if defined(MAC_OS_X_VERSION_10_9) && MAC_OS_X_VERSION_MAX_ALLOWED >= MAC_OS_X_VERSION_10_9

- (BOOL)isAccessibilityAlternateUIVisible {
    return [_sliderWindow parentWindow] != nil;
}

// the following two method will only be called on 10.9+, so no need to check versions
- (BOOL)accessibilityPerformShowAlternateUI {
    if (_fvFlags.displayMode == FVDisplayModeGrid && [_sliderWindow parentWindow] == nil) {
        NSRect sliderRect = [self _topSliderRect];
        sliderRect = [self convertRect:sliderRect toView:nil];
        sliderRect = [[self window] convertRectToScreen:sliderRect];
        // looks cool to use -animator here, but makes it hard to hit...
        if (NSEqualRects([[self _sliderWindow] frame], sliderRect) == NO)
            [_sliderWindow setFrame:sliderRect display:NO];
        
        [_sliderWindow fadeIn:self];
        [[self window] addChildWindow:_sliderWindow ordered:NSWindowAbove];
        NSAccessibilityPostNotificationWithUserInfo(NSAccessibilityUnignoredAncestor(self), NSAccessibilityLayoutChangedNotification, [NSDictionary dictionaryWithObjectsAndKeys:NSAccessibilityUnignoredChildrenForOnlyChild([_sliderWindow slider]), NSAccessibilityUIElementsKey, nil]);
    }
    return YES;
}

- (BOOL)accessibilityPerformShowDefaultUI {
    if ([_sliderWindow parentWindow] != nil) {
        [_sliderWindow fadeOut:self];
    }
    return YES;
}

#endif

- (BOOL)accessibilityPerformShowMenu {
    NSRect rect = [self visibleRect];
    NSPoint p = NSMakePoint(NSMidX(rect), NSMinY(rect) + 10.0);
    NSUInteger i = [self _indexAtPoint:p];
    [[self menuForIconAtIndex:i] popUpMenuPositioningItem:nil atLocation:p inView:self];
    return YES;
}

- (NSArray *)accessibilityAttributeNames {
    static NSArray *attributes = nil;
    if (attributes == nil)
        attributes = [[super accessibilityAttributeNames] arrayByAddingObjectsFromArray:[NSArray arrayWithObjects:NSAccessibilityChildrenAttribute, NSAccessibilityVisibleChildrenAttribute, NSAccessibilitySelectedChildrenAttribute, NSAccessibilityRowCountAttribute, NSAccessibilityColumnCountAttribute, NSAccessibilityOrientationAttribute, NSAccessibilityOrderedByRowAttribute, nil]];
    return attributes;
}

- (id)accessibilityAttributeValue:(NSString *)attribute {
    if ([attribute isEqualToString:NSAccessibilityRoleAttribute]) {
        return NSAccessibilityGridRole;
    } else if ([attribute isEqualToString:NSAccessibilityRoleDescriptionAttribute]) {
        return NSAccessibilityRoleDescription(NSAccessibilityGridRole, nil);
    } else if ([attribute isEqualToString:NSAccessibilityChildrenAttribute]) {
        return [self accessibilityChildren];
    } else if ([attribute isEqualToString:NSAccessibilityVisibleChildrenAttribute]) {
        return [self accessibilityVisibleChildren];
    } else if ([attribute isEqualToString:NSAccessibilitySelectedChildrenAttribute]) {
        return [self accessibilitySelectedChildren];
    } else if ([attribute isEqualToString:NSAccessibilityRowCountAttribute]) {
        return [NSNumber numberWithInteger:_numberOfRows];
    } else if ([attribute isEqualToString:NSAccessibilityColumnCountAttribute]) {
        return [NSNumber numberWithInteger:_numberOfColumns];
    } else if ([attribute isEqualToString:NSAccessibilityOrientationAttribute]) {
        return _fvFlags.displayMode == FVDisplayModeRow ? NSAccessibilityHorizontalOrientationValue : NSAccessibilityVerticalOrientationValue;
    } else if ([attribute isEqualToString:NSAccessibilityOrderedByRowAttribute]) {
        return [NSNumber numberWithBool:_fvFlags.displayMode != FVDisplayModeColumn];
    } else {
        return [super accessibilityAttributeValue:attribute];
    }
}

- (NSArray *)accessibilityActionNames {
#if defined(MAC_OS_X_VERSION_10_9) && MAC_OS_X_VERSION_MAX_ALLOWED >= MAC_OS_X_VERSION_10_9
    if (floor(NSAppKitVersionNumber) > NSAppKitVersionNumber10_8)
        return [NSArray arrayWithObjects:NSAccessibilityShowMenuAction, NSAccessibilityShowAlternateUIAction, NSAccessibilityShowDefaultUIAction, nil];
    else
#endif
        return [NSArray arrayWithObjects:NSAccessibilityShowMenuAction, nil];
}

- (NSString *)accessibilityActionDescription:(NSString *)anAction {
    return NSAccessibilityActionDescription(anAction);
}

- (void)accessibilityPerformAction:(NSString *)anAction {
    if ([anAction isEqualToString:NSAccessibilityShowMenuAction])
        [self accessibilityPerformShowMenu];
#if defined(MAC_OS_X_VERSION_10_9) && MAC_OS_X_VERSION_MAX_ALLOWED >= MAC_OS_X_VERSION_10_9
    else if (floor(NSAppKitVersionNumber) > NSAppKitVersionNumber10_8 && [anAction isEqualToString:NSAccessibilityShowAlternateUIAction])
        [self accessibilityPerformShowAlternateUI];
    else if (floor(NSAppKitVersionNumber) > NSAppKitVersionNumber10_8 && [anAction isEqualToString:NSAccessibilityShowDefaultUIAction])
        [self accessibilityPerformShowDefaultUI];
#endif
}

- (BOOL)accessibilityIsIgnored {
    return NO;
}

- (id)accessibilityHitTest:(NSPoint)point {
    NSPoint localPoint;
#if defined(MAC_OS_X_VERSION_10_7) && MAC_OS_X_VERSION_MIN_REQUIRED >= MAC_OS_X_VERSION_10_7
    localPoint = [self convertPoint:[[self window] convertRectFromScreen:(NSRect){point, NSZeroSize}].origin fromView:nil];
#else
    localPoint = [self convertPoint:[[self window] convertScreenToBase:point] fromView:nil];
#endif
    NSUInteger i = [self _indexAtPoint:localPoint];
    if (i != NSNotFound)
        return [[_accessibilityIcons objectAtIndex:i] accessibilityHitTest:point];
    return NSAccessibilityUnignoredAncestor(self);
}

- (id)accessibilityFocusedUIElement {
    NSUInteger i = [_selectionIndexes firstIndex];
    if (i != NSNotFound)
        return [[_accessibilityIcons objectAtIndex:i] accessibilityFocusedUIElement];
    else
        return NSAccessibilityUnignoredAncestor(self);
}

- (NSURL *)URLForIconElement:(FVAccessibilityIconElement *)element {
    return [self URLAtIndex:[element index]];
}

- (NSRect)screenRectForIconElement:(FVAccessibilityIconElement *)element {
    NSRect rect = NSZeroRect;
    if ([element index] < [_orderedURLs count]) {
        rect = [self _rectOfIconAtIndex:[element index]];
        if (NSIsEmptyRect(rect) == NO) {
            rect = [self convertRect:rect toView:nil];
#if defined(MAC_OS_X_VERSION_10_7) && MAC_OS_X_VERSION_MIN_REQUIRED >= MAC_OS_X_VERSION_10_7
            rect = [[self window] convertRectToScreen:rect];
#else
            rect.origin = [[self window] convertBaseToScreen:rect.origin];
#endif
        }
    }
    return rect;
}

- (BOOL)isIconElementSelected:(FVAccessibilityIconElement *)element {
    return [[self selectionIndexes] containsIndex:[element index]];
}

- (void)setSelected:(BOOL)selected forIconElement:(FVAccessibilityIconElement *)element {
    NSUInteger i = [element index];
    if (i >= [_orderedURLs count])
        return;
    if (selected) {
        [self _setSelectionIndexes:[NSIndexSet indexSetWithIndex:i]];
    } else if ([[self selectionIndexes] containsIndex:i]) {
        NSMutableIndexSet *indexes = [[self selectionIndexes] mutableCopy];
        [indexes removeIndex:i];
        [self _setSelectionIndexes:indexes];
    }
}

- (void)openIconElement:(FVAccessibilityIconElement *)element {
    if ([element index] < [_orderedURLs count])
        [self _openURLs:[NSArray arrayWithObjects:[self URLAtIndex:[element index]], nil]];
}

- (void)showMenuForIconElement:(FVAccessibilityIconElement *)element {
    NSUInteger idx = [element index];
    if (idx < [_orderedURLs count]) {
        NSRect rect = [self _rectOfIconAtIndex:idx];
        NSPoint p = NSMakePoint(NSMidX(rect), fmin(NSMidY(rect), NSMinY(rect) + 10.0));
        [self setSelectionIndexes:[NSIndexSet indexSetWithIndex:idx]];
        [[self menuForIconAtIndex:idx] popUpMenuPositioningItem:nil atLocation:p inView:self];
    }
}

- (void)incrementIconElement:(FVAccessibilityIconElement *)element {
    if ([element index] < [_orderedURLs count]) {
        FVIcon *anIcon = [self iconAtIndex:[element index]];
        if ([anIcon currentPageIndex] < [anIcon pageCount]) {
            [anIcon showNextPage];
            [self _redisplayIconAfterPageChanged:anIcon];
        }
    }
}

- (void)decrementIconElement:(FVAccessibilityIconElement *)element {
    if ([element index] < [_orderedURLs count]) {
        FVIcon *anIcon = [self iconAtIndex:[element index]];
        if ([anIcon currentPageIndex] > 1) {
            [anIcon showPreviousPage];
            [self _redisplayIconAfterPageChanged:anIcon];
        }
    }
}

+ (NSURL *)missingFileURLWithPath:(NSString *)path {
    if ([path length] == 0)
        return [FVIcon missingFileURL];
#if defined(MAC_OS_X_VERSION_10_9) && MAC_OS_X_VERSION_MIN_REQUIRED >= MAC_OS_X_VERSION_10_9
    path = [path stringByAddingPercentEncodingWithAllowedCharacters:[NSCharacterSet URLPathAllowedCharacterSet]];
#else
    path = [path stringByAddingPercentEscapesUsingEncoding:NSUTF8StringEncoding];
#endif
    NSString *prefix = [path isAbsolutePath] ? @"x-missing-file://" : @"x-missing-file:///./";
    return [NSURL URLWithString:[prefix stringByAppendingString:path]];
}

@end

#pragma mark -

@implementation _FVURLInfo

@synthesize name=_name;
@synthesize label=_label;
@synthesize isFile=_isFile;

- (id)initWithURL:(NSURL *)aURL;
{
    if (self = [super init]) {
        if ([aURL isFileURL]) {
            NSString *name = nil;
            [aURL getResourceValue:&name forKey:NSURLLocalizedNameKey error:NULL];
            if (name == nil)
                _name = [aURL lastPathComponent];
            else
                _name = [name copy];
            _isFile = YES;
        } else if ([FVIcon isMissingFileURL:aURL]) {
            _name = [aURL lastPathComponent];
            _isFile = YES;
        } else {
            NSString *name = [aURL absoluteString];
#if defined(MAC_OS_X_VERSION_10_9) && MAC_OS_X_VERSION_MIN_REQUIRED >= MAC_OS_X_VERSION_10_9
            _name = [[name stringByRemovingPercentEncoding] copy];
#else
            _name = [[name stringByReplacingPercentEscapesUsingEncoding:NSUTF8StringEncoding] copy];
#endif
            _isFile = NO;
        }
        _label = [FVFinderLabel finderLabelForURL:aURL];
    }
    return self;
}

@end

#pragma mark -

@implementation _FVControllerFileKey

/* 
 NOTE: the following applies only to the SuperFastHash function and the
 macros it uses.
 
 By Paul Hsieh (C) 2004, 2005.  Covered under the Paul Hsieh derivative 
 license. See: 
 http://www.azillionmonkeys.com/qed/weblicense.html for license details.
 
 http://www.azillionmonkeys.com/qed/hash.html 
 */

#undef get16bits
#if (defined(__GNUC__) && defined(__i386__)) || defined(__WATCOMC__) \
|| defined(_MSC_VER) || defined (__BORLANDC__) || defined (__TURBOC__)
#define get16bits(d) (*((const uint16_t *) (d)))
#endif

#if !defined (get16bits)
#define get16bits(d) ((((uint32_t)(((const uint8_t *)(d))[1])) << 8)\
+(uint32_t)(((const uint8_t *)(d))[0]) )
#endif

static uint32_t SuperFastHash (const char * data, int len) {
    uint32_t hash = 0, tmp;
    int rem;
    
	if (len <= 0 || data == NULL) return 0;
    
	rem = len & 3;
	len >>= 2;
    
	/* Main loop */
	for (;len > 0; len--) {
		hash  += get16bits (data);
		tmp    = (get16bits (data+2) << 11) ^ hash;
		hash   = (hash << 16) ^ tmp;
		data  += 2*sizeof (uint16_t);
		hash  += hash >> 11;
	}
    
	/* Handle end cases */
	switch (rem) {
		case 3:	hash += get16bits (data);
            hash ^= hash << 16;
            hash ^= data[sizeof (uint16_t)] << 18;
            hash += hash >> 11;
            break;
		case 2:	hash += get16bits (data);
            hash ^= hash << 11;
            hash += hash >> 17;
            break;
		case 1: hash += *data;
            hash ^= hash << 10;
            hash += hash >> 1;
	}
    
	/* Force "avalanching" of final 127 bits */
	hash ^= hash << 3;
	hash += hash >> 5;
	hash ^= hash << 4;
	hash += hash >> 17;
	hash ^= hash << 25;
	hash += hash >> 6;
    
	return hash;
}

+ (id)newWithURL:(NSURL *)aURL
{
    return [[self alloc] initWithURL:aURL];
}

/*
 Has to be path-based, since we can't guarantee that device/inode will remain
 the same after a file is modified.  This is unfortunate, since path-based
 comparisons are inherently slow.
 */

- (id)initWithURL:(NSURL *)aURL
{
    NSParameterAssert([aURL isFileURL]);
    self = [super init];
    if (self) {
        
        CFStringRef absolutePath = CFURLCopyFileSystemPath((CFURLRef)aURL, kCFURLPOSIXPathStyle);
        NSUInteger maxLen = CFStringGetMaximumSizeOfFileSystemRepresentation(absolutePath);
        _filePath = NSZoneMalloc(NULL, maxLen);
        CFStringGetFileSystemRepresentation(absolutePath, _filePath, maxLen);        
        CFRelease(absolutePath);

        _hash = SuperFastHash(_filePath, strlen(_filePath));

        int err;
        
       /*
        getattrlist values are always 4-byte aligned, so we have to force that
        in order to avoid crashing on x86_64.
         
        NB: #pragma pack(push, 4) worked with gcc, but fails with with llvm
        in Xcode 4.3.
         
        http://code.google.com/p/fileview/issues/detail?id=4
         
        */
       struct _mod_time_buf {
           uint32_t        len;
           struct timespec ts;
       } __attribute__((aligned(4), packed));
       typedef struct _mod_time_buf mod_time_buf;
        
       mod_time_buf mtb;
        
       /*
        Try to use getattrlist() first, since we can explicitly request the desired
        attributes, instead of getting them all from stat().  Fall back to stat() in
        case getattrlist() isn't supported, though.
        */
       struct attrlist alist;
       memset(&alist, 0, sizeof(alist));
       alist.bitmapcount = ATTR_BIT_MAP_COUNT;
       alist.commonattr = ATTR_CMN_MODTIME;
       err = getattrlist(_filePath, &alist, &mtb, sizeof(mod_time_buf), 0);
       if (noErr == err) {
           assert(mtb.len == sizeof(mod_time_buf));
           _mtimespec = mtb.ts;
       }
       else if (ENOTSUP == err) {
            
           struct stat sb;
           err = stat(_filePath, &sb);
            
           if (noErr == err)
               _mtimespec = sb.st_mtimespec;
       }
	           
    }
    return self;
}

- (void)dealloc
{
    NSZoneFree(NULL, _filePath);
}

- (NSString *)description { return [NSString stringWithFormat:@"%@: %s", [super description], _filePath]; }

- (id)copyWithZone:(NSZone *)aZone
{
    return self;
}

- (BOOL)isEqual:(_FVControllerFileKey *)other
{
    if ([other isKindOfClass:[self class]] == NO)
        return NO;

    return strcmp(_filePath, other->_filePath) == 0;
}

- (NSUInteger)hash { return _hash; }

@end

#pragma mark -

@implementation FVBackgroundView

@synthesize backgroundColor=_backgroundColor;

- (void)_updateVisualEffectViewIfNeeded {
    if (floor(NSAppKitVersionNumber) > NSAppKitVersionNumber10_9) {
        NSInteger material = -1;
        if (_backgroundColor == nil) {
            material = floor(NSAppKitVersionNumber) < NSAppKitVersionNumber10_11 ? 0 : 7;
        } else if ([_backgroundColor respondsToSelector:@selector(_getSemanticallyEquivalentVisualEffectMaterial:)]) {
            [_backgroundColor _getSemanticallyEquivalentVisualEffectMaterial:&material];
        }
        if (material < 0) {
            [[self subviews] makeObjectsPerformSelector:@selector(removeFromSuperview)];
        } else {
            NSView *view = nil;
            if ([[self subviews] count] == 0) {
                view = [[NSClassFromString(@"NSVisualEffectView") alloc] initWithFrame:[self bounds]];
                [view setAutoresizingMask:NSViewWidthSizable | NSViewHeightSizable];
                if (view)
                    [self addSubview:view];
            } else {
                view = [[self subviews] objectAtIndex:0];
            }
            [view setValue:[NSNumber numberWithInteger:material] forKey:@"material"];
        }
    }
}

- (id)initWithFrame:(NSRect)frameRect
{
    self = [super initWithFrame:frameRect];
    if (self) {
        _backgroundColor = nil;
        [self _updateVisualEffectViewIfNeeded];
    }
    return self;
}

- (id)initWithCoder:(NSCoder *)coder
{
    self = [super initWithCoder:coder];
    if (self) {
        _backgroundColor = [coder decodeObjectForKey:@"backgroundColor"];
        [self _updateVisualEffectViewIfNeeded];
    }
    return self;
}

- (void)encodeWithCoder:(NSCoder *)coder
{
    [super encodeWithCoder:coder];
    [coder encodeObject:_backgroundColor forKey:@"backgroundColor"];
}

- (BOOL)isFlipped { return YES; }

- (NSView *)hitTest:(NSPoint)point { return nil; }

#if !defined(MAC_OS_X_VERSION_10_10) || MAC_OS_X_VERSION_MIN_REQUIRED < MAC_OS_X_VERSION_10_10

- (void)_handleKeyOrMainStateNotification:(NSNotification *)note {
    [self setNeedsDisplay:YES];
}

- (void)_registerForKeyOrMainStateNotifications {
    NSWindow *window = [self window];
    if (window) {
        NSNotificationCenter *nc = [NSNotificationCenter defaultCenter];
        [nc addObserver:self selector:@selector(_handleKeyOrMainStateNotification:) name:NSWindowDidBecomeMainNotification object:window];
        [nc addObserver:self selector:@selector(_handleKeyOrMainStateNotification:) name:NSWindowDidResignMainNotification object:window];
        [nc addObserver:self selector:@selector(_handleKeyOrMainStateNotification:) name:NSWindowDidBecomeKeyNotification object:window];
        [nc addObserver:self selector:@selector(_handleKeyOrMainStateNotification:) name:NSWindowDidResignKeyNotification object:window];
    }
}

- (void)_unregisterForKeyOrMainStateNotifications {
    NSWindow *window = [self window];
    if (window) {
        NSNotificationCenter *nc = [NSNotificationCenter defaultCenter];
        [nc removeObserver:self name:NSWindowDidBecomeMainNotification object:window];
        [nc removeObserver:self name:NSWindowDidResignMainNotification object:window];
        [nc removeObserver:self name:NSWindowDidBecomeKeyNotification object:window];
        [nc removeObserver:self name:NSWindowDidResignKeyNotification object:window];
    }
}

- (void)viewWillMoveToWindow:(NSWindow *)newWindow {
    if (floor(NSAppKitVersionNumber) < NSAppKitVersionNumber10_10 && [self window] && _backgroundColor == nil)
        [self _unregisterForKeyOrMainStateNotifications];
    [super viewWillMoveToWindow:newWindow];
}

- (void)viewDidMoveToWindow {
    if (floor(NSAppKitVersionNumber) < NSAppKitVersionNumber10_10 && [self window] && _backgroundColor == nil)
        [self _registerForKeyOrMainStateNotifications];
    [super viewDidMoveToWindow];
}

- (void)setBackgroundColor:(NSColor *)backgroundColor {
    if (backgroundColor != _backgroundColor) {
        if (floor(NSAppKitVersionNumber) < NSAppKitVersionNumber10_10 && [self window]) {
            if (_backgroundColor == nil)
                [self _unregisterForKeyOrMainStateNotifications];
            else if (backgroundColor == nil)
                [self _registerForKeyOrMainStateNotifications];
        }
        
        _backgroundColor = backgroundColor;
        
        [self _updateVisualEffectViewIfNeeded];
        [self setNeedsDisplay:YES];
    }
}

#else

- (void)setBackgroundColor:(NSColor *)backgroundColor {
    if (backgroundColor != _backgroundColor) {
        _backgroundColor = backgroundColor;
        
        [self _updateVisualEffectViewIfNeeded];
        [self setNeedsDisplay:YES];
    }
}

#endif

- (void)drawRect:(NSRect)rect
{
    if ([[self subviews] count]) {
    }
    else if (_backgroundColor) {
        [_backgroundColor setFill];
        NSRectFillUsingOperation(rect, NSCompositingOperationSourceOver);
    }
    else {
        /*
         The NSTableView magic source list color no longer works properly on 10.7, either
         because they changed it from a solid color to a gradient, or just changed the
         drawing.  I couldn't see a reasonable way to subclass NSColor and draw a gradient
         as Apple does, or to force the color to update properly, so we'll just cheat and
         do it the easy way.  Using 10.5 and later API is okay, since 10.4 gets a solid
         color anyway.
         */
        FVAPIAssert(floor(NSAppKitVersionNumber) > NSAppKitVersionNumber10_6, @"gradient background is only available on 10.7 and later");
        FVAPIAssert(floor(NSAppKitVersionNumber) < NSAppKitVersionNumber10_10, @"gradient background should not be drawn on 10.10 and later");
        
        // should be RGBA space, since we're drawing to the screen
        CGColorSpaceRef cspace = CGColorSpaceCreateWithName(kCGColorSpaceGenericRGB);
        const CGFloat locations[] = { 0, 1 };
        CGGradientRef gradient;
        
        // color values from DigitalColor Meter on 10.7, using Generic RGB space
        if ([[self window] isKeyWindow] || [[self window] isMainWindow]) {
            // ordered as lower/upper
            const CGFloat components[8] = { 198.0 / 255.0, 207.0 / 255.0, 216.0 / 255.0, 1.0, 227.0 / 255.0, 232.0 / 255.0, 238.0 / 255.0, 1.0 };
            gradient = CGGradientCreateWithColorComponents(cspace, components, locations, 2);
        }
        else {
            // ordered as lower/upper
            const CGFloat components[8] = { 230.0 / 255.0, 230.0 / 255.0, 230.0 / 255.0, 1.0, 246.0 / 255.0, 246.0 / 255.0, 246.0 / 255.0, 1.0 };
            gradient = CGGradientCreateWithColorComponents(cspace, components, locations, 2);
        }
        
        CGContextRef ctxt = [[NSGraphicsContext currentContext] graphicsPort];
        
        // only draw the dirty part, but we need to use the full visible bounds as the gradient extent
        CGContextSaveGState(ctxt);
        CGContextClipToRect(ctxt, NSRectToCGRect(rect));
        CGContextDrawLinearGradient(ctxt, gradient, CGPointMake(0, NSMaxY([self bounds])), CGPointMake(0, NSMinY([self bounds])), 0);
        CGContextRestoreGState(ctxt);

        CGGradientRelease(gradient);
        CGColorSpaceRelease(cspace);
    }
}

@end

#pragma mark -

@implementation FVHighlightView

@synthesize highlightRects=_highlightRects;
@synthesize highlightStyle=_highlightStyle;

- (void)dealloc {
    CGLayerRelease(_layer);
    _layer = NULL;
}

- (BOOL)isFlipped { return YES; }

- (NSView *)hitTest:(NSPoint)point { return nil; }

- (void)viewDidChangeEffectiveAppearance {
#pragma clang diagnostic push
#pragma clang diagnostic ignored "-Wpartial-availability"
    [super viewDidChangeEffectiveAppearance];
#pragma clang diagnostic pop
    CGLayerRelease(_layer);
    _layer = NULL;
}

- (void)_updateMaskImage {
    if ([[self subviews] count]) {
        NSImage *image = nil;
        NSRect bounds = [self bounds];
        if (NSIsEmptyRect(bounds) == NO) {
            image = [[NSImage alloc] initWithSize:bounds.size];
            if ([_highlightRects count]) {
                [image lockFocusFlipped:YES];
                [[NSColor blackColor] setFill];
                for (NSValue *value in _highlightRects) {
                    NSRect highlightRect = [value rectValue];
                    [[NSBezierPath bezierPathWithRoundedRect:highlightRect xRadius:6.0 yRadius:6.0] fill];
                }
                [image unlockFocus];
            }
            [image setTemplate:YES];
        }
        [[[self subviews] objectAtIndex:0] setValue:image forKey:@"maskImage"];
    }
}

- (void)setHighlightRects:(NSArray *)highlightRects
{
    _highlightRects = [highlightRects copy];
    if (_highlightStyle == FVHighlightStyleTranslucent)
        [self _updateMaskImage];
    else
        [self setNeedsDisplay:YES];
}

- (void)setHighlightStyle:(FVHighlightStyle)style
{
    if (style != _highlightStyle) {
        _highlightStyle = style;
        
        CGLayerRelease(_layer);
        _layer = NULL;
        
        if (_highlightStyle == FVHighlightStyleTranslucent) {
            if ([[self subviews] count] == 0) {
                NSView *view = [[NSClassFromString(@"NSVisualEffectView") alloc] initWithFrame:[self bounds]];
                [view setValue:[NSNumber numberWithInteger:4] forKey:@"material"];
                [view setAutoresizingMask:NSViewWidthSizable | NSViewHeightSizable];
                [self addSubview:view];
                [self _updateMaskImage];
            }
        } else if ([[self subviews] count]) {
            [[[self subviews] objectAtIndex:0] removeFromSuperview];
        }
    }
}

- (void)setHighlightStyleFromBackgroundColor:(NSColor *)color
{
    // for generic colors we want a border so always either the fill or the stroke contrasts
    FVHighlightStyle highlightStyle = FVHighlightStyleBordered;
    
    if (floor(NSAppKitVersionNumber) > NSAppKitVersionNumber10_9) {
        if (color == nil) {
            // with a sidebar visual effect background we want a selection visual effect highlight
            if (floor(NSAppKitVersionNumber) > NSAppKitVersionNumber10_15)
                highlightStyle = FVHighlightStyleTranslucent;
            else
                highlightStyle = FVHighlightStyleUnbordered;
        } else if ([[color colorSpaceName] isEqualToString:NSNamedColorSpace] && [[color catalogNameComponent] isEqualToString:@"System"]) {
            // for system background colors we can use a highlight without border
            // except on 10.5- underPageBackgroundColor is very dark (or light in dark mode)
            NSString *colorName = [color colorNameComponent];
            if (([colorName hasSuffix:@"BackgroundColor"] || [colorName hasSuffix:@"RowColor"]) &&
                (floor(NSAppKitVersionNumber) > NSAppKitVersionNumber10_15 || [colorName isEqualToString:@"underPageBackgroundColor"] == NO))
                highlightStyle = FVHighlightStyleUnbordered;
        }
    }
    
    [self setHighlightStyle:highlightStyle];
}

- (void)_drawHighlightInRect:(NSRect)aRect inContext:(CGContextRef)drawingContext
{
    if (NULL == _layer) {
        
        _layer = CGLayerCreateWithContext(drawingContext, CGSizeMake(NSWidth(aRect), NSHeight(aRect)), NULL);
        CGContextRef layerContext = CGLayerGetContext(_layer);
        NSRect imageRect = NSZeroRect;
        CGSize layerSize = CGLayerGetSize(_layer);
        imageRect.size.height = layerSize.height;
        imageRect.size.width = layerSize.width;
        CGContextClearRect(layerContext, NSRectToCGRect(imageRect));
        
        NSGraphicsContext *nsContext = [NSGraphicsContext graphicsContextWithGraphicsPort:layerContext flipped:YES];
        [NSGraphicsContext saveGraphicsState];
        [NSGraphicsContext setCurrentContext:nsContext];
        [nsContext saveGraphicsState];
        
        if (_highlightStyle == FVHighlightStyleUnbordered) {
            // [NSAppearance currentAppearance] should alwaye be [self effectiveAppearance] here
            NSColor *fillColor = [[NSColor textColor] colorWithAlphaComponent:32.0 / 255.0];
            NSBezierPath *p = [NSBezierPath bezierPathWithRoundedRect:imageRect xRadius:6.0 yRadius:6.0];
            [fillColor setFill];
            [p fill];
        } else if (_highlightStyle == FVHighlightStyleBordered) {
            NSColor *strokeColor = [NSColor colorWithCalibratedWhite:224.0 / 255.0 alpha:124.0 / 255.0];
            NSColor *fillColor = [NSColor colorWithCalibratedWhite:0.0 alpha:32.0 / 255.0];
            [strokeColor setStroke];
            [fillColor setFill];
            imageRect = NSInsetRect(imageRect, 1.0, 1.0);
            NSBezierPath *p = [NSBezierPath bezierPathWithRoundedRect:imageRect xRadius:5.0 yRadius:5.0];
            [p setLineWidth:2.0];
            [p stroke];
            imageRect = NSInsetRect(imageRect, 1.0, 1.0);
            p = [NSBezierPath bezierPathWithRoundedRect:imageRect xRadius:4.0 yRadius:4.0];
            [p fill];
            [p setLineWidth:1.0];
        }
        
        [NSGraphicsContext restoreGraphicsState];
    }
    
    CGContextDrawLayerInRect(drawingContext, NSRectToCGRect(aRect), _layer);
}

- (void)drawRect:(NSRect)dirtyRect
{
    if ([_highlightRects count] && _highlightStyle != FVHighlightStyleTranslucent) {
        if (_layer && NSEqualSizes(NSSizeFromCGSize(CGLayerGetSize(_layer)), [[_highlightRects objectAtIndex:0] rectValue].size) == NO) {
            CGLayerRelease(_layer);
            _layer = NULL;
        }
        
        CGContextRef context = [[NSGraphicsContext currentContext] graphicsPort];
        
        CGContextSaveGState(context);
        CGContextSetBlendMode(context, kCGBlendModeNormal);
        
        for (NSValue *value in _highlightRects) {
            NSRect highlightRect = [value rectValue];
            if ([self needsToDrawRect:highlightRect])
                [self _drawHighlightInRect:highlightRect inContext:context];
        }
        
        CGContextRestoreGState(context);
    }
}

@end

#pragma mark

@implementation FVRubberBandView

- (NSView *)hitTest:(NSPoint)point { return nil; }

- (void)drawRect:(NSRect)dirtyRect {
    NSRect rect = [self bounds];
    [[NSColor colorWithCalibratedWhite:1.0 alpha:0.3] setFill];
    NSRectFillUsingOperation(NSInsetRect(rect, 1.0, 1.0), NSCompositingOperationSourceOver);
    // NSFrameRect doesn't respect setStroke
    [[NSColor lightGrayColor] setFill];
    NSFrameRectWithWidth(rect, 1.0);
}

@end

#pragma mark -

@implementation FVDisplayView

@synthesize delegate=_delegate;

- (id)initWithCoder:(NSCoder *)coder {
    self = [super initWithCoder:coder];
    if (self) {
        for (NSView *view in [[self subviews] copy])
            [view removeFromSuperview];
    }
    return self;
}

- (BOOL)isFlipped { return YES; }

- (NSView *)hitTest:(NSPoint)point { return nil; }

- (void)drawRect:(NSRect)dirtyRect {
    [_delegate displayView:self drawRect:dirtyRect];
}

@end

#pragma mark -

@implementation FVDropHighlightView

@synthesize dropIndex=_dropIndex;
@synthesize dropOperation=_dropOperation;
@synthesize dragHasURLs=_dragHasURLs;

- (id)initWithFrame:(NSRect)frameRect {
    self = [super initWithFrame:frameRect];
    if (self) {
        _dropIndex = NSNotFound;
        _dropOperation = FVDropAfter;
    }
    return self;
}

@end
