//
//  BDSKIBArray.m
//  BibDesk
//
//  Created by Christiaan Hofman on 20/05/2021.
/*
 This software is Copyright (c) 2021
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

#import "BDSKIBArray.h"

@implementation BDSKIBArray

#define SYNTHESIZE_OBJECT_ACCESSORS(i, j) \
@dynamic object##i; \
- (id)object##i { return object[j]; } \
- (void)setObject##i:(id)obj { \
    if (object[j] != obj) { \
        object[j] = obj; \
        ++mutations; \
    } \
}

SYNTHESIZE_OBJECT_ACCESSORS(1, 0)
SYNTHESIZE_OBJECT_ACCESSORS(2, 1)
SYNTHESIZE_OBJECT_ACCESSORS(3, 2)
SYNTHESIZE_OBJECT_ACCESSORS(4, 3)
SYNTHESIZE_OBJECT_ACCESSORS(5, 4)
SYNTHESIZE_OBJECT_ACCESSORS(6, 5)
SYNTHESIZE_OBJECT_ACCESSORS(7, 6)
SYNTHESIZE_OBJECT_ACCESSORS(8, 7)
SYNTHESIZE_OBJECT_ACCESSORS(9, 8)

- (NSUInteger)count {
    NSUInteger i;
    for (i = 0; i < 9; i++)
        if (object[i] == nil) break;
    return i;
}

- (id)objectAtIndex:(NSUInteger)anIndex {
    return object[anIndex];
}

- (NSUInteger)countByEnumeratingWithState:(NSFastEnumerationState *)state objects:(id __unsafe_unretained *)stackbuf count:(NSUInteger)len {
    NSUInteger i = 0;
    if (state->state == 0) {
        state->state = 1;
        state->itemsPtr = stackbuf;
        state->mutationsPtr = &mutations;
        for (; i < 9; i++) {
            if (object[i] == nil) break;
            stackbuf[i] = object[i];
        }
    }
    return i;
}

@end
