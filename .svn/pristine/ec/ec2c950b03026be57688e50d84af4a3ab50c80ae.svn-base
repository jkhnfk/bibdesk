//
//  NSDate_BDSKExtensions.m
//  Bibdesk
//
//  Created by Adam Maxwell on 07/29/05.
/*
 This software is Copyright (c) 2005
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

#import "NSDate_BDSKExtensions.h"
#import "BDSKStringConstants.h"
#import "NSCharacterSet_BDSKExtensions.h"
#import "BDSKComplexString.h"
#import "BDSKStringNode.h"
#import "NSString_BDSKExtensions.h"


@implementation NSDate (BDSKExtensions)

static NSCalendar *gregorianCalendar() {
    static NSCalendar *gregorianCalendar = nil;
    if (gregorianCalendar == nil) {
        gregorianCalendar = [[NSCalendar alloc] initWithCalendarIdentifier:NSCalendarIdentifierGregorian];
        [gregorianCalendar setLocale:[NSLocale localeWithLocaleIdentifier:@"en_US_POSIX"]];
    }
    return gregorianCalendar;
}

static NSCalendar *localGregorianCalendar() {
    static NSCalendar *gregorianCalendar = nil;
    if (gregorianCalendar == nil) {
        gregorianCalendar = [[NSCalendar alloc] initWithCalendarIdentifier:NSCalendarIdentifierGregorian];
        [gregorianCalendar setLocale:[NSLocale currentLocale]];
    }
    return gregorianCalendar;
}

+ (NSInteger)yearFromString:(NSString *)yearString {
    if ([NSString isEmptyString:yearString])
        return 0;
    if ([yearString isComplex])
        yearString = [(BDSKStringNode *)[[yearString nodes] objectAtIndex:0] value];
    NSInteger year = [yearString integerValue];
    if ([yearString length] == 2)
        year += year < 50 ? 2000 : 1900;
    return year;
}

+ (NSInteger)monthFromString:(NSString *)monthString {
    if([monthString isComplex]) {
        BDSKStringNode *node = nil;
        NSArray *nodes = [monthString nodes];
        for (node in nodes) {
            if ([node type] == BDSKStringNodeMacro) {
                monthString = [node value];
                break;
            }
        }
        if (node == nil)
            monthString = [(BDSKStringNode *)[nodes objectAtIndex:0] value];
    } else if ([NSString isEmptyString:monthString]) {
        return NO;
    } else {
        NSRange r = [monthString rangeOfCharacterFromSet:[NSCharacterSet letterCharacterSet]];
        NSUInteger start = 0, end = [monthString length];
        if (r.location != NSNotFound) {
            start = r.location;
            r = [monthString rangeOfCharacterFromSet:[NSCharacterSet nonLetterCharacterSet] options:0 range:NSMakeRange(start, end - start)];
            if (r.location != NSNotFound)
                end = r.location;
        } else {
            r = [monthString rangeOfCharacterFromSet:[NSCharacterSet decimalDigitCharacterSet]];
            if (r.location != NSNotFound) {
                start = r.location;
                r = [monthString rangeOfCharacterFromSet:[NSCharacterSet nonDecimalDigitCharacterSet] options:0 range:NSMakeRange(start, end - start)];
                if (r.location != NSNotFound) {
                    end = r.location;
                    if (end > start + 2) {
                        r = [monthString rangeOfCharacterFromSet:[NSCharacterSet decimalDigitCharacterSet] options:0 range:NSMakeRange(end, [monthString length] - end)];
                        if (r.location != NSNotFound) {
                            start = r.location;
                            end = [monthString length];
                            r = [monthString rangeOfCharacterFromSet:[NSCharacterSet nonDecimalDigitCharacterSet] options:0 range:NSMakeRange(start, end - start)];
                            if (r.location != NSNotFound)
                                end = r.location;
                       }
                    }
                }
            }
        }
        if (start > 0 || end < [monthString length])
            monthString = [monthString substringWithRange:NSMakeRange(start, end - start)];
    }
    NSInteger month = 0;
    if ([monthString length] == 0) {
        return 0;
    } else if ([monthString length] < 3 && [[NSCharacterSet decimalDigitCharacterSet] characterIsMember:[monthString characterAtIndex:0]]) {
        month = [monthString integerValue];
        if (month > 12)
            month = 0;
    } else {
        monthString = [monthString lowercaseString];
        NSUInteger i = [[[gregorianCalendar() shortMonthSymbols] valueForKey:@"lowercaseString"] indexOfObject:monthString];
        if (i == NSNotFound) {
            i = [[[gregorianCalendar() monthSymbols] valueForKey:@"lowercaseString"] indexOfObject:monthString];
            if (i == NSNotFound && [[[NSLocale currentLocale] localeIdentifier] hasPrefix:@"en"] == NO) {
                i = [[[localGregorianCalendar() shortMonthSymbols] valueForKey:@"lowercaseString"] indexOfObject:monthString];
                if (i == NSNotFound)
                    i = [[[localGregorianCalendar() monthSymbols] valueForKey:@"lowercaseString"] indexOfObject:monthString];
            }
        }
        if (i != NSNotFound)
            month = i + 1;
    }
    return month;
}

+ (NSDate *)dateWithMonth:(NSInteger)month year:(NSInteger)year {
    NSDateComponents *components = [[NSDateComponents alloc] init];
    [components setYear:year];
    [components setMonth:month ?: 1];
    [components setDay:15];
    [components setHour:12];
    [components setMinute:0];
    [components setSecond:0];
    return [gregorianCalendar() dateFromComponents:components];
}

+ (NSString *)formattedDateForMonth:(NSInteger)month year:(NSInteger)year {
    if (month > 0 && month <= 12)
        return [NSString stringWithFormat:@"%@ %ld", [[localGregorianCalendar() shortMonthSymbols] objectAtIndex:month - 1], (long)year];
    return [NSString stringWithFormat:@"%ld", (long)year];
}

static inline NSString *fixedStandardDescription(NSString *string) {
    NSRange range = [string rangeOfString:@" AM " options:NSCaseInsensitiveSearch | NSBackwardsSearch];
    BOOL isPM = NO;
    if (range.location == NSNotFound) {
        range = [string rangeOfString:@" PM " options:NSCaseInsensitiveSearch | NSBackwardsSearch];
        if (range.location == NSNotFound)
            return nil;
        isPM = YES;
    }
    NSUInteger s = [string rangeOfString:@" " options:NSBackwardsSearch range:NSMakeRange(0, range.location)].location;
    if (s == NSNotFound)
        return nil;
    ++s;
    NSUInteger e = [string rangeOfString:@":" options:0 range:NSMakeRange(s, range.location - s)].location;
    if (e == NSNotFound || e > s + 2 || e == s)
        return nil;
    NSMutableString *mutString = [string mutableCopy];
    --range.length;
    [mutString deleteCharactersInRange:range];
    range = NSMakeRange(s, e - s);
    NSInteger h = [[string substringWithRange:range] integerValue];
    if (range.length == 1 || (h == 12) != isPM)
        [mutString replaceCharactersInRange:range withString:[NSString stringWithFormat:@"%.2ld", (h % 12) + isPM * 12]];
    return [mutString copy];
}

static NSDate *dateWithLocalStandardDescription(NSString *string) {
    static NSDateFormatter *formatter = nil;
    if (formatter == nil) {
        formatter = [[NSDateFormatter alloc] init];
        [formatter setFormatterBehavior:NSDateFormatterBehavior10_4];
        [formatter setDateFormat:@"yyyy-MM-dd HH:mm:ss ZZZ"];
        [formatter setCalendar:gregorianCalendar()];
        [formatter setLenient:YES];
    }
    return [formatter dateFromString:string];
}

+ (NSDate *)dateWithStandardDescription:(NSString *)string fixed:(NSString **)fixedString {
    static NSDateFormatter *formatter = nil;
    if (formatter == nil) {
        formatter = [[NSDateFormatter alloc] init];
        [formatter setFormatterBehavior:NSDateFormatterBehavior10_4];
        [formatter setLocale:[NSLocale localeWithLocaleIdentifier:@"en_US_POSIX"]];
        [formatter setDateFormat:@"yyyy-MM-dd HH:mm:ss ZZZ"];
        [formatter setCalendar:gregorianCalendar()];
        [formatter setLenient:YES];
    }
    NSDate *date = [formatter dateFromString:string];
    if (date == nil && [string length] > 20) {
        // try a formatter with the current locale, which may use AM/PM times
        // as we have wrongly used this for a long time
        date = dateWithLocalStandardDescription(string);
        if (date == nil) {
            // try to fix the times ourselves, in case this was written on a system with a  different locale
            if ((string = fixedStandardDescription(string)) &&
                (date = [formatter dateFromString:string]) &&
                fixedString)
                *fixedString = string;
        } else if (fixedString) {
            *fixedString = [date standardDescription];
        }
    }
    return date;
}

+ (NSDate *)dateWithStandardDescription:(NSString *)string {
    return [self dateWithStandardDescription:string fixed:NULL];
}

- (NSString *)dateDescription{
    // Saturday, March 24, 2001 (full date format)
    static NSDateFormatter *formatter = nil;
    if (formatter == nil) {
        formatter = [[NSDateFormatter alloc] init];
        [formatter setFormatterBehavior:NSDateFormatterBehavior10_4];
        [formatter setDateStyle:NSDateFormatterFullStyle];
        [formatter setTimeStyle:NSDateFormatterNoStyle];
    }
    return [formatter stringFromDate:self];
}

- (NSString *)longDateDescription{
    // March 24, 2001 (long date format)
    static NSDateFormatter *formatter = nil;
    if (formatter == nil) {
        formatter = [[NSDateFormatter alloc] init];
        [formatter setFormatterBehavior:NSDateFormatterBehavior10_4];
        [formatter setDateStyle:NSDateFormatterLongStyle];
        [formatter setTimeStyle:NSDateFormatterNoStyle];
    }
    return [formatter stringFromDate:self];
}

- (NSString *)mediumDateDescription{
    // Mar 24, 2001 (medium date format)
    static NSDateFormatter *formatter = nil;
    if (formatter == nil) {
        formatter = [[NSDateFormatter alloc] init];
        [formatter setFormatterBehavior:NSDateFormatterBehavior10_4];
        [formatter setDateStyle:NSDateFormatterMediumStyle];
        [formatter setTimeStyle:NSDateFormatterNoStyle];
    }
    return [formatter stringFromDate:self];
}

- (NSString *)shortDateDescription{
    // 31/10/01 (short date format)
    static NSDateFormatter *formatter = nil;
    if (formatter == nil) {
        formatter = [[NSDateFormatter alloc] init];
        [formatter setFormatterBehavior:NSDateFormatterBehavior10_4];
        [formatter setDateStyle:NSDateFormatterShortStyle];
        [formatter setTimeStyle:NSDateFormatterNoStyle];
    }
    return [formatter stringFromDate:self];
}

- (NSString *)timeDescription{
    // Saturday, March 24, 2001 (full time format)
    static NSDateFormatter *formatter = nil;
    if (formatter == nil) {
        formatter = [[NSDateFormatter alloc] init];
        [formatter setFormatterBehavior:NSDateFormatterBehavior10_4];
        [formatter setDateStyle:NSDateFormatterNoStyle];
        [formatter setTimeStyle:NSDateFormatterFullStyle];
    }
    return [formatter stringFromDate:self];
}

- (NSString *)longTimeDescription{
    // March 24, 2001 (long time format)
    static NSDateFormatter *formatter = nil;
    if (formatter == nil) {
        formatter = [[NSDateFormatter alloc] init];
        [formatter setFormatterBehavior:NSDateFormatterBehavior10_4];
        [formatter setDateStyle:NSDateFormatterNoStyle];
        [formatter setTimeStyle:NSDateFormatterLongStyle];
    }
    return [formatter stringFromDate:self];
}

- (NSString *)mediumTimeDescription{
    // Mar 24, 2001 (medium time form at)
    static NSDateFormatter *formatter = nil;
    if (formatter == nil) {
        formatter = [[NSDateFormatter alloc] init];
        [formatter setFormatterBehavior:NSDateFormatterBehavior10_4];
        [formatter setDateStyle:NSDateFormatterNoStyle];
        [formatter setTimeStyle:NSDateFormatterMediumStyle];
    }
    return [formatter stringFromDate:self];
}

- (NSString *)shortTimeDescription{
    // 31/10/01 (short time format)
    static NSDateFormatter *formatter = nil;
    if (formatter == nil) {
        formatter = [[NSDateFormatter alloc] init];
        [formatter setFormatterBehavior:NSDateFormatterBehavior10_4];
        [formatter setDateStyle:NSDateFormatterNoStyle];
        [formatter setTimeStyle:NSDateFormatterShortStyle];
    }
    return [formatter stringFromDate:self];
}

- (NSString *)rssDescription{
    // see RFC 822, %a, %d %b %Y %H:%M:%S %z
    static NSDateFormatter *formatter = nil;
    if (formatter == nil) {
        formatter = [[NSDateFormatter alloc] init];
        [formatter setFormatterBehavior:NSDateFormatterBehavior10_4];
        [formatter setLocale:[NSLocale localeWithLocaleIdentifier:@"en_US_POSIX"]];
        [formatter setDateFormat:@"EEE, dd MMM yyyy HH:mm:ss ZZZ"];
        [formatter setCalendar:gregorianCalendar()];
    }
    return [formatter stringFromDate:self];
}

- (NSString *)standardDescription{
    // %Y-%m-%d %H:%M:%S %z
    static NSDateFormatter *formatter = nil;
    if (formatter == nil) {
        formatter = [[NSDateFormatter alloc] init];
        [formatter setFormatterBehavior:NSDateFormatterBehavior10_4];
        [formatter setLocale:[NSLocale localeWithLocaleIdentifier:@"en_US_POSIX"]];
        [formatter setDateFormat:@"yyyy-MM-dd HH:mm:ss ZZZ"];
        [formatter setCalendar:gregorianCalendar()];
    }
    return [formatter stringFromDate:self];
}

- (NSDate *)middleOfDay {
    NSDate *date = nil;
    NSTimeInterval interval = 0.0;
    [[NSCalendar currentCalendar] rangeOfUnit:NSCalendarUnitDay startDate:&date interval:&interval forDate:self];
    return [date dateByAddingTimeInterval:interval / 2];
}

- (BOOL)rangeOfUnit:(NSCalendarUnit)unit startDate:(NSDate **)startDate endDate:(NSDate **)endDate byAdding:(NSInteger)offset {
    NSCalendar *calendar = [NSCalendar currentCalendar];
    NSDate *date = offset ? [calendar dateByAddingUnit:unit value:offset toDate:self options:0] : self;
    NSTimeInterval interval = 0.0;
    if ([calendar rangeOfUnit:unit startDate:&date interval:endDate ? &interval : NULL forDate:date]) {
        if (startDate)
            *startDate = date;
        if (endDate)
            *endDate = [date dateByAddingTimeInterval:interval];
        return YES;
    }
    return NO;
}

@end
