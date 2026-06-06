// SPDX-License-Identifier: GPL-2.0-or-later
// Copyright (C) 2026 Michael Hupp

#import <Foundation/Foundation.h>

// A tab section (World Clock, Stopwatch, …) that can contribute text to the
// Edit → Copy command. The AppDelegate forwards Copy to whichever section's
// tab is currently selected.
@protocol ClockSection <NSObject>

// The text to copy for this section right now, or nil if there's nothing.
- (NSString *)copyableString;

@end
