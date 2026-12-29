//
//  BDSKDoubanParser.m
//  BibDesk
//
//  Douban Books (豆瓣读书 book.douban.com / read.douban.com) web parser.
//  Ported from Zotero Translators CN (Douban.js) & Jasminum (douban.ts).
//

#import "BDSKDoubanParser.h"
#import "BDSKChineseWebParserHelper.h"
#import "BibItem.h"
#import "BDSKStringConstants.h"
#import "DOMNode_BDSKExtensions.h"
#import "NSURL_BDSKExtensions.h"
#import "NSString_BDSKExtensions.h"

static const NSTimeInterval BDSKDoubanDOMPollInterval = 0.5;
static const NSUInteger BDSKDoubanMaxDOMPollAttempts = 16;

@implementation BDSKDoubanParser

+ (BOOL)isDoubanURL:(NSURL *)url {
    if (url == nil)
        return NO;
    return [url hasDomain:@"douban.com"];
}

+ (BOOL)shouldMonitorURL:(NSURL *)url {
    return [self isDoubanURL:url];
}

+ (BOOL)isSingleSubjectURL:(NSURL *)url {
    NSString *abs = [url absoluteString] ?: @"";
    return [BDSKChineseWebParserHelper firstMatchInString:abs pattern:@"://(?:book|read)\\.douban\\.com/(?:subject|ebook)/\\d+" groupIndex:0] != nil;
}

+ (nullable NSString *)normalizedDoubanSubjectURLString:(nullable NSString *)rawURLString {
    if ([NSString isEmptyString:rawURLString])
        return nil;
    NSURL *url = [NSURL URLWithString:rawURLString relativeToURL:[NSURL URLWithString:@"https://www.douban.com/"]];
    if (url == nil)
        return nil;
    url = [url absoluteURL];
    // Unwrap www.douban.com/link2/?url=... redirect links (from Jasminum douban.ts)
    if ([[[url host] lowercaseString] isEqualToString:@"www.douban.com"] && [[url path] hasPrefix:@"/link2"]) {
        NSString *query = [url query] ?: @"";
        for (NSString *pair in [query componentsSeparatedByString:@"&"]) {
            if ([pair hasPrefix:@"url="]) {
                NSString *inner = [[pair substringFromIndex:4] stringByRemovingPercentEncoding];
                if ([NSString isEmptyString:inner] == NO)
                    url = [NSURL URLWithString:inner];
                break;
            }
        }
    }
    NSString *host = [[url host] lowercaseString] ?: @"";
    NSString *path = [url path] ?: @"";
    NSString *subjectID = [BDSKChineseWebParserHelper firstMatchInString:path pattern:@"^/subject/(\\d+)/?$" groupIndex:1];
    if ([host isEqualToString:@"book.douban.com"] && subjectID != nil)
        return [NSString stringWithFormat:@"https://book.douban.com/subject/%@/", subjectID];
    NSString *ebookID = [BDSKChineseWebParserHelper firstMatchInString:path pattern:@"^/ebook/(\\d+)/?$" groupIndex:1];
    if ([host isEqualToString:@"read.douban.com"] && ebookID != nil)
        return [NSString stringWithFormat:@"https://read.douban.com/ebook/%@/", ebookID];
    return nil;
}

+ (BOOL)canParseDocument:(DOMDocument *)domDocument fromURL:(NSURL *)url {
    if ([self isDoubanURL:url] == NO || domDocument == nil)
        return NO;
    if ([self isSingleSubjectURL:url])
        return YES;
    NSString *host = [[url host] lowercaseString] ?: @"";
    NSString *path = [[url path] lowercaseString] ?: @"";
    if ([host isEqualToString:@"search.douban.com"] && [path containsString:@"/book/"])
        return YES;
    if ([host isEqualToString:@"www.douban.com"] && [path hasPrefix:@"/search"])
        return YES;
    DOMElement *root = [domDocument documentElement];
    NSArray<DOMNode *> *links = [root nodesForXPath:@".//a[contains(@href,'book.douban.com/subject/') or contains(@href,'read.douban.com/ebook/')]"];
    return [links count] > 0;
}

#pragma mark - Shared Line-Preserving Text & Info Parsing

+ (void)appendTextWithLineBreaksFromDOMNode:(DOMNode *)node intoString:(NSMutableString *)buf {
    if (node == nil)
        return;
    unsigned short type = [node nodeType];
    if (type == DOM_TEXT_NODE) {
        NSString *v = [node nodeValue];
        if (v) [buf appendString:v];
    } else if (type == DOM_ELEMENT_NODE) {
        NSString *tag = [[(DOMElement *)node tagName] lowercaseString];
        if ([tag isEqualToString:@"br"] || [tag isEqualToString:@"p"] || [tag isEqualToString:@"div"])
            [buf appendString:@"\n"];
        DOMNodeList *children = [node childNodes];
        for (unsigned i = 0; i < [children length]; i++)
            [self appendTextWithLineBreaksFromDOMNode:[children item:i] intoString:buf];
        if ([tag isEqualToString:@"p"] || [tag isEqualToString:@"div"])
            [buf appendString:@"\n"];
    }
}

+ (void)appendTextWithLineBreaksFromXMLNode:(NSXMLNode *)node intoString:(NSMutableString *)buf {
    if (node == nil)
        return;
    if ([node kind] == NSXMLTextKind) {
        NSString *v = [node stringValue];
        if (v) [buf appendString:v];
    } else if ([node kind] == NSXMLElementKind) {
        NSString *tag = [[node name] lowercaseString];
        if ([tag isEqualToString:@"br"] || [tag isEqualToString:@"p"] || [tag isEqualToString:@"div"])
            [buf appendString:@"\n"];
        for (NSXMLNode *child in [node children])
            [self appendTextWithLineBreaksFromXMLNode:child intoString:buf];
        if ([tag isEqualToString:@"p"] || [tag isEqualToString:@"div"])
            [buf appendString:@"\n"];
    }
}

+ (NSDictionary<NSString *, NSString *> *)parseInfoLabelsFromMultilineText:(NSString *)infoText {
    NSMutableDictionary<NSString *, NSString *> *dict = [NSMutableDictionary dictionary];
    if ([NSString isEmptyString:infoText])
        return dict;
    
    NSMutableArray<NSString *> *mergedLines = [NSMutableArray array];
    NSRegularExpression *labelPrefixRe = [NSRegularExpression regularExpressionWithPattern:@"^[^:：]{1,12}[:：]" options:0 error:NULL];
    for (NSString *rawLine in [infoText componentsSeparatedByCharactersInSet:[NSCharacterSet newlineCharacterSet]]) {
        NSString *line = [[rawLine stringByCollapsingWhitespaceAndNewlines] stringByRemovingSurroundingWhitespaceAndNewlines];
        if ([line length] == 0)
            continue;
        BOOL hasLabel = ([labelPrefixRe numberOfMatchesInString:line options:0 range:NSMakeRange(0, [line length])] > 0);
        if (hasLabel == NO && [mergedLines count] > 0) {
            NSString *prev = [mergedLines lastObject];
            [mergedLines removeLastObject];
            [mergedLines addObject:[NSString stringWithFormat:@"%@ %@", prev, line]];
        } else {
            [mergedLines addObject:line];
        }
    }
    
    for (NSString *entry in mergedLines) {
        NSString *rawKey = [BDSKChineseWebParserHelper firstMatchInString:entry pattern:@"^([^:：]{1,12})[:：]" groupIndex:1];
        NSString *rawVal = [BDSKChineseWebParserHelper firstMatchInString:entry pattern:@"^[^:：]{1,12}[:：]\\s*(.+)$" groupIndex:1];
        NSString *cleanKey = [[rawKey componentsSeparatedByCharactersInSet:[NSCharacterSet whitespaceCharacterSet]] componentsJoinedByString:@""];
        rawVal = [rawVal stringByRemovingSurroundingWhitespaceAndNewlines];
        if ([cleanKey length] > 0 && [rawVal length] > 0 && [dict objectForKey:cleanKey] == nil)
            [dict setObject:rawVal forKey:cleanKey];
    }
    return dict;
}

+ (nullable BibItem *)buildBookItemWithTitle:(NSString *)rawTitle
                                      labels:(NSDictionary<NSString *, NSString *> *)labels
                                    abstract:(nullable NSString *)abstractText
                                        tags:(NSArray<NSString *> *)tags
                                      isRead:(BOOL)isRead
                                   sourceURL:(NSURL *)url {
    NSString *title = [[rawTitle stringByCollapsingWhitespaceAndNewlines] stringByRemovingSurroundingWhitespaceAndNewlines];
    if ([NSString isEmptyString:title])
        return nil;
    
    NSMutableDictionary<NSString *, NSString *> *fields = [NSMutableDictionary dictionary];
    
    // Title edition/volume extraction (matching Douban.js lines 97-105)
    NSString *edMatch = [BDSKChineseWebParserHelper firstMatchInString:title pattern:@"[(（][^()（）]*第([^()（）]*?)版[)）]$" groupIndex:1];
    NSString *volMatch = [BDSKChineseWebParserHelper firstMatchInString:title pattern:@"[(（][^()（）]*第([^()（）]*?)卷[)）]$" groupIndex:1];
    if (edMatch != nil || volMatch != nil) {
        NSString *strippedTitle = [BDSKChineseWebParserHelper firstMatchInString:title pattern:@"^(.+?)\\s*[(（][^()（）]*第[^()（）]*?(?:版|卷)[)）]$" groupIndex:1];
        if ([NSString isEmptyString:strippedTitle] == NO)
            title = strippedTitle;
        NSString *edNum = [BDSKChineseWebParserHelper arabicNumberStringFromChinese:edMatch];
        if ([NSString isEmptyString:edNum] == NO)
            [fields setObject:edNum forKey:@"Edition"];
        NSString *volNum = [BDSKChineseWebParserHelper arabicNumberStringFromChinese:volMatch];
        if ([NSString isEmptyString:volNum] == NO)
            [fields setObject:volNum forKey:BDSKVolumeString];
    }
    
    NSString *subtitle = [labels objectForKey:@"副标题"];
    if ([NSString isEmptyString:subtitle] == NO) {
        BOOL hasCJK = ([BDSKChineseWebParserHelper firstMatchInString:title pattern:@"[\\u4e00-\\u9fff]" groupIndex:0] != nil);
        title = [NSString stringWithFormat:@"%@%@%@", title, (hasCJK ? @"：" : @": "), subtitle];
    }
    [fields setObject:title forKey:BDSKTitleString];
    
    // Authors & Translators
    NSMutableArray<NSString *> *authors = [NSMutableArray array];
    NSMutableArray<NSString *> *editors = [NSMutableArray array];
    NSMutableArray<NSString *> *translators = [NSMutableArray array];
    
    NSString *rawAuthors = [labels objectForKey:@"作者"];
    if ([NSString isEmptyString:rawAuthors] == NO) {
        for (NSString *part in [rawAuthors componentsSeparatedByString:@"/"]) {
            NSString *role = nil;
            NSString *clean = [BDSKChineseWebParserHelper cleanCreatorName:part detectedRole:&role stripAffiliationDigits:NO];
            if ([NSString isEmptyString:clean])
                continue;
            if ([role isEqualToString:@"translator"]) {
                if ([translators containsObject:clean] == NO) [translators addObject:clean];
            } else if ([role isEqualToString:@"editor"]) {
                if ([editors containsObject:clean] == NO) [editors addObject:clean];
            } else {
                if ([authors containsObject:clean] == NO) [authors addObject:clean];
            }
        }
    }
    
    NSString *rawTranslators = [labels objectForKey:@"译者"];
    if ([NSString isEmptyString:rawTranslators] == NO) {
        for (NSString *part in [rawTranslators componentsSeparatedByString:@"/"]) {
            NSString *clean = [BDSKChineseWebParserHelper cleanCreatorName:part detectedRole:NULL stripAffiliationDigits:NO];
            if ([NSString isEmptyString:clean] == NO && [translators containsObject:clean] == NO)
                [translators addObject:clean];
        }
    }
    
    if ([authors count] > 0)
        [fields setObject:[authors componentsJoinedByString:@" and "] forKey:BDSKAuthorString];
    if ([editors count] > 0)
        [fields setObject:[editors componentsJoinedByString:@" and "] forKey:BDSKEditorString];
    if ([translators count] > 0)
        [fields setObject:[translators componentsJoinedByString:@" and "] forKey:@"Translator"];
    
    // Publisher & Date
    NSString *pubStr = [labels objectForKey:@"出版社"];
    NSString *dateRaw = [labels objectForKey:@"出版年"];
    if (isRead && [NSString isEmptyString:pubStr] == NO) {
        NSArray<NSString *> *pubParts = [pubStr componentsSeparatedByString:@"/"];
        pubStr = [[pubParts firstObject] stringByRemovingSurroundingWhitespaceAndNewlines];
        if ([pubParts count] > 1 && [NSString isEmptyString:dateRaw])
            dateRaw = [[pubParts objectAtIndex:1] stringByRemovingSurroundingWhitespaceAndNewlines];
    }
    if ([NSString isEmptyString:pubStr] == NO)
        [fields setObject:pubStr forKey:BDSKPublisherString];
    
    NSString *normDate = [BDSKChineseWebParserHelper normalizeDateString:dateRaw];
    NSString *yr = [BDSKChineseWebParserHelper extractYearFromString:normDate];
    if (yr) [fields setObject:yr forKey:BDSKYearString];
    if ([normDate length] > 4) [fields setObject:normDate forKey:BDSKDateString];
    
    NSString *series = [labels objectForKey:@"丛书"];
    if ([NSString isEmptyString:series] == NO)
        [fields setObject:series forKey:BDSKSeriesString];
    
    NSString *pages = [BDSKChineseWebParserHelper firstMatchInString:[labels objectForKey:@"页数"] pattern:@"(\\d+)" groupIndex:1] ?: [labels objectForKey:@"页数"];
    if ([NSString isEmptyString:pages] == NO)
        [fields setObject:pages forKey:BDSKPagesString];
    
    NSString *isbn = [labels objectForKey:@"ISBN"];
    if ([NSString isEmptyString:isbn] == NO)
        [fields setObject:isbn forKey:@"Isbn"];
    
    NSString *cleanAbs = [[abstractText stringByCollapsingWhitespaceAndNewlines] stringByRemovingSurroundingWhitespaceAndNewlines];
    if ([NSString isEmptyString:cleanAbs] == NO)
        [fields setObject:cleanAbs forKey:BDSKAbstractString];
    
    NSString *kwStr = [BDSKChineseWebParserHelper joinedKeywords:tags];
    if (kwStr)
        [fields setObject:kwStr forKey:BDSKKeywordsString];
    
    NSString *urlStr = [url absoluteString];
    NSArray<NSString *> *urls = [NSString isEmptyString:urlStr] ? @[] : @[urlStr];
    return [[BibItem alloc] initWithType:BDSKBookString citeKey:nil pubFields:fields URLStrings:urls];
}

+ (nullable BibItem *)itemFromDOMDocument:(DOMDocument *)domDoc sourceURL:(NSURL *)url {
    DOMElement *root = [domDoc documentElement];
    if (root == nil)
        return nil;
    
    NSString *title = [[root singleNodeForXPath:@".//h1"] textString];
    if ([NSString isEmptyString:title])
        return nil;
    
    BOOL isRead = [[[url host] lowercaseString] isEqualToString:@"read.douban.com"];
    NSMutableString *infoBuf = [NSMutableString string];
    if (isRead) {
        for (DOMNode *p in [root nodesForXPath:@".//*[contains(@class,'article-meta')]/p"]) {
            DOMNode *lbl = [p singleNodeForXPath:@"./*[1]"];
            NSString *k = [[lbl textString] stringByTrimmingCharactersInSet:[NSCharacterSet characterSetWithCharactersInString:@":： \t"]];
            NSMutableArray<NSString *> *items = [NSMutableArray array];
            for (DOMNode *ai in [p nodesForXPath:@".//*[contains(@class,'author-item')]"]) {
                NSString *t = [[ai textString] stringByRemovingSurroundingWhitespaceAndNewlines];
                if ([t length] > 0) [items addObject:t];
            }
            NSString *v = ([items count] > 0) ? [items componentsJoinedByString:@" / "] : [[[p textString] stringByRemovingPrefix:[lbl textString] ?: @""] stringByRemovingSurroundingWhitespaceAndNewlines];
            if ([k length] > 0 && [v length] > 0)
                [infoBuf appendFormat:@"%@: %@\n", k, v];
        }
    } else {
        DOMNode *infoNode = [root singleNodeForXPath:@".//*[@id='info']"];
        [self appendTextWithLineBreaksFromDOMNode:infoNode intoString:infoBuf];
    }
    NSDictionary<NSString *, NSString *> *labels = [self parseInfoLabelsFromMultilineText:infoBuf];
    
    DOMNode *introNode = [root singleNodeForXPath:@".//*[@id='link-report']//*[contains(@class,'hidden')]//*[contains(@class,'intro')]"]
                      ?: [root singleNodeForXPath:@".//*[@id='link-report']//*[contains(@class,'intro')]"]
                      ?: [root singleNodeForXPath:@".//*[contains(@class,'ark-article-abstract') or contains(@class,'abstract')]"];
    NSString *abstractText = [introNode textString];
    
    NSMutableArray<NSString *> *tags = [NSMutableArray array];
    for (DOMNode *tNode in [root nodesForXPath:@".//*[contains(@class,'tags')]//a/span[1] | .//*[@id='db-tags-section']//a"]) {
        NSString *t = [tNode textString];
        if ([t length] > 0) [tags addObject:t];
    }
    
    return [self buildBookItemWithTitle:title labels:labels abstract:abstractText tags:tags isRead:isRead sourceURL:url];
}

+ (nullable BibItem *)itemFromHTMLString:(NSString *)htmlString sourceURL:(NSURL *)url {
    NSXMLDocument *xmlDoc = [BDSKChineseWebParserHelper xmlDocumentFromHTMLString:htmlString];
    NSXMLElement *root = [xmlDoc rootElement];
    if (root == nil)
        return nil;
    
    NSString *title = [[[root nodesForXPath:@".//h1" error:NULL] firstObject] stringValue];
    if ([NSString isEmptyString:title])
        return nil;
    
    BOOL isRead = [[[url host] lowercaseString] isEqualToString:@"read.douban.com"];
    NSMutableString *infoBuf = [NSMutableString string];
    if (isRead) {
        for (NSXMLNode *p in [root nodesForXPath:@".//*[contains(@class,'article-meta')]/p" error:NULL]) {
            NSXMLNode *lbl = [[p nodesForXPath:@"./*[1]" error:NULL] firstObject];
            NSString *k = [[lbl stringValue] stringByTrimmingCharactersInSet:[NSCharacterSet characterSetWithCharactersInString:@":： \t\r\n"]];
            NSArray<NSXMLNode *> *ais = [p nodesForXPath:@".//*[contains(@class,'author-item')]" error:NULL];
            NSString *v = nil;
            if ([ais count] > 0) {
                v = [[ais valueForKey:@"stringValue"] componentsJoinedByString:@" / "];
            } else {
                v = [[[p stringValue] stringByRemovingPrefix:[lbl stringValue] ?: @""] stringByRemovingSurroundingWhitespaceAndNewlines];
            }
            if ([k length] > 0 && [v length] > 0)
                [infoBuf appendFormat:@"%@: %@\n", k, v];
        }
    } else {
        NSXMLNode *infoNode = [[root nodesForXPath:@".//*[@id='info']" error:NULL] firstObject];
        [self appendTextWithLineBreaksFromXMLNode:infoNode intoString:infoBuf];
    }
    NSDictionary<NSString *, NSString *> *labels = [self parseInfoLabelsFromMultilineText:infoBuf];
    
    NSXMLNode *introNode = [[root nodesForXPath:@".//*[@id='link-report']//*[contains(@class,'hidden')]//*[contains(@class,'intro')]" error:NULL] firstObject]
                        ?: [[root nodesForXPath:@".//*[@id='link-report']//*[contains(@class,'intro')]" error:NULL] firstObject];
    NSString *abstractText = [introNode stringValue];
    
    NSMutableArray<NSString *> *tags = [NSMutableArray array];
    for (NSXMLNode *tNode in [root nodesForXPath:@".//*[contains(@class,'tags')]//a/span[1] | .//*[@id='db-tags-section']//a" error:NULL]) {
        NSString *t = [[tNode stringValue] stringByRemovingSurroundingWhitespaceAndNewlines];
        if ([t length] > 0) [tags addObject:t];
    }
    
    return [self buildBookItemWithTitle:title labels:labels abstract:abstractText tags:tags isRead:isRead sourceURL:url];
}

#pragma mark - Lifecycle & Search List Handling

- (void)cancel {
    waitingForDOM = NO;
    [domPollTimer invalidate];
    domPollTimer = nil;
    [super cancel];
}

- (BOOL)canFinishWithItems:(NSArray *)items success:(BOOL *)success {
    if (waitingForDOM) {
        if (success) *success = NO;
        return NO;
    }
    return [super canFinishWithItems:items success:success];
}

- (BOOL)dispatchDoubanAllowingWait:(BOOL)allowWait {
    NSURL *pageURL = [self URL];
    DOMDocument *domDoc = [self domDocument];
    
    if ([[self class] isSingleSubjectURL:pageURL]) {
        BibItem *item = [[self class] itemFromDOMDocument:domDoc sourceURL:pageURL];
        if (item != nil) {
            waitingForDOM = NO;
            NSArray<BibItem *> *items = @[item];
            [BDSKChineseWebParserHelper assignSuggestedCiteKeysToItems:items forParser:self];
            [[self delegate] webParser:self didFindItems:items];
            if ([self finishedStarting])
                [[self delegate] webParser:self didFinishWithSuccess:YES error:nil];
            return YES;
        }
        return NO;
    }
    
    // Search / Tag / Top250 list page
    DOMElement *root = [domDoc documentElement];
    NSArray<DOMNode *> *candidateLinks = [root nodesForXPath:@".//*[contains(@class,'title')]//a | .//h2//a | .//td//*[contains(@class,'pl2')]//a"];
    NSMutableOrderedSet<NSString *> *seenURLs = [NSMutableOrderedSet orderedSet];
    NSMutableArray<NSDictionary<NSString *, id> *> *targets = [NSMutableArray array];
    
    for (DOMNode *aNode in candidateLinks) {
        NSString *href = [aNode stringValueOfAttribute:@"href"];
        if ([NSString isEmptyString:href])
            continue;
        NSString *absHref = [[NSURL URLWithString:href relativeToURL:pageURL] absoluteString];
        NSString *subjectURL = [[self class] normalizedDoubanSubjectURLString:absHref];
        NSString *title = [[aNode textString] stringByRemovingSurroundingWhitespaceAndNewlines];
        if (subjectURL == nil || [NSString isEmptyString:title] || [seenURLs containsObject:subjectURL])
            continue;
        [seenURLs addObject:subjectURL];
        
        // Build fallback item from card summary (.subject-cast / .abstract / .pub)
        NSMutableDictionary<NSString *, NSString *> *fbFields = [NSMutableDictionary dictionaryWithObject:title forKey:BDSKTitleString];
        DOMNode *card = [aNode singleNodeForXPath:@"ancestor::*[contains(@class,'item-root') or contains(@class,'result') or contains(@class,'subject-item') or self::tr][1]"];
        NSString *metaLine = [[[card singleNodeForXPath:@".//*[contains(@class,'abstract') or contains(@class,'subject-cast') or contains(@class,'pub')]"] textString] stringByRemovingSurroundingWhitespaceAndNewlines];
        if ([NSString isEmptyString:metaLine] == NO) {
            NSString *yr = [BDSKChineseWebParserHelper extractYearFromString:metaLine];
            if (yr) [fbFields setObject:yr forKey:BDSKYearString];
            NSArray<NSString *> *slashParts = [metaLine componentsSeparatedByString:@"/"];
            if ([slashParts count] >= 1) {
                NSString *firstAuth = [BDSKChineseWebParserHelper cleanCreatorName:[slashParts firstObject] detectedRole:NULL stripAffiliationDigits:NO];
                if ([firstAuth length] > 0) [fbFields setObject:firstAuth forKey:BDSKAuthorString];
            }
            for (NSString *sp in slashParts) {
                NSString *trimmed = [sp stringByRemovingSurroundingWhitespaceAndNewlines];
                if ([trimmed containsString:@"出版社"] || [trimmed containsString:@"书局"] || [trimmed containsString:@"Press"]) {
                    [fbFields setObject:trimmed forKey:BDSKPublisherString];
                    break;
                }
            }
        }
        BibItem *fbItem = [[BibItem alloc] initWithType:BDSKBookString citeKey:nil pubFields:fbFields URLStrings:@[subjectURL]];
        [targets addObject:@{@"url": subjectURL, @"fallbackItem": fbItem}];
        if ([targets count] >= 15)
            break;
    }
    
    if ([targets count] > 0) {
        waitingForDOM = NO;
        for (NSDictionary<NSString *, id> *t in targets) {
            NSURL *u = [NSURL URLWithString:[t objectForKey:@"url"]];
            NSMutableURLRequest *req = [NSMutableURLRequest requestWithURL:u cachePolicy:NSURLRequestReturnCacheDataElseLoad timeoutInterval:15.0];
            if (pageURL) [req setValue:[pageURL absoluteString] forHTTPHeaderField:@"Referer"];
            [self addDownloadWithRequest:req contextInfo:t];
        }
        return YES;
    }
    
    if (allowWait) {
        if (domPollTimer == nil) {
            waitingForDOM = YES;
            __weak BDSKDoubanParser *weakSelf = self;
            domPollTimer = [NSTimer scheduledTimerWithTimeInterval:BDSKDoubanDOMPollInterval repeats:YES block:^(NSTimer *timer) {
                BDSKDoubanParser *strongSelf = weakSelf;
                if (strongSelf == nil || [strongSelf delegate] == nil) { [timer invalidate]; return; }
                strongSelf->domPollAttempts++;
                BOOL more = (strongSelf->domPollAttempts < BDSKDoubanMaxDOMPollAttempts);
                if ([strongSelf dispatchDoubanAllowingWait:more]) {
                    [strongSelf->domPollTimer invalidate];
                    strongSelf->domPollTimer = nil;
                } else if (more == NO) {
                    [strongSelf->domPollTimer invalidate];
                    strongSelf->domPollTimer = nil;
                    strongSelf->waitingForDOM = NO;
                    [[strongSelf delegate] webParser:strongSelf didFinishWithSuccess:NO error:nil];
                }
            }];
        }
        return NO;
    }
    return NO;
}

- (void)startCitationDownloads {
    domPollAttempts = 0;
    [self dispatchDoubanAllowingWait:YES];
}

- (void)downloadDidFinish:(BDSKCitationDownload *)download {
    NSDictionary<NSString *, id> *ctx = [[download contextInfo] isKindOfClass:[NSDictionary class]] ? [download contextInfo] : nil;
    BibItem *item = nil;
    if ([download error] == nil && [[download data] length] > 0) {
        NSString *html = [BDSKChineseWebParserHelper stringFromData:[download data] textEncodingName:nil];
        NSURL *u = [NSURL URLWithString:[ctx objectForKey:@"url"]] ?: [download URL];
        item = [[self class] itemFromHTMLString:html sourceURL:u];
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

+ (NSString *)name { return @"Douban Books (豆瓣读书)"; }
+ (NSString *)address { return @"https://book.douban.com/"; }
+ (NSString *)info { return NSLocalizedString(@"Douban Books (豆瓣读书) Chinese and international book metadata catalog.", @"Description for Douban Books site"); }
+ (BDSKParserFeature)feature { return BDSKParserFeaturePublic; }

@end
