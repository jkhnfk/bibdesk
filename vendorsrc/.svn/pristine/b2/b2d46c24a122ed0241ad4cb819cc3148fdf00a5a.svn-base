//
//  FVAtomic.h
//  FileView
//
//  Created by Christiaan Hofmanon 05/11/2023.
/*
 This software is Copyright (c) 2023
 Christiaan Hofman. All rights reserved.
 
 Redistribution and use in source and binary forms, with or without
 modification, are permitted provided that the following conditions
 are met:
 
 - Redistributions of source code must retain the above copyright
 notice, this list of conditions and the following disclaimer.
 
 - Redistributions in binary form must reproduce the above copyright
 notice, this list of conditions and the following disclaimer in
 the documentation and/or other materials provided with the
 distribution.
 
 - Neither the name of Christiaan Hofman nor the names of any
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

#if defined(MAC_OS_X_VERSION_10_12) && MAC_OS_X_VERSION_MIN_REQUIRED >= MAC_OS_X_VERSION_10_12

#import <stdatomic.h>

#define FVAtomic(_type) _Atomic(_type)
#define FVAtomic64(_type) _Atomic(_type)

#define FVAtomicLoad(_var) atomic_load(&_var)

#define FVAtomicAdd(_var, _amount) atomic_fetch_add(&_var, _amount)
#define FVAtomicAdd64(_var, _amount) atomic_fetch_add(&_var, _amount)
#define FVAtomicSub(_var, _amount) atomic_fetch_sub(&_var, _amount)
#define FVAtomicSub64(_var, _amount) atomic_fetch_sub(&_var, _amount)

#define FVAtomicStore(_var, _value) atomic_store(&_var, _value)

#define FVAtomicSet(_var) atomic_store(&_var, YES)
#define FVAtomicUnset(_var) atomic_store(&_var, NO)

#define FVAtomicInc(_var) atomic_fetch_add(&_var, 1)
#define FVAtomicDec(_var) atomic_fetch_sub(&_var, 1)

#else

#import <libkern/OSAtomic.h>

#define FVAtomic(_type) volatile int32_t
#define FVAtomic64(_type) volatile uint64_t

#define FVAtomicLoad(_var) _var

#define FVAtomicAdd(_var, _amount) bool swap; \
do { \
    swap = OSAtomicCompareAndSwap32Barrier(_var, _var + _amount, &_var); \
} while (false == swap)

#define FVAtomicAdd64(_var, _amount) bool swap; \
do { \
    swap = OSAtomicCompareAndSwap64Barrier(_var, _var + _amount, (int64_t *)&_var); \
} while (false == swap)

#define FVAtomicSub(_var, _amount) bool swap; \
do { \
    swap = OSAtomicCompareAndSwap32Barrier(_var, _var - _amount, &_var); \
} while (false == swap)

#define FVAtomicSub64(_var, _amount) bool swap; \
do { \
    swap = OSAtomicCompareAndSwap64Barrier(_var, _var - _amount, (int64_t *)&_var); \
} while (false == swap)

#define FVAtomicStore(_var, _value) bool swap; \
do { \
    swap = OSAtomicCompareAndSwap32Barrier(_var, _value, &_var); \
} while (false == swap)

#define FVAtomicSet(_var) OSAtomicCompareAndSwap32Barrier(0, 1, &_var)
#define FVAtomicUnset(_var) OSAtomicCompareAndSwap32Barrier(1, 0, &_var)

#define FVAtomicInc(_var) OSAtomicIncrement32Barrier(&_var)
#define FVAtomicDec(_var) OSAtomicDecrement32Barrier(&_var)

#endif

