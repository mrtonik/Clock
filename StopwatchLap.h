// SPDX-License-Identifier: GPL-2.0-or-later
// Copyright (C) 2026 Michael Hupp

#import <Foundation/Foundation.h>

// One recorded lap: its ordinal, the split since the previous lap, and the
// cumulative elapsed time at the moment it was taken.
@interface StopwatchLap : NSObject
{
  NSInteger _index;
  NSTimeInterval _lapInterval;
  NSTimeInterval _totalInterval;
}

@property (assign) NSInteger index;
@property (assign) NSTimeInterval lapInterval;
@property (assign) NSTimeInterval totalInterval;

- (id)initWithIndex:(NSInteger)index
                lap:(NSTimeInterval)lap
              total:(NSTimeInterval)total;

@end
