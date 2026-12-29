//
//  FVWebViewIcon.m
//  FileView
//
//  Created by Adam Maxwell on 12/30/07.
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

#import "FVWebViewIcon.h"
#import "FVFinderIcon.h"
#import "FVMIMEIcon.h"
#import <WebKit/WebKit.h>

@interface _FVWebLoader : NSObject
#ifdef MAC_OS_X_VERSION_10_11
<WebFrameLoadDelegate, WebPolicyDelegate, WebResourceLoadDelegate>
#endif
{
@private
    CGImageRef       _viewImage;
    WebView         *_webView;
    NSCountedSet    *_redirectedFrames;
    FVWebViewIcon   *_icon;
}
+ (NSSize)_webViewSize;
- (void)_loadURL:(NSURL *)httpURL forIcon:(FVWebViewIcon *)icon;
- (void)_makeViewImage;
- (BOOL)_releaseWebView;
- (BOOL)_isLoading;
- (CGImageRef)_viewImage;
@end

@implementation FVWebViewIcon

// limit number of loading views to keep memory usage down; size is tunable
static int8_t _maxWebViews = 0;
static int8_t _numberOfWebViews = 0;
static NSMutableArray *_waitingList = nil;

#define IDLE    0
#define LOADING 1
#define LOADED  2

+ (void)initialize
{
    FVINITIALIZE(FVWebViewIcon);

    NSNumber *maxViews = [[NSUserDefaults standardUserDefaults] objectForKey:@"FVWebIconMaximumNumberOfWebViews"];
    
    // default value of 5, with valid range (0, 50)
    if (nil == maxViews) {
        _maxWebViews = 5;
    }
    else if ([maxViews integerValue] > 50) {
        FVLog(@"Limiting number of webviews to 50 (FVWebIconMaximumNumberOfWebViews = %@)", maxViews);
        _maxWebViews = 50;
    }
    else if ([maxViews integerValue] >= 0) {
        _maxWebViews = [maxViews integerValue];
    }
    else {
        // negative values
        _maxWebViews = 0;
    }
    
    if (_maxWebViews > 0)
        _waitingList = [[NSMutableArray alloc] init];
}

+ (BOOL)_isSupportedScheme:(NSString *)scheme
{
    NSString *lcString = [scheme lowercaseString];
    return [lcString isEqualToString:@"http"] || [lcString isEqualToString:@"https"] || [lcString isEqualToString:@"ftp"];
}

+ (BOOL)canInitWithURL:(NSURL *)aURL withType:(NSString *)type
{
    // if webviews are disabled, return a finder icon to avoid problems with looping notifications
    if (0 == _maxWebViews) {
        return NO;
    } else if ([aURL isFileURL]) {
        return UTTypeConformsTo((__bridge CFStringRef)type, kUTTypeHTML) || UTTypeConformsTo((__bridge CFStringRef)type, kUTTypeWebArchive);
    } else {
        // if this is not an http or file URL, return a finder icon instead
        return [self _isSupportedScheme:[aURL scheme]];
    }
}

- (id)initWithURL:(NSURL *)aURL drawsLinkBadge:(BOOL)drawsLinkBadge
{    
    NSParameterAssert(nil != [aURL scheme]);
    
    // if not supported, return a finder icon instead
    // this should be handled by the placeholder class
    if (0 == _maxWebViews || (NO == [[self class] _isSupportedScheme:[aURL scheme]] && NO == [aURL isFileURL])) {
        self = (id)[FVFinderIcon newWithURLScheme:[aURL scheme]];
    }
    else if ((self = [super init])) {
        _httpURL = [aURL copy];
        _fullImage = NULL;
        _thumbnail = NULL;
        _fallbackIcon = nil;
        _drawsLinkBadge = drawsLinkBadge;
        _loadFailed = NO;
        _webLoader = nil;
        
        // we can predict these sizes ahead of time since we have a fixed aspect ratio
        _thumbnailSize = [_FVWebLoader _webViewSize];
        FVIconLimitThumbnailSize(&_thumbnailSize);
        
        _cacheKey = [FVCGImageCache newKeyForURL:_httpURL];
        _condLock = [[NSConditionLock alloc] initWithCondition:IDLE];
    }
    return self;
}

- (void)_startWebView
{
    FVAPIAssert1(pthread_main_np() != 0, @"*** threading violation *** %s requires main thread", __func__);
    // !!! Was seeing occasional assertion failures here with the new operation queue setup; it's likely to be a race with releaseResources:.  Should be eliminated with the new condition lock scheme.
    NSAssert(nil == _webLoader, @"*** Render error *** _startWebView called when _webView already exists");
    FVAPIParameterAssert(_maxWebViews > 0);
    
    if (nil == _webLoader && _numberOfWebViews < _maxWebViews) {
        _webLoader = [_FVWebLoader new];
        _numberOfWebViews++;
    }
    
    if (nil != _webLoader) {
        [_webLoader _loadURL:_httpURL forIcon:self];
    }
    else if ([_waitingList containsObject:self] == NO) {
        [_waitingList addObject:self];
    }
}

- (void)_releaseWebView
{
    FVAPIAssert1(pthread_main_np() != 0, @"*** threading violation *** %s requires main thread", __func__);

    // in case we get -releaseResources or -dealloc while waiting for another webview
    [_waitingList removeObject:self];
    if ([_webLoader _releaseWebView]) {
        _numberOfWebViews--;
        // notify waiting icons that _numberOfWebViews has been decremented
        if ([_waitingList count] > 0) {
            // work on a copy, as _startWebView can modify the waiting list
            NSArray *icons = [_waitingList copy];
            [_waitingList removeAllObjects];
            [icons makeObjectsPerformSelector:@selector(_startWebView)];
        }
    }
}

- (void)dealloc
{
    // typically on the main thread here, but not guaranteed; can never be called during a load anyway
    if (pthread_main_np() == 0) {
        dispatch_sync(dispatch_get_main_queue(), ^{
            [self _releaseWebView];
        });
    }
    else {
        // make sure to deregister for notification
        [self _releaseWebView];
    }
    CGImageRelease(_fullImage);
    CGImageRelease(_thumbnail);
}

- (BOOL)canReleaseResources;
{
    return ([_condLock condition] == LOADING || NULL != _fullImage || NULL != _thumbnail || [_fallbackIcon canReleaseResources]);
}

- (void)releaseResources
{     
    // allow current waiters on LOADING to exit
    if ([_condLock tryLockWhenCondition:LOADING]) {
                
        /*
         Cancel any pending loads (only occur inside LOADING condition)
         
         If webview is non-nil, we need to cancel the load.
         If webview is nil, we need to unregister for the notification.         
         */
        dispatch_sync(dispatch_get_main_queue(), ^{
            [self _releaseWebView];
        });
        // need to avoid creating the fallback icon in this case, so we know to retry later
        _webLoader = nil;
        [_condLock unlockWithCondition:LOADED];
    }
    // could possibly fail to take the lock during a callout to _pageDidFinishLoading, and in that case we should just wait

    // block until IDLE is set, so current waiters don't get hosed by resetting the condition to IDLE
    [_condLock lockWhenCondition:IDLE];
    
    CGImageRelease(_fullImage);
    _fullImage = NULL;
    CGImageRelease(_thumbnail);
    _thumbnail = NULL;
    
    // currently a noop
    [_fallbackIcon releaseResources];
        
    // reset condition so -renderForSize: will complete if it's called again
    [_condLock unlockWithCondition:IDLE];    
}

- (void)recache;
{
    [FVCGImageCache invalidateCachesForKey:_cacheKey];
    [self releaseResources];
    
    // this is a sentinel value for needsRenderForSize:
    [self lock];    
    _fallbackIcon = nil;
    _loadFailed = NO;
    [self unlock];
}

- (BOOL)tryLock { return [_condLock tryLock]; }
- (void)lock { [_condLock lock]; }
- (void)unlock { [_condLock unlock]; }

- (BOOL)needsRenderForSize:(NSSize)size
{
    BOOL needsRender = NO;
    if ([_condLock tryLockWhenCondition:IDLE]) {
        
        /*
         1) if we know the web view failed, the only thing we can use is the fallback icon
         2) if we're drawing a large icon and the web view hasn't failed (yet), we depend on _fullImage (which may be in disk cache)
         3) if we're drawing a small icon and the web view hasn't failed (yet), we depend on _thumbnail (so webview needs to load)
         */
        
        if (_loadFailed)
            needsRender = [_fallbackIcon needsRenderForSize:size];
        else if (FVShouldDrawFullImageWithThumbnailSize(size, _thumbnailSize))
            needsRender = (NULL == _fullImage);
        else
            needsRender = (NULL == _thumbnail);
        [self unlock];
    }
    return needsRender;
}

- (void)_webViewReceivedUnsupportedMIMEType:(NSString *)type
{
    FVAPIAssert1(pthread_main_np() != 0, @"*** threading violation *** %s requires main thread", __func__);
    
    // condition should always be LOADING, but -releaseResources may have the lock
    if ([_condLock tryLockWhenCondition:LOADING]) {
        _loadFailed = YES;
        _fallbackIcon = [FVMIMEIcon newIconWithType:type ?: @""];
        [self unlock];
    }
}

- (void)_webViewLoadFailed
{
    FVAPIAssert1(pthread_main_np() != 0, @"*** threading violation *** %s requires main thread", __func__);
    
    /*
     If a frame fails to load and the webview isn't loading anything else, bail out.
     ??? Not sure anymore why I chose that condition; maybe in case of partial failures?
     
     In addition, if a fallback icon has been created in decidePolicyForMIMEType:,
     we want to cancel loading here as a signal to draw that.  Otherwise, we may continue
     loading other frames, then draw the webview.
     */
    if (NO == [_webLoader _isLoading] || _loadFailed) {
        [self _releaseWebView];
        
        // condition should always be LOADING, but -releaseResources may have the lock
        if ([_condLock tryLockWhenCondition:LOADING]) {
            // return to -renderForSize: to handle the failure
            [_condLock unlockWithCondition:LOADED];
        }
    }    
}

- (void)_webViewDidFinishLoading
{
    FVAPIAssert1(pthread_main_np() != 0, @"*** threading violation *** %s requires main thread", __func__);
    
    // release resources called after page finished loading; it calls main thread to cancel webview and we deadlock
    if ([_condLock tryLockWhenCondition:LOADING]) {
        [_webLoader _makeViewImage];
        
        // clear out the webview, since we won't need it again
        [self _releaseWebView];
        [_condLock unlockWithCondition:LOADED];
        
        // return to -renderForSize: for scaling and caching
    }
}

- (NSString *)debugDescription
{
    NSAssert1([self tryLock], @"*** threading violation *** failed to lock before %@", NSStringFromSelector(_cmd));
    return [NSString stringWithFormat:@"%@: { \n\tURL = %@\n\tWebView = %@\n\tFull image = %@\n\tThumbnail = %@\n }", [self description], _httpURL, [_webLoader debugDescription], _fullImage, _thumbnail];
}
    
- (void)renderForSize:(NSSize)size
{
    [[self class] _startRenderingForKey:_cacheKey];

    [_condLock lockWhenCondition:IDLE];
    
    if ([NSThread instancesRespondToSelector:@selector(setName:)] && pthread_main_np() == 0)
        [[NSThread currentThread] setName:[_httpURL absoluteString]];

    // check the disk cache first
    
    // note that _fullImage may be non-NULL if we were added to the FVOperationQueue multiple times before renderForSize: was called
    if (NULL == _fullImage && FVShouldDrawFullImageWithThumbnailSize(size, _thumbnailSize))
        _fullImage = [FVCGImageCache newImageForKey:_cacheKey];
    
    // always load for the fast drawing path
    if (NULL == _thumbnail)
        _thumbnail = [FVCGImageCache newThumbnailForKey:_cacheKey];

    // unlock before calling performSelectorOnMainThread:... since it could cause a callout that tries to acquire the lock (one of the delegate methods)
    
    if (NULL == _thumbnail && NULL == _fullImage) {
        
        // make sure needsRenderForSize: knows that we're actively rendering, so renderForSize: doesn't get called again
        [_condLock unlockWithCondition:LOADING];
        dispatch_async(dispatch_get_main_queue(), ^{
            [self _startWebView];
        });
        [_condLock lockWhenCondition:LOADED];
        
        CGImageRef fullImage = NULL, thumbnail = NULL;
        
        /*
         Possible states:
         1) nil _webLoader: cancelled load
         2) non-NULL _viewImage: successfull load
         3) NULL _viewImage: failed to load
         */
        
        if (nil != _webLoader) {
            CGImageRef viewImage = [_webLoader _viewImage];
            if (NULL != viewImage) {
                
                CGImageRelease(_fullImage);
                _fullImage = FVCreateResampledFullImage(viewImage);
                
                // resample to a thumbnail size that will draw quickly
                CGImageRelease(_thumbnail);
                _thumbnail = FVCreateResampledThumbnail(viewImage);
                
                // keep local references for caching, so we can unlock and notify observers for drawing (can't draw if we're holding the lock)
                fullImage = CGImageRetain(_fullImage);
                thumbnail = CGImageRetain(_thumbnail);
                
                // dispose of this immediately if we're not going to draw it; we can read from the cache if it's needed later
                if (FVShouldDrawFullImageWithThumbnailSize(size, _thumbnailSize) == NO) {
                    CGImageRelease(_fullImage);
                    _fullImage = NULL;
                }
            }
            else {
                _loadFailed = YES;
                // _fallbackIcon is created lazily in drawinRect:inContext: on the main thread
            }
            
            // get rid of the loader
            _webLoader = nil;
        }
        // don't allocate anything for a load that was cancelled (releaseResources called during load)
        
        // unlock before caching images so drawing can take place
        [_condLock unlockWithCondition:IDLE];
        
        if (fullImage) [FVCGImageCache cacheImage:fullImage forKey:_cacheKey];
        if (thumbnail) [FVCGImageCache cacheThumbnail:thumbnail forKey:_cacheKey];
        
        CGImageRelease(fullImage);
        CGImageRelease(thumbnail);
    }
    else {
        [_condLock unlockWithCondition:IDLE];
    }
    
    [[self class] _stopRenderingForKey:_cacheKey];
}

- (FVIcon *)_fallbackIcon {
    if (_loadFailed && _fallbackIcon == NULL) {
        if ([_httpURL isFileURL])
            _fallbackIcon = [FVFinderIcon newWithURL:_httpURL drawsLinkBadge:_drawsLinkBadge];
        else
            _fallbackIcon = [FVFinderIcon newWithURLScheme:[_httpURL scheme]];
    }
    return _fallbackIcon;
}

- (void)fastDrawInRect:(NSRect)dstRect ofContext:(CGContextRef)context;
{
    if ([_condLock tryLockWhenCondition:IDLE]) {
        // prefer drawing the thumbnail if we have it
        CGImageRef image = _thumbnail;
        
        // if we have _fullImage, we're guaranteed to have _thumbnail
        if (image == NULL && _fullImage && FVShouldDrawFullImageWithThumbnailSize(FVSizeForRectInContext(dstRect, context), _thumbnailSize))
            image = _fullImage;
        
        if (image) {
            [self _drawImage:image inRect:dstRect ofContext:context];
            [self unlock];
            if (_drawsLinkBadge)
                [self _badgeIconInRect:dstRect ofContext:context];
        } else if (_loadFailed && [self _fallbackIcon]) {
            [_fallbackIcon drawInRect:dstRect ofContext:context];
            [self unlock];
        } else {
            [self unlock];
            [self _drawPlaceholderInRect:dstRect ofContext:context];
        }
        
    }
    else {
        [self _drawPlaceholderInRect:dstRect ofContext:context];
    }
}

- (void)drawInRect:(NSRect)dstRect ofContext:(CGContextRef)context 
{ 
    if ([_condLock tryLockWhenCondition:IDLE]) {
        
        CGImageRef image = NULL;
        
        // if we have _fullImage, we're guaranteed to have _thumbnail
        if (_fullImage && FVShouldDrawFullImageWithThumbnailSize(FVSizeForRectInContext(dstRect, context), _thumbnailSize))
            image = _fullImage;
        else
            image = _thumbnail;
        
        if (image) {
            [self _drawImage:image inRect:dstRect ofContext:context];
            [self unlock];
            if (_drawsLinkBadge)
                [self _badgeIconInRect:dstRect ofContext:context];
        } else if (_loadFailed && [self _fallbackIcon]) {
            [_fallbackIcon drawInRect:dstRect ofContext:context];
            [self unlock];
        } else {
            [self unlock];
            [self _drawPlaceholderInRect:dstRect ofContext:context];
        }
        
    }
    else {
        [self _drawPlaceholderInRect:dstRect ofContext:context];
    }
}

@end


@implementation _FVWebLoader

// size of the view frame; large enough to fit a reasonably sized page
+ (NSSize)_webViewSize { return NSMakeSize(1000, 900); }

- (id)init {
    self = [super init];
    if (self) {
        NSSize size = [[self class] _webViewSize];
        _webView = [[WebView alloc] initWithFrame:NSMakeRect(10, 10, size.width - 20, size.height - 20)];
        _redirectedFrames = [NSCountedSet new];
        _icon = nil;
        _viewImage = NULL;
        
        NSString *prefIdentifier = [NSString stringWithFormat:@"%@.%@", [[NSBundle bundleForClass:[FVWebViewIcon class]] bundleIdentifier], [FVWebViewIcon class]];
        [_webView setPreferencesIdentifier:prefIdentifier];
        
        WebPreferences *prefs = [_webView preferences];
        [prefs setPlugInsEnabled:NO];
        [prefs setJavaEnabled:NO];
        [prefs setJavaScriptCanOpenWindowsAutomatically:NO];
        [prefs setJavaScriptEnabled:NO];
        [prefs setAllowsAnimatedImages:NO];
        [prefs setPrivateBrowsingEnabled:YES];
        
        /*
         WebCacheModelDocumentViewer is the most memory-efficient setting; remote resources are still cached to disk,
         supposedly, but in practice this doesn't seem to happen (or else they're pruned too early).  Using
         WebCacheModelDocumentBrowser gives much better performance, and memory usage is the same or less, particularly
         if you have multiple pages loading the same resources (e.g., many ScienceDirect thumbnails).
         */
        if ([prefs respondsToSelector:@selector(setCacheModel:)])
            [prefs setCacheModel:WebCacheModelDocumentBrowser];
    }
    return self;
}

- (void)dealloc
{
    CGImageRelease(_viewImage);
}

- (void)_loadURL:(NSURL *)httpURL forIcon:(FVWebViewIcon *)icon
{
    _icon = icon;
    
    // See also http://lists.apple.com/archives/quicklook-dev/2007/Nov/msg00047.html
    // Note: changed from blocking to non-blocking; we now just keep state and rely on the delegate methods.
    
    [_webView setFrameLoadDelegate:self];
    [_webView setPolicyDelegate:self];
    [_webView setResourceLoadDelegate:self];
    
    NSURLRequest *request = [NSURLRequest requestWithURL:httpURL cachePolicy:NSURLRequestReturnCacheDataElseLoad timeoutInterval:60.0];
    [[_webView mainFrame] loadRequest:request];
}

- (void)_makeViewImage
{
    // actual size of the view
    NSSize size = [[self class] _webViewSize];
    CGFloat margin = 10.0;
    CGFloat r = 5.0;
    
    // display the main frame's view directly to avoid showing the scrollers
    WebFrameView *view = [[_webView mainFrame] frameView];
    [view setAllowsScrolling:NO];
    
    [_webView setFrame:NSMakeRect(margin, margin, size.width - 2.0 * margin, size.height - 2.0 * margin)];
    /*
     Force document layout.  This was added as a workaround for a bug introduced with Safari 4.0.3 on 10.5.8,
     where setAllowsScrolling:NO caused a white page to be drawn.  Interestingly, it also fixes some prior
     display problems with sciencedirect.com thumbnails, so it's likely that setAllowsScrolling: has never
     worked correctly.  Note that [[view documentView] setNeedsLayout:] is not sufficient, so I conclude that
     displayRectIgnoringOpacity:inContext: doesn't go through drawRect: (impossible), or the WebDocumentView
     protocol is not correctly implemented.
     */
    [[view documentView] layout];
    
    FVBitmapContext *bitmapContext = [FVBitmapContext bitmapContextWithSize:size];
    CGContextRef context = [bitmapContext graphicsPort];
    NSGraphicsContext *nsContext = [_webView isFlipped] ? [bitmapContext flippedGraphicsContext] : [bitmapContext graphicsContext];
    
    CGContextSaveGState(context);
    CGContextClearRect(context, CGRectMake(0, 0, size.width, size.height));
    CGContextMoveToPoint(context, 0.0, r);
    CGContextAddArcToPoint(context, 0.0, 0.0, size.width, 0.0, r);
    CGContextAddArcToPoint(context, size.width, 0.0, size.width, size.height, r);
    CGContextAddArcToPoint(context, size.width, size.height, 0.0, size.height, r);
    CGContextAddArcToPoint(context, 0.0, size.height, 0.0, 0.0, r);
    CGContextClosePath(context);
    CGContextSetRGBFillColor(context, 1.0, 1.0, 1.0, 1.0);
    CGContextFillPath(context);
    CGContextRestoreGState(context);
    
    CGContextSaveGState(context);
    CGContextTranslateCTM(context, margin, margin);
    [_webView displayRectIgnoringOpacity:[_webView bounds] inContext:nsContext];
    CGContextRestoreGState(context);
    
    // temporary CGImage from the full webview
    _viewImage = CGBitmapContextCreateImage(context);
}

- (BOOL)_releaseWebView
{
    if (_webView == nil)
        return NO;
    _icon = nil;
    [_webView setPolicyDelegate:nil];
    [_webView setFrameLoadDelegate:nil];
    [_webView setResourceLoadDelegate:nil];
    [_webView stopLoading:nil];
    FVAPIAssert([_webView downloadDelegate] == nil, @"downloadDelegate non-nil");
    FVAPIAssert([_webView UIDelegate] == nil, @"UIDelegate non-nil");
    // autorelease instead of release to workaround rdar://problem/9923439 (WebKit: crash when loading cancelled due to policy delegate callout)
    FVRetainAutorelease(_webView);
    _webView = nil;
    return YES;
}

- (BOOL)_isLoading { return [_webView isLoading]; }

- (CGImageRef)_viewImage { return _viewImage; }

- (NSString *)debugDescription
{
    return [NSString stringWithFormat:@"%@: %@", [self class], _webView];
}

- (void)webView:(WebView *)sender didFailProvisionalLoadWithError:(NSError *)error forFrame:(WebFrame *)frame;
{
    FVAPIParameterAssert([sender isEqual:_webView]);
    [_icon _webViewLoadFailed];
}

- (void)webView:(WebView *)sender didFailLoadWithError:(NSError *)error forFrame:(WebFrame *)frame;
{
    FVAPIParameterAssert([sender isEqual:_webView]);
    [_icon _webViewLoadFailed];
}

/*
 
 Notes on workarounds for rdar://problem/7025679
 
 Redirect and -isLoading don't work as I expected.  As an example, this page
 
 http://dx.doi.org/10.1175/1520-0426(2003)20%3C730:AACEAF%3E2.0.CO;2
 
 does a server side redirect to
 
 http://journals.allenpress.com/jrnlserv/?request=get-abstract&doi=10.1175/1520-0426(2003)20%3C730:AACEAF%3E2.0.CO;2
 
 which then does a client side redirect to
 
 http://ams.allenpress.com/perlserv/?request=get-abstract&doi=10.1175%2F1520-0426(2003)20%3C730:AACEAF%3E2.0.CO%3B2
 
 -[WebView isLoading] returns NO after the journals.allenpress.com URL has loaded, but that's before the ams.allenpress.com
 URL has started loading.  Hence, we track client side redirected frames between the redirect and their provisional load,
 and use that in conjunction with -[WebView isLoading].  This is essentially Apple's suggested workaround, and they say
 WebKit works as designed here so 7025679 was marked "Behaves Correctly."
 
 Related: rdar://problem/7046376 (add API or callback for complete loading)
          rdar://problem/7046354 (improve documentation for willPerformClientRedirectToURL:)
 
 */

- (void)webView:(WebView *)sender willPerformClientRedirectToURL:(NSURL *)URL delay:(NSTimeInterval)seconds fireDate:(NSDate *)date forFrame:(WebFrame *)frame
{
    // client redirect is delayed, and -[WebView isLoading] returns NO until the provisional load starts
    [_redirectedFrames addObject:frame];
}

- (void)webView:(WebView *)sender didCancelClientRedirectForFrame:(WebFrame *)frame;
{
    [_redirectedFrames removeObject:frame];
}

- (void)webView:(WebView *)sender didStartProvisionalLoadForFrame:(WebFrame *)frame;
{
    // once a provisional load has started, -[WebView isLoading] will return correct status
    [_redirectedFrames removeObject:frame];
}

- (void)webView:(WebView *)sender didFinishLoadForFrame:(WebFrame *)frame
{
    FVAPIAssert1(pthread_main_np() != 0, @"*** threading violation *** %s requires main thread", __func__);
    FVAPIParameterAssert([sender isEqual:_webView]);

    // wait until all frames are loaded; perform after a delay because of redirect problems
    if (NO == [_webView isLoading] && [_redirectedFrames count] == 0)
        [_icon _webViewDidFinishLoading];
}

- (void)webView:(WebView *)sender decidePolicyForMIMEType:(NSString *)type request:(NSURLRequest *)request frame:(WebFrame *)frame decisionListener:(id < WebPolicyDecisionListener >)listener
{
    FVAPIAssert1(pthread_main_np() != 0, @"*** threading violation *** %s requires main thread", __func__);
    FVAPIParameterAssert([sender isEqual:_webView]);
    
    /*
     !!! Better to just load text/html and ignore everything else?  The point of implementing this method is to ignore PDF.
     It doesn't show up in the thumbnail and it's slow to load, so there's no point in loading it.  Plugins are disabled,
     so stuff like Flash should be ignored anyway, and WebKit doesn't try to display PostScript AFAIK.
    
     Documentation says the default implementation checks "If request is not a directory", which is...odd.
     See http://trac.webkit.org/projects/webkit/browser/trunk/WebKit/mac/DefaultDelegates/WebDefaultPolicyDelegate.m
     */
    
    CFStringRef theUTI = type == nil ? NULL : UTTypeCreatePreferredIdentifierForTag(kUTTagClassMIMEType, (__bridge CFStringRef)type, NULL);
    
    // FVWebViewIcon handles .webarchive files, so implement the standard file: URL handler
    if ([[request URL] isFileURL]) {
        BOOL isDirectory = NO;
        [[NSFileManager defaultManager] fileExistsAtPath:[[request URL] path] isDirectory:&isDirectory];
        if (isDirectory) {
            [listener ignore];
        } else if ([[sender class] canShowMIMEType:type]) {
            [listener use];
        } else {
            [listener ignore];
        }
    }
    else if (type == nil) {
        [listener ignore];
    }
    else if (NO == [[sender class] canShowMIMEType:type] ||
             (NULL != theUTI && FALSE == UTTypeConformsTo(theUTI, kUTTypeText))) {
        [_icon _webViewReceivedUnsupportedMIMEType:(__bridge NSString *)theUTI];
        // this triggers webView:didFailProvisionalLoadWithError:forFrame:
        [listener ignore];
    }
    else {
        [listener use];
    }
    
    if (theUTI) CFRelease(theUTI);
}

// should only be relevant for clicking links, but implement it anyway
- (void)webView:(WebView *)sender decidePolicyForNewWindowAction:(NSDictionary *)actionInformation request:(NSURLRequest *)request newFrameName:(NSString *)frameName decisionListener:(id < WebPolicyDecisionListener >)listener
{
    FVAPIAssert1(pthread_main_np() != 0, @"*** threading violation *** %s requires main thread", __func__);
    FVAPIParameterAssert([sender isEqual:_webView]);
    [listener ignore];
}

- (void)webView:(WebView *)sender resource:(id)identifier didReceiveAuthenticationChallenge:(NSURLAuthenticationChallenge *)challenge fromDataSource:(WebDataSource *)dataSource
{
    FVAPIAssert1(pthread_main_np() != 0, @"*** threading violation *** %s requires main thread", __func__);
    FVAPIParameterAssert([sender isEqual:_webView]);
    /*
     Causes rendering of a 401 (unauthorized) page here.  Callout to stopLoading:
     or _handleWebView:loadError:forFrame: will cause a crash in the URL loader.
     */
    [[challenge sender] continueWithoutCredentialForAuthenticationChallenge:challenge];
}

@end

