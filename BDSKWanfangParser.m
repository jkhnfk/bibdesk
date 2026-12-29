//
//  BDSKWanfangParser.m
//  BibDesk
//
//  Wanfang Data (万方数据 *.wanfangdata.com.cn) web parser.
//  Ported from Zotero Translators CN (Wanfang Data.js) & Jasminum (wanfangdata.ts).
//

#import "BDSKWanfangParser.h"
#import "BDSKChineseWebParserHelper.h"
#import "BibItem.h"
#import "BDSKStringConstants.h"
#import "DOMNode_BDSKExtensions.h"
#import "NSURL_BDSKExtensions.h"
#import "NSString_BDSKExtensions.h"

static const NSTimeInterval BDSKWanfangDOMPollInterval = 0.5;
static const NSUInteger BDSKWanfangMaxDOMPollAttempts = 24;

@interface BDSKWanfangParser ()
- (BOOL)dispatchRequestsOrDOMAllowingWait:(BOOL)allowWait;
@end

@implementation BDSKWanfangParser

#pragma mark - URL & Page Type Detection

+ (BOOL)isWanfangURL:(NSURL *)url {
    if (url == nil)
        return NO;
    NSString *host = [[url host] lowercaseString] ?: @"";
    return [url hasDomain:@"wanfangdata.com.cn"] || [host containsString:@"wanfangdata-com-cn"] || [host containsString:@"wanfangdata.com.cn"];
}

+ (BOOL)shouldMonitorURL:(NSURL *)url {
    return [self isWanfangURL:url];
}

+ (nullable NSString *)detailResourceTypeFromURL:(NSURL *)url resourceID:(NSString * _Nullable * _Nullable)outID {
    NSArray<NSString *> *knownTypes = @[@"periodical", @"thesis", @"conference", @"patent", @"nstr", @"cstad", @"standard", @"claw"];
    NSArray<NSString *> *parts = [url pathComponents];
    for (NSUInteger i = 0; i < [parts count]; i++) {
        NSString *lower = [[parts objectAtIndex:i] lowercaseString];
        if ([knownTypes containsObject:lower]) {
            if (outID && i + 1 < [parts count])
                *outID = [parts objectAtIndex:i + 1];
            return lower;
        }
    }
    return nil;
}

+ (BOOL)canParseDocument:(DOMDocument *)domDocument fromURL:(NSURL *)url {
    if ([self isWanfangURL:url] == NO || domDocument == nil)
        return NO;
    if ([self detailResourceTypeFromURL:url resourceID:NULL] != nil)
        return YES;
    NSString *host = [[url host] lowercaseString] ?: @"";
    NSString *path = [[url path] lowercaseString] ?: @"";
    if ([host hasPrefix:@"s."] || [path containsString:@"/paper"] || [path containsString:@"/periodical"])
        return YES;
    DOMElement *root = [domDocument documentElement];
    if ([root singleNodeForXPath:@".//*[contains(@class,'result-list-container') or contains(@class,'detailTitleCN')] | .//wf-article-list"] != nil)
        return YES;
    return NO;
}

#pragma mark - Minimal Protobuf & gRPC-Web Codec for Wanfang APIs

static void appendProtoVarint(NSMutableData *buf, uint64_t val) {
    while (val > 0x7F) {
        uint8_t byte = (uint8_t)((val & 0x7F) | 0x80);
        [buf appendBytes:&byte length:1];
        val >>= 7;
    }
    uint8_t last = (uint8_t)(val & 0x7F);
    [buf appendBytes:&last length:1];
}

static void appendProtoStringField(NSMutableData *buf, uint32_t fieldNumber, NSString *str) {
    if ([str length] == 0)
        return;
    NSData *utf8 = [str dataUsingEncoding:NSUTF8StringEncoding];
    appendProtoVarint(buf, ((uint64_t)fieldNumber << 3) | 2);
    appendProtoVarint(buf, [utf8 length]);
    [buf appendData:utf8];
}

static NSData *wrapGrpcWebFrame(NSData *protoPayload) {
    uint32_t len = (uint32_t)[protoPayload length];
    uint8_t header[5] = {
        0x00,
        (uint8_t)((len >> 24) & 0xFF),
        (uint8_t)((len >> 16) & 0xFF),
        (uint8_t)((len >> 8) & 0xFF),
        (uint8_t)(len & 0xFF)
    };
    NSMutableData *framed = [NSMutableData dataWithCapacity:5 + len];
    [framed appendBytes:header length:5];
    [framed appendData:protoPayload];
    return framed;
}

+ (NSData *)grpcWebRequestDataForDetailType:(NSString *)resourceType resourceID:(NSString *)resourceID {
    NSString *capType = [resourceType length] > 0 ? [[[resourceType substringToIndex:1] uppercaseString] stringByAppendingString:[[resourceType substringFromIndex:1] lowercaseString]] : @"";
    NSMutableData *msg = [NSMutableData data];
    appendProtoStringField(msg, 1, capType);
    appendProtoStringField(msg, 2, resourceID);
    return wrapGrpcWebFrame(msg);
}

+ (NSData *)grpcWebRequestDataForExportHiddenID:(NSString *)hiddenID {
    NSMutableData *msg = [NSMutableData data];
    appendProtoStringField(msg, 1, hiddenID);
    return wrapGrpcWebFrame(msg);
}

static BOOL readProtoVarint(const uint8_t *bytes, NSUInteger length, NSUInteger *offset, uint64_t *outVal) {
    uint64_t result = 0;
    int shift = 0;
    while (*offset < length && shift < 64) {
        uint8_t b = bytes[(*offset)++];
        result |= ((uint64_t)(b & 0x7F)) << shift;
        if ((b & 0x80) == 0) {
            *outVal = result;
            return YES;
        }
        shift += 7;
    }
    return NO;
}

static NSDictionary<NSNumber *, NSMutableArray *> *decodeProtoMessage(NSData *data) {
    const uint8_t *bytes = [data bytes];
    NSUInteger length = [data length];
    NSUInteger pos = 0;
    NSMutableDictionary<NSNumber *, NSMutableArray *> *fields = [NSMutableDictionary dictionary];
    
    while (pos < length) {
        uint64_t tag = 0;
        if (!readProtoVarint(bytes, length, &pos, &tag) || tag == 0)
            break;
        uint32_t fieldNum = (uint32_t)(tag >> 3);
        uint32_t wireType = (uint32_t)(tag & 0x07);
        id valObj = nil;
        if (wireType == 0) {
            uint64_t v = 0;
            if (!readProtoVarint(bytes, length, &pos, &v))
                break;
            valObj = @(v);
        } else if (wireType == 1) {
            if (pos + 8 > length) break;
            pos += 8;
            continue;
        } else if (wireType == 2) {
            uint64_t subLen = 0;
            if (!readProtoVarint(bytes, length, &pos, &subLen) || pos + subLen > length)
                break;
            valObj = [NSData dataWithBytes:bytes + pos length:(NSUInteger)subLen];
            pos += (NSUInteger)subLen;
        } else if (wireType == 5) {
            if (pos + 4 > length) break;
            pos += 4;
            continue;
        } else {
            break;
        }
        if (valObj) {
            NSMutableArray *arr = [fields objectForKey:@(fieldNum)];
            if (arr == nil) {
                arr = [NSMutableArray array];
                [fields setObject:arr forKey:@(fieldNum)];
            }
            [arr addObject:valObj];
        }
    }
    return fields;
}

static NSString *protoFirstString(NSDictionary<NSNumber *, NSMutableArray *> *msg, uint32_t fieldNum) {
    for (id obj in [msg objectForKey:@(fieldNum)]) {
        if ([obj isKindOfClass:[NSData class]]) {
            NSString *s = [[NSString alloc] initWithData:(NSData *)obj encoding:NSUTF8StringEncoding];
            s = [s stringByRemovingSurroundingWhitespaceAndNewlines];
            if ([s length] > 0)
                return s;
        }
    }
    return nil;
}

static NSArray<NSString *> *protoStringList(NSDictionary<NSNumber *, NSMutableArray *> *msg, uint32_t fieldNum) {
    NSMutableArray<NSString *> *list = [NSMutableArray array];
    for (id obj in [msg objectForKey:@(fieldNum)]) {
        if ([obj isKindOfClass:[NSData class]]) {
            NSString *s = [[NSString alloc] initWithData:(NSData *)obj encoding:NSUTF8StringEncoding];
            s = [s stringByRemovingSurroundingWhitespaceAndNewlines];
            if ([s length] > 0)
                [list addObject:s];
        }
    }
    return list;
}

+ (nullable BibItem *)itemFromGrpcWebResponseData:(NSData *)responseData
                                     expectedType:(nullable NSString *)expectedType
                                       resourceID:(nullable NSString *)resourceID
                                         isExport:(BOOL)isExport {
    if ([responseData length] <= 5)
        return nil;
    const uint8_t *raw = [responseData bytes];
    uint32_t pbLen = ((uint32_t)raw[1] << 24) | ((uint32_t)raw[2] << 16) | ((uint32_t)raw[3] << 8) | (uint32_t)raw[4];
    NSData *pbPayload = nil;
    if (pbLen > 0 && 5 + (NSUInteger)pbLen <= [responseData length])
        pbPayload = [responseData subdataWithRange:NSMakeRange(5, pbLen)];
    else
        pbPayload = [responseData subdataWithRange:NSMakeRange(5, [responseData length] - 5)];
    
    NSDictionary<NSNumber *, NSMutableArray *> *outer = decodeProtoMessage(pbPayload);
    NSData *resMsgData = [[outer objectForKey:@(1)] firstObject]; // DetailResponse.detail[0] or ExportResponse.resourceList[0]
    if ([resMsgData isKindOfClass:[NSData class]] == NO)
        return nil;
    NSDictionary<NSNumber *, NSMutableArray *> *resourceWrapper = decodeProtoMessage(resMsgData);
    
    // Submessage field numbers from Wanfang Data.js Resource vs ExportResource
    NSDictionary<NSString *, NSNumber *> *fieldMap = isExport
        ? @{@"periodical": @101, @"thesis": @102, @"conference": @104, @"patent": @119, @"standard": @120, @"nstr": @121, @"cstad": @122}
        : @{@"periodical": @103, @"thesis": @104, @"patent": @105, @"conference": @109, @"standard": @110, @"nstr": @111, @"cstad": @112};
    
    NSString *resolvedType = [expectedType lowercaseString];
    NSData *entityData = nil;
    if (resolvedType && [fieldMap objectForKey:resolvedType]) {
        entityData = [[resourceWrapper objectForKey:[fieldMap objectForKey:resolvedType]] firstObject];
    }
    if ([entityData isKindOfClass:[NSData class]] == NO) {
        for (NSString *tKey in fieldMap) {
            id candidate = [[resourceWrapper objectForKey:[fieldMap objectForKey:tKey]] firstObject];
            if ([candidate isKindOfClass:[NSData class]]) {
                resolvedType = tKey;
                entityData = candidate;
                break;
            }
        }
    }
    if ([entityData isKindOfClass:[NSData class]] == NO)
        return nil;
    
    NSDictionary<NSNumber *, NSMutableArray *> *m = decodeProtoMessage(entityData);
    NSMutableDictionary<NSString *, NSString *> *pubFields = [NSMutableDictionary dictionary];
    NSString *pubType = BDSKArticleString;
    NSString *itemID = resourceID ?: protoFirstString(m, 1);
    
    if ([resolvedType isEqualToString:@"periodical"]) {
        pubType = BDSKArticleString;
        NSString *title = protoFirstString(m, 2);
        if (title) [pubFields setObject:title forKey:BDSKTitleString];
        NSArray<NSString *> *creators = protoStringList(m, 3);
        if ([creators count] > 0) [pubFields setObject:[creators componentsJoinedByString:@" and "] forKey:BDSKAuthorString];
        NSString *journal = protoFirstString(m, 24);
        if (journal) [pubFields setObject:journal forKey:BDSKJournalString];
        NSString *vol = protoFirstString(m, 35);
        if (vol) [pubFields setObject:vol forKey:BDSKVolumeString];
        NSString *iss = protoFirstString(m, 34);
        if (iss) [pubFields setObject:iss forKey:BDSKNumberString];
        NSString *pages = protoFirstString(m, 36);
        if (pages) [pubFields setObject:pages forKey:BDSKPagesString];
        NSString *pubDate = [BDSKChineseWebParserHelper normalizeDateString:protoFirstString(m, 28)];
        NSString *yr = [BDSKChineseWebParserHelper extractYearFromString:pubDate];
        if (yr) [pubFields setObject:yr forKey:BDSKYearString];
        if ([pubDate length] > 4) [pubFields setObject:pubDate forKey:BDSKDateString];
        NSString *issn = protoFirstString(m, 45);
        if (issn) [pubFields setObject:issn forKey:@"Issn"];
        NSString *doi = protoFirstString(m, 41);
        if (doi) [pubFields setObject:doi forKey:BDSKDoiString];
        NSString *abs = protoFirstString(m, 20);
        if (abs) [pubFields setObject:abs forKey:BDSKAbstractString];
        NSString *kws = [BDSKChineseWebParserHelper joinedKeywords:protoStringList(m, 16)];
        if (kws) [pubFields setObject:kws forKey:BDSKKeywordsString];
    } else if ([resolvedType isEqualToString:@"thesis"]) {
        NSString *degree = protoFirstString(m, 30) ?: @"";
        pubType = ([degree containsString:@"硕士"] || [[degree lowercaseString] containsString:@"master"]) ? BDSKMastersThesisString : BDSKPhDThesisString;
        if ([degree length] > 0)
            [pubFields setObject:([degree hasSuffix:@"学位论文"] ? degree : [degree stringByAppendingString:@"学位论文"]) forKey:BDSKTypeString];
        NSString *title = protoFirstString(m, 3);
        if (title) [pubFields setObject:title forKey:BDSKTitleString];
        NSArray<NSString *> *creators = protoStringList(m, 4);
        if ([creators count] > 0) [pubFields setObject:[creators componentsJoinedByString:@" and "] forKey:BDSKAuthorString];
        NSString *school = protoFirstString(m, 7) ?: protoFirstString(m, 8);
        if (school) [pubFields setObject:school forKey:BDSKSchoolString];
        NSString *pubDate = [BDSKChineseWebParserHelper normalizeDateString:protoFirstString(m, 21)];
        NSString *yr = [BDSKChineseWebParserHelper extractYearFromString:pubDate];
        if (yr) [pubFields setObject:yr forKey:BDSKYearString];
        if ([pubDate length] > 4) [pubFields setObject:pubDate forKey:BDSKDateString];
        NSString *pages = protoFirstString(m, 27);
        if (pages) [pubFields setObject:pages forKey:BDSKPagesString];
        NSString *doi = protoFirstString(m, 29);
        if (doi) [pubFields setObject:doi forKey:BDSKDoiString];
        NSString *abs = protoFirstString(m, 18);
        if (abs) [pubFields setObject:abs forKey:BDSKAbstractString];
        NSString *kws = [BDSKChineseWebParserHelper joinedKeywords:protoStringList(m, 14)];
        if (kws) [pubFields setObject:kws forKey:BDSKKeywordsString];
    } else if ([resolvedType isEqualToString:@"conference"]) {
        pubType = BDSKInproceedingsString;
        NSString *title = protoFirstString(m, 3);
        if (title) [pubFields setObject:title forKey:BDSKTitleString];
        NSArray<NSString *> *creators = protoStringList(m, 4);
        if ([creators count] > 0) [pubFields setObject:[creators componentsJoinedByString:@" and "] forKey:BDSKAuthorString];
        NSString *booktitle = protoFirstString(m, 42) ?: protoFirstString(m, 37);
        if (booktitle) [pubFields setObject:booktitle forKey:BDSKBooktitleString];
        NSString *place = protoFirstString(m, 38);
        if (place) [pubFields setObject:place forKey:BDSKAddressString];
        NSString *pages = protoFirstString(m, 29);
        if (pages) [pubFields setObject:pages forKey:BDSKPagesString];
        NSString *pubDate = [BDSKChineseWebParserHelper normalizeDateString:(protoFirstString(m, 23) ?: protoFirstString(m, 39))];
        NSString *yr = [BDSKChineseWebParserHelper extractYearFromString:pubDate];
        if (yr) [pubFields setObject:yr forKey:BDSKYearString];
        if ([pubDate length] > 4) [pubFields setObject:pubDate forKey:BDSKDateString];
        NSString *doi = protoFirstString(m, 32);
        if (doi) [pubFields setObject:doi forKey:BDSKDoiString];
        NSString *abs = protoFirstString(m, 20);
        if (abs) [pubFields setObject:abs forKey:BDSKAbstractString];
        NSString *kws = [BDSKChineseWebParserHelper joinedKeywords:protoStringList(m, 16)];
        if (kws) [pubFields setObject:kws forKey:BDSKKeywordsString];
    } else if ([resolvedType isEqualToString:@"patent"]) {
        pubType = BDSKMiscString;
        NSString *title = protoFirstString(m, 2);
        if (title) [pubFields setObject:title forKey:BDSKTitleString];
        NSArray<NSString *> *inventors = protoStringList(m, 5);
        if ([inventors count] > 0) [pubFields setObject:[inventors componentsJoinedByString:@" and "] forKey:BDSKAuthorString];
        NSString *patNo = protoFirstString(m, 4) ?: protoFirstString(m, 3);
        if (patNo) [pubFields setObject:patNo forKey:BDSKNumberString];
        NSString *pubDate = [BDSKChineseWebParserHelper normalizeDateString:(protoFirstString(m, 16) ?: protoFirstString(m, 15))];
        NSString *yr = [BDSKChineseWebParserHelper extractYearFromString:pubDate];
        if (yr) [pubFields setObject:yr forKey:BDSKYearString];
        if ([pubDate length] > 4) [pubFields setObject:pubDate forKey:BDSKDateString];
        NSString *abs = protoFirstString(m, 12);
        if (abs) [pubFields setObject:abs forKey:BDSKAbstractString];
    } else if ([resolvedType isEqualToString:@"nstr"] || [resolvedType isEqualToString:@"cstad"]) {
        pubType = BDSKTechreportString;
        NSString *title = protoFirstString(m, 2);
        if (title) [pubFields setObject:title forKey:BDSKTitleString];
        NSArray<NSString *> *creators = protoStringList(m, 3);
        if ([creators count] > 0) [pubFields setObject:[creators componentsJoinedByString:@" and "] forKey:BDSKAuthorString];
        NSString *inst = [protoStringList(m, 5) componentsJoinedByString:@", "];
        if ([inst length] > 0) [pubFields setObject:inst forKey:BDSKInstitutionString];
        NSString *pubDate = [BDSKChineseWebParserHelper normalizeDateString:protoFirstString(m, 33)];
        NSString *yr = [BDSKChineseWebParserHelper extractYearFromString:pubDate];
        if (yr) [pubFields setObject:yr forKey:BDSKYearString];
        if ([pubDate length] > 4) [pubFields setObject:pubDate forKey:BDSKDateString];
        NSString *abs = protoFirstString(m, 11);
        if (abs) [pubFields setObject:abs forKey:BDSKAbstractString];
        NSString *kws = [BDSKChineseWebParserHelper joinedKeywords:protoStringList(m, 8)];
        if (kws) [pubFields setObject:kws forKey:BDSKKeywordsString];
    } else {
        pubType = BDSKMiscString;
        NSString *title = protoFirstString(m, 2) ?: protoFirstString(m, 3);
        if (title) [pubFields setObject:title forKey:BDSKTitleString];
    }
    
    if ([NSString isEmptyString:[pubFields objectForKey:BDSKTitleString]])
        return nil;
    
    NSMutableArray<NSString *> *urls = [NSMutableArray array];
    if ([NSString isEmptyString:resolvedType] == NO && [NSString isEmptyString:itemID] == NO)
        [urls addObject:[NSString stringWithFormat:@"https://d.wanfangdata.com.cn/%@/%@", resolvedType, itemID]];
    
    return [[BibItem alloc] initWithType:pubType citeKey:nil pubFields:pubFields URLStrings:urls];
}

#pragma mark - Lifecycle & Vue SPA DOM Extraction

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

- (void)startCitationDownloads {
    domPollAttempts = 0;
    [self dispatchRequestsOrDOMAllowingWait:YES];
}

- (void)startDOMPolling {
    if (domPollTimer != nil)
        return;
    waitingForDOM = YES;
    __weak BDSKWanfangParser *weakSelf = self;
    domPollTimer = [NSTimer scheduledTimerWithTimeInterval:BDSKWanfangDOMPollInterval repeats:YES block:^(NSTimer *timer) {
        BDSKWanfangParser *strongSelf = weakSelf;
        if (strongSelf == nil || [strongSelf delegate] == nil) {
            [timer invalidate];
            return;
        }
        strongSelf->domPollAttempts++;
        BOOL allowMore = (strongSelf->domPollAttempts < BDSKWanfangMaxDOMPollAttempts);
        if ([strongSelf dispatchRequestsOrDOMAllowingWait:allowMore]) {
            [strongSelf->domPollTimer invalidate];
            strongSelf->domPollTimer = nil;
        } else if (allowMore == NO) {
            [strongSelf->domPollTimer invalidate];
            strongSelf->domPollTimer = nil;
            strongSelf->waitingForDOM = NO;
            [[strongSelf delegate] webParser:strongSelf didFinishWithSuccess:NO error:nil];
        }
    }];
}

- (nullable BibItem *)detailDOMItemWithType:(NSString *)type resourceID:(NSString *)resID {
    DOMElement *root = [[self domDocument] documentElement];
    if (root == nil)
        return nil;
    
    DOMNode *titleNode = [root singleNodeForXPath:@".//*[contains(concat(' ',normalize-space(@class),' '),' detailTitleCN ')]"];
    if (titleNode == nil)
        return nil;
    
    NSMutableString *titleBuf = [NSMutableString string];
    DOMNodeList *children = [titleNode childNodes];
    for (unsigned i = 0; i < [children length]; i++) {
        DOMNode *ch = [children item:i];
        if ([ch nodeType] == DOM_ELEMENT_NODE && [[(DOMElement *)ch getAttribute:@"class"] containsString:@"miner"])
            continue;
        NSString *t = [ch textContent];
        if (t) [titleBuf appendString:t];
    }
    NSString *title = [[titleBuf stringByCollapsingWhitespaceAndNewlines] stringByRemovingSurroundingWhitespaceAndNewlines];
    if ([NSString isEmptyString:title])
        title = [[titleNode textString] stringByRemovingSurroundingWhitespaceAndNewlines];
    if ([NSString isEmptyString:title])
        return nil;
    
    NSMutableDictionary<NSString *, NSString *> *labeled = [NSMutableDictionary dictionary];
    for (DOMNode *row in [root nodesForXPath:@".//*[contains(@class,'detailList')]//*[contains(@class,'list')]"]) {
        NSString *lbl = [[[row singleNodeForXPath:@"./*[contains(@class,'item')]"] textString] stringByTrimmingCharactersInSet:[NSCharacterSet characterSetWithCharactersInString:@":： \t\r\n"]];
        NSString *val = [[[row singleNodeForXPath:@"./*[contains(@class,'item')]/following-sibling::*[1]"] textString] stringByRemovingSurroundingWhitespaceAndNewlines];
        if ([lbl length] > 0 && [val length] > 0)
            [labeled setObject:val forKey:lbl];
    }
    
    NSMutableDictionary<NSString *, NSString *> *fields = [NSMutableDictionary dictionary];
    [fields setObject:title forKey:BDSKTitleString];
    
    NSString *abs = [[[root singleNodeForXPath:@".//*[contains(@class,'summary')]/*[contains(@class,'item')]/following-sibling::*[1]"] textString] stringByRemovingSurroundingWhitespaceAndNewlines];
    if ([NSString isEmptyString:abs] == NO)
        [fields setObject:abs forKey:BDSKAbstractString];
    
    NSMutableArray<NSString *> *authors = [NSMutableArray array];
    for (DOMNode *aNode in [root nodesForXPath:@".//*[contains(@class,'author') and contains(@class,'detailTitle')]//*[contains(@class,'itemUrl')]//a"]) {
        NSString *a = [BDSKChineseWebParserHelper cleanCreatorName:[aNode textString] detectedRole:NULL stripAffiliationDigits:YES];
        if ([a length] > 0 && [authors containsObject:a] == NO)
            [authors addObject:a];
    }
    if ([authors count] > 0)
        [fields setObject:[authors componentsJoinedByString:@" and "] forKey:BDSKAuthorString];
    
    NSMutableArray<NSString *> *kws = [NSMutableArray array];
    for (DOMNode *kNode in [root nodesForXPath:@".//*[contains(@class,'keyword')]/*[contains(@class,'item')]/following-sibling::*[1]//a"]) {
        NSString *k = [kNode textString];
        if ([k length] > 0) [kws addObject:k];
    }
    NSString *kwStr = [BDSKChineseWebParserHelper joinedKeywords:kws];
    if (kwStr) [fields setObject:kwStr forKey:BDSKKeywordsString];
    
    NSString *pubType = BDSKArticleString;
    NSString *lowerType = [type lowercaseString] ?: @"periodical";
    if ([lowerType isEqualToString:@"periodical"]) {
        pubType = BDSKArticleString;
        NSString *jour = [[[root singleNodeForXPath:@".//*[contains(@class,'periodicalName')]"] textString] stringByRemovingSurroundingWhitespaceAndNewlines];
        if ([NSString isEmptyString:jour] == NO) [fields setObject:jour forKey:BDSKJournalString];
        NSString *pubInfo = [[[root singleNodeForXPath:@".//*[contains(@class,'publishData')]/*[contains(@class,'item')]/following-sibling::*[1]"] textString] stringByRemovingSurroundingWhitespaceAndNewlines];
        NSString *yr = [BDSKChineseWebParserHelper firstMatchInString:pubInfo pattern:@"^(\\d{4})" groupIndex:1];
        if (yr) [fields setObject:yr forKey:BDSKYearString];
        NSString *vol = [BDSKChineseWebParserHelper firstMatchInString:pubInfo pattern:@",0*(\\d+)\\(" groupIndex:1];
        if (vol) [fields setObject:vol forKey:BDSKVolumeString];
        NSString *iss = [BDSKChineseWebParserHelper firstMatchInString:pubInfo pattern:@"\\(0*([^\\)]+)\\)" groupIndex:1];
        if (iss) [fields setObject:iss forKey:BDSKNumberString];
        NSString *pages = [BDSKChineseWebParserHelper firstMatchInString:[labeled objectForKey:@"页数"] pattern:@"\\((.+)\\)" groupIndex:1];
        if (pages) {
            pages = [pages stringByReplacingOccurrencesOfString:@"~" withString:@"-"];
            [fields setObject:pages forKey:BDSKPagesString];
        }
        NSString *doi = [[[root singleNodeForXPath:@".//*[contains(@class,'doiStyle')]//a"] textString] stringByRemovingSurroundingWhitespaceAndNewlines];
        if ([NSString isEmptyString:doi] == NO) [fields setObject:doi forKey:BDSKDoiString];
        NSString *issn = [BDSKChineseWebParserHelper firstMatchInString:[[root singleNodeForXPath:@".//*[contains(@class,'periodicalDataItem')]"] textString] pattern:@"(\\d{4}-\\d{3}[0-9Xx])" groupIndex:1];
        if (issn) [fields setObject:issn forKey:@"Issn"];
    } else if ([lowerType isEqualToString:@"thesis"]) {
        NSString *deg = [[[root singleNodeForXPath:@".//*[contains(@class,'degree')]//*[contains(@class,'itemUrl')]"] textString] stringByRemovingSurroundingWhitespaceAndNewlines] ?: @"";
        pubType = ([deg containsString:@"硕士"] || [[deg lowercaseString] containsString:@"master"]) ? BDSKMastersThesisString : BDSKPhDThesisString;
        if ([deg length] > 0) [fields setObject:[deg stringByAppendingString:@"学位论文"] forKey:BDSKTypeString];
        NSString *school = [[[root singleNodeForXPath:@".//*[contains(@class,'detailOrganization')]"] textString] stringByRemovingSurroundingWhitespaceAndNewlines];
        if ([NSString isEmptyString:school] == NO) [fields setObject:school forKey:BDSKSchoolString];
        NSString *yr = [BDSKChineseWebParserHelper extractYearFromString:[[root singleNodeForXPath:@".//*[contains(@class,'thesisYear')]"] textString]];
        if (yr) [fields setObject:yr forKey:BDSKYearString];
    } else if ([lowerType isEqualToString:@"conference"]) {
        pubType = BDSKInproceedingsString;
        NSString *bt = [[[root singleNodeForXPath:@".//*[contains(@class,'mettingCorpus')]//*[contains(@class,'itemUrl')]"] textString] stringByRemovingSurroundingWhitespaceAndNewlines] ?: [labeled objectForKey:@"会议名称"];
        if ([NSString isEmptyString:bt] == NO) [fields setObject:bt forKey:BDSKBooktitleString];
        NSString *dt = [BDSKChineseWebParserHelper normalizeDateString:[[root singleNodeForXPath:@".//*[contains(@class,'meetingDate')]//*[contains(@class,'itemUrl')]"] textString]];
        NSString *yr = [BDSKChineseWebParserHelper extractYearFromString:dt];
        if (yr) [fields setObject:yr forKey:BDSKYearString];
        NSString *place = [[[root singleNodeForXPath:@".//*[contains(@class,'meetingArea')]//*[contains(@class,'itemUrl')]"] textString] stringByRemovingSurroundingWhitespaceAndNewlines];
        if ([NSString isEmptyString:place] == NO) [fields setObject:place forKey:BDSKAddressString];
        NSString *pages = [[[root singleNodeForXPath:@".//*[contains(@class,'pageNum')]//*[contains(@class,'itemUrl')]"] textString] stringByRemovingSurroundingWhitespaceAndNewlines];
        if ([NSString isEmptyString:pages] == NO) [fields setObject:pages forKey:BDSKPagesString];
    } else if ([lowerType isEqualToString:@"standard"]) {
        pubType = BDSKMiscString;
        NSString *stdId = [[[root singleNodeForXPath:@".//*[contains(@class,'standardId')]//*[contains(@class,'itemUrl')]"] textString] stringByRemovingSurroundingWhitespaceAndNewlines];
        if ([NSString isEmptyString:stdId] == NO) [fields setObject:[stdId stringByReplacingOccurrencesOfString:@"-" withString:@"—"] forKey:BDSKNumberString];
        NSString *dt = [BDSKChineseWebParserHelper normalizeDateString:[[root singleNodeForXPath:@".//*[contains(@class,'issueDate')]//*[contains(@class,'itemUrl')]"] textString]];
        NSString *yr = [BDSKChineseWebParserHelper extractYearFromString:dt];
        if (yr) [fields setObject:yr forKey:BDSKYearString];
        if ([dt length] > 4) [fields setObject:dt forKey:BDSKDateString];
        NSString *pub = [labeled objectForKey:@"出版单位"];
        if ([NSString isEmptyString:pub] == NO) [fields setObject:pub forKey:BDSKPublisherString];
    } else if ([lowerType isEqualToString:@"nstr"] || [lowerType isEqualToString:@"cstad"]) {
        pubType = BDSKTechreportString;
        NSString *inst = [[[root singleNodeForXPath:@".//*[contains(@class,'organization')]//*[contains(@class,'itemUrl')]"] textString] stringByRemovingSurroundingWhitespaceAndNewlines];
        if ([NSString isEmptyString:inst] == NO) [fields setObject:inst forKey:BDSKInstitutionString];
        NSString *dt = [BDSKChineseWebParserHelper normalizeDateString:[[root singleNodeForXPath:@".//*[contains(@class,'preparationTime') or contains(@class,'publishYear')]//*[contains(@class,'itemUrl')]"] textString]];
        NSString *yr = [BDSKChineseWebParserHelper extractYearFromString:dt];
        if (yr) [fields setObject:yr forKey:BDSKYearString];
    } else {
        pubType = BDSKMiscString;
    }
    
    NSString *urlStr = ([NSString isEmptyString:type] == NO && [NSString isEmptyString:resID] == NO)
        ? [NSString stringWithFormat:@"https://d.wanfangdata.com.cn/%@/%@", lowerType, resID]
        : [[self URL] absoluteString];
    NSArray<NSString *> *urls = [NSString isEmptyString:urlStr] ? @[] : @[urlStr];
    return [[BibItem alloc] initWithType:pubType citeKey:nil pubFields:fields URLStrings:urls];
}

- (BOOL)dispatchRequestsOrDOMAllowingWait:(BOOL)allowWait {
    DOMElement *root = [[self domDocument] documentElement];
    NSURL *pageURL = [self URL];
    if (root == nil)
        return NO;
    
    // 1. Detail page
    NSString *resID = nil;
    NSString *resType = [[self class] detailResourceTypeFromURL:pageURL resourceID:&resID];
    if (resType == nil) {
        NSString *ogURL = [[root singleNodeForXPath:@".//head/meta[@property='og:url']"] stringValueOfAttribute:@"content"];
        if ([NSString isEmptyString:ogURL] == NO)
            resType = [[self class] detailResourceTypeFromURL:[NSURL URLWithString:ogURL] resourceID:&resID];
    }
    
    if (resType != nil && [NSString isEmptyString:resID] == NO) {
        BibItem *domItem = [self detailDOMItemWithType:resType resourceID:resID];
        if ([resType isEqualToString:@"standard"]) {
            if (domItem != nil) {
                waitingForDOM = NO;
                NSArray<BibItem *> *items = @[domItem];
                [BDSKChineseWebParserHelper assignSuggestedCiteKeysToItems:items forParser:self];
                [[self delegate] webParser:self didFindItems:items];
                if ([self finishedStarting])
                    [[self delegate] webParser:self didFinishWithSuccess:YES error:nil];
                return YES;
            }
            if (allowWait) { [self startDOMPolling]; return NO; }
            return NO;
        }
        
        waitingForDOM = NO;
        NSURL *apiURL = [[NSURL URLWithString:@"/Detail.DetailService/getDetailInFormation" relativeToURL:pageURL] absoluteURL] ?: [NSURL URLWithString:@"https://d.wanfangdata.com.cn/Detail.DetailService/getDetailInFormation"];
        NSMutableURLRequest *req = [NSMutableURLRequest requestWithURL:apiURL cachePolicy:NSURLRequestReloadIgnoringLocalCacheData timeoutInterval:20.0];
        [req setHTTPMethod:@"POST"];
        [req setValue:@"application/grpc-web+proto" forHTTPHeaderField:@"Content-Type"];
        [req setValue:[NSString stringWithFormat:@"https://d.wanfangdata.com.cn/%@/%@", resType, resID] forHTTPHeaderField:@"Referer"];
        [req setHTTPBody:[[self class] grpcWebRequestDataForDetailType:resType resourceID:resID]];
        
        NSMutableDictionary<NSString *, id> *ctx = [NSMutableDictionary dictionaryWithObjectsAndKeys:resType, @"type", resID, @"id", @NO, @"isExport", nil];
        if (domItem)
            [ctx setObject:domItem forKey:@"fallbackItem"];
        [self addDownloadWithRequest:req contextInfo:ctx];
        return YES;
    }
    
    // 2. Search results (.result-list-container div.normal-list) or Journal TOC (wf-article-list > wf-article-item)
    NSArray<DOMNode *> *searchRows = [root nodesForXPath:@".//*[contains(@class,'result-list-container')]//div[contains(concat(' ',normalize-space(@class),' '),' normal-list ')]"];
    NSArray<DOMNode *> *journalRows = ([searchRows count] == 0) ? [root nodesForXPath:@".//wf-article-list/wf-article-item"] : nil;
    
    if ([searchRows count] > 0 || [journalRows count] > 0) {
        waitingForDOM = NO;
        NSURL *exportURL = [NSURL URLWithString:@"https://s.wanfangdata.com.cn/WwwService.ExportService/export"];
        if ([searchRows count] > 0) {
            for (DOMNode *row in searchRows) {
                NSString *title = [[[row singleNodeForXPath:@".//*[contains(concat(' ',normalize-space(@class),' '),' title ')]"] textString] stringByRemovingSurroundingWhitespaceAndNewlines];
                NSString *hiddenID = [[[row singleNodeForXPath:@".//span[contains(@class,'title-id-hidden')]"] textString] stringByRemovingSurroundingWhitespaceAndNewlines];
                if ([NSString isEmptyString:title] || [NSString isEmptyString:hiddenID])
                    continue;
                NSRange us = [hiddenID rangeOfString:@"_"];
                if (us.location == NSNotFound)
                    continue;
                NSString *t = [[hiddenID substringToIndex:us.location] lowercaseString];
                NSString *i = [hiddenID substringFromIndex:NSMaxRange(us)];
                NSString *itemURL = [NSString stringWithFormat:@"https://d.wanfangdata.com.cn/%@/%@", t, i];
                
                // Fallback item from search row
                NSMutableDictionary<NSString *, NSString *> *fbFields = [NSMutableDictionary dictionaryWithObject:title forKey:BDSKTitleString];
                NSArray<DOMNode *> *infoSpans = [row nodesForXPath:@".//div[contains(@class,'author-area')]/span"];
                NSMutableArray<NSString *> *rowAuthors = [NSMutableArray array];
                for (DOMNode *sp in infoSpans) {
                    NSString *txt = [[sp textString] stringByRemovingSurroundingWhitespaceAndNewlines];
                    NSString *yr = [BDSKChineseWebParserHelper firstMatchInString:txt pattern:@"^((?:19|20)\\d{2})$" groupIndex:1];
                    if (yr)
                        [fbFields setObject:yr forKey:BDSKYearString];
                    else if ([txt length] > 0 && [txt length] <= 12 && [fbFields objectForKey:BDSKJournalString] == nil && [rowAuthors count] > 0)
                        [fbFields setObject:txt forKey:BDSKJournalString];
                    else if ([txt length] > 0 && [fbFields objectForKey:BDSKJournalString] == nil)
                        [rowAuthors addObject:txt];
                }
                if ([rowAuthors count] > 0)
                    [fbFields setObject:[rowAuthors componentsJoinedByString:@" and "] forKey:BDSKAuthorString];
                NSString *fbType = [t isEqualToString:@"thesis"] ? BDSKPhDThesisString : ([t isEqualToString:@"conference"] ? BDSKInproceedingsString : BDSKArticleString);
                BibItem *fbItem = [[BibItem alloc] initWithType:fbType citeKey:nil pubFields:fbFields URLStrings:@[itemURL]];
                
                NSMutableURLRequest *req = [NSMutableURLRequest requestWithURL:exportURL cachePolicy:NSURLRequestReloadIgnoringLocalCacheData timeoutInterval:20.0];
                [req setHTTPMethod:@"POST"];
                [req setValue:@"application/grpc-web+proto" forHTTPHeaderField:@"Content-Type"];
                if (pageURL) [req setValue:[pageURL absoluteString] forHTTPHeaderField:@"Referer"];
                [req setHTTPBody:[[self class] grpcWebRequestDataForExportHiddenID:hiddenID]];
                
                NSDictionary<NSString *, id> *ctx = @{@"type": t, @"id": i, @"isExport": @YES, @"fallbackItem": fbItem};
                [self addDownloadWithRequest:req contextInfo:ctx];
            }
        } else {
            for (DOMNode *row in journalRows) {
                DOMNode *inp = [row singleNodeForXPath:@".//input[@docuid]"];
                NSString *title = [[inp stringValueOfAttribute:@"value"] stringByRemovingSurroundingWhitespaceAndNewlines];
                NSString *docuid = [[inp stringValueOfAttribute:@"docuid"] stringByRemovingSurroundingWhitespaceAndNewlines];
                if ([NSString isEmptyString:title] || [NSString isEmptyString:docuid])
                    continue;
                NSString *hiddenID = [@"periodical_" stringByAppendingString:docuid];
                NSString *itemURL = [@"https://d.wanfangdata.com.cn/periodical/" stringByAppendingString:docuid];
                BibItem *fbItem = [[BibItem alloc] initWithType:BDSKArticleString citeKey:nil pubFields:[NSMutableDictionary dictionaryWithObject:title forKey:BDSKTitleString] URLStrings:@[itemURL]];
                
                NSMutableURLRequest *req = [NSMutableURLRequest requestWithURL:exportURL cachePolicy:NSURLRequestReloadIgnoringLocalCacheData timeoutInterval:20.0];
                [req setHTTPMethod:@"POST"];
                [req setValue:@"application/grpc-web+proto" forHTTPHeaderField:@"Content-Type"];
                [req setHTTPBody:[[self class] grpcWebRequestDataForExportHiddenID:hiddenID]];
                [self addDownloadWithRequest:req contextInfo:@{@"type": @"periodical", @"id": docuid, @"isExport": @YES, @"fallbackItem": fbItem}];
            }
        }
        return YES;
    }
    
    if (allowWait) {
        [self startDOMPolling];
        return NO;
    }
    return NO;
}

- (void)downloadDidFinish:(BDSKCitationDownload *)download {
    NSDictionary<NSString *, id> *ctx = [[download contextInfo] isKindOfClass:[NSDictionary class]] ? [download contextInfo] : nil;
    BibItem *item = nil;
    if ([download error] == nil && [[download data] length] > 5) {
        item = [[self class] itemFromGrpcWebResponseData:[download data]
                                            expectedType:[ctx objectForKey:@"type"]
                                              resourceID:[ctx objectForKey:@"id"]
                                                isExport:[[ctx objectForKey:@"isExport"] boolValue]];
    }
    if (item == nil) {
        item = [ctx objectForKey:@"fallbackItem"];
        if (item == nil && [[ctx objectForKey:@"isExport"] boolValue] == NO)
            item = [self detailDOMItemWithType:[ctx objectForKey:@"type"] resourceID:[ctx objectForKey:@"id"]];
    }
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

+ (NSString *)name { return @"Wanfang Data (万方数据)"; }
+ (NSString *)address { return @"https://s.wanfangdata.com.cn/"; }
+ (NSString *)info { return NSLocalizedString(@"Wanfang Data (万方数据知识服务平台) Chinese academic journals, dissertations, conferences, and standards.", @"Description for Wanfang Data site"); }
+ (BDSKParserFeature)feature { return BDSKParserFeaturePublic; }

@end
