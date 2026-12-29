//
//  FVUtilities.m
//  FileView
//
//  Created by Adam Maxwell on 2/6/08.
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

#import "FVUtilities.h"
#import "zlib.h"

#pragma mark Timer

// Object that can be retained and released by the timer, but does not retain its ivars
@interface _FVNSObjectTimerInfo : NSObject
{
@public;
    __weak id  target;
    SEL selector;
}
@end

@implementation _FVNSObjectTimerInfo
@end

static const void * __FVTimerInfoRetain(const void *info) { return info == NULL ? NULL :  CFRetain((CFTypeRef)info); }
static void __FVTimerInfoRelease(const void *info) { if (info != NULL) CFRelease((CFTypeRef)info); }
static CFStringRef __FVTimerInfoCopyDescription(const void *info)
{
    _FVNSObjectTimerInfo *tmi = (__bridge id)info;
    return (CFStringRef)CFBridgingRetain([[NSString alloc] initWithFormat:@"_FVNSObjectTimerInfo = {\n\ttarget = %@,\n\tselector = %@\n}", tmi->target, NSStringFromSelector(tmi->selector)]);
}

static void __FVRunLoopTimerFired(CFRunLoopTimerRef timer, void *info)
{
    _FVNSObjectTimerInfo *tmi = (__bridge id)info;
    if (tmi->target && tmi->selector)
        ((void (*)(id, SEL, CFRunLoopTimerRef))[tmi->target methodForSelector:tmi->selector])(tmi->target, tmi->selector, timer);
}

CFRunLoopTimerRef FVCreateWeakTimerWithTimeInterval(NSTimeInterval interval, NSTimeInterval fireTime, id target, SEL selector)
{
    // This can't be a stack object, so timer creation invokes the context's retain callback.
    _FVNSObjectTimerInfo *tmi = [_FVNSObjectTimerInfo new];
    tmi->target = target;
    tmi->selector = selector;
    
    CFRunLoopTimerContext timerContext = {  0, (__bridge void *)tmi, __FVTimerInfoRetain, __FVTimerInfoRelease, __FVTimerInfoCopyDescription };
    CFRunLoopTimerRef timer = CFRunLoopTimerCreate(CFAllocatorGetDefault(), fireTime, interval, 0, 0, __FVRunLoopTimerFired, &timerContext);
    
    return timer;
}

#pragma mark Logging

void FVLogv(NSString *format, va_list argList)
{
    NSString *logString = [[NSString alloc] initWithFormat:format arguments:argList];
    
    char *buf = NULL;
    char stackBuf[1024];
    
    // add 1 for the NULL terminator (length arg to getCString:maxLength:encoding: needs to include space for this)
    NSUInteger requiredLength = ([logString maximumLengthOfBytesUsingEncoding:NSUTF8StringEncoding] + 1);
    
    if (requiredLength <= sizeof(stackBuf) && [logString getCString:stackBuf maxLength:sizeof(stackBuf) encoding:NSUTF8StringEncoding]) {
        buf = stackBuf;
    } else if (NULL != (buf = NSZoneMalloc(NULL, requiredLength * sizeof(char))) ){
        [logString getCString:buf maxLength:requiredLength encoding:NSUTF8StringEncoding];
    } else {
        fprintf(stderr, "unable to allocate log buffer\n");
    }
    
    fprintf(stderr, "%s\n", buf);
    
    if (buf != stackBuf) NSZoneFree(NULL, buf);
}

void FVLog(NSString *format, ...)
{
    va_list list;
    va_start(list, format);
    FVLogv(format, list);
    va_end(list);
}

#pragma mark Pasteboard URL functions

BOOL FVWriteURLsToPasteboard(NSPasteboard *pboard, NSArray *urls)
{
    NSMutableArray *items = [NSMutableArray array];
    for (NSURL *url in urls) {
        NSPasteboardItem *item = [[NSPasteboardItem alloc] init];
        NSString *string = [url absoluteString];
        [item setString:string forType:(NSString *)([url isFileURL] ? kUTTypeFileURL : kUTTypeURL)];
        [item setString:string forType:NSPasteboardTypeString];
        [items addObject:item];
    }
    [pboard clearContents];
    return [pboard writeObjects:items];
}

BOOL FVPasteboardHasURL(NSPasteboard *pboard)
{
    if ([pboard canReadObjectForClasses:[NSArray arrayWithObject:[NSURL class]] options:nil])
        return YES;
    NSArray *strings = [pboard readObjectsForClasses:[NSArray arrayWithObject:[NSString class]] options:nil];
    for (NSString *string in strings) {
        if ([[NSURL URLWithString:string] scheme])
            return YES;
    }
    return NO;
}

NSArray *FVURLsFromPasteboard(NSPasteboard *pboard)
{
    NSArray *urls = [pboard readObjectsForClasses:[NSArray arrayWithObject:[NSURL class]] options:nil];
    if ([urls count])
        return urls;
    NSArray *strings = [pboard readObjectsForClasses:[NSArray arrayWithObject:[NSString class]] options:nil];
    NSMutableArray *mutURLs = [NSMutableArray array];
    for (NSString *string in strings) {
        NSURL *url = [NSURL URLWithString:string];
        if ([url scheme])
            [mutURLs addObject:url];
    }
    if ([mutURLs count])
        return mutURLs;
    return nil;
}

#pragma mark Graphics context

NSGraphicsContext *FVWindowGraphicsContextWithSize(NSSize size)
{
    NSRect rect = NSZeroRect;
    rect.size = size;
#if defined(MAC_OS_X_VERSION_10_12) && MAC_OS_X_VERSION_MAX_ALLOWED >= MAC_OS_X_VERSION_10_12
    NSWindow *window = [[NSWindow alloc] initWithContentRect:rect styleMask:NSWindowStyleMaskBorderless backing:NSBackingStoreBuffered defer:NO];
#else
    NSWindow *window = [[NSWindow alloc] initWithContentRect:rect styleMask:NSBorderlessWindowMask backing:NSBackingStoreBuffered defer:NO];
#endif
    return [NSGraphicsContext graphicsContextWithWindow:window];
}

#pragma mark file mapping

#if defined(MAC_OS_X_VERSION_10_7) && MAC_OS_X_VERSION_MIN_REQUIRED >= MAC_OS_X_VERSION_10_7
bool FVCanMapFileAtURL(NSURL *fileURL)
{
    NSCParameterAssert([fileURL isFileURL]);
    
    CFBooleanRef flag = NULL;
    bool rv = false;
    if (CFURLCopyResourcePropertyForKey((__bridge CFURLRef)fileURL, kCFURLVolumeIsInternalKey, &flag, NULL) && flag) {
        rv = CFBooleanGetValue(flag);
        CFRelease(flag);
    }
    CFTypeRef volumeID = NULL;
    if (rv == false && CFURLCopyResourcePropertyForKey((__bridge CFURLRef)fileURL, kCFURLVolumeIdentifierKey, &volumeID, NULL) && volumeID) {
        CFTypeRef otherVolumeID = NULL;
        if (CFURLCopyResourcePropertyForKey((__bridge CFURLRef)[NSURL fileURLWithPath:NSOpenStepRootDirectory()], kCFURLVolumeIdentifierKey, &otherVolumeID, NULL) && otherVolumeID) {
            rv = CFEqual(volumeID, otherVolumeID);
            CFRelease(otherVolumeID);
        }
        if (rv == false) {
            CFURLRef bundleURL = CFBundleCopyBundleURL(CFBundleGetMainBundle());
            if (bundleURL && CFURLCopyResourcePropertyForKey(bundleURL, kCFURLVolumeIdentifierKey, &otherVolumeID, NULL) && otherVolumeID) {
                rv = CFEqual(volumeID, otherVolumeID);
                CFRelease(otherVolumeID);
            }
            if (bundleURL) CFRelease(bundleURL);
        }
        CFRelease(volumeID);
    }
    return rv;
}

#else

static OSStatus __FVGetVolumeRefNumForURL(NSURL *fileURL, FSVolumeRefNum *volume)
{
    NSCParameterAssert([fileURL isFileURL]);
    OSStatus err = noErr;
    FSRef fileRef;
    
    if (nil == fileURL || FALSE == CFURLGetFSRef((CFURLRef)fileURL, &fileRef))
        err = fnfErr;
    
    FSCatalogInfo catInfo;
    if (noErr == err)
        err = FSGetCatalogInfo(&fileRef, kFSCatInfoVolume, &catInfo, NULL, NULL, NULL);
    
    if (noErr == err && volume) *volume = catInfo.volume;
    return err;
}

bool FVCanMapFileAtURL(NSURL *fileURL)
{
    NSCParameterAssert([fileURL isFileURL]);
    // see http://www.cocoabuilder.com/archive/message/cocoa/2008/5/13/206506
    bool rv = false;
    
    // Checking bIsEjectable or bIsRemovable seems more sensible, but FireWire and iDisk volumes return 0 for both properties; iDisk returns 0 for bIsOnExternalBus also, so we have to check to see if it's internal.  Disk images return 0 fr bIsOnInternalBus.  An internal volume can be unmounted  via disk utility, but there should be a warning about open files.  More importantly, it won't happen because someone accidentally pulled a cable (network/USB/FireWire).
    FSVolumeRefNum fileVolume;
    if (noErr == __FVGetVolumeRefNumForURL(fileURL, &fileVolume)) {
        GetVolParmsInfoBuffer infoBuffer;
        memset(&infoBuffer, 0, sizeof(GetVolParmsInfoBuffer));
        
        OSStatus err = FSGetVolumeParms(volume, &infoBuffer, sizeof(GetVolParmsInfoBuffer));
        if (noErr == err)
            rv = (infoBuffer.vMExtendedAttributes & (1L << bIsOnInternalBus)) != 0);
        
        if (rv == false) {
            // Secondary check.  See if the boot volume is on this volume; in that case, it's safe to use mmap() even if you're booted from a FireWire disk, since the entire system will die if the volume goes away.
            FSVolumeRefNum rootVolume;
            if (noErr == __FVGetVolumeRefNumForURL([NSURL fileURLWithPath:NSOpenStepRootDirectory()], &rootVolume)) {
                rv = (rootVolume == volume);
            }
            
            if (rv == false) {
                // Tertiary check.  Same reasoning as __FVURLIsOnBootVolume; if the application's volume goes away, the app will die anyway.
                CFURLRef bundleURL = CFBundleCopyBundleURL(CFBundleGetMainBundle());
                FSVolumeRefNum bundleVolume;
                if (noErr == __FVGetVolumeRefNumForURL((NSURL *)bundleURL, &bundleVolume))
                    rv = (bundleVolume == volume);
                if (bundleURL) CFRelease(bundleURL);
            }
        }
    }
    return rv;
}
#endif

// This should be very reliable, but in practice it's only as reliable as the UTI declaration.  For instance, OmniGraffle declares .graffle files as public.composite-content and public.xml in its Info.plist.  Since we see that it's public.xml (which is in this list), we open it as text, and it will actually open with NSAttributedString...and display as binary garbage.
FV_PRIVATE_EXTERN BOOL FVCanInitTextWithURLOfType(NSURL *aURL, NSString *type)
{
    /*
     Problems here.  TextMate claims a lot of plain text types but doesn't declare a UTI for any of them,
     so I end up with a dynamic UTI, and Spotlight/Quick Look ignore the files since they have no idea of
     conformance to plain text.  That's broken behavior on TextMate's part, and it sucks for my purposes.
     Additionally, files that are named "README" are public.data, but actually plain text files.  Since
     LS doesn't sniff types, we'll just try to open anything that's equal (not conforming) to public.data.
     */
    if (type == nil || UTTypeEqual((__bridge CFStringRef)type, kUTTypeData)) {
        // This is mainly useful to prove that the file cannot be opened; as in the case of OmniGraffle files (see comment above), it returns YES.
        NSAttributedString *attributedString = [[NSAttributedString alloc] initWithURL:aURL options:[NSDictionary dictionary] documentAttributes:NULL error:NULL];
        BOOL canInit = (nil != attributedString);
        return canInit;
    }
    
    static NSArray *types = nil;
    if (nil == types) {
        types = [[NSAttributedString textUnfilteredTypes] copy];
    }

    NSUInteger cnt = [types count];
    while (cnt--)
        if (UTTypeConformsTo((__bridge CFStringRef)type, (__bridge CFStringRef)[types objectAtIndex:cnt]))
            return YES;
    return NO;
}

#pragma mark Dark mode support

#if !defined(MAC_OS_X_VERSION_10_9) || MAC_OS_X_VERSION_MAX_ALLOWED < MAC_OS_X_VERSION_10_9

@interface NSAppearance : NSObject <NSCoding>
+ (NSAppearance *)currentAppearance;
+ (NSAppearance *)appearanceNamed:(NSString *)name;
- (id)initWithAppearanceNamed:(NSString *)name bundle:(NSBundle *)bundle;
- (NSString *)name;
- (BOOL)allowsVibrancy;
- (NSString *)bestMatchFromAppearancesWithNames:(NSArray *)names;
@end

@interface NSObject (NSAppearanceCustomization)
@property (strong) NSAppearance *appearance;
@property (readonly, strong) NSAppearance *effectiveAppearance;
@end

#elif !defined(MAC_OS_X_VERSION_10_14) || MAC_OS_X_VERSION_MAX_ALLOWED < MAC_OS_X_VERSION_10_14

@interface NSAppearance (FVMojaveExtensions)
- (NSString *)bestMatchFromAppearancesWithNames:(NSArray *)names;
@end

@interface NSApplication (FVMojaveExtensions) <NSAppearanceCustomization>
@end

#endif

void FVRunWithAppearance(id object, void (^code)(void)) {
    if (floor(NSAppKitVersionNumber) > NSAppKitVersionNumber10_13) {
#pragma clang diagnostic push
#pragma clang diagnostic ignored "-Wpartial-availability"
        NSAppearance *appearance = nil;
        if ([object respondsToSelector:@selector(effectiveAppearance)]) {
            appearance = [NSAppearance currentAppearance];
            [NSAppearance setCurrentAppearance:[(id<NSAppearanceCustomization>)object effectiveAppearance]];
        }
        code();
        [NSAppearance setCurrentAppearance:appearance];
#pragma clang diagnostic pop
    } else {
        code();
    }
}

void FVRetainAutorelease(id object) {
    if (object)
#if defined(MAC_OS_X_VERSION_10_9) && MAC_OS_X_VERSION_MIN_REQUIRED >= MAC_OS_X_VERSION_10_9
        (void)CFAutorelease(CFBridgingRetain(object));
#else
        (void)((CFTypeRef (*)(CFTypeRef, SEL))[object methodForSelector:@selector(autorelease)])(CFBridgingRetain(object), @selector(autorelease));
#endif
}
