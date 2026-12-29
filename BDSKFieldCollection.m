//
//  BDSKFieldCollection.m
//  Bibdesk
//
//  Created by Christiaan Hofman on 11/8/10.
/*
 This software is Copyright (c) 2010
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

#import "BDSKFieldCollection.h"
#import "BibItem.h"
#import "BDSKField.h"
#import "BDSKTypeManager.h"
#import "BDSKConverter.h"
#import "NSString_BDSKExtensions.h"
#import "NSArray_BDSKExtensions.h"


@implementation BDSKFieldCollection 

- (instancetype)initWithItem:(BibItem *)anItem{
    self = [super init];
    if (self) {
        item = anItem;
        usedFields = [[NSMutableSet alloc] init];
        type = BDSKStringFieldCollection;
    }
    return self;
}

- (id)valueForUndefinedKey:(NSString *)key{
    id value = nil;
    key = [key fieldName];
    if (key) {
        [usedFields addObject:key];
        if (type == BDSKPersonFieldCollection) {
            value = (id)[item peopleArrayForField:key];
        } else if (type == BDSKURLFieldCollection) {
            value = (id)[item URLForField:key];
        } else if (type == BDSKGroupFieldCollection) {
            value = (id)[item groupArrayForField:key];
        } else if (type == BDSKURLTypeFieldCollection) {
            value = (id)[item URLForField:key];
            if ([value isFileURL])
                value = [[NSWorkspace sharedWorkspace] typeOfFile:[value path] error:NULL];
            else if (value)
                value = [NSString stringWithFormat:@"%@ %@", [value scheme], [value pathExtension] ?: @""];
            else if ([NSString isEmptyString:[item stringValueOfField:key]] == NO)
                value = @"";
        } else {
            value = (id)[item stringValueOfField:key];
            if ([key isURLField] == NO && [key isBooleanField] == NO && [key isTriStateField] == NO && [key isRatingField] == NO && [key isCitationField] == NO)
                value = (id)[value stringByDeTeXifyingString];
        }
    }
    return value;
}

- (void)setType:(BDSKFieldCollectionType)aType{
    type = aType;
}

- (BOOL)isUsedField:(NSString *)name{
    return [usedFields containsObject:[name fieldName]];
}

- (BOOL)isEmptyField:(NSString *)name{
    return [NSString isEmptyString:[item stringValueOfField:name]];
}

- (BDSKField *)fieldForName:(NSString *)name{
    name = [name fieldName];
    [usedFields addObject:name];
    return [[BDSKField alloc] initWithName:name bibItem:item];
}

- (BDSKFieldArray *)fieldsWithNames:(NSArray *)names{
    return [[BDSKFieldArray alloc] initWithFieldCollection:self fieldNames:names];
}

@end

#pragma mark -

@implementation BDSKFieldArray

- (instancetype)initWithFieldCollection:(BDSKFieldCollection *)collection fieldNames:(NSArray *)array{
    self = [super init];
    if (self) {
        fieldCollection = collection;
        fieldNames = [[NSMutableArray alloc] initWithCapacity:[array count]];
        fields = nil;
        for (NSString *name in array)
            if ([fieldCollection isUsedField:name] == NO)
                [fieldNames addObject:name];
    }
    return self;
}

- (NSUInteger)count{
    return [fieldNames count];
}

- (id)objectAtIndex:(NSUInteger)idx{
    return [fieldCollection fieldForName:[fieldNames objectAtIndex:idx]];
}

- (NSUInteger)countByEnumeratingWithState:(NSFastEnumerationState *)state objects:(id __unsafe_unretained *)stackbuf count:(NSUInteger)len {
    if (state->state == 0) {
        fields = [[NSMutableArray alloc] initWithCapacity:[fieldNames count]];
        for (NSString *name in fieldNames)
            [fields addObject:[fieldCollection fieldForName:name]];
    }
    return [fields countByEnumeratingWithState:state objects:stackbuf count:len];
}

- (id)nonEmpty{
    NSUInteger i = [fieldNames count];
    while (i--) 
        if ([fieldCollection isEmptyField:[fieldNames objectAtIndex:i]])
            [fieldNames removeObjectAtIndex:i];
    return self;
}

@end
