//
//  BDSKCNKIParser.m
//  BibDesk
//
//  Created for CNKI (China National Knowledge Infrastructure) web parsing.
//

#import "BDSKCNKIParser.h"
#import <WebKit/WebKit.h>
#import "BibItem.h"
#import "BibDocument.h"
#import "BDSKGroup.h"
#import "BDSKPublicationsArray.h"
#import "BDSKStringConstants.h"
#import "BDSKTypeManager.h"
#import "DOMNode_BDSKExtensions.h"
#import "NSURL_BDSKExtensions.h"
#import "NSString_BDSKExtensions.h"
#import "NSError_BDSKExtensions.h"

static NSString * const BDSKCNKIDefaultExportAPIURL = @"https://kns.cnki.net/dm8/API/GetExport";
static NSString * const BDSKCNKIOverseaExportAPIURL = @"https://chn.oversea.cnki.net/kns/Manage/APIGetExport";

static const NSTimeInterval BDSKCNKIDOMPollInterval = 0.5;
static const NSUInteger BDSKCNKIMaxDOMPollAttempts = 24; // 12 seconds max for AJAX search table

@interface BDSKCNKIParser ()
- (BOOL)dispatchExportsOrFallbackAllowingWait:(BOOL)allowWait;
@end

@implementation BDSKCNKIParser

#pragma mark - URL & Document Recognition

+ (BOOL)isCNKIURL:(NSURL *)url {
    NSString *host = [[url host] lowercaseString];
    if ([NSString isEmptyString:host])
        return NO;
    if ([url hasDomain:@"cnki.net"] || [url hasDomain:@"cnki.com.cn"])
        return YES;
    // Support campus WebVPN / EZProxy rewritten hosts such as kns-cnki-net.webvpn.xxx.edu.cn
    if ([host containsString:@"cnki-net"] || [host containsString:@"cnki.net"])
        return YES;
    NSString *path = [[url path] lowercaseString];
    if (([path containsString:@"/kcms2/article/abstract"] || [path containsString:@"/kns8s/defaultresult"]) &&
        [[[url query] lowercaseString] containsString:@"uniplatform="])
        return YES;
    return NO;
}

+ (BOOL)isCaptchaDocument:(DOMDocument *)domDocument {
    NSString *title = [[domDocument title] stringByRemovingSurroundingWhitespaceAndNewlines];
    if ([title isEqualToString:@"知网节超时验证"] ||
        [title isCaseInsensitiveEqual:@"captcha"] ||
        [title isEqualToString:@"安全验证"])
        return YES;
    return NO;
}

+ (BOOL)isDetailPageURL:(NSURL *)url {
    NSString *path = [[url path] lowercaseString];
    return [path containsString:@"/kcms2/article/abstract"] ||
           [path containsString:@"/kcms/detail/"] ||
           [path containsString:@"/kns8/detail"] ||
           [path containsString:@"/kns8s/detail"] ||
           [path containsString:@"/kns/detail/"];
}

+ (BOOL)isSearchOrListPageURL:(NSURL *)url {
    NSString *path = [[url path] lowercaseString];
    return [path containsString:@"/kns8s/defaultresult"] ||
           [path containsString:@"/kns8/defaultresult"] ||
           [path containsString:@"/kns8s/advsearch"] ||
           [path containsString:@"/kns8/advsearch"] ||
           [path containsString:@"/kns/brief/"] ||
           [path containsString:@"/kns8s/brief/"] ||
           [path containsString:@"/knavi/"];
}

+ (BOOL)shouldMonitorURL:(NSURL *)url {
    return [self isCNKIURL:url];
}

+ (BOOL)canParseDocument:(DOMDocument *)domDocument fromURL:(NSURL *)url {
    if ([self isCNKIURL:url] == NO || domDocument == nil)
        return NO;
    
    DOMElement *root = [domDocument documentElement];
    if (root == nil)
        return NO;
    
    if ([self isCaptchaDocument:domDocument]) {
        // Do not attempt to parse the verification page; once user passes it, WebView reloads
        DOMNode *exportNode = [root singleNodeForXPath:@".//input[@id='export-id']"];
        if (exportNode == nil)
            return NO;
    }
    
    if ([self isDetailPageURL:url] || [self isSearchOrListPageURL:url])
        return YES;
    
    // Check DOM markers for proxied or non-standard CNKI paths
    if ([root singleNodeForXPath:@".//input[@id='export-id' or @id='paramfilename']"] != nil)
        return YES;
    if ([root singleNodeForXPath:@".//table[contains(concat(' ',normalize-space(@class),' '),' result-table-list ')]"] != nil)
        return YES;
    if ([root singleNodeForXPath:@".//*[contains(concat(' ',normalize-space(@class),' '),' wx-tit ')]//h1"] != nil)
        return YES;
    
    return NO;
}

#pragma mark - Lifecycle & Async DOM Waiting

- (void)cancel {
    waitingForDOM = NO;
    [domPollTimer invalidate];
    domPollTimer = nil;
    [super cancel];
}

- (BOOL)canFinishWithItems:(NSArray *)items success:(BOOL *)success {
    if (waitingForDOM) {
        if (success)
            *success = NO;
        return NO;
    }
    return [super canFinishWithItems:items success:success];
}

- (void)startCitationDownloads {
    domPollAttempts = 0;
    [self dispatchExportsOrFallbackAllowingWait:YES];
}

- (void)startDOMPolling {
    if (domPollTimer != nil)
        return;
    waitingForDOM = YES;
    __weak BDSKCNKIParser *weakSelf = self;
    domPollTimer = [NSTimer scheduledTimerWithTimeInterval:BDSKCNKIDOMPollInterval repeats:YES block:^(NSTimer *timer) {
        BDSKCNKIParser *strongSelf = weakSelf;
        if (strongSelf == nil || [strongSelf delegate] == nil) {
            [timer invalidate];
            return;
        }
        strongSelf->domPollAttempts++;
        BOOL allowMoreWait = (strongSelf->domPollAttempts < BDSKCNKIMaxDOMPollAttempts);
        if ([strongSelf dispatchExportsOrFallbackAllowingWait:allowMoreWait]) {
            [strongSelf->domPollTimer invalidate];
            strongSelf->domPollTimer = nil;
        } else if (allowMoreWait == NO) {
            [strongSelf->domPollTimer invalidate];
            strongSelf->domPollTimer = nil;
            strongSelf->waitingForDOM = NO;
            [[strongSelf delegate] webParser:strongSelf didFinishWithSuccess:NO error:nil];
        }
    }];
}

#pragma mark - Query Parameter & DOM Helpers

+ (NSDictionary<NSString *, NSString *> *)queryParametersFromURLString:(NSString *)urlString {
    if ([NSString isEmptyString:urlString])
        return @{};
    NSRange qRange = [urlString rangeOfString:@"?"];
    NSString *query = (qRange.location != NSNotFound) ? [urlString substringFromIndex:NSMaxRange(qRange)] : urlString;
    NSRange hashRange = [query rangeOfString:@"#"];
    if (hashRange.location != NSNotFound)
        query = [query substringToIndex:hashRange.location];
    
    NSMutableDictionary<NSString *, NSString *> *params = [NSMutableDictionary dictionary];
    for (NSString *pair in [query componentsSeparatedByString:@"&"]) {
        if ([pair length] == 0)
            continue;
        NSRange eqRange = [pair rangeOfString:@"="];
        if (eqRange.location == NSNotFound)
            continue;
        NSString *key = [[[pair substringToIndex:eqRange.location] stringByRemovingPercentEncoding] lowercaseString];
        NSString *val = [[pair substringFromIndex:NSMaxRange(eqRange)] stringByRemovingPercentEncoding];
        if ([key length] > 0 && [val length] > 0)
            [params setObject:val forKey:key];
    }
    return params;
}

+ (NSString *)formURLEncodedString:(NSString *)string {
    if (string == nil)
        return @"";
    static NSCharacterSet *allowedSet = nil;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        allowedSet = [NSCharacterSet characterSetWithCharactersInString:@"ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-._*"];
    });
    return [string stringByAddingPercentEncodingWithAllowedCharacters:allowedSet] ?: @"";
}

+ (NSString *)cleanTextFromHeadingOrAuthorNode:(DOMNode *)node strippingTrailingNumbers:(BOOL)stripNumbers {
    if (node == nil)
        return nil;
    NSMutableString *buffer = [NSMutableString string];
    DOMNodeList *children = [node childNodes];
    unsigned length = [children length];
    if (length == 0) {
        NSString *txt = [node textString];
        if (txt)
            [buffer appendString:txt];
    } else {
        for (unsigned i = 0; i < length; i++) {
            DOMNode *child = [children item:i];
            unsigned short type = [child nodeType];
            if (type == DOM_TEXT_NODE) {
                NSString *val = [child nodeValue];
                if (val)
                    [buffer appendString:val];
            } else if (type == DOM_ELEMENT_NODE) {
                NSString *tagName = [[(DOMElement *)child tagName] lowercaseString];
                if ([tagName isEqualToString:@"sup"])
                    continue;
                NSString *cls = [[(DOMElement *)child getAttribute:@"class"] lowercaseString] ?: @"";
                NSString *childText = [[child textString] stringByRemovingSurroundingWhitespaceAndNewlines] ?: @"";
                // Skip CNKI title badges such as 网络首发 / 增强出版 / 优先出版 / 附视频 / 附数据
                if ([childText isEqualToString:@"网络首发"] ||
                    [childText isEqualToString:@"增强出版"] ||
                    [childText isEqualToString:@"优先出版"] ||
                    [childText isEqualToString:@"附视频"] ||
                    [childText isEqualToString:@"附数据"] ||
                    [childText isEqualToString:@"录用定稿"] ||
                    [childText isEqualToString:@"开放获取"] ||
                    [childText isEqualToString:@"OA"] ||
                    [cls containsString:@"marktip"] ||
                    [cls containsString:@"video"] ||
                    [cls containsString:@"badge"])
                    continue;
                [buffer appendString:[self cleanTextFromHeadingOrAuthorNode:child strippingTrailingNumbers:NO] ?: @""];
            }
        }
    }
    NSString *result = [[buffer stringByCollapsingWhitespaceAndNewlines] stringByRemovingSurroundingWhitespaceAndNewlines];
    if (stripNumbers && [result length] > 1) {
        NSRegularExpression *re = [NSRegularExpression regularExpressionWithPattern:@"[0-9,，\\s]+$" options:0 error:NULL];
        NSString *stripped = [re stringByReplacingMatchesInString:result options:0 range:NSMakeRange(0, [result length]) withTemplate:@""];
        if ([stripped length] > 0)
            result = stripped;
    }
    return [result length] > 0 ? result : nil;
}

+ (nullable NSString *)cleanCNKITitle:(nullable NSString *)rawTitle {
    if ([NSString isEmptyString:rawTitle])
        return nil;
    NSString *title = [[rawTitle stringByCollapsingWhitespaceAndNewlines] stringByRemovingSurroundingWhitespaceAndNewlines];
    static NSRegularExpression *trailingBadgeRe = nil;
    static NSRegularExpression *leadingBadgeRe = nil;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        trailingBadgeRe = [NSRegularExpression regularExpressionWithPattern:@"(?:\\s*[（(\\[【]?\\s*(?:附视频|附数据|网络首发|增强出版|优先出版|录用定稿|开放获取)\\s*[）)\\]】]?)+$" options:0 error:NULL];
        leadingBadgeRe = [NSRegularExpression regularExpressionWithPattern:@"^(?:[（(\\[【]?\\s*(?:网络首发|增强出版|优先出版|附视频|附数据|录用定稿|开放获取)\\s*[）)\\]】]?\\s*)+" options:0 error:NULL];
    });
    title = [trailingBadgeRe stringByReplacingMatchesInString:title options:0 range:NSMakeRange(0, [title length]) withTemplate:@""];
    title = [leadingBadgeRe stringByReplacingMatchesInString:title options:0 range:NSMakeRange(0, [title length]) withTemplate:@""];
    title = [title stringByRemovingSurroundingWhitespaceAndNewlines];
    return [title length] > 0 ? title : nil;
}

#pragma mark - Jasminum CNKI Pages & Citation Helpers

+ (nullable NSString *)normalizeCNKIPages:(nullable NSString *)value {
    if ([NSString isEmptyString:value])
        return nil;
    NSString *normalized = [value precomposedStringWithCompatibilityMapping];
    NSCharacterSet *dashSet = [NSCharacterSet characterSetWithCharactersInString:@"\u2013\u2014\u2212"];
    normalized = [[normalized componentsSeparatedByCharactersInSet:dashSet] componentsJoinedByString:@"-"];
    normalized = [[normalized componentsSeparatedByCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]] componentsJoinedByString:@""];
    
    static NSRegularExpression *validPagesRegex = nil;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        validPagesRegex = [NSRegularExpression regularExpressionWithPattern:@"^\\d+(?:-\\d+)?(?:\\+\\d+(?:-\\d+)?)*$" options:0 error:NULL];
    });
    if ([validPagesRegex numberOfMatchesInString:normalized options:0 range:NSMakeRange(0, [normalized length])] == 0)
        return nil;
    return normalized;
}

+ (nullable NSString *)supplementaryCNKIPagesWithCurrent:(nullable NSString *)current candidate:(nullable NSString *)candidate {
    NSString *normalizedCandidate = [self normalizeCNKIPages:candidate];
    if (normalizedCandidate == nil || [normalizedCandidate containsString:@"+"] == NO)
        return nil;
    NSRange plusRange = [normalizedCandidate rangeOfString:@"+"];
    NSString *mainPages = [normalizedCandidate substringToIndex:plusRange.location];
    NSString *trimmedCurrent = [current stringByRemovingSurroundingWhitespaceAndNewlines];
    if ([NSString isEmptyString:trimmedCurrent] || [[self normalizeCNKIPages:trimmedCurrent] isEqualToString:mainPages])
        return normalizedCandidate;
    return nil;
}

+ (nullable NSString *)extractCNKIPagesFromCitation:(nullable NSString *)citation {
    if ([NSString isEmptyString:citation])
        return nil;
    static NSRegularExpression *htmlTagRegex = nil;
    static NSRegularExpression *citationPagesRegex = nil;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        htmlTagRegex = [NSRegularExpression regularExpressionWithPattern:@"<[^>]*>" options:0 error:NULL];
        // Direct port of Jasminum cnkiPages.ts extractCNKIPagesFromCitation regex
        citationPagesRegex = [NSRegularExpression regularExpressionWithPattern:@"[,，.。]\\s*\\d{4}\\s*(?:[,，]\\s*\\d+)?\\s*(?:\\([\\w\\s-]+\\))?\\s*[:：]\\s*(\\d+(?:\\s*[-–—−]\\s*\\d+)?(?:\\s*\\+\\s*\\d+(?:\\s*[-–—−]\\s*\\d+)?)*)\\s*(?:[.。]|$)" options:NSRegularExpressionUseUnicodeWordBoundaries error:NULL];
    });
    NSString *text = [htmlTagRegex stringByReplacingMatchesInString:citation options:0 range:NSMakeRange(0, [citation length]) withTemplate:@" "];
    text = [text precomposedStringWithCompatibilityMapping];
    text = [[text stringByCollapsingWhitespaceAndNewlines] stringByRemovingSurroundingWhitespaceAndNewlines];
    
    NSTextCheckingResult *match = [citationPagesRegex firstMatchInString:text options:0 range:NSMakeRange(0, [text length])];
    if (match && [match numberOfRanges] > 1) {
        NSRange range = [match rangeAtIndex:1];
        if (range.location != NSNotFound)
            return [self normalizeCNKIPages:[text substringWithRange:range]];
    }
    return nil;
}

+ (nullable NSString *)extractCNKISchoolFromCitation:(nullable NSString *)citation {
    if ([NSString isEmptyString:citation])
        return nil;
    static NSRegularExpression *htmlTagRegex = nil;
    static NSRegularExpression *schoolRegex = nil;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        htmlTagRegex = [NSRegularExpression regularExpressionWithPattern:@"<[^>]*>" options:0 error:NULL];
        // Matches GB/T 7714 dissertation citation: [D]. 北京: 清华大学, 2024. or [D]. 清华大学, 2024.
        schoolRegex = [NSRegularExpression regularExpressionWithPattern:@"\\[D\\]\\s*[.。]\\s*(?:[^:：,，.。]+[:：]\\s*)?([^,，.。\\r\\n]+?)\\s*[,，]\\s*\\d{4}" options:0 error:NULL];
    });
    NSString *text = [htmlTagRegex stringByReplacingMatchesInString:citation options:0 range:NSMakeRange(0, [citation length]) withTemplate:@" "];
    text = [[text precomposedStringWithCompatibilityMapping] stringByCollapsingWhitespaceAndNewlines];
    NSTextCheckingResult *match = [schoolRegex firstMatchInString:text options:0 range:NSMakeRange(0, [text length])];
    if (match && [match numberOfRanges] > 1) {
        NSRange range = [match rangeAtIndex:1];
        if (range.location != NSNotFound) {
            NSString *school = [[text substringWithRange:range] stringByRemovingSurroundingWhitespaceAndNewlines];
            return [school length] > 0 ? school : nil;
        }
    }
    return nil;
}

+ (nullable NSString *)extractCNKIPagesFromDOMDocument:(DOMDocument *)domDoc {
    DOMElement *root = [domDoc documentElement];
    if (root == nil)
        return nil;
    
    NSMutableArray<NSString *> *candidates = [NSMutableArray array];
    
    DOMNode *metaPages = [root singleNodeForXPath:@".//head/meta[@name='citation_pages']"];
    NSString *metaContent = [metaPages stringValueOfAttribute:@"content"];
    if ([NSString isEmptyString:metaContent] == NO)
        [candidates addObject:metaContent];
    
    static NSRegularExpression *labelRegex = nil;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        labelRegex = [NSRegularExpression regularExpressionWithPattern:@"^(?:页码|Pages?)\\s*[:：]\\s*(.+)$" options:NSRegularExpressionCaseInsensitive error:NULL];
    });
    
    NSArray<DOMNode *> *spans = [root nodesForXPath:@".//*[contains(concat(' ',normalize-space(@class),' '),' total-inform ')]/span"];
    for (DOMNode *span in spans) {
        NSString *txt = [[span textString] stringByRemovingSurroundingWhitespaceAndNewlines];
        if ([txt length] == 0)
            continue;
        NSTextCheckingResult *match = [labelRegex firstMatchInString:txt options:0 range:NSMakeRange(0, [txt length])];
        if (match && [match numberOfRanges] > 1) {
            NSString *val = [txt substringWithRange:[match rangeAtIndex:1]];
            if ([val length] > 0)
                [candidates addObject:val];
        }
    }
    
    DOMNode *topTip = [root singleNodeForXPath:@".//*[contains(concat(' ',normalize-space(@class),' '),' top-tip ')]"];
    NSString *tipPages = [self extractCNKIPagesFromCitation:[topTip textString]];
    if (tipPages)
        [candidates addObject:tipPages];
    
    NSMutableArray<NSString *> *normalizedList = [NSMutableArray array];
    for (NSString *raw in candidates) {
        NSString *norm = [self normalizeCNKIPages:raw];
        if (norm)
            [normalizedList addObject:norm];
    }
    for (NSString *norm in normalizedList) {
        if ([norm containsString:@"+"])
            return norm;
    }
    return [normalizedList firstObject];
}

#pragma mark - DOM Extraction (Export Targets & Fallback BibItems)

- (NSURL *)exportEndpointURL {
    DOMElement *root = [[self domDocument] documentElement];
    DOMNode *exportURLNode = [root singleNodeForXPath:@".//input[@id='export-url']"];
    NSString *customExportURL = [[exportURLNode stringValueOfAttribute:@"value"] stringByRemovingSurroundingWhitespaceAndNewlines];
    if ([NSString isEmptyString:customExportURL] == NO) {
        NSURL *resolved = [NSURL URLWithString:customExportURL relativeToURL:[self URL]];
        if (resolved)
            return [resolved absoluteURL];
    }
    
    NSURL *pageURL = [self URL];
    NSString *host = [[pageURL host] lowercaseString] ?: @"";
    if ([host containsString:@"oversea.cnki.net"]) {
        return [NSURL URLWithString:BDSKCNKIOverseaExportAPIURL];
    }
    if ([host isEqualToString:@"kns.cnki.net"] || ([pageURL hasDomain:@"cnki.net"] == NO && [host containsString:@"cnki"])) {
        // Direct kns.cnki.net or campus WebVPN domain: resolve relative to current origin so cookies/proxy match
        return [[NSURL URLWithString:@"/dm8/API/GetExport" relativeToURL:pageURL] absoluteURL];
    }
    return [NSURL URLWithString:BDSKCNKIDefaultExportAPIURL];
}

- (NSString *)uniplatformString {
    NSDictionary<NSString *, NSString *> *params = [[self class] queryParametersFromURLString:[[self URL] absoluteString]];
    NSString *platform = [params objectForKey:@"uniplatform"];
    return [NSString isEmptyString:platform] ? @"NZKPT" : platform;
}

- (nullable NSString *)detailPageExportID {
    DOMElement *root = [[self domDocument] documentElement];
    if (root == nil)
        return nil;
    
    // 1. Modern CNKI detail hidden input #export-id
    NSString *exportID = [[[root singleNodeForXPath:@".//input[@id='export-id']"] stringValueOfAttribute:@"value"] stringByRemovingSurroundingWhitespaceAndNewlines];
    if ([NSString isEmptyString:exportID] == NO)
        return exportID;
    
    // 2. CNKI AI link cid parameter (used by Jasminum searchSnapshot)
    NSString *aiHref = [[root singleNodeForXPath:@".//li[contains(concat(' ',normalize-space(@class),' '),' btn-cnki-ai ')]/a"] stringValueOfAttribute:@"href"];
    if ([NSString isEmptyString:aiHref] == NO) {
        NSString *cid = [[[self class] queryParametersFromURLString:aiHref] objectForKey:@"cid"];
        if ([NSString isEmptyString:cid] == NO)
            return cid;
    }
    
    // 3. Classic hidden inputs #paramdbname and #paramfilename
    NSString *dbname = [[[root singleNodeForXPath:@".//input[@id='paramdbname']"] stringValueOfAttribute:@"value"] stringByRemovingSurroundingWhitespaceAndNewlines];
    NSString *filename = [[[root singleNodeForXPath:@".//input[@id='paramfilename']"] stringValueOfAttribute:@"value"] stringByRemovingSurroundingWhitespaceAndNewlines];
    if ([NSString isEmptyString:dbname] == NO && [NSString isEmptyString:filename] == NO)
        return [NSString stringWithFormat:@"%@!%@!1!0", dbname, filename];
    
    // 4. Note button href parameters (used by Jasminum searchSnapshot)
    NSString *noteHref = [[root singleNodeForXPath:@".//li[contains(concat(' ',normalize-space(@class),' '),' btn-note ')]/a"] stringValueOfAttribute:@"href"];
    if ([NSString isEmptyString:noteHref] == NO) {
        NSDictionary<NSString *, NSString *> *noteParams = [[self class] queryParametersFromURLString:noteHref];
        NSString *tName = [noteParams objectForKey:@"tablename"] ?: [noteParams objectForKey:@"dbname"] ?: [noteParams objectForKey:@"dbcode"];
        NSString *fName = [noteParams objectForKey:@"filename"];
        if ([NSString isEmptyString:tName] == NO && [NSString isEmptyString:fName] == NO)
            return [NSString stringWithFormat:@"%@!%@!1!0", tName, fName];
    }
    
    // 5. URL query parameters (e.g. detail.aspx?dbcode=CJFQ&dbname=CJFDLAST2024&filename=...)
    NSDictionary<NSString *, NSString *> *urlParams = [[self class] queryParametersFromURLString:[[self URL] absoluteString]];
    NSString *uDb = [urlParams objectForKey:@"dbname"] ?: [urlParams objectForKey:@"tablename"] ?: [urlParams objectForKey:@"dbcode"];
    NSString *uFile = [urlParams objectForKey:@"filename"];
    if ([NSString isEmptyString:uDb] == NO && [NSString isEmptyString:uFile] == NO)
        return [NSString stringWithFormat:@"%@!%@!1!0", uDb, uFile];
    
    return nil;
}

- (nullable BibItem *)detailPageFallbackItemWithPages:(nullable NSString *)domPages {
    DOMElement *root = [[self domDocument] documentElement];
    if (root == nil)
        return nil;
    
    NSString *title = [[[root singleNodeForXPath:@".//head/meta[@name='citation_title']"] stringValueOfAttribute:@"content"] stringByRemovingSurroundingWhitespaceAndNewlines];
    if ([NSString isEmptyString:title]) {
        DOMNode *h1Node = [root singleNodeForXPath:@".//*[contains(concat(' ',normalize-space(@class),' '),' wx-tit ')]//h1"];
        title = [[self class] cleanTextFromHeadingOrAuthorNode:h1Node strippingTrailingNumbers:NO];
    }
    title = [[self class] cleanCNKITitle:title];
    if ([NSString isEmptyString:title])
        return nil;
    
    NSMutableDictionary<NSString *, NSString *> *pubFields = [NSMutableDictionary dictionary];
    [pubFields setObject:title forKey:BDSKTitleString];
    
    // Authors
    NSMutableArray<NSString *> *authors = [NSMutableArray array];
    NSArray<DOMNode *> *metaAuthors = [root nodesForXPath:@".//head/meta[@name='citation_author']"];
    for (DOMNode *mNode in metaAuthors) {
        NSString *a = [[mNode stringValueOfAttribute:@"content"] stringByRemovingSurroundingWhitespaceAndNewlines];
        if ([a length] > 0 && [authors containsObject:a] == NO)
            [authors addObject:a];
    }
    if ([authors count] == 0) {
        NSArray<DOMNode *> *authorNodes = [root nodesForXPath:@".//*[@id='authorpart']//a"];
        if ([authorNodes count] == 0)
            authorNodes = [root nodesForXPath:@".//*[contains(concat(' ',normalize-space(@class),' '),' wx-tit ')]//*[contains(@class,'author') and not(@id='auorg')]//a"];
        for (DOMNode *aNode in authorNodes) {
            NSString *a = [[self class] cleanTextFromHeadingOrAuthorNode:aNode strippingTrailingNumbers:YES];
            if ([a length] > 0 && [authors containsObject:a] == NO)
                [authors addObject:a];
        }
    }
    if ([authors count] > 0)
        [pubFields setObject:[authors componentsJoinedByString:@" and "] forKey:BDSKAuthorString];
    
    // Determine document type & container (Journal / Thesis / Conference)
    NSString *pubType = BDSKArticleString;
    NSString *topTipText = [[[root singleNodeForXPath:@".//*[contains(concat(' ',normalize-space(@class),' '),' top-tip ')]"] textString] stringByCollapsingWhitespaceAndNewlines] ?: @"";
    NSString *docSummaryText = [[[root singleNodeForXPath:@".//*[contains(concat(' ',normalize-space(@class),' '),' brief ')]"] textString] stringByCollapsingWhitespaceAndNewlines] ?: @"";
    NSString *urlString = [[self URL] absoluteString] ?: @"";
    
    if ([urlString rangeOfString:@"CDFD" options:NSCaseInsensitiveSearch].location != NSNotFound ||
        [docSummaryText containsString:@"博士"]) {
        pubType = BDSKPhDThesisString;
    } else if ([urlString rangeOfString:@"CMFD" options:NSCaseInsensitiveSearch].location != NSNotFound ||
               [docSummaryText containsString:@"硕士"]) {
        pubType = BDSKMastersThesisString;
    } else if ([urlString rangeOfString:@"CDMD" options:NSCaseInsensitiveSearch].location != NSNotFound) {
        pubType = BDSKPhDThesisString;
    } else if ([urlString rangeOfString:@"CIPD" options:NSCaseInsensitiveSearch].location != NSNotFound) {
        pubType = BDSKInproceedingsString;
    }
    
    NSString *journal = [[[root singleNodeForXPath:@".//head/meta[@name='citation_journal_title']"] stringValueOfAttribute:@"content"] stringByRemovingSurroundingWhitespaceAndNewlines];
    NSArray<DOMNode *> *tipLinks = [root nodesForXPath:@".//*[contains(concat(' ',normalize-space(@class),' '),' top-tip ')]//a"];
    NSString *firstTipLink = [[[tipLinks firstObject] textString] stringByRemovingSurroundingWhitespaceAndNewlines];
    if ([ firstTipLink hasSuffix:@"."] || [firstTipLink hasSuffix:@"。"])
        firstTipLink = [firstTipLink substringToIndex:[firstTipLink length] - 1];
    
    if ([pubType isEqualToString:BDSKPhDThesisString] || [pubType isEqualToString:BDSKMastersThesisString]) {
        NSString *school = firstTipLink ?: [[self class] extractCNKISchoolFromCitation:topTipText];
        if ([NSString isEmptyString:school] == NO)
            [pubFields setObject:school forKey:BDSKSchoolString];
    } else if ([pubType isEqualToString:BDSKInproceedingsString]) {
        if ([NSString isEmptyString:journal] == NO || [NSString isEmptyString:firstTipLink] == NO)
            [pubFields setObject:(journal ?: firstTipLink) forKey:BDSKBooktitleString];
    } else {
        if ([NSString isEmptyString:journal] == NO || [NSString isEmptyString:firstTipLink] == NO)
            [pubFields setObject:(journal ?: firstTipLink) forKey:BDSKJournalString];
    }
    
    // Date / Year / Volume / Issue
    NSString *dateStr = [[[root singleNodeForXPath:@".//head/meta[@name='citation_date' or @name='citation_publication_date']"] stringValueOfAttribute:@"content"] stringByRemovingSurroundingWhitespaceAndNewlines];
    if ([NSString isEmptyString:dateStr] == NO) {
        [pubFields setObject:dateStr forKey:BDSKDateString];
        NSRegularExpression *yearRe = [NSRegularExpression regularExpressionWithPattern:@"(19|20)\\d{2}" options:0 error:NULL];
        NSTextCheckingResult *ym = [yearRe firstMatchInString:dateStr options:0 range:NSMakeRange(0, [dateStr length])];
        if (ym)
            [pubFields setObject:[dateStr substringWithRange:[ym range]] forKey:BDSKYearString];
    } else if ([NSString isEmptyString:topTipText] == NO) {
        NSRegularExpression *yvRe = [NSRegularExpression regularExpressionWithPattern:@"((?:19|20)\\d{2})\\s*(?:[,，]\\s*(\\d+))?\\s*(?:\\(\\s*([0-9A-Za-z-]+)\\s*\\))?" options:0 error:NULL];
        NSTextCheckingResult *m = [yvRe firstMatchInString:topTipText options:0 range:NSMakeRange(0, [topTipText length])];
        if (m) {
            [pubFields setObject:[topTipText substringWithRange:[m rangeAtIndex:1]] forKey:BDSKYearString];
            if ([m rangeAtIndex:2].location != NSNotFound)
                [pubFields setObject:[topTipText substringWithRange:[m rangeAtIndex:2]] forKey:BDSKVolumeString];
            if ([m rangeAtIndex:3].location != NSNotFound)
                [pubFields setObject:[topTipText substringWithRange:[m rangeAtIndex:3]] forKey:BDSKNumberString];
        }
    }
    
    NSString *metaVol = [[[root singleNodeForXPath:@".//head/meta[@name='citation_volume']"] stringValueOfAttribute:@"content"] stringByRemovingSurroundingWhitespaceAndNewlines];
    if ([NSString isEmptyString:metaVol] == NO)
        [pubFields setObject:metaVol forKey:BDSKVolumeString];
    NSString *metaIssue = [[[root singleNodeForXPath:@".//head/meta[@name='citation_issue']"] stringValueOfAttribute:@"content"] stringByRemovingSurroundingWhitespaceAndNewlines];
    if ([NSString isEmptyString:metaIssue] == NO)
        [pubFields setObject:metaIssue forKey:BDSKNumberString];
    if ([NSString isEmptyString:domPages] == NO)
        [pubFields setObject:domPages forKey:BDSKPagesString];
    
    // Abstract
    NSString *abstractText = [[[root singleNodeForXPath:@".//*[@id='ChDivSummary']"] textString] stringByRemovingSurroundingWhitespaceAndNewlines];
    if ([NSString isEmptyString:abstractText])
        abstractText = [[[root singleNodeForXPath:@".//*[contains(concat(' ',normalize-space(@class),' '),' abstract-text ')]"] textString] stringByRemovingSurroundingWhitespaceAndNewlines];
    if ([NSString isEmptyString:abstractText] == NO)
        [pubFields setObject:abstractText forKey:BDSKAbstractString];
    
    // Keywords
    NSArray<DOMNode *> *kwNodes = [root nodesForXPath:@".//*[contains(concat(' ',normalize-space(@class),' '),' keywords ')]//a"];
    if ([kwNodes count] > 0) {
        NSMutableArray<NSString *> *kws = [NSMutableArray array];
        NSCharacterSet *trimKwSet = [NSCharacterSet characterSetWithCharactersInString:@";；,， \t\r\n"];
        for (DOMNode *kwNode in kwNodes) {
            NSString *kw = [[kwNode textString] stringByTrimmingCharactersInSet:trimKwSet];
            if ([kw length] > 0 && [kws containsObject:kw] == NO)
                [kws addObject:kw];
        }
        if ([kws count] > 0) {
            NSString *sep = [[NSUserDefaults standardUserDefaults] stringForKey:BDSKDefaultGroupFieldSeparatorKey] ?: @"; ";
            [pubFields setObject:[kws componentsJoinedByString:sep] forKey:BDSKKeywordsString];
        }
    }
    
    // DOI
    NSString *doi = [[[root singleNodeForXPath:@".//head/meta[@name='citation_doi']"] stringValueOfAttribute:@"content"] stringByRemovingSurroundingWhitespaceAndNewlines];
    if ([NSString isEmptyString:doi]) {
        DOMNode *doiNode = [root singleNodeForXPath:@".//*[contains(concat(' ',normalize-space(@class),' '),' top-space ')]//*[contains(text(),'DOI')]/.."];
        NSString *doiLine = [doiNode textString];
        if ([NSString isEmptyString:doiLine] == NO) {
            NSRegularExpression *doiRe = [NSRegularExpression regularExpressionWithPattern:@"(10\\.\\d{4,9}/[^\\s\"<>]+)" options:0 error:NULL];
            NSTextCheckingResult *dm = [doiRe firstMatchInString:doiLine options:0 range:NSMakeRange(0, [doiLine length])];
            if (dm) {
                doi = [doiLine substringWithRange:[dm rangeAtIndex:1]];
                while ([doi hasSuffix:@"."] || [doi hasSuffix:@"。"])
                    doi = [doi substringToIndex:[doi length] - 1];
            }
        }
    }
    if ([NSString isEmptyString:doi] == NO)
        [pubFields setObject:doi forKey:BDSKDoiString];
    
    NSMutableArray<NSString *> *urls = [NSMutableArray array];
    if ([NSString isEmptyString:urlString] == NO)
        [urls addObject:urlString];
    if ([NSString isEmptyString:doi] == NO && [BDSKDoiString isRemoteURLField]) {
        NSString *doiURL = [doi containsString:@"://"] ? doi : [@"https://doi.org/" stringByAppendingString:[doi stringByAddingPercentEscapesForPath]];
        if ([urls containsObject:doiURL] == NO)
            [urls addObject:doiURL];
    }
    
    return [[BibItem alloc] initWithType:pubType citeKey:nil pubFields:pubFields URLStrings:urls];
}

- (NSArray<NSDictionary<NSString *, id> *> *)searchTableContextsAndFallbackItems:(NSMutableArray<BibItem *> *)noExportFallbackItems {
    DOMElement *root = [[self domDocument] documentElement];
    if (root == nil)
        return @[];
    
    NSArray<DOMNode *> *rows = [root nodesForXPath:@".//table[contains(concat(' ',normalize-space(@class),' '),' result-table-list ')]/tbody/tr"];
    if ([rows count] == 0)
        rows = [root nodesForXPath:@".//table[contains(concat(' ',normalize-space(@class),' '),' result-table-list ')]//tr[td]"];
    if ([rows count] == 0)
        return @[];
    
    NSMutableArray<NSDictionary<NSString *, id> *> *contexts = [NSMutableArray arrayWithCapacity:[rows count]];
    NSURL *baseURL = [self URL];
    
    for (DOMNode *row in rows) {
        // Export ID from checkbox or data-dbname/data-filename
        NSString *exportID = [[[row singleNodeForXPath:@".//input[contains(@class,'cbItem')]"] stringValueOfAttribute:@"value"] stringByRemovingSurroundingWhitespaceAndNewlines];
        if ([NSString isEmptyString:exportID])
            exportID = [[[row singleNodeForXPath:@".//td[contains(@class,'seq')]//input"] stringValueOfAttribute:@"value"] stringByRemovingSurroundingWhitespaceAndNewlines];
        if ([NSString isEmptyString:exportID]) {
            DOMNode *opNode = [row singleNodeForXPath:@".//td[contains(@class,'operat')]//*[@data-dbname]"];
            NSString *dbname = [[opNode stringValueOfAttribute:@"data-dbname"] stringByRemovingSurroundingWhitespaceAndNewlines];
            NSString *filename = [[opNode stringValueOfAttribute:@"data-filename"] stringByRemovingSurroundingWhitespaceAndNewlines];
            if ([NSString isEmptyString:dbname] == NO && [NSString isEmptyString:filename] == NO)
                exportID = [NSString stringWithFormat:@"%@!%@!1!0", dbname, filename];
        }
        
        DOMNode *titleLink = [row singleNodeForXPath:@".//a[contains(@class,'fz14')]"] ?: [row singleNodeForXPath:@".//td[contains(@class,'name')]//a[1]"];
        NSString *title = [[self class] cleanCNKITitle:[[self class] cleanTextFromHeadingOrAuthorNode:titleLink strippingTrailingNumbers:NO]];
        NSString *href = [[titleLink stringValueOfAttribute:@"href"] stringByRemovingSurroundingWhitespaceAndNewlines];
        NSString *itemURLString = nil;
        if ([NSString isEmptyString:href] == NO)
            itemURLString = [[NSURL URLWithString:href relativeToURL:baseURL] absoluteString];
        
        if ([NSString isEmptyString:exportID] && [NSString isEmptyString:href] == NO) {
            NSDictionary<NSString *, NSString *> *linkParams = [[self class] queryParametersFromURLString:href];
            NSString *lDb = [linkParams objectForKey:@"dbname"] ?: [linkParams objectForKey:@"tablename"] ?: [linkParams objectForKey:@"dbcode"];
            NSString *lFile = [linkParams objectForKey:@"filename"];
            if ([NSString isEmptyString:lDb] == NO && [NSString isEmptyString:lFile] == NO)
                exportID = [NSString stringWithFormat:@"%@!%@!1!0", lDb, lFile];
        }
        
        // Construct fallback item for this row
        BibItem *fallbackItem = nil;
        if ([NSString isEmptyString:title] == NO) {
            NSMutableDictionary<NSString *, NSString *> *fields = [NSMutableDictionary dictionary];
            [fields setObject:title forKey:BDSKTitleString];
            
            NSArray<DOMNode *> *authorLinks = [row nodesForXPath:@".//td[contains(@class,'author')]//a"];
            NSMutableArray<NSString *> *authors = [NSMutableArray array];
            for (DOMNode *aNode in authorLinks) {
                NSString *a = [[self class] cleanTextFromHeadingOrAuthorNode:aNode strippingTrailingNumbers:YES];
                if ([a length] > 0)
                    [authors addObject:a];
            }
            if ([authors count] == 0) {
                NSString *rawAuthors = [[[row singleNodeForXPath:@".//td[contains(@class,'author')]"] textString] stringByRemovingSurroundingWhitespaceAndNewlines];
                if ([NSString isEmptyString:rawAuthors] == NO) {
                    NSArray<NSString *> *parts = [rawAuthors componentsSeparatedByCharactersInSet:[NSCharacterSet characterSetWithCharactersInString:@";；,，"]];
                    for (NSString *p in parts) {
                        NSString *trimmed = [p stringByRemovingSurroundingWhitespaceAndNewlines];
                        if ([trimmed length] > 0)
                            [authors addObject:trimmed];
                    }
                }
            }
            if ([authors count] > 0)
                [fields setObject:[authors componentsJoinedByString:@" and "] forKey:BDSKAuthorString];
            
            NSString *source = [[[row singleNodeForXPath:@".//td[contains(@class,'source')]"] textString] stringByRemovingSurroundingWhitespaceAndNewlines];
            NSString *dataType = [[[row singleNodeForXPath:@".//td[contains(@class,'data')]"] textString] stringByRemovingSurroundingWhitespaceAndNewlines] ?: @"";
            NSString *pubType = BDSKArticleString;
            if ([dataType containsString:@"博士"]) {
                pubType = BDSKPhDThesisString;
                if ([NSString isEmptyString:source] == NO)
                    [fields setObject:source forKey:BDSKSchoolString];
            } else if ([dataType containsString:@"硕士"]) {
                pubType = BDSKMastersThesisString;
                if ([NSString isEmptyString:source] == NO)
                    [fields setObject:source forKey:BDSKSchoolString];
            } else if ([dataType containsString:@"会议"]) {
                pubType = BDSKInproceedingsString;
                if ([NSString isEmptyString:source] == NO)
                    [fields setObject:source forKey:BDSKBooktitleString];
            } else {
                if ([NSString isEmptyString:source] == NO)
                    [fields setObject:source forKey:BDSKJournalString];
            }
            
            NSString *dateText = [[[row singleNodeForXPath:@".//td[contains(@class,'date')]"] textString] stringByRemovingSurroundingWhitespaceAndNewlines];
            if ([NSString isEmptyString:dateText] == NO) {
                [fields setObject:dateText forKey:BDSKDateString];
                if ([dateText length] >= 4) {
                    NSString *yr = [dateText substringToIndex:4];
                    if ([yr rangeOfCharacterFromSet:[[NSCharacterSet decimalDigitCharacterSet] invertedSet]].location == NSNotFound)
                        [fields setObject:yr forKey:BDSKYearString];
                }
            }
            
            NSArray<NSString *> *urls = [NSString isEmptyString:itemURLString] ? @[] : @[itemURLString];
            fallbackItem = [[BibItem alloc] initWithType:pubType citeKey:nil pubFields:fields URLStrings:urls];
        }
        
        if ([NSString isEmptyString:exportID] == NO) {
            NSMutableDictionary<NSString *, id> *ctx = [NSMutableDictionary dictionary];
            [ctx setObject:exportID forKey:@"exportID"];
            if (itemURLString)
                [ctx setObject:itemURLString forKey:@"url"];
            if (title)
                [ctx setObject:title forKey:@"title"];
            if (fallbackItem)
                [ctx setObject:fallbackItem forKey:@"fallbackItem"];
            [contexts addObject:ctx];
        } else if (fallbackItem != nil) {
            [noExportFallbackItems addObject:fallbackItem];
        }
    }
    return contexts;
}

- (void)assignSuggestedCiteKeysToItems:(NSArray<BibItem *> *)items {
    if ([items count] == 0)
        return;
    
    id del = [self delegate];
    id<BDSKOwner> targetOwner = nil;
    if ([del isKindOfClass:[BDSKGroup class]])
        targetOwner = (id<BDSKOwner>)[(BDSKGroup *)del document] ?: del;
    else
        targetOwner = del;
    
    NSMutableSet<NSString *> *usedKeys = [NSMutableSet set];
    for (BibItem *existing in [del publications]) {
        NSString *existingKey = [existing citeKey];
        if ([NSString isEmptyString:existingKey] == NO)
            [usedKeys addObject:existingKey];
    }
    
    for (BibItem *item in items) {
        if ([item hasEmptyOrDefaultCiteKey] == NO) {
            [usedKeys addObject:[item citeKey]];
            continue;
        }
        [item setOwner:targetOwner];
        NSString *baseKey = [item suggestedCiteKey];
        if ([baseKey hasPrefix:@":"])
            baseKey = [@"cnki" stringByAppendingString:baseKey];
        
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

- (void)deliverFoundItems:(NSArray<BibItem *> *)items {
    if ([items count] == 0)
        return;
    [self assignSuggestedCiteKeysToItems:items];
    [[self delegate] webParser:self didFindItems:items];
}

- (void)enqueueExportDownloadForContexts:(NSArray<NSDictionary<NSString *, id> *> *)contexts {
    if ([contexts count] == 0)
        return;
    
    NSArray<NSString *> *exportIDs = [contexts valueForKey:@"exportID"];
    NSString *joinedIDs = [exportIDs componentsJoinedByString:@","];
    NSString *encodedFilename = [[self class] formURLEncodedString:joinedIDs];
    NSString *encodedPlatform = [[self class] formURLEncodedString:[self uniplatformString]];
    NSString *encodedFormat = [[self class] formURLEncodedString:@"GBTREFER,EndNote"];
    
    NSString *postBody = [NSString stringWithFormat:@"filename=%@&uniplatform=%@&displaymode=%@", encodedFilename, encodedPlatform, encodedFormat];
    
    NSURL *apiURL = [self exportEndpointURL];
    NSMutableURLRequest *request = [NSMutableURLRequest requestWithURL:apiURL cachePolicy:NSURLRequestReloadIgnoringLocalCacheData timeoutInterval:20.0];
    [request setHTTPMethod:@"POST"];
    [request setValue:@"application/x-www-form-urlencoded; charset=UTF-8" forHTTPHeaderField:@"Content-Type"];
    [request setValue:@"application/json, text/plain, */*; q=0.01" forHTTPHeaderField:@"Accept"];
    [request setValue:@"XMLHttpRequest" forHTTPHeaderField:@"X-Requested-With"];
    
    NSURL *pageURL = [self URL];
    if (pageURL) {
        [request setValue:[pageURL absoluteString] forHTTPHeaderField:@"Referer"];
        if ([pageURL scheme] && [pageURL host]) {
            NSString *origin = [NSString stringWithFormat:@"%@://%@", [pageURL scheme], [pageURL host]];
            [request setValue:origin forHTTPHeaderField:@"Origin"];
        }
    }
    [request setHTTPBody:[postBody dataUsingEncoding:NSUTF8StringEncoding]];
    
    [self addDownloadWithRequest:request contextInfo:contexts];
}

- (BOOL)dispatchExportsOrFallbackAllowingWait:(BOOL)allowWait {
    NSURL *pageURL = [self URL];
    BOOL isOversea = [[[pageURL host] lowercaseString] containsString:@"oversea.cnki.net"];
    
    // 1. Check search / list table first
    NSMutableArray<BibItem *> *noExportItems = [NSMutableArray array];
    NSArray<NSDictionary<NSString *, id> *> *tableContexts = [self searchTableContextsAndFallbackItems:noExportItems];
    if ([tableContexts count] > 0 || [noExportItems count] > 0) {
        waitingForDOM = NO;
        if ([noExportItems count] > 0)
            [self deliverFoundItems:noExportItems];
        if ([tableContexts count] > 0 && isOversea == NO) {
            [self enqueueExportDownloadForContexts:tableContexts];
        } else if ([tableContexts count] > 0) {
            // Oversea CNKI list fallback
            NSMutableArray<BibItem *> *overseaItems = [NSMutableArray array];
            for (NSDictionary<NSString *, id> *ctx in tableContexts) {
                BibItem *fb = [ctx objectForKey:@"fallbackItem"];
                if (fb)
                    [overseaItems addObject:fb];
            }
            if ([overseaItems count] > 0)
                [self deliverFoundItems:overseaItems];
            if ([self finishedStarting])
                [[self delegate] webParser:self didFinishWithSuccess:([overseaItems count] + [noExportItems count] > 0) error:nil];
        } else if ([self finishedStarting]) {
            [[self delegate] webParser:self didFinishWithSuccess:([noExportItems count] > 0) error:nil];
        }
        return YES;
    }
    
    // 2. Check single article detail page
    NSString *domPages = [[self class] extractCNKIPagesFromDOMDocument:[self domDocument]];
    NSString *detailExportID = [self detailPageExportID];
    BibItem *detailFallback = [self detailPageFallbackItemWithPages:domPages];
    
    if ([NSString isEmptyString:detailExportID] == NO && isOversea == NO) {
        waitingForDOM = NO;
        NSMutableDictionary<NSString *, id> *ctx = [NSMutableDictionary dictionary];
        [ctx setObject:detailExportID forKey:@"exportID"];
        if (pageURL)
            [ctx setObject:[pageURL absoluteString] forKey:@"url"];
        if (domPages)
            [ctx setObject:domPages forKey:@"domPages"];
        if (detailFallback)
            [ctx setObject:detailFallback forKey:@"fallbackItem"];
        [self enqueueExportDownloadForContexts:@[ctx]];
        return YES;
    }
    
    if (detailFallback != nil && (isOversea || allowWait == NO || domPollAttempts >= 2)) {
        waitingForDOM = NO;
        [self deliverFoundItems:@[detailFallback]];
        if ([self finishedStarting])
            [[self delegate] webParser:self didFinishWithSuccess:YES error:nil];
        return YES;
    }
    
    if (allowWait) {
        [self startDOMPolling];
        return NO;
    }
    
    return NO;
}

#pragma mark - Download Completion & Fallback Handling

- (void)downloadDidFinish:(BDSKCitationDownload *)download {
    NSArray<BibItem *> *items = nil;
    NSError *error = [download error];
    
    if (error == nil)
        items = [self itemsFromDownload:download error:&error];
    
    // If GetExport failed (e.g. HTTP 403 / WAF captcha / network error), degrade gracefully to DOM fallback items
    if ([items count] == 0) {
        id ctxObj = [download contextInfo];
        if ([ctxObj isKindOfClass:[NSArray class]]) {
            NSMutableArray<BibItem *> *fallbackItems = [NSMutableArray array];
            for (id elem in (NSArray *)ctxObj) {
                if ([elem isKindOfClass:[NSDictionary class]]) {
                    BibItem *fb = [(NSDictionary *)elem objectForKey:@"fallbackItem"];
                    if (fb)
                        [fallbackItems addObject:fb];
                }
            }
            if ([fallbackItems count] > 0) {
                [self deliverFoundItems:fallbackItems];
                [downloads removeObject:download];
                BOOL success = YES;
                if ([self canFinishWithItems:fallbackItems success:&success])
                    [[self delegate] webParser:self didFinishWithSuccess:success error:nil];
                return;
            }
        }
    }
    
    if ([items count] > 0) {
        [self deliverFoundItems:items];
        [downloads removeObject:download];
        BOOL success = YES;
        if ([self canFinishWithItems:items success:&success])
            [[self delegate] webParser:self didFinishWithSuccess:success error:nil];
        return;
    }
    
    [super downloadDidFinish:download];
}

- (nullable NSArray<BibItem *> *)itemsFromDownload:(BDSKCitationDownload *)download error:(NSError **)outError {
    NSData *data = [download data];
    if ([data length] == 0)
        return nil;
    NSArray<NSDictionary<NSString *, id> *> *contexts = nil;
    if ([[download contextInfo] isKindOfClass:[NSArray class]])
        contexts = [download contextInfo];
    return [[self class] itemsFromExportJSONData:data contexts:contexts error:outError];
}

#pragma mark - GetExport JSON & EndNote Parser

+ (NSString *)stringByUnescapingBasicHTMLEntities:(NSString *)input {
    if ([NSString isEmptyString:input])
        return input;
    NSMutableString *str = [input mutableCopy];
    [str replaceOccurrencesOfString:@"&nbsp;" withString:@" " options:NSCaseInsensitiveSearch range:NSMakeRange(0, [str length])];
    [str replaceOccurrencesOfString:@"&lt;" withString:@"<" options:NSCaseInsensitiveSearch range:NSMakeRange(0, [str length])];
    [str replaceOccurrencesOfString:@"&gt;" withString:@">" options:NSCaseInsensitiveSearch range:NSMakeRange(0, [str length])];
    [str replaceOccurrencesOfString:@"&quot;" withString:@"\"" options:NSCaseInsensitiveSearch range:NSMakeRange(0, [str length])];
    [str replaceOccurrencesOfString:@"&#39;" withString:@"'" options:NSCaseInsensitiveSearch range:NSMakeRange(0, [str length])];
    [str replaceOccurrencesOfString:@"&apos;" withString:@"'" options:NSCaseInsensitiveSearch range:NSMakeRange(0, [str length])];
    [str replaceOccurrencesOfString:@"&amp;" withString:@"&" options:NSCaseInsensitiveSearch range:NSMakeRange(0, [str length])];
    return str;
}

+ (NSArray<NSString *> *)stringArrayFromExportValue:(id)rawVal {
    if ([rawVal isKindOfClass:[NSString class]]) {
        return [(NSString *)rawVal length] > 0 ? @[rawVal] : @[];
    } else if ([rawVal isKindOfClass:[NSArray class]]) {
        NSMutableArray<NSString *> *arr = [NSMutableArray array];
        for (id elem in (NSArray *)rawVal) {
            if ([elem isKindOfClass:[NSString class]] && [(NSString *)elem length] > 0)
                [arr addObject:elem];
        }
        return arr;
    }
    return @[];
}

+ (nullable NSArray<BibItem *> *)itemsFromExportJSONData:(NSData *)jsonData
                                                contexts:(nullable NSArray<NSDictionary<NSString *, id> *> *)contexts
                                                   error:(NSError **)outError {
    NSError *jsonError = nil;
    id jsonObj = [NSJSONSerialization JSONObjectWithData:jsonData options:0 error:&jsonError];
    if ([jsonObj isKindOfClass:[NSDictionary class]] == NO) {
        if (outError)
            *outError = jsonError;
        return nil;
    }
    
    NSDictionary *dict = (NSDictionary *)jsonObj;
    id codeObj = [dict objectForKey:@"code"];
    if (codeObj != nil && [codeObj integerValue] != 1) {
        if (outError) {
            NSString *msg = [[dict objectForKey:@"msg"] isKindOfClass:[NSString class]] ? [dict objectForKey:@"msg"] : NSLocalizedString(@"CNKI export API returned an error or verification prompt.", @"CNKI export error");
            *outError = [NSError localErrorWithCode:kBDSKWebParserFailed localizedDescription:msg];
        }
        return nil;
    }
    
    NSArray *dataArray = [dict objectForKey:@"data"];
    if ([dataArray isKindOfClass:[NSArray class]] == NO || [dataArray count] == 0)
        return nil;
    
    NSArray<NSString *> *endNoteEntries = @[];
    NSArray<NSString *> *citationEntries = @[];
    
    for (id entry in dataArray) {
        if ([entry isKindOfClass:[NSDictionary class]] == NO)
            continue;
        NSDictionary *entryDict = (NSDictionary *)entry;
        // CNKI GetExport uses either "key" (Jasminum) or "mode" depending on gateway version
        NSString *formatKey = [entryDict objectForKey:@"key"] ?: [entryDict objectForKey:@"mode"];
        if ([formatKey isKindOfClass:[NSString class]] == NO)
            continue;
        if ([formatKey isCaseInsensitiveEqual:@"EndNote"])
            endNoteEntries = [self stringArrayFromExportValue:[entryDict objectForKey:@"value"]];
        else if ([formatKey isCaseInsensitiveEqual:@"GBTREFER"])
            citationEntries = [self stringArrayFromExportValue:[entryDict objectForKey:@"value"]];
    }
    
    if ([endNoteEntries count] == 0)
        return nil;
    
    // Split EndNote strings into individual %0 records so both 1-entry-per-item and 1-joined-string shapes work identically
    static NSRegularExpression *brRegex = nil;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        brRegex = [NSRegularExpression regularExpressionWithPattern:@"<br\\s*/?>" options:NSRegularExpressionCaseInsensitive error:NULL];
    });
    
    NSMutableArray<NSString *> *individualEndNoteRecords = [NSMutableArray array];
    for (NSString *rawChunk in endNoteEntries) {
        NSString *cleaned = [brRegex stringByReplacingMatchesInString:rawChunk options:0 range:NSMakeRange(0, [rawChunk length]) withTemplate:@"\n"];
        cleaned = [self stringByUnescapingBasicHTMLEntities:cleaned];
        NSArray<NSString *> *lines = [cleaned componentsSeparatedByCharactersInSet:[NSCharacterSet newlineCharacterSet]];
        NSMutableArray<NSString *> *currentLines = [NSMutableArray array];
        BOOL hasSeenTag = NO;
        for (NSString *line in lines) {
            NSString *trimmed = [line stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceCharacterSet]];
            if ([trimmed hasPrefix:@"%0 "] || [trimmed hasPrefix:@"%0\t"]) {
                if (hasSeenTag && [currentLines count] > 0) {
                    [individualEndNoteRecords addObject:[currentLines componentsJoinedByString:@"\n"]];
                    [currentLines removeAllObjects];
                }
                hasSeenTag = YES;
            }
            if ([trimmed length] > 0 || hasSeenTag)
                [currentLines addObject:trimmed];
        }
        if (hasSeenTag && [currentLines count] > 0)
            [individualEndNoteRecords addObject:[currentLines componentsJoinedByString:@"\n"]];
    }
    
    // Flatten GBTREFER citations similarly if needed
    NSMutableArray<NSString *> *individualCitations = [NSMutableArray array];
    if ([citationEntries count] == 1 && [individualEndNoteRecords count] > 1) {
        NSString *joinedCit = [brRegex stringByReplacingMatchesInString:[citationEntries firstObject] options:0 range:NSMakeRange(0, [[citationEntries firstObject] length]) withTemplate:@"\n"];
        for (NSString *line in [joinedCit componentsSeparatedByCharactersInSet:[NSCharacterSet newlineCharacterSet]]) {
            NSString *trimmed = [line stringByRemovingSurroundingWhitespaceAndNewlines];
            if ([trimmed length] > 0)
                [individualCitations addObject:trimmed];
        }
    } else {
        [individualCitations addObjectsFromArray:citationEntries];
    }
    
    NSMutableArray<BibItem *> *allItems = [NSMutableArray arrayWithCapacity:[individualEndNoteRecords count]];
    for (NSUInteger idx = 0; idx < [individualEndNoteRecords count]; idx++) {
        NSString *recordStr = [individualEndNoteRecords objectAtIndex:idx];
        NSString *citationStr = (idx < [individualCitations count]) ? [individualCitations objectAtIndex:idx] : nil;
        NSDictionary<NSString *, id> *ctx = (idx < [contexts count]) ? [contexts objectAtIndex:idx] : ([contexts count] == 1 ? [contexts firstObject] : nil);
        NSArray<BibItem *> *parsed = [self itemsFromCNKIEndNoteString:recordStr citation:citationStr context:ctx];
        if ([parsed count] > 0)
            [allItems addObjectsFromArray:parsed];
    }
    
    return allItems;
}

+ (BibItem *)bibItemFromCNKITagRecords:(NSArray<NSDictionary<NSString *, NSString *> *> *)tagRecords
                              citation:(nullable NSString *)citation
                               context:(nullable NSDictionary<NSString *, id> *)context {
    if ([tagRecords count] == 0)
        return nil;
    
    NSString *refType = nil;
    NSString *degreeInfo = nil;
    NSMutableArray<NSString *> *authors = [NSMutableArray array];
    NSMutableArray<NSString *> *editors = [NSMutableArray array];
    NSMutableArray<NSString *> *keywords = [NSMutableArray array];
    NSMutableArray<NSString *> *urls = [NSMutableArray array];
    NSMutableDictionary<NSString *, NSString *> *rawByTag = [NSMutableDictionary dictionary];
    
    for (NSDictionary<NSString *, NSString *> *pair in tagRecords) {
        NSString *tag = [pair objectForKey:@"tag"];
        NSString *val = [[pair objectForKey:@"value"] stringByRemovingSurroundingWhitespaceAndNewlines];
        if ([NSString isEmptyString:tag] || [NSString isEmptyString:val])
            continue;
        
        if ([tag isEqualToString:@"0"]) {
            refType = val;
        } else if ([tag isEqualToString:@"9"]) {
            degreeInfo = val;
        } else if ([tag isEqualToString:@"A"] || [tag isEqualToString:@"Q"]) {
            // Split semicolon-separated authors if any, preserving English "Last, First" commas
            NSArray<NSString *> *parts = [val componentsSeparatedByCharactersInSet:[NSCharacterSet characterSetWithCharactersInString:@";；"]];
            for (NSString *part in parts) {
                NSString *cleanAuthor = [part stringByRemovingSurroundingWhitespaceAndNewlines];
                if ([cleanAuthor length] > 0 && [authors containsObject:cleanAuthor] == NO)
                    [authors addObject:cleanAuthor];
            }
        } else if ([tag isEqualToString:@"E"] || [tag isEqualToString:@"Y"]) {
            NSArray<NSString *> *parts = [val componentsSeparatedByCharactersInSet:[NSCharacterSet characterSetWithCharactersInString:@";；"]];
            for (NSString *part in parts) {
                NSString *cleanEd = [part stringByRemovingSurroundingWhitespaceAndNewlines];
                if ([cleanEd length] > 0 && [editors containsObject:cleanEd] == NO)
                    [editors addObject:cleanEd];
            }
        } else if ([tag isEqualToString:@"K"]) {
            NSArray<NSString *> *parts = [val componentsSeparatedByCharactersInSet:[NSCharacterSet characterSetWithCharactersInString:@";；"]];
            for (NSString *part in parts) {
                NSString *cleanKw = [part stringByRemovingSurroundingWhitespaceAndNewlines];
                if ([cleanKw length] > 0 && [keywords containsObject:cleanKw] == NO)
                    [keywords addObject:cleanKw];
            }
        } else if ([tag isEqualToString:@"U"]) {
            if ([urls containsObject:val] == NO)
                [urls addObject:val];
        } else if ([rawByTag objectForKey:tag] == nil) {
            [rawByTag setObject:val forKey:tag];
        }
    }
    
    // Map CNKI %0 Reference Type (+ %9 degree level & GBTREFER markers) to standard BibDesk BibTeX types
    NSString *pubType = BDSKMiscString;
    NSString *lowerRef = [refType lowercaseString] ?: @"";
    if ([lowerRef isEqualToString:@"journal article"] ||
        [lowerRef isEqualToString:@"newspaper article"] ||
        [lowerRef isEqualToString:@"magazine article"]) {
        pubType = BDSKArticleString;
    } else if ([lowerRef isEqualToString:@"thesis"] || [lowerRef isEqualToString:@"dissertation"]) {
        NSString *degLower = [degreeInfo lowercaseString] ?: @"";
        if ([degLower containsString:@"硕士"] || [degLower containsString:@"master"])
            pubType = BDSKMastersThesisString;
        else
            pubType = BDSKPhDThesisString;
    } else if ([lowerRef isEqualToString:@"conference proceedings"] ||
               [lowerRef isEqualToString:@"conference paper"]) {
        pubType = BDSKInproceedingsString;
    } else if ([lowerRef isEqualToString:@"book"] || [lowerRef isEqualToString:@"edited book"]) {
        pubType = BDSKBookString;
    } else if ([lowerRef isEqualToString:@"book section"]) {
        pubType = BDSKInbookString;
    } else if ([lowerRef isEqualToString:@"report"]) {
        pubType = BDSKTechreportString;
    } else if ([citation containsString:@"[D]"]) {
        pubType = BDSKPhDThesisString;
    } else if ([citation containsString:@"[J]"] || [citation containsString:@"[N]"]) {
        pubType = BDSKArticleString;
    } else if ([citation containsString:@"[C]"]) {
        pubType = BDSKInproceedingsString;
    }
    
    NSMutableDictionary<NSString *, NSString *> *pubFields = [NSMutableDictionary dictionary];
    
    NSString *title = [self cleanCNKITitle:[rawByTag objectForKey:@"T"]];
    if ([NSString isEmptyString:title] == NO)
        [pubFields setObject:title forKey:BDSKTitleString];
    
    if ([authors count] > 0)
        [pubFields setObject:[authors componentsJoinedByString:@" and "] forKey:BDSKAuthorString];
    if ([editors count] > 0)
        [pubFields setObject:[editors componentsJoinedByString:@" and "] forKey:BDSKEditorString];
    
    NSString *journalTag = [rawByTag objectForKey:@"J"];
    NSString *bookTag = [rawByTag objectForKey:@"B"];
    NSString *seriesTag = [rawByTag objectForKey:@"S"];
    NSString *publisherTag = [rawByTag objectForKey:@"I"];
    
    BOOL isThesis = ([pubType isEqualToString:BDSKPhDThesisString] || [pubType isEqualToString:BDSKMastersThesisString]);
    if (isThesis) {
        NSString *school = publisherTag ?: journalTag ?: bookTag ?: [self extractCNKISchoolFromCitation:citation];
        if ([NSString isEmptyString:school]) {
            BibItem *fb = [context objectForKey:@"fallbackItem"];
            school = [fb valueOfField:BDSKSchoolString inherit:NO];
        }
        if ([NSString isEmptyString:school] == NO)
            [pubFields setObject:school forKey:BDSKSchoolString];
        if ([NSString isEmptyString:degreeInfo] == NO)
            [pubFields setObject:degreeInfo forKey:BDSKTypeString];
    } else if ([pubType isEqualToString:BDSKInproceedingsString] || [pubType isEqualToString:BDSKInbookString]) {
        NSString *booktitle = bookTag ?: journalTag;
        if ([NSString isEmptyString:booktitle] == NO)
            [pubFields setObject:booktitle forKey:BDSKBooktitleString];
        if ([NSString isEmptyString:seriesTag] == NO)
            [pubFields setObject:seriesTag forKey:BDSKSeriesString];
        if ([NSString isEmptyString:publisherTag] == NO)
            [pubFields setObject:publisherTag forKey:BDSKPublisherString];
    } else if ([pubType isEqualToString:BDSKTechreportString]) {
        if ([NSString isEmptyString:publisherTag] == NO)
            [pubFields setObject:publisherTag forKey:BDSKInstitutionString];
    } else {
        NSString *journal = journalTag ?: bookTag;
        if ([NSString isEmptyString:journal] == NO)
            [pubFields setObject:journal forKey:BDSKJournalString];
        if ([NSString isEmptyString:publisherTag] == NO && [pubType isEqualToString:BDSKArticleString] == NO)
            [pubFields setObject:publisherTag forKey:BDSKPublisherString];
    }
    
    // Date & Year (%D / %8)
    NSString *dateVal = [rawByTag objectForKey:@"D"] ?: [rawByTag objectForKey:@"8"];
    if ([NSString isEmptyString:dateVal] == NO) {
        NSRegularExpression *ymRe = [NSRegularExpression regularExpressionWithPattern:@"((?:19|20)\\d{2})(?:[-/.年](\\d{1,2}))?" options:0 error:NULL];
        NSTextCheckingResult *m = [ymRe firstMatchInString:dateVal options:0 range:NSMakeRange(0, [dateVal length])];
        if (m) {
            [pubFields setObject:[dateVal substringWithRange:[m rangeAtIndex:1]] forKey:BDSKYearString];
            if ([m rangeAtIndex:2].location != NSNotFound)
                [pubFields setObject:[dateVal substringWithRange:[m rangeAtIndex:2]] forKey:BDSKMonthString];
        }
        if ([dateVal length] > 4)
            [pubFields setObject:dateVal forKey:BDSKDateString];
    }
    
    NSString *vol = [rawByTag objectForKey:@"V"] ?: [rawByTag objectForKey:@"6"];
    if ([NSString isEmptyString:vol] == NO)
        [pubFields setObject:vol forKey:BDSKVolumeString];
    
    NSString *num = [rawByTag objectForKey:@"N"];
    if ([NSString isEmptyString:num] == NO)
        [pubFields setObject:num forKey:BDSKNumberString];
    
    // Pages (%P) + Jasminum supplementary jump-page (+) restoration from DOM or GBTREFER
    NSString *pages = [rawByTag objectForKey:@"P"] ?: @"";
    if ([pubType isEqualToString:BDSKArticleString] && [pages containsString:@"+"] == NO) {
        NSString *domPages = [context objectForKey:@"domPages"];
        NSString *supp = [self supplementaryCNKIPagesWithCurrent:pages candidate:domPages];
        if (supp == nil)
            supp = [self supplementaryCNKIPagesWithCurrent:pages candidate:[self extractCNKIPagesFromCitation:citation]];
        if (supp != nil)
            pages = supp;
    }
    if ([NSString isEmptyString:pages] == NO)
        [pubFields setObject:pages forKey:BDSKPagesString];
    
    if ([keywords count] > 0) {
        NSString *sep = [[NSUserDefaults standardUserDefaults] stringForKey:BDSKDefaultGroupFieldSeparatorKey] ?: @"; ";
        [pubFields setObject:[keywords componentsJoinedByString:sep] forKey:BDSKKeywordsString];
    }
    
    NSString *abstractText = [rawByTag objectForKey:@"X"];
    if ([NSString isEmptyString:abstractText] == NO)
        [pubFields setObject:abstractText forKey:BDSKAbstractString];
    
    NSString *address = [rawByTag objectForKey:@"C"];
    if ([NSString isEmptyString:address] == NO)
        [pubFields setObject:address forKey:BDSKAddressString];
    
    NSString *edition = [rawByTag objectForKey:@"7"];
    if ([NSString isEmptyString:edition] == NO)
        [pubFields setObject:edition forKey:@"Edition"];
    
    // ISSN / ISBN (%@)
    NSString *sn = [rawByTag objectForKey:@"@"];
    if ([NSString isEmptyString:sn] == NO) {
        if ([pubType isEqualToString:BDSKArticleString])
            [pubFields setObject:sn forKey:@"Issn"];
        else
            [pubFields setObject:sn forKey:@"Isbn"];
    }
    
    // DOI (%R or %3)
    NSString *doi = [rawByTag objectForKey:@"R"] ?: [rawByTag objectForKey:@"3"];
    if ([NSString isEmptyString:doi] == NO) {
        if ([doi hasCaseInsensitivePrefix:@"doi:"])
            doi = [[doi substringFromIndex:4] stringByRemovingSurroundingWhitespaceAndNewlines];
        else if ([doi hasCaseInsensitivePrefix:@"https://doi.org/"])
            doi = [doi substringFromIndex:16];
        else if ([doi hasCaseInsensitivePrefix:@"http://doi.org/"])
            doi = [doi substringFromIndex:15];
        if ([NSString isEmptyString:doi] == NO)
            [pubFields setObject:doi forKey:BDSKDoiString];
    }
    
    // URLs (prefer %U, supplement with detail page URL from context and DOI URL)
    NSString *ctxURL = [context objectForKey:@"url"];
    if ([NSString isEmptyString:ctxURL] == NO && [urls containsObject:ctxURL] == NO)
        [urls addObject:ctxURL];
    if ([NSString isEmptyString:doi] == NO && [BDSKDoiString isRemoteURLField]) {
        NSString *doiURL = [doi containsString:@"://"] ? doi : [@"https://doi.org/" stringByAppendingString:[doi stringByAddingPercentEscapesForPath]];
        if ([urls containsObject:doiURL] == NO)
            [urls addObject:doiURL];
    }
    
    if ([pubFields count] == 0)
        return nil;
    
    return [[BibItem alloc] initWithType:pubType citeKey:nil pubFields:pubFields URLStrings:urls];
}

+ (NSArray<BibItem *> *)itemsFromCNKIEndNoteString:(NSString *)endNoteString
                                          citation:(nullable NSString *)citation
                                           context:(nullable NSDictionary<NSString *, id> *)context {
    if ([NSString isEmptyString:endNoteString])
        return @[];
    
    static NSRegularExpression *brRegex = nil;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        brRegex = [NSRegularExpression regularExpressionWithPattern:@"<br\\s*/?>" options:NSRegularExpressionCaseInsensitive error:NULL];
    });
    
    NSString *cleaned = [brRegex stringByReplacingMatchesInString:endNoteString options:0 range:NSMakeRange(0, [endNoteString length]) withTemplate:@"\n"];
    cleaned = [self stringByUnescapingBasicHTMLEntities:cleaned];
    
    NSArray<NSString *> *lines = [cleaned componentsSeparatedByCharactersInSet:[NSCharacterSet newlineCharacterSet]];
    NSMutableArray<BibItem *> *items = [NSMutableArray array];
    NSMutableArray<NSDictionary<NSString *, NSString *> *> *currentTags = [NSMutableArray array];
    __block NSString *activeTag = nil;
    NSMutableString *activeValue = [NSMutableString string];
    NSCharacterSet *horizWS = [NSCharacterSet whitespaceCharacterSet];
    
    void (^flushTag)(void) = ^{
        if (activeTag != nil) {
            NSString *v = [activeValue stringByRemovingSurroundingWhitespaceAndNewlines];
            if ([v length] > 0)
                [currentTags addObject:@{@"tag": activeTag, @"value": v}];
        }
    };
    
    void (^flushRecord)(void) = ^{
        flushTag();
        if ([currentTags count] > 0) {
            BibItem *item = [self bibItemFromCNKITagRecords:currentTags citation:citation context:context];
            if (item)
                [items addObject:item];
            [currentTags removeAllObjects];
        }
    };
    
    for (NSString *rawLine in lines) {
        NSString *line = [rawLine stringByTrimmingCharactersInSet:horizWS];
        if ([line length] == 0) {
            if ([currentTags count] > 0 || activeTag != nil) {
                flushRecord();
                activeTag = nil;
                [activeValue setString:@""];
            }
            continue;
        }
        
        BOOL isTag = ([line length] >= 2 &&
                      [line characterAtIndex:0] == '%' &&
                      [horizWS characterIsMember:[line characterAtIndex:1]] == NO &&
                      ([line length] == 2 || [horizWS characterIsMember:[line characterAtIndex:2]]));
        
        if (isTag) {
            NSString *newTag = [line substringWithRange:NSMakeRange(1, 1)];
            if ([newTag isEqualToString:@"0"] && ([currentTags count] > 0 || activeTag != nil)) {
                flushRecord();
                activeTag = nil;
                [activeValue setString:@""];
            } else {
                flushTag();
            }
            activeTag = newTag;
            NSString *rest = ([line length] >= 3) ? [[line substringFromIndex:3] stringByTrimmingCharactersInSet:horizWS] : @"";
            [activeValue setString:rest];
        } else if (activeTag != nil) {
            if ([activeValue length] > 0)
                [activeValue appendString:([activeTag isEqualToString:@"X"] ? @"\n" : @" ")];
            [activeValue appendString:line];
        }
    }
    
    if ([currentTags count] > 0 || activeTag != nil)
        flushRecord();
    
    return items;
}

#pragma mark - Parser Metadata

+ (NSString *)name { return @"CNKI (中国知网)"; }

+ (NSString *)address { return @"https://kns.cnki.net/"; }

+ (NSString *)info {
    return NSLocalizedString(@"China National Knowledge Infrastructure (CNKI / 中国知网) academic literature database.", @"Description for CNKI site");
}

+ (BDSKParserFeature)feature { return BDSKParserFeaturePublic; }

@end
