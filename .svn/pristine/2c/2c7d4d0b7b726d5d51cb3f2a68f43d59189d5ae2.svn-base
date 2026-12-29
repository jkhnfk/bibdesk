#import <Cocoa/Cocoa.h>
#import "BDSKSoapBinding.h"

NS_ASSUME_NONNULL_BEGIN

@interface WokSearchLiteService_sortField : BDSKSoapElement {
	NSString * name;
	NSString * sort;
}
@property (nonatomic, nullable, strong) NSString * name;
@property (nonatomic, nullable, strong) NSString * sort;
@end

@interface WokSearchLiteService_retrieveParameters : BDSKSoapElement {
	NSNumber * firstRecord;
	NSNumber * count;
	NSMutableArray *sortField;
}
@property (nonatomic, nullable, strong) NSNumber * firstRecord;
@property (nonatomic, nullable, strong) NSNumber * count;
- (void)addSortField:(WokSearchLiteService_sortField *)toAdd;
@property (nonatomic, readonly) NSArray<WokSearchLiteService_sortField *> * sortField;
@end

@interface WokSearchLiteServiceRequest : BDSKSoapElement {
    WokSearchLiteService_retrieveParameters * retrieveParameters;
}
@property (nonatomic, nullable, strong) WokSearchLiteService_retrieveParameters * retrieveParameters;
@end

@interface WokSearchLiteService_retrieve : WokSearchLiteServiceRequest {
	NSString * queryId;
}
@property (nonatomic, nullable, strong) NSString * queryId;
@end

@interface WokSearchLiteService_labelValuesPair : BDSKSoapElement {
	NSString * label;
	NSMutableArray *value;
}
@property (nonatomic, nullable, strong) NSString * label;
- (void)addValue:(NSString *)toAdd;
@property (nonatomic, readonly) NSArray<NSString *> * value;
@end

@interface WokSearchLiteService_liteRecord : BDSKSoapElement {
	NSString * uid;
	NSMutableArray *title;
	NSMutableArray *source;
	NSMutableArray *authors;
	NSMutableArray *keywords;
	NSMutableArray *other;
}
@property (nonatomic, nullable, strong) NSString * uid;
- (void)addTitle:(WokSearchLiteService_labelValuesPair *)toAdd;
@property (nonatomic, readonly) NSArray<WokSearchLiteService_labelValuesPair *> * title;
- (void)addSource:(WokSearchLiteService_labelValuesPair *)toAdd;
@property (nonatomic, readonly) NSArray<WokSearchLiteService_labelValuesPair *> * source;
- (void)addAuthors:(WokSearchLiteService_labelValuesPair *)toAdd;
@property (nonatomic, readonly) NSArray<WokSearchLiteService_labelValuesPair *> * authors;
- (void)addKeywords:(WokSearchLiteService_labelValuesPair *)toAdd;
@property (nonatomic, readonly) NSArray<WokSearchLiteService_labelValuesPair *> * keywords;
- (void)addOther:(WokSearchLiteService_labelValuesPair *)toAdd;
@property (nonatomic, readonly) NSArray<WokSearchLiteService_labelValuesPair *> * other;
@end

@interface WokSearchLiteService_searchResults : BDSKSoapElement {
	NSString * queryId;
	NSNumber * recordsFound;
	NSNumber * recordsSearched;
	WokSearchLiteService_liteRecord * parent;
	NSMutableArray *records;
}
@property (nonatomic, nullable, strong) NSString * queryId;
@property (nonatomic, nullable, strong) NSNumber * recordsFound;
@property (nonatomic, nullable, strong) NSNumber * recordsSearched;
@property (nonatomic, nullable, strong) WokSearchLiteService_liteRecord * parent;
- (void)addRecords:(WokSearchLiteService_liteRecord *)toAdd;
@property (nonatomic, readonly) NSArray<WokSearchLiteService_liteRecord *> * records;
@end

@interface WokSearchLiteService_retrieveResponse : BDSKSoapElement {
	WokSearchLiteService_searchResults * return_;
}
@property (nonatomic, nullable, strong) WokSearchLiteService_searchResults * return_;
@end

@interface WokSearchLiteService_retrieveById : WokSearchLiteServiceRequest {
	NSString * databaseId;
	NSMutableArray *uid;
	NSString * queryLanguage;
}
@property (nonatomic, nullable, strong) NSString * databaseId;
- (void)addUid:(NSString *)toAdd;
@property (nonatomic, nullable, readonly) NSArray<NSString *> * uid;
@property (nonatomic, nullable, strong) NSString * queryLanguage;
@end

@interface WokSearchLiteService_retrieveByIdResponse : BDSKSoapElement {
	WokSearchLiteService_searchResults * return_;
}
@property (nonatomic, nullable, strong) WokSearchLiteService_searchResults * return_;
@end

@interface WokSearchLiteService_editionDesc : BDSKSoapElement {
	NSString * collection;
	NSString * edition;
}
@property (nonatomic, nullable, strong) NSString * collection;
@property (nonatomic, nullable, strong) NSString * edition;
@end

@interface WokSearchLiteService_timeSpan : BDSKSoapElement {
	NSString * begin;
	NSString * end;
}
@property (nonatomic, nullable, strong) NSString * begin;
@property (nonatomic, nullable, strong) NSString * end;
@end

@interface WokSearchLiteService_queryParameters : BDSKSoapElement {
	NSString * databaseId;
	NSString * userQuery;
	NSMutableArray *editions;
	NSString * symbolicTimeSpan;
	WokSearchLiteService_timeSpan * timeSpan;
	NSString * queryLanguage;
}
@property (nonatomic, nullable, strong) NSString * databaseId;
@property (nonatomic, nullable, strong) NSString * userQuery;
- (void)addEditions:(WokSearchLiteService_editionDesc *)toAdd;
@property (nonatomic, readonly) NSArray<WokSearchLiteService_editionDesc *> * editions;
@property (nonatomic, nullable, strong) NSString * symbolicTimeSpan;
@property (nonatomic, nullable, strong) WokSearchLiteService_timeSpan * timeSpan;
@property (nonatomic, nullable, strong) NSString * queryLanguage;
@end

@interface WokSearchLiteService_search : WokSearchLiteServiceRequest {
	WokSearchLiteService_queryParameters * queryParameters;
}
@property (nonatomic, nullable, strong) WokSearchLiteService_queryParameters * queryParameters;
@end

@interface WokSearchLiteService_searchResponse : BDSKSoapElement {
	WokSearchLiteService_searchResults * return_;
}
@property (nonatomic, nullable, strong) WokSearchLiteService_searchResults * return_;
@end

@interface WokSearchLiteService : BDSKSoapBinding
@end

NS_ASSUME_NONNULL_END
