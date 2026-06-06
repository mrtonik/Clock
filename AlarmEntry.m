// SPDX-License-Identifier: GPL-2.0-or-later
// Copyright (C) 2026 Michael Hupp

#import "AlarmEntry.h"

@implementation AlarmEntry

@synthesize enabled = _enabled;
@synthesize hour = _hour;
@synthesize minute = _minute;
@synthesize label = _label;
@synthesize soundName = _soundName;
@synthesize repeatMask = _repeatMask;

- (id)init {
  self = [super init];
  if (self) {
    _enabled = YES;
    _hour = 7;
    _minute = 0;
    _label = @"";
    _soundName = @"Glass";
    _repeatMask = 0;
  }
  return self;
}

- (void)dealloc {
  [_label release];
  [_soundName release];
  [super dealloc];
}

- (NSDate *)nextFireDateAfter:(NSDate *)date calendar:(NSCalendar *)cal {
  NSDateComponents *base =
      [cal components:(NSCalendarUnitYear | NSCalendarUnitMonth | NSCalendarUnitDay)
             fromDate:date];
  // Walk forward up to a full week: day+0 catches "later today", day+1..7 the
  // next matching weekday. Out-of-range days normalize across month/year ends.
  for (NSInteger add = 0; add <= 7; add++) {
    NSDateComponents *dc = [[base copy] autorelease];
    [dc setDay:[base day] + add];
    [dc setHour:_hour];
    [dc setMinute:_minute];
    [dc setSecond:0];
    NSDate *candidate = [cal dateFromComponents:dc];
    if (candidate == nil || [candidate timeIntervalSinceDate:date] <= 0.0) {
      continue;  // must be strictly in the future
    }
    if (_repeatMask == 0) {
      return candidate;  // one-shot: the first future hour:minute
    }
    NSInteger weekday =
        [[cal components:NSCalendarUnitWeekday fromDate:candidate] weekday];
    if (_repeatMask & (1U << (weekday - 1))) {
      return candidate;
    }
  }
  return nil;
}

- (NSDictionary *)dictionaryRepresentation {
  return [NSDictionary
      dictionaryWithObjectsAndKeys:[NSNumber numberWithBool:_enabled], @"enabled",
                                   [NSNumber numberWithInteger:_hour], @"hour",
                                   [NSNumber numberWithInteger:_minute], @"minute",
                                   _label ? _label : @"", @"label",
                                   _soundName ? _soundName : @"", @"soundName",
                                   [NSNumber numberWithUnsignedInteger:_repeatMask],
                                   @"repeatMask", nil];
}

+ (AlarmEntry *)entryWithDictionary:(NSDictionary *)dict {
  if (![dict isKindOfClass:[NSDictionary class]]) {
    return nil;
  }
  AlarmEntry *entry = [[[self alloc] init] autorelease];
  [entry setEnabled:[[dict objectForKey:@"enabled"] boolValue]];
  // Clamp into range so a hand-edited or corrupt plist can't drive an out-of-
  // bounds spinner or fire time.
  NSInteger hour = [[dict objectForKey:@"hour"] integerValue];
  NSInteger minute = [[dict objectForKey:@"minute"] integerValue];
  [entry setHour:MAX(0, MIN(23, hour))];
  [entry setMinute:MAX(0, MIN(59, minute))];
  NSString *label = [dict objectForKey:@"label"];
  [entry setLabel:[label isKindOfClass:[NSString class]] ? label : @""];
  NSString *sound = [dict objectForKey:@"soundName"];
  [entry setSoundName:[sound isKindOfClass:[NSString class]] ? sound : @""];
  // -integerValue (unlike -unsignedIntegerValue) is understood by both NSNumber
  // and NSString, so a plist loaded with string values (hand-edited, or written
  // by the `defaults` tool) doesn't throw. The mask is only 7 bits.
  [entry setRepeatMask:((NSUInteger)[[dict objectForKey:@"repeatMask"] integerValue]) & 0x7F];
  return entry;
}

@end
