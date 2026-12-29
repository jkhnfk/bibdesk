#import "WokSearchService.h"

@implementation WokSearchService_sortField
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

@implementation WokSearchService_viewField
- (instancetype)init
{
	if((self = [super init])) {
		collectionName = nil;
		fieldName = [[NSMutableArray alloc] init];
	}
	
	return self;
}
- (void)addElementsToNode:(NSXMLElement *)node prefix:(NSString *)elNSPrefix
{
	if(self.collectionName!= nil) {
		[node addChild:[self.collectionName XMLNodeWithName:@"collectionName" prefix:elNSPrefix]];
	}
	if(self.fieldName!= nil) {
		for(NSString * child in self.fieldName) {
			[node addChild:[child XMLNodeWithName:@"fieldName" prefix:elNSPrefix]];
		}
	}
}
@synthesize collectionName;
@synthesize fieldName;
- (void)addFieldName:(NSString *)toAdd
{
	if(toAdd != nil) [fieldName addObject:toAdd];
}
- (void)deserializeChildNode:(NSXMLElement *)node
{
    if([[node localName] isEqualToString:@"collectionName"]) {
        self.collectionName = [NSString deserializeNode:node];
    }
    else if([[node localName] isEqualToString:@"fieldName"]) {
        [self addFieldName:[NSString deserializeNode:node]];
    }
}
@end

@implementation WokSearchService_keyValuePair
- (instancetype)init
{
	if((self = [super init])) {
		key = nil;
		value = nil;
	}
	
	return self;
}
- (void)addElementsToNode:(NSXMLElement *)node prefix:(NSString *)elNSPrefix
{
	if(self.key!= nil) {
		[node addChild:[self.key XMLNodeWithName:@"key" prefix:elNSPrefix]];
	}
	if(self.value!= nil) {
		[node addChild:[self.value XMLNodeWithName:@"value" prefix:elNSPrefix]];
	}
}
@synthesize key;
@synthesize value;
- (void)deserializeChildNode:(NSXMLElement *)node
{
    if([[node localName] isEqualToString:@"key"]) {
        self.key = [NSString deserializeNode:node];
    }
    else if([[node localName] isEqualToString:@"value"]) {
        self.value = [NSString deserializeNode:node];
    }
}
@end

@implementation WokSearchService_retrieveParameters
- (instancetype)init
{
	if((self = [super init])) {
		firstRecord = nil;
		count = nil;
		sortField = [[NSMutableArray alloc] init];
		viewField = [[NSMutableArray alloc] init];
		option = [[NSMutableArray alloc] init];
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
		for(WokSearchService_sortField * child in self.sortField) {
			[node addChild:[child XMLNodeWithName:@"sortField" prefix:elNSPrefix]];
		}
	}
	if(self.viewField!= nil) {
		for(WokSearchService_viewField * child in self.viewField) {
			[node addChild:[child XMLNodeWithName:@"viewField" prefix:elNSPrefix]];
		}
	}
	if(self.option!= nil) {
		for(WokSearchService_keyValuePair * child in self.option) {
			[node addChild:[child XMLNodeWithName:@"option" prefix:elNSPrefix]];
		}
	}
}
@synthesize firstRecord;
@synthesize count;
@synthesize sortField;
- (void)addSortField:(WokSearchService_sortField *)toAdd
{
	if(toAdd != nil) [sortField addObject:toAdd];
}
@synthesize viewField;
- (void)addViewField:(WokSearchService_viewField *)toAdd
{
	if(toAdd != nil) [viewField addObject:toAdd];
}
@synthesize option;
- (void)addOption:(WokSearchService_keyValuePair *)toAdd
{
	if(toAdd != nil) [option addObject:toAdd];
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
        [self addSortField:[WokSearchService_sortField deserializeNode:node]];
    }
    else if([[node localName] isEqualToString:@"viewField"]) {
        [self addViewField:[WokSearchService_viewField deserializeNode:node]];
    }
    else if([[node localName] isEqualToString:@"option"]) {
        [self addOption:[WokSearchService_keyValuePair deserializeNode:node]];
    }
}
@end

@implementation WokSearchServiceRequest
- (instancetype)init
{
    if((self = [super init])) {
        retrieveParameters = nil;
    }
    
    return self;
}
@synthesize retrieveParameters;
@end

@implementation WokSearchService_citedReferences
- (instancetype)init
{
	if((self = [super init])) {
		databaseId = nil;
		uid = nil;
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
		[node addChild:[self.uid XMLNodeWithName:@"uid" prefix:elNSPrefix]];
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
@synthesize queryLanguage;
- (void)deserializeChildNode:(NSXMLElement *)node
{
    if([[node localName] isEqualToString:@"databaseId"]) {
        self.databaseId = [NSString deserializeNode:node];
    }
    else if([[node localName] isEqualToString:@"uid"]) {
        self.uid = [NSString deserializeNode:node];
    }
    else if([[node localName] isEqualToString:@"queryLanguage"]) {
        self.queryLanguage = [NSString deserializeNode:node];
    }
    else if([[node localName] isEqualToString:@"retrieveParameters"]) {
        self.retrieveParameters = [WokSearchService_retrieveParameters deserializeNode:node];
    }
}
@end

@implementation WokSearchService_citedReference
- (instancetype)init
{
	if((self = [super init])) {
		uid = nil;
		docid = nil;
		articleId = nil;
		citedAuthor = nil;
		timesCited = nil;
		year = nil;
		page = nil;
		volume = nil;
		citedTitle = nil;
		citedWork = nil;
		hot = nil;
	}
	
	return self;
}
- (void)addElementsToNode:(NSXMLElement *)node prefix:(NSString *)elNSPrefix
{
	if(self.uid!= nil) {
		[node addChild:[self.uid XMLNodeWithName:@"uid" prefix:elNSPrefix]];
	}
	if(self.docid!= nil) {
		[node addChild:[self.docid XMLNodeWithName:@"docid" prefix:elNSPrefix]];
	}
	if(self.articleId!= nil) {
		[node addChild:[self.articleId XMLNodeWithName:@"articleId" prefix:elNSPrefix]];
	}
	if(self.citedAuthor!= nil) {
		[node addChild:[self.citedAuthor XMLNodeWithName:@"citedAuthor" prefix:elNSPrefix]];
	}
	if(self.timesCited!= nil) {
		[node addChild:[self.timesCited XMLNodeWithName:@"timesCited" prefix:elNSPrefix]];
	}
	if(self.year!= nil) {
		[node addChild:[self.year XMLNodeWithName:@"year" prefix:elNSPrefix]];
	}
	if(self.page!= nil) {
		[node addChild:[self.page XMLNodeWithName:@"page" prefix:elNSPrefix]];
	}
	if(self.volume!= nil) {
		[node addChild:[self.volume XMLNodeWithName:@"volume" prefix:elNSPrefix]];
	}
	if(self.citedTitle!= nil) {
		[node addChild:[self.citedTitle XMLNodeWithName:@"citedTitle" prefix:elNSPrefix]];
	}
	if(self.citedWork!= nil) {
		[node addChild:[self.citedWork XMLNodeWithName:@"citedWork" prefix:elNSPrefix]];
	}
	if(self.hot!= nil) {
		[node addChild:[self.hot XMLNodeWithName:@"hot" prefix:elNSPrefix]];
	}
}
@synthesize uid;
@synthesize docid;
@synthesize articleId;
@synthesize citedAuthor;
@synthesize timesCited;
@synthesize year;
@synthesize page;
@synthesize volume;
@synthesize citedTitle;
@synthesize citedWork;
@synthesize hot;
- (void)deserializeChildNode:(NSXMLElement *)node
{
    if([[node localName] isEqualToString:@"uid"]) {
        self.uid = [NSString deserializeNode:node];
    }
    else if([[node localName] isEqualToString:@"docid"]) {
        self.docid = [NSString deserializeNode:node];
    }
    else if([[node localName] isEqualToString:@"articleId"]) {
        self.articleId = [NSString deserializeNode:node];
    }
    else if([[node localName] isEqualToString:@"citedAuthor"]) {
        self.citedAuthor = [NSString deserializeNode:node];
    }
    else if([[node localName] isEqualToString:@"timesCited"]) {
        self.timesCited = [NSString deserializeNode:node];
    }
    else if([[node localName] isEqualToString:@"year"]) {
        self.year = [NSString deserializeNode:node];
    }
    else if([[node localName] isEqualToString:@"page"]) {
        self.page = [NSString deserializeNode:node];
    }
    else if([[node localName] isEqualToString:@"volume"]) {
        self.volume = [NSString deserializeNode:node];
    }
    else if([[node localName] isEqualToString:@"citedTitle"]) {
        self.citedTitle = [NSString deserializeNode:node];
    }
    else if([[node localName] isEqualToString:@"citedWork"]) {
        self.citedWork = [NSString deserializeNode:node];
    }
    else if([[node localName] isEqualToString:@"hot"]) {
        self.hot = [NSString deserializeNode:node];
    }
}
@end

@implementation WokSearchService_citedReferencesSearchResults
- (instancetype)init
{
	if((self = [super init])) {
		queryId = nil;
		references = [[NSMutableArray alloc] init];
		recordsFound = nil;
		recordsSearched = nil;
	}
	
	return self;
}
- (void)addElementsToNode:(NSXMLElement *)node prefix:(NSString *)elNSPrefix
{
	if(self.queryId!= nil) {
		[node addChild:[self.queryId XMLNodeWithName:@"queryId" prefix:elNSPrefix]];
	}
	if(self.references!= nil) {
		for(WokSearchService_citedReference * child in self.references) {
			[node addChild:[child XMLNodeWithName:@"references" prefix:elNSPrefix]];
		}
	}
	if(self.recordsFound!= nil) {
		[node addChild:[self.recordsFound XMLNodeWithName:@"recordsFound" prefix:elNSPrefix]];
	}
	if(self.recordsSearched!= nil) {
		[node addChild:[self.recordsSearched XMLNodeWithName:@"recordsSearched" prefix:elNSPrefix]];
	}
}
@synthesize queryId;
@synthesize references;
- (void)addReferences:(WokSearchService_citedReference *)toAdd
{
	if(toAdd != nil) [references addObject:toAdd];
}
@synthesize recordsFound;
@synthesize recordsSearched;
- (void)deserializeChildNode:(NSXMLElement *)node
{
    if([[node localName] isEqualToString:@"queryId"]) {
        self.queryId = [NSString deserializeNode:node];
    }
    else if([[node localName] isEqualToString:@"references"]) {
        [self addReferences:[WokSearchService_citedReference deserializeNode:node]];
    }
    else if([[node localName] isEqualToString:@"recordsFound"]) {
        self.recordsFound = [NSNumber deserializeNode:node];
    }
    else if([[node localName] isEqualToString:@"recordsSearched"]) {
        self.recordsSearched = [NSNumber deserializeNode:node];
    }
}
@end

@implementation WokSearchService_citedReferencesResponse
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
        self.return_ = [WokSearchService_citedReferencesSearchResults deserializeNode:node];
    }
}
@end

@implementation WokSearchService_citedReferencesRetrieve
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
        self.retrieveParameters = [WokSearchService_retrieveParameters deserializeNode:node];
    }
}
@end

@implementation WokSearchService_citedReferencesRetrieveResponse
- (instancetype)init
{
	if((self = [super init])) {
		return_ = [[NSMutableArray alloc] init];
	}
	
	return self;
}
- (void)addElementsToNode:(NSXMLElement *)node prefix:(NSString *)elNSPrefix
{
	if(self.return_!= nil) {
		for(WokSearchService_citedReference * child in self.return_) {
			[node addChild:[child XMLNodeWithName:@"return" prefix:elNSPrefix]];
		}
	}
}
@synthesize return_;
- (void)addReturn_:(WokSearchService_citedReference *)toAdd
{
	if(toAdd != nil) [return_ addObject:toAdd];
}
- (void)deserializeChildNode:(NSXMLElement *)node
{
    if([[node localName] isEqualToString:@"return"]) {
        [self addReturn_:[WokSearchService_citedReference deserializeNode:node]];
    }
}
@end

@implementation WokSearchService_editionDesc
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

@implementation WokSearchService_timeSpan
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

@implementation WokSearchService_citingArticles
- (instancetype)init
{
	if((self = [super init])) {
		databaseId = nil;
		uid = nil;
		editions = [[NSMutableArray alloc] init];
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
	if(self.uid!= nil) {
		[node addChild:[self.uid XMLNodeWithName:@"uid" prefix:elNSPrefix]];
	}
	if(self.editions!= nil) {
		for(WokSearchService_editionDesc * child in self.editions) {
			[node addChild:[child XMLNodeWithName:@"editions" prefix:elNSPrefix]];
		}
	}
	if(self.timeSpan!= nil) {
		[node addChild:[self.timeSpan XMLNodeWithName:@"timeSpan" prefix:elNSPrefix]];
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
@synthesize editions;
- (void)addEditions:(WokSearchService_editionDesc *)toAdd
{
	if(toAdd != nil) [editions addObject:toAdd];
}
@synthesize timeSpan;
@synthesize queryLanguage;
- (void)deserializeChildNode:(NSXMLElement *)node
{
    if([[node localName] isEqualToString:@"databaseId"]) {
        self.databaseId = [NSString deserializeNode:node];
    }
    else if([[node localName] isEqualToString:@"uid"]) {
        self.uid = [NSString deserializeNode:node];
    }
    else if([[node localName] isEqualToString:@"editions"]) {
        [self addEditions:[WokSearchService_editionDesc deserializeNode:node]];
    }
    else if([[node localName] isEqualToString:@"timeSpan"]) {
        self.timeSpan = [WokSearchService_timeSpan deserializeNode:node];
    }
    else if([[node localName] isEqualToString:@"queryLanguage"]) {
        self.queryLanguage = [NSString deserializeNode:node];
    }
    else if([[node localName] isEqualToString:@"retrieveParameters"]) {
        self.retrieveParameters = [WokSearchService_retrieveParameters deserializeNode:node];
    }
}
@end

@implementation WokSearchService_labelValuesPair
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

@implementation WokSearchService_fullRecordSearchResults
- (instancetype)init
{
	if((self = [super init])) {
		queryId = nil;
		recordsFound = nil;
		recordsSearched = nil;
		parent = nil;
		optionValue = [[NSMutableArray alloc] init];
		records = nil;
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
	if(self.optionValue!= nil) {
		for(WokSearchService_labelValuesPair * child in self.optionValue) {
			[node addChild:[child XMLNodeWithName:@"optionValue" prefix:elNSPrefix]];
		}
	}
	if(self.records!= nil) {
		[node addChild:[self.records XMLNodeWithName:@"records" prefix:elNSPrefix]];
	}
}
@synthesize queryId;
@synthesize recordsFound;
@synthesize recordsSearched;
@synthesize parent;
@synthesize optionValue;
- (void)addOptionValue:(WokSearchService_labelValuesPair *)toAdd
{
	if(toAdd != nil) [optionValue addObject:toAdd];
}
@synthesize records;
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
        self.parent = [NSString deserializeNode:node];
    }
    else if([[node localName] isEqualToString:@"optionValue"]) {
        [self addOptionValue:[WokSearchService_labelValuesPair deserializeNode:node]];
    }
    else if([[node localName] isEqualToString:@"records"]) {
        self.records = [NSString deserializeNode:node];
    }
}
@end

@implementation WokSearchService_citingArticlesResponse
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
        self.return_ = [WokSearchService_fullRecordSearchResults deserializeNode:node];
    }
}
@end

@implementation WokSearchService_relatedRecords
- (instancetype)init
{
	if((self = [super init])) {
		databaseId = nil;
		uid = nil;
		editions = [[NSMutableArray alloc] init];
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
	if(self.uid!= nil) {
		[node addChild:[self.uid XMLNodeWithName:@"uid" prefix:elNSPrefix]];
	}
	if(self.editions!= nil) {
		for(WokSearchService_editionDesc * child in self.editions) {
			[node addChild:[child XMLNodeWithName:@"editions" prefix:elNSPrefix]];
		}
	}
	if(self.timeSpan!= nil) {
		[node addChild:[self.timeSpan XMLNodeWithName:@"timeSpan" prefix:elNSPrefix]];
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
@synthesize editions;
- (void)addEditions:(WokSearchService_editionDesc *)toAdd
{
	if(toAdd != nil) [editions addObject:toAdd];
}
@synthesize timeSpan;
@synthesize queryLanguage;
- (void)deserializeChildNode:(NSXMLElement *)node
{
    if([[node localName] isEqualToString:@"databaseId"]) {
        self.databaseId = [NSString deserializeNode:node];
    }
    else if([[node localName] isEqualToString:@"uid"]) {
        self.uid = [NSString deserializeNode:node];
    }
    else if([[node localName] isEqualToString:@"editions"]) {
        [self addEditions:[WokSearchService_editionDesc deserializeNode:node]];
    }
    else if([[node localName] isEqualToString:@"timeSpan"]) {
        self.timeSpan = [WokSearchService_timeSpan deserializeNode:node];
    }
    else if([[node localName] isEqualToString:@"queryLanguage"]) {
        self.queryLanguage = [NSString deserializeNode:node];
    }
    else if([[node localName] isEqualToString:@"retrieveParameters"]) {
        self.retrieveParameters = [WokSearchService_retrieveParameters deserializeNode:node];
    }
}
@end

@implementation WokSearchService_relatedRecordsResponse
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
        self.return_ = [WokSearchService_fullRecordSearchResults deserializeNode:node];
    }
}
@end

@implementation WokSearchService_retrieve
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
        self.retrieveParameters = [WokSearchService_retrieveParameters deserializeNode:node];
    }
}
@end

@implementation WokSearchService_fullRecordData
- (instancetype)init
{
	if((self = [super init])) {
		optionValue = [[NSMutableArray alloc] init];
		records = nil;
	}
	
	return self;
}
- (void)addElementsToNode:(NSXMLElement *)node prefix:(NSString *)elNSPrefix
{
	if(self.optionValue!= nil) {
		for(WokSearchService_labelValuesPair * child in self.optionValue) {
			[node addChild:[child XMLNodeWithName:@"optionValue" prefix:elNSPrefix]];
		}
	}
	if(self.records!= nil) {
		[node addChild:[self.records XMLNodeWithName:@"records" prefix:elNSPrefix]];
	}
}
@synthesize optionValue;
- (void)addOptionValue:(WokSearchService_labelValuesPair *)toAdd
{
	if(toAdd != nil) [optionValue addObject:toAdd];
}
@synthesize records;
- (void)deserializeChildNode:(NSXMLElement *)node
{
    if([[node localName] isEqualToString:@"optionValue"]) {
        [self addOptionValue:[WokSearchService_labelValuesPair deserializeNode:node]];
    }
    else if([[node localName] isEqualToString:@"records"]) {
        self.records = [NSString deserializeNode:node];
    }
}
@end

@implementation WokSearchService_retrieveResponse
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
        self.return_ = [WokSearchService_fullRecordData deserializeNode:node];
    }
}
@end

@implementation WokSearchService_retrieveById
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
        self.retrieveParameters = [WokSearchService_retrieveParameters deserializeNode:node];
    }
}
@end

@implementation WokSearchService_retrieveByIdResponse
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
        self.return_ = [WokSearchService_fullRecordSearchResults deserializeNode:node];
    }
}
@end

@implementation WokSearchService_queryParameters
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
		for(WokSearchService_editionDesc * child in self.editions) {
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
- (void)addEditions:(WokSearchService_editionDesc *)toAdd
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
        [self addEditions:[WokSearchService_editionDesc deserializeNode:node]];
    }
    else if([[node localName] isEqualToString:@"symbolicTimeSpan"]) {
        self.symbolicTimeSpan = [NSString deserializeNode:node];
    }
    else if([[node localName] isEqualToString:@"timeSpan"]) {
        self.timeSpan = [WokSearchService_timeSpan deserializeNode:node];
    }
    else if([[node localName] isEqualToString:@"queryLanguage"]) {
        self.queryLanguage = [NSString deserializeNode:node];
    }
}
@end

@implementation WokSearchService_search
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
        self.queryParameters = [WokSearchService_queryParameters deserializeNode:node];
    }
    else if([[node localName] isEqualToString:@"retrieveParameters"]) {
        self.retrieveParameters = [WokSearchService_retrieveParameters deserializeNode:node];
    }
}
@end

@implementation WokSearchService_searchResponse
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
        self.return_ = [WokSearchService_fullRecordSearchResults deserializeNode:node];
    }
}
@end

@implementation WokSearchService
+ (NSString *)address
{
	return @"https://search.webofknowledge.com/esti/wokmws/ws/WokSearch";
}
+ (NSString *)namespaceURI
{
	return @"http://woksearch.v3.wokmws.thomsonreuters.com";
}
@end
