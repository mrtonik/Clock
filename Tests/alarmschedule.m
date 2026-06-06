// SPDX-License-Identifier: GPL-2.0-or-later
// Copyright (C) 2026 Michael Hupp

#import <Foundation/Foundation.h>
#import "Testing.h"
#import "AlarmScheduleFormat.h"

// Deterministic tests for the alarm repeat-schedule formatters. Weekday bits use
// NSCalendar numbering (Sunday = 1), so bit (weekday-1).

// Sunday-first short symbols, like -[NSDateFormatter shortWeekdaySymbols].
static NSArray *Symbols(void) {
  return [NSArray arrayWithObjects:@"Sun", @"Mon", @"Tue", @"Wed", @"Thu", @"Fri", @"Sat", nil];
}

#define MON (1U << 1)
#define TUE (1U << 2)
#define WED (1U << 3)
#define THU (1U << 4)
#define FRI (1U << 5)
#define SAT (1U << 6)
#define SUN (1U << 0)

int main(void) {
  NSAutoreleasePool *pool = [NSAutoreleasePool new];

  START_SET("repeat category")
  PASS(AlarmRepeatCategory(0) == AlarmRepeatOnce, "empty mask is Once");
  PASS(AlarmRepeatCategory(0x7F) == AlarmRepeatEveryDay, "all seven days is Every Day");
  PASS(AlarmRepeatCategory(MON | TUE | WED | THU | FRI) == AlarmRepeatWeekdays,
       "Mon–Fri is Weekdays");
  PASS(AlarmRepeatCategory(SAT | SUN) == AlarmRepeatWeekends, "Sat+Sun is Weekends");
  PASS(AlarmRepeatCategory(MON) == AlarmRepeatCustom, "a single day is Custom");
  PASS(AlarmRepeatCategory(MON | WED | FRI) == AlarmRepeatCustom, "Mon/Wed/Fri is Custom");
  PASS(AlarmRepeatCategory(MON | FRI | SAT) == AlarmRepeatCustom,
       "weekdays plus a weekend day is Custom, not Weekdays");
  END_SET("repeat category")

  START_SET("day list — Monday-first")
  PASS_EQUAL(AlarmDayList(MON | TUE | WED | THU | FRI, Symbols(), 2),
             @"Mon, Tue, Wed, Thu, Fri", "weekdays list in order from Monday");
  PASS_EQUAL(AlarmDayList(SAT | SUN, Symbols(), 2), @"Sat, Sun",
             "weekend, Monday-first, puts Sat before Sun");
  PASS_EQUAL(AlarmDayList(MON | WED | FRI, Symbols(), 2), @"Mon, Wed, Fri",
             "every-other-day subset stays ordered");
  PASS_EQUAL(AlarmDayList(0, Symbols(), 2), @"", "empty mask is the empty string");
  END_SET("day list — Monday-first")

  START_SET("day list — Sunday-first honours firstWeekday")
  PASS_EQUAL(AlarmDayList(SAT | SUN, Symbols(), 1), @"Sun, Sat",
             "Sunday-first puts Sun before Sat");
  PASS_EQUAL(AlarmDayList(0x7F, Symbols(), 1), @"Sun, Mon, Tue, Wed, Thu, Fri, Sat",
             "all days from Sunday");
  END_SET("day list — Sunday-first honours firstWeekday")

  [pool release];
  return 0;
}
