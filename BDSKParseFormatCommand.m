//
//  BDSKParseFormatCommand.m
//  Bibdesk
//
//  Created by Christiaan Hofman on 10/18/05.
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

#import "BDSKParseFormatCommand.h"
#import "BDSKFormatParser.h"
#import "BDSKField.h"
#import "BibItem.h"
#import "BDSKStringConstants.h"
#import "BDSKAppController.h"
#import "BDSKOwnerProtocol.h"
#import "BDSKTypeManager.h"
#import "BDSKPublicationsArray.h"
#import "NSString_BDSKExtensions.h"
#import "NSScriptCommand_BDSKExtensions.h"

@implementation BDSKParseFormatCommand

- (id)performDefaultImplementation {
	// the direct object is the format string
	NSString *formatString = [self directParameter];
	// the other parameters are either a field or a field name and a publication
	NSDictionary *params = [self evaluatedArguments];
    id spec = [[self arguments] objectForKey:@"for"];
	NSString *field = nil;
	BibItem *pub = nil;
    NSInteger i = 0;
    
	if (formatString == nil || [formatString isKindOfClass:[NSString class]] == NO) {
		[self setScriptErrorNumber:NSArgumentsWrongScriptError]; 
		return nil;
	}
	
    if ([spec isKindOfClass:[NSScriptObjectSpecifier class]]) {
        // preferred format, reference to the cite key, a field, or a linked file
        if ([spec isKindOfClass:[NSPropertySpecifier class]] && [[spec key] isEqualToString:@"scriptingCiteKey"]) {
            pub = [[spec containerSpecifier] objectsByEvaluatingSpecifier];
            field = BDSKCiteKeyString;
        } else if ([spec isKindOfClass:[NSNameSpecifier class]] && [[spec key] isEqualToString:@"bibFields"]) {
            pub = [[spec containerSpecifier] objectsByEvaluatingSpecifier];
            field = [[(NSNameSpecifier *)spec name] fieldName];
        } else if (([spec isKindOfClass:[NSIndexSpecifier class]] || [spec isKindOfClass:[NSMiddleSpecifier class]] || [spec isKindOfClass:[NSRelativeSpecifier class]] || [spec isKindOfClass:[NSRandomSpecifier class]]) && [[spec key] isEqualToString:@"linkedFiles"]) {
            pub = [[spec containerSpecifier] objectsByEvaluatingSpecifier];
            field = BDSKLocalFileString;
            NSInteger count = -1, *indices = [spec indicesOfObjectsByEvaluatingWithContainer:pub count:&count];
            if (count == 1)
                i = indices[0];
            else
                pub = nil;
        } else if ([spec isKindOfClass:[NSIndexSpecifier class]] && [[spec key] isEqualToString:@""] && [[[spec containerSpecifier] key] isEqualToString:@"linkedFiles"]) {
            // special case, indicesOfObjectsByEvaluatingWithContainer:count: fails for 'item' specifier
            pub = [[[spec containerSpecifier] containerSpecifier] objectsByEvaluatingSpecifier];
            field = BDSKLocalFileString;
            i = [(NSIndexSpecifier *)spec index];
            if (i < 0 && [pub isKindOfClass:[BibItem class]])
                i += [[pub localFiles] count];
        }
        if (pub == nil) {
            [self setScriptErrorNumber:NSArgumentsWrongScriptError];
            [self setScriptErrorString:@"The 'for' argument should be a field, linked file, or cite key specifier"];
            return nil;
        }
    } else {
        // deprecated format, a field name, or a file index, with the pub in 'from'
        BibItem *fromPub = [params objectForKey:@"from"];
        NSNumber *indexNumber = [params objectForKey:@"index"];
        pub = fromPub ?: [[self subjectSpecifier] objectsByEvaluatingSpecifier];
        field = [params objectForKey:@"for"] ?: BDSKLocalFileString;
        i = indexNumber ? [indexNumber integerValue] - 1 : 0;
    }
    
	if (pub == nil) {
		[self setScriptErrorNumber:NSRequiredArgumentsMissingScriptError];
        [self setScriptErrorString:@"Could not find publication"];
		return nil;
	}
    if ([pub isKindOfClass:[BibItem class]] == NO) {
        [self setScriptErrorNumber:NSArgumentsWrongScriptError];
        [self setScriptErrorString:@"Container or 'from' argument is not a publication"];
        return nil;
    }
    if ([field isKindOfClass:[NSString class]] == NO) {
        [self setScriptErrorNumber:NSArgumentsWrongScriptError];
        [self setScriptErrorString:@"Invalid 'for' argument"];
        return nil;
    }
    
    if ([field isEqualToString:BDSKCiteKeyString] == NO && [field isEqualToString:BDSKLocalFileString] == NO)
        field = [field fieldName];
    
	NSString *error = nil;
    
	if (NO == [BDSKFormatParser validateFormat:&formatString forField:field error:&error]) {
		[self setScriptErrorNumber:NSArgumentsWrongScriptError]; 
		[self setScriptErrorString:[NSString stringWithFormat:@"Invalid format string: %@", error]]; 
		return nil;
	}
    
    BOOL isFile = [field isEqualToString:BDSKLocalFileString];
    BOOL isFileField = [field isLocalFileField];
    BDSKLinkedFile *file = nil;
    BOOL check = [[params objectForKey:@"check"] boolValue];
    
    if (isFile) {
        NSArray *files = [pub localFiles];
        if (i < 0 || i >= (NSInteger)[files count]) {
            [self setScriptErrorNumber:NSArgumentsWrongScriptError];
            [self setScriptErrorString:@"Invalid local file index."];
            return nil;
        }
        file = [files objectAtIndex:i];
    }
    
    if (check) {
        NSArray *requiredFields = [BDSKFormatParser requiredFieldsForFormat:formatString];
        
        if ((isFileField || isFile) &&
            ([NSString isEmptyString:[[NSUserDefaults standardUserDefaults] stringForKey:BDSKPapersFolderPathKey]] && 
             [NSString isEmptyString:[[[[pub owner] fileURL] path] stringByDeletingLastPathComponent]]))
            return nil;

        for (NSString *fieldName in requiredFields) {
            if ([fieldName isEqualToString:BDSKCiteKeyString]) {
                if([pub hasEmptyOrDefaultCiteKey])
                    return nil;
            } else if ([fieldName isEqualToString:BDSKLocalFileString]) {
                if ((isFile && [file URL] == nil) || [pub localFileURLForField:field] == nil)
                    return nil;
            } else if ([fieldName isEqualToString:@"Document Filename"]) {
                if ([NSString isEmptyString:[[[pub owner] fileURL] path]])
                    return nil;
            } else if ([fieldName hasPrefix:@"Document: "]) {
                if ([NSString isEmptyString:[[pub owner] documentInfoForKey:[fieldName substringFromIndex:10]]])
                    return nil;
            } else if ([fieldName isEqualToString:BDSKAuthorEditorString]) {
                if ([NSString isEmptyString:[pub valueOfField:BDSKAuthorString]] && 
                    [NSString isEmptyString:[pub valueOfField:BDSKEditorString]])
                    return nil;
            } else {
                if ([NSString isEmptyString:[pub valueOfField:fieldName]]) 
                    return nil;
            }
        }
    }
    
    if (isFile)
        return [BDSKFormatParser parseFormat:formatString forLinkedFile:file ofItem:pub];
    
	return [BDSKFormatParser parseFormat:formatString forField:field ofItem:pub];
}

@end
