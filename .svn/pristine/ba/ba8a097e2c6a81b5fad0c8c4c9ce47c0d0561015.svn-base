//
//  BDSKTemplateObjectProxy.m
//  Bibdesk
//
//  Created by Christiaan Hofman on 10/10/06.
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

#import "BDSKTemplateObjectProxy.h"
#import "BDSKTemplateParser.h"
#import "BDSKTemplate.h"
#import "BibItem.h"
#import "NSTask_BDSKExtensions.h"
#import "BDSKTask.h"


@implementation BDSKTemplateObjectProxy

@dynamic publications, publicationsUsingTemplate, currentDate;

+ (NSString *)stringByParsingTemplate:(BDSKTemplate *)template withObject:(id)anObject publications:(NSArray *)items {
    return [self stringByParsingTemplate:template withObject:anObject publications:items publicationsContext:nil];
}

+ (NSString *)stringByParsingTemplate:(BDSKTemplate *)template withObject:(id)anObject publications:(NSArray *)items publicationsContext:(NSArray *)itemsContext {
    NSString *string = [template mainPageString];
    NSString *scriptPath = [template scriptPath];
    BDSKTemplateObjectProxy *objectProxy = [[self alloc] initWithObject:anObject publications:items publicationsContext:itemsContext template:template];
    string = [BDSKTemplateParser stringByParsingTemplateString:string usingObject:objectProxy];
    if(scriptPath)
        string = [BDSKTask outputStringFromTaskWithLaunchPath:scriptPath arguments:nil inputString:string];
    return string;
}

+ (NSAttributedString *)attributedStringByParsingTemplate:(BDSKTemplate *)template withObject:(id)anObject publications:(NSArray *)items documentAttributes:(NSDictionary **)docAttributes {
    return [self attributedStringByParsingTemplate:template withObject:anObject publications:items publicationsContext:nil documentAttributes:docAttributes];
}

+ (NSAttributedString *)attributedStringByParsingTemplate:(BDSKTemplate *)template withObject:(id)anObject publications:(NSArray *)items publicationsContext:(NSArray *)itemsContext documentAttributes:(NSDictionary **)docAttributes {
    NSAttributedString *attrString = nil;
    NSString *scriptPath = [template scriptPath];
    if(scriptPath == nil){
        BDSKTemplateObjectProxy *objectProxy = [[self alloc] initWithObject:anObject publications:items publicationsContext:itemsContext template:template];
        attrString = [template mainPageAttributedStringWithDocumentAttributes:docAttributes];
        attrString = [BDSKTemplateParser attributedStringByParsingTemplateAttributedString:attrString usingObject:objectProxy];
    }else{
        NSData *data = [self dataByParsingTemplate:template withObject:anObject publications:items publicationsContext:itemsContext];
        NSDictionary *options = @{NSDocumentTypeDocumentOption:[template documentType]};
        attrString = [[NSAttributedString alloc] initWithData:data options:options documentAttributes:NULL error:NULL];
    }
    return attrString;
}

+ (NSData *)dataByParsingTemplate:(BDSKTemplate *)template withObject:(id)anObject publications:(NSArray *)items {
    return [self dataByParsingTemplate:template withObject:anObject publications:items publicationsContext:nil];
}

+ (NSData *)dataByParsingTemplate:(BDSKTemplate *)template withObject:(id)anObject publications:(NSArray *)items publicationsContext:(NSArray *)itemsContext {
    NSString *string = [template mainPageString];
    NSString *scriptPath = [template scriptPath];
    BDSKTemplateObjectProxy *objectProxy = [[self alloc] initWithObject:anObject publications:items publicationsContext:itemsContext template:template];
    string = [BDSKTemplateParser stringByParsingTemplateString:string usingObject:objectProxy];
    return [BDSKTask outputDataFromTaskWithLaunchPath:scriptPath arguments:nil inputString:string];
}

- (instancetype)initWithObject:(id)anObject publications:(NSArray *)items publicationsContext:(NSArray *)itemsContext template:(BDSKTemplate *)aTemplate {
    self = [super init];
    if (self) {
        object = anObject;
        publications = [items copy];
        publicationsContext = [itemsContext copy];
        template = aTemplate;
    }
    return self;
}

- (id)valueForUndefinedKey:(NSString *)key { return [object valueForKey:key]; }

- (NSArray *)publications {
    if (publicationsContext) {
        [publications setValue:@0 forKey:@"itemIndex"];
        [publicationsContext enumerateObjectsUsingBlock:^(BibItem *pub, NSUInteger i, BOOL *stop){
            [pub setItemIndex:i + 1];
        }];
    } else {
        [publications enumerateObjectsUsingBlock:^(BibItem *pub, NSUInteger i, BOOL *stop){
            [pub setItemIndex:i + 1];
        }];
    }
    
    [publications makeObjectsPerformSelector:@selector(prepareForTemplateParsing)];
    
    return publications;
}

- (id)publicationsUsingTemplate{
    BDSKPRECONDITION(nil != template);
    BDSKTemplateFormat format = [template templateFormat];
    id returnString = nil;
    NSMutableDictionary *parsedTemplates = [NSMutableDictionary dictionary];
    NSInteger currentIndex = 0;
    
    if (format & BDSKTemplateFormatPlainText) {
        
        returnString = [NSMutableString stringWithString:@""];        
        for (BibItem *pub in [self publications]){
            @autoreleasepool {
                NSArray *parsedTemplate = [parsedTemplates objectForKey:[pub pubType]];
                if (parsedTemplate == nil) {
                    if ([template templateURLForType:[pub pubType]]) {
                        parsedTemplate = [BDSKTemplateParser arrayByParsingTemplateString:[template stringForType:[pub pubType]] isSubtemplate:NO];
                    } else {
                        parsedTemplate = [parsedTemplates objectForKey:BDSKTemplateRoleDefaultItem];
                        if (parsedTemplate == nil) {
                            parsedTemplate = [BDSKTemplateParser arrayByParsingTemplateString:[template stringForType:BDSKTemplateRoleDefaultItem] isSubtemplate:NO];
                            BDSKPRECONDITION(nil != parsedTemplate);
                            [parsedTemplates setObject:parsedTemplate forKey:BDSKTemplateRoleDefaultItem];
                        }
                    }
                    BDSKPRECONDITION(nil != parsedTemplate);
                    if (parsedTemplate)
                        [parsedTemplates setObject:parsedTemplate forKey:[pub pubType]];
                }
                [pub prepareForTemplateParsing];
                [returnString appendString:[BDSKTemplateParser stringFromTemplateArray:parsedTemplate usingObject:pub atIndex:++currentIndex]];
                [pub cleanupAfterTemplateParsing];
            }
        }
        
    } else if (format & BDSKTemplateFormatRichText) {
        
        returnString = [[NSMutableAttributedString alloc] init];
        for (BibItem *pub in [self publications]){
            @autoreleasepool {
                NSArray *parsedTemplate = [parsedTemplates objectForKey:[pub pubType]];
                if (parsedTemplate == nil) {
                    if ([template templateURLForType:[pub pubType]]) {
                        parsedTemplate = [BDSKTemplateParser arrayByParsingTemplateAttributedString:[template attributedStringForType:[pub pubType]] isSubtemplate:NO];
                    } else {
                        parsedTemplate = [parsedTemplates objectForKey:BDSKTemplateRoleDefaultItem];
                        if (parsedTemplate == nil) {
                            parsedTemplate = [BDSKTemplateParser arrayByParsingTemplateAttributedString:[template attributedStringForType:BDSKTemplateRoleDefaultItem] isSubtemplate:NO];
                            [parsedTemplates setObject:parsedTemplate forKey:BDSKTemplateRoleDefaultItem];
                        }
                    }
                    [parsedTemplates setObject:parsedTemplate forKey:[pub pubType]];
                }
                [pub prepareForTemplateParsing];
                [returnString appendAttributedString:[BDSKTemplateParser attributedStringFromTemplateArray:parsedTemplate usingObject:pub atIndex:++currentIndex]];
                [pub cleanupAfterTemplateParsing];
            }
        }
    }
    
    return returnString;
}

// legacy method, as it may appear as a key in older templates
- (id)publicationsAsHTML{ return [self publicationsUsingTemplate]; }

- (NSDate *)currentDate{ return [NSDate date]; }

@end
