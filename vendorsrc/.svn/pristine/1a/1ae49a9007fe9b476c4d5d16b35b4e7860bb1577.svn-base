//
//  FVImageBuffer.m
//  FileView
//
//  Created by Adam Maxwell on 3/15/08.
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

#import "FVImageBuffer.h"
#import "FVUtilities.h"
#import "FVCGImageUtilities.h"
#import "FVAtomic.h"
#import "FVBitmapContext.h"
#import "FVAllocator.h"

static FVAtomic64(uint64_t) _allocatedBytes = 0;

@implementation FVImageBuffer

@synthesize bufferSize=_bufferSize;
@dynamic copyBufferData;

+ (uint64_t)allocatedBytes
{
    return FVAtomicLoad(_allocatedBytes);
}

- (id)init
{
    [self doesNotRecognizeSelector:_cmd];
    return nil;
}

// safe initializer for copy, in case there's a mismatch between width/height/rowBytes
- (id)_initWithWidth:(size_t)w height:(size_t)h rowBytes:(size_t)r bufferSize:(size_t)bufferSize
{
    self = [super init];
    if (self) {
        buffer = NSZoneMalloc(NULL, sizeof(vImage_Buffer));
        if (NULL == buffer) {
            self = nil;
        }
        else {
            buffer->width = w;
            buffer->height = h;
            buffer->rowBytes = r;
            _bufferSize = bufferSize;
            buffer->data = CFAllocatorAllocate(FVAllocatorGetDefault(), bufferSize, 0);
            FVAtomicAdd64(_allocatedBytes, _bufferSize);
            if (NULL == buffer->data) {
                self = nil;
            } else {
                _freeBufferOnDealloc = YES;
            }
        }
    }
    return self;
}

- (id)initWithWidth:(size_t)w height:(size_t)h rowBytes:(size_t)r;
{
    return [self _initWithWidth:w height:h rowBytes:r bufferSize:(r * h)];
}

- (id)initWithWidth:(size_t)w height:(size_t)h bytesPerSample:(size_t)bps;
{
    return [self initWithWidth:w height:h rowBytes:FVPaddedRowBytesForWidth(bps, w)];
}

- (id)copyWithZone:(NSZone *)aZone
{
    FVImageBuffer *copy = [[[self class] allocWithZone:aZone] _initWithWidth:buffer->width height:buffer->height rowBytes:buffer->rowBytes bufferSize:_bufferSize];
    if (nil != copy) memcpy(copy->buffer->data, buffer->data, copy->_bufferSize);
    return copy;
}

- (void)dealloc
{
    if (_freeBufferOnDealloc) CFAllocatorDeallocate(FVAllocatorGetDefault(), buffer->data);
    FVAtomicSub64(_allocatedBytes, _bufferSize);
    if (buffer != NULL) NSZoneFree(NULL, buffer);
}

- (CFDataRef)copyBufferData;
{
    // tell this buffer not to call free() when it deallocs, so we avoid copying the data
    CFAllocatorRef alloc = kCFAllocatorNull;
    if (_freeBufferOnDealloc) {
        _freeBufferOnDealloc = NO;
        alloc = FVAllocatorGetDefault();
    }
    return CFDataCreateWithBytesNoCopy(CFAllocatorGetDefault(), (uint8_t *)buffer->data, buffer->rowBytes * buffer->height, alloc);
}

@end
