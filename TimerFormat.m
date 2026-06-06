// SPDX-License-Identifier: GPL-2.0-or-later
// Copyright (C) 2026 Michael Hupp

#import "TimerFormat.h"

#import <math.h>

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
