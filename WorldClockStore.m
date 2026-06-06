// SPDX-License-Identifier: GPL-2.0-or-later
// Copyright (C) 2026 Michael Hupp

#import "WorldClockStore.h"
#import "WorldClockEntry.h"
#import "CityDatabase.h"

NSString *const WorldClockStoreDidChangeNotification = @"WorldClockStoreDidChangeNotification";

static NSString *const DefaultsKey = @"WorldClockEntries";

@implementation WorldClockStore

- (id)init {
  self = [super init];
  if (self) {
    _entries = [[NSMutableArray alloc] init];
  }
  return self;
}

- (void)dealloc {
  [_entries release];
  [super dealloc];
}

- (NSUInteger)count {
  return [_entries count];
}

- (WorldClockEntry *)entryAtIndex:(NSUInteger)index {
  return [_entries objectAtIndex:index];
}

- (NSArray *)entries {
  return _entries;
}

- (void)changed {
  [self save];
  [[NSNotificationCenter defaultCenter] postNotificationName:WorldClockStoreDidChangeNotification
                                                      object:self];
}

- (void)addEntry:(WorldClockEntry *)entry {
  if (entry == nil) {
    return;
  }
  [_entries addObject:entry];
  [self changed];
}

- (void)removeEntryAtIndex:(NSUInteger)index {
  if (index >= [_entries count]) {
    return;
  }
  [_entries removeObjectAtIndex:index];
  [self changed];
}

- (void)moveEntryAtIndex:(NSUInteger)from toIndex:(NSUInteger)to {
  if (from >= [_entries count] || to > [_entries count] || from == to) {
    return;
  }
  WorldClockEntry *entry = [[_entries objectAtIndex:from] retain];
  [_entries removeObjectAtIndex:from];
  if (to > from) {
    to--;
  }
  [_entries insertObject:entry atIndex:to];
  [entry release];
  [self changed];
}

// Seed the local/home zone as the first row. Used only on first run, so a user
// who deliberately clears the list is left with an empty list, not a re-seed.
- (void)seedHomeCity {
  NSString *tzName = [[NSTimeZone localTimeZone] name];
  if (tzName == nil) {
    return;
  }
  NSString *display = [CityDatabase displayNameForTimeZoneName:tzName];
  WorldClockEntry *entry =
      [[WorldClockEntry alloc] initWithTimeZoneName:tzName displayName:display];
  [_entries addObject:entry];
  [entry release];
  [self save];
}

- (void)load {
  [_entries removeAllObjects];
  NSUserDefaults *defaults = [NSUserDefaults standardUserDefaults];
  BOOL hadStoredList = ([defaults objectForKey:DefaultsKey] != nil);
  NSArray *dicts = [defaults arrayForKey:DefaultsKey];
  NSEnumerator *e = [dicts objectEnumerator];
  NSDictionary *dict;
  while ((dict = [e nextObject]) != nil) {
    if (![dict isKindOfClass:[NSDictionary class]]) {
      continue;
    }
    WorldClockEntry *entry = [WorldClockEntry entryWithDictionary:dict];
    if (entry != nil) {
      [_entries addObject:entry];
    }
  }
  if (!hadStoredList) {
    [self seedHomeCity];
  }
}

- (void)save {
  NSMutableArray *dicts = [NSMutableArray arrayWithCapacity:[_entries count]];
  NSEnumerator *e = [_entries objectEnumerator];
  WorldClockEntry *entry;
  while ((entry = [e nextObject]) != nil) {
    [dicts addObject:[entry dictionaryRepresentation]];
  }
  [[NSUserDefaults standardUserDefaults] setObject:dicts forKey:DefaultsKey];
  [[NSUserDefaults standardUserDefaults] synchronize];
}

@end
