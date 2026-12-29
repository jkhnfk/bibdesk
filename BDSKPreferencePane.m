//
//  BDSKPreferencePane.m
//  Bibdesk
//
//  Created by Christiaan Hofman on 2/17/09.
/*
 This software is Copyright (c) 2009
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

#import "BDSKPreferencePane.h"
#import "BDSKPreferenceController.h"
#import "BDSKPreferenceRecord.h"

static char BDSKPreferencePaneDefaultsObservationContext;

@implementation BDSKPreferencePane

@synthesize preferenceController;
@dynamic record, identifier, label, toolTip, icon, helpAnchor, helpURL, initialValues;

- (instancetype)initWithRecord:(BDSKPreferenceRecord *)aRecord forPreferenceController:(BDSKPreferenceController *)aController {
    self = [super initWithNibName:[aRecord nibName] ?: [self nibName] bundle:nil];
    if (self) {
        [self setRepresentedObject:aRecord];
        preferenceController = aController;
        sud = [NSUserDefaults standardUserDefaults];
        observedKeys = nil;
    }
    return self;
}

- (void)dealloc {
    if (observedKeys) {
        for (NSString *key in observedKeys) {
            @try { [sud removeObserver:self forKeyPath:key context:&BDSKPreferencePaneDefaultsObservationContext]; }
            @catch(id e) {}
        }
        observedKeys = nil;
    }
}

- (BDSKPreferenceRecord *)record {
    return [self representedObject];
}

- (NSString *)identifier {
    return [[self representedObject] identifier];
}

- (NSString *)title {
    return ([[self representedObject] title] ?: [[self representedObject] label]) ?: [[self representedObject] identifier];
}

- (NSString *)label {
    return ([[self representedObject] label] ?: [[self representedObject] title]) ?: [[self representedObject] identifier];
}

- (NSString *)toolTip {
    return ([[self representedObject] toolTip] ?: [[self representedObject] title]) ?: [[self representedObject] label];
}

- (NSImage *)icon {
    return [[self representedObject] icon];
}

- (NSString *)helpAnchor {
    return [[self representedObject] helpAnchor];
}

- (NSURL *)helpURL {
    return [[self representedObject] helpURL];
}

- (NSDictionary *)initialValues {
    return [[self representedObject] initialValues];
}

- (void)defaultsDidRevert {}

- (void)willShow {}

- (void)didShow {}

- (void)willHide {}

- (void)didHide {}

- (void)shouldHideWithReply:(void(^)(BOOL shouldHide))reply {
    NSWindow *window = [[self view] window];
    if ([[window firstResponder] isKindOfClass:[NSText class]] && [(NSView *)[window firstResponder] isDescendantOf:[self view]] && NO == [window makeFirstResponder:nil])
        reply(NO);
    else
        reply(YES);
}

#pragma mark KVO

- (void)addObserverForUserDefaultsKey:(NSString *)key dependentKeys:(NSArray *)dependentKey{
    if ([observedKeys containsObject:key])
        return;
    [sud addObserver:self forKeyPath:key options:[dependentKey count] ? NSKeyValueObservingOptionPrior : 0 context:&BDSKPreferencePaneDefaultsObservationContext];
    if (observedKeys == nil)
        observedKeys = [[NSMutableArray alloc] init];
    [observedKeys addObject:key];
    if ([dependentKey count]) {
        if (dependentKeys == nil)
            dependentKeys = [[NSMutableDictionary alloc] init];
        [dependentKeys setObject:dependentKey forKey:key];
    }
}

- (void)addObserverForUserDefaultsKey:(NSString *)key {
    [self addObserverForUserDefaultsKey:key dependentKeys:nil];
}

- (void)observeValueForUserDefaultsKey:(NSString *)key {}

- (void)observeValueForKeyPath:(NSString *)keyPath ofObject:(id)object change:(NSDictionary *)change context:(void *)context {
    if (context == &BDSKPreferencePaneDefaultsObservationContext) {
        NSArray *dependentKey = [dependentKeys objectForKey:keyPath];
        BOOL isPrior = [[change objectForKey:NSKeyValueChangeNotificationIsPriorKey] boolValue];
        if (dependentKey) {
            for (NSString *key in dependentKey) {
                if (isPrior)
                    [self willChangeValueForKey:key];
                else
                    [self didChangeValueForKey:key];
            }
        }
        if (isPrior == NO)
            [self observeValueForUserDefaultsKey:keyPath];
    } else {
        [super observeValueForKeyPath:keyPath ofObject:object change:change context:context];
    }
}

@end
