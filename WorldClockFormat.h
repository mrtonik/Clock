// SPDX-License-Identifier: GPL-2.0-or-later
// Copyright (C) 2026 Michael Hupp

#import <Foundation/Foundation.h>

@class NSTimeZone;

// Whole/partial-hour offset of a zone relative to the local zone, at a date.
NSInteger WCOffsetMinutesFromLocal(NSTimeZone *tz, NSDate *date);

// "+0<unit>", "+3<unit>", "-5<unit>", "+5:30<unit>"; |hoursUnit| is the localized
// hours suffix (e.g. "HRS", "Std").
NSString *WCOffsetString(NSTimeZone *tz, NSDate *date, NSString *hoursUnit);

// The localized relative-day word for the zone vs the local calendar day; the
// caller supplies the three words so this stays language-independent.
NSString *WCDayWord(NSTimeZone *tz, NSDate *date,
                    NSString *today, NSString *tomorrow, NSString *yesterday);

// "" when the same local day, else the localized day word (for the "Today" column).
NSString *WCDayIndicator(NSTimeZone *tz, NSDate *date,
                         NSString *tomorrow, NSString *yesterday);

// "<dayWord>, <offset>" — the table subtitle line under a city name — built from
// the supplied localized tokens.
NSString *WCSubtitle(NSTimeZone *tz, NSDate *date,
                     NSString *today, NSString *tomorrow, NSString *yesterday,
                     NSString *hoursUnit);
