//
//  BDSKChineseWebParserHelper.m
//  BibDesk
//
//  Shared utilities for Chinese academic & book web parsers.
//

#import "BDSKChineseWebParserHelper.h"
#import "BDSKWebParser.h"
#import "BibItem.h"
#import "BibDocument.h"
#import "BDSKGroup.h"
#import "BDSKPublicationsArray.h"
#import "BDSKStringConstants.h"
#import "NSString_BDSKExtensions.h"

@implementation BDSKChineseWebParserHelper

+ (void)assignSuggestedCiteKeysToItems:(NSArray<BibItem *> *)items forParser:(nullable BDSKWebParser *)parser {
    if ([items count] == 0)
        return;
    
    id del = [parser delegate];
    id<BDSKOwner> targetOwner = nil;
    if ([del isKindOfClass:[BDSKGroup class]])
        targetOwner = (id<BDSKOwner>)[(BDSKGroup *)del document] ?: del;
    else
        targetOwner = del;
    
    NSMutableSet<NSString *> *usedKeys = [NSMutableSet set];
    if ([del respondsToSelector:@selector(publications)]) {
        for (BibItem *existing in [del publications]) {
            NSString *existingKey = [existing citeKey];
            if ([NSString isEmptyString:existingKey] == NO)
                [usedKeys addObject:existingKey];
        }
    }
    
    for (BibItem *item in items) {
        if ([item hasEmptyOrDefaultCiteKey] == NO) {
            [usedKeys addObject:[item citeKey]];
            continue;
        }
        [item setOwner:targetOwner];
        NSString *baseKey = [item suggestedCiteKey];
        if ([baseKey hasPrefix:@":"])
            baseKey = [@"ref" stringByAppendingString:baseKey];
        
        if ([NSString isEmptyString:baseKey] == NO &&
            [baseKey isEqualToString:[BibItem defaultCiteKey]] == NO) {
            NSString *candidate = baseKey;
            NSUInteger attempt = 0;
            while (([usedKeys containsObject:candidate] || [item isValidCiteKey:candidate] == NO) && attempt < 500) {
                attempt++;
                if (attempt < 26 && [baseKey length] > 0) {
                    unichar lastCh = [baseKey characterAtIndex:[baseKey length] - 1];
                    if (lastCh >= 'a' && lastCh < 'z' && (lastCh + attempt) <= 'z') {
                        candidate = [NSString stringWithFormat:@"%@%C", [baseKey substringToIndex:[baseKey length] - 1], (unichar)(lastCh + attempt)];
                        continue;
                    }
                }
                candidate = [NSString stringWithFormat:@"%@-%lu", baseKey, (unsigned long)(attempt + 1)];
            }
            [item setOwner:nil];
            [item setCiteKey:candidate];
            [usedKeys addObject:candidate];
        } else {
            [item setOwner:nil];
        }
    }
}

+ (nullable NSString *)stringFromData:(nullable NSData *)data textEncodingName:(nullable NSString *)encodingName {
    if ([data length] == 0)
        return nil;
    
    NSString *string = nil;
    if ([NSString isEmptyString:encodingName] == NO) {
        CFStringEncoding cfEnc = CFStringConvertIANACharSetNameToEncoding((__bridge CFStringRef)encodingName);
        if (cfEnc != kCFStringEncodingInvalidId) {
            NSStringEncoding nsEnc = CFStringConvertEncodingToNSStringEncoding(cfEnc);
            string = [[NSString alloc] initWithData:data encoding:nsEnc];
        }
    }
    if (string == nil)
        string = [[NSString alloc] initWithData:data encoding:NSUTF8StringEncoding];
    if (string == nil) {
        // GB18030 is a superset of GBK and GB2312 (commonly used by Duxiu and JD)
        NSStringEncoding gb18030 = CFStringConvertEncodingToNSStringEncoding(kCFStringEncodingGB_18030_2000);
        string = [[NSString alloc] initWithData:data encoding:gb18030];
    }
    if (string == nil)
        string = [[NSString alloc] initWithData:data encoding:NSISOLatin1StringEncoding];
    return string;
}

+ (nullable NSXMLDocument *)xmlDocumentFromHTMLString:(nullable NSString *)htmlString {
    if ([NSString isEmptyString:htmlString])
        return nil;
    return [[NSXMLDocument alloc] initWithXMLString:htmlString options:NSXMLDocumentTidyHTML error:NULL];
}

+ (nullable NSString *)firstMatchInString:(nullable NSString *)string pattern:(NSString *)pattern groupIndex:(NSUInteger)groupIndex {
    if ([NSString isEmptyString:string] || [NSString isEmptyString:pattern])
        return nil;
    NSRegularExpression *re = [NSRegularExpression regularExpressionWithPattern:pattern options:NSRegularExpressionCaseInsensitive error:NULL];
    NSTextCheckingResult *match = [re firstMatchInString:string options:0 range:NSMakeRange(0, [string length])];
    if (match && groupIndex < [match numberOfRanges]) {
        NSRange r = [match rangeAtIndex:groupIndex];
        if (r.location != NSNotFound)
            return [string substringWithRange:r];
    }
    return nil;
}

+ (nullable NSString *)extractYearFromString:(nullable NSString *)dateString {
    return [self firstMatchInString:dateString pattern:@"((?:18|19|20)\\d{2})" groupIndex:1];
}

+ (nullable NSString *)normalizeDateString:(nullable NSString *)dateString {
    if ([NSString isEmptyString:dateString])
        return nil;
    NSString *s = [[dateString precomposedStringWithCompatibilityMapping] stringByRemovingSurroundingWhitespaceAndNewlines];
    NSRegularExpression *ymd = [NSRegularExpression regularExpressionWithPattern:@"((?:18|19|20)\\d{2})\\s*[-./年]\\s*(\\d{1,2})(?:\\s*[-./月]\\s*(\\d{1,2}))?" options:0 error:NULL];
    NSTextCheckingResult *m = [ymd firstMatchInString:s options:0 range:NSMakeRange(0, [s length])];
    if (m) {
        NSString *yr = [s substringWithRange:[m rangeAtIndex:1]];
        NSInteger mo = [[s substringWithRange:[m rangeAtIndex:2]] integerValue];
        if ([m numberOfRanges] > 3 && [m rangeAtIndex:3].location != NSNotFound) {
            NSInteger dy = [[s substringWithRange:[m rangeAtIndex:3]] integerValue];
            return [NSString stringWithFormat:@"%@-%02ld-%02ld", yr, (long)mo, (long)dy];
        }
        return [NSString stringWithFormat:@"%@-%02ld", yr, (long)mo];
    }
    NSString *yrOnly = [self extractYearFromString:s];
    return yrOnly ?: ([s length] > 0 ? s : nil);
}

+ (nullable NSString *)cleanCreatorName:(nullable NSString *)rawName detectedRole:(NSString * _Nullable * _Nullable)outRole stripAffiliationDigits:(BOOL)stripDigits {
    if ([NSString isEmptyString:rawName])
        return nil;
    
    NSString *name = [[rawName stringByCollapsingWhitespaceAndNewlines] stringByRemovingSurroundingWhitespaceAndNewlines];
    name = [name stringByReplacingOccurrencesOfString:@"更多..." withString:@""];
    if ([name hasPrefix:@"："] || [name hasPrefix:@":"])
        name = [[name substringFromIndex:1] stringByRemovingSurroundingWhitespaceAndNewlines];
    
    // Strip leading nationality bracket e.g. [美] (英) 【日】 ［法］
    NSRegularExpression *countryRe = [NSRegularExpression regularExpressionWithPattern:@"^[\\[\\(（【［][^\\]\\)）】］]{1,8}[\\]\\)）】］]\\s*" options:0 error:NULL];
    name = [countryRe stringByReplacingMatchesInString:name options:0 range:NSMakeRange(0, [name length]) withTemplate:@""];
    
    __block NSString *role = nil;
    NSString *(^stripTrailingRole)(NSString *) = ^NSString *(NSString *input) {
        NSString *s = [input stringByRemovingSurroundingWhitespaceAndNewlines];
        NSArray<NSString *> *patterns = @[
            @"^(.+?)\\s+(?:等\\s*)?([主副参]?[编纂著绘翻译]+)[\\d\\s]*$",
            @"^(.{2,}?)(?:等\\s*)?([主副参]?[编纂著绘翻译]+)[\\d\\s]*$"
        ];
        for (NSString *pat in patterns) {
            NSRegularExpression *re = [NSRegularExpression regularExpressionWithPattern:pat options:0 error:NULL];
            NSTextCheckingResult *m = [re firstMatchInString:s options:0 range:NSMakeRange(0, [s length])];
            if (m && [m numberOfRanges] >= 3) {
                NSString *prefix = [s substringWithRange:[m rangeAtIndex:1]];
                NSString *matchedRole = [s substringWithRange:[m rangeAtIndex:2]];
                if (role == nil) {
                    if ([matchedRole containsString:@"译"])
                        role = @"translator";
                    else if ([matchedRole containsString:@"编"] || [matchedRole containsString:@"纂"])
                        role = @"editor";
                    else if ([matchedRole containsString:@"著"] || [matchedRole containsString:@"绘"])
                        role = @"author";
                }
                s = prefix;
                break;
            }
        }
        if ([s length] >= 3 && [s hasSuffix:@"等"])
            s = [s substringToIndex:[s length] - 1];
        return [s stringByRemovingSurroundingWhitespaceAndNewlines];
    };
    
    // Strip trailing role suffix BEFORE stripping trailing parenthesized original name (e.g. "(David A.Patterson) 著")
    name = stripTrailingRole(name);
    
    // Check trailing bracketed remark e.g. (著) [译] or (David A.Patterson) / （John L.Hennessy）
    NSString *remark = [self firstMatchInString:name pattern:@"[\\[\\(（【［]([^\\]\\)）】］]+)[\\]\\)）】］]$" groupIndex:1];
    if (remark) {
        if (role == nil) {
            if ([self firstMatchInString:remark pattern:@"(翻?译)$" groupIndex:1])
                role = @"translator";
            else if ([self firstMatchInString:remark pattern:@"(编纂?)$" groupIndex:1])
                role = @"editor";
            else if ([self firstMatchInString:remark pattern:@"([著绘]+)$" groupIndex:1])
                role = @"author";
        }
        NSRegularExpression *trailingBracketRe = [NSRegularExpression regularExpressionWithPattern:@"\\s*[\\[\\(（【［][^\\]\\)）】］]+[\\]\\)）】］]$" options:0 error:NULL];
        name = [trailingBracketRe stringByReplacingMatchesInString:name options:0 range:NSMakeRange(0, [name length]) withTemplate:@""];
    }
    
    // Strip any remaining trailing role word before bracket
    name = stripTrailingRole(name);
    
    if (stripDigits && [name length] > 1) {
        NSRegularExpression *digitsRe = [NSRegularExpression regularExpressionWithPattern:@"[0-9,，\\s]+$" options:0 error:NULL];
        NSString *stripped = [digitsRe stringByReplacingMatchesInString:name options:0 range:NSMakeRange(0, [name length]) withTemplate:@""];
        if ([stripped length] > 0)
            name = stripped;
    }
    
    // Normalize middle dots for translated Chinese names (e.g. 戴维•A.帕特森 -> 戴维·A. 帕特森)
    name = [name stringByReplacingOccurrencesOfString:@"•" withString:@"·"];
    name = [name stringByReplacingOccurrencesOfString:@"・" withString:@"·"];
    NSRegularExpression *dotSpaceRe = [NSRegularExpression regularExpressionWithPattern:@"([A-Za-z])\\.([^\\s\\.])" options:0 error:NULL];
    name = [dotSpaceRe stringByReplacingMatchesInString:name options:0 range:NSMakeRange(0, [name length]) withTemplate:@"$1. $2"];
    
    name = [name stringByRemovingSurroundingWhitespaceAndNewlines];
    if (outRole)
        *outRole = role;
    return [name length] > 0 ? name : nil;
}

+ (nullable NSString *)arabicNumberStringFromChinese:(nullable NSString *)zhNum {
    if ([NSString isEmptyString:zhNum])
        return nil;
    NSString *trimmed = [[zhNum precomposedStringWithCompatibilityMapping] stringByRemovingSurroundingWhitespaceAndNewlines];
    NSString *digits = [self firstMatchInString:trimmed pattern:@"^(\\d+)$" groupIndex:1];
    if (digits)
        return digits;
    
    NSDictionary<NSString *, NSNumber *> *digitMap = @{
        @"一": @1, @"二": @2, @"三": @3, @"四": @4, @"五": @5,
        @"六": @6, @"七": @7, @"八": @8, @"九": @9
    };
    NSDictionary<NSString *, NSNumber *> *unitMap = @{
        @"十": @10, @"百": @100, @"千": @1000, @"万": @10000
    };
    NSInteger res = 0;
    NSInteger lastDigit = 0;
    BOOL matchedAny = NO;
    for (NSUInteger i = 0; i < [trimmed length]; i++) {
        NSString *ch = [trimmed substringWithRange:NSMakeRange(i, 1)];
        NSNumber *d = [digitMap objectForKey:ch];
        NSNumber *u = [unitMap objectForKey:ch];
        if (d) {
            lastDigit = [d integerValue];
            matchedAny = YES;
        } else if (u) {
            res += (lastDigit > 0 ? lastDigit : 1) * [u integerValue];
            lastDigit = 0;
            matchedAny = YES;
        }
    }
    res += lastDigit;
    if (matchedAny && res > 0)
        return [NSString stringWithFormat:@"%ld", (long)res];
    return [trimmed length] > 0 ? trimmed : nil;
}

+ (nullable NSString *)joinedKeywords:(NSArray<NSString *> *)keywords {
    if ([keywords count] == 0)
        return nil;
    NSMutableArray<NSString *> *clean = [NSMutableArray array];
    NSCharacterSet *trimSet = [NSCharacterSet characterSetWithCharactersInString:@";；,，、 \t\r\n"];
    for (NSString *kw in keywords) {
        NSString *k = [kw stringByTrimmingCharactersInSet:trimSet];
        if ([k length] > 0 && [clean containsObject:k] == NO)
            [clean addObject:k];
    }
    if ([clean count] == 0)
        return nil;
    NSString *sep = [[NSUserDefaults standardUserDefaults] stringForKey:BDSKDefaultGroupFieldSeparatorKey] ?: @"; ";
    return [clean componentsJoinedByString:sep];
}

@end
