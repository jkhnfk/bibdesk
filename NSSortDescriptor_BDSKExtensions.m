//
//  BDSKTableSortDescriptor.m
//  Bibdesk
//
//  Created by Christiaan Hofman on 12/11/05.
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

#import "NSSortDescriptor_BDSKExtensions.h"
#import "BDSKTypeManager.h"
#import "BDSKStringConstants.h"
#import "NSColor_BDSKExtensions.h"
#import "BibAuthor.h"
#import "NSString_BDSKExtensions.h"
#import "NSURL_BDSKExtensions.h"


@implementation NSSortDescriptor (BDSKExtensions)

+ (NSSortDescriptor *)tableSortDescriptorForIdentifier:(NSString *)tcID ascending:(BOOL)ascend{

    NSParameterAssert([NSString isEmptyString:tcID] == NO);
    
    NSSortDescriptor *sortDescriptor = nil;
    
	if([tcID isEqualToString:BDSKCiteKeyString]){
		sortDescriptor = [[self alloc] initWithKey:@"citeKey" ascending:ascend selector:@selector(localizedCaseInsensitiveNumericCompare:)];
        
	}else if([tcID isEqualToString:BDSKTitleString]){
		
		sortDescriptor = [[self alloc] initWithKey:@"sortingTitle" ascending:ascend selector:@selector(localizedCaseInsensitiveNumericCompare:)];
		
	}else if([tcID isEqualToString:BDSKContainerString]){
		
        sortDescriptor = [[self alloc] initWithKey:@"sortingContainer" ascending:ascend selector:@selector(localizedCaseInsensitiveNumericCompare:)];
        
	}else if([tcID isEqualToString:BDSKPubDateString]){
		
		sortDescriptor = [[self alloc] initWithKey:@"date" ascending:ascend selector:@selector(compare:)];		
        
	}else if([tcID isEqualToString:BDSKDateAddedString]){
		
        sortDescriptor = [[self alloc] initWithKey:@"dateAdded" ascending:ascend selector:@selector(compare:)];
        
	}else if([tcID isEqualToString:BDSKDateModifiedString]){
		
        sortDescriptor = [[self alloc] initWithKey:@"dateModified" ascending:ascend selector:@selector(compare:)];
        
	}else if([tcID isEqualToString:BDSKAuthorString]){
        
        sortDescriptor = [[self alloc] initWithKey:@"pubAuthors" ascending:ascend selector:@selector(sortCompareToAuthorArray:)];
        
	}else if([tcID isEqualToString:BDSKFirstAuthorString]){
        
        sortDescriptor = [[self alloc] initWithKey:@"firstAuthor" ascending:ascend selector:@selector(sortCompare:)];
        
	}else if([tcID isEqualToString:BDSKSecondAuthorString]){
		
        sortDescriptor = [[self alloc] initWithKey:@"secondAuthor" ascending:ascend selector:@selector(sortCompare:)];
		
	}else if([tcID isEqualToString:BDSKThirdAuthorString]){
		
        sortDescriptor = [[self alloc] initWithKey:@"thirdAuthor" ascending:ascend selector:@selector(sortCompare:)];
        
	}else if([tcID isEqualToString:BDSKLastAuthorString]){
		
        sortDescriptor = [[self alloc] initWithKey:@"lastAuthor" ascending:ascend selector:@selector(sortCompare:)];
        
	}else if([tcID isEqualToString:BDSKAuthorEditorString]){
        
        sortDescriptor = [[self alloc] initWithKey:@"pubAuthorsOrEditors" ascending:ascend selector:@selector(sortCompareToAuthorArray:)];
        
	}else if([tcID isEqualToString:BDSKFirstAuthorEditorString]){
        
        sortDescriptor = [[self alloc] initWithKey:@"firstAuthorOrEditor" ascending:ascend selector:@selector(sortCompare:)];
        
	}else if([tcID isEqualToString:BDSKSecondAuthorEditorString]){
		
        sortDescriptor = [[self alloc] initWithKey:@"secondAuthorOrEditor" ascending:ascend selector:@selector(sortCompare:)];
		
	}else if([tcID isEqualToString:BDSKThirdAuthorEditorString]){
		
        sortDescriptor = [[self alloc] initWithKey:@"thirdAuthorOrEditor" ascending:ascend selector:@selector(sortCompare:)];
        
	}else if([tcID isEqualToString:BDSKLastAuthorEditorString]){
		
        sortDescriptor = [[self alloc] initWithKey:@"lastAuthorOrEditor" ascending:ascend selector:@selector(sortCompare:)];
        
	}else if([tcID isEqualToString:BDSKEditorString]){
		
        sortDescriptor = [[self alloc] initWithKey:@"pubEditors" ascending:ascend selector:@selector(sortCompareToAuthorArray:)];

	}else if([tcID isEqualToString:BDSKPubTypeString]){

        sortDescriptor = [[self alloc] initWithKey:@"pubType" ascending:ascend selector:@selector(caseInsensitiveCompare:)];
        
    }else if([tcID isEqualToString:BDSKItemNumberString] || [tcID isEqualToString:BDSKImportOrderString]){
        
        sortDescriptor = [[self alloc] initWithKey:@"fileOrder" ascending:ascend selector:@selector(compare:)];		
        
    }else if([tcID isEqualToString:BDSKBooktitleString]){
        
        sortDescriptor = [[self alloc] initWithKey:@"sortingBooktitle" ascending:ascend selector:@selector(localizedCaseInsensitiveNumericCompare:)];
        
    }else if([tcID isBooleanField] || [tcID isTriStateField]){
        
        sortDescriptor = [[self alloc] initWithKey:tcID ascending:ascend selector:@selector(triStateCompare:)];
        
    }else if([tcID isRatingField] || [tcID isEqualToString:BDSKRelevanceString] || [tcID isNumericField]){
        
        sortDescriptor = [[self alloc] initWithKey:tcID ascending:ascend selector:@selector(numericCompare:)];
        
    }else if([tcID isRemoteURLField] || [tcID isLocalFileField]){
        
        // compare UTI for file fields or scheme and extension for remote URL fields so the subsort is more useful
        sortDescriptor = [[self alloc] initWithKey:[@"URLFields." stringByAppendingString:tcID] ascending:ascend selector:@selector(caseInsensitiveCompare:)];
        
    }else if([tcID isPersonField]){
        
        sortDescriptor = [[self alloc] initWithKey:[@"personFields." stringByAppendingString:tcID] ascending:ascend selector:@selector(sortCompareToAuthorArray:)];
        
    }else if([tcID isEqualToString:BDSKLocalFileString]){
        
        sortDescriptor = [[self alloc] initWithKey:@"countOfLocalFilesAsNumber" ascending:ascend selector:@selector(compare:)];
        
    }else if([tcID isEqualToString:BDSKRemoteURLString]){
        
        sortDescriptor = [[self alloc] initWithKey:@"countOfRemoteURLsAsNumber" ascending:ascend selector:@selector(compare:)];
        
    }else if([tcID isEqualToString:BDSKColorString] || [tcID isEqualToString:BDSKColorLabelString]){
        
        sortDescriptor = [[self alloc] initWithKey:@"color" ascending:ascend selector:@selector(colorCompare:)];
        
    }else {
        
        // this assumes that all other columns must be NSString objects
        sortDescriptor = [[self alloc] initWithKey:tcID ascending:ascend selector:@selector(localizedCaseInsensitiveNumericCompare:)];
        
	}
 
    BDSKASSERT(sortDescriptor);
    return sortDescriptor;
}

@end
