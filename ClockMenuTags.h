// SPDX-License-Identifier: GPL-2.0-or-later
// Copyright (C) 2026 Michael Hupp

// Stable tags for the top-level section submenus, so controllers can refresh
// their submenu's lazy validation by tag instead of by (now-localized) title.
#ifndef CLOCK_MENU_TAGS_H
#define CLOCK_MENU_TAGS_H

enum {
  ClockMenuTagCity = 1001,
  ClockMenuTagAlarms = 1002,
  ClockMenuTagStopwatch = 1003,
  ClockMenuTagTimer = 1004
};

#endif  // CLOCK_MENU_TAGS_H
