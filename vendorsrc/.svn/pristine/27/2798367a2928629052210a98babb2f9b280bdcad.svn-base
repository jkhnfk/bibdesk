//
//  FVImageBuffer.h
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

#import <Cocoa/Cocoa.h>
#import <Accelerate/Accelerate.h>

/** @internal @brief Wrapper around vImage_Buffer.
 
 FVImageBuffer provides a Cocoa object wrapper around a vImage_Buffer structure.  It uses a custom allocator to track memory allocations, and can report the number of bytes allocated for all threads.
 
 FVImageBuffer can also be set to not free its underlying vImage_Buffer data pointer in dealloc, which allows transfer of ownership of the raw byte pointer to another object without copying.  This data pointer will have been allocated using the CFAllocator returned by FVImageBuffer::allocator, so CFDataCreateWithBytesNoCopy() should be passed this allocator in order to ensure proper cleanup.
 
 @warning FVImageBuffer is designed for usage with FVCGImageUtilities.h functions and should not be used elsewhere as-is.  FVImageBuffer instances must not be shared between threads unless protected by a mutex.
 
 */
@interface FVImageBuffer : NSObject <NSCopying>
{
@public;
    vImage_Buffer *buffer;
@private;
    size_t        _bufferSize;          // totally unrelated to image size; only for debugging or assertions
    BOOL          _freeBufferOnDealloc; 
}

/** @internal @brief Allocator memory usage.
 
 FVImageBuffer instances are excluded from this statistic if FVImageBuffer:setFreeBufferOnDealloc: has been called with @code YES @endcode as the parameter.
 @return The number of bytes in use by FVImageBuffer instances. */
+ (uint64_t)allocatedBytes;

/** @internal @brief Raises an exception.
 
 Callers must pass an explicit size.
 @return An initialized buffer instance. */
- (id)init NS_UNAVAILABLE;

/** @internal @brief Designated initializer.
 
 Initializes a new buffer with the specified width, height, and bytes per row.
 @param w Width in pixels.
 @param h Height in pixels.
 @param r Bytes per row.  
 @return An initialized buffer instance. */
- (id)initWithWidth:(size_t)w height:(size_t)h rowBytes:(size_t)r;

/** @internal @brief Convenience initializer.
 Computes row bytes using FVBitmapContext.h::FVPaddedRowBytesForWidth(@a bps, @a w).
 @param w Width in pixels.
 @param h Height in pixels.
 @param bps Bytes per sample (4 for an 8-bit ARGB image).
 @return An initialized buffer instance. */
- (id)initWithWidth:(size_t)w height:(size_t)h bytesPerSample:(size_t)bps;

/** @internal @brief Copy of the buffer data copy.
 
 A CFDataRef copy wrapping buffer->data.  The data takes ownership of buffer->data, this instance will not free it whenthis is returned. This should be used at most once for each buffer.
 @return A CFDataRef instance. */
@property (nonatomic, readonly) CFDataRef copyBufferData;

/** @internal @brief Internal buffer size.
 
 Use for debugging and asserting.  In case of reshaping the underlying buffer, this preserves the original size.  If you change the data pointer in the buffer and then call this, you'll get what you deserve. */
@property (nonatomic, readonly) size_t bufferSize;

@end
