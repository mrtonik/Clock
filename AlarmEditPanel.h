// SPDX-License-Identifier: GPL-2.0-or-later
// Copyright (C) 2026 Michael Hupp

#import <AppKit/AppKit.h>

@class AlarmEntry;
@class TimerField;

// Modal add/edit dialog for one alarm: a locale-aware time selection on top
// (12-hour with an AM/PM control where the locale uses it, 24-hour otherwise),
// an editable label, a sound pop-up, and seven weekday repeat checkboxes.
// Returns the new/edited AlarmEntry, or nil if cancelled.
@interface AlarmEditPanel : NSObject
{
  NSPanel *_panel;
  TimerField *_hourField;
  TimerField *_minuteField;
  NSPopUpButton *_ampmPopup;   // nil in 24-hour locales
  BOOL _is12Hour;
  NSTextField *_labelField;
  NSPopUpButton *_soundPopup;
  NSButton *_dayChecks[7];     // index = weekday-1 (0 = Sunday … 6 = Saturday)
  BOOL _editingEnabled;        // preserved across an edit (new alarms start enabled)
}

- (AlarmEntry *)runModalForAlarm:(AlarmEntry *)existing;

@end
