//
//  BDSKMacroResolver.m
//  Bibdesk
//
//  Created by Christiaan Hofman on 3/20/06.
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

#import "BDSKMacroResolver.h"
#import "BDSKStringConstants.h"
#import "BDSKComplexString.h"
#import "BDSKStringNode.h"
#import "BDSKConverter.h"
#import "BDSKBibTeXParser.h"
#import "BDSKOwnerProtocol.h"
#import "BibDocument.h"
#import "NSError_BDSKExtensions.h"
#import "NSString_BDSKExtensions.h"
#import "NSPointerFunctions_BDSKExtensions.h"

NSString * const BDSKMacroResolverTypeKey = @"type";
NSString * const BDSKMacroResolverMacroKey = @"macro";
NSString * const BDSKMacroResolverOldMacroKey = @"oldMacro";
NSString * const BDSKMacroResolverNewMacroKey = @"newMacro";

NSString * const BDSKMacroResolverAddType = @"add";
NSString * const BDSKMacroResolverRemoveType = @"remove";
NSString * const BDSKMacroResolverChangeType = @"change";
NSString * const BDSKMacroResolverRenameType = @"rename";
NSString * const BDSKMacroResolverSetType = @"set";

static char BDSKMacroResolverDefaultsObservationContext;

@interface BDSKGlobalMacroResolver : BDSKMacroResolver {
    NSMapTable *standardMacroDefinitions;
    NSMapTable *fileMacroDefinitions;
}

@property (nonatomic, readonly) NSMapTable *fileMacroDefinitions;
- (void)loadMacrosFromFiles;
- (void)synchronize;

@end


@interface BDSKMacroResolver ()
- (void)loadMacroDefinitions;
- (void)synchronize;
- (void)addMacro:(NSString *)macro toArray:(NSMutableArray *)array;
@end


@implementation BDSKMacroResolver

@synthesize owner, modification;
@dynamic undoManager, bibTeXString, macroDefinitions, allMacroDefinitions;

static BDSKGlobalMacroResolver *defaultMacroResolver = nil; 

+ (BDSKMacroResolver *)defaultMacroResolver{
    if(defaultMacroResolver == nil)
        defaultMacroResolver = [[BDSKGlobalMacroResolver alloc] init];
    return defaultMacroResolver;
}

- (instancetype)init{
    self = [self initWithOwner:nil];
    return self;
}

- (instancetype)initWithOwner:(id<BDSKOwner>)anOwner{
    self = [super init];
    if (self) {
        macroDefinitions = nil;
        owner = anOwner;
        modification = 0;
    }
    return self;
}

- (NSUndoManager *)undoManager{
    return [owner undoManager];
}

- (NSString *)bibTeXString{
    if (macroDefinitions == nil)
        return @"";
    
    // bibtex requires that macros whose definitions contain macros are ordered in the document after the macros on which they depend
    NSMutableArray *orderedMacros = [NSMutableArray array];
    NSMutableArray *sortedMacros = [NSMutableArray array];
    
    for (NSString *macro in macroDefinitions)
        [sortedMacros addObject:macro];
    [sortedMacros sortUsingSelector:@selector(compare:)];
    for (NSString *macro in sortedMacros)
        [self addMacro:macro toArray:orderedMacros];
    
    BOOL shouldTeXify = [[NSUserDefaults standardUserDefaults] boolForKey:BDSKShouldTeXifyWhenSavingAndCopyingKey];
	NSMutableString *macroString = [NSMutableString string];
    NSString *value;
    
    for (NSString *macro in orderedMacros) {
		value = [macroDefinitions objectForKey:macro];
		if (shouldTeXify)
            value = [value stringByTeXifyingString];
        [macroString appendStrings:@"\n@string{", macro, @" = ", [value stringAsBibTeXString], @"}\n", nil];
    }
	return macroString;
}

- (BOOL)string:(NSString *)string dependsOnMacro:(NSString *)macro {
    return [self string:string dependsOnMacro:macro inMacroDefinitions:nil];
}

- (BOOL)string:(NSString *)string dependsOnMacro:(NSString *)macro inMacroDefinitions:(NSMapTable *)dictionary {
    if ([string isComplex] == NO) 
        return NO;
    
    //BDSKASSERT([[string macroResolver] isEqual:self]);
    
    for (BDSKStringNode *node in [string nodes]) {
        if([node type] != BDSKStringNodeMacro)
            continue;
        
        NSString *aMacro = [node value];
        
        if ([aMacro isCaseInsensitiveEqual:macro])
            return YES;
        
        NSString *aString = dictionary ? [dictionary objectForKey:aMacro] : [self valueOfMacro:aMacro];
        
        if ([self string:aString dependsOnMacro:macro inMacroDefinitions:dictionary])
            return YES;
    }
    return NO;
}

#pragma mark Macros management

// used for autocompletion; returns global macro definitions + local (document) definitions
- (NSMapTable *)allMacroDefinitions {
    NSMapTable *allDefs = [[BDSKMacroResolver defaultMacroResolver] allMacroDefinitions];
    NSMapTable *table = [self macroDefinitions];
    for (NSString *macro in table)
        [allDefs setObject:[table objectForKey:macro] forKey:macro];
    return allDefs;
}

- (NSMapTable *)macroDefinitions {
    if (macroDefinitions == nil)
        [self loadMacroDefinitions];
    return macroDefinitions;
}

- (void)setMacroDefinitions:(NSMapTable *)newMacroDefinitions {
    if (macroDefinitions == nil)
        [self loadMacroDefinitions];
    if (newMacroDefinitions == nil) {
        [macroDefinitions removeAllObjects];
    } else if (newMacroDefinitions != macroDefinitions) {
        macroDefinitions = [newMacroDefinitions copy];
    }
    
    modification++;

    NSDictionary *userInfo = @{BDSKMacroResolverTypeKey:BDSKMacroResolverSetType};
    [[NSNotificationCenter defaultCenter] postNotificationName:BDSKMacroDefinitionChangedNotification 
                                                        object:self
                                                      userInfo:userInfo];    
}

- (void)changeMacro:(NSString *)oldMacro to:(NSString *)newMacro{
    if (macroDefinitions == nil)
        [self loadMacroDefinitions];
    if([macroDefinitions objectForKey:oldMacro] == nil)
        [NSException raise:NSInvalidArgumentException
                    format:@"tried to change the value of a macro key that doesn't exist"];
    [[[self undoManager] prepareWithInvocationTarget:self]
        changeMacro:newMacro to:oldMacro];
    
    // retain in case these go away with removeObjectForKey:
    NSString *val = [macroDefinitions objectForKey:oldMacro];
    NSDictionary *userInfo = [NSDictionary dictionaryWithObjectsAndKeys:BDSKMacroResolverRenameType, BDSKMacroResolverTypeKey, oldMacro, BDSKMacroResolverOldMacroKey, newMacro,BDSKMacroResolverNewMacroKey, nil];
    
    [macroDefinitions removeObjectForKey:oldMacro];
    [macroDefinitions setObject:val forKey:newMacro];
    
    modification++;
    [self synchronize];
    
    [[NSNotificationCenter defaultCenter] postNotificationName:BDSKMacroDefinitionChangedNotification
                                                        object:self
                                                      userInfo:userInfo];    
}

- (void)setMacro:(NSString *)macro toValue:(NSString *)value {
    if (macroDefinitions == nil)
        [self loadMacroDefinitions];
    NSString *oldDef = [macroDefinitions objectForKey:macro];
    [[[self undoManager] prepareWithInvocationTarget:self]
            setMacro:macro toValue:oldDef];
    NSString *type;
    if (value == nil) {
        if (oldDef == nil)
            return;
        type = BDSKMacroResolverRemoveType;
    } else if (oldDef == nil) {
        type = BDSKMacroResolverAddType;
    } else {
        type = BDSKMacroResolverChangeType;
    }
    if (value)
        [macroDefinitions setObject:value forKey:macro];
    else
        [macroDefinitions removeObjectForKey:macro];
	
    modification++;
    [self synchronize];

    NSDictionary *userInfo = @{BDSKMacroResolverTypeKey:type, BDSKMacroResolverMacroKey:macro};
    [[NSNotificationCenter defaultCenter] postNotificationName:BDSKMacroDefinitionChangedNotification 
                                                        object:self
                                                      userInfo:userInfo];    
}

- (NSString *)valueOfMacro:(NSString *)macro{
    return [[self macroDefinitions] objectForKey:macro];
}

#pragma mark Private

- (void)loadMacroDefinitions{
    // Note we treat upper and lowercase values the same, 
    // because that's how btparse gives the string constants to us.
    // It is not quite correct because bibtex does discriminate,
    // but this is the best we can do.  The OFCreateCaseInsensitiveKeyMutableDictionary()
    // is used to create a dictionary with case-insensitive keys.
    macroDefinitions = [[NSMapTable alloc] initWithKeyPointerFunctions:[NSPointerFunctions caseInsensitiveStringPointerFunctions] valuePointerFunctions:[NSPointerFunctions strongObjectPointerFunctions] capacity:0];
    modification++;
}

- (void)synchronize{}

- (void)addMacro:(NSString *)macro toArray:(NSMutableArray *)array{
    if([array containsObject:macro])
        return;
    NSString *value = [macroDefinitions objectForKey:macro];
    
    // if the definition is complex, we first have to add the macros that appear there
    if ([value isComplex]) {
        for (BDSKStringNode *node in [value nodes]) {
            if ([node type] == BDSKStringNodeMacro)
                [self addMacro:[node value] toArray:array];
        }
    }
    [array addObject:macro];
}

@end


@implementation BDSKGlobalMacroResolver

@dynamic fileMacroDefinitions;

- (instancetype)initWithOwner:(id<BDSKOwner>)anOwner{
    self = [super initWithOwner:nil];
    if (self) {
        // store system-defined macros for the months.
        NSDateFormatter *formatter = [[NSDateFormatter alloc] init];
        [formatter setLocale:[NSLocale localeWithLocaleIdentifier:@"en_US_POSIX"]];
        if ([[[formatter calendar] calendarIdentifier] isEqualToString:NSCalendarIdentifierGregorian] == NO)
            [formatter setCalendar:[NSCalendar calendarWithIdentifier:NSCalendarIdentifierGregorian]];
        NSString *shortMonthNames[12] = {@"jan", @"feb", @"mar", @"apr", @"may", @"jun", @"jul", @"aug", @"sep", @"oct", @"nov", @"dec"};
        NSArray *monthNames = [formatter standaloneMonthSymbols];
        standardMacroDefinitions = [[NSMapTable alloc] initWithKeyPointerFunctions:[NSPointerFunctions caseInsensitiveStringPointerFunctions] valuePointerFunctions:[NSPointerFunctions strongObjectPointerFunctions] capacity:0];
        NSUInteger i;
        for (i = 0; i < 12; i++)
            [standardMacroDefinitions setObject:[monthNames objectAtIndex:i] forKey:shortMonthNames[i]];
        // these need to be loaded lazily, because loading them can use ourselves, but we aren't yet initialized
        fileMacroDefinitions = nil; 
		
        
        [[NSUserDefaults standardUserDefaults] addObserver:self
            forKeyPath:BDSKGlobalMacroFilesKey
               options:0
               context:&BDSKMacroResolverDefaultsObservationContext];
    }
    return self;
}

- (void)dealloc {
    [[NSUserDefaults standardUserDefaults] removeObserver:self forKeyPath:BDSKGlobalMacroFilesKey context:&BDSKMacroResolverDefaultsObservationContext];
}

- (void)loadMacroDefinitions{
    NSUserDefaults*sud = [NSUserDefaults standardUserDefaults];
    
    macroDefinitions = [[NSMapTable alloc] initWithKeyPointerFunctions:[NSPointerFunctions caseInsensitiveStringPointerFunctions] valuePointerFunctions:[NSPointerFunctions strongObjectPointerFunctions] capacity:0];;
    
    NSDictionary *macros = [sud dictionaryForKey:BDSKGlobalMacroDefinitionsKey];
    NSString *value;
    NSError *error = nil;
    
    for (NSString *key in macros) {
        // we don't check for circular macros, there shouldn't be any. Or do we want to be paranoid?
        if ((value = [[NSString alloc] initWithBibTeXString:[macros objectForKey:key] macroResolver:self error:&error])) {
            [macroDefinitions setObject:value forKey:key];
        } else {
            NSLog(@"Ignoring invalid complex macro: %@", [error localizedDescription]);
        }
    }
    modification++;
}

- (void)loadMacrosFromFiles{
    NSUserDefaults*sud = [NSUserDefaults standardUserDefaults];
    
    fileMacroDefinitions = [[NSMapTable alloc] initWithKeyPointerFunctions:[NSPointerFunctions caseInsensitiveStringPointerFunctions] valuePointerFunctions:[NSPointerFunctions strongObjectPointerFunctions] capacity:0];
    
    for (NSString *file in [sud stringArrayForKey:BDSKGlobalMacroFilesKey]) {
        NSString *fileContent = [NSString stringWithContentsOfURL:[NSURL fileURLWithPath:file isDirectory:NO] guessedEncoding:0];
        NSDictionary *macroDefs = nil;
        if (fileContent == nil) continue;
        if ([[file pathExtension] isCaseInsensitiveEqual:@"bib"])
            macroDefs = [BDSKBibTeXParser macrosFromBibTeXString:fileContent macroResolver:nil];
        else if ([[file pathExtension] isCaseInsensitiveEqual:@"bst"])
            macroDefs = [BDSKBibTeXParser macrosFromBibTeXStyle:fileContent macroResolver:nil];
        else continue;
        if (macroDefs != nil) {
            NSString *value;
            
            for (NSString *macro in macroDefs) {
                value = [macroDefs objectForKey:macro];
                if([self string:value dependsOnMacro:macro])
                    NSLog(@"Macro from file %@ leads to circular definition, ignored: %@ = %@", file, macro, [value stringAsBibTeXString]);
                else
                    [fileMacroDefinitions setObject:value forKey:macro];
            }
        }
    }
    modification++;
}

- (void)synchronize{
    NSMutableDictionary *macros = [[NSMutableDictionary alloc] initWithCapacity:[[self macroDefinitions] count]];
    for (NSString *macro in [self macroDefinitions])
        [macros setObject:[[[self macroDefinitions] objectForKey:macro] stringAsBibTeXString] forKey:macro];
    [[NSUserDefaults standardUserDefaults] setObject:macros forKey:BDSKGlobalMacroDefinitionsKey];
}

- (NSMapTable *)allMacroDefinitions {
    NSMapTable *allDefs = [standardMacroDefinitions copy];
    NSMapTable *table = [self fileMacroDefinitions];
    for (NSString *macro in table)
        [allDefs setObject:[table objectForKey:macro] forKey:macro];
    table = [self macroDefinitions];
    for (NSString *macro in table)
        [allDefs setObject:[table objectForKey:macro] forKey:macro];
    return allDefs;
}

- (NSMapTable *)fileMacroDefinitions{
    if (fileMacroDefinitions == nil)
        [self loadMacrosFromFiles];
    return fileMacroDefinitions;
}

- (NSString *)valueOfMacro:(NSString *)macro{
    return ([[self macroDefinitions] objectForKey:macro] ?:
            [[self fileMacroDefinitions] objectForKey:macro]) ?:
            [standardMacroDefinitions objectForKey:macro];
}
#pragma mark KVO

- (void)observeValueForKeyPath:(NSString *)keyPath ofObject:(id)object change:(NSDictionary *)change context:(void *)context {
    if (context == &BDSKMacroResolverDefaultsObservationContext) {
        fileMacroDefinitions = nil;
        modification++;
        [[NSNotificationCenter defaultCenter] postNotificationName:BDSKMacroDefinitionChangedNotification object:self];    
    } else {
        [super observeValueForKeyPath:keyPath ofObject:object change:change context:context];
    }
}

@end
