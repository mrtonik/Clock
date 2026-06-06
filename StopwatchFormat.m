// SPDX-License-Identifier: GPL-2.0-or-later
// Copyright (C) 2026 Michael Hupp

#import "StopwatchFormat.h"

NSString *SWStringFromInterval(NSTimeInterval interval, BOOL withCentiseconds,
                               NSString *decimalSeparator) {
  if (interval < 0.0) {
    interval = 0.0;
  }
  long long totalCs = (long long)(interval * 100.0 + 1e-6);
  long long cs = totalCs % 100;
  long long totalSec = totalCs / 100;
  long long s = totalSec % 60;
  long long m = (totalSec / 60) % 60;
  long long h = totalSec / 3600;
  if (withCentiseconds) {
    NSString *sep = ([decimalSeparator length] > 0) ? decimalSeparator : @".";
    return [NSString stringWithFormat:@"%02lld:%02lld:%02lld%@%02lld", h, m, s, sep, cs];
  }
  return [NSString stringWithFormat:@"%02lld:%02lld:%02lld", h, m, s];
}
