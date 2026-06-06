// SPDX-License-Identifier: GPL-2.0-or-later
// Copyright (C) 2026 Michael Hupp

#import <Foundation/Foundation.h>

// The Stopwatch tab's commands, surfaced to the menu bar. The AppDelegate
// forwards the Stopwatch menu items through the responder chain to whichever
// section is active; only the stopwatch conforms, so the items grey out on
// every other tab. The can…/isRunning predicates drive menu validation.
@protocol StopwatchSection <NSObject>

- (void)startStop;
- (void)lap;
- (void)reset;
- (void)clearLaps;

- (BOOL)isRunning;  // Start vs Stop title for the toggle item.
- (BOOL)canLap;
- (BOOL)canReset;
- (BOOL)canClear;

@end
