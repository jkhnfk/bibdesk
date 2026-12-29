//
//  BDSKScriptGroup.h
//  Bibdesk
//
//  Created by Christiaan Hofman on 10/19/06.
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

#import <Cocoa/Cocoa.h>
#import "BDSKExternalGroup.h"

NS_ASSUME_NONNULL_BEGIN

typedef NS_ENUM(NSInteger, BDSKScriptType) {
    BDSKShellScriptType,
    BDSKAppleScriptType
};

@class BDSKTask;

@interface BDSKScriptGroup : BDSKMutableExternalGroup {
    NSString *scriptPath;
    NSString *scriptArguments;
    NSArray *argsArray;
    BDSKScriptType scriptType;
    BOOL isRetrieving;
    BOOL failedDownload;
    BDSKTask *currentTask;
    NSString *workingDirPath;
    NSData *stdoutData;
}

- (instancetype)initWithScriptPath:(NSString *)path scriptArguments:(nullable NSString *)arguments;
- (instancetype)initWithName:(nullable NSString *)aName scriptPath:(NSString *)path scriptArguments:(nullable NSString *)arguments scriptType:(BDSKScriptType)type NS_DESIGNATED_INITIALIZER;
- (instancetype)initWithName:(NSString *)aName NS_UNAVAILABLE;

@property (nonatomic, strong) NSString *scriptPath;
@property (nonatomic, nullable, strong) NSString *scriptArguments;
@property (nonatomic) BDSKScriptType scriptType;

@end

NS_ASSUME_NONNULL_END
