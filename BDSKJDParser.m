//
//  BDSKJDParser.m
//  BibDesk
//
//  JD Books (京东图书 item.jd.com / search.jd.com) web parser.
//  Ported from Zotero Translators CN (Jd.js).
//

#import "BDSKJDParser.h"
#import "BDSKChineseWebParserHelper.h"
#import "BibItem.h"
#import "BDSKStringConstants.h"
#import "DOMNode_BDSKExtensions.h"
#import "NSURL_BDSKExtensions.h"
#import "NSString_BDSKExtensions.h"

static const NSTimeInterval BDSKJDDOMPollInterval = 0.5;
static const NSUInteger BDSKJDMaxDOMPollAttempts = 16;

@implementation BDSKJDParser

+ (BOOL)isJDURL:(NSURL *)url {
    if (url == nil)
        return NO;
    NSString *host = [[url host] lowercaseString] ?: @"";
    return [host isEqualToString:@"item.jd.com"] ||
           [host isEqualToString:@"search.jd.com"] ||
           [host isEqualToString:@"e.jd.com"] ||
           [host isEqualToString:@"book.jd.com"];
}

+ (BOOL)shouldMonitorURL:(NSURL *)url {
    return [self isJDURL:url];
}

+ (BOOL)isBookDetailDOM:(DOMDocument *)domDocument {
    DOMElement *root = [domDocument documentElement];
    if (root == nil)
        return NO;
    if ([root singleNodeForXPath:@".//*[contains(@class,'book-detail-item')] | .//*[@id='p-author']"] != nil)
        return YES;
    NSString *paramText = [[root singleNodeForXPath:@".//*[@id='detail']//*[contains(@class,'p-parameter')]"] textString] ?: @"";
    return [paramText containsString:@"ISBN"] || [paramText containsString:@"出版社"];
}

+ (NSArray<DOMNode *> *)bookSearchRowsInDOM:(DOMDocument *)domDocument {
    DOMElement *root = [domDocument documentElement];
    if (root == nil)
        return @[];
    NSMutableArray<DOMNode *> *bookRows = [NSMutableArray array];
    for (DOMNode *li in [root nodesForXPath:@".//*[@id='J_goodsList']/ul/li[contains(@class,'gl-item')]"]) {
        // Match both <p-bookdetails> custom element (Jd.js) and .p-bookdetails / .p-bi-store / .p-bi-name classes
        DOMNode *bookMarker = [li singleNodeForXPath:@".//p-bookdetails | .//*[contains(@class,'p-bookdetails') or contains(@class,'p-bi-store') or contains(@class,'p-bi-name')]"];
        DOMNode *nameLink = [li singleNodeForXPath:@".//*[contains(@class,'p-name')]//a[@href]"];
        if (bookMarker != nil && nameLink != nil)
            [bookRows addObject:li];
    }
    return bookRows;
}

+ (BOOL)canParseDocument:(DOMDocument *)domDocument fromURL:(NSURL *)url {
    if ([self isJDURL:url] == NO || domDocument == nil)
        return NO;
    NSString *host = [[url host] lowercaseString] ?: @"";
    if ([host isEqualToString:@"item.jd.com"] || [host isEqualToString:@"e.jd.com"])
        return [self isBookDetailDOM:domDocument];
    if ([host isEqualToString:@"search.jd.com"])
        return YES;
    return [self isBookDetailDOM:domDocument] || [[self bookSearchRowsInDOM:domDocument] count] > 0;
}

#pragma mark - Book Detail Builders (DOM & XML)

+ (void)parseAuthorsFromScriptTexts:(NSArray<NSString *> *)scripts
                         authorText:(nullable NSString *)pAuthorText
                          intoArray:(NSMutableArray<NSString *> *)authors
                            editors:(NSMutableArray<NSString *> *)editors
                        translators:(NSMutableArray<NSString *> *)translators {
    for (NSString *scriptBody in scripts) {
        NSString *inside = [BDSKChineseWebParserHelper firstMatchInString:scriptBody pattern:@"authors:\\s*\\[([^\\]]+)\\]" groupIndex:1];
        if ([NSString isEmptyString:inside] == NO) {
            NSRegularExpression *quotedRe = [NSRegularExpression regularExpressionWithPattern:@"['\"]([^'\"]+)['\"]" options:0 error:NULL];
            NSArray<NSTextCheckingResult *> *matches = [quotedRe matchesInString:inside options:0 range:NSMakeRange(0, [inside length])];
            for (NSTextCheckingResult *m in matches) {
                NSString *raw = [inside substringWithRange:[m rangeAtIndex:1]];
                NSString *role = nil;
                NSString *clean = [BDSKChineseWebParserHelper cleanCreatorName:raw detectedRole:&role stripAffiliationDigits:NO];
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
            if ([authors count] + [editors count] + [translators count] > 0)
                return;
        }
    }
    
    // Fallback to #p-author text (already UTF-16 decoded in live WebView DOM)
    if ([NSString isEmptyString:pAuthorText] == NO) {
        for (NSString *group in [pAuthorText componentsSeparatedByCharactersInSet:[NSCharacterSet characterSetWithCharactersInString:@";；"]]) {
            NSString *gTrim = [group stringByRemovingSurroundingWhitespaceAndNewlines];
            if ([gTrim length] == 0) continue;
            NSString *groupRole = @"author";
            if ([BDSKChineseWebParserHelper firstMatchInString:gTrim pattern:@"(翻?译)\\s*$" groupIndex:1])
                groupRole = @"translator";
            else if ([BDSKChineseWebParserHelper firstMatchInString:gTrim pattern:@"(编纂?)\\s*$" groupIndex:1])
                groupRole = @"editor";
            for (NSString *part in [gTrim componentsSeparatedByCharactersInSet:[NSCharacterSet characterSetWithCharactersInString:@",，、"]]) {
                NSString *partRole = nil;
                NSString *clean = [BDSKChineseWebParserHelper cleanCreatorName:part detectedRole:&partRole stripAffiliationDigits:NO];
                if ([NSString isEmptyString:clean]) continue;
                NSString *eff = partRole ?: groupRole;
                if ([eff isEqualToString:@"translator"]) {
                    if ([translators containsObject:clean] == NO) [translators addObject:clean];
                } else if ([eff isEqualToString:@"editor"]) {
                    if ([editors containsObject:clean] == NO) [editors addObject:clean];
                } else {
                    if ([authors containsObject:clean] == NO) [authors addObject:clean];
                }
            }
        }
    }
}

+ (nullable BibItem *)buildJDBookWithTitle:(NSString *)rawTitle
                                    params:(NSDictionary<NSString *, NSString *> *)params
                                   authors:(NSArray<NSString *> *)authors
                                   editors:(NSArray<NSString *> *)editors
                               translators:(NSArray<NSString *> *)translators
                                  abstract:(nullable NSString *)abstractText
                              canonicalURL:(nullable NSString *)canonicalURL
                                 sourceURL:(NSURL *)url {
    NSString *title = [[rawTitle stringByCollapsingWhitespaceAndNewlines] stringByRemovingSurroundingWhitespaceAndNewlines];
    if ([title hasPrefix:@"自营 "])
        title = [[title substringFromIndex:3] stringByRemovingSurroundingWhitespaceAndNewlines];
    if ([NSString isEmptyString:title])
        return nil;
    
    NSMutableDictionary<NSString *, NSString *> *fields = [NSMutableDictionary dictionaryWithObject:title forKey:BDSKTitleString];
    if ([authors count] > 0) [fields setObject:[authors componentsJoinedByString:@" and "] forKey:BDSKAuthorString];
    if ([editors count] > 0) [fields setObject:[editors componentsJoinedByString:@" and "] forKey:BDSKEditorString];
    if ([translators count] > 0) [fields setObject:[translators componentsJoinedByString:@" and "] forKey:@"Translator"];
    
    NSString *publisher = [params objectForKey:@"出版社"];
    if ([NSString isEmptyString:publisher] == NO) [fields setObject:publisher forKey:BDSKPublisherString];
    
    NSString *edition = [params objectForKey:@"版次"];
    if ([NSString isEmptyString:edition] == NO) [fields setObject:edition forKey:@"Edition"];
    
    NSString *isbn = [params objectForKey:@"ISBN"];
    if ([NSString isEmptyString:isbn] == NO) [fields setObject:isbn forKey:@"Isbn"];
    
    NSString *pages = [params objectForKey:@"页数"];
    if ([NSString isEmptyString:pages] == NO) [fields setObject:pages forKey:BDSKPagesString];
    
    NSString *series = [params objectForKey:@"丛书名"];
    if ([NSString isEmptyString:series] == NO) [fields setObject:series forKey:BDSKSeriesString];
    
    NSString *normDate = [BDSKChineseWebParserHelper normalizeDateString:[params objectForKey:@"出版时间"]];
    NSString *yr = [BDSKChineseWebParserHelper extractYearFromString:normDate];
    if (yr) [fields setObject:yr forKey:BDSKYearString];
    if ([normDate length] > 4) [fields setObject:normDate forKey:BDSKDateString];
    
    NSString *cleanAbs = [[abstractText stringByCollapsingWhitespaceAndNewlines] stringByRemovingSurroundingWhitespaceAndNewlines];
    if ([NSString isEmptyString:cleanAbs] == NO)
        [fields setObject:cleanAbs forKey:BDSKAbstractString];
    
    NSString *finalURL = canonicalURL;
    if ([finalURL hasPrefix:@"//"])
        finalURL = [@"https:" stringByAppendingString:finalURL];
    if ([NSString isEmptyString:finalURL])
        finalURL = [url absoluteString];
    
    return [[BibItem alloc] initWithType:BDSKBookString citeKey:nil pubFields:fields URLStrings:([NSString isEmptyString:finalURL] ? @[] : @[finalURL])];
}

+ (nullable BibItem *)itemFromDOMDocument:(DOMDocument *)domDoc sourceURL:(NSURL *)url {
    DOMElement *root = [domDoc documentElement];
    if (root == nil)
        return nil;
    
    NSString *title = [[root singleNodeForXPath:@".//*[contains(@class,'product-intro')]//*[contains(@class,'itemInfo-wrap')]//*[contains(@class,'sku-name')]"] textString];
    if ([NSString isEmptyString:title])
        return nil;
    
    NSMutableDictionary<NSString *, NSString *> *params = [NSMutableDictionary dictionary];
    for (DOMNode *li in [root nodesForXPath:@".//*[@id='detail']//*[contains(@class,'p-parameter')]//ul/li"]) {
        NSString *line = [[li textString] stringByRemovingSurroundingWhitespaceAndNewlines];
        NSString *k = [BDSKChineseWebParserHelper firstMatchInString:line pattern:@"^[\\[【]?([^\\]】:：]+)[\\]】:：]" groupIndex:1];
        NSString *v = [BDSKChineseWebParserHelper firstMatchInString:line pattern:@"^[\\[【]?[^\\]】:：]+[\\]】:：]\\s*(.+)$" groupIndex:1];
        k = [[k componentsSeparatedByCharactersInSet:[NSCharacterSet whitespaceCharacterSet]] componentsJoinedByString:@""];
        if ([k length] > 0 && [v length] > 0)
            [params setObject:[v stringByRemovingSurroundingWhitespaceAndNewlines] forKey:k];
    }
    
    NSMutableArray<NSString *> *scripts = [NSMutableArray array];
    for (DOMNode *sc in [root nodesForXPath:@".//head/script[contains(text(),'authors')] | .//script[contains(text(),'authors:')]"]) {
        NSString *t = [sc textContent];
        if (t) [scripts addObject:t];
    }
    NSString *pAuthor = [[root singleNodeForXPath:@".//*[@id='p-author']"] textString];
    NSMutableArray<NSString *> *authors = [NSMutableArray array];
    NSMutableArray<NSString *> *editors = [NSMutableArray array];
    NSMutableArray<NSString *> *translators = [NSMutableArray array];
    [self parseAuthorsFromScriptTexts:scripts authorText:pAuthor intoArray:authors editors:editors translators:translators];
    
    NSString *abs = [[root singleNodeForXPath:@".//div[@text='内容简介']/*[contains(@class,'item-mc')]"] textString];
    NSString *canon = [[root singleNodeForXPath:@".//head/link[@rel='canonical']"] stringValueOfAttribute:@"href"];
    
    return [self buildJDBookWithTitle:title params:params authors:authors editors:editors translators:translators abstract:abs canonicalURL:canon sourceURL:url];
}

+ (nullable BibItem *)itemFromHTMLString:(NSString *)htmlString sourceURL:(NSURL *)url {
    NSXMLDocument *xmlDoc = [BDSKChineseWebParserHelper xmlDocumentFromHTMLString:htmlString];
    NSXMLElement *root = [xmlDoc rootElement];
    if (root == nil)
        return nil;
    
    NSString *title = [[[root nodesForXPath:@".//*[contains(@class,'product-intro')]//*[contains(@class,'itemInfo-wrap')]//*[contains(@class,'sku-name')]" error:NULL] firstObject] stringValue];
    if ([NSString isEmptyString:title])
        return nil;
    
    NSMutableDictionary<NSString *, NSString *> *params = [NSMutableDictionary dictionary];
    for (NSXMLNode *li in [root nodesForXPath:@".//*[@id='detail']//*[contains(@class,'p-parameter')]//ul/li" error:NULL]) {
        NSString *line = [[[li stringValue] stringByCollapsingWhitespaceAndNewlines] stringByRemovingSurroundingWhitespaceAndNewlines];
        NSString *k = [BDSKChineseWebParserHelper firstMatchInString:line pattern:@"^[\\[【]?([^\\]】:：]+)[\\]】:：]" groupIndex:1];
        NSString *v = [BDSKChineseWebParserHelper firstMatchInString:line pattern:@"^[\\[【]?[^\\]】:：]+[\\]】:：]\\s*(.+)$" groupIndex:1];
        k = [[k componentsSeparatedByCharactersInSet:[NSCharacterSet whitespaceCharacterSet]] componentsJoinedByString:@""];
        if ([k length] > 0 && [v length] > 0)
            [params setObject:[v stringByRemovingSurroundingWhitespaceAndNewlines] forKey:k];
    }
    
    NSMutableArray<NSString *> *scripts = [NSMutableArray array];
    for (NSXMLNode *sc in [root nodesForXPath:@".//script[contains(text(),'authors')]" error:NULL]) {
        NSString *t = [sc stringValue];
        if (t) [scripts addObject:t];
    }
    NSString *pAuthor = [[[root nodesForXPath:@".//*[@id='p-author']" error:NULL] firstObject] stringValue];
    NSMutableArray<NSString *> *authors = [NSMutableArray array];
    NSMutableArray<NSString *> *editors = [NSMutableArray array];
    NSMutableArray<NSString *> *translators = [NSMutableArray array];
    [self parseAuthorsFromScriptTexts:scripts authorText:pAuthor intoArray:authors editors:editors translators:translators];
    
    NSString *abs = [[[root nodesForXPath:@".//div[@text='内容简介']/*[contains(@class,'item-mc')]" error:NULL] firstObject] stringValue];
    NSString *canon = [[(NSXMLElement *)[[root nodesForXPath:@".//head/link[@rel='canonical']" error:NULL] firstObject] attributeForName:@"href"] stringValue];
    
    return [self buildJDBookWithTitle:title params:params authors:authors editors:editors translators:translators abstract:abs canonicalURL:canon sourceURL:url];
}

#pragma mark - Lifecycle & Search Page Handling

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

- (BOOL)dispatchJDAllowingWait:(BOOL)allowWait {
    NSURL *pageURL = [self URL];
    DOMDocument *domDoc = [self domDocument];
    
    if ([[self class] isBookDetailDOM:domDoc]) {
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
    }
    
    NSArray<DOMNode *> *rows = [[self class] bookSearchRowsInDOM:domDoc];
    if ([rows count] > 0) {
        waitingForDOM = NO;
        NSMutableSet<NSString *> *seen = [NSMutableSet set];
        for (DOMNode *li in rows) {
            DOMNode *aNode = [li singleNodeForXPath:@".//*[contains(@class,'p-name')]//a[@href]"];
            NSString *href = [[aNode stringValueOfAttribute:@"href"] stringByRemovingSurroundingWhitespaceAndNewlines];
            DOMNode *emNode = [aNode singleNodeForXPath:@"./em"];
            NSString *title = [[(emNode ?: aNode) textString] stringByRemovingSurroundingWhitespaceAndNewlines];
            if ([title hasPrefix:@"京东超市"])
                title = [[title substringFromIndex:4] stringByRemovingSurroundingWhitespaceAndNewlines];
            if ([NSString isEmptyString:href] || [NSString isEmptyString:title])
                continue;
            NSURL *itemURL = [NSURL URLWithString:href relativeToURL:pageURL];
            NSString *absURL = [itemURL absoluteString];
            if ([NSString isEmptyString:absURL] || [seen containsObject:absURL])
                continue;
            [seen addObject:absURL];
            
            NSMutableDictionary<NSString *, NSString *> *fbFields = [NSMutableDictionary dictionaryWithObject:title forKey:BDSKTitleString];
            NSMutableArray<NSString *> *cardAuthors = [NSMutableArray array];
            for (DOMNode *auNode in [li nodesForXPath:@".//*[contains(@class,'p-bi-name')]//a"]) {
                NSString *a = [BDSKChineseWebParserHelper cleanCreatorName:[auNode textString] detectedRole:NULL stripAffiliationDigits:NO];
                if ([a length] > 0 && [cardAuthors containsObject:a] == NO) [cardAuthors addObject:a];
            }
            if ([cardAuthors count] > 0)
                [fbFields setObject:[cardAuthors componentsJoinedByString:@" and "] forKey:BDSKAuthorString];
            NSString *storePub = [[[li singleNodeForXPath:@".//*[contains(@class,'p-bi-store')]//a"] textString] stringByRemovingSurroundingWhitespaceAndNewlines];
            if ([NSString isEmptyString:storePub] == NO)
                [fbFields setObject:storePub forKey:BDSKPublisherString];
            NSString *biDate = [BDSKChineseWebParserHelper normalizeDateString:[[li singleNodeForXPath:@".//*[contains(@class,'p-bi-date')]"] textString]];
            NSString *yr = [BDSKChineseWebParserHelper extractYearFromString:biDate];
            if (yr) [fbFields setObject:yr forKey:BDSKYearString];
            if ([biDate length] > 4) [fbFields setObject:biDate forKey:BDSKDateString];
            
            BibItem *fbItem = [[BibItem alloc] initWithType:BDSKBookString citeKey:nil pubFields:fbFields URLStrings:@[absURL]];
            NSMutableURLRequest *req = [NSMutableURLRequest requestWithURL:itemURL cachePolicy:NSURLRequestReturnCacheDataElseLoad timeoutInterval:15.0];
            if (pageURL) [req setValue:[pageURL absoluteString] forHTTPHeaderField:@"Referer"];
            [self addDownloadWithRequest:req contextInfo:@{@"url": absURL, @"fallbackItem": fbItem}];
            if ([seen count] >= 15)
                break;
        }
        return YES;
    }
    
    if (allowWait && [[[pageURL host] lowercaseString] isEqualToString:@"search.jd.com"]) {
        if (domPollTimer == nil) {
            waitingForDOM = YES;
            __weak BDSKJDParser *weakSelf = self;
            domPollTimer = [NSTimer scheduledTimerWithTimeInterval:BDSKJDDOMPollInterval repeats:YES block:^(NSTimer *timer) {
                BDSKJDParser *strongSelf = weakSelf;
                if (strongSelf == nil || [strongSelf delegate] == nil) { [timer invalidate]; return; }
                strongSelf->domPollAttempts++;
                BOOL more = (strongSelf->domPollAttempts < BDSKJDMaxDOMPollAttempts);
                if ([strongSelf dispatchJDAllowingWait:more]) {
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
    [self dispatchJDAllowingWait:YES];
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

+ (NSString *)name { return @"JD Books (京东图书)"; }
+ (NSString *)address { return @"https://book.jd.com/"; }
+ (NSString *)info { return NSLocalizedString(@"JD.com Books (京东图书) Chinese book catalog and metadata.", @"Description for JD Books site"); }
+ (BDSKParserFeature)feature { return BDSKParserFeaturePublic; }

@end
