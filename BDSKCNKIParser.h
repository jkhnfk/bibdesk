//
//  BDSKCNKIParser.h
//  BibDesk
//
//  Created for CNKI (China National Knowledge Infrastructure) web parsing.
//

#import <Cocoa/Cocoa.h>
#import "BDSKAsynchronousWebParser.h"

NS_ASSUME_NONNULL_BEGIN

@interface BDSKCNKIParser : BDSKAsynchronousWebParser {
    NSTimer *domPollTimer;
    NSUInteger domPollAttempts;
    BOOL waitingForDOM;
}

+ (BOOL)isCNKIURL:(NSURL *)url;

// CNKI citation & metadata parsing helpers (exposed for unit testing)
+ (nullable NSString *)normalizeCNKIPages:(nullable NSString *)value;
+ (nullable NSString *)extractCNKIPagesFromCitation:(nullable NSString *)citation;
+ (nullable NSString *)supplementaryCNKIPagesWithCurrent:(nullable NSString *)current candidate:(nullable NSString *)candidate;
+ (nullable NSString *)extractCNKISchoolFromCitation:(nullable NSString *)citation;

+ (nullable NSArray<BibItem *> *)itemsFromExportJSONData:(NSData *)jsonData
                                                contexts:(nullable NSArray<NSDictionary<NSString *, id> *> *)contexts
                                                   error:(NSError **)outError;

+ (NSArray<BibItem *> *)itemsFromCNKIEndNoteString:(NSString *)endNoteString
                                          citation:(nullable NSString *)citation
                                           context:(nullable NSDictionary<NSString *, id> *)context;

@end

NS_ASSUME_NONNULL_END
