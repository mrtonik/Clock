// SPDX-License-Identifier: GPL-2.0-or-later
// Copyright (C) 2026 Michael Hupp

#import <AppKit/AppKit.h>

// Table cell for the "City" column: a small analog glyph plus a two-line label
// (city name + "Today, +3HRS" subtitle). Its objectValue is a WorldClockEntry.
@interface WorldClockCityCell : NSCell
@end
