#import <Cocoa/Cocoa.h>

NS_ASSUME_NONNULL_BEGIN

@class BDSKSoapElement;
@class BDSKSoapBindingOperation;
@class BDSKDownload;

@protocol BDSKSoapBindingOperationDelegate <NSObject>
- (void)soapOperationCompletedWithResponse:(nullable NSArray *)response error:(nullable NSError *)error;
@optional
- (nullable NSWindow *)soapOperationWindowForAuthenticationSheet;
@end

@protocol BDSKSoapElement;

@interface BDSKSoapBinding : NSObject {
	NSURL *address;
	NSString *namespaceURI;
	NSTimeInterval defaultTimeout;
	NSMutableArray<NSHTTPCookie *> *cookies;
	BOOL logXMLInOut;
	NSString *authUsername;
	NSString *authPassword;
}
@property (class, nonatomic, nullable, readonly) NSString *address;
@property (class, nonatomic, nullable, readonly) NSString *namespaceURI;
@property (class, nonatomic, readonly) BDSKSoapBinding *soapBinding;
@property (nonatomic, nullable, copy) NSURL *address;
@property (nonatomic, nullable, copy) NSString *namespaceURI;
@property (nonatomic) BOOL logXMLInOut;
@property (nonatomic) NSTimeInterval defaultTimeout;
@property (nonatomic, nullable, strong) NSMutableArray<NSHTTPCookie *> *cookies;
@property (nonatomic, nullable, strong) NSString *authUsername;
@property (nonatomic, nullable, strong) NSString *authPassword;
- (instancetype)initWithAddress:(NSString *)anAddress namespaceURI:(NSString *)aNamespaceURI;
- (NSString *)serializedEnvelopeUsingHeaderElements:(nullable NSDictionary<NSString *, id<BDSKSoapElement>> *)headerElements bodyElements:(nullable NSDictionary<NSString *, id<BDSKSoapElement>> *)bodyElements;
- (NSURLRequest *)requestUsingBody:(NSString *)body soapAction:(NSString *)soapAction;
- (void)addCookie:(NSHTTPCookie *)toAdd;
@end

@interface BDSKSoapBindingOperation : NSObject {
	BDSKSoapBinding *binding;
	NSDictionary<NSString *, id<BDSKSoapElement>> *bodyElements;
	NSDictionary<NSString *, Class> *responseClasses;
	NSString *soapAction;
	__weak id<BDSKSoapBindingOperationDelegate> delegate;
    BDSKDownload *download;
    BOOL complete;

}
@property (nonatomic, strong) BDSKSoapBinding *binding;
@property (nonatomic, strong) NSDictionary<NSString *, id<BDSKSoapElement>> *bodyElements;
@property (nonatomic, strong) NSDictionary<NSString *, Class> *responseClasses;
@property (nonatomic, strong) NSString *soapAction;
@property (nonatomic, nullable, weak) id<BDSKSoapBindingOperationDelegate> delegate;
@property (nonatomic, nullable, strong) BDSKDownload *download;
- (instancetype)initWithBinding:(BDSKSoapBinding *)aBinding delegate:(nullable id<BDSKSoapBindingOperationDelegate>)aDelegate soapAction:(NSString *)aSoapAction bodyElements:(NSDictionary<NSString *, id<BDSKSoapElement>> *)aBodyElements responseClasses:(NSDictionary<NSString *, Class> *)aResponseClasses NS_DESIGNATED_INITIALIZER;
- (instancetype)initWithParameters:(BDSKSoapElement *)parameters delegate:(nullable id<BDSKSoapBindingOperationDelegate>)aDelegate;
- (instancetype)init NS_UNAVAILABLE;
- (void)start;
- (void)waitUntilExit;
- (void)cancel;
@end

@protocol BDSKSoapElement <NSObject>
- (NSXMLElement *)XMLNodeWithName:(NSString *)elName prefix:(nullable NSString *)elNSPrefix;
+ (instancetype)deserializeNode:(NSXMLElement *)node;
@end

@interface BDSKSoapElement : NSObject <BDSKSoapElement> {
}
- (void)addElementsToNode:(NSXMLElement *)node prefix:(nullable NSString *)elNSPrefix;
- (void)deserializeChildNode:(NSXMLElement *)node;
@end

@interface BDSKSoapBinding_fault : BDSKSoapElement {
	NSString *faultcode;
	NSString *faultstring;
	NSString *faultactor;
}
@property (nonatomic, nullable, strong) NSString *faultcode;
@property (nonatomic, nullable, strong) NSString *faultstring;
@property (nonatomic, nullable, strong) NSString *faultactor;
@end

@interface NSString (BDSKSoapElement) <BDSKSoapElement>
@end

@interface NSNumber (BDSKSoapElement) <BDSKSoapElement>
@end

NS_ASSUME_NONNULL_END
