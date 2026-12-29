//
//  BDSKTextImportItemTableView.m
//  Bibdesk
//
//  Created by Christiaan Hofman on 4/29/11.
/*
 This software is Copyright (c) 2011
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

#import "BDSKTextImportItemTableView.h"
#import "BDSKTypeManager.h"
#import "BDSKStringConstants.h"
#import "NSEvent_BDSKExtensions.h"

#define BDSKEscapeCharacter 0x001b

@implementation BDSKTextImportItemTableView

@synthesize inTemporaryTypeSelectMode=temporaryTypeSelectMode;
@dynamic delegate;

- (void)startTemporaryTypeSelectMode {
    if (temporaryTypeSelectMode)
        return;
    temporaryTypeSelectMode = YES;
    savedFirstResponder = [[self window] firstResponder];
    if ([savedFirstResponder isKindOfClass:[NSTextView class]] && [(NSTextView *)savedFirstResponder isFieldEditor])
        savedFirstResponder = (NSResponder *)[(NSTextView *)savedFirstResponder delegate];
    [[self window] makeFirstResponder:self];
    if ([self selectedRow] == -1 && [self numberOfRows] > 0)
        [self selectRowIndexes:[NSIndexSet indexSetWithIndex:0] byExtendingSelection:NO];
    [[self delegate] tableViewDidChangeTemporaryTypeSelectMode:self];
}

- (void)endTemporaryTypeSelectMode  {
    if (temporaryTypeSelectMode == NO)
        return;
    temporaryTypeSelectMode = NO;
    [[self window] makeFirstResponder:savedFirstResponder];
    savedFirstResponder = nil;
    [[self delegate] tableViewDidChangeTemporaryTypeSelectMode:self];
}

- (BOOL)performActionForRow:(NSInteger)row {
    BOOL rv = [[self delegate] tableView:self performActionForRow:row];
    if (rv == NO)
        NSBeep();
    return rv;
}

- (BOOL)performKeyEquivalent:(NSEvent *)theEvent{
    
    unichar c = [theEvent firstCharacter];
    NSUInteger flags = [theEvent standardModifierFlags];
    
    if ((c >= '0' && c <= '9') && (flags & ~NSEventModifierFlagOption) == NSEventModifierFlagCommand) {
    
        NSUInteger idx = c == '0' ? 9 : (NSUInteger)(c - '1');
        if (flags & NSEventModifierFlagOption)
            idx += 10;
        BOOL rv = [self performActionForRow:idx];
        if (temporaryTypeSelectMode)
            [self endTemporaryTypeSelectMode];
        return rv;
    
    } else if (temporaryTypeSelectMode && flags == NSEventModifierFlagCommand) {
    
        if (c == NSTabCharacter || c == BDSKEscapeCharacter) {
            [self endTemporaryTypeSelectMode];
        } else if (c == NSCarriageReturnCharacter || c == NSEnterCharacter || c == NSNewlineCharacter) {
            [self endTemporaryTypeSelectMode];
            [self performActionForRow:[self selectedRow]];
        }
        if (temporaryTypeSelectMode == NO) {
            NSInteger row = [self selectedRow];
            if (row != -1)
                [self editColumn:2 row:row withEvent:nil select:YES];
            return YES;
        }
    
    } else if (c == '=' && (flags & ~NSEventModifierFlagShift) == NSEventModifierFlagCommand) {
    
        [self startTemporaryTypeSelectMode];
        return YES;
    }
    
    return [super performKeyEquivalent:theEvent];
}

- (void)keyDown:(NSEvent *)event{
    unichar c = [event firstCharacter];
    NSUInteger flags = ([event deviceIndependentModifierFlags] & ~NSEventModifierFlagCapsLock);
    
    static NSCharacterSet *fieldNameCharSet = nil;
    if (fieldNameCharSet == nil) 
        fieldNameCharSet = [[[[BDSKTypeManager sharedManager] strictInvalidCharactersForField:BDSKCiteKeyString] invertedSet] copy];
    
    if (temporaryTypeSelectMode) {
        if ((c == NSTabCharacter || c == BDSKEscapeCharacter) && flags == 0) {
            [self endTemporaryTypeSelectMode];
            return;
        } else if ((c == NSCarriageReturnCharacter || c == NSEnterCharacter || c == NSNewlineCharacter) && flags == 0) {
            [self endTemporaryTypeSelectMode];
            [self performActionForRow:[self selectedRow]];
            return;
        } else if ([[self typeSelectHelper] isTypeSelectEvent:event] == NO && 
            (c != NSDownArrowFunctionKey && c != NSUpArrowFunctionKey && c != NSHomeFunctionKey && c != NSEndFunctionKey)) {
            // we allow navigation in the table using arrow keys
            NSBeep();
            return;
        }
    }
    
    [super keyDown:event];
}

- (BOOL)resignFirstResponder {
    [self endTemporaryTypeSelectMode];
    return [super resignFirstResponder];
}

@end
