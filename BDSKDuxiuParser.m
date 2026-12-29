//
//  BDSKDuxiuParser.m
//  BibDesk
//
//  Duxiu (读秀学术搜索 *.duxiu.com) web parser.
//  Ported from Zotero Translators CN (Duxiu.js).
//

#import "BDSKDuxiuParser.h"
#import "BDSKChineseWebParserHelper.h"
#import "BibItem.h"
#import "BDSKStringConstants.h"
#import "DOMNode_BDSKExtensions.h"
#import "NSURL_BDSKExtensions.h"
#import "NSString_BDSKExtensions.h"

@implementation BDSKDuxiuParser

+ (BOOL)isDuxiuURL:(NSURL *)url {
    if (url == nil)
        return NO;
    NSString *host = [[url host] lowercaseString] ?: @"";
    return [url hasDomain:@"duxiu.com"] || [url hasDomain:@"duxiu.cn"] || [host containsString:@".duxiu."] || [host containsString:@"duxiu-com"];
}

+ (BOOL)shouldMonitorURL:(NSURL *)url {
    return [self isDuxiuURL:url];
}

+ (nullable NSString *)detectedTypeForURL:(NSURL *)url {
    NSString *abs = [url absoluteString] ?: @"";
    if ([abs containsString:@"/book/base/"]) return @"bookSection";
    if ([abs rangeOfString:@"bookDetail" options:NSCaseInsensitiveSearch].location != NSNotFound) return @"book";
    if ([abs rangeOfString:@"JourDetail" options:NSCaseInsensitiveSearch].location != NSNotFound) return @"journalArticle";
    if ([abs rangeOfString:@"NPDetail" options:NSCaseInsensitiveSearch].location != NSNotFound) return @"newspaperArticle";
    if ([abs rangeOfString:@"thesisDetail" options:NSCaseInsensitiveSearch].location != NSNotFound) return @"thesis";
    if ([abs rangeOfString:@"CPDetail" options:NSCaseInsensitiveSearch].location != NSNotFound) return @"conferencePaper";
    if ([abs rangeOfString:@"patentDetail" options:NSCaseInsensitiveSearch].location != NSNotFound) return @"patent";
    if ([abs rangeOfString:@"StdDetail" options:NSCaseInsensitiveSearch].location != NSNotFound) return @"standard";
    return nil;
}

+ (BOOL)canParseDocument:(DOMDocument *)domDocument fromURL:(NSURL *)url {
    if ([self isDuxiuURL:url] == NO || domDocument == nil)
        return NO;
    if ([self detectedTypeForURL:url] != nil)
        return YES;
    NSString *abs = [url absoluteString] ?: @"";
    DOMElement *root = [domDocument documentElement];
    if ([BDSKChineseWebParserHelper firstMatchInString:abs pattern:@"(search|getpage)" groupIndex:1] != nil) {
        return [[root nodesForXPath:@".//ul//dt//a[@href]"] count] > 0;
    }
    if ([root singleNodeForXPath:@".//*[contains(@class,'card_text')]/dl/dt"] != nil)
        return YES;
    return NO;
}

#pragma mark - Unified Labeled Card Builder (DOM & XML)

+ (nullable NSString *)lookupLabel:(NSArray<NSString *> *)keys inMap:(NSDictionary<NSString *, NSString *> *)map {
    for (NSString *k in keys) {
        NSString *normKey = [[k componentsSeparatedByCharactersInSet:[NSCharacterSet whitespaceCharacterSet]] componentsJoinedByString:@""];
        NSString *val = [map objectForKey:k] ?: [map objectForKey:normKey];
        if ([NSString isEmptyString:val] == NO)
            return val;
    }
    return nil;
}

+ (nullable BibItem *)buildDuxiuItemWithTitle:(NSString *)rawTitle
                                    labelData:(NSDictionary<NSString *, NSString *> *)labelMap
                                 detectedType:(NSString *)itemType
                                    sourceURL:(NSURL *)url {
    NSString *title = [[rawTitle stringByCollapsingWhitespaceAndNewlines] stringByRemovingSurroundingWhitespaceAndNewlines];
    if ([NSString isEmptyString:title])
        return nil;
    
    NSMutableDictionary<NSString *, NSString *> *fields = [NSMutableDictionary dictionary];
    [fields setObject:title forKey:BDSKTitleString];
    
    // Clean abstract (handling Duxiu's "更多... 摘 要 :" collapsed+expanded duplication)
    NSString *abs = [self lookupLabel:@[@"摘要", @"内容提要", @"简介"] inMap:labelMap];
    if ([NSString isEmptyString:abs] == NO) {
        NSRegularExpression *dupRe = [NSRegularExpression regularExpressionWithPattern:@"^.*更多\\.\\.\\.\\s*摘\\s*要\\s*[:：]\\s*" options:NSRegularExpressionDotMatchesLineSeparators error:NULL];
        abs = [dupRe stringByReplacingMatchesInString:abs options:0 range:NSMakeRange(0, [abs length]) withTemplate:@""];
        if ([abs hasPrefix:@"："] || [abs hasPrefix:@":"])
            abs = [abs substringFromIndex:1];
        NSRegularExpression *tailRe = [NSRegularExpression regularExpressionWithPattern:@"\\s*(?:隐藏更多|收起)$" options:0 error:NULL];
        abs = [tailRe stringByReplacingMatchesInString:abs options:0 range:NSMakeRange(0, [abs length]) withTemplate:@""];
        abs = [abs stringByRemovingSurroundingWhitespaceAndNewlines];
        if ([abs length] > 0)
            [fields setObject:abs forKey:BDSKAbstractString];
    }
    
    // Creators (Duxiu.js lines 113-143: groups separated by ;/；, creators within group separated by ,/，)
    NSString *creatorRaw = [self lookupLabel:@[@"作者", @"发明人"] inMap:labelMap];
    NSMutableArray<NSString *> *authors = [NSMutableArray array];
    NSMutableArray<NSString *> *editors = [NSMutableArray array];
    NSMutableArray<NSString *> *translators = [NSMutableArray array];
    if ([NSString isEmptyString:creatorRaw] == NO) {
        for (NSString *group in [creatorRaw componentsSeparatedByCharactersInSet:[NSCharacterSet characterSetWithCharactersInString:@";；"]]) {
            NSString *gTrim = [group stringByRemovingSurroundingWhitespaceAndNewlines];
            if ([gTrim length] == 0)
                continue;
            NSString *groupRole = @"author";
            if ([BDSKChineseWebParserHelper firstMatchInString:gTrim pattern:@"(编纂?)[\\d\\s]*$" groupIndex:1])
                groupRole = @"editor";
            else if ([BDSKChineseWebParserHelper firstMatchInString:gTrim pattern:@"(翻?译)[\\d\\s]*$" groupIndex:1])
                groupRole = @"translator";
            
            for (NSString *part in [gTrim componentsSeparatedByCharactersInSet:[NSCharacterSet characterSetWithCharactersInString:@",，"]]) {
                NSString *partRole = nil;
                NSString *clean = [BDSKChineseWebParserHelper cleanCreatorName:part detectedRole:&partRole stripAffiliationDigits:YES];
                if ([NSString isEmptyString:clean])
                    continue;
                NSString *effectiveRole = partRole ?: groupRole;
                if ([effectiveRole isEqualToString:@"translator"]) {
                    if ([translators containsObject:clean] == NO) [translators addObject:clean];
                } else if ([effectiveRole isEqualToString:@"editor"]) {
                    if ([editors containsObject:clean] == NO) [editors addObject:clean];
                } else {
                    if ([authors containsObject:clean] == NO) [authors addObject:clean];
                }
            }
        }
    }
    if ([authors count] > 0) [fields setObject:[authors componentsJoinedByString:@" and "] forKey:BDSKAuthorString];
    if ([editors count] > 0) [fields setObject:[editors componentsJoinedByString:@" and "] forKey:BDSKEditorString];
    if ([translators count] > 0) [fields setObject:[translators componentsJoinedByString:@" and "] forKey:@"Translator"];
    
    // Keywords
    NSString *kwRaw = [self lookupLabel:@[@"关键词", @"主题词"] inMap:labelMap];
    if ([NSString isEmptyString:kwRaw] == NO) {
        NSArray<NSString *> *parts = [kwRaw componentsSeparatedByCharactersInSet:[NSCharacterSet characterSetWithCharactersInString:@";；,，"]];
        NSString *kwJoined = [BDSKChineseWebParserHelper joinedKeywords:parts];
        if (kwJoined) [fields setObject:kwJoined forKey:BDSKKeywordsString];
    }
    
    NSString *pubType = BDSKMiscString;
    if ([itemType isEqualToString:@"book"]) {
        pubType = BDSKBookString;
        NSString *series = [self lookupLabel:@[@"丛书名"] inMap:labelMap];
        if (series) [fields setObject:series forKey:BDSKSeriesString];
        
        NSString *pubInfo = [self lookupLabel:@[@"出版发行"] inMap:labelMap] ?: @"";
        NSString *place = [BDSKChineseWebParserHelper firstMatchInString:pubInfo pattern:@"^([^：:]+)[：:]" groupIndex:1];
        if (place) [fields setObject:[place stringByRemovingSurroundingWhitespaceAndNewlines] forKey:BDSKAddressString];
        
        NSString *publisher = nil;
        if ([pubInfo containsString:@"："] || [pubInfo containsString:@":"]) {
            publisher = [BDSKChineseWebParserHelper firstMatchInString:pubInfo pattern:@"[：:]\\s*(.+?)(?:\\s*[,，]\\s*[\\d.-]+\\s*)?$" groupIndex:1];
        } else if ([pubInfo containsString:@","] || [pubInfo containsString:@"，"]) {
            publisher = [BDSKChineseWebParserHelper firstMatchInString:pubInfo pattern:@"^(.+?)\\s*[,，]" groupIndex:1];
        } else {
            publisher = pubInfo;
        }
        publisher = [publisher stringByRemovingSurroundingWhitespaceAndNewlines];
        if ([NSString isEmptyString:publisher] == NO)
            [fields setObject:publisher forKey:BDSKPublisherString];
        
        NSString *dateTail = [BDSKChineseWebParserHelper firstMatchInString:pubInfo pattern:@"([12]\\d{3}[\\d.-]*)$" groupIndex:1];
        NSString *normDate = [BDSKChineseWebParserHelper normalizeDateString:dateTail];
        NSString *yr = [BDSKChineseWebParserHelper extractYearFromString:normDate];
        if (yr) [fields setObject:yr forKey:BDSKYearString];
        if ([normDate length] > 4) [fields setObject:normDate forKey:BDSKDateString];
        
        NSString *pages = [self lookupLabel:@[@"页数"] inMap:labelMap];
        if (pages) [fields setObject:pages forKey:BDSKPagesString];
        
        NSString *isbn = [self lookupLabel:@[@"I S B N 号", @"ISBN号", @"ISBN"] inMap:labelMap];
        if (isbn) [fields setObject:isbn forKey:@"Isbn"];
    } else if ([itemType isEqualToString:@"journalArticle"]) {
        pubType = BDSKArticleString;
        NSString *jour = [self lookupLabel:@[@"刊名", @"来源"] inMap:labelMap];
        if (jour) [fields setObject:jour forKey:BDSKJournalString];
        NSString *iss = [BDSKChineseWebParserHelper firstMatchInString:[self lookupLabel:@[@"期号"] inMap:labelMap] pattern:@"0*(\\d+)" groupIndex:1];
        if (iss) [fields setObject:iss forKey:BDSKNumberString];
        NSString *pages = [self lookupLabel:@[@"页码"] inMap:labelMap];
        if (pages) [fields setObject:pages forKey:BDSKPagesString];
        NSString *dt = [BDSKChineseWebParserHelper normalizeDateString:[self lookupLabel:@[@"出版日期", @"日期"] inMap:labelMap]];
        NSString *yr = [BDSKChineseWebParserHelper extractYearFromString:dt];
        if (yr) [fields setObject:yr forKey:BDSKYearString];
        if ([dt length] > 4) [fields setObject:dt forKey:BDSKDateString];
        NSString *issn = [self lookupLabel:@[@"ISSN"] inMap:labelMap];
        if (issn) [fields setObject:issn forKey:@"Issn"];
    } else if ([itemType isEqualToString:@"newspaperArticle"]) {
        pubType = BDSKArticleString;
        NSString *np = [self lookupLabel:@[@"来源"] inMap:labelMap];
        if (np) [fields setObject:np forKey:BDSKJournalString];
        NSString *dt = [BDSKChineseWebParserHelper normalizeDateString:[self lookupLabel:@[@"日期"] inMap:labelMap]];
        NSString *yr = [BDSKChineseWebParserHelper extractYearFromString:dt];
        if (yr) [fields setObject:yr forKey:BDSKYearString];
        if ([dt length] > 4) [fields setObject:dt forKey:BDSKDateString];
        NSString *page = [BDSKChineseWebParserHelper firstMatchInString:[self lookupLabel:@[@"版次"] inMap:labelMap] pattern:@"0*(\\d+)" groupIndex:1];
        if (page) [fields setObject:page forKey:BDSKPagesString];
    } else if ([itemType isEqualToString:@"thesis"]) {
        NSString *deg = [self lookupLabel:@[@"学位名称"] inMap:labelMap] ?: @"";
        pubType = ([deg containsString:@"硕士"] || [[deg lowercaseString] containsString:@"master"]) ? BDSKMastersThesisString : BDSKPhDThesisString;
        if ([deg length] > 0)
            [fields setObject:([deg hasSuffix:@"学位论文"] ? deg : [deg stringByAppendingString:@"学位论文"]) forKey:BDSKTypeString];
        NSString *school = [self lookupLabel:@[@"学位授予单位"] inMap:labelMap];
        if (school) [fields setObject:school forKey:BDSKSchoolString];
        NSString *yr = [BDSKChineseWebParserHelper extractYearFromString:[self lookupLabel:@[@"学位年度", @"日期"] inMap:labelMap]];
        if (yr) [fields setObject:yr forKey:BDSKYearString];
    } else if ([itemType isEqualToString:@"conferencePaper"]) {
        pubType = BDSKInproceedingsString;
        NSString *bt = [self lookupLabel:@[@"会议录名称", @"会议名称"] inMap:labelMap];
        if (bt) [fields setObject:bt forKey:BDSKBooktitleString];
        NSString *dt = [BDSKChineseWebParserHelper normalizeDateString:[self lookupLabel:@[@"日期"] inMap:labelMap]];
        NSString *yr = [BDSKChineseWebParserHelper extractYearFromString:dt];
        if (yr) [fields setObject:yr forKey:BDSKYearString];
        if ([dt length] > 4) [fields setObject:dt forKey:BDSKDateString];
    } else {
        pubType = BDSKMiscString;
        NSString *num = [self lookupLabel:@[@"标准号", @"申请号"] inMap:labelMap];
        if (num) [fields setObject:[num stringByReplacingOccurrencesOfString:@"-" withString:@"—"] forKey:BDSKNumberString];
        NSString *dt = [BDSKChineseWebParserHelper normalizeDateString:[self lookupLabel:@[@"申请日期", @"日期"] inMap:labelMap]];
        NSString *yr = [BDSKChineseWebParserHelper extractYearFromString:dt];
        if (yr) [fields setObject:yr forKey:BDSKYearString];
        if ([dt length] > 4) [fields setObject:dt forKey:BDSKDateString];
        NSString *addr = [self lookupLabel:@[@"地址"] inMap:labelMap];
        if (addr) [fields setObject:addr forKey:BDSKAddressString];
    }
    
    NSString *urlStr = [url absoluteString];
    NSArray<NSString *> *urls = [NSString isEmptyString:urlStr] ? @[] : @[urlStr];
    return [[BibItem alloc] initWithType:pubType citeKey:nil pubFields:fields URLStrings:urls];
}

+ (nullable BibItem *)itemFromDOMDocument:(DOMDocument *)domDoc sourceURL:(NSURL *)url {
    DOMElement *root = [domDoc documentElement];
    if (root == nil)
        return nil;
    
    NSString *title = [[root singleNodeForXPath:@".//*[contains(@class,'card_text')]/dl/dt"] textString];
    if ([NSString isEmptyString:title])
        return nil;
    
    NSMutableDictionary<NSString *, NSString *> *labelMap = [NSMutableDictionary dictionary];
    for (DOMNode *dd in [root nodesForXPath:@".//*[contains(@class,'card_text')]/dl/dd"]) {
        DOMNode *lblNode = [dd singleNodeForXPath:@"./*[contains(@class,'card_text-dd-label')]"];
        NSString *lblRaw = [[lblNode textString] stringByTrimmingCharactersInSet:[NSCharacterSet characterSetWithCharactersInString:@":： \t\r\n"]];
        if ([NSString isEmptyString:lblRaw])
            continue;
        NSMutableString *valBuf = [NSMutableString string];
        DOMNodeList *children = [dd childNodes];
        BOOL skippedColonSpan = NO;
        for (unsigned i = 0; i < [children length]; i++) {
            DOMNode *ch = [children item:i];
            if (ch == lblNode)
                continue;
            if (!skippedColonSpan && [ch nodeType] == DOM_ELEMENT_NODE) {
                NSString *t = [[ch textString] stringByRemovingSurroundingWhitespaceAndNewlines];
                if ([t isEqualToString:@"："] || [t isEqualToString:@":"]) {
                    skippedColonSpan = YES;
                    continue;
                }
            }
            NSString *txt = [ch textContent];
            if (txt) [valBuf appendString:txt];
        }
        NSString *val = [[valBuf stringByCollapsingWhitespaceAndNewlines] stringByRemovingSurroundingWhitespaceAndNewlines];
        if ([val hasPrefix:@"："] || [val hasPrefix:@":"])
            val = [[val substringFromIndex:1] stringByRemovingSurroundingWhitespaceAndNewlines];
        if ([val length] > 0) {
            [labelMap setObject:val forKey:lblRaw];
            NSString *noSpaceKey = [[lblRaw componentsSeparatedByCharactersInSet:[NSCharacterSet whitespaceCharacterSet]] componentsJoinedByString:@""];
            [labelMap setObject:val forKey:noSpaceKey];
        }
    }
    
    NSString *detectedType = [self detectedTypeForURL:url] ?: @"book";
    return [self buildDuxiuItemWithTitle:title labelData:labelMap detectedType:detectedType sourceURL:url];
}

+ (nullable BibItem *)itemFromHTMLString:(NSString *)htmlString sourceURL:(NSURL *)url {
    NSXMLDocument *xmlDoc = [BDSKChineseWebParserHelper xmlDocumentFromHTMLString:htmlString];
    NSXMLElement *root = [xmlDoc rootElement];
    if (root == nil)
        return nil;
    
    NSString *title = [[[root nodesForXPath:@".//*[contains(@class,'card_text')]/dl/dt" error:NULL] firstObject] stringValue];
    if ([NSString isEmptyString:title])
        return nil;
    
    NSMutableDictionary<NSString *, NSString *> *labelMap = [NSMutableDictionary dictionary];
    for (NSXMLNode *dd in [root nodesForXPath:@".//*[contains(@class,'card_text')]/dl/dd" error:NULL]) {
        NSXMLNode *lblNode = [[dd nodesForXPath:@"./*[contains(@class,'card_text-dd-label')]" error:NULL] firstObject];
        NSString *lblRaw = [[lblNode stringValue] stringByTrimmingCharactersInSet:[NSCharacterSet characterSetWithCharactersInString:@":： \t\r\n"]];
        if ([NSString isEmptyString:lblRaw])
            continue;
        NSMutableString *valBuf = [NSMutableString string];
        BOOL skippedColon = NO;
        for (NSXMLNode *ch in [dd children]) {
            if (ch == lblNode)
                continue;
            if (!skippedColon && [ch kind] == NSXMLElementKind) {
                NSString *t = [[ch stringValue] stringByRemovingSurroundingWhitespaceAndNewlines];
                if ([t isEqualToString:@"："] || [t isEqualToString:@":"]) {
                    skippedColon = YES;
                    continue;
                }
            }
            NSString *txt = [ch stringValue];
            if (txt) [valBuf appendString:txt];
        }
        NSString *val = [[valBuf stringByCollapsingWhitespaceAndNewlines] stringByRemovingSurroundingWhitespaceAndNewlines];
        if ([val hasPrefix:@"："] || [val hasPrefix:@":"])
            val = [[val substringFromIndex:1] stringByRemovingSurroundingWhitespaceAndNewlines];
        if ([val length] > 0) {
            [labelMap setObject:val forKey:lblRaw];
            NSString *noSpaceKey = [[lblRaw componentsSeparatedByCharactersInSet:[NSCharacterSet whitespaceCharacterSet]] componentsJoinedByString:@""];
            [labelMap setObject:val forKey:noSpaceKey];
        }
    }
    
    NSString *detectedType = [self detectedTypeForURL:url] ?: @"book";
    return [self buildDuxiuItemWithTitle:title labelData:labelMap detectedType:detectedType sourceURL:url];
}

#pragma mark - Execution & Search / BookSection Handling

- (void)startCitationDownloads {
    NSURL *pageURL = [self URL];
    DOMDocument *domDoc = [self domDocument];
    DOMElement *root = [domDoc documentElement];
    NSString *type = [[self class] detectedTypeForURL:pageURL];
    
    // 1. Book Section (/book/base/) -> fetch parent bookDetail.jsp
    if ([type isEqualToString:@"bookSection"]) {
        NSString *bookURLStr = nil;
        for (DOMNode *sc in [root nodesForXPath:@".//script[contains(text(),'bookDetail.jsp?')]"]) {
            bookURLStr = [BDSKChineseWebParserHelper firstMatchInString:[sc textContent] pattern:@"['\"](https?://[^'\"]*bookDetail\\.jsp\\?dxNumber=\\d+&d=\\w+)['\"]" groupIndex:1];
            if (bookURLStr) break;
        }
        NSString *sectionTitle = [[root singleNodeForXPath:@".//head/title"] textString] ?: [domDoc title];
        NSString *saveHref = [[root singleNodeForXPath:@".//*[@id='saveAs']"] stringValueOfAttribute:@"href"];
        NSString *pages = [BDSKChineseWebParserHelper firstMatchInString:saveHref pattern:@"PageRanges=([\\d-]+)" groupIndex:1];
        if ([NSString isEmptyString:bookURLStr] == NO) {
            NSURL *bURL = [NSURL URLWithString:bookURLStr];
            NSMutableURLRequest *req = [NSMutableURLRequest requestWithURL:bURL cachePolicy:NSURLRequestReturnCacheDataElseLoad timeoutInterval:15.0];
            if (pageURL) [req setValue:[pageURL absoluteString] forHTTPHeaderField:@"Referer"];
            NSMutableDictionary *ctx = [NSMutableDictionary dictionaryWithObject:@"bookSection" forKey:@"mode"];
            if (sectionTitle) [ctx setObject:sectionTitle forKey:@"sectionTitle"];
            if (pages) [ctx setObject:pages forKey:@"pages"];
            if (pageURL) [ctx setObject:[pageURL absoluteString] forKey:@"sectionURL"];
            [self addDownloadWithRequest:req contextInfo:ctx];
            return;
        }
    }
    
    // 2. Single Detail Page (synchronous DOM extraction)
    if (type != nil) {
        BibItem *item = [[self class] itemFromDOMDocument:domDoc sourceURL:pageURL];
        if (item != nil) {
            NSArray<BibItem *> *items = @[item];
            [BDSKChineseWebParserHelper assignSuggestedCiteKeysToItems:items forParser:self];
            [[self delegate] webParser:self didFindItems:items];
        }
        return;
    }
    
    // 3. Search Results Page (ul dt a)
    NSArray<DOMNode *> *links = [root nodesForXPath:@".//ul//dt//a[@href]"];
    NSMutableSet<NSString *> *seen = [NSMutableSet set];
    for (DOMNode *aNode in links) {
        NSString *href = [[aNode stringValueOfAttribute:@"href"] stringByRemovingSurroundingWhitespaceAndNewlines];
        NSString *title = [[aNode textString] stringByRemovingSurroundingWhitespaceAndNewlines];
        if ([NSString isEmptyString:href] || [NSString isEmptyString:title])
            continue;
        NSURL *detailURL = [NSURL URLWithString:href relativeToURL:pageURL];
        NSString *absStr = [detailURL absoluteString];
        if ([NSString isEmptyString:absStr] || [seen containsObject:absStr] || [absStr containsString:@"/book/base/"])
            continue;
        [seen addObject:absStr];
        
        BibItem *fbItem = [[BibItem alloc] initWithType:BDSKBookString citeKey:nil pubFields:[NSMutableDictionary dictionaryWithObject:title forKey:BDSKTitleString] URLStrings:@[absStr]];
        NSMutableURLRequest *req = [NSMutableURLRequest requestWithURL:detailURL cachePolicy:NSURLRequestReturnCacheDataElseLoad timeoutInterval:15.0];
        if (pageURL) [req setValue:[pageURL absoluteString] forHTTPHeaderField:@"Referer"];
        [self addDownloadWithRequest:req contextInfo:@{@"url": absStr, @"fallbackItem": fbItem}];
        if ([seen count] >= 20)
            break;
    }
}

- (void)downloadDidFinish:(BDSKCitationDownload *)download {
    NSDictionary<NSString *, id> *ctx = [[download contextInfo] isKindOfClass:[NSDictionary class]] ? [download contextInfo] : nil;
    BibItem *item = nil;
    if ([download error] == nil && [[download data] length] > 0) {
        NSString *html = [BDSKChineseWebParserHelper stringFromData:[download data] textEncodingName:nil];
        NSURL *u = [NSURL URLWithString:[ctx objectForKey:@"url"]] ?: [download URL];
        BibItem *parsedBook = [[self class] itemFromHTMLString:html sourceURL:u];
        if ([[ctx objectForKey:@"mode"] isEqualToString:@"bookSection"] && parsedBook != nil) {
            NSMutableDictionary<NSString *, NSString *> *secFields = [NSMutableDictionary dictionary];
            NSString *bookTitle = [parsedBook valueOfField:BDSKTitleString inherit:NO];
            if (bookTitle) [secFields setObject:bookTitle forKey:BDSKBooktitleString];
            NSString *secTitle = [ctx objectForKey:@"sectionTitle"] ?: bookTitle;
            if (secTitle) [secFields setObject:secTitle forKey:BDSKTitleString];
            for (NSString *f in @[BDSKAuthorString, BDSKEditorString, @"Translator", BDSKPublisherString, BDSKAddressString, BDSKYearString, BDSKDateString, @"Isbn", BDSKSeriesString]) {
                NSString *v = [parsedBook valueOfField:f inherit:NO];
                if ([NSString isEmptyString:v] == NO) [secFields setObject:v forKey:f];
            }
            if ([ctx objectForKey:@"pages"])
                [secFields setObject:[ctx objectForKey:@"pages"] forKey:BDSKPagesString];
            NSString *secURL = [ctx objectForKey:@"sectionURL"];
            item = [[BibItem alloc] initWithType:BDSKInbookString citeKey:nil pubFields:secFields URLStrings:(secURL ? @[secURL] : @[])];
        } else {
            item = parsedBook;
        }
    }
    if (item == nil)
        item = [ctx objectForKey:@"fallbackItem"];
    if (item != nil) {
        NSArray<BibItem *> *items = @[item];
        [BDSKChineseWebParserHelper assignSuggestedCiteKeysToItems:items forParser:self];
        [[self delegate] webParser:self didFindItems:items];
        [downloads removeObject:download];
        BOOL success = YES;
        if ([self canFinishWithItems:items success:&success])
            [[self delegate] webParser:self didFinishWithSuccess:success error:nil];
        return;
    }
    [super downloadDidFinish:download];
}

+ (NSString *)name { return @"Duxiu (读秀学术搜索)"; }
+ (NSString *)address { return @"https://www.duxiu.com/"; }
+ (NSString *)info { return NSLocalizedString(@"Duxiu (读秀学术搜索) Chinese books, journals, newspapers, dissertations, and standards database.", @"Description for Duxiu site"); }
+ (BDSKParserFeature)feature { return BDSKParserFeatureSubscription; }

@end
