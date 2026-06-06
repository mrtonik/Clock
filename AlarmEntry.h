// SPDX-License-Identifier: GPL-2.0-or-later
// Copyright (C) 2026 Michael Hupp

#import <Foundation/Foundation.h>

@class NSCalendar;

// One persisted alarm: a wall-clock time, a label, the sound to ring, and a
// weekday repeat mask. repeatMask bit (weekday-1) is set for each repeating day
// (NSCalendar weekday numbering: 1 = Sunday … 7 = Saturday). A zero mask means
// the alarm fires once, at its next hour:minute, then disables itself.
@interface AlarmEntry : NSObject
{
  BOOL _enabled;
  NSInteger _hour;       // 0–23
  NSInteger _minute;     // 0–59
  NSString *_label;
  NSString *_soundName;  // base name under /System/Library/Sounds
  NSUInteger _repeatMask;
}

@property (assign) BOOL enabled;
@property (assign) NSInteger hour;
@property (assign) NSInteger minute;
@property (copy) NSString *label;
@property (copy) NSString *soundName;
@property (assign) NSUInteger repeatMask;

// The next instant at hour:minute strictly after `date` falling on an enabled
// weekday; for a zero mask, simply the next hour:minute (today or tomorrow).
// nil only if the calendar can't build the date.
- (NSDate *)nextFireDateAfter:(NSDate *)date calendar:(NSCalendar *)cal;

// Serialization for NSUserDefaults.
- (NSDictionary *)dictionaryRepresentation;
+ (AlarmEntry *)entryWithDictionary:(NSDictionary *)dict;

@end
