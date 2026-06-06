// SPDX-License-Identifier: GPL-2.0-or-later
// Copyright (C) 2026 Michael Hupp

#import <AppKit/AppKit.h>

// The World Clock list table. NSTableView implements selectAll:, which would
// light up Edit → Select All once the list has focus. The list is
// single-selection with no select-all behaviour, so we keep that menu item
// greyed — leaving Copy as the only functional Edit command here.
@interface WorldClockTableView : NSTableView
@end
