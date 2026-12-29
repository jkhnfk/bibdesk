//
//  BDSKTemplate.m
//  Bibdesk
//
//  Created by Adam Maxwell on 05/23/06.
/*
 This software is Copyright (c) 2006
 Adam Maxwell. All rights reserved.
 
 Redistribution and use in source and binary forms, with or without
 modification, are permitted provided that the following conditions
 are met:
 
 - Redistributions of source code must retain the above copyright
 notice, this list of conditions and the following disclaimer.
 
 - Redistributions in binary form must reproduce the above copyright
 notice, this list of conditions and the following disclaimer in
 the documentation and/or other materials provided with the
 distribution.
 
 - Neither the name of Adam Maxwell nor the names of any
 contributors may be used to endorse or promote products derived
 from this software without specific prior written permission.
 
 THIS SOFTWARE IS PROVIDED BY THE COPYRIGHT HOLDERS AND CONTRIBUTORS
 "AS IS" AND ANY EXPRESS OR IMPLIED WARRANTIES, INCLUDING, BUT NOT
 LIMITED TO, THE IMPLIED WARRANTIES OF MERCHANTABILITY AND FITNESS FOR
 A PARTICULAR PURPOSE ARE DISCLAIMED. IN NO EVENT SHALL THE COPYRIGHT
 OWNER OR CONTRIBUTORS BE LIABLE FOR ANY DIRECT, INDIRECT, INCIDENTAL,
 SPECIAL, EXEMPLARY, OR CONSEQUENTIAL DAMAGES (INCLUDING, BUT NOT
 LIMITED TO, PROCUREMENT OF SUBSTITUTE GOODS OR SERVICES; LOSS OF USE,
 DATA, OR PROFITS; OR BUSINESS INTERRUPTION) HOWEVER CAUSED AND ON ANY
 THEORY OF LIABILITY, WHETHER IN CONTRACT, STRICT LIABILITY, OR TORT
 (INCLUDING NEGLIGENCE OR OTHERWISE) ARISING IN ANY WAY OUT OF THE USE
 OF THIS SOFTWARE, EVEN IF ADVISED OF THE POSSIBILITY OF SUCH DAMAGE.
 */

#import "BDSKTemplate.h"
#import "NSFileManager_BDSKExtensions.h"
#import "NSURL_BDSKExtensions.h"
#import "NSCharacterSet_BDSKExtensions.h"
#import "NSString_BDSKExtensions.h"
#import "NSObject_BDSKExtensions.h"
#import "BDSKStringConstants.h"

// do not localized these strings
NSString * const BDSKTemplateRoleKey = @"role";
NSString * const BDSKTemplateNameKey = @"name";
NSString * const BDSKTemplateFileURLKey = @"representedFileURL";

static NSString * const BDSKTemplateAliasKey = @"_BDAlias";
static NSString * const BDSKTemplateBookmarkKey = @"bookmark";
static NSString * const BDSKTemplateFilePathKey = @"filePath";
static NSString * const BDSKTemplateStringKey = @"string";
static NSString * const BDSKTemplateAttributedStringKey = @"attributedString";

NSString * const BDSKTemplateRoleAccessory = @"Accessory File";
NSString * const BDSKTemplateRoleMainPage = @"Main Page";
NSString * const BDSKTemplateRoleDefaultItem = @"Default Item";
NSString * const BDSKTemplateRoleScript = @"Postprocess Script";

static NSString * const BDSKExportTemplateTreeKey = @"BDSKExportTemplateTree";
static NSString * const BDSKServiceTemplateTreeKey = @"BDSKServiceTemplateTree";

static inline NSRange itemTemplateRange(NSString *templateString){
    NSInteger start, end, length = [templateString length];
    NSUInteger nonwsLoc;
    NSRange range = [templateString rangeOfString:@"<$publications>"];
    start = NSMaxRange(range);
    if (start != NSNotFound) {
        nonwsLoc = [templateString rangeOfCharacterFromSet:[NSCharacterSet nonWhitespaceCharacterSet] options:0 range:NSMakeRange(start, length - start)].location;
        if (nonwsLoc != NSNotFound) {
            unichar firstChar = [templateString characterAtIndex:nonwsLoc];
            if ([[NSCharacterSet newlineCharacterSet] characterIsMember:firstChar]) {
                if (firstChar == NSCarriageReturnCharacter && (NSInteger)nonwsLoc + 1 < length && [templateString characterAtIndex:nonwsLoc + 1] == NSNewlineCharacter)
                    start = nonwsLoc + 2;
                else
                    start = nonwsLoc + 1;
            }
        }
        range = [templateString rangeOfString:@"</$publications>" options:0 range:NSMakeRange(start, length - start)];
        end = range.location;
        if (end != NSNotFound) {
            range = [templateString rangeOfString:@"<?$publications>" options:0 range:NSMakeRange(start, end - start)];
            if (range.location != NSNotFound)
                end = range.location;
            nonwsLoc = [templateString rangeOfCharacterFromSet:[NSCharacterSet nonWhitespaceCharacterSet] options:NSBackwardsSearch range:NSMakeRange(start, end - start)].location;
            if (nonwsLoc != NSNotFound) {
                if ([[NSCharacterSet newlineCharacterSet] characterIsMember:[templateString characterAtIndex:nonwsLoc]])
                    end = nonwsLoc + 1;
            }
        } else
            return NSMakeRange(NSNotFound, 0);
    } else
        return NSMakeRange(NSNotFound, 0);
    return NSMakeRange(start, end - start);
}

static inline NSString *itemTemplateSubstring(NSString *templateString){
    NSRange range = itemTemplateRange(templateString);
    if (range.location == NSNotFound)
        return nil;
    return [templateString substringWithRange:range];
}

static inline NSAttributedString *itemTemplateAttributedSubstring(NSAttributedString *templateAttributedString){
    NSRange range = itemTemplateRange([templateAttributedString string]);
    if (range.location == NSNotFound)
        return nil;
    return [templateAttributedString attributedSubstringFromRange:range];
}

@interface BDSKTemplate ()
+ (void)addDefaultPreviewTemplateIfNeeded;
@end

@implementation BDSKTemplate

@dynamic templateFormat, templateFormatNoUI, fileExtension, documentType, mainPageString, scriptPath, mainPageTemplateURL, hasMainPageTemplateURL, defaultItemTemplateURL, accessoryFileURLs, scriptURL, representedFileURL, representedFileURLNoUI;

static NSArray *exportTemplateTree = nil;
static NSArray *serviceTemplateTree = nil;

+ (void)initialize {
    BDSKINITIALIZE;
    
    NSFileManager *fm = [NSFileManager defaultManager];
    NSURL *defaultPreviewURL = [[[fm applicationSupportDirectoryURL] URLByAppendingPathComponent:@"Templates" isDirectory:YES] URLByAppendingPathComponent:@"rtfPreviewTemplate.rtf" isDirectory:NO];
    BOOL hadPreviewTemplate = [defaultPreviewURL checkResourceIsReachableAndReturnError:NULL];
    
    [fm copyFileFromSharedSupportToApplicationSupport:@"Templates" overwrite:NO];
    
    if (hadPreviewTemplate == NO && [defaultPreviewURL checkResourceIsReachableAndReturnError:NULL])
        [self addDefaultPreviewTemplateIfNeeded];
}

+ (NSString *)localizedAccessoryString {
    static NSString *localizedAccessoryString = nil;
    if (localizedAccessoryString == nil)
        localizedAccessoryString = [NSLocalizedString(@"Accessory File", @"additional file used with export template") copy];
    return localizedAccessoryString;
}

+ (NSString *)localizedMainPageString {
    static NSString *localizedMainPageString = nil;
    if (localizedMainPageString == nil)
        localizedMainPageString = [NSLocalizedString(@"Main Page", @"template file used for the main page") copy];
    return localizedMainPageString;
}

+ (NSString *)localizedDefaultItemString {
    static NSString *localizedDefaultItemString = nil;
    if (localizedDefaultItemString == nil)
        localizedDefaultItemString = [NSLocalizedString(@"Default Item", @"template file used for a generic pub type") copy];
    return localizedDefaultItemString;
}

+ (NSString *)localizedScriptString {
    static NSString *localizedScriptString = nil;
    if (localizedScriptString == nil)
        localizedScriptString = [NSLocalizedString(@"Postprocess Script", @"script for postprocessing template") copy];
    return localizedScriptString;
}

+ (NSString *)localizedRoleString:(NSString *)string {
    if ([string isEqualToString:BDSKTemplateRoleAccessory])
        string = [self localizedAccessoryString];
    else if ([string isEqualToString:BDSKTemplateRoleMainPage])
        string = [self localizedMainPageString];
    else if ([string isEqualToString:BDSKTemplateRoleDefaultItem])
        string = [self localizedDefaultItemString];
    else if ([string isEqualToString:BDSKTemplateRoleScript])
        string = [self localizedScriptString];
    return string;
}

+ (NSString *)unlocalizedRoleString:(NSString *)string {
    if ([string isEqualToString:[self localizedAccessoryString]])
        string = BDSKTemplateRoleAccessory;
    else if ([string isEqualToString:[self localizedMainPageString]])
        string = BDSKTemplateRoleMainPage;
    else if ([string isEqualToString:[self localizedDefaultItemString]])
        string = BDSKTemplateRoleDefaultItem;
    else if ([string isEqualToString:[self localizedScriptString]])
        string = BDSKTemplateRoleScript;
    return string;
}

#pragma mark Class methods

+ (NSArray *)defaultExportTemplates
{
    NSMutableArray *itemNodes = [[NSMutableArray alloc] initWithCapacity:4];
    NSURL *appSupportURL = [[NSFileManager defaultManager] applicationSupportDirectoryURL];
    NSURL *templatesURL = [appSupportURL URLByAppendingPathComponent:@"Templates" isDirectory:YES];
    BDSKTemplate *template = nil;
    NSURL *fileURL = nil;
    
    // RTF template
    fileURL = [templatesURL URLByAppendingPathComponent:@"rtfExportTemplate.rtf" isDirectory:NO];
    template = [BDSKTemplate templateWithName:NSLocalizedString(@"Default RTF template", @"template name") mainPageURL:fileURL];
    [itemNodes addObject:template];
    
    // RTFD template
    fileURL = [templatesURL URLByAppendingPathComponent:@"rtfdExportTemplate.rtfd" isDirectory:NO];
    template = [BDSKTemplate templateWithName:NSLocalizedString(@"Default RTFD template", @"template name") mainPageURL:fileURL];
    [itemNodes addObject:template];
        
    // HTML template
    fileURL = [templatesURL URLByAppendingPathComponent:@"htmlExportTemplate.html" isDirectory:NO];
    template = [BDSKTemplate templateWithName:NSLocalizedString(@"Default HTML template", @"template name") mainPageURL:fileURL];
    // a user could potentially have templates for multiple BibTeX types; we could add all of those, as well
    fileURL = [templatesURL URLByAppendingPathComponent:@"htmlItemExportTemplate.html" isDirectory:NO];
    [template addChildWithURL:fileURL role:BDSKTemplateRoleDefaultItem];
    fileURL = [templatesURL URLByAppendingPathComponent:@"htmlExportStyleSheet.css" isDirectory:NO];
    [template addChildWithURL:fileURL role:BDSKTemplateRoleAccessory];
    [itemNodes addObject:template];
    
    // RSS template
    fileURL = [templatesURL URLByAppendingPathComponent:@"rssExportTemplate.rss" isDirectory:NO];
    template = [BDSKTemplate templateWithName:NSLocalizedString(@"Default RSS template", @"template name") mainPageURL:fileURL];
    [itemNodes addObject:template];
        
    // Doc template
    fileURL = [templatesURL URLByAppendingPathComponent:@"docExportTemplate.doc" isDirectory:NO];
    template = [BDSKTemplate templateWithName:NSLocalizedString(@"Default Doc template", @"template name") mainPageURL:fileURL];
    [itemNodes addObject:template];
            
    // Preview template
    fileURL = [templatesURL URLByAppendingPathComponent:@"rtfPreviewTemplate.rtf" isDirectory:NO];
    template = [BDSKTemplate templateWithName:NSLocalizedString(@"Default preview template", @"template name") mainPageURL:fileURL];
    [itemNodes addObject:template];
    
    return itemNodes;
}

+ (NSArray *)defaultServiceTemplates
{
    NSMutableArray *itemNodes = [[NSMutableArray alloc] initWithCapacity:2];
    NSURL *appSupportURL = [[NSFileManager defaultManager] applicationSupportDirectoryURL];
    NSURL *templatesURL = [appSupportURL URLByAppendingPathComponent:@"Templates" isDirectory:YES];
    BDSKTemplate *template = nil;
    NSURL *fileURL = nil;
    
    // Citation template
    fileURL = [templatesURL URLByAppendingPathComponent:@"citeServiceTemplate.txt" isDirectory:NO];
    template = [BDSKTemplate templateWithName:NSLocalizedString(@"Citation Service template", @"template name") mainPageURL:fileURL];
    [itemNodes addObject:template];
    
    // Text template
    fileURL = [templatesURL URLByAppendingPathComponent:@"textServiceTemplate.txt" isDirectory:NO];
    template = [BDSKTemplate templateWithName:NSLocalizedString(@"Text Service template", @"template name") mainPageURL:fileURL];
    [itemNodes addObject:template];
    
    // RTF template
    fileURL = [templatesURL URLByAppendingPathComponent:@"rtfServiceTemplate.rtf" isDirectory:NO];
    template = [BDSKTemplate templateWithName:NSLocalizedString(@"RTF Service template", @"template name") mainPageURL:fileURL];
    [template setValue:NSLocalizedString(@"RTF Service template", @"template name") forKey:BDSKTemplateNameKey];
    fileURL = [templatesURL URLByAppendingPathComponent:@"rtfServiceTemplate default item.rtf" isDirectory:NO];
    [template addChildWithURL:fileURL role:BDSKTemplateRoleDefaultItem];
    fileURL = [templatesURL URLByAppendingPathComponent:@"rtfServiceTemplate book.rtf" isDirectory:NO];
    [template addChildWithURL:fileURL role:BDSKBookString];
    [itemNodes addObject:template];
            
    return itemNodes;
}

+ (NSArray *)exportTemplates{
    if (exportTemplateTree == nil) {
        NSArray *templates = nil;
        NSData *prefData = [[NSUserDefaults standardUserDefaults] objectForKey:BDSKExportTemplateTreeKey];
        if ([prefData length])
            templates = [NSKeyedUnarchiver unarchivedObjectOfClasses:[NSSet setWithObjects:[NSArray class], [BDSKTreeNode class], nil] fromData:prefData error:NULL];
        if ([templates count] == 0)
            templates = [BDSKTemplate defaultExportTemplates];
        exportTemplateTree = [templates copy];
    }
    return exportTemplateTree;
}

+ (void)setExportTemplates:(NSArray *)tree {
    if (tree == nil) {
        exportTemplateTree = nil;
        [[NSNotificationCenter defaultCenter] postNotificationName:BDSKExportTemplatesChangedNotification object:self];
    } else {
        NSData *data = [NSKeyedArchiver archivedDataWithRootObject:tree requiringSecureCoding:YES error:NULL];
        if (nil == data) {
            NSLog(@"Unable to archive %@", tree);
        } else {
            exportTemplateTree = nil;
            [[NSUserDefaults standardUserDefaults] setObject:data forKey:BDSKExportTemplateTreeKey];
            [[NSNotificationCenter defaultCenter] postNotificationName:BDSKExportTemplatesChangedNotification object:self];
        }
    }
}

+ (NSArray *)serviceTemplates{
    if (serviceTemplateTree == nil) {
        NSArray *templates = nil;
        NSData *prefData = [[NSUserDefaults standardUserDefaults] objectForKey:BDSKServiceTemplateTreeKey];
        if ([prefData length])
            templates = [NSKeyedUnarchiver unarchivedObjectOfClasses:[NSSet setWithObjects:[NSArray class], [BDSKTreeNode class], nil] fromData:prefData error:NULL];
        if ([templates count] == 0)
            templates = [BDSKTemplate defaultServiceTemplates];
        serviceTemplateTree = [templates copy];
    }
    return serviceTemplateTree;
}

+ (void)setServiceTemplates:(NSArray *)tree {
    if (tree == nil) {
        serviceTemplateTree = nil;
    } else {
        NSData *data = [NSKeyedArchiver archivedDataWithRootObject:tree requiringSecureCoding:YES error:NULL];
        if (nil == data) {
            NSLog(@"Unable to archive %@", tree);
        } else {
            serviceTemplateTree = nil;
            [[NSUserDefaults standardUserDefaults] setObject:data forKey:BDSKServiceTemplateTreeKey];
        }
    }
}

+ (NSURL *)defaultPreviewTemplateURL
{
    return [[[[NSFileManager defaultManager] applicationSupportDirectoryURL] URLByAppendingPathComponent:@"Templates" isDirectory:YES] URLByAppendingPathComponent:@"rtfPreviewTemplate.rtf" isDirectory:NO];
}

+ (void)addDefaultPreviewTemplateIfNeeded
{
    NSData *prefData = [[NSUserDefaults standardUserDefaults] objectForKey:BDSKExportTemplateTreeKey];
    if ([prefData length] == 0)
        return;
    
    NSArray *templates = [NSKeyedUnarchiver unarchivedObjectOfClasses:[NSSet setWithObjects:[NSArray class], [BDSKTreeNode class], nil] fromData:prefData error:NULL];
    NSString *defaultName = [self defaultPreviewTemplateName];
    NSSet *defaultNames = [NSSet setWithObjects:NSLocalizedString(@"Default RTF template", @"template name"), NSLocalizedString(@"Default RTFD template", @"template name"), NSLocalizedString(@"Default HTML template", @"template name"), NSLocalizedString(@"Default RSS template", @"template name"), NSLocalizedString(@"Default Doc template", @"template name"), nil];
    __block NSUInteger idx = 0;
    
    [templates enumerateObjectsUsingBlock:^(BDSKTemplate *template, NSUInteger i, BOOL *stop){
        NSString *name = [template valueForKey:BDSKTemplateNameKey];
        if ([name isEqualToString:defaultName]) {
            idx = NSNotFound;
            *stop = YES;
        } else if ([defaultNames containsObject:name]) {
            idx = i + 1;
        }
    }];
    
    if (idx == NSNotFound)
        return;
    
    NSMutableArray *mutableTemplates = [templates mutableCopy];
    [mutableTemplates insertObject:[BDSKTemplate templateWithName:defaultName mainPageURL:[self defaultPreviewTemplateURL]] atIndex:idx];
    [self setExportTemplates:mutableTemplates];
}

+ (NSString *)defaultPreviewTemplateName
{
    return NSLocalizedString(@"Default preview template", @"template name");
}

+ (NSArray *)allStyleNames;
{
    NSMutableArray *names = [NSMutableArray array];
    NSString *name;
    for (id aNode in [self exportTemplates]) {
        if ([aNode isLeaf] == NO && [aNode hasMainPageTemplateURL]) {
            name = [aNode valueForKey:BDSKTemplateNameKey];
            if(name != nil)
                [names addObject:name];
        }
    }
    return names;
}

+ (NSArray *)allStyleNamesForFormat:(BDSKTemplateFormat)format;
{
    NSMutableArray *names = [NSMutableArray array];
    NSString *name;
    for (id aNode in [self exportTemplates]) {
        if ([aNode isLeaf] == NO && [aNode hasMainPageTemplateURL]) {
            name = [aNode valueForKey:BDSKTemplateNameKey];
            if (name != nil && ([aNode templateFormatNoUI] & format))
                [names addObject:name];
        }
    }
    return names;
}

+ (NSString *)defaultStyleNameForFileType:(NSString *)fileType;
{
    NSString *name;
    for (id aNode in [self exportTemplates]) {
        if ([aNode isLeaf] == NO && [aNode hasMainPageTemplateURL]) {
            name = [aNode valueForKey:BDSKTemplateNameKey];
            if (name != nil && [fileType isCaseInsensitiveEqual:[aNode valueForKey:BDSKTemplateRoleKey]])
                return name;
        }
    }
    return nil;
}

// accesses the node array in prefs
+ (BDSKTemplate *)templateForStyle:(NSString *)styleName;
{
    for (id aNode in [self exportTemplates]) {
        if (NO == [aNode isLeaf] && [[aNode valueForKey:BDSKTemplateNameKey] isEqualToString:styleName])
            return aNode;
    }
    return nil;
}

+ (BDSKTemplate *)templateForCiteService;
{
    return [[self serviceTemplates] objectAtIndex:0];
}

+ (BDSKTemplate *)templateForTextService;
{
    return [[self serviceTemplates] objectAtIndex:1];
}

+ (BDSKTemplate *)templateForRTFService;
{
    return [[self serviceTemplates] lastObject];
}

+ (BDSKTemplate *)templateWithName:(NSString *)name mainPageURL:(NSURL *)fileURL;
{
    BDSKTemplate *template = [[BDSKTemplate alloc] init];
    [template setValue:name forKey:BDSKTemplateNameKey];
    [template setValue:[[fileURL pathExtension] lowercaseString] forKey:BDSKTemplateRoleKey];
    [template addChildWithURL:fileURL role:BDSKTemplateRoleMainPage];
    return template;
}

+ (BDSKTemplate *)templateWithString:(NSString *)string fileType:(NSString *)fileType;
{
    BDSKTemplate *template = [[BDSKTemplate alloc] init];
    [template setValue:fileType forKey:BDSKTemplateRoleKey];
    [template setValue:string forKey:BDSKTemplateStringKey];
    return template;
}

+ (BDSKTemplate *)templateWithAttributedString:(NSAttributedString *)attributedString fileType:(NSString *)fileType;
{
    BDSKTemplate *template = [[BDSKTemplate alloc] init];
    [template setValue:fileType forKey:BDSKTemplateRoleKey];
    [template setValue:attributedString forKey:BDSKTemplateAttributedStringKey];
    return template;
}

#pragma mark Instance methods

- (BDSKTemplateFormat)templateFormat;
{
    BDSKASSERT([self parent] == nil);
    NSString *extension = [[self valueForKey:BDSKTemplateRoleKey] lowercaseString];
    BDSKTemplateFormat format = BDSKTemplateFormatUnknown;
    NSURL *url = nil;
    NSString *string = nil;
    NSAttributedString *attrString = nil;
    BOOL isValid = (url = [self mainPageTemplateURL]) || (string = [self mainPageString]) || (attrString = [self mainPageAttributedStringWithDocumentAttributes:NULL]);
    
    if (extension == nil || isValid == NO) {
        format = BDSKTemplateFormatUnknown;
    } else if ([extension isEqualToString:@"rtf"]) {
        format = BDSKTemplateFormatRTF;
    } else if ([extension isEqualToString:@"rtfd"]) {
        format = BDSKTemplateFormatRTFD;
    } else if ([extension isEqualToString:@"doc"]) {
        format = BDSKTemplateFormatDoc;
    } else if ([extension isEqualToString:@"docx"]) {
        format = BDSKTemplateFormatDoc;
    } else if ([extension isEqualToString:@"odt"]) {
        format = BDSKTemplateFormatOdt;
    } else if ([extension isEqualToString:@"webarchive"]) {
        format = BDSKTemplateFormatWebArchive;
    } else if ([extension isEqualToString:@"html"] || [extension isEqualToString:@"htm"]) {
        NSString *htmlString = url == nil ? string : [[NSString alloc] initWithData:[NSData dataWithContentsOfURL:url] encoding:NSUTF8StringEncoding];
        if (attrString)
            format = BDSKTemplateFormatRichHTML;
        else if (htmlString == nil)
            format = BDSKTemplateFormatUnknown;
        else if ([htmlString rangeOfString:@"<$"].location == NSNotFound && [htmlString rangeOfString:@"&lt;$"].location != NSNotFound)
            format = BDSKTemplateFormatRichHTML;
        else
            format = BDSKTemplateFormatPlainHTML;
    } else {
        format = BDSKTemplateFormatText;
    }
    return format;
}

- (BDSKTemplateFormat)templateFormatNoUI;
{
    BDSKASSERT([self parent] == nil);
    NSString *extension = [[self valueForKey:BDSKTemplateRoleKey] lowercaseString];
    BDSKTemplateFormat format = BDSKTemplateFormatUnknown;
    BOOL isValid = [self hasMainPageTemplateURL] || [self valueForKey:BDSKTemplateStringKey] || [self valueForKey:BDSKTemplateAttributedStringKey];
    
    if (extension == nil || isValid == NO) {
        format = BDSKTemplateFormatUnknown;
    } else if ([extension isEqualToString:@"rtf"]) {
        format = BDSKTemplateFormatRTF;
    } else if ([extension isEqualToString:@"rtfd"]) {
        format = BDSKTemplateFormatRTFD;
    } else if ([extension isEqualToString:@"doc"]) {
        format = BDSKTemplateFormatDoc;
    } else if ([extension isEqualToString:@"docx"]) {
        format = BDSKTemplateFormatDoc;
    } else if ([extension isEqualToString:@"odt"]) {
        format = BDSKTemplateFormatOdt;
    } else if ([extension isEqualToString:@"webarchive"]) {
        format = BDSKTemplateFormatWebArchive;
    } else if ([extension isEqualToString:@"html"] || [extension isEqualToString:@"htm"]) {
        if ([self valueForKey:BDSKTemplateStringKey]) {
            format = BDSKTemplateFormatPlainHTML;
        } else if ([self valueForKey:BDSKTemplateAttributedStringKey]) {
            format = BDSKTemplateFormatRichHTML;
        } else {
            NSURL *url = [[self childForRole:BDSKTemplateRoleMainPage] representedFileURLNoUI];
            NSString *htmlString = url ? [[NSString alloc] initWithData:[NSData dataWithContentsOfURL:url] encoding:NSUTF8StringEncoding] : nil;
            // should we return Unknown when we don't get a URL? It may be on an unmounted disk
            if ([htmlString rangeOfString:@"<$"].location == NSNotFound && [htmlString rangeOfString:@"&lt;$"].location != NSNotFound)
                format = BDSKTemplateFormatRichHTML;
            else
                format = BDSKTemplateFormatPlainHTML;
        }
    } else {
        format = BDSKTemplateFormatText;
    }
    return format;
}

- (NSAttributedStringDocumentType)documentType {
    NSAttributedStringDocumentType docType = nil;
    BDSKTemplateFormat templateFormat = [self templateFormat];
    if(templateFormat == BDSKTemplateFormatRichHTML)
        docType = NSHTMLTextDocumentType;
    if(templateFormat == BDSKTemplateFormatRTF)
        docType = NSRTFTextDocumentType;
    else if(templateFormat == BDSKTemplateFormatRTFD)
        docType = NSRTFDTextDocumentType;
    else if(templateFormat == BDSKTemplateFormatDoc)
        docType = NSDocFormatTextDocumentType;
    else if(templateFormat == BDSKTemplateFormatDocx)
        docType = NSOfficeOpenXMLTextDocumentType;
    else if(templateFormat == BDSKTemplateFormatOdt)
        docType = NSOpenDocumentTextDocumentType;
    else if(templateFormat == BDSKTemplateFormatWebArchive)
        docType = NSWebArchiveTextDocumentType;
    else if(templateFormat & BDSKTemplateFormatPlainText)
        docType = NSPlainTextDocumentType;
    return docType;
}

- (NSString *)fileExtension;
{
    BDSKASSERT([self parent] == nil);
    return [self valueForKey:BDSKTemplateRoleKey];
}

- (NSString *)mainPageString;
{
    BDSKASSERT([self parent] == nil);
    NSURL *mainPageURL = [self mainPageTemplateURL];
    if (mainPageURL) {
        return [NSString stringWithContentsOfURL:[self mainPageTemplateURL] encoding:NSUTF8StringEncoding error:NULL];
    } else {
        return [self valueForKey:BDSKTemplateStringKey];
    }
}

- (NSAttributedString *)mainPageAttributedStringWithDocumentAttributes:(NSDictionary **)docAttributes;
{
    BDSKASSERT([self parent] == nil);
    NSURL *mainPageURL = [self mainPageTemplateURL];
    if (mainPageURL) {
        return [[NSAttributedString alloc] initWithURL:[self mainPageTemplateURL] options:@{} documentAttributes:docAttributes error:NULL];
    } else {
        if (docAttributes) *docAttributes = nil;        
        return [self valueForKey:BDSKTemplateAttributedStringKey];
    }
}

- (NSString *)stringForType:(NSString *)type;
{
    BDSKASSERT([self parent] == nil);
    NSURL *theURL = nil;
    if(nil != type)
        theURL = [self templateURLForType:type];
    // return default template string if no type or no type-specific template
    if(nil == theURL)
        theURL = [self defaultItemTemplateURL];
    if(nil != theURL)
        return [NSString stringWithContentsOfURL:theURL encoding:NSUTF8StringEncoding error:NULL];
    // get the item template from the main page template
    return itemTemplateSubstring([self mainPageString]);
}

- (NSAttributedString *)attributedStringForType:(NSString *)type;
{
    BDSKASSERT([self parent] == nil);
    NSURL *theURL = nil;
    if(nil != type)
        theURL = [self templateURLForType:type];
    // return default template string if no type or no type-specific template
    if(nil == theURL)
        theURL = [self defaultItemTemplateURL];
    if(nil != theURL)
        return [[NSAttributedString alloc] initWithURL:theURL options:@{} documentAttributes:NULL error:NULL];
    // get the item template from the main page template
    return itemTemplateAttributedSubstring([self mainPageAttributedStringWithDocumentAttributes:NULL]);
}

- (NSString *)scriptPath;
{
    BDSKASSERT([self parent] == nil);
    return [[self scriptURL] path];
}

- (NSURL *)mainPageTemplateURL;
{
    BDSKASSERT([self parent] == nil);
    return [self templateURLForType:BDSKTemplateRoleMainPage];
}

- (BOOL)hasMainPageTemplateURL {
    // we don't try to resolve here, because that may try to mount external disks
    // but we could try to resolve without UI, but then we will miss templates we might use
    BDSKTemplate *mainPage = [self childForRole:BDSKTemplateRoleMainPage];
    return [mainPage valueForKey:BDSKTemplateAliasKey] || [mainPage valueForKey:BDSKTemplateBookmarkKey];
}

- (NSURL *)defaultItemTemplateURL;
{
    BDSKASSERT([self parent] == nil);
    return [self templateURLForType:BDSKTemplateRoleDefaultItem];
}

- (NSURL *)templateURLForType:(NSString *)pubType;
{
    BDSKASSERT([self parent] == nil);
    NSParameterAssert(nil != pubType);
    return [[self childForRole:pubType] representedFileURL];
}

- (NSArray *)accessoryFileURLs;
{
    BDSKASSERT([self parent] == nil);
    NSMutableArray *fileURLs = [NSMutableArray array];
    NSURL *fileURL;
    for (BDSKTemplate *aChild in [self children]) {
        if ([[aChild valueForKey:BDSKTemplateRoleKey] isEqualToString:BDSKTemplateRoleAccessory]) {
            fileURL = [aChild representedFileURL];
            if (fileURL)
                [fileURLs addObject:fileURL];
        }
    }
    return fileURLs;
}

- (NSURL *)scriptURL;
{
    BDSKASSERT([self parent] == nil);
    return [[self childForRole:BDSKTemplateRoleScript] representedFileURL];
}

- (BOOL)addChildWithURL:(NSURL *)fileURL role:(NSString *)role;
{
    BOOL retVal;
    retVal = [fileURL checkResourceIsReachableAndReturnError:NULL];
    BDSKTemplate *newChild = [[BDSKTemplate alloc] init];
    
    [newChild setValue:fileURL forKey:BDSKTemplateFileURLKey];
    [newChild setValue:role forKey:BDSKTemplateRoleKey];
    [self insertObject:newChild inChildrenAtIndex:[self countOfChildren]];
    if([newChild representedFileURL] == nil)
        retVal = NO;
    return retVal;
}

- (id)childForRole:(NSString *)role;
{
    BDSKASSERT([self parent] == nil);
    NSParameterAssert(nil != role);
    
    // assume roles are unique by grabbing the first one; this works for any case except the accessory files
    for (id aNode in [self children]) {
        if ([[aNode valueForKey:BDSKTemplateRoleKey] isEqualToString:role])
            return aNode;
    }
    return nil;
}

- (void)setRepresentedFileURL:(NSURL *)aURL;
{
    BDSKASSERT([self isLeaf]);
    NSData *data = [aURL bookmarkDataWithOptions:0 includingResourceValuesForKeys:nil relativeToURL:nil error:NULL];

    if (data) {
        NSString *name = [aURL lastPathComponent];
        
        [self setValue:data forKey:BDSKTemplateBookmarkKey];
        [self setValue:nil forKey:BDSKTemplateAliasKey];
        
        [self setValue:[[aURL path] stringByAbbreviatingWithTildeInPath] forKey:BDSKTemplateFilePathKey];
        
        [self setValue:name forKey:BDSKTemplateNameKey];
        
        if ([[self valueForKey:BDSKTemplateRoleKey] isEqualToString:BDSKTemplateRoleMainPage]) {
            if ([[self parent] valueForKey:BDSKTemplateRoleKey] == nil) {
                NSString *extension = [aURL pathExtension];
                if ([NSString isEmptyString:extension] == NO) 
                    [[self parent] setValue:extension forKey:BDSKTemplateRoleKey];
            }
            if ([[self parent] valueForKey:BDSKTemplateNameKey] == nil) {
                name = [name stringByDeletingPathExtension];
                if ([NSString isEmptyString:name] == NO) 
                    [[self parent] setValue:name forKey:BDSKTemplateNameKey];
            }
        }
    }
}

- (NSURL *)representedFileURL;
{
    BDSKASSERT([self isLeaf]);
    NSData *aliasData = [self valueForKey:BDSKTemplateAliasKey];
    NSData *bmData = [self valueForKey:BDSKTemplateBookmarkKey];
    NSURL *theURL = [NSURL fileURLWithAliasData:aliasData bookmarkData:bmData];
    BOOL wantsReset = NO;
    if (theURL == nil) {
        NSString *path = [[self valueForKey:BDSKTemplateFilePathKey] stringByExpandingTildeInPath];
        if (path && [[NSFileManager defaultManager] fileExistsAtPath:path]) {
            theURL = [NSURL fileURLWithPath:path isDirectory:NO];
            wantsReset = YES;
        }
    } else if (aliasData) {
        wantsReset = YES;
    }
    if (wantsReset) {
        bmData = [theURL bookmarkDataWithOptions:0 includingResourceValuesForKeys:nil relativeToURL:nil error:NULL];
        if (aliasData) {
            [self setValue:bmData forKey:BDSKTemplateBookmarkKey];
            [self setValue:nil forKey:BDSKTemplateAliasKey];
        }
    }
    return theURL;
}

- (NSURL *)representedFileURLNoUI;
{
    BDSKASSERT([self isLeaf]);
    NSData *aliasData = [self valueForKey:BDSKTemplateAliasKey];
    NSData *bmData = [self valueForKey:BDSKTemplateBookmarkKey];
    NSURL *theURL = [NSURL fileURLNoUIWithAliasData:aliasData bookmarkData:bmData];
    BOOL wantsReset = NO;
    if (theURL == nil) {
        NSString *path = [[self valueForKey:BDSKTemplateFilePathKey] stringByExpandingTildeInPath];
        if (path && [[NSFileManager defaultManager] fileExistsAtPath:path]) {
            theURL = [NSURL fileURLWithPath:path isDirectory:NO];
            wantsReset = YES;
        }
    } else if (aliasData) {
        wantsReset = YES;
    }
    if (wantsReset) {
        bmData = [theURL bookmarkDataWithOptions:0 includingResourceValuesForKeys:nil relativeToURL:nil error:NULL];
        if (bmData) {
            [self setValue:bmData forKey:BDSKTemplateBookmarkKey];
            [self setValue:nil forKey:BDSKTemplateAliasKey];
        }
    }
    return theURL;
}

@end
