// SPDX-License-Identifier: GPL-2.0-or-later
// Copyright (C) 2026 Michael Hupp

#import <AppKit/AppKit.h>

#import "ClockSection.h"

@class ClockFaceView;
@class WorldClockStore;

// Builds and drives the World Clock tab: live local clock on top, a persistent
// table of city times below, and add/remove controls (rows drag to reorder).
@interface WorldClockController
    : NSObject <NSTableViewDataSource, NSTableViewDelegate, ClockSection>
{
  NSView *_view;
  ClockFaceView *_clockFace;
  NSTextField *_digitalLabel;
  NSTextField *_meridianLabel;
  NSTextField *_dateLabel;
  NSTextField *_locationLabel;
  NSTextField *_offsetLabel;
  NSTableView *_tableView;
  NSButton *_removeButton;

  WorldClockStore *_store;
  NSTimer *_timer;

  NSDateFormatter *_digitalFormatter;
  NSDateFormatter *_dateFormatter;
  NSDateFormatter *_rowTimeFormatter;
}

// The tab's content view.
- (NSView *)view;

@end
