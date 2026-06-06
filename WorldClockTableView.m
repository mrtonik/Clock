// SPDX-License-Identifier: GPL-2.0-or-later
// Copyright (C) 2026 Michael Hupp

#import "WorldClockTableView.h"

@implementation WorldClockTableView

// Keep Edit → Select All greyed: the table is this item's validator (it responds
// to selectAll:), so returning NO here disables it. Other Edit commands are
// handled elsewhere in the responder chain, so this table never validates them.
- (BOOL)validateMenuItem:(NSMenuItem *)item {
  if ([item action] == @selector(selectAll:)) {
    return NO;
  }
  return YES;
}

@end
