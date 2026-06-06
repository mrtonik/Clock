// SPDX-License-Identifier: GPL-2.0-or-later
// Copyright (C) 2026 Michael Hupp

#import "AlarmStore.h"
#import "AlarmEntry.h"

NSString *const AlarmStoreDidChangeNotification = @"AlarmStoreDidChangeNotification";

static NSString *const DefaultsKey = @"Alarms";

@implementation AlarmStore

- (id)init {
  self = [super init];
  if (self) {
    _alarms = [[NSMutableArray alloc] init];
  }
  return self;
}

- (void)dealloc {
  [_alarms release];
  [super dealloc];
}

- (NSUInteger)count {
  return [_alarms count];
}

- (AlarmEntry *)entryAtIndex:(NSUInteger)index {
  return [_alarms objectAtIndex:index];
}

- (NSArray *)entries {
  return _alarms;
}

- (void)commit {
  [self save];
  [[NSNotificationCenter defaultCenter] postNotificationName:AlarmStoreDidChangeNotification
                                                      object:self];
}

- (void)addEntry:(AlarmEntry *)entry {
  if (entry == nil) {
    return;
  }
  [_alarms addObject:entry];
  [self commit];
}

- (void)removeEntryAtIndex:(NSUInteger)index {
  if (index >= [_alarms count]) {
    return;
  }
  [_alarms removeObjectAtIndex:index];
  [self commit];
}

- (void)replaceEntryAtIndex:(NSUInteger)index withEntry:(AlarmEntry *)entry {
  if (entry == nil || index >= [_alarms count]) {
    return;
  }
  [_alarms replaceObjectAtIndex:index withObject:entry];
  [self commit];
}

- (void)moveEntryAtIndex:(NSUInteger)from toIndex:(NSUInteger)to {
  if (from >= [_alarms count] || to > [_alarms count] || from == to) {
    return;
  }
  AlarmEntry *entry = [[_alarms objectAtIndex:from] retain];
  [_alarms removeObjectAtIndex:from];
  if (to > from) {
    to--;
  }
  [_alarms insertObject:entry atIndex:to];
  [entry release];
  [self commit];
}

- (BOOL)hasEnabledAlarms {
  NSEnumerator *e = [_alarms objectEnumerator];
  AlarmEntry *entry;
  while ((entry = [e nextObject]) != nil) {
    if ([entry enabled]) {
      return YES;
    }
  }
  return NO;
}

- (void)load {
  [_alarms removeAllObjects];
  NSArray *dicts = [[NSUserDefaults standardUserDefaults] arrayForKey:DefaultsKey];
  NSEnumerator *e = [dicts objectEnumerator];
  NSDictionary *dict;
  while ((dict = [e nextObject]) != nil) {
    AlarmEntry *entry = [AlarmEntry entryWithDictionary:dict];
    if (entry != nil) {
      [_alarms addObject:entry];
    }
  }
}

- (void)save {
  NSMutableArray *dicts = [NSMutableArray arrayWithCapacity:[_alarms count]];
  NSEnumerator *e = [_alarms objectEnumerator];
  AlarmEntry *entry;
  while ((entry = [e nextObject]) != nil) {
    [dicts addObject:[entry dictionaryRepresentation]];
  }
  [[NSUserDefaults standardUserDefaults] setObject:dicts forKey:DefaultsKey];
  [[NSUserDefaults standardUserDefaults] synchronize];
}

@end
