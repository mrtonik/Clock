// SPDX-License-Identifier: GPL-2.0-or-later
// Copyright (C) 2026 Michael Hupp

#import <Foundation/Foundation.h>

// Pure helpers turning an alarm's weekday repeat mask into display text. The
// mask uses bit (weekday-1), NSCalendar weekday numbering (1 = Sunday … 7 =
// Saturday). Kept free of UIKit/locale state so they are unit-testable.

typedef enum {
  AlarmRepeatOnce = 0,   // empty mask — fires once
  AlarmRepeatEveryDay,   // all seven days
  AlarmRepeatWeekdays,   // Mon–Fri exactly
  AlarmRepeatWeekends,   // Sat+Sun exactly
  AlarmRepeatCustom      // any other non-empty combination
} AlarmRepeatCategoryType;

AlarmRepeatCategoryType AlarmRepeatCategory(NSUInteger mask);

// Comma-joined short day names for the set bits, walked from `firstWeekday`
// (1 = Sunday … 7 = Saturday). `shortSymbols` is Sunday-first (index weekday-1),
// matching -[NSDateFormatter shortWeekdaySymbols]. Empty string for a zero mask.
NSString *AlarmDayList(NSUInteger mask, NSArray *shortSymbols, NSUInteger firstWeekday);
