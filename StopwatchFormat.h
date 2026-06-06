// SPDX-License-Identifier: GPL-2.0-or-later
// Copyright (C) 2026 Michael Hupp

#import <Foundation/Foundation.h>

// Format a non-negative elapsed interval as "HH:MM:SS<sep>cc" (centiseconds) or
// "HH:MM:SS". |decimalSeparator| is placed before the centiseconds (locale-aware,
// e.g. "." or ","); it is ignored when withCentiseconds is NO. Negative inputs
// clamp to zero. Hours widen past two digits only on overflow. Centiseconds floor
// (a stopwatch never shows time it hasn't reached), with a tiny epsilon to absorb
// binary-fraction error.
NSString *SWStringFromInterval(NSTimeInterval interval, BOOL withCentiseconds,
                               NSString *decimalSeparator);
