// SPDX-License-Identifier: GPL-2.0-or-later
// Copyright (C) 2026 Michael Hupp

#import <Foundation/Foundation.h>

// Hours/minutes/seconds for the countdown display.
typedef struct {
  NSInteger hours;
  NSInteger minutes;
  NSInteger seconds;
} TimerHMS;

// Split a remaining countdown interval into clock fields. Rounds *up* (ceil) so
// a partial second still reads as that second — the display only reaches
// 00:00:00 at true zero. Negative clamps to zero; the result saturates at
// 99:59:59 to fit the two-digit fields.
TimerHMS TimerSplitInterval(NSTimeInterval interval);
