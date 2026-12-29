//
//  BDSKWanfangParser.h
//  BibDesk
//
//  Wanfang Data (万方数据 *.wanfangdata.com.cn) web parser.
//

#import <Cocoa/Cocoa.h>
#import "BDSKAsynchronousWebParser.h"

NS_ASSUME_NONNULL_BEGIN

@interface BDSKWanfangParser : BDSKAsynchronousWebParser {
    NSTimer *domPollTimer;
    NSUInteger domPollAttempts;
    BOOL waitingForDOM;
}

+ (BOOL)isWanfangURL:(NSURL *)url;
+ (NSData *)grpcWebRequestDataForDetailType:(NSString *)resourceType resourceID:(NSString *)resourceID;
+ (NSData *)grpcWebRequestDataForExportHiddenID:(NSString *)hiddenID;
+ (nullable BibItem *)itemFromGrpcWebResponseData:(NSData *)responseData
                                     expectedType:(nullable NSString *)expectedType
                                       resourceID:(nullable NSString *)resourceID
                                         isExport:(BOOL)isExport;

@end

NS_ASSUME_NONNULL_END
