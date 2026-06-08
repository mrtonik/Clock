// SPDX-License-Identifier: GPL-2.0-or-later
// Copyright (C) 2026 Michael Hupp

#import "TimerFormat.h"

#import <math.h>

// One "<n> unit" part with the right singular/plural word; nil when count is 0.
static NSString *TimerDurationPart(NSInteger count, NSString *singular, NSString *plural) {
  if (count <= 0) {
    return nil;
  }
  NSString *fmt = (count == 1) ? NSLocalizedString(singular, @"duration unit")
                               : NSLocalizedString(plural, @"duration unit");
  return [NSString stringWithFormat:fmt, (long)count];
}

TimerHMS TimerSplitInterval(NSTimeInterval interval) {
  // Ceil with a tiny epsilon: absorbs binary-fraction error so an exact whole
  // second doesn't round up to the next one.
  NSInteger total = (NSInteger)ceil(interval - 1.0e-9);
  if (total < 0) {
    total = 0;
  }
  NSInteger maxTotal = 99 * 3600 + 59 * 60 + 59;
  if (total > maxTotal) {
    total = maxTotal;
  }
  TimerHMS hms;
  hms.hours = total / 3600;
  hms.minutes = (total % 3600) / 60;
  hms.seconds = total % 60;
  return hms;
}

NSString *TimerHumanizeDuration(NSTimeInterval interval) {
  TimerHMS hms = TimerSplitInterval(interval);
  NSMutableArray *parts = [NSMutableArray arrayWithCapacity:3];
  NSString *part;
  if ((part = TimerDurationPart(hms.hours, @"%ld hour", @"%ld hours")) != nil) {
    [parts addObject:part];
  }
  if ((part = TimerDurationPart(hms.minutes, @"%ld minute", @"%ld minutes")) != nil) {
    [parts addObject:part];
  }
  if ((part = TimerDurationPart(hms.seconds, @"%ld second", @"%ld seconds")) != nil) {
    [parts addObject:part];
  }
  // An all-zero interval can't fire a timer, but read it sensibly if asked.
  if ([parts count] == 0) {
    [parts addObject:[NSString stringWithFormat:NSLocalizedString(@"%ld seconds", @"duration unit"),
                                                (long)0]];
  }
  return [parts componentsJoinedByString:@" "];
}
