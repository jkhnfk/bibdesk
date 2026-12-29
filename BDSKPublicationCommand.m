//
//  BDSKPublicationCommand.m
//  Bibdesk
//
//  Created by Christiaan Hofman on 7/3/07.
/*
 This software is Copyright (c) 2007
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

#import "BDSKPublicationCommand.h"


@implementation BDSKPublicationCommand

@synthesize keySpecifier;

- (void)setReceiversSpecifier:(NSScriptObjectSpecifier *)receiversSpecifier {
    keySpecifier = nil;
    if ([[[receiversSpecifier keyClassDescription] className] isEqualToString:@"publication"]) {
        [super setReceiversSpecifier:receiversSpecifier];
    } else {
        NSScriptObjectSpecifier *containerSpecifier = [receiversSpecifier containerSpecifier];
        if ([[receiversSpecifier key] isEqualToString:@""] && [receiversSpecifier isKindOfClass:[NSIndexSpecifier class]]) {
            // this is an 'item i of <element>' specifier
            // transform to an index specifier for the element
            keySpecifier = [[NSIndexSpecifier alloc] initWithContainerClassDescription:[containerSpecifier containerClassDescription] containerSpecifier:nil key:[containerSpecifier key] index:[(NSIndexSpecifier *)receiversSpecifier index]];
            containerSpecifier = [containerSpecifier containerSpecifier];
        } else {
            [receiversSpecifier setContainerSpecifier:nil];
            NSKeyedUnarchiver *unarchiver = [[NSKeyedUnarchiver alloc] initForReadingFromData:[NSKeyedArchiver archivedDataWithRootObject:receiversSpecifier requiringSecureCoding:NO error:NULL] error:NULL];
            [unarchiver setRequiresSecureCoding:NO];
            keySpecifier = [unarchiver decodeObjectForKey:NSKeyedArchiveRootObjectKey];
            [unarchiver finishDecoding];
            [receiversSpecifier setContainerSpecifier:containerSpecifier];
        }
        [super setReceiversSpecifier:containerSpecifier];
    }
}

@end
