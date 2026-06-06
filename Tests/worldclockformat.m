// SPDX-License-Identifier: GPL-2.0-or-later
// Copyright (C) 2026 Michael Hupp

#import <Foundation/Foundation.h>
#import "Testing.h"
#import "WorldClockFormat.h"

// Deterministic tests for the offset/day-word logic. We pin the "local" zone to
// UTC via +setDefaultTimeZone: (localTimeZone resolves to the default zone), and
// use fixed January instants so DST is never in play for the zones tested.

int main(void) {
  NSAutoreleasePool *pool = [NSAutoreleasePool new];

  [NSTimeZone setDefaultTimeZone:[NSTimeZone timeZoneWithName:@"UTC"]];

  NSDate *midnight = [NSDate dateWithTimeIntervalSince1970:1704067200.0]; // 2024-01-01 00:00 UTC
  NSDate *evening = [NSDate dateWithTimeIntervalSince1970:1704150000.0];  // 2024-01-01 23:00 UTC

  NSTimeZone *utc = [NSTimeZone timeZoneWithName:@"UTC"];
  NSTimeZone *ny = [NSTimeZone timeZoneWithName:@"America/New_York"];   // UTC-5 in January
  NSTimeZone *kolkata = [NSTimeZone timeZoneWithName:@"Asia/Kolkata"];  // UTC+5:30, no DST
  NSTimeZone *tokyo = [NSTimeZone timeZoneWithName:@"Asia/Tokyo"];      // UTC+9, no DST

  START_SET("offset minutes")
  PASS(WCOffsetMinutesFromLocal(utc, midnight) == 0, "local zone has zero offset");
  PASS(WCOffsetMinutesFromLocal(ny, midnight) == -300, "New York is -300 min (UTC-5) in January");
  PASS(WCOffsetMinutesFromLocal(kolkata, midnight) == 330, "Kolkata is +330 min (UTC+5:30)");
  PASS(WCOffsetMinutesFromLocal(tokyo, midnight) == 540, "Tokyo is +540 min (UTC+9)");
  END_SET("offset minutes")

  // Pass explicit English tokens (HRS / Today / Tomorrow / Yesterday) so these
  // assertions are independent of the UI language.
  START_SET("offset string")
  PASS_EQUAL(WCOffsetString(utc, midnight, @"HRS"), @"+0HRS", "zero offset");
  PASS_EQUAL(WCOffsetString(ny, midnight, @"HRS"), @"-5HRS", "negative whole-hour offset");
  PASS_EQUAL(WCOffsetString(tokyo, midnight, @"HRS"), @"+9HRS", "positive whole-hour offset");
  PASS_EQUAL(WCOffsetString(kolkata, midnight, @"HRS"), @"+5:30HRS", "half-hour offset shows minutes");
  END_SET("offset string")

  START_SET("day word / indicator")
  PASS_EQUAL(WCDayWord(tokyo, midnight, @"Today", @"Tomorrow", @"Yesterday"), @"Today",
             "Tokyo same calendar day at UTC midnight");
  PASS_EQUAL(WCDayWord(ny, midnight, @"Today", @"Tomorrow", @"Yesterday"), @"Yesterday",
             "New York still Dec 31 at UTC midnight");
  PASS_EQUAL(WCDayWord(tokyo, evening, @"Today", @"Tomorrow", @"Yesterday"), @"Tomorrow",
             "Tokyo rolls into Jan 2 at 23:00 UTC");
  PASS_EQUAL(WCDayIndicator(tokyo, midnight, @"Tomorrow", @"Yesterday"), @"",
             "same day yields a blank indicator");
  PASS_EQUAL(WCDayIndicator(ny, midnight, @"Tomorrow", @"Yesterday"), @"Yesterday",
             "different day yields the word");
  END_SET("day word / indicator")

  [pool release];
  return 0;
}
