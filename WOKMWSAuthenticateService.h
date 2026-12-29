#import <Cocoa/Cocoa.h>
#import "BDSKSoapBinding.h"

NS_ASSUME_NONNULL_BEGIN

@interface WOKMWSAuthenticateService_authenticate : BDSKSoapElement
@end

@interface WOKMWSAuthenticateService_authenticateResponse : BDSKSoapElement {
	NSString * return_;
}
@property (nonatomic, nullable, strong) NSString * return_;
@end

@interface WOKMWSAuthenticateService_closeSession : BDSKSoapElement
@end

@interface WOKMWSAuthenticateService_closeSessionResponse : BDSKSoapElement
@end

@interface WOKMWSAuthenticateService : BDSKSoapBinding
@end

NS_ASSUME_NONNULL_END
