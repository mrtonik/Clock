// SPDX-License-Identifier: GPL-2.0-or-later
// Copyright (C) 2026 Michael Hupp

#import <Foundation/Foundation.h>
#import "Testing.h"
#import "TimerFormat.h"

// Deterministic tests for the countdown H/M/S split.

static BOOL HMSEqual(TimerHMS a, NSInteger h, NSInteger m, NSInteger s) {
  return (a.hours == h && a.minutes == m && a.seconds == s);
}

int main(void) {
  NSAutoreleasePool *pool = [NSAutoreleasePool new];

  START_SET("whole seconds")
  PASS(HMSEqual(TimerSplitInterval(0.0), 0, 0, 0), "zero");
  PASS(HMSEqual(TimerSplitInterval(5.0), 0, 0, 5), "five seconds");
  PASS(HMSEqual(TimerSplitInterval(60.0), 0, 1, 0), "minute rollover");
  PASS(HMSEqual(TimerSplitInterval(1500.0), 0, 25, 0), "twenty-five minutes");
  PASS(HMSEqual(TimerSplitInterval(3661.0), 1, 1, 1), "hour/min/sec");
  END_SET("whole seconds")

  START_SET("ceil — a partial second still shows")
  PASS(HMSEqual(TimerSplitInterval(4.99), 0, 0, 5), "just under rounds up");
  PASS(HMSEqual(TimerSplitInterval(0.05), 0, 0, 1), "a sliver is still one second");
  PASS(HMSEqual(TimerSplitInterval(3661.2), 1, 1, 2), "fraction rounds the seconds up");
  END_SET("ceil — a partial second still shows")

  START_SET("clamping")
  PASS(HMSEqual(TimerSplitInterval(-5.0), 0, 0, 0), "negative clamps to zero");
  PASS(HMSEqual(TimerSplitInterval(360000.0), 99, 59, 59), "saturates at 99:59:59");
  END_SET("clamping")

  // No .strings table is loaded here, so NSLocalizedString returns the key
  // verbatim — which is the English format string, e.g. "%ld minutes".
  START_SET("humanize — natural-language duration")
  PASS([TimerHumanizeDuration(0.0) isEqualToString:@"0 seconds"], "zero reads 0 seconds");
  PASS([TimerHumanizeDuration(1.0) isEqualToString:@"1 second"], "singular second");
  PASS([TimerHumanizeDuration(45.0) isEqualToString:@"45 seconds"], "seconds only");
  PASS([TimerHumanizeDuration(60.0) isEqualToString:@"1 minute"], "singular minute, no seconds");
  PASS([TimerHumanizeDuration(300.0) isEqualToString:@"5 minutes"], "minutes only");
  PASS([TimerHumanizeDuration(90.0) isEqualToString:@"1 minute 30 seconds"], "minute + seconds");
  PASS([TimerHumanizeDuration(3600.0) isEqualToString:@"1 hour"], "singular hour only");
  PASS([TimerHumanizeDuration(3661.0) isEqualToString:@"1 hour 1 minute 1 second"],
       "all three, all singular");
  PASS([TimerHumanizeDuration(7323.0) isEqualToString:@"2 hours 2 minutes 3 seconds"],
       "all three, mixed plural");
  END_SET("humanize — natural-language duration")

  [pool release];
  return 0;
}
