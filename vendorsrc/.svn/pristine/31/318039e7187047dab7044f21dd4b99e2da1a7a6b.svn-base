//
//  FVPDFIcon.m
//  FileView
//
//  Created by Adam Maxwell on 10/21/07.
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

#import "FVPDFIcon.h"
#import <pthread.h>

#import "_FVMappedDataProvider.h"
#import "_FVSplitSet.h"

@interface FVLockedPDFIcon : FVIcon {
@protected
    CGImageRef _fullImage;
    CGImageRef _thumbnail;
}
+ (id)sharedIcon;
@end

static pthread_mutex_t  _releaseLock;
static _FVSplitSet     *_releaseableIcons = nil;
static CGLayerRef       _pageLayer = NULL;
static NSMapTable      *_documentPageCounts = nil;
static pthread_mutex_t  _pageCountsLock;

@implementation FVPDFIcon

+ (void)initialize
{
    FVINITIALIZE(FVPDFIcon);
    
    pthread_mutex_init(&_releaseLock, NULL);
    pthread_mutex_init(&_pageCountsLock, NULL);
    
    const CGSize layerSize = { 1, 1 };
    CGContextRef context = [FVWindowGraphicsContextWithSize(NSSizeFromCGSize(layerSize)) graphicsPort];
    _pageLayer = CGLayerCreateWithContext(context, layerSize, NULL);
    context = CGLayerGetContext(_pageLayer);
    CGContextSetFillColorWithColor(context, CGColorGetConstantColor(kCGColorWhite));
    CGRect pageRect = CGRectZero;
    pageRect.size = CGLayerGetSize(_pageLayer);
    CGContextClipToRect(context, pageRect);
    CGContextFillRect(context, pageRect);
}

/*
 Problem: what happens if we have 130 mapped providers (so +maxSizeExceeded is true),
 yet only 80 have been marked as releaseable?  If the split is 100, -oldObjects always
 returns an empty set, but it keeps getting called repeatedly.  The split value, then,
 should always be less than (MAX_MAPPED_PROVIDER_COUNT / 2) to avoid wasted calls to
 -oldObjects and -removeOldObjects.
*/
+ (void)_addIconForMappedRelease:(FVPDFIcon *)anIcon;
{
    pthread_mutex_lock(&_releaseLock);
    if (_releaseableIcons == nil) {
        unsigned char split = [_FVMappedDataProvider maxProviderCount] / 2 - 1;
        _releaseableIcons = [[_FVSplitSet alloc] initWithSplit:split];
    }
    [_releaseableIcons addObject:anIcon];
    NSHashTable *oldObjects = nil;
    // ??? is the second condition really required?
    if ([_FVMappedDataProvider maxSizeExceeded] || [_releaseableIcons count] >= [_releaseableIcons split] * 2) {
        // copy inside the lock, then perform the slower _releaseMappedResources operations outside of it
        oldObjects = [_releaseableIcons oldObjects];
        // remove the first 100 objects, since the recently added ones are more likely to be needed again (scrolling up and down)
        [_releaseableIcons removeOldObjects];
    }
    pthread_mutex_unlock(&_releaseLock);
    
    for (FVPDFIcon *oldIcon in oldObjects)
        [oldIcon _releaseMappedResources];
}

+ (void)_removeIconForMappedRelease:(FVPDFIcon *)anIcon;
{
    pthread_mutex_lock(&_releaseLock);
    [_releaseableIcons removeObject:anIcon];
    pthread_mutex_unlock(&_releaseLock);    
}

+ (BOOL)canInitWithURL:(NSURL *)aURL withType:(NSString *)type
{
    return UTTypeConformsTo((__bridge CFStringRef)type, kUTTypePDF);
}

- (id)initWithURL:(NSURL *)aURL drawsLinkBadge:(BOOL)drawsLinkBadge
{
    NSParameterAssert([aURL isFileURL]);
    self = [super initWithURL:aURL drawsLinkBadge:drawsLinkBadge];
    if (self) {
        
        // this is set when we create a pdf doc
        _fullSize = NSZeroSize;
        // Set a default size to a typical aspect ratio.
        _thumbnailSize = NSMakeSize(FVDefaultPaperWidth * FVDefaultScale, FVDefaultPaperHeight * FVDefaultScale);
        __FVPDFIconLimitThumbnailSize(&_thumbnailSize);
        
        _pdfDoc = NULL;
        _isMapped = NO;
        _pdfPage = NULL;
        _thumbnail = NULL;
        
        // must be > 1 to be valid
        _currentPage = 1;
        
        // initialize to zero so we know whether to load the PDF document
        _pageCount = 0;
        
        _isLocked = NO;
    }
    return self;
}

- (void)dealloc
{
    [[self class] _removeIconForMappedRelease:self];
    if (_pdfDoc && _isMapped) [_FVMappedDataProvider releaseProviderForURL:_fileURL];
    CGImageRelease(_thumbnail);
    CGPDFDocumentRelease(_pdfDoc);
}

- (BOOL)canReleaseResources;
{
    return (NULL != _thumbnail || NULL != _pdfPage);
}

- (void)_releaseMappedResources
{
    if ([self tryLock]) {
    
        if (NULL != _pdfDoc) {
            _pdfPage = NULL;
            if (_isMapped) [_FVMappedDataProvider releaseProviderForURL:_fileURL];
            CGPDFDocumentRelease(_pdfDoc);
            _pdfDoc = NULL;
        }
        [self unlock];
    }
}

- (void)releaseResources 
{
    // don't lock for this since it may call _releaseMappedResources immediately and deadlock (and the lock isn't needed anyway)
    if (_pdfDoc) 
        [[self class] _addIconForMappedRelease:self];
    
    if ([self tryLock]) {
        CGImageRelease(_thumbnail);
        _thumbnail = NULL;
        [self unlock];
    }
}

- (void)recache;
{
    [FVCGImageCache invalidateCachesForKey:_cacheKey];
    pthread_mutex_lock(&_pageCountsLock);
    if (_documentPageCounts)
        NSMapRemove(_documentPageCounts, (__bridge void *)_cacheKey);
    pthread_mutex_unlock(&_pageCountsLock);
    [self lock];
    CGImageRelease(_thumbnail);
    _thumbnail = NULL;
    if (_pdfDoc && _isMapped) [_FVMappedDataProvider releaseProviderForURL:_fileURL];
    CGPDFDocumentRelease(_pdfDoc);
    _pdfDoc = NULL;
    _pdfPage = NULL;
    _currentPage = 1;
    _pageCount = 0;
    _isLocked = NO;
    _isMapped = NO;
    [self unlock];
}

- (NSUInteger)pageCount { return _pageCount; }

- (NSUInteger)currentPageIndex { return _currentPage; }

- (void)showNextPage;
{
    [self lock];
    if (_currentPage < _pageCount) {
        _currentPage++;
        _pdfPage = NULL;
        CGImageRelease(_thumbnail);
        _thumbnail = NULL;
    }
    [self unlock];
}

- (void)showPreviousPage;
{
    [self lock];
    if (_currentPage > 1) {
        _currentPage--;
        _pdfPage = NULL;
        CGImageRelease(_thumbnail);
        _thumbnail = NULL;
    }
    [self unlock];
}

- (void)showFirstPage;
{
    [self lock];
    if (_currentPage != 1) {
        _currentPage = 1;
        _pdfPage = NULL;
        CGImageRelease(_thumbnail);
        _thumbnail = NULL;
    }
    [self unlock];
}

- (void)showLastPage;
{
    [self lock];
    if (_currentPage != _pageCount) {
        _currentPage = _pageCount;
        _pdfPage = NULL;
        CGImageRelease(_thumbnail);
        _thumbnail = NULL;
    }
    [self unlock];
}

// roughly 50% of a typical page minimum dimension
#define FVMaxPDFThumbnailDimension 310.0

// used to constrain thumbnail size for huge pages
static bool __FVPDFIconLimitThumbnailSize(NSSize *size)
{
    CGFloat dimension = MAX(size->width, size->height);
    CGFloat maxDimension = FVMaxPDFThumbnailDimension * FVDefaultScale;
    if (dimension <= maxDimension)
        return false;
    
    size->width = round(size->width * maxDimension / dimension);
    size->height = round(size->height * maxDimension / dimension);
    return true;
}

- (CGPDFDocumentRef)_newPDFDocument
{
    CGPDFDocumentRef document = NULL;
    if (FVCanMapFileAtURL(_fileURL))
        document = CGPDFDocumentCreateWithProvider([_FVMappedDataProvider dataProviderForURL:_fileURL]);
    
    if (document) {
        _isMapped = YES;
    }
    else {
        _isMapped = NO;
        document = CGPDFDocumentCreateWithURL((CFURLRef)_fileURL);
    }
    return document;
}

- (void)_drawPageInRect:(NSRect)pageRect ofContext:(CGContextRef)ctxt
{
    if (_pdfPage == NULL || _isLocked)
        return;
    
    // CGPDFPageGetDrawingTransform only downscales the page; when we need to scale up, add an overall scaling ourselves to let CGPDF downscale
    CGRect rect = NSRectToCGRect(pageRect);
    CGSize pageSize = CGPDFPageGetBoxRect(_pdfPage, kCGPDFCropBox).size;
    CGFloat s;
    if (0 == (CGPDFPageGetRotationAngle(_pdfPage) % 180))
        s = ceil(fmin(rect.size.width / pageSize.width, rect.size.height / pageSize.height));
    else
        s = ceil(fmin(rect.size.width / pageSize.height, rect.size.height / pageSize.width));
    CGAffineTransform t;
    if (s > 1.0) {
        rect.origin.x /= s;
        rect.origin.y /= s;
        rect.size.width /= s;
        rect.size.height /= s;
        t = CGAffineTransformConcat(CGPDFPageGetDrawingTransform(_pdfPage, kCGPDFCropBox, rect, 0, true), CGAffineTransformMakeScale(s, s));
    } else {
        t = CGPDFPageGetDrawingTransform(_pdfPage, kCGPDFCropBox, rect, 0, true);
    }
    CGContextSaveGState(ctxt);
    CGContextConcatCTM(ctxt, t);
    CGContextClipToRect(ctxt, CGPDFPageGetBoxRect(_pdfPage, kCGPDFCropBox));
    CGContextDrawPDFPage(ctxt, _pdfPage);
    CGContextRestoreGState(ctxt);
}

- (void)renderForSize:(NSSize)size
{  
    [[self class] _startRenderingForKey:_cacheKey];
    // hold the lock while initializing these variables, so we don't waste time trying to render again, since we may be returning YES from needsRender
    [self lock];
    
    if ([NSThread instancesRespondToSelector:@selector(setName:)] && pthread_main_np() == 0)
        [[NSThread currentThread] setName:[_fileURL path]];
    
    // only the first page is cached to disk; ignore this branch if we should be drawing a later page or if the size has changed
    
    // handle the case where multiple render tasks were pushed into the queue before renderForSize: was called
    if ((NULL != _thumbnail || NULL != _pdfDoc) && 1 == _currentPage) {
        
        BOOL exitEarly;
        // if _thumbnail is non-NULL, we're guaranteed that _thumbnailSize has been initialized correctly
        
        // always want _thumbnail for the fast drawing path
        if (FVShouldDrawFullImageWithThumbnailSize(size, _thumbnailSize))
            exitEarly = (NULL != _pdfDoc && (NULL != _pdfPage || _isLocked) && NULL != _thumbnail);
        else
            exitEarly = (NULL != _thumbnail);

        // !!! early return
        if (exitEarly) {
            [self unlock];
            [[self class] _stopRenderingForKey:_cacheKey];
            return;
        }
    }
    
    if (NULL == _thumbnail && 1 == _currentPage) {
        
        _thumbnail = [FVCGImageCache newThumbnailForKey:_cacheKey];
        BOOL exitEarly = NO;
        
        // This is an optimization to avoid loading the PDF document unless absolutely necessary.  If the icon was cached by a different FVPDFIcon instance, _pageCount won't be correct and we have to continue on and load the PDF document.  In that case, our sizes will be overwritten, but the thumbnail won't be recreated.  If we need to render something that's larger than the thumbnail by 20%, we have to continue on and make sure the PDF doc is loaded as well.
        
        if (NULL != _thumbnail) {
            _thumbnailSize = FVCGImageSize(_thumbnail);
            pthread_mutex_lock(&_pageCountsLock);
            if (_documentPageCounts && NSMapMember(_documentPageCounts, (__bridge void *)_cacheKey, NULL, (void **)&_pageCount)) {
                if (_pageCount == NSNotFound) {
                    _isLocked = YES;
                    _pageCount = 1;
                } else {
                    _isLocked = NO;
                }
            }
            pthread_mutex_unlock(&_pageCountsLock);
            NSParameterAssert(_thumbnailSize.width > 0 && _thumbnailSize.height > 0);
            exitEarly = NO == FVShouldDrawFullImageWithThumbnailSize(size, _thumbnailSize) && _pageCount > 0;
        }
                
        // !!! early return
        if (exitEarly) {
            [self unlock];
            [[self class] _stopRenderingForKey:_cacheKey];
            return;
        }
    }    
    
    if (NULL == _pdfPage) {
        
        if (NULL == _pdfDoc) {
            _pdfDoc = [self _newPDFDocument];
            _pageCount = CGPDFDocumentGetNumberOfPages(_pdfDoc);
            _isLocked = NO;
            // won't be able to display this document if it can't be unlocked with the empty string
            if (_pdfDoc) {
                if (CGPDFDocumentIsEncrypted(_pdfDoc) && CGPDFDocumentUnlockWithPassword(_pdfDoc, "") == false)
                    _pageCount = 1;
                _isLocked = CGPDFDocumentIsUnlocked(_pdfDoc) == false;
                // let icons who use cached thumbnails know the page count or locked status
                pthread_mutex_lock(&_pageCountsLock);
                if (nil == _documentPageCounts)
                    _documentPageCounts = NSCreateMapTable(NSObjectMapKeyCallBacks, NSIntegerMapValueCallBacks, 0);
                NSMapInsert(_documentPageCounts, (__bridge void *)_cacheKey, (const void *)(_isLocked ? NSNotFound : _pageCount));
                pthread_mutex_unlock(&_pageCountsLock);
            }
        }
        
        // The file had to exist when the icon was created, but loading the document can fail if the underlying file was moved out from under us afterwards (e.g. by BibDesk's autofile).  NB: CGPDFDocument uses 1-based indexing.
        if (_pdfDoc && _pageCount > 0 && _isLocked == NO)
            _pdfPage = CGPDFDocumentGetPage(_pdfDoc, _currentPage);
        
        if (_pdfPage) {
            CGSize pageSize = CGPDFPageGetBoxRect(_pdfPage, kCGPDFCropBox).size;
            
            // these may have been bogus before
            if (0 == (CGPDFPageGetRotationAngle(_pdfPage) % 180))
                _fullSize = NSMakeSize(pageSize.width * FVDefaultScale, pageSize.height * FVDefaultScale);
            else
                _fullSize = NSMakeSize(pageSize.height * FVDefaultScale, pageSize.width * FVDefaultScale);
            
            // scale appropriately; small PDF images, for instance, don't need scaling
            _thumbnailSize = _fullSize;   
            
            // !!! should probably keep multiple rasters instead of this hack, just as for other icons; drawing medium-sized PDF thumbnails gives lousy scrolling performance
           __FVPDFIconLimitThumbnailSize(&_thumbnailSize);
        } else {
            // this could only happen when the PDF is locked, we need a size for the aspect ratio to draw the background for the locked icon
            _fullSize = _thumbnailSize;
        }
    }

    // local ref for caching to disk
    CGImageRef thumbnail = NULL;

    // don't bother redrawing this if it already exists, since that's a big waste of time
    
    if (NULL == _thumbnail) {
        
        CGContextRef ctxt = [[FVBitmapContext bitmapContextWithSize:_thumbnailSize] graphicsPort];

        // set a white page background
        NSRect pageRect = NSZeroRect;
        pageRect.size = _thumbnailSize;
        CGContextDrawLayerInRect(ctxt, NSRectToCGRect(pageRect), _pageLayer);
        
        // draw the page if anything to draw
        [self _drawPageInRect:pageRect ofContext:ctxt];
        
        CGImageRelease(_thumbnail);
        _thumbnail = CGBitmapContextCreateImage(ctxt);
        
        // okay to call cacheImage:forKey: even if the image is already cached
        // unless _pdfDoc is NULL, which can happen when the file is moved, e.g by BibDesk's auto-file
        if (1 == _currentPage && NULL != _thumbnail && NULL != _pdfDoc)
            thumbnail = CGImageRetain(_thumbnail);
        
    }
    [self unlock];
    
    // okay to draw, but now cache to disk before allowing others to read from disk
    if (thumbnail) [FVCGImageCache cacheThumbnail:thumbnail forKey:_cacheKey];
    CGImageRelease(thumbnail);

    [[self class] _stopRenderingForKey:_cacheKey];
}

- (BOOL)needsRenderForSize:(NSSize)size 
{
    [[self class] _removeIconForMappedRelease:self];
    BOOL needsRender = NO;
    if ([self tryLock]) {
        // If we're drawing full size, don't bother loading the thumbnail if we have a PDFPage.  It can be quicker just to draw the page if the document is already loaded, rather than loading the thumbnail from cache.
        if (FVShouldDrawFullImageWithThumbnailSize(size, _thumbnailSize))
            needsRender = (NULL == _pdfPage) && (_pdfDoc == NULL || _isLocked == NO);
        else
            needsRender = (NULL == _thumbnail);
        [self unlock];
    }
    return needsRender;
}

/*
 For PDF/PS icons, we always use trylock and draw a blank page if that fails.  Otherwise the drawing thread will wait for rendering to relinquish the lock (which can be really slow for PDF).  This is a major problem when scrolling.
 */

- (void)fastDrawInRect:(NSRect)dstRect ofContext:(CGContextRef)context
{    
    // draw thumbnail if present, regardless of the size requested
    if (NO == [self tryLock]) {
        // no lock, so just draw the blank page and bail out
        [self _drawPlaceholderInRect:dstRect ofContext:context];
    }
    else if (_isLocked)
    {
        [self unlock];
        [[FVLockedPDFIcon sharedIcon] fastDrawInRect:dstRect ofContext:context];
        if (_drawsLinkBadge)
            [self _badgeIconInRect:dstRect ofContext:context];
    }
    else if (NULL != _thumbnail) {
        NSRect drawRect = FVDrawingRectForRectInContext(dstRect, FVCGImageSize(_thumbnail), context);
        CGContextDrawImage(context, NSRectToCGRect(drawRect), _thumbnail);
        [self unlock];
        if (_drawsLinkBadge)
            [self _badgeIconInRect:dstRect ofContext:context];
    }
    else {
        [self unlock];
        [self _drawPlaceholderInRect:dstRect ofContext:context];
    }
}

- (void)drawInRect:(NSRect)dstRect ofContext:(CGContextRef)context;
{
    if (NO == [self tryLock]) {
        [self _drawPlaceholderInRect:dstRect ofContext:context];
    }
    else if (_isLocked) {
        [self unlock];
        [[FVLockedPDFIcon sharedIcon] drawInRect:dstRect ofContext:context];
        if (_drawsLinkBadge)
            [self _badgeIconInRect:dstRect ofContext:context];
    }
    else if (FVShouldDrawFullImageWithThumbnailSize(FVSizeForRectInContext(dstRect, context), _thumbnailSize) && NULL != _pdfDoc) {
        // draw the PDF page for full size, if we have loaded the document
        
        // when we have a _pdfDoc, we should always have _fullSize set
        NSRect drawRect = FVDrawingRectForRectInContext(dstRect, _fullSize, context);
        
        // don't clip, because the caller has a shadow set
        CGContextDrawLayerInRect(context, NSRectToCGRect(drawRect), _pageLayer);

        // get rid of any shadow, or we may draw a text shadow if the page is transparent
        CGContextSaveGState(context);
        CGContextSetShadowWithColor(context, CGSizeZero, 0, NULL);
        
        // draw the page if anything to draw
        [self _drawPageInRect:drawRect ofContext:context];
        
        [self unlock];
        if (_drawsLinkBadge)
            [self _badgeIconInRect:dstRect ofContext:context];
        
        // restore shadow
        CGContextRestoreGState(context);
    }
    else if (NULL != _thumbnail) {
        // draw the thumbnail if the rect is small or we have no PDF document (yet)
        NSRect drawRect = FVDrawingRectForRectInContext(dstRect, FVCGImageSize(_thumbnail), context);
        CGContextDrawImage(context, NSRectToCGRect(drawRect), _thumbnail);
        [self unlock];
        if (_drawsLinkBadge)
            [self _badgeIconInRect:dstRect ofContext:context];
    }
    else {
        // no doc and no thumbnail
        [self unlock];
        [self _drawPlaceholderInRect:dstRect ofContext:context];
    }
}

- (NSURL *)_fileURL { return _fileURL; }

- (void)_setFileURL:(NSURL *)aURL
{
    _fileURL = [aURL copy];
}

@end

@implementation FVPDFDIcon

+ (BOOL)canInitWithURL:(NSURL *)aURL withType:(NSString *)type
{
    return UTTypeConformsTo((__bridge CFStringRef)type, FVSTR("net.sourceforge.skim-app.pdfd"));
}

static NSURL * __FVCreatePDFURLForPDFBundleURL(NSURL *aURL)
{
    NSCParameterAssert(pthread_main_np() != 0);
    NSString *filePath = [aURL path];
    NSArray *files = [[NSFileManager defaultManager] subpathsAtPath:filePath];
    NSString *fileName = [[[filePath lastPathComponent] stringByDeletingPathExtension] stringByAppendingPathExtension:@"pdf"];
    NSString *pdfFile = nil;
    
    if ([files containsObject:fileName]) {
        pdfFile = fileName;
    } else {
        NSUInteger idx = [[files valueForKeyPath:@"pathExtension.lowercaseString"] indexOfObject:@"pdf"];
        if (idx != NSNotFound)
            pdfFile = [files objectAtIndex:idx];
    }
    if (pdfFile)
        pdfFile = [filePath stringByAppendingPathComponent:pdfFile];
    return pdfFile ? [[NSURL alloc] initFileURLWithPath:pdfFile] : nil;
}

// return the same thing as PDF; just a container for the URL, until actually asked to render the PDF file
- (id)initWithURL:(NSURL *)aURL drawsLinkBadge:(BOOL)drawsLinkBadge
{
    NSParameterAssert([aURL isFileURL]);
    self = [super initWithURL:aURL drawsLinkBadge:drawsLinkBadge];
    if (self) {
        aURL = __FVCreatePDFURLForPDFBundleURL([self _fileURL]);
        if (aURL) {
            [self _setFileURL:aURL];
        } else {
            self = nil;
        }
    }
    return self;
}

@end

@implementation FVLPDFIcon

+ (BOOL)canInitWithURL:(NSURL *)aURL withType:(NSString *)type
{
    return UTTypeConformsTo((__bridge CFStringRef)type, FVSTR("com.apple.localized-pdf-bundle"));
}

// return the same thing as PDF; just a container for the URL, until actually asked to render the PDF file
- (id)initWithURL:(NSURL *)aURL drawsLinkBadge:(BOOL)drawsLinkBadge
{
    NSParameterAssert([aURL isFileURL]);
    self = [super initWithURL:aURL drawsLinkBadge:drawsLinkBadge];
    if (self) {
        aURL = [[NSBundle URLsForResourcesWithExtension:@"pdf" subdirectory:nil inBundleWithURL:[self _fileURL]] firstObject];
        if (aURL) {
            [self _setFileURL:aURL];
        } else {
            self = nil;
        }
    }
    return self;
}

@end

@implementation FVPostScriptIcon

static NSMutableDictionary *_convertedKeys = nil;
static NSLock              *_convertedKeysLock = nil;

+ (void)initialize
{
    FVINITIALIZE(FVPostScriptIcon);
    _convertedKeys = [NSMutableDictionary new];
    _convertedKeysLock = [NSLock new];
    [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(handleAppTerminate:) name:NSApplicationWillTerminateNotification object:nil];

}

+ (void)handleAppTerminate:(NSNotification *)aNote
{
    [[NSNotificationCenter defaultCenter] removeObserver:self];
    [_convertedKeysLock lock];
    
    // keys are based on original file, and values are the temp PDF file(s) we created, so unlink all those files
    for (NSURL *aURL in [_convertedKeys allValues])
        unlink([[aURL path] fileSystemRepresentation]);
    
    _convertedKeys = nil;
    [_convertedKeysLock unlock];
}

+ (BOOL)canInitWithURL:(NSURL *)aURL withType:(NSString *)type
{
    return floor(NSAppKitVersionNumber) <= NSAppKitVersionNumber13_0 && UTTypeConformsTo((__bridge CFStringRef)type, FVSTR("com.adobe.postscript"));
}

- (id)initWithURL:(NSURL *)aURL drawsLinkBadge:(BOOL)drawsLinkBadge
{
    NSParameterAssert([aURL isFileURL]);
    self = [super initWithURL:aURL drawsLinkBadge:drawsLinkBadge];
    if (self) {
        _converted = NO;
    }
    return self;
}

+ (NSURL *)_temporaryPDFURL
{
    CFUUIDRef uuid = CFUUIDCreate(CFAllocatorGetDefault());
    NSString *uniqueString = (NSString *)CFBridgingRelease(CFUUIDCreateString(CFGetAllocator(uuid), uuid));
    CFRelease(uuid);
    NSString *newPath = [[NSTemporaryDirectory() stringByAppendingPathComponent:uniqueString] stringByAppendingPathExtension:@"pdf"];
    NSURL *newURL = [NSURL fileURLWithPath:newPath];
    return newURL;
}

- (CGPDFDocumentRef)_newPDFDocument
{   
    if (NO == _converted) {
        
        [_convertedKeysLock lock];
        
        // key is based on /original/ file URL
        id key = [FVCGImageCache newKeyForURL:[self _fileURL]];
        NSURL *newURL = [_convertedKeys objectForKey:key];

        if (nil != newURL) {
            [self _setFileURL:newURL];
        }
        else {
        
            CGPSConverterCallbacks converterCallbacks = { 0, NULL, NULL, NULL, NULL, NULL, NULL, NULL };
            CGPSConverterRef converter = CGPSConverterCreate(NULL, &converterCallbacks, NULL);    
            CGDataProviderRef provider = CGDataProviderCreateWithURL((CFURLRef)[self _fileURL]);        
            
            newURL = [FVPostScriptIcon _temporaryPDFURL];
            CGDataConsumerRef consumer = CGDataConsumerCreateWithURL((CFURLRef)newURL);
            
            // NB: the first call to CGPSConverterConvert() seems to cache ~16 MB of memory
            _converted = (NULL != provider && NULL != consumer) ? CGPSConverterConvert(converter, provider, consumer, NULL) : NO;
            CGDataProviderRelease(provider);
            CGDataConsumerRelease(consumer);
            CFRelease(converter);
            
            // Originally just kept the PDF data in-memory since conversion is so slow, but data can easily be a few MB in size for a single PS file.  Hence, we'll write the converted data to disk as a temporary PDF file, point the file URL to the temp file, and then use super's implementation.  This leaves us with a minor turd to clean up at exit or dealloc time, and duplicate PS URLs will be converted/saved each time.  A map of original->temp URL could be used if PS files are used heavily.
            if (_converted) {
                [_convertedKeys setObject:newURL forKey:key];
                [self _setFileURL:newURL];
            }
            else {
                NSLog(@"Failed to convert PostScript file %@", [[self _fileURL] path]);   
            }
        }
        [_convertedKeysLock unlock];

    }
    
    // lock in case the URL is blown away in app terminate before a mapped provider is opened
    [_convertedKeysLock lock];
    CGPDFDocumentRef pdfDoc = [super _newPDFDocument];
    [_convertedKeysLock unlock];
    
    return pdfDoc;
}

@end


@implementation FVLockedPDFIcon

+ (id)sharedIcon {
    static id sharedIcon = nil;
    if (sharedIcon == nil)
        sharedIcon = [[self alloc] init];
    return sharedIcon;
}

static CGImageRef __FVCreateImageWithIcon(NSImage *badgeIcon, NSSize size)
{
    FVBitmapContext *context = [FVBitmapContext bitmapContextWithSize:size];
    CGContextRef ctxt = [context graphicsPort];
    CGRect rect = CGRectZero;
    rect.size.width = size.width;
    rect.size.height = size.height;
    CGContextSetRGBFillColor(ctxt, 1.0, 1.0, 1.0, 1.0);
    CGContextFillRect(ctxt, rect);
    [NSGraphicsContext saveGraphicsState];
    [NSGraphicsContext setCurrentContext:[context graphicsContext]];
    rect.size.width = rect.size.height = MAX(size.width, size.height);
    [badgeIcon drawInRect:NSRectFromCGRect(rect)];
    [NSGraphicsContext restoreGraphicsState];
    return CGBitmapContextCreateImage(ctxt);
}

- (id)init
{
    self = [super init];
    if (self) {
        NSImage *lockBadge = [[NSWorkspace sharedWorkspace] iconForFileType:NSFileTypeForHFSTypeCode(kLockedBadgeIcon)];
        NSSize size = NSMakeSize(FVDefaultPaperWidth * FVDefaultScale, FVDefaultPaperHeight * FVDefaultScale);
        _fullImage = __FVCreateImageWithIcon(lockBadge, size);
        __FVPDFIconLimitThumbnailSize(&size);
        _thumbnail = __FVCreateImageWithIcon(lockBadge, size);
    }
    return self;
}

- (void)dealloc
{
    FVAPIAssert1(0, @"attempt to deallocate %@", self);
}

- (void)renderForSize:(NSSize)size { /* no-op */ }

- (void)fastDrawInRect:(NSRect)dstRect ofContext:(CGContextRef)context
{
    [self _drawImage:_thumbnail inRect:dstRect ofContext:context];
}

- (void)drawInRect:(NSRect)dstRect ofContext:(CGContextRef)context
{
    if (FVShouldDrawFullImageWithThumbnailSize(FVSizeForRectInContext(dstRect, context), FVCGImageSize(_thumbnail)))
        [self _drawImage:_fullImage inRect:dstRect ofContext:context];
    else
        [self _drawImage:_thumbnail inRect:dstRect ofContext:context];
}
@end
