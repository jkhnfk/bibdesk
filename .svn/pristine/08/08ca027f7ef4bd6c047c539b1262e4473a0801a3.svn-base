//
//  BDSKFieldEditor.m
//  Bibdesk
//
//  Created by Christiaan Hofman on 19/12/05.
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

#import "BDSKFieldEditor.h"

@interface NSObject (BDSKNSTextViewCompletionController)
+ (id)sharedController;
- (NSWindow *)completionWindow;
- (NSTextView *)currentTextView;
@end

@interface BDSKFieldEditor ()

- (BOOL)delegateHandlesDragOperation:(id <NSDraggingInfo>)sender;
- (void)doAutoCompleteIfPossible;
- (void)handleTextDidBeginEditingNotification:(NSNotification *)note;
- (void)handleTextDidEndEditingNotification:(NSNotification *)note;

@end

@implementation BDSKFieldEditor

@dynamic delegate;

- (instancetype)initWithFrame:(NSRect)frameRect textContainer:(NSTextContainer *)aTextContainer {
    self = [super initWithFrame:NSZeroRect textContainer:aTextContainer];
    if (self) {
		[self setFieldEditor:YES];
		delegatedDraggedTypes = nil;
        isEditing = NO;
        isAutoComplete = NO;
        isCompleting = NO;
        
		[[NSNotificationCenter defaultCenter] addObserver:self
                                                 selector:@selector(handleTextDidBeginEditingNotification:)
													 name:NSTextDidBeginEditingNotification
												   object:self];
		[[NSNotificationCenter defaultCenter] addObserver:self
												 selector:@selector(handleTextDidEndEditingNotification:)
													 name:NSTextDidEndEditingNotification
												   object:self];
	}
	return self;
}

#pragma mark Linking methods

- (void)updateLinks {    
    if ([[self delegate] respondsToSelector:@selector(textViewShouldLinkKeys:)] == NO ||
        [[self delegate] textViewShouldLinkKeys:self] == NO)
        return;
    
    static NSCharacterSet *keySepCharSet = nil;
    static NSCharacterSet *keyCharSet = nil;
    
    if (keySepCharSet == nil) {
        keySepCharSet = [NSCharacterSet characterSetWithCharactersInString:@", "];
        keyCharSet = [keySepCharSet invertedSet];
    }
    
    NSTextStorage *textStorage = [self textStorage];
    NSString *string = [textStorage string];
    
    NSUInteger start, length = [string length];
    NSRange range = NSMakeRange(0, 0);
    NSString *keyString;
    
    [textStorage beginEditing];
    
    [textStorage removeAttribute:NSLinkAttributeName range:NSMakeRange(0, length)];
    
    do {
        start = NSMaxRange(range);
        range = [string rangeOfCharacterFromSet:keyCharSet options:0 range:NSMakeRange(start, length - start)];
        
        if (range.length) {
            start = range.location;
            range = [string rangeOfCharacterFromSet:keySepCharSet options:0 range:NSMakeRange(start, length - start)];
            if (range.length == 0)
                range.location = length;
            if (range.location > start) {
                range = NSMakeRange(start, range.location - start);
                keyString = [string substringWithRange:range];
                if ([[self delegate] textView:self isValidKey:keyString])
                    [textStorage addAttribute:NSLinkAttributeName value:keyString range:range];
            }
        }
    } while (range.length);
    
    [textStorage endEditing];
}

- (void)setSelectedRange:(NSRange)charRange {
    [super setSelectedRange:charRange];
    
    // Fix bug #1825703.  On 10.5, this is called from -[NSTextStorage dealloc] with an empty range.  Our -delegate method returns a garbage pointer at that time, which causes a crash in -updateLinks.  The BDSKDragTextField (in the URL group sheet) was delegate, but the AppKit should be responsible for setting that to nil.
    if ([self textStorage] != nil)
    [self updateLinks];
}

- (void)didChangeText {
    [super didChangeText];
    [self updateLinks];
}

#pragma mark Delegated drag methods

- (void)registerForDelegatedDraggedTypes:(NSArray *)pboardTypes {
	delegatedDraggedTypes = [pboardTypes copy];
	[self updateDragTypeRegistration];
}

- (void)updateDragTypeRegistration {
	if ([delegatedDraggedTypes count] == 0) {
		[super updateDragTypeRegistration];
	} else if ([self isEditable] && [self isRichText]) {
		NSMutableArray *dragTypes = [[NSMutableArray alloc] initWithArray:[self acceptableDragTypes]];
		[dragTypes addObjectsFromArray:delegatedDraggedTypes];
		[self registerForDraggedTypes:dragTypes];
	} else {
		[self registerForDraggedTypes:delegatedDraggedTypes];
	}
}

- (NSDragOperation)draggingEntered:(id <NSDraggingInfo>)sender {
	if ([self delegateHandlesDragOperation:sender]) {
		if ([[self delegate] respondsToSelector:@selector(draggingEntered:)])
			return [(id)[self delegate] draggingEntered:sender];
		return NSDragOperationNone;
	} else
		return [super draggingEntered:sender];
}

- (NSDragOperation)draggingUpdated:(id <NSDraggingInfo>)sender {
	if ([self delegateHandlesDragOperation:sender]) {
		if ([[self delegate] respondsToSelector:@selector(draggingUpdated:)])
			return [(id)[self delegate] draggingUpdated:sender];
		return [sender draggingSourceOperationMask];
	} else
		return [super draggingUpdated:sender];
}

- (void)draggingExited:(id <NSDraggingInfo>)sender {
	if ([self delegateHandlesDragOperation:sender]) {
		if ([[self delegate] respondsToSelector:@selector(draggingExited:)])
			[(id)[self delegate] draggingExited:sender];
	} else
		[super draggingExited:sender];
}

- (BOOL)wantsPeriodicDraggingUpdates {
	return YES;
}

- (BOOL)prepareForDragOperation:(id <NSDraggingInfo>)sender {
	if ([self delegateHandlesDragOperation:sender]) {
		if ([[self delegate] respondsToSelector:@selector(prepareForDragOperation:)])
			return [(id)[self delegate] prepareForDragOperation:sender];
		return YES;
	} else
		return [super prepareForDragOperation:sender];
}

- (BOOL)performDragOperation:(id <NSDraggingInfo>)sender {
	if ([self delegateHandlesDragOperation:sender]) {
		if ([[self delegate] respondsToSelector:@selector(performDragOperation:)])
			return [(id)[self delegate] performDragOperation:sender];
		return NO;
	} else
		return [super performDragOperation:sender];
}

- (void)concludeDragOperation:(id <NSDraggingInfo>)sender {
	if ([self delegateHandlesDragOperation:sender]) {
		if ([[self delegate] respondsToSelector:@selector(concludeDragOperation:)])
			[(id)[self delegate] concludeDragOperation:sender];
	} else
		[super concludeDragOperation:sender];
}

#pragma mark Completion methods

- (NSRange)rangeForUserCompletion {
    // @@ check this if we have problems inserting accented characters; super's implementation can mess that up
    BDSKPRECONDITION([self markedRange].length == 0);    
    NSRange charRange = [super rangeForUserCompletion];
	if ([[self delegate] respondsToSelector:@selector(textView:rangeForUserCompletion:)]) 
		return [[self delegate] textView:self rangeForUserCompletion:charRange];
	return charRange;
}

- (void)insertCompletion:(NSString *)word forPartialWordRange:(NSRange)charRange movement:(NSInteger)movement isFinal:(BOOL)flag {
    if ([[self delegate] respondsToSelector:@selector(textView:completion:)])
        word = [[self delegate] textView:self completion:word];
    [super insertCompletion:word forPartialWordRange:charRange movement:movement isFinal:flag];
}

#pragma mark Auto-completion methods

// insertText: and deleteBackward: affect the text content, so we send to super first, then autocomplete unconditionally since the completion controller needs to see the changes
- (void)insertText:(id)insertString {
    [super insertText:insertString];
    [self doAutoCompleteIfPossible];
}

- (void)deleteBackward:(id)sender {
    [super deleteBackward:(id)sender];
    // deleting a spelling error should also show the completions again
    [self doAutoCompleteIfPossible];
}

// Default is to call -[NSSpellChecker completionsForPartialWordRange:inString:language:inSpellDocumentWithTag:], but this apparently sends a DO message to CocoAspell (in a separate process), and we block the main runloop until it returns a long time later.  Lacking a way to determine whether the system speller (which works fine) or CocoAspell is in use, we'll just return our own completions.
- (NSArray *)completionsForPartialWordRange:(NSRange)charRange indexOfSelectedItem:(NSInteger *)idx;
{
    NSArray *completions = nil;
    
    if([[self delegate] respondsToSelector:@selector(textView:completions:forPartialWordRange:indexOfSelectedItem:)])
        completions = [[self delegate] textView:self completions:@[] forPartialWordRange:charRange indexOfSelectedItem:idx];
    
    if (isAutoComplete && idx) // auto-complete, don't select an item
        *idx = -1;
    
    return completions;
}

- (void)complete:(id)sender {
    isCompleting = YES;
    [super complete:sender];
    isCompleting = NO;
}

#pragma mark -

#pragma mark Delegated drag methods

- (BOOL)delegateHandlesDragOperation:(id <NSDraggingInfo>)sender {
	return ([delegatedDraggedTypes count] > 0 && [[sender draggingPasteboard] availableTypeFromArray:delegatedDraggedTypes] != nil);
}

static inline BOOL completionIsActiveForTextView(NSTextView *textView) {
    Class controllerClass = NSClassFromString(@"NSTextViewCompletionController");
    if (controllerClass == Nil ||
        [controllerClass respondsToSelector:@selector(sharedController)] == NO ||
        [controllerClass instancesRespondToSelector:@selector(completionWindow)] == NO ||
        [controllerClass instancesRespondToSelector:@selector(currentTextView)] == NO)
        return NO;
    id controller = [controllerClass sharedController];
    return [[controller completionWindow] isVisible] && [controller currentTextView] == textView;
}

#pragma mark Auto-completion methods

- (void)doAutoCompleteIfPossible {
	if (isEditing && isCompleting == NO && completionIsActiveForTextView(self) == NO &&
        [[self delegate] respondsToSelector:@selector(textViewShouldAutoComplete:)] &&
        [[self delegate] textViewShouldAutoComplete:self]) {
        isAutoComplete = YES;
        [self complete:nil];
        isAutoComplete = NO;
    }
} 

- (void)handleTextDidBeginEditingNotification:(NSNotification *)note { isEditing = YES; }

- (void)handleTextDidEndEditingNotification:(NSNotification *)note { isEditing = NO; }

@end

#pragma mark -

@implementation NSTextField (BDSKFieldEditorDelegate)

- (NSRange)textView:(NSTextView *)textView rangeForUserCompletion:(NSRange)charRange {
	if (textView == [self currentEditor] && [[self delegate] respondsToSelector:@selector(control:textView:rangeForUserCompletion:)]) 
		return [(id<BDSKControlFieldEditorDelegate>)[self delegate] control:self textView:textView rangeForUserCompletion:charRange];
	return charRange;
}

- (NSString *)textView:(NSTextView *)textView completion:(NSString *)word {
    if (textView == [self currentEditor] && [[self delegate] respondsToSelector:@selector(control:textView:completion:)])
        return [(id<BDSKControlFieldEditorDelegate>)[self delegate] control:self textView:textView completion:word];
    return word;
}

- (BOOL)textViewShouldAutoComplete:(NSTextView *)textView {
	if (textView == [self currentEditor] && [[self delegate] respondsToSelector:@selector(control:textViewShouldAutoComplete:)]) 
		return [(id<BDSKControlFieldEditorDelegate>)[self delegate] control:self textViewShouldAutoComplete:textView];
	return NO;
}

- (BOOL)textViewShouldLinkKeys:(NSTextView *)textView {
    return textView == [self currentEditor] && 
           [[self delegate] respondsToSelector:@selector(control:textViewShouldLinkKeys:)] &&
           [(id<BDSKControlFieldEditorDelegate>)[self delegate] control:self textViewShouldLinkKeys:textView];
}

- (BOOL)textView:(NSTextView *)textView isValidKey:(NSString *)key{
    return textView == [self currentEditor] && 
           [[self delegate] respondsToSelector:@selector(control:textView:isValidKey:)] &&
           [(id<BDSKControlFieldEditorDelegate>)[self delegate] control:self textView:textView isValidKey:key];
}

- (BOOL)textView:(NSTextView *)textView clickedOnLink:(id)aLink atIndex:(NSUInteger)charIndex{
    return textView == [self currentEditor] && 
           [[self delegate] respondsToSelector:@selector(control:textView:clickedOnLink:atIndex:)] &&
           [(id<BDSKControlFieldEditorDelegate>)[self delegate] control:self textView:textView clickedOnLink:aLink atIndex:charIndex];
}

@end

#pragma mark -

@implementation NSTableView (BDSKFieldEditorDelegate)

- (NSRange)textView:(NSTextView *)textView rangeForUserCompletion:(NSRange)charRange {
    if (textView == [self currentEditor] && [[self delegate] respondsToSelector:@selector(control:textView:rangeForUserCompletion:)])
        return [(id<BDSKControlFieldEditorDelegate>)[self delegate] control:self textView:textView rangeForUserCompletion:charRange];
    return charRange;
}

- (NSString *)textView:(NSTextView *)textView completion:(NSString *)word {
    if (textView == [self currentEditor] && [[self delegate] respondsToSelector:@selector(control:textView:completion:)])
        return [(id<BDSKControlFieldEditorDelegate>)[self delegate] control:self textView:textView completion:word];
    return word;
}

- (BOOL)textViewShouldAutoComplete:(NSTextView *)textView {
	if (textView == [self currentEditor] && [[self delegate] respondsToSelector:@selector(control:textViewShouldAutoComplete:)]) 
		return [(id<BDSKControlFieldEditorDelegate>)[self delegate] control:self textViewShouldAutoComplete:textView];
	return NO;
}

- (BOOL)textViewShouldLinkKeys:(NSTextView *)textView {
    return textView == [self currentEditor] && 
           [[self delegate] respondsToSelector:@selector(control:textViewShouldLinkKeys:)] &&
           [(id<BDSKControlFieldEditorDelegate>)[self delegate] control:self textViewShouldLinkKeys:textView];
}

- (BOOL)textView:(NSTextView *)textView isValidKey:(NSString *)key{
    return textView == [self currentEditor] && 
           [[self delegate] respondsToSelector:@selector(control:textView:isValidKey:)] &&
           [(id<BDSKControlFieldEditorDelegate>)[self delegate] control:self textView:textView isValidKey:key];
}

- (BOOL)textView:(NSTextView *)textView clickedOnLink:(id)aLink atIndex:(NSUInteger)charIndex{
    return textView == [self currentEditor] && 
           [[self delegate] respondsToSelector:@selector(control:textView:clickedOnLink:atIndex:)] &&
           [(id<BDSKControlFieldEditorDelegate>)[self delegate] control:self textView:textView clickedOnLink:aLink atIndex:charIndex];
}

@end
