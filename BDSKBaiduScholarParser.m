//
//  BDSKBaiduScholarParser.m
//  BibDesk
//
//  Baidu Scholar (百度学术 xueshu.baidu.com) web parser.
//  Ported from Zotero Translators CN (Baidu Scholar.js).
//

#import "BDSKBaiduScholarParser.h"
#import "BDSKChineseWebParserHelper.h"
#import "BDSKRISParser.h"
#import "BibItem.h"
#import "BDSKStringConstants.h"
#import "DOMNode_BDSKExtensions.h"
#import "NSURL_BDSKExtensions.h"
#import "NSString_BDSKExtensions.h"

static const NSTimeInterval BDSKBaiduDOMPollInterval = 0.5;
static const NSUInteger BDSKBaiduMaxDOMPollAttempts = 8; // 4s max for SPA detail page hydration

@implementation BDSKBaiduScholarParser

+ (BOOL)isBaiduScholarURL:(NSURL *)url {
    if (url == nil)
        return NO;
    NSString *host = [[url host] lowercaseString] ?: @"";
    return [url hasDomain:@"xueshu.baidu.com"] || [host containsString:@"xueshu-baidu-com"];
}

+ (BOOL)shouldMonitorURL:(NSURL *)url {
    return [self isBaiduScholarURL:url];
}

+ (BOOL)isDetailPageURL:(NSURL *)url {
    if ([self isBaiduScholarURL:url] == NO)
        return NO;
    NSString *path = [[url path] lowercaseString] ?: @"";
    NSString *query = [[[url query] stringByRemovingPercentEncoding] ?: [url query] lowercaseString] ?: @"";
    if ([path containsString:@"/paper/show"] ||
        [path containsString:@"/browse/detail"] ||
        [path containsString:@"/paper/detail"])
        return YES;
    if ([query containsString:@"paperid="] || [query containsString:@"paperuri="] || [query containsString:@"paperuri:"])
        return YES;
    return NO;
}

+ (nullable NSString *)extractPaperIDFromURL:(NSURL *)url document:(nullable DOMDocument *)domDoc {
    NSString *abs = [url absoluteString] ?: @"";
    NSString *paperID = [BDSKChineseWebParserHelper firstMatchInString:abs pattern:@"[?&]paperid=([A-Za-z0-9_-]+)" groupIndex:1];
    if ([NSString isEmptyString:paperID]) {
        NSString *decoded = [abs stringByRemovingPercentEncoding] ?: abs;
        paperID = [BDSKChineseWebParserHelper firstMatchInString:decoded pattern:@"paperuri[=:]\\(?([A-Za-z0-9_-]{12,})\\)?" groupIndex:1];
    }
    DOMElement *root = [domDoc documentElement];
    if ([NSString isEmptyString:paperID] && root != nil) {
        DOMNode *collectNode = [root singleNodeForXPath:@".//*[@data-paperid][1]"];
        paperID = [[collectNode stringValueOfAttribute:@"data-paperid"] stringByRemovingSurroundingWhitespaceAndNewlines];
    }
    if ([NSString isEmptyString:paperID] && root != nil) {
        NSArray<DOMNode *> *scripts = [root nodesForXPath:@".//script[contains(text(),'paperid') or contains(text(),'longSign') or contains(text(),'paper_id')]"];
        for (DOMNode *sc in scripts) {
            NSString *txt = [sc textContent];
            paperID = [BDSKChineseWebParserHelper firstMatchInString:txt pattern:@"['\"]?(?:paperid|paper_id|longSign)['\"]?\\s*[:=]\\s*['\"]([A-Za-z0-9_-]{16,})['\"]" groupIndex:1];
            if ([NSString isEmptyString:paperID] == NO)
                break;
        }
    }
    return [NSString isEmptyString:paperID] ? nil : paperID;
}

+ (nullable NSString *)paperTypeCodeFromDocument:(DOMDocument *)domDocument {
    DOMElement *root = [domDocument documentElement];
    if (root == nil)
        return nil;
    NSArray<DOMNode *> *scripts = [root nodesForXPath:@".//script[contains(text(),'paperType')]"];
    for (DOMNode *sNode in scripts) {
        NSString *code = [BDSKChineseWebParserHelper firstMatchInString:[sNode textContent] pattern:@"['\"]?paperType['\"]?\\s*:\\s*['\"]?(\\d+)['\"]?" groupIndex:1];
        if ([NSString isEmptyString:code] == NO)
            return code;
    }
    return nil;
}

+ (NSArray<DOMNode *> *)searchResultLinksInDocument:(DOMDocument *)domDocument {
    DOMElement *root = [domDocument documentElement];
    if (root == nil)
        return @[];
    return [root nodesForXPath:@".//h3/a[contains(@href,'show?paperid=') or contains(@href,'detail?paperid=') or contains(@href,'cmd=paper_forward')]"] ?: @[];
}

+ (BOOL)canParseDocument:(DOMDocument *)domDocument fromURL:(NSURL *)url {
    if ([self isBaiduScholarURL:url] == NO || domDocument == nil)
        return NO;
    if ([self isDetailPageURL:url])
        return YES;
    if ([self paperTypeCodeFromDocument:domDocument] != nil)
        return YES;
    if ([[self searchResultLinksInDocument:domDocument] count] > 0)
        return YES;
    DOMElement *root = [domDocument documentElement];
    if ([root singleNodeForXPath:@".//*[contains(concat(' ',normalize-space(@class),' '),' main-info ')]//h3"] != nil)
        return YES;
    return NO;
}

#pragma mark - DOM Extraction & RIS Citation Endpoint

+ (NSDictionary<NSString *, NSString *> *)labeledValuesInRoot:(DOMElement *)root {
    NSMutableDictionary<NSString *, NSString *> *dict = [NSMutableDictionary dictionary];
    NSArray<DOMNode *> *wrappers = [root nodesForXPath:@".//*[contains(concat(' ',normalize-space(@class),' '),' c_content ')]/*[substring(@class, string-length(@class) - 2) = '_wr']"];
    for (DOMNode *wr in wrappers) {
        DOMNode *labelNode = [wr singleNodeForXPath:@"./*[contains(@class,'label')]"];
        DOMNode *mainNode = [wr singleNodeForXPath:@".//*[starts-with(@class,'kw_main') or contains(@class,'_text')]"];
        NSString *key = [[labelNode textString] stringByReplacingOccurrencesOfString:@" " withString:@""];
        key = [key stringByTrimmingCharactersInSet:[NSCharacterSet characterSetWithCharactersInString:@"[]【】:： \t\r\n"]];
        NSString *val = [[mainNode textString] stringByRemovingSurroundingWhitespaceAndNewlines];
        if ([NSString isEmptyString:key] || [NSString isEmptyString:val]) {
            NSString *full = [[wr textString] stringByRemovingSurroundingWhitespaceAndNewlines];
            key = [BDSKChineseWebParserHelper firstMatchInString:full pattern:@"^[\\[【]?([^\\]】:：]+)[\\]】:：]" groupIndex:1];
            key = [[key stringByReplacingOccurrencesOfString:@" " withString:@""] stringByRemovingSurroundingWhitespaceAndNewlines];
            val = [BDSKChineseWebParserHelper firstMatchInString:full pattern:@"^[\\[【]?[^\\]】:：]+[\\]】:：]\\s*(.+)$" groupIndex:1];
        }
        if ([NSString isEmptyString:key] == NO && [NSString isEmptyString:val] == NO && [dict objectForKey:key] == nil)
            [dict setObject:val forKey:key];
    }
    return dict;
}

- (NSDictionary<NSString *, id> *)detailContextFromDocument:(DOMDocument *)domDoc pageURL:(NSURL *)pageURL {
    DOMElement *root = [domDoc documentElement];
    NSMutableDictionary<NSString *, id> *ctx = [NSMutableDictionary dictionary];
    if (root == nil)
        return ctx;
    
    NSString *paperID = [[self class] extractPaperIDFromURL:pageURL document:domDoc];
    if ([NSString isEmptyString:paperID] == NO) {
        [ctx setObject:paperID forKey:@"paperID"];
        [ctx setObject:[NSString stringWithFormat:@"https://xueshu.baidu.com/usercenter/paper/show?paperid=%@", paperID] forKey:@"url"];
    } else if (pageURL) {
        [ctx setObject:[pageURL absoluteString] forKey:@"url"];
    }
    
    NSString *paperTypeCode = [[self class] paperTypeCodeFromDocument:domDoc];
    if (paperTypeCode)
        [ctx setObject:paperTypeCode forKey:@"paperTypeCode"];
    
    // Title: support classic (.main-info h3), modern SPA (h1 / .paper-title), meta tag, and document.title fallback
    NSString *title = [[[root singleNodeForXPath:@".//*[contains(concat(' ',normalize-space(@class),' '),' main-info ')]//h3"] textString] stringByRemovingSurroundingWhitespaceAndNewlines];
    if ([NSString isEmptyString:title])
        title = [[[root singleNodeForXPath:@".//head/meta[@name='citation_title']"] stringValueOfAttribute:@"content"] stringByRemovingSurroundingWhitespaceAndNewlines];
    if ([NSString isEmptyString:title])
        title = [[[root singleNodeForXPath:@".//*[contains(@class,'paper-title') or contains(@class,'paperTitle') or contains(@class,'detail-title')]"] textString] stringByRemovingSurroundingWhitespaceAndNewlines];
    if ([NSString isEmptyString:title])
        title = [[[root singleNodeForXPath:@".//h1"] textString] stringByRemovingSurroundingWhitespaceAndNewlines];
    if ([NSString isEmptyString:title]) {
        NSString *docTitle = [[domDoc title] stringByRemovingSurroundingWhitespaceAndNewlines];
        NSRegularExpression *suffixRe = [NSRegularExpression regularExpressionWithPattern:@"\\s*[-–—_]\\s*(?:百度学术|Baidu Scholar).*$" options:NSRegularExpressionCaseInsensitive error:NULL];
        docTitle = [suffixRe stringByReplacingMatchesInString:docTitle ?: @"" options:0 range:NSMakeRange(0, [docTitle length]) withTemplate:@""];
        docTitle = [docTitle stringByRemovingSurroundingWhitespaceAndNewlines];
        if ([docTitle length] > 0 && [docTitle isEqualToString:@"百度学术"] == NO)
            title = docTitle;
    }
    if ([NSString isEmptyString:title] == NO)
        [ctx setObject:title forKey:@"title"];
    
    // Authors (classic + modern SPA + meta)
    NSMutableArray<NSString *> *authors = [NSMutableArray array];
    NSArray<DOMNode *> *authorSpans = [root nodesForXPath:@".//*[contains(concat(' ',normalize-space(@class),' '),' author_text ')]/span | .//*[contains(concat(' ',normalize-space(@class),' '),' author_wr ')]//*[starts-with(@class,'kw_main')]/span"];
    if ([authorSpans count] == 0)
        authorSpans = [root nodesForXPath:@".//*[contains(@class,'author-list') or contains(@class,'authorList')]//a | .//*[contains(@class,'author-list') or contains(@class,'authorList')]//span"];
    for (DOMNode *sp in authorSpans) {
        NSString *a = [BDSKChineseWebParserHelper cleanCreatorName:[sp textString] detectedRole:NULL stripAffiliationDigits:YES];
        if ([a length] > 0 && [authors containsObject:a] == NO)
            [authors addObject:a];
    }
    if ([authors count] == 0) {
        for (DOMNode *mNode in [root nodesForXPath:@".//head/meta[@name='citation_author']"]) {
            NSString *a = [BDSKChineseWebParserHelper cleanCreatorName:[mNode stringValueOfAttribute:@"content"] detectedRole:NULL stripAffiliationDigits:YES];
            if ([a length] > 0 && [authors containsObject:a] == NO)
                [authors addObject:a];
        }
    }
    if ([authors count] > 0)
        [ctx setObject:[authors componentsJoinedByString:@" and "] forKey:@"author"];
    
    NSString *abstractText = [[[root singleNodeForXPath:@".//p[contains(concat(' ',normalize-space(@class),' '),' abstract ')]"] textString] stringByRemovingSurroundingWhitespaceAndNewlines];
    if ([NSString isEmptyString:abstractText])
        abstractText = [[[root singleNodeForXPath:@".//*[contains(@class,'abstract-content') or contains(@class,'abstractContent')]"] textString] stringByRemovingSurroundingWhitespaceAndNewlines];
    if ([abstractText hasSuffix:@"更多"])
        abstractText = [[abstractText substringToIndex:[abstractText length] - 2] stringByRemovingSurroundingWhitespaceAndNewlines];
    if ([NSString isEmptyString:abstractText] == NO)
        [ctx setObject:abstractText forKey:@"abstract"];
    
    NSString *doi = [[[root singleNodeForXPath:@".//*[contains(@data-click,'doi')]"] textString] stringByRemovingSurroundingWhitespaceAndNewlines];
    if ([doi hasCaseInsensitivePrefix:@"info:doi/"])
        doi = [doi substringFromIndex:9];
    else if ([doi hasCaseInsensitivePrefix:@"doi:"])
        doi = [[doi substringFromIndex:4] stringByRemovingSurroundingWhitespaceAndNewlines];
    if ([NSString isEmptyString:doi] == NO)
        [ctx setObject:doi forKey:@"doi"];
    
    NSString *degreeName = [[[root singleNodeForXPath:@".//*[contains(@data-click,'degree_name')]"] textString] stringByRemovingSurroundingWhitespaceAndNewlines];
    if ([NSString isEmptyString:degreeName] == NO)
        [ctx setObject:degreeName forKey:@"degree"];
    
    NSString *meetingPlace = [[[root singleNodeForXPath:@".//*[contains(@data-click,'meeting_place')]"] textString] stringByRemovingSurroundingWhitespaceAndNewlines];
    if ([NSString isEmptyString:meetingPlace] == NO)
        [ctx setObject:meetingPlace forKey:@"place"];
    
    NSString *yearText = [[[root singleNodeForXPath:@".//*[contains(@class,'year_wr')]//*[starts-with(@class,'kw_main')]"] textString] stringByRemovingSurroundingWhitespaceAndNewlines];
    if ([NSString isEmptyString:yearText] == NO)
        [ctx setObject:yearText forKey:@"date"];
    
    NSString *publisherText = [[[root singleNodeForXPath:@".//*[contains(@class,'publisher_wr')]//*[starts-with(@class,'kw_main')]"] textString] stringByRemovingSurroundingWhitespaceAndNewlines];
    if ([NSString isEmptyString:publisherText] == NO)
        [ctx setObject:publisherText forKey:@"publisher"];
    
    // Keywords (div.kw_wr a)
    NSArray<DOMNode *> *kwNodes = [root nodesForXPath:@".//div[contains(concat(' ',normalize-space(@class),' '),' kw_wr ')]//a"];
    NSMutableArray<NSString *> *rawKws = [NSMutableArray array];
    if ([kwNodes count] == 1) {
        NSString *single = [[kwNodes firstObject] textString] ?: @"";
        [rawKws addObjectsFromArray:[single componentsSeparatedByCharactersInSet:[NSCharacterSet characterSetWithCharactersInString:@"；;"]]];
    } else {
        for (DOMNode *kNode in kwNodes) {
            NSString *t = [kNode textString];
            if ([t length] > 0)
                [rawKws addObject:t];
        }
    }
    NSString *keywords = [BDSKChineseWebParserHelper joinedKeywords:rawKws];
    if (keywords)
        [ctx setObject:keywords forKey:@"keywords"];
    
    NSDictionary<NSString *, NSString *> *labels = [[self class] labeledValuesInRoot:root];
    if ([labels count] > 0)
        [ctx setObject:labels forKey:@"labels"];
    
    // Construct DOM fallback item
    BibItem *fallback = [[self class] itemFromRISString:nil context:ctx];
    if (fallback)
        [ctx setObject:fallback forKey:@"fallbackItem"];
    
    return ctx;
}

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

- (BOOL)dispatchBaiduScholarAllowingWait:(BOOL)allowWait {
    DOMDocument *domDoc = [self domDocument];
    NSURL *pageURL = [self URL];
    BOOL isDetail = [[self class] isDetailPageURL:pageURL] || ([[self class] paperTypeCodeFromDocument:domDoc] != nil);
    
    // 1. Single paper detail page (checked FIRST so related-paper links on detail pages do not hijack into search mode)
    if (isDetail) {
        NSDictionary<NSString *, id> *detailCtx = [self detailContextFromDocument:domDoc pageURL:pageURL];
        NSString *paperID = [detailCtx objectForKey:@"paperID"];
        NSString *domTitle = [detailCtx objectForKey:@"title"];
        
        // Wait briefly if SPA detail page has not yet rendered its DOM metadata
        if (allowWait && [NSString isEmptyString:domTitle] && domPollAttempts < 4) {
            if (domPollTimer == nil) {
                waitingForDOM = YES;
                __weak BDSKBaiduScholarParser *weakSelf = self;
                domPollTimer = [NSTimer scheduledTimerWithTimeInterval:BDSKBaiduDOMPollInterval repeats:YES block:^(NSTimer *timer) {
                    BDSKBaiduScholarParser *strongSelf = weakSelf;
                    if (strongSelf == nil || [strongSelf delegate] == nil) { [timer invalidate]; return; }
                    strongSelf->domPollAttempts++;
                    BOOL more = (strongSelf->domPollAttempts < BDSKBaiduMaxDOMPollAttempts);
                    if ([strongSelf dispatchBaiduScholarAllowingWait:more]) {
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
        
        NSInteger typeNum = [[detailCtx objectForKey:@"paperTypeCode"] integerValue];
        // For standard (6) and report (7), Baidu Scholar.js scrapes DOM directly rather than RIS
        if ([NSString isEmptyString:paperID] == NO && typeNum != 6 && typeNum != 7) {
            waitingForDOM = NO;
            NSURL *risURL = [NSURL URLWithString:[NSString stringWithFormat:@"https://xueshu.baidu.com/u/citation?type=ris&paperid=%@", paperID]];
            NSMutableURLRequest *req = [NSMutableURLRequest requestWithURL:risURL cachePolicy:NSURLRequestReturnCacheDataElseLoad timeoutInterval:15.0];
            if (pageURL)
                [req setValue:[pageURL absoluteString] forHTTPHeaderField:@"Referer"];
            [self addDownloadWithRequest:req contextInfo:detailCtx];
            return YES;
        } else {
            BibItem *fb = [detailCtx objectForKey:@"fallbackItem"];
            if (fb) {
                waitingForDOM = NO;
                NSArray<BibItem *> *items = @[fb];
                [BDSKChineseWebParserHelper assignSuggestedCiteKeysToItems:items forParser:self];
                [[self delegate] webParser:self didFindItems:items];
                if ([self finishedStarting])
                    [[self delegate] webParser:self didFinishWithSuccess:YES error:nil];
                return YES;
            }
        }
        return NO;
    }
    
    // 2. Multiple search results page
    NSArray<DOMNode *> *resultLinks = [[self class] searchResultLinksInDocument:domDoc];
    if ([resultLinks count] > 0) {
        waitingForDOM = NO;
        NSMutableArray<BibItem *> *immediateFallbacks = [NSMutableArray array];
        NSMutableSet<NSString *> *seenURLs = [NSMutableSet set];
        for (DOMNode *linkNode in resultLinks) {
            NSString *href = [[linkNode stringValueOfAttribute:@"href"] stringByRemovingSurroundingWhitespaceAndNewlines];
            NSString *title = [[linkNode textString] stringByRemovingSurroundingWhitespaceAndNewlines];
            if ([NSString isEmptyString:href] || [NSString isEmptyString:title])
                continue;
            NSURL *itemURL = [NSURL URLWithString:href relativeToURL:pageURL];
            NSString *absURLStr = [itemURL absoluteString];
            if ([NSString isEmptyString:absURLStr] || [seenURLs containsObject:absURLStr])
                continue;
            [seenURLs addObject:absURLStr];
            
            // Build row fallback from parent result container (.sc_content / .result)
            DOMNode *card = [linkNode singleNodeForXPath:@"ancestor::*[contains(@class,'sc_content') or contains(@class,'result')][1]"];
            NSMutableDictionary<NSString *, id> *rowCtx = [NSMutableDictionary dictionary];
            [rowCtx setObject:title forKey:@"title"];
            [rowCtx setObject:absURLStr forKey:@"url"];
            if (card) {
                NSArray<DOMNode *> *authLinks = [card nodesForXPath:@".//*[contains(@class,'sc_info')]//a[contains(@href,'author')]"];
                NSMutableArray<NSString *> *auths = [NSMutableArray array];
                for (DOMNode *aNode in authLinks) {
                    NSString *a = [BDSKChineseWebParserHelper cleanCreatorName:[aNode textString] detectedRole:NULL stripAffiliationDigits:YES];
                    if ([a length] > 0) [auths addObject:a];
                }
                if ([auths count] > 0)
                    [rowCtx setObject:[auths componentsJoinedByString:@" and "] forKey:@"author"];
                NSString *journal = [[[card singleNodeForXPath:@".//*[contains(@class,'sc_info')]//a[contains(@href,'journal') or contains(@data-click,'journal')]"] textString] stringByRemovingSurroundingWhitespaceAndNewlines];
                if ([NSString isEmptyString:journal] == NO)
                    [rowCtx setObject:journal forKey:@"publisher"];
                NSString *yr = [BDSKChineseWebParserHelper extractYearFromString:[[card singleNodeForXPath:@".//*[contains(@class,'sc_info')]"] textString]];
                if (yr)
                    [rowCtx setObject:yr forKey:@"date"];
                NSString *abs = [[[card singleNodeForXPath:@".//*[contains(@class,'c_abstract')]"] textString] stringByRemovingSurroundingWhitespaceAndNewlines];
                if ([NSString isEmptyString:abs] == NO)
                    [rowCtx setObject:abs forKey:@"abstract"];
            }
            BibItem *fb = [[self class] itemFromRISString:nil context:rowCtx];
            if (fb)
                [rowCtx setObject:fb forKey:@"fallbackItem"];
            
            NSString *paperID = [BDSKChineseWebParserHelper firstMatchInString:absURLStr pattern:@"paperid=([A-Za-z0-9_-]+)" groupIndex:1];
            if ([NSString isEmptyString:paperID] == NO) {
                NSString *canonical = [NSString stringWithFormat:@"https://xueshu.baidu.com/usercenter/paper/show?paperid=%@", paperID];
                [rowCtx setObject:canonical forKey:@"url"];
                NSURL *risURL = [NSURL URLWithString:[NSString stringWithFormat:@"https://xueshu.baidu.com/u/citation?type=ris&paperid=%@", paperID]];
                NSMutableURLRequest *req = [NSMutableURLRequest requestWithURL:risURL cachePolicy:NSURLRequestReturnCacheDataElseLoad timeoutInterval:15.0];
                [req setValue:[pageURL absoluteString] forHTTPHeaderField:@"Referer"];
                [self addDownloadWithRequest:req contextInfo:rowCtx];
            } else if (fb != nil) {
                [immediateFallbacks addObject:fb];
            }
        }
        if ([immediateFallbacks count] > 0) {
            [BDSKChineseWebParserHelper assignSuggestedCiteKeysToItems:immediateFallbacks forParser:self];
            [[self delegate] webParser:self didFindItems:immediateFallbacks];
        }
        return YES;
    }
    return NO;
}

- (void)startCitationDownloads {
    domPollAttempts = 0;
    [self dispatchBaiduScholarAllowingWait:YES];
}

#pragma mark - RIS + DOM Enrichment

+ (nullable NSString *)normalizedRISString:(nullable NSString *)rawRIS {
    if ([NSString isEmptyString:rawRIS])
        return nil;
    NSString *s = rawRIS;
    if ([s hasPrefix:@"\uFEFF"])
        s = [s substringFromIndex:1];
    NSMutableArray<NSString *> *cleanLines = [NSMutableArray array];
    for (NSString *line in [s componentsSeparatedByCharactersInSet:[NSCharacterSet newlineCharacterSet]]) {
        NSString *trimmed = [line stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceCharacterSet]];
        if ([trimmed length] > 0)
            [cleanLines addObject:trimmed];
    }
    return [cleanLines count] > 0 ? [cleanLines componentsJoinedByString:@"\n"] : nil;
}

+ (nullable BibItem *)itemFromRISString:(nullable NSString *)risString context:(nullable NSDictionary<NSString *, id> *)context {
    NSString *cleanRIS = [self normalizedRISString:risString];
    BibItem *risItem = nil;
    if ([NSString isEmptyString:cleanRIS] == NO && [BDSKRISParser canParseString:cleanRIS]) {
        NSArray<BibItem *> *parsed = [BDSKRISParser itemsFromString:cleanRIS error:NULL];
        risItem = [parsed firstObject];
    }
    
    NSMutableDictionary<NSString *, NSString *> *fields = [NSMutableDictionary dictionary];
    NSString *pubType = BDSKArticleString;
    
    if (risItem != nil) {
        pubType = [risItem pubType] ?: BDSKArticleString;
        for (NSString *fieldName in @[@"Title", @"Author", @"Journal", @"Booktitle", @"Publisher", @"School", @"Institution", @"Year", @"Month", @"Date", @"Volume", @"Number", @"Pages", @"Abstract", @"Keywords", @"Doi", @"Issn", @"Isbn", @"Address"]) {
            NSString *val = [risItem valueOfField:fieldName inherit:NO];
            if ([NSString isEmptyString:val] == NO)
                [fields setObject:val forKey:fieldName];
        }
    } else if ([NSString isEmptyString:cleanRIS] == NO && [cleanRIS containsString:@"TY  - "]) {
        // Lenient RIS line fallback in case Baidu Scholar returns slightly non-standard RIS header spacing
        NSMutableArray<NSString *> *risAuthors = [NSMutableArray array];
        NSString *sp = nil, *ep = nil;
        for (NSString *line in [cleanRIS componentsSeparatedByString:@"\n"]) {
            if ([line length] < 6 || [[line substringWithRange:NSMakeRange(2, 4)] isEqualToString:@"  - "] == NO)
                continue;
            NSString *tag = [line substringToIndex:2];
            NSString *val = [[line substringFromIndex:6] stringByRemovingSurroundingWhitespaceAndNewlines];
            if ([val length] == 0) continue;
            if ([tag isEqualToString:@"TY"]) {
                if ([val containsString:@"THES"]) pubType = BDSKPhDThesisString;
                else if ([val containsString:@"CONF"] || [val containsString:@"CPAPER"]) pubType = BDSKInproceedingsString;
                else if ([val containsString:@"BOOK"]) pubType = BDSKBookString;
                else if ([val containsString:@"RPRT"]) pubType = BDSKTechreportString;
                else if ([val containsString:@"JOUR"]) pubType = BDSKArticleString;
            } else if ([tag isEqualToString:@"T1"] || [tag isEqualToString:@"TI"]) [fields setObject:val forKey:BDSKTitleString];
            else if ([tag isEqualToString:@"A1"] || [tag isEqualToString:@"AU"]) [risAuthors addObject:val];
            else if ([tag isEqualToString:@"JO"] || [tag isEqualToString:@"JF"] || [tag isEqualToString:@"T2"]) [fields setObject:val forKey:BDSKJournalString];
            else if ([tag isEqualToString:@"PB"]) [fields setObject:val forKey:BDSKPublisherString];
            else if ([tag isEqualToString:@"Y1"] || [tag isEqualToString:@"PY"]) {
                NSString *yr = [BDSKChineseWebParserHelper extractYearFromString:val];
                if (yr) [fields setObject:yr forKey:BDSKYearString];
            } else if ([tag isEqualToString:@"VL"]) [fields setObject:val forKey:BDSKVolumeString];
            else if ([tag isEqualToString:@"IS"]) [fields setObject:val forKey:BDSKNumberString];
            else if ([tag isEqualToString:@"SP"]) sp = val;
            else if ([tag isEqualToString:@"EP"]) ep = val;
            else if ([tag isEqualToString:@"AB"]) [fields setObject:val forKey:BDSKAbstractString];
            else if ([tag isEqualToString:@"DO"]) [fields setObject:val forKey:BDSKDoiString];
        }
        if ([risAuthors count] > 0)
            [fields setObject:[risAuthors componentsJoinedByString:@" and "] forKey:BDSKAuthorString];
        if (sp && ep)
            [fields setObject:[NSString stringWithFormat:@"%@--%@", sp, ep] forKey:BDSKPagesString];
        else if (sp)
            [fields setObject:sp forKey:BDSKPagesString];
    }
    
    // Refine pubType using paperTypeCode & degree info (matching Baidu Scholar.js lines 40-50 & 164-180)
    NSInteger typeCode = [[context objectForKey:@"paperTypeCode"] integerValue];
    NSString *degree = [context objectForKey:@"degree"] ?: @"";
    if (typeCode == 2 || [pubType isEqualToString:BDSKPhDThesisString] || [pubType isEqualToString:BDSKMastersThesisString]) {
        if ([degree containsString:@"硕士"] || [[degree lowercaseString] containsString:@"master"])
            pubType = BDSKMastersThesisString;
        else
            pubType = BDSKPhDThesisString;
        if ([NSString isEmptyString:degree] == NO)
            [fields setObject:([degree hasSuffix:@"学位论文"] ? degree : [degree stringByAppendingString:@"学位论文"]) forKey:BDSKTypeString];
        if ([fields objectForKey:BDSKSchoolString] == nil) {
            NSString *pubOrJour = [fields objectForKey:BDSKPublisherString] ?: [fields objectForKey:BDSKJournalString] ?: [context objectForKey:@"publisher"];
            if ([NSString isEmptyString:pubOrJour] == NO) {
                [fields setObject:pubOrJour forKey:BDSKSchoolString];
                [fields removeObjectForKey:BDSKPublisherString];
                [fields removeObjectForKey:BDSKJournalString];
            }
        }
    } else if (typeCode == 3 || [pubType isEqualToString:BDSKInproceedingsString]) {
        pubType = BDSKInproceedingsString;
        if ([fields objectForKey:BDSKBooktitleString] == nil && [fields objectForKey:BDSKJournalString] != nil) {
            [fields setObject:[fields objectForKey:BDSKJournalString] forKey:BDSKBooktitleString];
            [fields removeObjectForKey:BDSKJournalString];
        }
        NSString *place = [context objectForKey:@"place"];
        if ([NSString isEmptyString:place] == NO)
            [fields setObject:place forKey:BDSKAddressString];
    } else if (typeCode == 4) {
        pubType = BDSKBookString;
        if ([fields objectForKey:BDSKPublisherString] == nil && [context objectForKey:@"publisher"])
            [fields setObject:[context objectForKey:@"publisher"] forKey:BDSKPublisherString];
    } else if (typeCode == 5 || typeCode == 6) {
        pubType = BDSKMiscString;
        NSDictionary *labels = [context objectForKey:@"labels"];
        NSString *stdNo = [labels objectForKey:@"标准号"];
        if ([NSString isEmptyString:stdNo] == NO)
            [fields setObject:[stdNo stringByReplacingOccurrencesOfString:@"-" withString:@"—"] forKey:BDSKNumberString];
        NSString *pubDate = [labels objectForKey:@"发布日期"];
        if ([NSString isEmptyString:pubDate] == NO)
            [fields setObject:pubDate forKey:BDSKDateString];
    } else if (typeCode == 7) {
        pubType = BDSKTechreportString;
        if ([context objectForKey:@"publisher"])
            [fields setObject:[context objectForKey:@"publisher"] forKey:BDSKInstitutionString];
    }
    
    // Enrich missing fields from DOM context (matching fixItem in Baidu Scholar.js)
    if ([fields objectForKey:BDSKTitleString] == nil && [context objectForKey:@"title"])
        [fields setObject:[context objectForKey:@"title"] forKey:BDSKTitleString];
    if ([fields objectForKey:BDSKAuthorString] == nil && [context objectForKey:@"author"])
        [fields setObject:[context objectForKey:@"author"] forKey:BDSKAuthorString];
    if ([fields objectForKey:BDSKJournalString] == nil && [pubType isEqualToString:BDSKArticleString] && [context objectForKey:@"publisher"])
        [fields setObject:[context objectForKey:@"publisher"] forKey:BDSKJournalString];
    if ([fields objectForKey:BDSKAbstractString] == nil && [context objectForKey:@"abstract"])
        [fields setObject:[context objectForKey:@"abstract"] forKey:BDSKAbstractString];
    if ([context objectForKey:@"doi"])
        [fields setObject:[context objectForKey:@"doi"] forKey:BDSKDoiString];
    if ([context objectForKey:@"keywords"])
        [fields setObject:[context objectForKey:@"keywords"] forKey:BDSKKeywordsString];
    
    NSString *ctxDate = [context objectForKey:@"date"];
    if ([fields objectForKey:BDSKYearString] == nil && [NSString isEmptyString:ctxDate] == NO) {
        NSString *normDate = [BDSKChineseWebParserHelper normalizeDateString:ctxDate];
        NSString *yr = [BDSKChineseWebParserHelper extractYearFromString:normDate];
        if (yr)
            [fields setObject:yr forKey:BDSKYearString];
        if ([normDate length] > 4)
            [fields setObject:normDate forKey:BDSKDateString];
    }
    
    if ([NSString isEmptyString:[fields objectForKey:BDSKTitleString]])
        return nil;
    
    NSMutableArray<NSString *> *urls = [NSMutableArray array];
    NSString *urlStr = [context objectForKey:@"url"];
    if ([NSString isEmptyString:urlStr] == NO)
        [urls addObject:urlStr];
    
    return [[BibItem alloc] initWithType:pubType citeKey:nil pubFields:fields URLStrings:urls];
}

- (void)downloadDidFinish:(BDSKCitationDownload *)download {
    NSDictionary<NSString *, id> *ctx = [[download contextInfo] isKindOfClass:[NSDictionary class]] ? [download contextInfo] : nil;
    NSString *risStr = ([download error] == nil) ? [BDSKChineseWebParserHelper stringFromData:[download data] textEncodingName:nil] : nil;
    BibItem *item = [[self class] itemFromRISString:risStr context:ctx];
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

+ (NSString *)name { return @"Baidu Scholar (百度学术)"; }
+ (NSString *)address { return @"https://xueshu.baidu.com/"; }
+ (NSString *)info { return NSLocalizedString(@"Baidu Scholar (百度学术) Chinese and international academic literature search.", @"Description for Baidu Scholar site"); }
+ (BDSKParserFeature)feature { return BDSKParserFeaturePublic; }

@end
