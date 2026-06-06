// SPDX-License-Identifier: GPL-2.0-or-later
// Copyright (C) 2026 Michael Hupp

#import "WorldClockFormat.h"

NSInteger WCOffsetMinutesFromLocal(NSTimeZone *tz, NSDate *date) {
  NSTimeZone *local = [NSTimeZone localTimeZone];
  NSInteger delta = [tz secondsFromGMTForDate:date] - [local secondsFromGMTForDate:date];
  return delta / 60;
}

NSString *WCOffsetString(NSTimeZone *tz, NSDate *date, NSString *hoursUnit) {
  NSInteger minutes = WCOffsetMinutesFromLocal(tz, date);
  char sign = minutes < 0 ? '-' : '+';
  NSInteger abs = minutes < 0 ? -minutes : minutes;
  NSInteger hours = abs / 60;
  NSInteger mins = abs % 60;
  NSString *unit = (hoursUnit != nil) ? hoursUnit : @"";
  if (mins == 0) {
    return [NSString stringWithFormat:@"%c%ld%@", sign, (long)hours, unit];
  }
  return [NSString stringWithFormat:@"%c%ld:%02ld%@", sign, (long)hours, (long)mins, unit];
}

// Day ordinal (year*10000 + month*100 + day) for the instant in a given zone.
// |difference from local| is always <= 1, so lexical comparison is safe.
static NSInteger DayOrdinal(NSTimeZone *tz, NSDate *date) {
  NSCalendar *cal = [NSCalendar currentCalendar];
  [cal setTimeZone:tz];
  NSDateComponents *c =
      [cal components:(NSCalendarUnitYear | NSCalendarUnitMonth | NSCalendarUnitDay) fromDate:date];
  return [c year] * 10000 + [c month] * 100 + [c day];
}

// -1 = yesterday, 0 = same day, +1 = tomorrow, relative to the local zone.
static NSInteger DayDelta(NSTimeZone *tz, NSDate *date) {
  NSInteger here = DayOrdinal([NSTimeZone localTimeZone], date);
  NSInteger there = DayOrdinal(tz, date);
  if (there > here) {
    return 1;
  }
  if (there < here) {
    return -1;
  }
  return 0;
}

NSString *WCDayWord(NSTimeZone *tz, NSDate *date,
                    NSString *today, NSString *tomorrow, NSString *yesterday) {
  NSInteger d = DayDelta(tz, date);
  if (d > 0) {
    return tomorrow;
  }
  if (d < 0) {
    return yesterday;
  }
  return today;
}

NSString *WCDayIndicator(NSTimeZone *tz, NSDate *date,
                         NSString *tomorrow, NSString *yesterday) {
  NSInteger d = DayDelta(tz, date);
  if (d > 0) {
    return tomorrow;
  }
  if (d < 0) {
    return yesterday;
  }
  return @"";
}

NSString *WCSubtitle(NSTimeZone *tz, NSDate *date,
                     NSString *today, NSString *tomorrow, NSString *yesterday,
                     NSString *hoursUnit) {
  return [NSString stringWithFormat:@"%@, %@",
                                    WCDayWord(tz, date, today, tomorrow, yesterday),
                                    WCOffsetString(tz, date, hoursUnit)];
}
