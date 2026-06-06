// SPDX-License-Identifier: GPL-2.0-or-later
// Copyright (C) 2026 Michael Hupp

#import <Foundation/Foundation.h>

@class AlarmEntry;

// Posted after any mutation (add/remove/replace/move/toggle). Object is the store.
extern NSString *const AlarmStoreDidChangeNotification;

// Ordered list of alarms, persisted to NSUserDefaults. No first-run seeding —
// an empty list is the natural starting state.
@interface AlarmStore : NSObject
{
  NSMutableArray *_alarms;
}

- (NSUInteger)count;
- (AlarmEntry *)entryAtIndex:(NSUInteger)index;
- (NSArray *)entries;

- (void)addEntry:(AlarmEntry *)entry;
- (void)removeEntryAtIndex:(NSUInteger)index;
- (void)replaceEntryAtIndex:(NSUInteger)index withEntry:(AlarmEntry *)entry;
- (void)moveEntryAtIndex:(NSUInteger)from toIndex:(NSUInteger)to;

// Persist + post the change notification. Call after mutating an entry in place
// (e.g. toggling its checkbox or auto-disabling a fired one-shot).
- (void)commit;

// YES while any alarm is enabled — drives the "won't ring once closed" quit guard.
- (BOOL)hasEnabledAlarms;

- (void)load;
- (void)save;

@end
