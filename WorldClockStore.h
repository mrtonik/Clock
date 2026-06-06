// SPDX-License-Identifier: GPL-2.0-or-later
// Copyright (C) 2026 Michael Hupp

#import <Foundation/Foundation.h>

@class WorldClockEntry;

// Posted after any mutation (add/remove/move). Object is the store.
extern NSString *const WorldClockStoreDidChangeNotification;

// Ordered list of world-clock entries, persisted to NSUserDefaults.
@interface WorldClockStore : NSObject
{
  NSMutableArray *_entries;
}

- (NSUInteger)count;
- (WorldClockEntry *)entryAtIndex:(NSUInteger)index;
- (NSArray *)entries;

- (void)addEntry:(WorldClockEntry *)entry;
- (void)removeEntryAtIndex:(NSUInteger)index;
- (void)moveEntryAtIndex:(NSUInteger)from toIndex:(NSUInteger)to;

- (void)load;
- (void)save;

@end
