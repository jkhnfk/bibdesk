//
//  FVUtilities.h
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

#ifndef _FVUTILITIES_H_
#define _FVUTILITIES_H_

#import <Cocoa/Cocoa.h>

__BEGIN_DECLS

/** @internal @brief Nonretaining timer.
 Creates a timer that does not retain its target; does not schedule the timer in a runloop.
 @param interval Fire interval.
 @param fireTime Absolute time of first firing.
 @param target Target for selector.
 @param selector Selector performed on each firing.  Should accept a single argument of type CFRunLoopTimerRef, as - (void)timerFired:(CFRunLoopTimerRef)tm.
 @return CFRunLoopTimerRef.  Caller is responsible for releasing this object. */
FV_PRIVATE_EXTERN CFRunLoopTimerRef 
FVCreateWeakTimerWithTimeInterval(CFAbsoluteTime interval, CFAbsoluteTime fireTime, id target, SEL selector);

/** @internal @brief Logging function. 
 Log to stdout without the date/app/pid gunk that NSLog appends */
FV_PRIVATE_EXTERN void FVLogv(NSString *format, va_list argList);
/** @internal @brief Logging function. 
 Log to stdout without the date/app/pid gunk that NSLog appends */
FV_PRIVATE_EXTERN void FVLog(NSString *format, ...);

/** @internal
 Writes URLs to the pasteboard after clearing pboard.  Also writes the absolute string as string type.
 @return YES if the data is successfully written to pboard. */
FV_PRIVATE_EXTERN BOOL FVWriteURLsToPasteboard(NSPasteboard *pboard, NSArray *urls);

/** @internal
 Checks the pasteboard for any URL data.
 @return YES if pboard has a URL type or a string that can be converted to a URL. */
FV_PRIVATE_EXTERN BOOL FVPasteboardHasURL(NSPasteboard *pboard);

/** @internal
 Reads URLs from the pasteboard, whether file: or other scheme.  Finder puts multiple URLs on the pasteboard, and also webloc files.
 @param pboard Any NSPasteboard instance.
 @return An array of URLs from the pasteboard. */
FV_PRIVATE_EXTERN NSArray *FVURLsFromPasteboard(NSPasteboard *pboard);

/** @internal
 Creates an NSGraphicsContext using an NSWindow as backing.  Intended for use in +initialize when +[NSGraphicsContext currentContext] may be nil.
 @param size Size of the window to create.
 @return A new, autoreleased instance of NSGraphicsContext. */
FV_PRIVATE_EXTERN NSGraphicsContext *FVWindowGraphicsContextWithSize(NSSize size);

/** @internal
 File URLs on remote/network and other volumes should not be memory mapped, or Very Bad Things can happen if the device goes away.  Call this as a heuristic to see if it's safe to use mmap(2).
 @param fileURL the URL to check.
 @return true if it's safe to mmap(2) the file. */
FV_PRIVATE_EXTERN bool FVCanMapFileAtURL(NSURL *fileURL);

/** @internal
 Returns whether we can create an NSAttributedString from the URL with the UTI.
 @param fileURL the URL to check.
 @param type the UTI to check.
 @return true if it's safe to mmap(2) the file. */
FV_PRIVATE_EXTERN BOOL FVCanInitTextWithURLOfType(NSURL *aURL, NSString *type);

/** @internal
 Run a block with the current appearance set to the effective appearance of the object. */
FV_PRIVATE_EXTERN void FVRunWithAppearance(id object, void (^code)(void));

/** @internal
 Ensure an object is keps autoreleased in safe way for ARC. */
FV_PRIVATE_EXTERN void FVRetainAutorelease(id object);

__END_DECLS

#endif /* _FVUTILITIES_H_ */
