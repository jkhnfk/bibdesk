//
//  BDSKBaiduScholarParser.h
//  BibDesk
//
//  Baidu Scholar (百度学术 xueshu.baidu.com) web parser.
//

#import <Cocoa/Cocoa.h>
#import "BDSKAsynchronousWebParser.h"

NS_ASSUME_NONNULL_BEGIN

@interface BDSKBaiduScholarParser : BDSKAsynchronousWebParser {
    NSTimer *domPollTimer;
    NSUInteger domPollAttempts;
    BOOL waitingForDOM;
}

+ (BOOL)isBaiduScholarURL:(NSURL *)url;
+ (BOOL)isDetailPageURL:(NSURL *)url;
+ (nullable BibItem *)itemFromRISString:(nullable NSString *)risString context:(nullable NSDictionary<NSString *, id> *)context;

@end

NS_ASSUME_NONNULL_END
