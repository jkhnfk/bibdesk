//
//  BDSKErrorEditor.m
//  Bibdesk
//
//  Created by Christiaan Hofman on 8/21/06.
/*
 This software is Copyright (c) 2006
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

#import "BDSKErrorEditor.h"
#import "BDSKErrorManager.h"
#import "NSTextView_BDSKExtensions.h"
#import "NSString_BDSKExtensions.h"
#import "NSFileManager_BDSKExtensions.h"
#import "BibDocument.h"
#import "BDSKAppController.h"
#import "BDSKStringEncodingManager.h"
#import "NSWindowController_BDSKExtensions.h"
#import "BDSKLineNumberView.h"
#import "BDSKErrorObject.h"
#import "BDSKDocumentController.h"
#import "BDSKTouchBarButtonGroup.h"
#import "NSColor_BDSKExtensions.h"
#import "NSData_BDSKExtensions.h"
#import "BDSKBibTeXParser.h"

#define BDSKTouchBarItemIdentifierButtons @"edu.ucsd.mmccrack.bibdesk.touchbar-item.buttons"

@implementation BDSKErrorEditor

@synthesize textView, syntaxHighlightCheckbox, reopenButton, saveButton, reloadButton, lineNumberField, manager, errors, fileURL, displayName, pasteDragData, pasteDrag, enableSyntaxHighlighting;

static NSColor *quoteColor = nil;
static NSColor *delimColor = nil;
static NSColor *typeColor = nil;
static NSColor *quotedColor = nil;
static NSColor *commentColor = nil;
static NSColor *hashColor = nil;

+ (void)initialize {
    BDSKINITIALIZE;
    
    quoteColor = [NSColor systemBlueColor];
    delimColor = [NSColor systemRedColor];
    typeColor = [NSColor systemPurpleColor];
    quotedColor = [NSColor systemBrownColor];
    commentColor = [NSColor systemGrayColor];
    hashColor = [NSColor systemOrangeColor];
}

+ (NSSet *)keyPathsForValuesAffectingValueForKey:(NSString *)key {
    NSSet *keyPaths = [super keyPathsForValuesAffectingValueForKey:key];
    if ([key isEqualToString:@"displayName"])
        keyPaths = [keyPaths setByAddingObjectsFromSet:[NSSet setWithObjects:@"manager", nil]];
    return keyPaths;
}

- (instancetype)initWithFileURL:(NSURL *)aFileURL pasteDragData:(NSData *)aData {
    if(self = [super initWithWindow:nil]){
        manager = nil;
        errors = nil;
        fileURL = aFileURL;
        displayName = [fileURL lastPathComponent];
        data = [aData copy];
        pasteDrag = aData != nil && aFileURL == nil;
        enableSyntaxHighlighting = YES;
        invalidSyntaxHighlightMark = NSNotFound;
        changeCount = 0;
    }
    return self;
}

- (instancetype)initWithFileURL:(NSURL *)aFileURL {
    return [self initWithFileURL:aFileURL pasteDragData:nil];
}

- (instancetype)initWithPasteDragData:(NSData *)aData {
    return [self initWithFileURL:nil pasteDragData:aData];
}

- (void)dealloc {
    if (pasteDrag && fileURL)
        [[NSFileManager defaultManager] removeItemAtURL:fileURL error:NULL];
}

- (NSString *)windowNibName {
    return @"BDSKErrorEditWindow";
}

- (void)windowDidLoad {
    [self setWindowFrameAutosaveNameOrCascade:@"Edit Source Window"];

    [[textView textStorage] setDelegate:self];
    
    // faster layout if it's not antialiased, and fixed pitch makes pretty-printed files look right
    [textView setFont:[NSFont userFixedPitchFontOfSize:0.0]];
    
    if (@available(macOS 10.14, *))
        [textView setDrawsBackground:NO];
    
    NSScrollView *scrollView = [textView enclosingScrollView];
    BDSKLineNumberView *lineNumberView = [[BDSKLineNumberView alloc] initWithScrollView:scrollView orientation:NSVerticalRuler];
    [lineNumberView setClientView:textView];
    [scrollView setVerticalRulerView:lineNumberView];
    [scrollView setHasVerticalRuler:YES];
    [scrollView setRulersVisible:YES];
    
    if(fileURL == nil){
        BibDocument *document = [manager sourceDocument];
        BDSKASSERT(data != nil && document != nil);
        [self setFileURL:[[NSFileManager defaultManager] temporaryFileURLWithBasename:[document displayName]]];
        [data writeToURL:fileURL atomically:YES];
        data = nil;
    }
    
    [self loadFile:self];
    
    [lineNumberView setRuleThickness:[lineNumberView requiredRuleThickness]];
    
    [self updateErrorMarkers];
    
    NSString *prefix = (pasteDrag) ? NSLocalizedString(@"Paste/Drag Data", @"Partial window title") : NSLocalizedString(@"Source Data", @"Partial window title");
    
    BDSKASSERT(fileURL);
    [[self window] setRepresentedURL:fileURL];
	[[self window] setTitle:[NSString stringWithFormat:@"%@: %@", prefix, [manager displayName]]];
    
    NSNotificationCenter *nc = [NSNotificationCenter defaultCenter];
    [nc addObserver:self
           selector:@selector(handleSelectionDidChangeNotification:)
               name:NSTextViewDidChangeSelectionNotification
             object:textView];
    [nc addObserver:self
           selector:@selector(handleUndoManagerChangeUndoneNotification:)
               name:NSUndoManagerDidUndoChangeNotification
             object:[[self window] undoManager]];
    [nc addObserver:self
           selector:@selector(handleUndoManagerChangeRedoneNotification:)
               name:NSUndoManagerDidRedoChangeNotification
             object:[[self window] undoManager]];
    [nc addObserver:self
           selector:@selector(handleUndoManagerClosedUndoGroupNotification:)
               name:NSUndoManagerDidCloseUndoGroupNotification
             object:[[self window] undoManager]];
}

- (void)windowWillClose:(NSNotification *)notification{
    if ([manager sourceDocument] == nil)
        [manager removeEditor:self];
}

#pragma mark Accessors

- (void)setEnableSyntaxHighlighting:(BOOL)flag;
{
    if (enableSyntaxHighlighting == flag)
        return;
    
    enableSyntaxHighlighting = flag;
        
    NSTextStorage *textStorage = [textView textStorage];
    if(enableSyntaxHighlighting == NO){
        [textStorage beginEditing];
        [textStorage addAttribute:NSForegroundColorAttributeName value:[NSColor textColor] range:NSMakeRange(0, [textStorage length])];
        [textStorage endEditing];
    }else{
        invalidSyntaxHighlightMark = NSNotFound;
        [textStorage beginEditing];
        [textStorage edited:NSTextStorageEditedAttributes range:NSMakeRange(0, [textStorage length]) changeInLength:0];
        [textStorage endEditing];
    }
}

- (void)setErrors:(NSArray *)newErrors {
    if (errors != newErrors) {
        errors = [newErrors copy];
        [self updateErrorMarkers];
    }
}

- (void)setManager:(BDSKErrorManager *)newManager {
    if(manager != newManager){
        manager = newManager;
        if (manager)
            [self updateDisplayName];
    }
}

- (void)updateDisplayName {
    [self willChangeValueForKey:@"displayName"];
    NSString *newDisplayName = [manager displayName];
    if (pasteDrag)
        newDisplayName = [NSString stringWithFormat:@"[%@]", newDisplayName];
    if (displayName != newDisplayName) {
        displayName = newDisplayName;
    }
    [self didChangeValueForKey:@"displayName"];
    
    if ([self isWindowLoaded]) {
        NSString *prefix = pasteDrag ? NSLocalizedString(@"Paste/Drag Data", @"Partial window title") : NSLocalizedString(@"Source Data", @"Partial window title");
        [[self window] setTitle:[NSString stringWithFormat:@"%@: %@", prefix, [manager displayName]]];
    }
}

- (void)updateErrorMarkers;
{
    NSRulerView *ruler = [[textView enclosingScrollView] verticalRulerView];
    if (ruler) {
        NSMutableArray *markers = [NSMutableArray arrayWithCapacity:[errors count]];
        for (BDSKErrorObject *error in errors) {
            NSImage *image = [[NSWorkspace sharedWorkspace] iconForFileType:NSFileTypeForHFSTypeCode([error isIgnorableWarning] ? kAlertCautionIcon : kAlertStopIcon)];
            NSRulerMarker *marker = [[NSRulerMarker alloc] initWithRulerView:ruler markerLocation:0.0 image:image imageOrigin:NSZeroPoint];
            [marker setRepresentedObject:error];
            [markers addObject:marker];
        }
        [ruler setMarkers:markers];
    }
}

#pragma mark Editing

- (IBAction)loadFile:(id)sender{
    if (nil == fileURL) return;
    
    if ([fileURL checkResourceIsReachableAndReturnError:NULL]) {
        NSStringEncoding encoding = [manager documentStringEncoding];
        NSString *fileStr = [[NSString alloc] initWithContentsOfURL:fileURL guessedEncoding:encoding];
        if(nil == fileStr)
            fileStr = [[NSString alloc] initWithString:NSLocalizedString(@"Unable to determine the correct character encoding.", @"Message when unable to determine encoding for error editor")];
        [textView setString:fileStr];
    }
    
    if (changeCount != 0)
        [[self window] setDocumentEdited:NO];
	[[[self window] undoManager] removeAllActions];
    changeCount = 0;
}

- (IBAction)reopenDocument:(id)sender{
    NSURL *uniqueFileURL = [[NSFileManager defaultManager] uniqueFileURL:fileURL];
    
    // write this out with the user's default encoding, so the openDocumentWithContentsOfFile is more likely to succeed
    NSData *fileData = [[textView string] dataUsingEncoding:[BDSKStringEncodingManager defaultEncoding]];
    
    if ([fileData writeToURL:uniqueFileURL atomically:YES]) {
        [[NSDocumentController sharedDocumentController] openDocumentWithContentsOfURL:uniqueFileURL display:YES completionHandler:^(NSDocument *document, BOOL documentWasAlreadyOpen, NSError *error){
            if (error)
                NSLog(@"error opening newly created document from error editor: %@", error);
        }];
    }
}

- (IBAction)saveAndReopenDocument:(id)sender{
    BibDocument *doc = [manager sourceDocument];
    
    if (doc && [[doc fileURL] isEqual:fileURL] == NO)
        doc = nil;
    if (doc == nil)
        doc = [[NSDocumentController sharedDocumentController] documentForURL:fileURL];
    
    // write this out with the user's default encoding, so the openDocumentWithContentsOfFile is more likely to succeed
    NSStringEncoding encoding = doc ? [doc documentStringEncoding] : [BDSKStringEncodingManager defaultEncoding];
    NSData *fileData = [[textView string] dataUsingEncoding:encoding];
    
    if ([fileData writeToURL:fileURL atomically:YES]) {
        
        [[NSFileManager defaultManager] setAppleStringEncoding:encoding atURL:fileURL error:NULL];
        
        if (doc) {
            NSError *error = nil;
            if (NO == [doc revertToContentsOfURL:fileURL ofType:[doc fileType] error:&error])
                NSLog(@"error reverting updated document from error editor: %@", error);
        } else {
            [[NSDocumentController sharedDocumentController] openDocumentWithContentsOfURL:fileURL display:YES completionHandler:^(NSDocument *document, BOOL documentWasAlreadyOpen, NSError *error){
                if (error)
                    NSLog(@"error opening newly created document from error editor: %@", error);
                else if (documentWasAlreadyOpen && NO == [doc revertToContentsOfURL:fileURL ofType:[doc fileType] error:&error])
                    NSLog(@"error reverting updated document from error editor: %@", error);
            }];
        }
        
        if (changeCount != 0) {
            [[self window] setDocumentEdited:NO];
            changeCount = 0;
        }
    }
}

- (IBAction)changeLineNumber:(id)sender{
    NSInteger lineNumber = [sender integerValue];
    if (lineNumber > 0)
        [self gotoLine:lineNumber];
    else
        NSBeep();
}

- (void)gotoLine:(NSInteger)lineNumber{
    NSInteger i = 0;
    NSString *string = [textView string];
    NSUInteger start = 0;
    NSUInteger end = 0;
    NSUInteger length = [string length];
    NSRange range;
    
    while (i++ < lineNumber && end < length) {
        [string getLineStart:&start end:&end contentsEnd:NULL forRange:NSMakeRange(end, 0)];
        if (end == length && i < lineNumber)
            start = end;
    }
    range = NSMakeRange(start, end - start);
    [textView setSelectedRange:range];
    [textView scrollRangeToVisible:range];
}

- (void)handleSelectionDidChangeNotification:(NSNotification *)notification{
    NSRange selectedRange = [textView selectedRange];
    
    NSInteger lineNumber = 0;
    NSString *string = [textView string];
    NSUInteger length = [string length];
    NSUInteger location = selectedRange.location;
    NSUInteger end = 0;
    NSUInteger contentsEnd = 0;
    
    while (end <= location) {
        ++lineNumber;
        if (end < length)
            [string getLineStart:NULL end:&end contentsEnd:&contentsEnd forRange:NSMakeRange(end, 0)];
        if (end == length) {
            if (location > contentsEnd)
                ++lineNumber;
            break;
        }
    }
    
    [lineNumberField setIntegerValue:lineNumber];
    
    if(enableSyntaxHighlighting && invalidSyntaxHighlightMark < NSMaxRange(selectedRange))
        [[textView textStorage] edited:NSTextStorageEditedAttributes range:selectedRange changeInLength:0];
}

- (void)handleUndoManagerChangeUndoneNotification:(NSNotification *)notification;
{
    changeCount++;
    if(changeCount == 0) [[self window] setDocumentEdited:NO];
    else if(changeCount == 1) [[self window] setDocumentEdited:YES];
}

- (void)handleUndoManagerChangeRedoneNotification:(NSNotification *)notification;
{
    changeCount--;
    if(changeCount == 0) [[self window] setDocumentEdited:NO];
    else if(changeCount == -1) [[self window] setDocumentEdited:YES];
}

- (void)handleUndoManagerClosedUndoGroupNotification:(NSNotification *)notification;
{
    NSUndoManager *undoManager = [notification object];
    if ([undoManager groupingLevel] == 0 && [undoManager isUndoing] == NO && [undoManager isRedoing] == NO) {
        changeCount++;
        if(changeCount == 0) [[self window] setDocumentEdited:NO];
        else if(changeCount == 1) [[self window] setDocumentEdited:YES];
    }
}

#pragma mark Syntax highlighting

static inline Boolean isLeftBrace(UniChar ch) { return ch == '{'; }
static inline Boolean isRightBrace(UniChar ch) { return ch == '}'; }
static inline Boolean isDoubleQuote(UniChar ch) { return ch == '"'; }
static inline Boolean isAt(UniChar ch) { return ch == '@'; }
static inline Boolean isPercent(UniChar ch) { return ch == '%'; }
static inline Boolean isHash(UniChar ch) { return ch == '#'; }
static inline Boolean isBackslash(UniChar ch) { return ch == '\\'; }
static inline Boolean isCommentOrQuotedColor(NSColor *color) { return [color isEqual:commentColor] || [color isEqual:quotedColor]; }

// extend the edited range of the textview to include the previous and next newline; including the previous/next delimiter is less reliable
- (NSRange)invalidatedRange:(NSRange)proposedRange{
    
    static NSCharacterSet *delimSet = nil;
    if(delimSet == nil)
         delimSet = [NSCharacterSet characterSetWithCharactersInString:@"@{}\"%"];
    
    NSTextStorage *textStorage = [textView textStorage];
    NSString *string = [textStorage string];
    
    // see if we need to extend the range; coloring won't change unless this is a delimiter
    if([string rangeOfCharacterFromSet:delimSet].length == 0)
        return proposedRange;
    
    NSCharacterSet *newlineSet = [NSCharacterSet newlineCharacterSet];
    
    NSUInteger start = MIN(proposedRange.location, invalidSyntaxHighlightMark);
    NSUInteger end = NSMaxRange(proposedRange);
    NSUInteger length = [string length];
    
    // quoted or commented text can have multiple lines
    do {
        start = [string rangeOfCharacterFromSet:newlineSet options:NSBackwardsSearch|NSLiteralSearch range:NSMakeRange(0, start)].location;
        if(start == NSNotFound)
            start = 0;
    } while (start > 0 && isCommentOrQuotedColor([textStorage attribute:NSForegroundColorAttributeName atIndex:start - 1 effectiveRange:NULL]));
        
    do {
        end = NSMaxRange([string rangeOfCharacterFromSet:newlineSet options:NSLiteralSearch range:NSMakeRange(end, length - end)]);
        if(end == NSNotFound)
            end = length;
    } while (end < length && isCommentOrQuotedColor([textStorage attribute:NSForegroundColorAttributeName atIndex:end effectiveRange:NULL]));
    
    return NSMakeRange(start, end - start);
}
    
#define SetColor(color, start, length) [textStorage addAttribute:NSForegroundColorAttributeName value:color range:NSMakeRange(editedRange.location + start, length)];


- (void)textStorage:(NSTextStorage *)textStorage didProcessEditing:(NSTextStorageEditActions)editedMask range:(NSRange)editedRange changeInLength:(NSInteger)delta{
    
    if(enableSyntaxHighlighting == NO)
        return;
    
    NSCharacterSet *newlineSet = [NSCharacterSet newlineCharacterSet];
    
    CFStringRef string = CFBridgingRetain([textStorage string]);
    CFIndex length;
    
    if(invalidSyntaxHighlightMark != NSNotFound && editedRange.location < invalidSyntaxHighlightMark)
        invalidSyntaxHighlightMark = MAX(invalidSyntaxHighlightMark + delta, editedRange.location);
    
    // see what range we should actually invalidate; if we're not adding any special characters, the default edited range is probably fine
    editedRange = [self invalidatedRange:editedRange];
    
    CFIndex cnt = editedRange.location;
    
    CFStringInlineBuffer inlineBuffer;
    CFStringInitInlineBuffer(string, &inlineBuffer, CFRangeMake(cnt, editedRange.length));
    
    SetColor([NSColor textColor], 0, editedRange.length)
    
    // inline buffer only covers the edited range, starting from 0; adjust length to length of buffer
    length = editedRange.length;
    UniChar ch;
    CFIndex lbmark, atmark, percmark;
    
    CFStringRef commentString = CFSTR("comment");
    
    CFIndex braceDepth = 0;
     
    // This is fairly crude; I don't think it's worthwhile to implement a full BibTeX parser here, since we need this to be fast (and it won't be used that often).
    // remember that cnt and length determine the index and length of the inline buffer, not the textStorage
    for(cnt = 0; cnt < length; cnt++){
        ch = CFStringGetCharacterFromInlineBuffer(&inlineBuffer, cnt);
        if(isAt(ch)){
            atmark = cnt;
            while(++cnt < length){
                ch = CFStringGetCharacterFromInlineBuffer(&inlineBuffer, cnt);
                if(isLeftBrace(ch)){
                    SetColor(delimColor, cnt, 1);
                    break;
                }
            }
            SetColor(typeColor, atmark, cnt - atmark);
            // in fact whitespace is allowed at the end of "comment", but harder to check
            if(cnt - atmark == 8 && CFStringCompareWithOptions(string, commentString, CFRangeMake(editedRange.location + atmark + 1, 7), kCFCompareCaseInsensitive) == kCFCompareEqualTo){
                braceDepth = 1;
                SetColor(delimColor, cnt, 1)
                lbmark = cnt + 1;
                while(++cnt < length){
                    if(isBackslash(ch)){ // ignore escaped braces
                        ch = 0;
                        continue;
                    }
                    ch = CFStringGetCharacterFromInlineBuffer(&inlineBuffer, cnt);
                    if(isRightBrace(ch)){
                        braceDepth--;
                        if(braceDepth == 0){
                            SetColor(delimColor, cnt, 1);
                            break;
                        }
                    } else if(isLeftBrace(ch)){
                        braceDepth++;
                    }
                }
                SetColor(commentColor, lbmark, cnt - lbmark);
            }
            // sneaky hack: don't rewind here, since cite keys don't have a closing brace (of course)
        }else if(isPercent(ch)){
            percmark = cnt;
            while(++cnt < length){
                ch = CFStringGetCharacterFromInlineBuffer(&inlineBuffer, cnt);
                if([newlineSet characterIsMember:ch]){
                    break;
                }
            }
            SetColor(commentColor, percmark, cnt - percmark);
        }else if(isLeftBrace(ch)){
            braceDepth = 1;
            SetColor(quoteColor, cnt, 1)
            lbmark = cnt + 1;
            while(++cnt < length){
                if(isBackslash(ch)){ // ignore escaped braces
                    ch = 0;
                    continue;
                }
                ch = CFStringGetCharacterFromInlineBuffer(&inlineBuffer, cnt);
                if(isRightBrace(ch)){
                    braceDepth--;
                    if(braceDepth == 0){
                        SetColor(quoteColor, cnt, 1);
                        break;
                    }
                } else if(isLeftBrace(ch)){
                    braceDepth++;
                }
            }
            SetColor(quotedColor, lbmark, cnt - lbmark);
        }else if(isDoubleQuote(ch)){
            braceDepth = 1;
            SetColor(quoteColor, cnt, 1)
            lbmark = cnt + 1;
            while(++cnt < length){
                if(isBackslash(ch)){ // ignore escaped braces
                    ch = 0;
                    continue;
                }
                ch = CFStringGetCharacterFromInlineBuffer(&inlineBuffer, cnt);
                if(isDoubleQuote(ch)){
                    braceDepth--;
                    SetColor(quoteColor, cnt, 1);
                    break;
                }
            }
            SetColor(quotedColor, lbmark, cnt - lbmark);
        }else if(isRightBrace(ch)){
            SetColor(delimColor, cnt, 1);
        }else if(isHash(ch)){
            SetColor(hashColor, cnt, 1);
        }
    }
    CFRelease(string);
    if(braceDepth > 0){
        invalidSyntaxHighlightMark = editedRange.location + length;
    } else if(invalidSyntaxHighlightMark <= editedRange.location + length){
        invalidSyntaxHighlightMark = NSNotFound;
    }
}

#pragma mark Touch Bar

- (NSTouchBar *)makeTouchBar {
    NSTouchBar *touchBar = [[NSTouchBar alloc] init];
    [touchBar setDelegate:self];
    [touchBar setDefaultItemIdentifiers:@[NSTouchBarItemIdentifierFlexibleSpace, BDSKTouchBarItemIdentifierButtons, NSTouchBarItemIdentifierFixedSpaceLarge]];
    return touchBar;
}

- (NSTouchBarItem *)touchBar:(NSTouchBar *)aTouchBar makeItemForIdentifier:(NSString *)identifier {
    NSCustomTouchBarItem *item = nil;
    if ([identifier isEqualToString:BDSKTouchBarItemIdentifierButtons]) {
        item = [[NSCustomTouchBarItem alloc] initWithIdentifier:identifier];
        [(NSCustomTouchBarItem *)item setViewController:[[BDSKTouchBarButtonGroup alloc] initByReferencingButtons:@[reloadButton, saveButton, reopenButton]]];
    }
    return item;
}

@end
