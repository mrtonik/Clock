// SPDX-License-Identifier: GPL-2.0-or-later
// Copyright (C) 2026 Michael Hupp

#import <AppKit/AppKit.h>

#import "ClockSection.h"
#import "StopwatchSection.h"

// Builds and drives the Stopwatch tab: a big elapsed-time readout on top with
// Start/Stop, Lap and Reset, and a table of lap splits below with a Clear
// control. Timing rides a monotonic clock so it never drifts with the timer or
// jumps with the wall clock. State is in-memory only (resets on relaunch).
@interface StopwatchController
    : NSObject <NSTableViewDataSource, NSTableViewDelegate, ClockSection, StopwatchSection>
{
  NSView *_view;
  NSTextField *_timeLabel;
  NSButton *_startButton;
  NSButton *_lapButton;
  NSButton *_resetButton;
  NSButton *_clearButton;
  NSTableView *_tableView;

  NSMutableArray *_laps;       // StopwatchLap, newest first
  NSTimer *_displayTimer;
  NSTimeInterval _accumulated; // elapsed banked across pauses
  NSTimeInterval _startStamp;  // monotonic stamp of the current run
  BOOL _running;
}

// The tab's content view.
- (NSView *)view;

@end
