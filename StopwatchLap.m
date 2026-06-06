// SPDX-License-Identifier: GPL-2.0-or-later
// Copyright (C) 2026 Michael Hupp

#import "StopwatchLap.h"

@implementation StopwatchLap

@synthesize index = _index;
@synthesize lapInterval = _lapInterval;
@synthesize totalInterval = _totalInterval;

- (id)initWithIndex:(NSInteger)index
                lap:(NSTimeInterval)lap
              total:(NSTimeInterval)total {
  self = [super init];
  if (self) {
    _index = index;
    _lapInterval = lap;
    _totalInterval = total;
  }
  return self;
}

@end
