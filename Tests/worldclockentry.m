// SPDX-License-Identifier: GPL-2.0-or-later
// Copyright (C) 2026 Michael Hupp

#import <Foundation/Foundation.h>
#import "Testing.h"
#import "WorldClockEntry.h"

// (De)serialization for WorldClockEntry: the time-zone name round-trips, the
// display name is recomputed on load, and a missing/empty zone is rejected.

int main(void) {
  NSAutoreleasePool *pool = [NSAutoreleasePool new];

  START_SET("round-trip")
  WorldClockEntry *a =
      [[[WorldClockEntry alloc] initWithTimeZoneName:@"Europe/Berlin"
                                         displayName:@"stale label"] autorelease];
  WorldClockEntry *b = [WorldClockEntry entryWithDictionary:[a dictionaryRepresentation]];
  PASS(b != nil, "decodes a serialized entry");
  PASS([[b timeZoneName] isEqualToString:@"Europe/Berlin"], "time-zone name survives");
  PASS([[b displayName] length] > 0, "display name recomputed (non-empty)");
  PASS([b timeZone] != nil, "valid zone resolves to an NSTimeZone");
  END_SET("round-trip")

  START_SET("rejects missing / empty zone")
  PASS([WorldClockEntry entryWithDictionary:[NSDictionary dictionary]] == nil, "no key -> nil");
  PASS([WorldClockEntry entryWithDictionary:
           [NSDictionary dictionaryWithObject:@"" forKey:@"timeZoneName"]] == nil,
       "empty zone -> nil");
  END_SET("rejects missing / empty zone")

  START_SET("unknown zone")
  WorldClockEntry *u =
      [WorldClockEntry entryWithDictionary:
          [NSDictionary dictionaryWithObject:@"Mars/Olympus_Mons" forKey:@"timeZoneName"]];
  PASS(u != nil, "unknown but non-empty zone still decodes");
  PASS([u timeZone] == nil, "unknown zone resolves to nil NSTimeZone");
  END_SET("unknown zone")

  [pool release];
  return 0;
}
