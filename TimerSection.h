// SPDX-License-Identifier: GPL-2.0-or-later
// Copyright (C) 2026 Michael Hupp

#import <Foundation/Foundation.h>

// The Timer tab's commands, surfaced to the menu bar. The AppDelegate forwards
// the Timer menu items through the responder chain to whichever section is
// active; only the timer conforms, so the items grey out on every other tab.
// The can…/isRunning predicates drive menu validation.
@protocol TimerSection <NSObject>

- (void)start;
- (void)stop;
- (void)reset;

- (BOOL)isRunning;
- (BOOL)canStart;
- (BOOL)canStop;
- (BOOL)canReset;

@end
