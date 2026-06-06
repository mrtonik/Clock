// SPDX-License-Identifier: GPL-2.0-or-later
// Copyright (C) 2026 Michael Hupp

#import <Foundation/Foundation.h>

@class NSTimeZone;

// One persisted world-clock row: a time zone plus its prettified label.
// The time zone name is canonical; the display name is recomputed on load.
@interface WorldClockEntry : NSObject
{
  NSString *_timeZoneName;
  NSString *_displayName;
}

@property (copy) NSString *timeZoneName;
@property (copy) NSString *displayName;

- (id)initWithTimeZoneName:(NSString *)tzName displayName:(NSString *)displayName;

// Resolved time zone for this entry (nil if the name is unknown).
- (NSTimeZone *)timeZone;

// Serialization for NSUserDefaults.
- (NSDictionary *)dictionaryRepresentation;
+ (WorldClockEntry *)entryWithDictionary:(NSDictionary *)dict;

@end
