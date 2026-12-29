//
//  FVMIMEIcon.m
//  FileView
//
//  Created by Adam Maxwell on 02/12/08.
/*
 This software is Copyright (c) 2008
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

#import "FVMIMEIcon.h"

@implementation FVMIMEIcon

static NSImage *_networkIcon = NULL;
static NSMutableDictionary *_iconTable = nil;

+ (void)initialize
{
    FVINITIALIZE(FVMIMEIcon);
    
    _networkIcon = [[NSWorkspace sharedWorkspace] iconForFileType:NSFileTypeForHFSTypeCode(kGenericNetworkIcon)];
    _iconTable = [NSMutableDictionary new];
}

+ (id)newIconWithType:(NSString *)type;
{
    NSAssert2(pthread_main_np() != 0, @"*** threading violation *** +[%@ %@] requires main thread", self, NSStringFromSelector(_cmd));
    NSParameterAssert(nil != type);
    FVMIMEIcon *icon = [_iconTable objectForKey:type];
    if (nil == icon) {
        icon = [[[self class] alloc] initWithType:type];
        if (icon)
            [_iconTable setObject:icon forKey:type];
    }
    return icon;
}

- (id)initWithType:(NSString *)type;
{
    NSAssert2(pthread_main_np() != 0, @"*** threading violation *** +[%@ %@] requires main thread", self, NSStringFromSelector(_cmd));
    if (self = [super init]) {
        _icon = [[NSWorkspace sharedWorkspace] iconForFileType:type];
    }
    return self;
}

- (void)dealloc
{
    FVAPIAssert1(0, @"attempt to deallocate %@", self);
}

- (void)renderForSize:(NSSize)size { /* no-op */ }

- (void)drawInRect:(NSRect)dstRect ofContext:(CGContextRef)context;
{
    NSRect iconRect = FVDrawingRectForRectInContext(dstRect, NSMakeSize(1.0, 1.0), context);
    
    [NSGraphicsContext saveGraphicsState];
    [NSGraphicsContext setCurrentContext:[NSGraphicsContext graphicsContextWithGraphicsPort:context flipped:NO]];
    
    // get rid of any shadow, as the image draws it
    CGContextSetShadowWithColor(context, CGSizeZero, 0, NULL);

    [_icon drawInRect:iconRect];
    
    // slight inset and draw partially transparent
    NSRect networkRect = NSInsetRect(iconRect, iconRect.size.width / 5.0, iconRect.size.height / 5.0);
    
#if defined(MAC_OS_X_VERSION_10_12) && MAC_OS_X_VERSION_MAX_ALLOWED >= MAC_OS_X_VERSION_10_12
    [_networkIcon drawInRect:networkRect fromRect:NSZeroRect operation:NSCompositingOperationSourceOver fraction:0.6];
#else
    [_networkIcon drawInRect:networkRect fromRect:NSZeroRect operation:NSCompositeSourceOver fraction:0.6];
#endif
    
    [NSGraphicsContext restoreGraphicsState];
}

@end
