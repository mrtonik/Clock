// SPDX-License-Identifier: GPL-2.0-or-later
// Copyright (C) 2026 Michael Hupp

#import "AlarmScheduleFormat.h"

// Day bits, NSCalendar weekday numbering (Sunday = 1).
enum {
  SunBit = 1U << 0,
  MonBit = 1U << 1,
  TueBit = 1U << 2,
  WedBit = 1U << 3,
  ThuBit = 1U << 4,
  FriBit = 1U << 5,
  SatBit = 1U << 6
};

static const NSUInteger EveryDayMask = 0x7F;
static const NSUInteger WeekdaysMask = MonBit | TueBit | WedBit | ThuBit | FriBit;
static const NSUInteger WeekendsMask = SatBit | SunBit;

AlarmRepeatCategoryType AlarmRepeatCategory(NSUInteger mask) {
  mask &= EveryDayMask;
  if (mask == 0) {
    return AlarmRepeatOnce;
  }
  if (mask == EveryDayMask) {
    return AlarmRepeatEveryDay;
  }
  if (mask == WeekdaysMask) {
    return AlarmRepeatWeekdays;
  }
  if (mask == WeekendsMask) {
    return AlarmRepeatWeekends;
  }
  return AlarmRepeatCustom;
}

NSString *AlarmDayList(NSUInteger mask, NSArray *shortSymbols, NSUInteger firstWeekday) {
  if (firstWeekday < 1 || firstWeekday > 7) {
    firstWeekday = 1;
  }
  NSMutableArray *parts = [NSMutableArray array];
  for (NSUInteger i = 0; i < 7; i++) {
    NSUInteger weekday = ((firstWeekday - 1 + i) % 7) + 1;  // 1–7
    if (mask & (1U << (weekday - 1))) {
      NSUInteger idx = weekday - 1;
      if (idx < [shortSymbols count]) {
        [parts addObject:[shortSymbols objectAtIndex:idx]];
      }
    }
  }
  return [parts componentsJoinedByString:@", "];
}
