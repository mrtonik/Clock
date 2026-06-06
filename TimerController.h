// SPDX-License-Identifier: GPL-2.0-or-later
// Copyright (C) 2026 Michael Hupp

#import <AppKit/AppKit.h>

#import "ClockSection.h"
#import "TimerSection.h"

@class TimerField;

// Builds and drives the Timer tab: three Hours/Minutes/Seconds spinners on top,
// a "Sound when Timer Ends" pop-up, and Start/Stop/Reset. The countdown rides a
// monotonic clock (like the Stopwatch) so it never drifts or jumps with the wall
// clock. State is in-memory only and the set duration is not persisted.
//
// State machine (running == NO splits into Idle vs Paused):
//   Idle    — fields editable and authoritative; remaining == set duration.
//   Running — fields show the live countdown, read-only.
//   Paused  — countdown frozen (incl. the 00:00:00 finish); Reset restores the
//             set duration and returns to Idle.
// When the countdown hits zero the chosen alarm sound loops until the user
// stops it (Stop/Reset/Start) or a 5-minute cap elapses; this "alarming" flag
// overlays the Paused state.
typedef enum {
  TimerStateIdle = 0,
  TimerStateRunning,
  TimerStatePaused
} TimerState;

@interface TimerController : NSObject <ClockSection, TimerSection>
{
  NSView *_view;
  TimerField *_hoursField;
  TimerField *_minutesField;
  TimerField *_secondsField;
  NSPopUpButton *_soundPopup;
  NSButton *_startButton;
  NSButton *_stopButton;
  NSButton *_resetButton;

  NSTimer *_displayTimer;
  TimerState _state;
  NSTimeInterval _setDuration;  // seconds the user dialed in (Reset target)
  NSTimeInterval _remaining;    // seconds left while paused/finished
  NSTimeInterval _endStamp;     // monotonic instant the countdown hits zero

  NSSound *_alarmSound;         // looping end-of-timer sound (nil when silent)
  NSTimer *_alarmTimeout;       // 5-minute auto-stop for the alarm
  BOOL _alarming;               // alarm sound currently looping
}

// The tab's content view.
- (NSView *)view;

@end
