// SPDX-License-Identifier: GPL-2.0-or-later
// Copyright (C) 2026 Michael Hupp

#import <AppKit/AppKit.h>

// Time-column cell. The default cell draws its text at the top of the (flipped)
// row, which leaves the time sitting higher than the city name. This cell aligns
// the time on the city-name line of WorldClockCityCell (a name+subtitle block
// centered in the row), so the time and "City, Country" share a centre line.
@interface WorldClockTimeCell : NSTextFieldCell
@end
