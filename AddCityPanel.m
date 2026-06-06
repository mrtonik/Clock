// SPDX-License-Identifier: GPL-2.0-or-later
// Copyright (C) 2026 Michael Hupp

#import "AddCityPanel.h"

#import "AppMetrics.h"
#import "CityDatabase.h"
#import "ClockUI.h"

@implementation AddCityPanel

- (void)dealloc {
  [_panel release];
  [_results release];
  [super dealloc];
}

- (void)build {
  CGFloat margin = APPM_MARGIN_SIDE;
  CGFloat buttonH = APPM_BUTTON_H;
  CGFloat searchH = APPM_TEXTFIELD_H;

  // Size the window so the widest "City, Country" row fits without clipping.
  // Measure in the same font the table's default cell uses to render rows.
  NSFont *listFont = [[[[NSTextFieldCell alloc] initTextCell:@""] autorelease] font];
  if (listFont == nil) {
    listFont = [NSFont systemFontOfSize:[NSFont systemFontSize]];
  }
  NSDictionary *listAttrs =
      [NSDictionary dictionaryWithObject:listFont forKey:NSFontAttributeName];
  CGFloat widest = 0.0;
  NSEnumerator *ce = [[[CityDatabase sharedDatabase] allCities] objectEnumerator];
  CityRecord *rec;
  while ((rec = [ce nextObject]) != nil) {
    CGFloat w = [[rec displayName] sizeWithAttributes:listAttrs].width;
    if (w > widest) {
      widest = w;
    }
  }
  CGFloat colW = ceil(widest) + 10.0;  // text + cell inset
  CGFloat width = colW + [NSScroller scrollerWidth] + 4.0 + 2.0 * margin;

  NSRect frame = NSMakeRect(0, 0, width, 380);
  _panel = [[NSPanel alloc] initWithContentRect:frame
                                      styleMask:(NSTitledWindowMask | NSClosableWindowMask |
                                                 NSResizableWindowMask)
                                        backing:NSBackingStoreBuffered
                                          defer:NO];
  [_panel setTitle:NSLocalizedString(@"Add City", @"add-city panel title")];
  [_panel setMinSize:NSMakeSize(280, 240)];
  NSView *content = [_panel contentView];

  // A plain text field as the search bar: the themed NSSearchField widget is
  // not renderable on this GUI backend, so we filter live on text changes.
  _searchField = [[[NSTextField alloc]
      initWithFrame:NSMakeRect(margin, frame.size.height - APPM_MARGIN_TOP - searchH,
                               width - 2 * margin, searchH)] autorelease];
  [_searchField setAutoresizingMask:(NSViewWidthSizable | NSViewMinYMargin)];
  [_searchField setDelegate:self];
  [[_searchField cell] setPlaceholderString:NSLocalizedString(@"Search cities", @"search placeholder")];
  [content addSubview:_searchField];

  CGFloat listTop = frame.size.height - APPM_MARGIN_TOP - searchH - APPM_SPACE_8;
  CGFloat listBottom = APPM_MARGIN_BOTTOM + buttonH + APPM_SPACE_8;
  NSRect scrollFrame =
      NSMakeRect(margin, listBottom, width - 2 * margin, listTop - listBottom);
  NSScrollView *scroll = [[[NSScrollView alloc] initWithFrame:scrollFrame] autorelease];
  [scroll setHasVerticalScroller:YES];
  [scroll setBorderType:NSBezelBorder];
  [scroll setAutoresizingMask:(NSViewWidthSizable | NSViewHeightSizable)];

  _tableView = [[[NSTableView alloc] initWithFrame:[scroll bounds]] autorelease];
  NSTableColumn *col = [[[NSTableColumn alloc] initWithIdentifier:@"city"] autorelease];
  [[col headerCell] setStringValue:NSLocalizedString(@"City", @"column header")];
  [col setWidth:colW];
  [_tableView addTableColumn:col];
  [_tableView setHeaderView:nil];
  [_tableView setDataSource:self];
  [_tableView setDelegate:self];
  [_tableView setTarget:self];
  [_tableView setDoubleAction:@selector(add:)];
  [scroll setDocumentView:_tableView];
  [content addSubview:scroll];

  CGFloat btnW = 84.0;
  CGFloat addX = width - margin - btnW;
  CGFloat cancelX = addX - APPM_BUTTON_HGAP - btnW;
  NSButton *cancel = ClockMakeButton(NSLocalizedString(@"Cancel", @"button"),
                                     NSMakeRect(cancelX, APPM_MARGIN_BOTTOM, btnW, buttonH), self,
                                     @selector(cancel:));
  [cancel setKeyEquivalent:@"\033"];  // Esc cancels (HIG)
  [cancel setAutoresizingMask:(NSViewMinXMargin | NSViewMaxYMargin)];
  [content addSubview:cancel];

  _addButton = ClockMakeButton(NSLocalizedString(@"Add", @"button"),
                               NSMakeRect(addX, APPM_MARGIN_BOTTOM, btnW, buttonH), self,
                               @selector(add:));
  [_addButton setKeyEquivalent:@"\r"];
  [_addButton setEnabled:NO];
  [_addButton setAutoresizingMask:(NSViewMinXMargin | NSViewMaxYMargin)];
  [content addSubview:_addButton];

  _results = [[[CityDatabase sharedDatabase] allCities] retain];
  [_tableView reloadData];
}

- (void)updateResultsForQuery:(NSString *)query {
  [_results release];
  _results = [[[CityDatabase sharedDatabase] citiesMatching:query] retain];
  [_tableView reloadData];
  [_addButton setEnabled:NO];
}

- (CityRecord *)runModal {
  [self build];
  [_panel center];
  [_panel makeKeyAndOrderFront:nil];
  [_panel makeFirstResponder:_searchField];
  NSInteger code = [NSApp runModalForWindow:_panel];
  [_panel orderOut:nil];

  CityRecord *chosen = nil;
  NSInteger row = [_tableView selectedRow];
  if (code == 1 && row >= 0 && row < (NSInteger)[_results count]) {
    chosen = [[[_results objectAtIndex:row] retain] autorelease];
  }
  return chosen;
}

- (void)add:(id)sender {
  if ([_tableView selectedRow] < 0) {
    return;
  }
  [NSApp stopModalWithCode:1];
}

- (void)cancel:(id)sender {
  [NSApp stopModalWithCode:0];
}

// NSSearchField (NSTextField) live filtering.
- (void)controlTextDidChange:(NSNotification *)note {
  [self updateResultsForQuery:[_searchField stringValue]];
}

// NSTableViewDataSource / delegate.
- (NSInteger)numberOfRowsInTableView:(NSTableView *)tableView {
  return [_results count];
}

- (id)tableView:(NSTableView *)tableView
    objectValueForTableColumn:(NSTableColumn *)column
                          row:(NSInteger)row {
  return [[_results objectAtIndex:row] displayName];
}

- (void)tableViewSelectionDidChange:(NSNotification *)note {
  [_addButton setEnabled:([_tableView selectedRow] >= 0)];
}

@end
