//
//  BDSKTouchBarButtonGroup.m
//  BibDesk
//
//  Created by Christiaan Hofman on 09/05/2019.
/*
 This software is Copyright (c) 2019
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

#import "BDSKTouchBarButtonGroup.h"

@implementation BDSKTouchBarButtonGroup

@synthesize buttons;

- (instancetype)initByReferencingButtons:(NSArray *)refButtons {
    self = [super initWithNibName:nil bundle:nil];
    if (self) {
        NSView *buttonGroup = [[NSView alloc] initWithFrame:NSZeroRect];
        
        [self setView:buttonGroup];
        
        NSMutableArray *constraints = [NSMutableArray array];
        NSMutableArray *buttonCopies = [[NSMutableArray alloc] initWithCapacity:[buttons count]];
        NSUInteger i, iMax = [refButtons count];
        
        for (i = 0; i < iMax; i++) {
            NSButton *button = [refButtons objectAtIndex:i];
            NSButton *buttonCopy = [NSButton buttonWithTitle:[button title] target:[button target] action:[button action]];
            [buttonCopy setTag:[button tag]];
            
            if ([[button keyEquivalent] isEqualToString:@"\r"])
                [buttonCopy setKeyEquivalent:@"\r"];
            
            [buttonCopy setTranslatesAutoresizingMaskIntoConstraints:NO];
            
            [buttonCopies addObject:buttonCopy];
            [buttonGroup addSubview:buttonCopy];
            
            // Custom layout is used for equal width buttons, to look more keyboard-like and mimic standard alerts
            // https://github.com/sparkle-project/Sparkle/pull/987#issuecomment-272324726
            [constraints addObject:[[buttonCopy topAnchor] constraintEqualToAnchor:[buttonGroup topAnchor]]];
            [constraints addObject:[[buttonGroup bottomAnchor] constraintEqualToAnchor:[buttonCopy bottomAnchor]]];
            if (i == 0) {
                [constraints addObject:[[buttonGroup trailingAnchor] constraintEqualToAnchor:[buttonCopy trailingAnchor]]];
            } else {
                [constraints addObject:[[[buttonCopies objectAtIndex:i - 1]leadingAnchor] constraintEqualToAnchor:[buttonCopy trailingAnchor] constant:i == 1 ? 8 : 32]];
                [constraints addObject:[[buttonCopy widthAnchor] constraintEqualToAnchor:[[buttonCopies objectAtIndex:i - 1] widthAnchor]]];
                [[constraints lastObject] setPriority:250];
            }
            if (i == iMax - 1) {
                [constraints addObject:[[buttonCopy leadingAnchor] constraintEqualToAnchor:[buttonGroup leadingAnchor]]];
            }
        }
        [NSLayoutConstraint activateConstraints:constraints];
        
        buttons = buttonCopies;
    }
    return self;
}

@end
