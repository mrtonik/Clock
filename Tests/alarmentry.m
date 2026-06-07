// SPDX-License-Identifier: GPL-2.0-or-later
// Copyright (C) 2026 Michael Hupp

#import <Foundation/Foundation.h>
#import "Testing.h"
#import "AlarmEntry.h"

// (De)serialization for AlarmEntry — the round-trip the alarm store persists, and
// the defensive decoding of hand-edited / corrupt / wrong-typed plists.

int main(void) {
  NSAutoreleasePool *pool = [NSAutoreleasePool new];

  START_SET("round-trip")
  AlarmEntry *a = [[[AlarmEntry alloc] init] autorelease];
  [a setEnabled:YES];
  [a setHour:6];
  [a setMinute:45];
  [a setLabel:@"Wake"];
  [a setSoundName:@"Glass"];
  [a setRepeatMask:0x3E];  // weekdays
  AlarmEntry *b = [AlarmEntry entryWithDictionary:[a dictionaryRepresentation]];
  PASS(b != nil, "decodes a serialized entry");
  PASS([b enabled] == YES, "enabled survives");
  PASS([b hour] == 6 && [b minute] == 45, "time survives");
  PASS([[b label] isEqualToString:@"Wake"], "label survives");
  PASS([[b soundName] isEqualToString:@"Glass"], "sound survives");
  PASS([b repeatMask] == 0x3E, "repeat mask survives");
  END_SET("round-trip")

  START_SET("rejects non-dictionaries")
  PASS([AlarmEntry entryWithDictionary:nil] == nil, "nil -> nil");
  PASS([AlarmEntry entryWithDictionary:(NSDictionary *)[NSArray array]] == nil, "array -> nil");
  END_SET("rejects non-dictionaries")

  START_SET("clamps / sanitizes corrupt fields")
  AlarmEntry *hi = [AlarmEntry entryWithDictionary:
      [NSDictionary dictionaryWithObjectsAndKeys:[NSNumber numberWithInt:99], @"hour",
                                                 [NSNumber numberWithInt:99], @"minute", nil]];
  PASS([hi hour] == 23, "hour 99 clamps to 23");
  PASS([hi minute] == 59, "minute 99 clamps to 59");
  AlarmEntry *lo = [AlarmEntry entryWithDictionary:
      [NSDictionary dictionaryWithObjectsAndKeys:[NSNumber numberWithInt:-5], @"hour", nil]];
  PASS([lo hour] == 0, "negative hour clamps to 0");
  AlarmEntry *mask = [AlarmEntry entryWithDictionary:
      [NSDictionary dictionaryWithObject:[NSNumber numberWithInt:0xFFFF] forKey:@"repeatMask"]];
  PASS([mask repeatMask] == 0x7F, "repeat mask masked to 7 bits");
  AlarmEntry *badlabel = [AlarmEntry entryWithDictionary:
      [NSDictionary dictionaryWithObject:[NSNumber numberWithInt:42] forKey:@"label"]];
  PASS([[badlabel label] isEqualToString:@""], "non-string label -> empty");
  END_SET("clamps / sanitizes corrupt fields")

  START_SET("defaults-tool string values decode")
  // The `defaults` tool stores scalars as strings; -integerValue must still work.
  AlarmEntry *strs = [AlarmEntry entryWithDictionary:
      [NSDictionary dictionaryWithObjectsAndKeys:@"14", @"hour", @"30", @"minute",
                                                 @"3", @"repeatMask", nil]];
  PASS([strs hour] == 14 && [strs minute] == 30, "string time decodes");
  PASS([strs repeatMask] == 3, "string mask decodes");
  END_SET("defaults-tool string values decode")

  START_SET("missing keys -> safe defaults")
  AlarmEntry *empty = [AlarmEntry entryWithDictionary:[NSDictionary dictionary]];
  PASS(empty != nil, "empty dict still yields an entry");
  PASS([empty enabled] == NO && [empty hour] == 0 && [empty minute] == 0, "zero defaults");
  PASS([[empty label] isEqualToString:@""], "missing label -> empty");
  PASS([empty repeatMask] == 0, "missing mask -> 0 (fires once)");
  END_SET("missing keys -> safe defaults")

  [pool release];
  return 0;
}
