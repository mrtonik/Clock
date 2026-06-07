// SPDX-License-Identifier: GPL-2.0-or-later
// Copyright (C) 2026 Michael Hupp

#import <AppKit/AppKit.h>

@class WorldClockController;
@class StopwatchController;
@class TimerController;
@class AlarmController;

@interface AppDelegate : NSObject <NSTabViewDelegate, NSWindowDelegate>
{
  NSWindow *_window;
  NSTabView *_tabView;
  WorldClockController *_worldClock;
  StopwatchController *_stopwatch;
  TimerController *_timer;
  AlarmController *_alarms;
  NSMutableDictionary *_sections;  // tab identifier -> section controller
  // Section submenus, held so the lazy-validation refresh on tab change can
  // reach them by reference — their titles are localized, so itemWithTitle:
  // lookups (English) no longer work. Owned by the main menu; not retained here.
  NSMenu *_cityMenu;
  NSMenu *_alarmsMenu;
  NSMenu *_stopwatchMenu;
  NSMenu *_timerMenu;
  // Stopwatch items with bare (no-modifier) key equivalents. GNUstep's
  // performKeyEquivalent: consumes a matching key even for a *disabled* item, so a
  // bare " "/"l"/"d"/Esc would swallow those keystrokes from text fields elsewhere
  // (alarm label, city search). We arm them only while the Stopwatch tab is active.
  id _swStart;
  id _swLap;
  id _swReset;
  id _swClear;
}

@end
