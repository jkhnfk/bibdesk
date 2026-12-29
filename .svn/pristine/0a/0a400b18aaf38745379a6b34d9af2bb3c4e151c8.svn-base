#import "WokSearchLiteService.h"

@implementation WokSearchLiteService_sortField
- (instancetype)init
{
	if((self = [super init])) {
		name = nil;
		sort = nil;
	}
	
	return self;
}
- (void)addElementsToNode:(NSXMLElement *)node prefix:(NSString *)elNSPrefix
{
	if(self.name!= nil) {
		[node addChild:[self.name XMLNodeWithName:@"name" prefix:elNSPrefix]];
	}
	if(self.sort!= nil) {
		[node addChild:[self.sort XMLNodeWithName:@"sort" prefix:elNSPrefix]];
	}
}
@synthesize name;
@synthesize sort;
- (void)deserializeChildNode:(NSXMLElement *)node
{
    if([[node localName] isEqualToString:@"name"]) {
        self.name = [NSString deserializeNode:node];
    }
    else if([[node localName] isEqualToString:@"sort"]) {
        self.sort = [NSString deserializeNode:node];
    }
}
@end

@implementation WokSearchLiteService_retrieveParameters
- (instancetype)init
{
	if((self = [super init])) {
		firstRecord = nil;
		count = nil;
		sortField = [[NSMutableArray alloc] init];
	}
	
	return self;
}
- (void)addElementsToNode:(NSXMLElement *)node prefix:(NSString *)elNSPrefix
{
	if(self.firstRecord!= nil) {
		[node addChild:[self.firstRecord XMLNodeWithName:@"firstRecord" prefix:elNSPrefix]];
	}
	if(self.count!= nil) {
		[node addChild:[self.count XMLNodeWithName:@"count" prefix:elNSPrefix]];
	}
	if(self.sortField!= nil) {
		for(WokSearchLiteService_sortField * child in self.sortField) {
			[node addChild:[child XMLNodeWithName:@"sortField" prefix:elNSPrefix]];
		}
	}
}
@synthesize firstRecord;
@synthesize count;
@synthesize sortField;
- (void)addSortField:(WokSearchLiteService_sortField *)toAdd
{
	if(toAdd != nil) [sortField addObject:toAdd];
}
- (void)deserializeChildNode:(NSXMLElement *)node
{
    if([[node localName] isEqualToString:@"firstRecord"]) {
        self.firstRecord = [NSNumber deserializeNode:node];
    }
    else if([[node localName] isEqualToString:@"count"]) {
        self.count = [NSNumber deserializeNode:node];
    }
    else if([[node localName] isEqualToString:@"sortField"]) {
        [self addSortField:[WokSearchLiteService_sortField deserializeNode:node]];
    }
}
@end

@implementation WokSearchLiteServiceRequest
- (instancetype)init
{
    if((self = [super init])) {
        retrieveParameters = nil;
    }
    
    return self;
}
@synthesize retrieveParameters;
@end

@implementation WokSearchLiteService_retrieve
- (instancetype)init
{
	if((self = [super init])) {
		queryId = nil;
	}
	
	return self;
}
- (void)addElementsToNode:(NSXMLElement *)node prefix:(NSString *)elNSPrefix
{
	if(self.queryId!= nil) {
		[node addChild:[self.queryId XMLNodeWithName:@"queryId" prefix:elNSPrefix]];
	}
	if(self.retrieveParameters!= nil) {
		[node addChild:[self.retrieveParameters XMLNodeWithName:@"retrieveParameters" prefix:elNSPrefix]];
	}
}
@synthesize queryId;
- (void)deserializeChildNode:(NSXMLElement *)node
{
    if([[node localName] isEqualToString:@"queryId"]) {
        self.queryId = [NSString deserializeNode:node];
    }
    else if([[node localName] isEqualToString:@"retrieveParameters"]) {
        self.retrieveParameters = [WokSearchLiteService_retrieveParameters deserializeNode:node];
    }
}
@end

@implementation WokSearchLiteService_labelValuesPair
- (instancetype)init
{
	if((self = [super init])) {
		label = nil;
		value = [[NSMutableArray alloc] init];
	}
	
	return self;
}
- (void)addElementsToNode:(NSXMLElement *)node prefix:(NSString *)elNSPrefix
{
	if(self.label!= nil) {
		[node addChild:[self.label XMLNodeWithName:@"label" prefix:elNSPrefix]];
	}
	if(self.value!= nil) {
		for(NSString * child in self.value) {
			[node addChild:[child XMLNodeWithName:@"value" prefix:elNSPrefix]];
		}
	}
}
@synthesize label;
@synthesize value;
- (void)addValue:(NSString *)toAdd
{
	if(toAdd != nil) [value addObject:toAdd];
}
- (void)deserializeChildNode:(NSXMLElement *)node
{
    if([[node localName] isEqualToString:@"label"]) {
        self.label = [NSString deserializeNode:node];
    }
    else if([[node localName] isEqualToString:@"value"]) {
        [self addValue:[NSString deserializeNode:node]];
    }
}
@end

@implementation WokSearchLiteService_liteRecord
- (instancetype)init
{
	if((self = [super init])) {
		uid = nil;
		title = [[NSMutableArray alloc] init];
		source = [[NSMutableArray alloc] init];
		authors = [[NSMutableArray alloc] init];
		keywords = [[NSMutableArray alloc] init];
		other = [[NSMutableArray alloc] init];
	}
	
	return self;
}
- (void)addElementsToNode:(NSXMLElement *)node prefix:(NSString *)elNSPrefix
{
	if(self.uid!= nil) {
		[node addChild:[self.uid XMLNodeWithName:@"uid" prefix:elNSPrefix]];
	}
	if(self.title!= nil) {
		for(WokSearchLiteService_labelValuesPair * child in self.title) {
			[node addChild:[child XMLNodeWithName:@"title" prefix:elNSPrefix]];
		}
	}
	if(self.source!= nil) {
		for(WokSearchLiteService_labelValuesPair * child in self.source) {
			[node addChild:[child XMLNodeWithName:@"source" prefix:elNSPrefix]];
		}
	}
	if(self.authors!= nil) {
		for(WokSearchLiteService_labelValuesPair * child in self.authors) {
			[node addChild:[child XMLNodeWithName:@"authors" prefix:elNSPrefix]];
		}
	}
	if(self.keywords!= nil) {
		for(WokSearchLiteService_labelValuesPair * child in self.keywords) {
			[node addChild:[child XMLNodeWithName:@"keywords" prefix:elNSPrefix]];
		}
	}
	if(self.other!= nil) {
		for(WokSearchLiteService_labelValuesPair * child in self.other) {
			[node addChild:[child XMLNodeWithName:@"other" prefix:elNSPrefix]];
		}
	}
}
@synthesize uid;
@synthesize title;
- (void)addTitle:(WokSearchLiteService_labelValuesPair *)toAdd
{
	if(toAdd != nil) [title addObject:toAdd];
}
@synthesize source;
- (void)addSource:(WokSearchLiteService_labelValuesPair *)toAdd
{
	if(toAdd != nil) [source addObject:toAdd];
}
@synthesize authors;
- (void)addAuthors:(WokSearchLiteService_labelValuesPair *)toAdd
{
	if(toAdd != nil) [authors addObject:toAdd];
}
@synthesize keywords;
- (void)addKeywords:(WokSearchLiteService_labelValuesPair *)toAdd
{
	if(toAdd != nil) [keywords addObject:toAdd];
}
@synthesize other;
- (void)addOther:(WokSearchLiteService_labelValuesPair *)toAdd
{
	if(toAdd != nil) [other addObject:toAdd];
}
- (void)deserializeChildNode:(NSXMLElement *)node
{
    if([[node localName] isEqualToString:@"uid"]) {
        self.uid = [NSString deserializeNode:node];
    }
    else if([[node localName] isEqualToString:@"title"]) {
        [self addTitle:[WokSearchLiteService_labelValuesPair deserializeNode:node]];
    }
    else if([[node localName] isEqualToString:@"source"]) {
        [self addSource:[WokSearchLiteService_labelValuesPair deserializeNode:node]];
    }
    else if([[node localName] isEqualToString:@"authors"]) {
        [self addAuthors:[WokSearchLiteService_labelValuesPair deserializeNode:node]];
    }
    else if([[node localName] isEqualToString:@"keywords"]) {
        [self addKeywords:[WokSearchLiteService_labelValuesPair deserializeNode:node]];
    }
    else if([[node localName] isEqualToString:@"other"]) {
        [self addOther:[WokSearchLiteService_labelValuesPair deserializeNode:node]];
    }
}
@end

@implementation WokSearchLiteService_searchResults
- (instancetype)init
{
	if((self = [super init])) {
		queryId = nil;
		recordsFound = nil;
		recordsSearched = nil;
		parent = nil;
		records = [[NSMutableArray alloc] init];
	}
	
	return self;
}
- (void)addElementsToNode:(NSXMLElement *)node prefix:(NSString *)elNSPrefix
{
	if(self.queryId!= nil) {
		[node addChild:[self.queryId XMLNodeWithName:@"queryId" prefix:elNSPrefix]];
	}
	if(self.recordsFound!= nil) {
		[node addChild:[self.recordsFound XMLNodeWithName:@"recordsFound" prefix:elNSPrefix]];
	}
	if(self.recordsSearched!= nil) {
		[node addChild:[self.recordsSearched XMLNodeWithName:@"recordsSearched" prefix:elNSPrefix]];
	}
	if(self.parent!= nil) {
		[node addChild:[self.parent XMLNodeWithName:@"parent" prefix:elNSPrefix]];
	}
	if(self.records!= nil) {
		for(WokSearchLiteService_liteRecord * child in self.records) {
			[node addChild:[child XMLNodeWithName:@"records" prefix:elNSPrefix]];
		}
	}
}
@synthesize queryId;
@synthesize recordsFound;
@synthesize recordsSearched;
@synthesize parent;
@synthesize records;
- (void)addRecords:(WokSearchLiteService_liteRecord *)toAdd
{
	if(toAdd != nil) [records addObject:toAdd];
}
- (void)deserializeChildNode:(NSXMLElement *)node
{
    if([[node localName] isEqualToString:@"queryId"]) {
        self.queryId = [NSString deserializeNode:node];
    }
    else if([[node localName] isEqualToString:@"recordsFound"]) {
        self.recordsFound = [NSNumber deserializeNode:node];
    }
    else if([[node localName] isEqualToString:@"recordsSearched"]) {
        self.recordsSearched = [NSNumber deserializeNode:node];
    }
    else if([[node localName] isEqualToString:@"parent"]) {
        self.parent = [WokSearchLiteService_liteRecord deserializeNode:node];
    }
    else if([[node localName] isEqualToString:@"records"]) {
        [self addRecords:[WokSearchLiteService_liteRecord deserializeNode:node]];
    }
}
@end

@implementation WokSearchLiteService_retrieveResponse
- (instancetype)init
{
	if((self = [super init])) {
		return_ = nil;
	}
	
	return self;
}
- (void)addElementsToNode:(NSXMLElement *)node prefix:(NSString *)elNSPrefix
{
	if(self.return_!= nil) {
		[node addChild:[self.return_ XMLNodeWithName:@"return" prefix:elNSPrefix]];
	}
}
@synthesize return_;
- (void)deserializeChildNode:(NSXMLElement *)node
{
    if([[node localName] isEqualToString:@"return"]) {
        self.return_ = [WokSearchLiteService_searchResults deserializeNode:node];
    }
}
@end

@implementation WokSearchLiteService_retrieveById
- (instancetype)init
{
	if((self = [super init])) {
		databaseId = nil;
		uid = [[NSMutableArray alloc] init];
		queryLanguage = nil;
	}
	
	return self;
}
- (void)addElementsToNode:(NSXMLElement *)node prefix:(NSString *)elNSPrefix
{
	if(self.databaseId!= nil) {
		[node addChild:[self.databaseId XMLNodeWithName:@"databaseId" prefix:elNSPrefix]];
	}
	if(self.uid!= nil) {
		for(NSString * child in self.uid) {
			[node addChild:[child XMLNodeWithName:@"uid" prefix:elNSPrefix]];
		}
	}
	if(self.queryLanguage!= nil) {
		[node addChild:[self.queryLanguage XMLNodeWithName:@"queryLanguage" prefix:elNSPrefix]];
	}
	if(self.retrieveParameters!= nil) {
		[node addChild:[self.retrieveParameters XMLNodeWithName:@"retrieveParameters" prefix:elNSPrefix]];
	}
}
@synthesize databaseId;
@synthesize uid;
- (void)addUid:(NSString *)toAdd
{
	if(toAdd != nil) [uid addObject:toAdd];
}
@synthesize queryLanguage;
- (void)deserializeChildNode:(NSXMLElement *)node
{
    if([[node localName] isEqualToString:@"databaseId"]) {
        self.databaseId = [NSString deserializeNode:node];
    }
    else if([[node localName] isEqualToString:@"uid"]) {
        [self addUid:[NSString deserializeNode:node]];
    }
    else if([[node localName] isEqualToString:@"queryLanguage"]) {
        self.queryLanguage = [NSString deserializeNode:node];
    }
    else if([[node localName] isEqualToString:@"retrieveParameters"]) {
        self.retrieveParameters = [WokSearchLiteService_retrieveParameters deserializeNode:node];
    }
}
@end

@implementation WokSearchLiteService_retrieveByIdResponse
- (instancetype)init
{
	if((self = [super init])) {
		return_ = nil;
	}
	
	return self;
}
- (void)addElementsToNode:(NSXMLElement *)node prefix:(NSString *)elNSPrefix
{
	if(self.return_!= nil) {
		[node addChild:[self.return_ XMLNodeWithName:@"return" prefix:elNSPrefix]];
	}
}
@synthesize return_;
- (void)deserializeChildNode:(NSXMLElement *)node
{
    if([[node localName] isEqualToString:@"return"]) {
        self.return_ = [WokSearchLiteService_searchResults deserializeNode:node];
    }
}
@end

@implementation WokSearchLiteService_editionDesc
- (instancetype)init
{
	if((self = [super init])) {
		collection = nil;
		edition = nil;
	}
	
	return self;
}
- (void)addElementsToNode:(NSXMLElement *)node prefix:(NSString *)elNSPrefix
{
	if(self.collection!= nil) {
		[node addChild:[self.collection XMLNodeWithName:@"collection" prefix:elNSPrefix]];
	}
	if(self.edition!= nil) {
		[node addChild:[self.edition XMLNodeWithName:@"edition" prefix:elNSPrefix]];
	}
}
@synthesize collection;
@synthesize edition;
- (void)deserializeChildNode:(NSXMLElement *)node
{
    if([[node localName] isEqualToString:@"collection"]) {
        self.collection = [NSString deserializeNode:node];
    }
    else if([[node localName] isEqualToString:@"edition"]) {
        self.edition = [NSString deserializeNode:node];
    }
}
@end

@implementation WokSearchLiteService_timeSpan
- (instancetype)init
{
	if((self = [super init])) {
		begin = nil;
		end = nil;
	}
	
	return self;
}
- (void)addElementsToNode:(NSXMLElement *)node prefix:(NSString *)elNSPrefix
{
	if(self.begin!= nil) {
		[node addChild:[self.begin XMLNodeWithName:@"begin" prefix:elNSPrefix]];
	}
	if(self.end!= nil) {
		[node addChild:[self.end XMLNodeWithName:@"end" prefix:elNSPrefix]];
	}
}
@synthesize begin;
@synthesize end;
- (void)deserializeChildNode:(NSXMLElement *)node
{
    if([[node localName] isEqualToString:@"begin"]) {
        self.begin = [NSString deserializeNode:node];
    }
    else if([[node localName] isEqualToString:@"end"]) {
        self.end = [NSString deserializeNode:node];
    }
}
@end

@implementation WokSearchLiteService_queryParameters
- (instancetype)init
{
	if((self = [super init])) {
		databaseId = nil;
		userQuery = nil;
		editions = [[NSMutableArray alloc] init];
		symbolicTimeSpan = nil;
		timeSpan = nil;
		queryLanguage = nil;
	}
	
	return self;
}
- (void)addElementsToNode:(NSXMLElement *)node prefix:(NSString *)elNSPrefix
{
	if(self.databaseId!= nil) {
		[node addChild:[self.databaseId XMLNodeWithName:@"databaseId" prefix:elNSPrefix]];
	}
	if(self.userQuery!= nil) {
		[node addChild:[self.userQuery XMLNodeWithName:@"userQuery" prefix:elNSPrefix]];
	}
	if(self.editions!= nil) {
		for(WokSearchLiteService_editionDesc * child in self.editions) {
			[node addChild:[child XMLNodeWithName:@"editions" prefix:elNSPrefix]];
		}
	}
	if(self.symbolicTimeSpan!= nil) {
		[node addChild:[self.symbolicTimeSpan XMLNodeWithName:@"symbolicTimeSpan" prefix:elNSPrefix]];
	}
	if(self.timeSpan!= nil) {
		[node addChild:[self.timeSpan XMLNodeWithName:@"timeSpan" prefix:elNSPrefix]];
	}
	if(self.queryLanguage!= nil) {
		[node addChild:[self.queryLanguage XMLNodeWithName:@"queryLanguage" prefix:elNSPrefix]];
	}
}
@synthesize databaseId;
@synthesize userQuery;
@synthesize editions;
- (void)addEditions:(WokSearchLiteService_editionDesc *)toAdd
{
	if(toAdd != nil) [editions addObject:toAdd];
}
@synthesize symbolicTimeSpan;
@synthesize timeSpan;
@synthesize queryLanguage;
- (void)deserializeChildNode:(NSXMLElement *)node
{
    if([[node localName] isEqualToString:@"databaseId"]) {
        self.databaseId = [NSString deserializeNode:node];
    }
    else if([[node localName] isEqualToString:@"userQuery"]) {
        self.userQuery = [NSString deserializeNode:node];
    }
    else if([[node localName] isEqualToString:@"editions"]) {
        [self addEditions:[WokSearchLiteService_editionDesc deserializeNode:node]];
    }
    else if([[node localName] isEqualToString:@"symbolicTimeSpan"]) {
        self.symbolicTimeSpan = [NSString deserializeNode:node];
    }
    else if([[node localName] isEqualToString:@"timeSpan"]) {
        self.timeSpan = [WokSearchLiteService_timeSpan deserializeNode:node];
    }
    else if([[node localName] isEqualToString:@"queryLanguage"]) {
        self.queryLanguage = [NSString deserializeNode:node];
    }
}
@end

@implementation WokSearchLiteService_search
- (instancetype)init
{
	if((self = [super init])) {
		queryParameters = nil;
	}
	
	return self;
}
- (void)addElementsToNode:(NSXMLElement *)node prefix:(NSString *)elNSPrefix
{
	if(self.queryParameters!= nil) {
		[node addChild:[self.queryParameters XMLNodeWithName:@"queryParameters" prefix:elNSPrefix]];
	}
	if(self.retrieveParameters!= nil) {
		[node addChild:[self.retrieveParameters XMLNodeWithName:@"retrieveParameters" prefix:elNSPrefix]];
	}
}
@synthesize queryParameters;
- (void)deserializeChildNode:(NSXMLElement *)node
{
    if([[node localName] isEqualToString:@"queryParameters"]) {
        self.queryParameters = [WokSearchLiteService_queryParameters deserializeNode:node];
    }
    else if([[node localName] isEqualToString:@"retrieveParameters"]) {
        self.retrieveParameters = [WokSearchLiteService_retrieveParameters deserializeNode:node];
    }
}
@end

@implementation WokSearchLiteService_searchResponse
- (instancetype)init
{
	if((self = [super init])) {
		return_ = nil;
	}
	
	return self;
}
- (void)addElementsToNode:(NSXMLElement *)node prefix:(NSString *)elNSPrefix
{
	if(self.return_!= nil) {
		[node addChild:[self.return_ XMLNodeWithName:@"return" prefix:elNSPrefix]];
	}
}
@synthesize return_;
- (void)deserializeChildNode:(NSXMLElement *)node
{
    if([[node localName] isEqualToString:@"return"]) {
        self.return_ = [WokSearchLiteService_searchResults deserializeNode:node];
    }
}
@end

@implementation WokSearchLiteService
+ (NSString *)address
{
	return @"https://search.webofknowledge.com/esti/wokmws/ws/WokSearchLite";
}
+ (NSString *)namespaceURI
{
	return @"http://woksearchlite.v3.wokmws.thomsonreuters.com";
}
@end
