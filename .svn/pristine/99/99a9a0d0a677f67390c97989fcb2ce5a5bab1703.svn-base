//
//  BDSKTypeSelectHelper.m
//  BibDesk
//
//  Created by Christiaan Hofman on 8/11/06.
/*
 This software is Copyright (c) 2005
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

#import "BDSKTypeSelectHelper.h"
#import "NSEvent_BDSKExtensions.h"

#define REPEAT_CHARACTER 0x2F
#define CANCEL_CHARACTER 0x1B

@interface NSString (BDSKTypeAheadHelperExtensions)
- (BOOL)containsStringStartingAtWord:(NSString *)string options:(NSInteger)mask range:(NSRange)range;
@end

@interface NSWindow (BDSKTypeAheadHelperExtensions)
@end


@interface BDSKTypeSelectHelper ()
- (NSArray *)searchCache;
- (void)searchWithStickyMatch:(BOOL)allowUpdate;
- (void)stopTimer;
- (void)startTimer;
- (void)typeSelectSearchTimeout:(id)sender;
- (NSTimeInterval)timeoutInterval;
- (NSUInteger)indexOfMatchedItemAfterIndex:(NSUInteger)selectedIndex;
- (NSTextView *)editor;

@end

@implementation BDSKTypeSelectHelper

@synthesize delegate, cyclesSimilarResults=cycleResults, matchesPrefix=matchPrefix, processing;

// Init and dealloc

- init;
{
    if(self = [super init]){
        searchCache = nil;
        searchString = nil;
        cycleResults = YES;
        matchPrefix = YES;
        processing = NO;
        timer = nil;
    }
    return self;
}

- (void)dealloc;
{
    [timer invalidate];
}

#pragma mark Accessors

- (void)setDelegate:(id)newDelegate;
{
    if (delegate != newDelegate) {
        delegate = newDelegate;
        [self rebuildTypeSelectSearchCache];
    }
}

#pragma mark API

- (void)rebuildTypeSelectSearchCache;
{    
    searchCache = nil;
    // this will be actually rebuild when we need it
}

- (BOOL)handleEvent:(NSEvent *)keyEvent;
{
    if ([self isSearchEvent:keyEvent]) {
        [self searchWithEvent:keyEvent];
        return YES;
    } else if ([self isRepeatEvent:keyEvent]) {
        [self repeatSearch];
        return YES;
    } else if ([self isCancelEvent:keyEvent]) {
        [self cancelSearch];
        return YES;
    }
    return NO;
}

- (void)searchWithEvent:(NSEvent *)keyEvent;
{
    NSTextView *editor = [self editor];
    
    if (processing == NO) {
        [[NSNotificationCenter defaultCenter] removeObserver:self];
        if ([[NSApp keyWindow] isSheet])
            [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(typeSelectSearchTimeout:) name:NSWindowDidEndSheetNotification object:[[NSApp keyWindow] sheetParent]];
        else
           [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(typeSelectSearchTimeout:) name:NSWindowWillCloseNotification object:[NSApp keyWindow]];
        if ([editor delegate])
            [(BDSKTypeSelectHelper *)[editor delegate] typeSelectSearchTimeout:nil];
        [editor setDelegate:self];
        if ([editor hasMarkedText]) {
            // we pass a dummy key event to the field editor to clear any hanging dead keys (marked text)
            NSEvent *dummyKeyEvent = [NSEvent keyEventWithType:NSEventTypeKeyDown
                                                 location:NSZeroPoint
                                            modifierFlags:0
                                                timestamp:0
                                             windowNumber:0
                                                  context:nil
                                               characters:@""
                              charactersIgnoringModifiers:@""
                                                isARepeat:NO
                                                  keyCode:0];
            [editor interpretKeyEvents:@[dummyKeyEvent]];
        }
        [editor setString:@""];
    }
    
    // Append the new character to the search string
    [editor interpretKeyEvents:@[keyEvent]];
    searchString = [editor string];
    
    if ([delegate respondsToSelector:@selector(typeSelectHelper:updateSearchString:)])
        [delegate typeSelectHelper:self updateSearchString:searchString];
    
    // Reset the timer if it hasn't expired yet
    [self startTimer];
    
    [self searchWithStickyMatch:processing];
    
    processing = YES;
}

- (void)repeatSearch;
{
    [self searchWithStickyMatch:NO];
    
    if ([searchString length] && [delegate respondsToSelector:@selector(typeSelectHelper:updateSearchString:)])
        [delegate typeSelectHelper:self updateSearchString:searchString];
    
    [self startTimer];
    
    processing = NO;
}

- (void)cancelSearch;
{
    if (timer)
        [self typeSelectSearchTimeout:timer];
}

- (BOOL)isTypeSelectEvent:(NSEvent *)keyEvent;
{
    return [self isSearchEvent:keyEvent] || [self isRepeatEvent:keyEvent] || [self isCancelEvent:keyEvent];
}

- (BOOL)isSearchEvent:(NSEvent *)keyEvent;
{
    if ([keyEvent type] != NSEventTypeKeyDown)
        return NO;
    if ([keyEvent deviceIndependentModifierFlags] & ~NSEventModifierFlagShift & ~NSEventModifierFlagOption & ~NSEventModifierFlagCapsLock & ~NSEventModifierFlagNumericPad)
        return NO;
    
    static NSCharacterSet *nonAlphanumericCharacterSet = nil;
    if (nonAlphanumericCharacterSet == nil)
        nonAlphanumericCharacterSet = [[[NSCharacterSet alphanumericCharacterSet] invertedSet] copy];
    
    NSCharacterSet *invalidCharacters = processing ? [NSCharacterSet controlCharacterSet] : nonAlphanumericCharacterSet;
    
    return [[keyEvent characters] rangeOfCharacterFromSet:invalidCharacters].location == NSNotFound;
}

- (BOOL)isRepeatEvent:(NSEvent *)keyEvent;
{
    if ([keyEvent type] != NSEventTypeKeyDown)
        return NO;
    return [keyEvent deviceIndependentModifierFlags] == 0 && [keyEvent firstCharacter] == REPEAT_CHARACTER;
}

- (BOOL)isCancelEvent:(NSEvent *)keyEvent;
{
    if ([keyEvent type] != NSEventTypeKeyDown)
        return NO;
    if (processing == NO)
        return NO;
    return [keyEvent deviceIndependentModifierFlags] == 0 && [keyEvent firstCharacter] == CANCEL_CHARACTER;
}

#pragma mark BDSKPrivate

- (NSTextView *)editor {
    static NSTextView *editor = nil;
    if (editor == nil) {
        editor = [[NSTextView alloc] init];
        [editor setFieldEditor:YES];
    }
    return editor;
}

- (NSArray *)searchCache;
{
    if (searchCache == nil)
        searchCache = [delegate typeSelectHelperSelectionStrings:self];
    return searchCache;
}

- (void)stopTimer;
{
    [timer invalidate];
    timer = nil;
}

- (void)startTimer;
{
    [self stopTimer];
    __weak BDSKTypeSelectHelper *weakSelf = self;
    timer = [[NSTimer alloc] initWithFireDate:[NSDate dateWithTimeIntervalSinceNow:[self timeoutInterval]] interval:0 repeats:NO block:^(NSTimer *timer){
        [weakSelf typeSelectSearchTimeout:nil];
    }];
    [[NSRunLoop currentRunLoop] addTimer:timer forMode:NSDefaultRunLoopMode];
}

- (void)typeSelectSearchTimeout:(id)sender;
{
    if([delegate respondsToSelector:@selector(typeSelectHelper:updateSearchString:)])
        [delegate typeSelectHelper:self updateSearchString:nil];
    [[NSNotificationCenter defaultCenter] removeObserver:self];
    [self stopTimer];
    processing = NO;
    
    NSTextView *editor = [self editor];
    if ([editor delegate] == self)
        [editor setDelegate:nil];
}

// See http://www.mactech.com/articles/mactech/Vol.18/18.10/1810TableTechniques/index.html
- (NSTimeInterval)timeoutInterval {
    return fmin(2.0 * [NSEvent keyRepeatDelay], 2.0);
}

- (void)searchWithStickyMatch:(BOOL)sticky;
{
    BDSKPRECONDITION(delegate != nil);
    
    if ([searchString length]) {
        NSUInteger selectedIndex, startIndex, foundIndex;
        
        if (cycleResults) {
            selectedIndex = [delegate typeSelectHelperCurrentlySelectedIndex:self];
            if (selectedIndex >= [[self searchCache] count])
                selectedIndex = NSNotFound;
        } else {
            selectedIndex = NSNotFound;
        }
        
        startIndex = selectedIndex;
        if (sticky && selectedIndex != NSNotFound)
            startIndex = startIndex > 0 ? startIndex - 1 : [[self searchCache] count] - 1;
        
        foundIndex = [self indexOfMatchedItemAfterIndex:startIndex];
        
        if (foundIndex == NSNotFound) {
            if ([delegate respondsToSelector:@selector(typeSelectHelper:didFailToFindMatchForSearchString:)])
                [delegate typeSelectHelper:self didFailToFindMatchForSearchString:searchString];
        } else if (foundIndex != selectedIndex) {
            // Avoid flashing a selection all over the place while you're still typing the thing you have selected
            [delegate typeSelectHelper:self selectItemAtIndex:foundIndex];
        }
    }
}

- (NSUInteger)indexOfMatchedItemAfterIndex:(NSUInteger)selectedIndex;
{
    NSUInteger labelCount = [[self searchCache] count];
    
    if (labelCount == NO)
        return NSNotFound;
    
    if (selectedIndex == NSNotFound)
        selectedIndex = labelCount - 1;

    NSUInteger labelIndex = selectedIndex;
    BOOL looped = NO;
    NSInteger options = NSCaseInsensitiveSearch;
    
    if (matchPrefix)
        options |= NSAnchoredSearch;
    
    while (looped == NO) {
        NSString *label;
        
        if (++labelIndex == labelCount)
            labelIndex = 0;
        if (labelIndex == selectedIndex)
            looped = YES;
        
        label = [[self searchCache] objectAtIndex:labelIndex];
        if ([label containsStringStartingAtWord:searchString options:options range:NSMakeRange(0, [label length])])
            return labelIndex;
    }
    
    return NSNotFound;
}

@end

#pragma mark -

@implementation NSString (BDSKTypeAheadHelperExtensions)

- (BOOL)containsStringStartingAtWord:(NSString *)string options:(NSInteger)mask range:(NSRange)range {
    NSUInteger stringLength = [string length];
    if (stringLength == 0 || stringLength > range.length)
        return NO;
    while (range.length >= stringLength) {
        NSRange r = [self rangeOfString:string options:mask range:range];
        if (r.location == NSNotFound)
            return NO;
        // see if we start at a "word boundary"
        if (r.location == 0 || [[NSCharacterSet alphanumericCharacterSet] characterIsMember:[self characterAtIndex:r.location - 1]] == NO)
            return YES;
        // if it's anchored, we only should search once
        if (mask & NSAnchoredSearch)
            return NO;
        // get the new range, shifted by one from the last match
        if (mask & NSBackwardsSearch)
            range = NSMakeRange(range.location, NSMaxRange(r) - range.location - 1);
        else
            range = NSMakeRange(r.location + 1, NSMaxRange(range) - r.location - 1);
    }
    return NO;
}

@end
