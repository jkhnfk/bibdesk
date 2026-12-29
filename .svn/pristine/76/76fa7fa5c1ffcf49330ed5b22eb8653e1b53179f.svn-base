#import "WOKMWSAuthenticateService.h"

@implementation WOKMWSAuthenticateService_authenticate
@end

@implementation WOKMWSAuthenticateService_authenticateResponse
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
        self.return_ = [NSString deserializeNode:node];
    }
}
@end

@implementation WOKMWSAuthenticateService_closeSession
@end

@implementation WOKMWSAuthenticateService_closeSessionResponse
@end

@implementation WOKMWSAuthenticateService
+ (NSString *)address
{
	return @"https://search.webofknowledge.com/esti/wokmws/ws/WOKMWSAuthenticate";
}
+ (NSString *)namespaceURI
{
	return @"http://auth.cxf.wokmws.thomsonreuters.com";
}
@end
