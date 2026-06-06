// SPDX-License-Identifier: GPL-2.0-or-later
// Copyright (C) 2026 Michael Hupp

#import <AppKit/AppKit.h>

@class CityRecord;

// Modal city picker: a search field on top over a results table. Returns the
// chosen CityRecord, or nil if cancelled.
@interface AddCityPanel : NSObject <NSTextFieldDelegate, NSTableViewDataSource, NSTableViewDelegate>
{
  NSPanel *_panel;
  NSTextField *_searchField;
  NSTableView *_tableView;
  NSButton *_addButton;
  NSArray *_results;
}

- (CityRecord *)runModal;

@end
