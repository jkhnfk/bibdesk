//
//  BibItemClassDescription.m
//  BibDesk
//
//  Created by Sven-S. Porst on Sat Jul 10 2004.
/*
 This software is Copyright (c) 2004
 Sven-S. Porst. All rights reserved.
 
 Redistribution and use in source and binary forms, with or without
 modification, are permitted provided that the following conditions
 are met:
 
 - Redistributions of source code must retain the above copyright
 notice, this list of conditions and the following disclaimer.
 
 - Redistributions in binary form must reproduce the above copyright
 notice, this list of conditions and the following disclaimer in
 the documentation and/or other materials provided with the
 distribution.
 
 - Neither the name of Sven-S. Porst nor the names of any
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
#import "BibItem+Scripting.h"
#import "BibAuthor.h"
#import "NSString_BDSKExtensions.h"
#import "BDSKStringConstants.h"
#import "BibDocument.h"
#import "BDSKGroupsArray.h"
#import "BDSKBibTeXParser.h"
#import "BDSKPublicationsArray.h"
#import "BDSKLinkedFile.h"
#import "NSURL_BDSKExtensions.h"
#import "BDSKTemplate.h"
#import "BDSKTemplateObjectProxy.h"
#import "NSError_BDSKExtensions.h"
#import "BibDocument_Actions.h"
#import "BDSKFiler.h"
#import "BDSKTypeManager.h"
#import "BDSKPublicationCommand.h"

/* ssp
A Category on BibItem with a few additional methods to enable and enhance its scriptability beyond what comes for free with key value coding.
*/
@implementation BibItem (Scripting)

+ (BOOL)accessInstanceVariablesDirectly {
	return NO;
}

/* 
 ssp 2004-07-10
 Returns a path to the BibItem for Apple Script
 Needs a properly working -document method to work with multpiple documents.
*/
- (NSScriptObjectSpecifier *) objectSpecifier {
    // only items belonging to an owner are scriptable
    if ([self owner]) {
        NSScriptObjectSpecifier *containerRef = [(id)[self owner] objectSpecifier];
        return [[NSUniqueIDSpecifier alloc] initWithContainerClassDescription:[containerRef keyClassDescription] containerSpecifier:containerRef key:@"scriptingPublications" uniqueID:[self uniqueID]];
    } else {
        return nil;
    }
}


/* cmh:
 Access to arbitrary fields through 'proxy' objects BDSKField. 
 These are simply wrappers for the accessors in BibItem. 
*/
- (BDSKField *)valueInBibFieldsWithName:(NSString *)name
{
	return [[BDSKField alloc] initWithName:[name fieldName] bibItem:self];
}

- (NSArray *)bibFields
{
	BDSKField *field = nil;
	NSMutableArray *bibFields = [NSMutableArray arrayWithCapacity:5];
	
	for (NSString *name in pubFields) {
		field = [[BDSKField alloc] initWithName:[name fieldName] bibItem:self];
		[bibFields addObject:field];
	}
	return bibFields;
}

- (NSArray *)scriptingAuthors {
	return [self pubAuthors];
}

- (BibAuthor *)valueInScriptingAuthorsWithName:(NSString *)name {
    // create a new author so we can use BibAuthor's isEqual: method for comparison
    // instead of trying to do string comparisons
    BibAuthor *newAuth = [BibAuthor authorWithName:name];
	
    for (BibAuthor *auth in [self pubAuthors]) {
		if ([auth isEqual:newAuth])
			return auth;
	}
	return nil;
}

- (NSArray *)scriptingEditors {
	return [self pubEditors];
}

- (BibAuthor *)valueInScriptingEditorsWithName:(NSString *)name {
    // create a new author so we can use BibAuthor's isEqual: method for comparison
    // instead of trying to do string comparisons
    BibAuthor *newAuth = [BibAuthor authorWithName:name];
	
    for (BibAuthor *auth in [self pubEditors]) {
		if ([auth isEqual:newAuth])
			return auth;
	}
	return nil;
}

- (NSArray *)linkedFiles {
    return [[self localFiles] valueForKey:@"URL"];
}

- (void)insertObject:(NSURL *)newURL inLinkedFilesAtIndex:(NSUInteger)idx {
    if ([self owner] == nil || [[self owner] isDocument]) {
        BDSKLinkedFile *file = [BDSKLinkedFile linkedFileWithURL:newURL delegate:self];
        if (file) {
            NSArray *localFiles = [self localFiles];
            if (idx > 0) {
                idx = [files indexOfObject:[localFiles objectAtIndex:idx - 1]];
                if (idx == NSNotFound)
                    idx = 0;
                else
                    idx++;
            }
            [self insertObject:file inFilesAtIndex:idx];
        }
    } else {
        NSScriptCommand *cmd = [NSScriptCommand currentCommand];
        [cmd setScriptErrorNumber:NSReceiversCantHandleCommandScriptError];
        [cmd setScriptErrorString:@"Cannot set property of external publication."];
    }
}

- (void)removeObjectFromLinkedFilesAtIndex:(NSUInteger)idx {
    [[self mutableArrayValueForKey:@"files"] removeObject:[[self localFiles] objectAtIndex:idx]];
}

- (NSArray *)linkedURLs {
    return [[self remoteURLs] valueForKeyPath:@"URL.absoluteString"];
}

- (void)insertObject:(NSString *)newURLString inLinkedURLsAtIndex:(NSUInteger)idx {
    if ([self owner] == nil || [[self owner] isDocument]) {
        NSURL *newURL = [NSURL URLWithStringByNormalizingPercentEscapes:newURLString];
        BDSKLinkedFile *file = [BDSKLinkedFile linkedFileWithURL:newURL delegate:self];
        if (file) {
            NSArray *remoteURLs = [self remoteURLs];
            if (idx < [remoteURLs count]) {
                idx = [files indexOfObject:[remoteURLs objectAtIndex:idx]];
                if (idx == NSNotFound)
                    idx = [self countOfFiles];
            } else {
                idx = [self countOfFiles];
            }
            [self insertObject:file inFilesAtIndex:idx];
        }
    } else {
        NSScriptCommand *cmd = [NSScriptCommand currentCommand];
        [cmd setScriptErrorNumber:NSReceiversCantHandleCommandScriptError];
        [cmd setScriptErrorString:@"Cannot set property of external publication."];
    }
}

- (void)removeObjectFromLinkedURLsAtIndex:(NSUInteger)idx {
    [[self mutableArrayValueForKey:@"files"] removeObject:[[self remoteURLs] objectAtIndex:idx]];
}

- (id)uniqueID {
    return [[self identifierURL] absoluteString];
}

- (id)scriptingDocument {
    return [owner isDocument] ? (id)owner : [owner respondsToSelector:@selector(document)] ? (id)[(id)owner document] : nil;
}

- (id)group {
    return [owner isDocument] ? (BDSKGroup *)[[(BibDocument *)owner groups] libraryGroup] : (BDSKGroup *)owner;
}

- (BOOL)isExternal {
    return [[self owner] isDocument] == NO;
}

- (NSString *)scriptingType {
	return [self pubType];
}

- (void)setScriptingType:(NSString *)newType {
    if ([self owner] == nil || [[self owner] isDocument]) {
        [self setPubType:(NSString *)newType];
        [[self undoManager] setActionName:NSLocalizedString(@"AppleScript",@"Undo action name for AppleScript")];
    } else {
        NSScriptCommand *cmd = [NSScriptCommand currentCommand];
        [cmd setScriptErrorNumber:NSReceiversCantHandleCommandScriptError];
        [cmd setScriptErrorString:@"Cannot set property of external publication."];
    }
}

- (NSString *)scriptingCiteKey {
	return [self citeKey];
}

- (void)setScriptingCiteKey:(NSString *)newKey {
    if ([self owner] == nil || [[self owner] isDocument]) {
        [self setCiteKey:(NSString *)newKey];
        [[self undoManager] setActionName:NSLocalizedString(@"AppleScript",@"Undo action name for AppleScript")];
    } else {
        NSScriptCommand *cmd = [NSScriptCommand currentCommand];
        [cmd setScriptErrorNumber:NSReceiversCantHandleCommandScriptError];
        [cmd setScriptErrorString:@"Cannot set property of external publication."];
    }
}

- (NSString*)scriptingTitle {
	return [self valueOfField:BDSKTitleString];
}

- (void)setScriptingTitle:(NSString*)newTitle {
    if ([self owner] == nil || [[self owner] isDocument]) {
        [self setField:BDSKTitleString toValue:newTitle];
        [[self undoManager] setActionName:NSLocalizedString(@"AppleScript",@"Undo action name for AppleScript")];
    } else {
        NSScriptCommand *cmd = [NSScriptCommand currentCommand];
        [cmd setScriptErrorNumber:NSReceiversCantHandleCommandScriptError];
        [cmd setScriptErrorString:@"Cannot set property of external publication."];
    }
}

- (NSString *) month {
	NSString *monthString = [self valueOfField:BDSKMonthString];
	return monthString ?: @"";
}

- (void) setMonth:(NSString*) newMonth {
    if ([self owner] == nil || [[self owner] isDocument]) {
        [self setField:BDSKMonthString toValue:newMonth];
        [[self undoManager] setActionName:NSLocalizedString(@"AppleScript",@"Undo action name for AppleScript")];
    } else {
        NSScriptCommand *cmd = [NSScriptCommand currentCommand];
        [cmd setScriptErrorNumber:NSReceiversCantHandleCommandScriptError];
        [cmd setScriptErrorString:@"Cannot set property of external publication."];
    }
}

- (NSString *) year {
	NSString *yearString = [self valueOfField:BDSKYearString];
	return yearString ?: @"";
}

- (void) setYear:(NSString*) newYear {
    if ([self owner] == nil || [[self owner] isDocument]) {
        [self setField:BDSKYearString toValue:newYear];
        [[self undoManager] setActionName:NSLocalizedString(@"AppleScript",@"Undo action name for AppleScript")];
    } else {
        NSScriptCommand *cmd = [NSScriptCommand currentCommand];
        [cmd setScriptErrorNumber:NSReceiversCantHandleCommandScriptError];
        [cmd setScriptErrorString:@"Cannot set property of external publication."];
    }
}

- (NSDate*)scriptingDate {
	NSDate * d = [self date];
	
	if (!d) return [NSDate dateWithTimeIntervalSince1970:0];
	else return d;
}

- (NSDate*)scriptingDateAdded {
	NSDate * d = [self dateAdded];
	
	if (!d) return [NSDate dateWithTimeIntervalSince1970:0];
	else return d;
}

- (NSDate*)scriptingDateModified {
	NSDate * d = [self dateModified];
	
	if (!d) return [NSDate dateWithTimeIntervalSince1970:0];
	else return d;
}


- (NSColor *)scriptingColor {
	return [self color];
}

- (void)setScriptingColor:(NSColor *)newColor {
    if ([self owner] == nil || [[self owner] isDocument]) {
        if ([newColor isEqual:[NSNull null]])
            newColor = nil;
        [self setColor:newColor];
        [[self undoManager] setActionName:NSLocalizedString(@"AppleScript",@"Undo action name for AppleScript")];
    } else {
        NSScriptCommand *cmd = [NSScriptCommand currentCommand];
        [cmd setScriptErrorNumber:NSReceiversCantHandleCommandScriptError];
        [cmd setScriptErrorString:@"Cannot set property of external publication."];
    }
}

/*
 ssp: 2004-07-11
 Extra key-value-style accessor methods for the local and distant URLs, abstract and notes
 These might be particularly useful for scripting, so having them right in the scripting dictionary rather than hidden in the 'fields' record should be useful.
 I assume the same could be achieved more easily using -valueForUndefinedKey:, but that's X.3 and up 
 I am using generic NSStrings here. NSURLs and NSFileHandles might be nicer but as things are handled as strings both in the BibDesk backend and in AppleScript there wouldn't be much point to it.
 Any policies on whether to rather return copies of the strings in question here?
*/
- (NSString*) remoteURLString {
    return [[self remoteURL] absoluteString] ?: @"";
}

- (void) setRemoteURLString:(NSString*) newURLString{
    if ([self owner] == nil || [[self owner] isDocument]) {
        NSScriptCommand *cmd = [NSScriptCommand currentCommand];
        [cmd setScriptErrorNumber:NSReceiversCantHandleCommandScriptError];
        [cmd setScriptErrorString:@"Cannot set property of external publication."];
    } else if ([[NSUserDefaults standardUserDefaults] boolForKey:BDSKUseLocalUrlAndUrlKey]) {
        [self setField:newURLString toValue:newURLString];
    } else {
        BDSKLinkedFile *file = [BDSKLinkedFile linkedFileWithURLString:newURLString];
        if (file == nil)
            return;
        NSArray *remoteURLs = [self remoteURLs];
        NSUInteger idx = [self countOfFiles];
        if ([remoteURLs count]) {
            idx = [files indexOfObject:[remoteURLs objectAtIndex:0]];
            if (idx == NSNotFound)
                idx = [self countOfFiles];
            else
                [self removeObjectFromFilesAtIndex:idx];
        }
        [self insertObject:file inFilesAtIndex:idx];
        [[self undoManager] setActionName:NSLocalizedString(@"AppleScript",@"Undo action name for AppleScript")];
    }
}

- (NSString*) localURLString {
    return [self localUrlPath] ?: @"";
}

- (void) setLocalURLString:(NSString*) newPath {
    if ([self owner] == nil || [[self owner] isDocument]) {
        NSScriptCommand *cmd = [NSScriptCommand currentCommand];
        [cmd setScriptErrorNumber:NSReceiversCantHandleCommandScriptError];
        [cmd setScriptErrorString:@"Cannot set property of external publication."];
    } else if ([[NSUserDefaults standardUserDefaults] boolForKey:BDSKUseLocalUrlAndUrlKey]) {
        [self setField:BDSKLocalUrlString toURLValue:[NSURL fileURLWithPath:newPath isDirectory:NO]];
    } else {
        NSURL *newURL = [newPath hasPrefix:@"file://"] ? [NSURL URLWithString:newPath] : [NSURL fileURLWithPath:[newPath stringByExpandingTildeInPath] isDirectory:NO];
        if (newURL == nil)
            return;
        BDSKLinkedFile *file = [BDSKLinkedFile linkedFileWithURL:newURL delegate:self];
        if (file == nil)
            return;
        NSArray *localFiles = [self localFiles];
        NSUInteger idx = 0;
        if ([localFiles count]) {
            idx = [files indexOfObject:[localFiles objectAtIndex:0]];
            if (idx == NSNotFound)
                idx = 0;
            else
                [self removeObjectFromFilesAtIndex:idx];
        }
        [self insertObject:file inFilesAtIndex:idx];
        [[self undoManager] setActionName:NSLocalizedString(@"AppleScript",@"Undo action name for AppleScript")];
    }
}

- (NSString*) abstract {
	return [self valueOfField:BDSKAbstractString inherit:NO];
}

- (void) setAbstract:(NSString*) newAbstract {
    if ([self owner] == nil || [[self owner] isDocument]) {
        [self setField:BDSKAbstractString toValue:newAbstract];
        [[self undoManager] setActionName:NSLocalizedString(@"AppleScript",@"Undo action name for AppleScript")];
    } else {
        NSScriptCommand *cmd = [NSScriptCommand currentCommand];
        [cmd setScriptErrorNumber:NSReceiversCantHandleCommandScriptError];
        [cmd setScriptErrorString:@"Cannot set property of external publication."];
    }
}

- (NSString*) annotation {
	return [self valueOfField:BDSKAnnoteString inherit:NO];
}

- (void) setAnnotation:(NSString*) newAnnotation {
    if ([self owner] == nil || [[self owner] isDocument]) {
        [self setField:BDSKAnnoteString toValue:newAnnotation];
        [[self undoManager] setActionName:NSLocalizedString(@"AppleScript",@"Undo action name for AppleScript")];
    } else {
        NSScriptCommand *cmd = [NSScriptCommand currentCommand];
        [cmd setScriptErrorNumber:NSReceiversCantHandleCommandScriptError];
        [cmd setScriptErrorString:@"Cannot set property of external publication."];
    }
}

- (NSString*)rssDescription {
	return [self valueOfField:BDSKRssDescriptionString];
}

- (void) setRssDescription:(NSString*) newDesc {
    if ([self owner] == nil || [[self owner] isDocument]) {
        [self setField:BDSKRssDescriptionString toValue:newDesc];
        [[self undoManager] setActionName:NSLocalizedString(@"AppleScript",@"Undo action name for AppleScript")];
    } else {
        NSScriptCommand *cmd = [NSScriptCommand currentCommand];
        [cmd setScriptErrorNumber:NSReceiversCantHandleCommandScriptError];
        [cmd setScriptErrorString:@"Cannot set property of external publication."];
    }
}

- (NSString*)rssString {
	NSString *value = [self RSSStringValue];
	return value ?: @"";
}

- (NSString*)risString {
	NSString *value = [self RISStringValue];
	return value ?: @"";
}

- (NSTextStorage *)styledTextValue {
    NSString *templateStyle = [[NSUserDefaults standardUserDefaults] stringForKey:BDSKBottomPreviewDisplayTemplateKey];
    BDSKTemplate *template = [BDSKTemplate templateForStyle:templateStyle] ?: [BDSKTemplate templateForStyle:[BDSKTemplate defaultStyleNameForFileType:@"rtf"]];
    
    NSAttributedString *attrString = nil;
    if ([template templateFormat] & BDSKTemplateFormatRichText) {
        attrString = [BDSKTemplateObjectProxy attributedStringByParsingTemplate:template withObject:[self owner] publications:@[self] documentAttributes:NULL];
    } else if ([template templateFormat] & BDSKTemplateFormatPlainText) {
        NSString *str = [BDSKTemplateObjectProxy stringByParsingTemplate:template withObject:[self owner] publications:@[self]];
        // we generally assume UTF-8 encoding for all template-related files
        if ([template templateFormat] == BDSKTemplateFormatPlainHTML)
            attrString = [[NSAttributedString alloc] initWithHTML:[str dataUsingEncoding:NSUTF8StringEncoding] documentAttributes:NULL];
        else
            attrString = [[NSAttributedString alloc] initWithString:str attributes:[NSDictionary dictionaryWithObjectsAndKeys:[NSFont systemFontOfSize:0.0], NSFontAttributeName, nil]];
    } else {
        attrString = [[NSAttributedString alloc] initWithString:@""];
    }
	return [[NSTextStorage alloc] initWithAttributedString:attrString];
}

- (NSString *)keywordsString{
    NSString *keywords = [self valueOfField:BDSKKeywordsString];
	return keywords ?: @"";
}

- (void)setKeywordsString:(NSString *)keywords{
    if ([self owner] == nil || [[self owner] isDocument]) {
        [self setField:BDSKKeywordsString toValue:keywords];
        [[self undoManager] setActionName:NSLocalizedString(@"AppleScript",@"Undo action name for AppleScript")];
    } else {
        NSScriptCommand *cmd = [NSScriptCommand currentCommand];
        [cmd setScriptErrorNumber:NSReceiversCantHandleCommandScriptError];
        [cmd setScriptErrorString:@"Cannot set property of external publication."];
    }
}

- (NSInteger)scriptingRating{
    return [self rating];
}

- (void)setScriptingRating:(NSInteger)rating{
    if ([self owner] == nil || [[self owner] isDocument]) {
        [self setRating:rating];
        [[self undoManager] setActionName:NSLocalizedString(@"AppleScript",@"Undo action name for AppleScript")];
    } else {
        NSScriptCommand *cmd = [NSScriptCommand currentCommand];
        [cmd setScriptErrorNumber:NSReceiversCantHandleCommandScriptError];
        [cmd setScriptErrorString:@"Cannot set property of external publication."];
    }
}

- (NSString *)scriptingURL {
    return [[self bdskURL] absoluteString];
}

/*
 ssp: 2004-07-11
 Make the bibTeXString settable.
 The only way I could figure out how to initialise a new record with a BibTeX string.
 This may be a bit of a hack for a few reasons: (a) there seems to be no good way to initialise a BibItem from a BibString when it already exists and (b) I suspect this isn't the way you're supposed to do AS.
*/
- (void) setBibTeXString:(NSString*) btString {

	// we do not allow setting the bibtex string after an edit, only at initialization
    if ([self owner] && [[self owner] isDocument] == NO) {
        NSScriptCommand *cmd= [NSScriptCommand currentCommand];
        [cmd setScriptErrorNumber:NSReceiversCantHandleCommandScriptError];
        [cmd setScriptErrorString:@"Cannot set property of external publication."];
        return;
	} else if([self hasBeenEdited]){
        NSScriptCommand *cmd= [NSScriptCommand currentCommand];
        [cmd setScriptErrorNumber:NSReceiversCantHandleCommandScriptError];
        [cmd setScriptErrorString:@"Cannot set BibTeX string after initialization."];
		return;
	}
    
    NSError *error = nil;
    NSArray *newPubs = [BDSKBibTeXParser itemsFromString:btString owner:[self owner] error:&error];
	
	// try to do some error handling for AppleScript
	if ([error isLocalErrorWithCode:kBDSKBibTeXParserFailed]) {
        NSScriptCommand *cmd= [NSScriptCommand currentCommand];
        [cmd setScriptErrorNumber:NSInternalScriptError];
        [cmd setScriptErrorString:[NSString stringWithFormat:@"BibDesk failed to process the BibTeX entry %@ with error %@. It may be malformed.", btString, [error localizedDescription]]];
		return;
	}
		
	// otherwise use the information of the first publication found in the string.
	BibItem * newPub = [newPubs objectAtIndex:0];
	
	// ... and replace the current record with it.
	// hopefully, I don't understand the whole filetypes/pubtypes stuff	
	[self setPubType:[newPub pubType]];
	[self setCiteKey:[newPub citeKey]];
	[self setPubFields:[newPub pubFields]];
	
	[[self undoManager] setActionName:NSLocalizedString(@"AppleScript",@"Undo action name for AppleScript")];
	// NSLog([newPub description]);
}

- (BibItem *)scriptingCrossrefParent {
    return [self crossrefParent];
}

- (void)setScriptingCrossrefParent:(BibItem *)crossref {
    [self setField:BDSKCrossrefString toValue:[crossref citeKey]];
}

- (void)handleShowScriptCommand:(NSScriptCommand *)command {
    BibDocument *doc = [owner isDocument] ? (BibDocument *)owner : [(BDSKGroup *)owner document];
    [doc editPub:self];
}

- (id)handleAutoFileScriptCommand:(NSScriptCommand *)command {
    NSScriptObjectSpecifier *keySpec = [(BDSKPublicationCommand *)command keySpecifier];
    NSDictionary *params = [command evaluatedArguments];
    NSString *location = [params objectForKey:@"to"];
    NSNumber *checkNumber = [params objectForKey:@"check"];
    BOOL check = checkNumber ? [checkNumber boolValue] : YES;
    BibDocument *doc = (BibDocument *)[self owner];
    NSString *field = nil;
    NSInteger start = 0, end = 0;
    NSMutableIndexSet *indexes = nil;
    NSArray *linkedFiles = nil;
    
    if ([doc isDocument] == NO) {
        [command setScriptErrorNumber:NSReceiversCantHandleCommandScriptError];
        [command setScriptErrorString:@"Cannot auto file for external items."];
        return nil;
    }
    
    if (keySpec == nil) {
        NSNumber *indexNumber = [params objectForKey:@"index"];
        field = [params objectForKey:@"for"];
        if (field && [field isKindOfClass:[NSString class]] == NO)  {
            [command setScriptErrorNumber:NSArgumentsWrongScriptError];
            return nil;
        }
        if (indexNumber) {
            if ([indexNumber isKindOfClass:[NSNumber class]] == NO)  {
                [command setScriptErrorNumber:NSArgumentsWrongScriptError];
                return nil;
            }
            if (field && [field isEqualToString:BDSKLocalFileString] == NO) {
                [command setScriptErrorNumber:NSArgumentsWrongScriptError];
                [command setScriptErrorString:@"Cannot pass both an index and a field."];
                return nil;
            }
            field = BDSKLocalFileString;
            start = [indexNumber integerValue];
            end = start > 0 ? --start : start;
        } else if ([field isEqualToString:BDSKLocalFileString] || (field == nil && [[NSUserDefaults standardUserDefaults] boolForKey:BDSKUseLocalUrlAndUrlKey] == NO)) {
            field = BDSKLocalFileString;
            start = 0;
            end = location ? 0 : -1;
        } else {
            field = [field fieldName] ?: BDSKLocalUrlString;
        }
    } else if ([[keySpec key] isEqualToString:@"bibFields"]) {
        if ([keySpec isKindOfClass:[NSNameSpecifier class]] == NO) {
            [command setScriptErrorNumber:NSArgumentsWrongScriptError];
            [command setScriptErrorString:@"Invalid field specifier."];
            return nil;
        }
        field = [[(NSNameSpecifier *)keySpec name] fieldName];
        if ([field isLocalFileField] == NO) {
            [command setScriptErrorNumber:NSArgumentsWrongScriptError];
            [command setScriptErrorString:@"Field must be a local file field."];
            return nil;
        }
   } else if ([[keySpec key] isEqualToString:@"linkedFiles"]) {
        field = BDSKLocalFileString;
        // NSPropertySpecifier, NSIndexSpecifier, NSRangeSpecifier, NSMiddleSpecifier, NSWhoseSpecifier
        NSInteger i, count = -2;
        NSInteger *indices = [keySpec indicesOfObjectsByEvaluatingWithContainer:self count:&count];
        if (count < -1) {
            [command setScriptErrorNumber:NSArgumentsWrongScriptError];
            [command setScriptErrorString:@"Do not understand linked file specifier."];
            return nil;
        }
        if (count == 0) {
            return nil;
        } else if (count == -1) {
            start = 0;
            end = -1;
        } else {
            end = start = indices[0];
            for (i = 1; i < count; i++) {
                if (indices[i] = end + 1) {
                    end++;
                } else {
                    // not a single range, use an index set, start/end only holds the first range
                    if (indexes == nil)
                        indexes = [NSMutableIndexSet indexSetWithIndexesInRange:NSMakeRange(start, end + 1 - start)];
                    [indexes addIndex:indices[i]];
                }
            }
        }
    } else {
        [command setScriptErrorNumber:NSArgumentsWrongScriptError];
        [command setScriptErrorString:@"Receiver should be a publication, field, or linked file(s)."];
        [command setScriptErrorOffendingObjectDescriptor:[keySpec descriptor]];
        return nil;
    }
    
    if ([field isEqualToString:BDSKLocalFileString]) {
        linkedFiles = [self localFiles];
        NSInteger count = [linkedFiles count];
        if (count == 0)
            return nil;
        if (start < 0)
            start += count;
        if (end < 0)
            end += count;
        if (start < 0 || end < 0 || start >= count || end >= count || end < start || (NSInteger)[indexes lastIndex] >= count) {
            [command setScriptErrorNumber:NSArgumentsWrongScriptError];
            [command setScriptErrorString:@"Invalid linked file index."];
            return nil;
        }
        if (location && (end > start || [indexes count] > 1)) {
            [command setScriptErrorNumber:NSReceiversCantHandleCommandScriptError];
            [command setScriptErrorString:@"Only a single linked file can be moved to a given location."];
            return nil;
        }
        if (indexes)
            linkedFiles = [linkedFiles objectsAtIndexes:indexes];
        else if (start > 0 || end < count - 1)
            linkedFiles = [linkedFiles subarrayWithRange:NSMakeRange(start, end + 1 - start)];
    }
    
    if (location) {
        if ([location isKindOfClass:[NSString class]] == NO && [location isKindOfClass:[NSURL class]] == NO) {
            [command setScriptErrorNumber:NSArgumentsWrongScriptError];
            [command setScriptErrorString:@"The 'to' argument should be a path or a file."];
            return nil;
        }
        if ([location isKindOfClass:[NSURL class]])
            location = [(NSURL *)location path];
        else if ([location hasPrefix:@"file://"])
            location = [[NSURL URLWithString:location] path];
        else if ([location hasPrefix:@"~"])
            location = [location stringByExpandingTildeInPath];
        else if ([location isAbsolutePath] == NO) // or should we use the papers folder?
            location = [[([doc basePath] ?: NSHomeDirectory()) stringByAppendingPathComponent:location] stringByStandardizingPath];
        NSArray *paperInfos = @[[NSDictionary dictionaryWithObjectsAndKeys:self, BDSKFilerPublicationKey, location, BDSKFilerNewPathKey, [linkedFiles firstObject], BDSKFilerFileKey, nil]];
        [[BDSKFiler sharedFiler] movePapers:paperInfos forField:field fromDocument:doc options:0 actionName:NSLocalizedString(@"AppleScript",@"Undo action name for AppleScript")];
        if (linkedFiles)
            return [linkedFiles valueForKey:@"URL"];
        else
            return [self localFileURLForField:field];
    } else if (linkedFiles) {
        [[BDSKFiler sharedFiler] autoFileLinkedFiles:linkedFiles fromDocument:doc check:check actionName:NSLocalizedString(@"AppleScript",@"Undo action name for AppleScript")];
        return [linkedFiles valueForKey:@"URL"];
    } else {
        [[BDSKFiler sharedFiler] autoFileItems:@[self] forField:field fromDocument:doc check:check actionName:NSLocalizedString(@"AppleScript",@"Undo action name for AppleScript")];
        return [self localFileURLForField:field];
    }
    
    return nil;
}

- (id)handleDownloadScriptCommand:(NSScriptCommand *)command {
    NSScriptObjectSpecifier *keySpec = [(BDSKPublicationCommand *)command keySpecifier];
    NSDictionary *params = [command evaluatedArguments];
    BOOL replace = [[params objectForKey:@"replace"] boolValue];
    BibDocument *doc = (BibDocument *)[self owner];
    NSString *field = nil;
    NSInteger start = 0, end = 0;
    NSMutableIndexSet *indexes = nil;
    NSArray *linkedURLs = nil;
    
    if ([doc isDocument] == NO) {
        [command setScriptErrorNumber:NSReceiversCantHandleCommandScriptError];
        [command setScriptErrorString:@"Cannot download for external items."];
        return nil;
    }
    
    if (keySpec == nil) {
        if ([[NSUserDefaults standardUserDefaults] boolForKey:BDSKUseLocalUrlAndUrlKey])
            field = BDSKUrlString;
        else
            field = BDSKRemoteURLString;
    } else if ([[keySpec key] isEqualToString:@"bibFields"]) {
        if ([keySpec isKindOfClass:[NSNameSpecifier class]] == NO) {
            [command setScriptErrorNumber:NSArgumentsWrongScriptError];
            [command setScriptErrorString:@"Invalid field specifier."];
            return nil;
        }
        field = [[(NSNameSpecifier *)keySpec name] fieldName];
        if ([field isRemoteURLField] == NO) {
            [command setScriptErrorNumber:NSArgumentsWrongScriptError];
            [command setScriptErrorString:@"Field must be a remote URL field."];
            return nil;
        }
    } else if ([[keySpec key] isEqualToString:@"linkedURLs"]) {
        field = BDSKRemoteURLString;
        // NSPropertySpecifier, NSIndexSpecifier, NSRangeSpecifier, NSMiddleSpecifier, NSWhoseSpecifier
        NSInteger i, count = -2;
        NSInteger *indices = [keySpec indicesOfObjectsByEvaluatingWithContainer:self count:&count];
        if (count < -1) {
            [command setScriptErrorNumber:NSArgumentsWrongScriptError];
            [command setScriptErrorString:@"Do not understand linked URL specifier."];
            return nil;
        }
        if (count == 0) {
            return nil;
        } else if (count == -1) {
            start = 0;
            end = -1;
        } else {
            end = start = indices[0];
            for (i = 1; i < count; i++) {
                if (indices[i] = end + 1) {
                    end++;
                } else {
                    // not a single range, use an index set, start/end only holds the first range
                    if (indexes == nil)
                        indexes = [NSMutableIndexSet indexSetWithIndexesInRange:NSMakeRange(start, end + 1 - start)];
                    [indexes addIndex:indices[i]];
                }
            }
        }
    } else {
        [command setScriptErrorNumber:NSArgumentsWrongScriptError];
        [command setScriptErrorString:@"Receiver should be a publication, field, or linked URL(s)."];
        [command setScriptErrorOffendingObjectDescriptor:[keySpec descriptor]];
        return nil;
    }
    
    if ([field isEqualToString:BDSKRemoteURLString]) {
        linkedURLs = [self remoteURLs];
        NSInteger count = [linkedURLs count];
        if (count == 0)
            return nil;
        if (start < 0)
            start += count;
        if (end < 0)
            end += count;
        if (start < 0 || end < 0 || start >= count || end >= count || end < start || (NSInteger)[indexes lastIndex] >= count) {
            [command setScriptErrorNumber:NSArgumentsWrongScriptError];
            [command setScriptErrorString:@"Invalid linked URL index."];
            return nil;
        }
        if (indexes)
            linkedURLs = [linkedURLs objectsAtIndexes:indexes];
        else if (start > 0 || end < count - 1)
            linkedURLs = [linkedURLs subarrayWithRange:NSMakeRange(start, end + 1 - start)];
        for (BDSKLinkedFile *linkedURL in linkedURLs)
            [self downloadLinkedFile:linkedURL  options:replace ? BDSKDownloadReplace : BDSKDownloadDefault];
    } else {
        if ([self remoteURLForField:field] == nil) {
            [command setScriptErrorNumber:NSArgumentsWrongScriptError];
            [command setScriptErrorString:@"Invalid remote URL field."];
            return nil;
        }
        [self downloadURLForField:field options:BDSKDownloadDefault];
    }
    
    return nil;
}

/*
 ssp: 2004-07-10
 Return attribute keys corresponding to the fields present in the current BibItem
 DOESNT SEEM TO WORK

- (NSArray *)attributeKeys {
	NSLog(@"BibItem attributeKeys");
	NSMutableArray * ar = [NSMutableArray arrayWithObjects:BibItemBasicObjects, nil];
	NSDictionary * f = [self fields];
	NSEnumerator * keyEnum = [f keyEnumerator];
	NSString * key;
	NSString * value;
	
	while ((key = [keyEnum nextObject])) {
		value = [f objectForKey:key];
		if (![value isEqualTo:@""]) {
			[ar addObject:key];
		}
	}
	return ar;
}
*/

/*
 ssp: 2004-07-10
 This catches all the keys that aren't implemented, i.e. those we advertise in -attributeKeys but which actually come from the fields record.
 Not sure about the exception stuff. 
 Apparently this is X.3 and up only.

- (id)valueForUndefinedKey:(NSString *)key {
	NSString * s = (NSString*) [self valueOfField:key];
	if (!s) {
		[NSException raise:NSUndefinedKeyException format:@""];
	}		
	return s;
}
*/

@end
