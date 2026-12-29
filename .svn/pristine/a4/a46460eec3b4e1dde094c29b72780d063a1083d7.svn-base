#import <Cocoa/Cocoa.h>
#import "BDSKSoapBinding.h"

NS_ASSUME_NONNULL_BEGIN

@interface WokSearchService_sortField : BDSKSoapElement {
	NSString * name;
	NSString * sort;
}
@property (nonatomic, nullable, strong) NSString * name;
@property (nonatomic, nullable, strong) NSString * sort;
@end

@interface WokSearchService_viewField : BDSKSoapElement {
	NSString * collectionName;
	NSMutableArray *fieldName;
}
@property (nonatomic, nullable, strong) NSString * collectionName;
- (void)addFieldName:(NSString *)toAdd;
@property (nonatomic, readonly) NSArray<NSString *> * fieldName;
@end

@interface WokSearchService_keyValuePair : BDSKSoapElement {
	NSString * key;
	NSString * value;
}
@property (nonatomic, nullable, strong) NSString * key;
@property (nonatomic, nullable, strong) NSString * value;
@end

@interface WokSearchService_retrieveParameters : BDSKSoapElement {
	NSNumber * firstRecord;
	NSNumber * count;
	NSMutableArray *sortField;
	NSMutableArray *viewField;
	NSMutableArray *option;
}
@property (nonatomic, nullable, strong) NSNumber * firstRecord;
@property (nonatomic, nullable, strong) NSNumber * count;
- (void)addSortField:(WokSearchService_sortField *)toAdd;
@property (nonatomic, readonly) NSArray<WokSearchService_sortField *> * sortField;
- (void)addViewField:(WokSearchService_viewField *)toAdd;
@property (nonatomic, readonly) NSArray<WokSearchService_sortField *> * viewField;
- (void)addOption:(WokSearchService_keyValuePair *)toAdd;
@property (nonatomic, readonly) NSArray<WokSearchService_keyValuePair *> * option;
@end

@interface WokSearchServiceRequest : BDSKSoapElement {
    WokSearchService_retrieveParameters * retrieveParameters;
}
@property (nonatomic, nullable, strong) WokSearchService_retrieveParameters * retrieveParameters;
@end

@interface WokSearchService_citedReferences : WokSearchServiceRequest {
	NSString * databaseId;
	NSString * uid;
	NSString * queryLanguage;
}
@property (nonatomic, nullable, strong) NSString * databaseId;
@property (nonatomic, nullable, strong) NSString * uid;
@property (nonatomic, nullable, strong) NSString * queryLanguage;
@end

@interface WokSearchService_citedReference : BDSKSoapElement {
	NSString * uid;
	NSString * docid;
	NSString * articleId;
	NSString * citedAuthor;
	NSString * timesCited;
	NSString * year;
	NSString * page;
	NSString * volume;
	NSString * citedTitle;
	NSString * citedWork;
	NSString * hot;
}
@property (nonatomic, nullable, strong) NSString * uid;
@property (nonatomic, nullable, strong) NSString * docid;
@property (nonatomic, nullable, strong) NSString * articleId;
@property (nonatomic, nullable, strong) NSString * citedAuthor;
@property (nonatomic, nullable, strong) NSString * timesCited;
@property (nonatomic, nullable, strong) NSString * year;
@property (nonatomic, nullable, strong) NSString * page;
@property (nonatomic, nullable, strong) NSString * volume;
@property (nonatomic, nullable, strong) NSString * citedTitle;
@property (nonatomic, nullable, strong) NSString * citedWork;
@property (nonatomic, nullable, strong) NSString * hot;
@end

@interface WokSearchService_citedReferencesSearchResults : BDSKSoapElement {
	NSString * queryId;
	NSMutableArray *references;
	NSNumber * recordsFound;
	NSNumber * recordsSearched;
}
@property (nonatomic, nullable, strong) NSString * queryId;
- (void)addReferences:(WokSearchService_citedReference *)toAdd;
@property (nonatomic, readonly) NSArray<WokSearchService_citedReference *> * references;
@property (nonatomic, nullable, strong) NSNumber * recordsFound;
@property (nonatomic, nullable, strong) NSNumber * recordsSearched;
@end

@interface WokSearchService_citedReferencesResponse : BDSKSoapElement {
	WokSearchService_citedReferencesSearchResults * return_;
}
@property (nonatomic, nullable, strong) WokSearchService_citedReferencesSearchResults * return_;
@end

@interface WokSearchService_citedReferencesRetrieve : WokSearchServiceRequest {
	NSString * queryId;
}
@property (nonatomic, nullable, strong) NSString * queryId;
@end

@interface WokSearchService_citedReferencesRetrieveResponse : BDSKSoapElement {
	NSMutableArray *return_;
}
- (void)addReturn_:(WokSearchService_citedReference *)toAdd;
@property (nonatomic, readonly) NSArray<WokSearchService_citedReference *> * return_;
@end

@interface WokSearchService_editionDesc : BDSKSoapElement {
	NSString * collection;
	NSString * edition;
}
@property (nonatomic, nullable, strong) NSString * collection;
@property (nonatomic, nullable, strong) NSString * edition;
@end

@interface WokSearchService_timeSpan : BDSKSoapElement {
	NSString * begin;
	NSString * end;
}
@property (nonatomic, nullable, strong) NSString * begin;
@property (nonatomic, nullable, strong) NSString * end;
@end

@interface WokSearchService_citingArticles : WokSearchServiceRequest {
	NSString * databaseId;
	NSString * uid;
	NSMutableArray *editions;
	WokSearchService_timeSpan * timeSpan;
	NSString * queryLanguage;
}
@property (nonatomic, nullable, strong) NSString * databaseId;
@property (nonatomic, nullable, strong) NSString * uid;
- (void)addEditions:(WokSearchService_editionDesc *)toAdd;
@property (nonatomic, readonly) NSArray<WokSearchService_editionDesc *> * editions;
@property (nonatomic, nullable, strong) WokSearchService_timeSpan * timeSpan;
@property (nonatomic, nullable, strong) NSString * queryLanguage;
@end

@interface WokSearchService_labelValuesPair : BDSKSoapElement {
	NSString * label;
	NSMutableArray *value;
}
@property (nonatomic, nullable, strong) NSString * label;
- (void)addValue:(NSString *)toAdd;
@property (nonatomic, readonly) NSArray<NSString *> * value;
@end

@interface WokSearchService_fullRecordSearchResults : BDSKSoapElement {
	NSString * queryId;
	NSNumber * recordsFound;
	NSNumber * recordsSearched;
	NSString * parent;
	NSMutableArray *optionValue;
	NSString * records;
}
@property (nonatomic, nullable, strong) NSString * queryId;
@property (nonatomic, nullable, strong) NSNumber * recordsFound;
@property (nonatomic, nullable, strong) NSNumber * recordsSearched;
@property (nonatomic, nullable, strong) NSString * parent;
- (void)addOptionValue:(WokSearchService_labelValuesPair *)toAdd;
@property (nonatomic, readonly) NSArray<WokSearchService_labelValuesPair *> * optionValue;
@property (nonatomic, nullable, strong) NSString * records;
@end

@interface WokSearchService_citingArticlesResponse : BDSKSoapElement {
	WokSearchService_fullRecordSearchResults * return_;
}
@property (nonatomic, nullable, strong) WokSearchService_fullRecordSearchResults * return_;
@end

@interface WokSearchService_relatedRecords : WokSearchServiceRequest {
	NSString * databaseId;
	NSString * uid;
	NSMutableArray *editions;
	WokSearchService_timeSpan * timeSpan;
	NSString * queryLanguage;
}
@property (nonatomic, nullable, strong) NSString * databaseId;
@property (nonatomic, nullable, strong) NSString * uid;
- (void)addEditions:(WokSearchService_editionDesc *)toAdd;
@property (nonatomic, readonly) NSArray<WokSearchService_editionDesc *> * editions;
@property (nonatomic, nullable, strong) WokSearchService_timeSpan * timeSpan;
@property (nonatomic, nullable, strong) NSString * queryLanguage;
@end

@interface WokSearchService_relatedRecordsResponse : BDSKSoapElement {
	WokSearchService_fullRecordSearchResults * return_;
}
@property (nonatomic, nullable, strong) WokSearchService_fullRecordSearchResults * return_;
@end

@interface WokSearchService_retrieve : WokSearchServiceRequest {
	NSString * queryId;
}
@property (nonatomic, nullable, strong) NSString * queryId;
@end

@interface WokSearchService_fullRecordData : BDSKSoapElement {
	NSMutableArray *optionValue;
	NSString * records;
}
- (void)addOptionValue:(WokSearchService_labelValuesPair *)toAdd;
@property (nonatomic, readonly) NSArray<WokSearchService_labelValuesPair *> * optionValue;
@property (nonatomic, nullable, strong) NSString * records;
@end

@interface WokSearchService_retrieveResponse : BDSKSoapElement {
	WokSearchService_fullRecordData * return_;
}
@property (nonatomic, nullable, strong) WokSearchService_fullRecordData * return_;
@end

@interface WokSearchService_retrieveById : WokSearchServiceRequest {
	NSString * databaseId;
	NSMutableArray *uid;
	NSString * queryLanguage;
}
@property (nonatomic, nullable, strong) NSString * databaseId;
- (void)addUid:(NSString *)toAdd;
@property (nonatomic, readonly) NSArray<NSString *> * uid;
@property (nonatomic, nullable, strong) NSString * queryLanguage;
@end

@interface WokSearchService_retrieveByIdResponse : BDSKSoapElement {
	WokSearchService_fullRecordSearchResults * return_;
}
@property (nonatomic, nullable, strong) WokSearchService_fullRecordSearchResults * return_;
@end

@interface WokSearchService_queryParameters : BDSKSoapElement {
	NSString * databaseId;
	NSString * userQuery;
	NSMutableArray *editions;
	NSString * symbolicTimeSpan;
	WokSearchService_timeSpan * timeSpan;
	NSString * queryLanguage;
}
@property (nonatomic, nullable, strong) NSString * databaseId;
@property (nonatomic, nullable, strong) NSString * userQuery;
- (void)addEditions:(WokSearchService_editionDesc *)toAdd;
@property (nonatomic, readonly) NSArray<WokSearchService_editionDesc *> * editions;
@property (nonatomic, nullable, strong) NSString * symbolicTimeSpan;
@property (nonatomic, nullable, strong) WokSearchService_timeSpan * timeSpan;
@property (nonatomic, nullable, strong) NSString * queryLanguage;
@end

@interface WokSearchService_search : WokSearchServiceRequest {
	WokSearchService_queryParameters * queryParameters;
}
@property (nonatomic, nullable, strong) WokSearchService_queryParameters * queryParameters;
@end

@interface WokSearchService_searchResponse : BDSKSoapElement {
	WokSearchService_fullRecordSearchResults * return_;
}
@property (nonatomic, nullable, strong) WokSearchService_fullRecordSearchResults * return_;
@end

@interface WokSearchService : BDSKSoapBinding
@end

NS_ASSUME_NONNULL_END
