// SPDX-License-Identifier: GPL-2.0-or-later
// Copyright (C) 2026 Michael Hupp

#import <AppKit/AppKit.h>

#import "ClockSection.h"
#import "AlarmSection.h"

@class AlarmStore;

// Builds and drives the Alarms tab: an "Alarms" heading over a persistent table
// of alarms (checkbox · time + label · repeat schedule) with Add / Remove /
// Edit controls. A 1 Hz checker fires due alarms while the app runs — there is
// no out-of-process scheduler, so alarms ring only while Clock is open (the
// AppDelegate warns on quit if any are armed). A fired alarm loops its sound
// until the user stops it (or a 5-minute cap) behind an application-modal alert.
@interface AlarmController
    : NSObject <NSTableViewDataSource, NSTableViewDelegate, ClockSection, AlarmSection>
{
  NSView *_view;
  NSTableView *_tableView;
  NSButton *_removeButton;
  NSButton *_editButton;

  AlarmStore *_store;
  NSTimer *_checkTimer;     // 1 Hz minute-boundary checker
  long _lastMinuteKey;      // absolute minute last evaluated (fire once per minute)

  NSDateFormatter *_timeFormatter;  // locale short time for the rows + ring panel
  NSDateFormatter *_onceFormatter;  // localized date for a one-shot's next fire

  NSSound *_alarmSound;       // looping ring (nil when silent)
  NSTimeInterval _ringStart;  // when the current ring began (for the 5-minute cap)
  BOOL _ringing;
}

// The tab's content view.
- (NSView *)view;

// YES while any alarm is enabled — drives the AppDelegate's quit guard.
- (BOOL)hasEnabledAlarms;

@end
