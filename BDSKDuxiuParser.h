//
//  BDSKDuxiuParser.h
//  BibDesk
//
//  Duxiu (读秀学术搜索 *.duxiu.com) web parser.
//

#import <Cocoa/Cocoa.h>
#import "BDSKAsynchronousWebParser.h"

NS_ASSUME_NONNULL_BEGIN

@interface BDSKDuxiuParser : BDSKAsynchronousWebParser

+ (BOOL)isDuxiuURL:(NSURL *)url;
+ (nullable BibItem *)itemFromHTMLString:(NSString *)htmlString sourceURL:(NSURL *)url;

@end

NS_ASSUME_NONNULL_END
