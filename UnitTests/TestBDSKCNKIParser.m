//
//  TestBDSKCNKIParser.m
//  Bibdesk
//

#import "TestBDSKCNKIParser.h"
#import "BDSKCNKIParser.h"
#import "BibItem.h"
#import "BDSKStringConstants.h"

@implementation TestBDSKCNKIParser

- (void)testCNKIPagesExtraction {
    STAssertEqualObjects([BDSKCNKIParser extractCNKIPagesFromCitation:@"张三. 研究标题[J]. 测试期刊,2026,10(2):66-81+125."], @"66-81+125", nil);
    STAssertEqualObjects([BDSKCNKIParser extractCNKIPagesFromCitation:@"张三. 研究标题[J]. 测试期刊,2026,10(2):18–30 + 115."], @"18-30+115", nil);
    STAssertEqualObjects([BDSKCNKIParser extractCNKIPagesFromCitation:@"张三. 研究标题[J]. 测试期刊,2026,10(2):６６－８１＋１２５."], @"66-81+125", nil);
    STAssertNil([BDSKCNKIParser extractCNKIPagesFromCitation:@"作者. 公式66-81+125的研究[J]. 测试期刊,2026,10(2)."], nil);
    STAssertEqualObjects([BDSKCNKIParser supplementaryCNKIPagesWithCurrent:@"66-81" candidate:@"66-81+125"], @"66-81+125", nil);
    STAssertNil([BDSKCNKIParser supplementaryCNKIPagesWithCurrent:@"9-12" candidate:@"66-81+125"], nil);
}

- (void)testCNKIExportJSONToBibItems {
    NSDictionary *payload = @{
        @"code": @1,
        @"data": @[
            @{
                @"key": @"EndNote",
                @"value": @[
                    @"%0 Journal Article<br />%A 张三<br />%A 李四<br>%+ 清华大学<br>%T 知网文献解析测试<br>%J 软件学报<br>%D 2026<br>%V 37<br>%N 04<br>%P 66-81<br>%K 知网;BibDesk<br>%@ 1000-9825<br>%R doi:10.13328/j.cnki.jos.001"
                ]
            },
            @{
                @"key": @"GBTREFER",
                @"value": @[
                    @"[1]张三,李四. 知网文献解析测试[J]. 软件学报,2026,37(04):66-81+125."
                ]
            }
        ]
    };
    NSData *jsonData = [NSJSONSerialization dataWithJSONObject:payload options:0 error:NULL];
    NSArray<BibItem *> *items = [BDSKCNKIParser itemsFromExportJSONData:jsonData contexts:nil error:NULL];
    STAssertEquals([items count], (NSUInteger)1, nil);
    BibItem *item = [items firstObject];
    STAssertEqualObjects([item pubType], BDSKArticleString, nil);
    STAssertEqualObjects([item valueOfField:BDSKTitleString inherit:NO], @"知网文献解析测试", nil);
    STAssertEqualObjects([item valueOfField:BDSKAuthorString inherit:NO], @"张三 and 李四", nil);
    STAssertEqualObjects([item valueOfField:BDSKJournalString inherit:NO], @"软件学报", nil);
    STAssertEqualObjects([item valueOfField:BDSKPagesString inherit:NO], @"66-81+125", nil);
    STAssertEqualObjects([item valueOfField:BDSKDoiString inherit:NO], @"10.13328/j.cnki.jos.001", nil);
}

- (void)testCNKIThesisSchoolFallbackFromCitation {
    NSDictionary *payload = @{
        @"code": @1,
        @"data": @[
            @{
                @"mode": @"EndNote",
                @"value": @[@"%0 Thesis\n%A 王五\n%T 深度学习研究\n%D 2025\n%9 硕士"]
            },
            @{
                @"mode": @"GBTREFER",
                @"value": @[@"[1]王五. 深度学习研究[D]. 北京:北京大学, 2025."]
            }
        ]
    };
    NSData *jsonData = [NSJSONSerialization dataWithJSONObject:payload options:0 error:NULL];
    NSArray<BibItem *> *items = [BDSKCNKIParser itemsFromExportJSONData:jsonData contexts:nil error:NULL];
    STAssertEquals([items count], (NSUInteger)1, nil);
    BibItem *thesis = [items firstObject];
    STAssertEqualObjects([thesis pubType], BDSKMastersThesisString, nil);
    STAssertEqualObjects([thesis valueOfField:BDSKSchoolString inherit:NO], @"北京大学", nil);
}

@end
