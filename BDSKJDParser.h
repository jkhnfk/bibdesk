//
//  BDSKJDParser.h
//  BibDesk
//
//  JD Books (京东图书 item.jd.com / search.jd.com) web parser.
//

#import <Cocoa/Cocoa.h>
#import "BDSKAsynchronousWebParser.h"

NS_ASSUME_NONNULL_BEGIN

@interface BDSKJDParser : BDSKAsynchronousWebParser {
    NSTimer *domPollTimer;
    NSUInteger domPollAttempts;
    BOOL waitingForDOM;
}

+ (BOOL)isJDURL:(NSURL *)url;
+ (nullable BibItem *)itemFromHTMLString:(NSString *)htmlString sourceURL:(NSURL *)url;

@end

NS_ASSUME_NONNULL_END
