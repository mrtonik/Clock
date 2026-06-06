// SPDX-License-Identifier: GPL-2.0-or-later
// Copyright (C) 2026 Michael Hupp

#import <Foundation/Foundation.h>
#import "Testing.h"
#import "StopwatchFormat.h"

// Deterministic tests for the elapsed-interval formatter.

int main(void) {
  NSAutoreleasePool *pool = [NSAutoreleasePool new];

  // Pass an explicit "." separator so the assertions are independent of locale
  // (the app passes the locale's decimal separator at runtime).
  START_SET("with centiseconds")
  PASS_EQUAL(SWStringFromInterval(0.0, YES, @"."), @"00:00:00.00", "zero");
  PASS_EQUAL(SWStringFromInterval(59.99, YES, @"."), @"00:00:59.99", "just under a minute");
  PASS_EQUAL(SWStringFromInterval(60.0, YES, @"."), @"00:01:00.00", "minute rollover");
  PASS_EQUAL(SWStringFromInterval(3661.5, YES, @"."), @"01:01:01.50", "hour/min/sec/centi");
  PASS_EQUAL(SWStringFromInterval(0.07, YES, @"."), @"00:00:00.07", "centiseconds floor cleanly");
  PASS_EQUAL(SWStringFromInterval(1.5, YES, @","), @"00:00:01,50", "comma separator (locale)");
  END_SET("with centiseconds")

  START_SET("without centiseconds")
  PASS_EQUAL(SWStringFromInterval(0.0, NO, @"."), @"00:00:00", "zero");
  PASS_EQUAL(SWStringFromInterval(3661.99, NO, @"."), @"01:01:01", "centiseconds dropped, no rounding up");
  END_SET("without centiseconds")

  START_SET("clamping")
  PASS_EQUAL(SWStringFromInterval(-5.0, YES, @"."), @"00:00:00.00", "negative clamps to zero");
  END_SET("clamping")

  [pool release];
  return 0;
}
