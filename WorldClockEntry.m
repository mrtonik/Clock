// SPDX-License-Identifier: GPL-2.0-or-later
// Copyright (C) 2026 Michael Hupp

#import "WorldClockEntry.h"
#import "CityDatabase.h"

@implementation WorldClockEntry

@synthesize timeZoneName = _timeZoneName;
@synthesize displayName = _displayName;

- (id)initWithTimeZoneName:(NSString *)tzName displayName:(NSString *)displayName {
  self = [super init];
  if (self) {
    _timeZoneName = [tzName copy];
    _displayName = [displayName copy];
  }
  return self;
}

- (void)dealloc {
  [_timeZoneName release];
  [_displayName release];
  [super dealloc];
}

- (NSTimeZone *)timeZone {
  return [NSTimeZone timeZoneWithName:_timeZoneName];
}

- (NSDictionary *)dictionaryRepresentation {
  return [NSDictionary dictionaryWithObjectsAndKeys:_timeZoneName ? _timeZoneName : @"",
                                                    @"timeZoneName",
                                                    _displayName ? _displayName : @"",
                                                    @"displayName", nil];
}

+ (WorldClockEntry *)entryWithDictionary:(NSDictionary *)dict {
  NSString *tzName = [dict objectForKey:@"timeZoneName"];
  if ([tzName length] == 0) {
    return nil;
  }
  // Recompute the display name so renamed/relocalized labels stay fresh.
  NSString *name = [CityDatabase displayNameForTimeZoneName:tzName];
  return [[[self alloc] initWithTimeZoneName:tzName displayName:name] autorelease];
}

@end
