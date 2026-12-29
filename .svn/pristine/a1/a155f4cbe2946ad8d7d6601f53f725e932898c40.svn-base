#import "BDSKSoapBinding.h"
#import "NSData_BDSKExtensions.h"
#import "BDSKDownloader.h"
#import "BDSKAuthenticationHandler.h"

/* Cookies handling provided by http://en.wikibooks.org/wiki/Programming:WebObjects/Web_Services/Web_Service_Provider */
@implementation BDSKSoapBinding
+ (NSString *)address
{
	return nil;
}
+ (NSString *)namespaceURI
{
	return nil;
}
+ (id)soapBinding
{
	return [[self alloc] initWithAddress:[self address] namespaceURI:[self namespaceURI]];
}
@synthesize address;
@synthesize namespaceURI;
@synthesize defaultTimeout;
@synthesize logXMLInOut;
@synthesize cookies;
@synthesize authUsername;
@synthesize authPassword;
- (instancetype)init
{
	if((self = [super init])) {
		address = nil;
		namespaceURI = nil;
		cookies = nil;
        authUsername = nil;
        authPassword = nil;
		defaultTimeout = 10;//seconds
		logXMLInOut = NO;
	}
	
	return self;
}
- (instancetype)initWithAddress:(NSString *)anAddress namespaceURI:(NSString *)aNamespaceURI
{
	if((self = [self init])) {
		self.address = [NSURL URLWithString:anAddress];
		self.namespaceURI = aNamespaceURI;
	}
	
	return self;
}
- (void)addCookie:(NSHTTPCookie *)toAdd
{
	if(toAdd != nil) {
		if(cookies == nil) cookies = [[NSMutableArray alloc] init];
		[cookies addObject:toAdd];
	}
}
- (NSString *)serializedEnvelopeUsingHeaderElements:(NSDictionary *)headerElements bodyElements:(NSDictionary *)bodyElements
{
	NSXMLElement *root = [NSXMLElement elementWithName:@"soap:Envelope"];
	NSXMLDocument *doc = [NSXMLDocument documentWithRootElement:root];
	
	if (doc == nil) {
		NSLog(@"Error creating the xml document tree");
		return @"";
	}
	
    [doc setDocumentContentKind:NSXMLDocumentXMLKind];
    [doc setVersion:@"1.0"];
    
	[root addNamespace:[NSXMLNode namespaceWithName:@"soap" stringValue:@"http://schemas.xmlsoap.org/soap/envelope/"]];
	
	NSXMLNode *ns = nil;
	
	if (self.namespaceURI != nil) {
		ns = [NSXMLNode namespaceWithName:@"ns" stringValue:self.namespaceURI];
		[root addNamespace:ns];
	}
	
	if((headerElements != nil) && ([headerElements count] > 0)) {
		NSXMLElement *headerNode = [NSXMLElement elementWithName:@"soap:Header"];
		[root addChild:headerNode];
		
        [headerElements enumerateKeysAndObjectsUsingBlock:^(NSString *key, id<BDSKSoapElement> header, BOOL *stop){
			[headerNode addChild:[header XMLNodeWithName:key prefix:[ns name]]];
        }];
	}
	
	if((bodyElements != nil) && ([bodyElements count] > 0)) {
		NSXMLElement *bodyNode = [NSXMLElement elementWithName:@"soap:Body"];
		[root addChild:bodyNode];
		
        [bodyElements enumerateKeysAndObjectsUsingBlock:^(NSString *key, id<BDSKSoapElement> body, BOOL *stop){
			[bodyNode addChild:[body XMLNodeWithName:key prefix:[ns name]]];
        }];
	}
	
	NSString *serializedForm = [doc XMLString];
	
	return serializedForm;
}
- (NSURLRequest *)requestUsingBody:(NSString *)outputBody soapAction:(NSString *)soapAction
{
	NSMutableURLRequest *request = [NSMutableURLRequest requestWithURL:self.address cachePolicy:NSURLRequestReloadIgnoringLocalAndRemoteCacheData timeoutInterval:self.defaultTimeout];
	NSData *bodyData = [outputBody dataUsingEncoding:NSUTF8StringEncoding];
    NSBundle *bundle = [NSBundle mainBundle];
    NSString *userAgent = [NSString stringWithFormat:@"%@/%@", [bundle objectForInfoDictionaryKey:(__bridge NSString *)kCFBundleNameKey], [bundle objectForInfoDictionaryKey:@"CFBundleShortVersionString"]];
	
	if(cookies != nil) {
		[request setAllHTTPHeaderFields:[NSHTTPCookie requestHeaderFieldsWithCookies:cookies]];
	}
	[request setValue:userAgent forHTTPHeaderField:@"User-Agent"];
	[request setValue:soapAction forHTTPHeaderField:@"SOAPAction"];
	[request setValue:@"text/xml; charset=utf-8" forHTTPHeaderField:@"Content-Type"];
	[request setValue:[NSString stringWithFormat:@"%lu", (unsigned long)[bodyData length]] forHTTPHeaderField:@"Content-Length"];
	[request setValue:self.address.host forHTTPHeaderField:@"Host"];
	[request setHTTPMethod:@"POST"];
	// set version 1.1 - how?
	[request setHTTPBody:bodyData];
	if (self.authUsername && self.authPassword) {
		NSString *authString = [[[NSString stringWithFormat:@"%@:%@", self.authUsername, self.authPassword] dataUsingEncoding:NSUTF8StringEncoding] base64EncodedStringWithOptions:0];
		[request setValue:[NSString stringWithFormat:@"Basic %@", authString] forHTTPHeaderField:@"Authorization"];
	}
	
	if(self.logXMLInOut) {
		NSLog(@"OutputHeaders:\n%@", [request allHTTPHeaderFields]);
		NSLog(@"OutputBody:\n%@", outputBody);
	}
	
	return request;
}
@end

@interface BDSKSoapBindingOperation () <BDSKDownloadDelegate>
@end

@implementation BDSKSoapBindingOperation
@synthesize binding;
@synthesize bodyElements;
@synthesize responseClasses;
@synthesize soapAction;
@synthesize delegate;
@synthesize download;
- (instancetype)initWithBinding:(BDSKSoapBinding *)aBinding delegate:(id<BDSKSoapBindingOperationDelegate>)aDelegate soapAction:(NSString *)aSoapAction bodyElements:(NSDictionary *)aBodyElements responseClasses:(NSDictionary *)aResponseClasses
{
	if ((self = [super init])) {
		self.binding = aBinding;
		self.bodyElements = aBodyElements;
		self.responseClasses = aResponseClasses;
		self.soapAction = aSoapAction;
		self.delegate = aDelegate;
        self.download = nil;
        complete = NO;
	}
	
	return self;
}
- (instancetype)initWithParameters:(BDSKSoapElement *)parameters delegate:(id<BDSKSoapBindingOperationDelegate>)aDelegate
{
    // derive the element name, response name and class, and binding from the class name
    NSString *name = NSStringFromClass([parameters class]);
    NSString *elementName = name;
    NSString *bindingName = nil;
    NSUInteger idx = [name rangeOfString:@"_"].location;
    if (idx != NSNotFound) {
        elementName = [name substringFromIndex:idx + 1];
        bindingName = [name substringToIndex:idx];
    }
    NSString *responseName = [elementName stringByAppendingString:@"Response"];
    Class bindingClass = NSClassFromString(bindingName);
    Class responseClass = NSClassFromString([name stringByAppendingString:@"Response"]);

    BDSKSoapBinding *aBinding = [bindingClass isSubclassOfClass:[BDSKSoapBinding class]] ? [bindingClass soapBinding] : [BDSKSoapBinding soapBinding];
    NSDictionary *aBodyElements = [NSDictionary dictionaryWithObjectsAndKeys:parameters, elementName, nil];
    NSDictionary *aResponseClasses = [NSDictionary dictionaryWithObjectsAndKeys:responseClass, responseName, nil];
    return [self initWithBinding:aBinding delegate:aDelegate soapAction:@"" bodyElements:aBodyElements responseClasses:aResponseClasses];
}
- (void)start
{
    complete = NO;
	
	NSMutableDictionary *headerElements = [NSMutableDictionary dictionary];
	
	NSString *operationXMLString = [binding serializedEnvelopeUsingHeaderElements:headerElements bodyElements:bodyElements];
	
	NSURLRequest *request = [binding requestUsingBody:operationXMLString soapAction:self.soapAction];
	
	self.download = [[BDSKDownloader sharedDownloader] startDataDownloadWithRequest:request delegate:self];
}
- (void)waitUntilExit
{
    NSRunLoop *theRL = [NSRunLoop currentRunLoop];
    while (!complete && [theRL runMode:NSDefaultRunLoopMode beforeDate:[NSDate distantFuture]]);
}
- (void)cancel
{
    [self.download cancel];
}
- (void)download:(BDSKDownload *)aDownload didReceiveChallenge:(NSURLAuthenticationChallenge *)challenge completionHandler:(void (^)(NSURLSessionAuthChallengeDisposition, NSURLCredential *))completionHandler
{
	if ([challenge previousFailureCount] == 0 && self.binding.authUsername && self.binding.authPassword) {
		NSURLCredential *newCredential;
		newCredential=[NSURLCredential credentialWithUser:self.binding.authUsername
												 password:self.binding.authPassword
											  persistence:NSURLCredentialPersistenceForSession];
        completionHandler(NSURLSessionAuthChallengeUseCredential, newCredential);
	} else {
        NSWindow *window = nil;
        if  ([delegate respondsToSelector:@selector(soapOperationWindowForAuthenticationSheet)]){
            window = [delegate soapOperationWindowForAuthenticationSheet];
        }
        [[BDSKAuthenticationHandler sharedHandler] startAuthentication:challenge window:window completionHandler:completionHandler];
	}
}
- (void)download:(BDSKDownload *)aDownload didReceiveExpectedContentLength:(int64_t)expectedContentLength {
    NSURLResponse *urlResponse = [download response];
	NSHTTPURLResponse *httpResponse;
	if ([urlResponse isKindOfClass:[NSHTTPURLResponse class]]) {
		httpResponse = (NSHTTPURLResponse *) urlResponse;
	} else {
		httpResponse = nil;
	}
	
	if(binding.logXMLInOut) {
		NSLog(@"ResponseStatus: %ld\n", (long)[httpResponse statusCode]);
		NSLog(@"ResponseHeaders:\n%@", [httpResponse allHeaderFields]);
	}
	
	NSMutableArray *cookies = [[NSHTTPCookie cookiesWithResponseHeaderFields:[httpResponse allHeaderFields] forURL:binding.address] mutableCopy];
	
	binding.cookies = cookies;
	if ([urlResponse.MIMEType rangeOfString:@"text/xml"].length == 0) {
		NSError *error = nil;
		[download cancel];
		if ([httpResponse statusCode] >= 400) {
            NSDictionary *userInfo = @{NSLocalizedDescriptionKey:[NSHTTPURLResponse localizedStringForStatusCode:[httpResponse statusCode]]};
				
			error = [NSError errorWithDomain:@"BDSKSoapBindingResponseHTTP" code:[httpResponse statusCode] userInfo:userInfo];
		} else {
            NSDictionary *userInfo = @{NSLocalizedDescriptionKey:[NSString stringWithFormat: @"Unexpected response MIME type to SOAP call:%@", urlResponse.MIMEType]};
			error = [NSError errorWithDomain:@"BDSKSoapBindingResponseHTTP" code:1 userInfo:userInfo];
		}
				
        [self download:download didCompleteWithError:error];
  }
}
- (void)download:(BDSKDownload *)aDownload didCompleteWithError:(NSError *)error
{
    if (error) {
        if (binding.logXMLInOut) {
            NSLog(@"ResponseError:\n%@", error);
        }
        if ([[error domain] isEqualToString:NSURLErrorDomain] == NO || [error code] != NSURLErrorCancelled) {
            // ignore explict cancellation of the connection or the authentication
            // we call ourselves with a more detailed error in that case, and we should not call this twice
            complete = YES;
            [delegate soapOperationCompletedWithResponse:nil error:error];
        }
        return;
    }
    
    NSData *data = [download data];
	if (data != nil && delegate != nil)
	{
		
		if (binding.logXMLInOut) {
			NSLog(@"ResponseBody:\n%@", [[NSString alloc] initWithData:data encoding:NSUTF8StringEncoding]);
		}
		
		NSError *err = nil;
		NSXMLDocument *doc = [[NSXMLDocument alloc] initWithData:data options:NSXMLDocumentTidyXML error:&err];
        
		if (doc == nil) {
            NSDictionary *userInfo = @{NSLocalizedDescriptionKey:[NSString stringWithFormat:@"Errors while parsing returned XML: %@", [err localizedDescription]]};
			
			error = [NSError errorWithDomain:@"BDSKSoapBindingResponseXML" code:1 userInfo:userInfo];
            
            complete = YES;
            [delegate soapOperationCompletedWithResponse:nil error:error];
		} else {
            NSMutableArray *responseBodyParts = nil;
			NSXMLElement *node = [doc rootElement];
			
			for(node in [node children]) {
				if([node kind] == NSXMLElementKind) {
					
					if([[node localName] isEqualToString:@"Body"]) {
                        responseBodyParts = [NSMutableArray array];
						
						for(NSXMLElement *bodyNode in [node children]) {
							if([bodyNode kind] == NSXMLElementKind) {
								Class<BDSKSoapElement> responseClass = [self.responseClasses objectForKey:[bodyNode localName]];
								if(responseClass != nil) {
									id bodyObject = [responseClass deserializeNode:bodyNode];
									//NSAssert1(bodyObject != nil, @"Errors while parsing body %s", [bodyNode name]);
									if (bodyObject != nil) [responseBodyParts addObject:bodyObject];
								}
								else if ([[bodyNode prefix] isEqualToString:[node prefix]] && 
									[[bodyNode localName] isEqualToString:@"Fault"]) {
									BDSKSoapBinding_fault *bodyObject = [BDSKSoapBinding_fault deserializeNode:bodyNode];
									//NSAssert1(bodyObject != nil, @"Errors while parsing body %s", [bodyNode name]);
									if (bodyObject != nil) [responseBodyParts addObject:bodyObject];
								}
							}
						}
					}
				}
			}
            
            complete = YES;
            [delegate soapOperationCompletedWithResponse:responseBodyParts error:nil];
		}
	}
}
@end

@implementation BDSKSoapElement
- (NSXMLElement *)XMLNodeWithName:(NSString *)elName prefix:(NSString *)elNSPrefix
{
	if(elNSPrefix != nil && [elNSPrefix length] > 0)
	{
		elName = [NSString stringWithFormat:@"%@:%@", elNSPrefix, elName];
	}
	
	NSXMLElement *node = [NSXMLElement elementWithName:elName];
	
    [self addElementsToNode:node prefix:elNSPrefix];
	
	return node;
}
- (void)addElementsToNode:(NSXMLElement *)node prefix:(NSString *)elNSPrefix
{
}
+ (id)deserializeNode:(NSXMLElement *)node
{
	id newObject = [self new];
	
    for( node in [node children] ) {
        if([node kind] == NSXMLElementKind) {
            [newObject deserializeChildNode:node];
        }
    }
	
	return newObject;
}
- (void)deserializeChildNode:(NSXMLElement *)node
{
}
@end

@implementation BDSKSoapBinding_fault
- (instancetype)init
{
	if((self = [super init])) {
		faultcode = nil;
		faultstring = nil;
		faultactor = nil;
	}
	
	return self;
}
- (void)addElementsToNode:(NSXMLElement *)node prefix:(NSString *)elNSPrefix
{
	if(self.faultcode!= nil) {
		[node addChild:[self.faultcode XMLNodeWithName:@"faultcode" prefix:elNSPrefix]];
	}
	if(self.faultstring!= nil) {
		[node addChild:[self.faultstring XMLNodeWithName:@"faultstring" prefix:elNSPrefix]];
	}
	if(self.faultactor!= nil) {
		[node addChild:[self.faultactor XMLNodeWithName:@"faultactor" prefix:elNSPrefix]];
	}
}
@synthesize faultcode;
@synthesize faultstring;
@synthesize faultactor;
- (void)deserializeChildNode:(NSXMLElement *)node
{
    if([[node localName] isEqualToString:@"faultcode"]) {
        self.faultcode = [NSString deserializeNode:node];
    }
    else if([[node localName] isEqualToString:@"faultstring"]) {
        self.faultstring = [NSString deserializeNode:node];
    }
    else if([[node localName] isEqualToString:@"faultactor"]) {
        self.faultactor = [NSString deserializeNode:node];
    }
}
@end

@implementation NSString (BDSKSoapElement)
- (NSXMLElement *)XMLNodeWithName:(NSString *)elName prefix:(NSString *)elNSPrefix
{
	if(elNSPrefix != nil && [elNSPrefix length] > 0)
	{
		elName = [NSString stringWithFormat:@"%@:%@", elNSPrefix, elName];
	}
	
	return [NSXMLElement elementWithName:elName stringValue:self];
}
+ (NSString *)deserializeNode:(NSXMLElement *)node
{
	return [node stringValue];
}
@end

@implementation NSNumber (BDSKSoapElement)
- (NSXMLElement *)XMLNodeWithName:(NSString *)elName prefix:(NSString *)elNSPrefix
{
	return [[self stringValue] XMLNodeWithName:elName prefix:elNSPrefix];
}
+ (NSNumber *)deserializeNode:(NSXMLElement *)node
{
	return [NSNumber numberWithInteger:[[NSString deserializeNode:node] integerValue]];
}
@end
