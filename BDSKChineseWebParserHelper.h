//
//  BDSKChineseWebParserHelper.h
//  BibDesk
//
//  Shared utilities for Chinese academic & book web parsers.
//

#import <Cocoa/Cocoa.h>
#import <WebKit/WebKit.h>

NS_ASSUME_NONNULL_BEGIN

@class BibItem, BDSKWebParser;

@interface BDSKChineseWebParserHelper : NSObject

// Assigns unique Pinyin-compatible suggested cite keys to parsed items before displaying in Web Group
+ (void)assignSuggestedCiteKeysToItems:(NSArray<BibItem *> *)items forParser:(nullable BDSKWebParser *)parser;

// Decodes HTML/text data supporting UTF-8, GB18030/GBK/GB2312, and response charset headers
+ (nullable NSString *)stringFromData:(nullable NSData *)data textEncodingName:(nullable NSString *)encodingName;

// Parses arbitrary HTML into an XPath-queryable NSXMLDocument using TidyHTML
+ (nullable NSXMLDocument *)xmlDocumentFromHTMLString:(nullable NSString *)htmlString;

// Extracts first 4-digit year (19xx or 20xx)
+ (nullable NSString *)extractYearFromString:(nullable NSString *)dateString;

// Normalizes Chinese date formats (e.g. "2022年7月", "2022.07.01", "2022/7") into ISO-like string
+ (nullable NSString *)normalizeDateString:(nullable NSString *)dateString;

// Cleans Chinese/translated author names: strips [美]/(英) nationality prefix, (Original Name) suffix,
// trailing role markers (著/编/译), affiliation digits, and normalizes middle dots.
// If outRole is provided, sets @"author", @"editor", or @"translator" when a role suffix/remark is detected.
+ (nullable NSString *)cleanCreatorName:(nullable NSString *)rawName detectedRole:(NSString * _Nullable * _Nullable)outRole stripAffiliationDigits:(BOOL)stripDigits;

// Converts Chinese numerals (一..十, 百) or numeric strings to Arabic numeral string
+ (nullable NSString *)arabicNumberStringFromChinese:(nullable NSString *)zhNum;

// Joins keywords array using user's preferred BibDesk group field separator
+ (nullable NSString *)joinedKeywords:(NSArray<NSString *> *)keywords;

// Regex first capture group helper (groupIndex = 0 for full match)
+ (nullable NSString *)firstMatchInString:(nullable NSString *)string pattern:(NSString *)pattern groupIndex:(NSUInteger)groupIndex;

@end

NS_ASSUME_NONNULL_END
