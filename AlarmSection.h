// SPDX-License-Identifier: GPL-2.0-or-later
// Copyright (C) 2026 Michael Hupp

#import <Foundation/Foundation.h>

// The Alarms tab's commands, surfaced to the menu bar. The AppDelegate forwards
// the Alarms menu items through the responder chain to whichever section is
// active; only the alarm controller conforms, so the items grey out on every
// other tab. The can… predicates drive menu validation (they track the table
// selection).
@protocol AlarmSection <NSObject>

- (void)addAlarm;
- (void)editAlarm;
- (void)deleteAlarm;

- (BOOL)canEditSelection;
- (BOOL)canDeleteSelection;

@end
