//
//  BDSKDoubanParser.h
//  BibDesk
//
//  Douban Books (豆瓣读书 book.douban.com / read.douban.com) web parser.
//

#import <Cocoa/Cocoa.h>
#import "BDSKAsynchronousWebParser.h"

NS_ASSUME_NONNULL_BEGIN

@interface BDSKDoubanParser : BDSKAsynchronousWebParser {
    NSTimer *domPollTimer;
    NSUInteger domPollAttempts;
    BOOL waitingForDOM;
}

+ (BOOL)isDoubanURL:(NSURL *)url;
+ (nullable NSString *)normalizedDoubanSubjectURLString:(nullable NSString *)rawURLString;
+ (nullable BibItem *)itemFromHTMLString:(NSString *)htmlString sourceURL:(NSURL *)url;

@end

NS_ASSUME_NONNULL_END
