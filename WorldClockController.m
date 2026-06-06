// SPDX-License-Identifier: GPL-2.0-or-later
// Copyright (C) 2026 Michael Hupp

#import "WorldClockController.h"

#import "AddCityPanel.h"
#import "AppMetrics.h"
#import "CityDatabase.h"
#import "ClockFaceView.h"
#import "ClockMenuTags.h"
#import "ClockUI.h"
#import "WorldClockCityCell.h"
#import "WorldClockEntry.h"
#import "WorldClockTableView.h"
#import "WorldClockTimeCell.h"
#import "WorldClockFormat.h"
#import "WorldClockStore.h"

static NSString *const RowPboardType = @"WorldClockRowPboardType";

@implementation WorldClockController

- (id)init {
  self = [super init];
  if (self) {
    _store = [[WorldClockStore alloc] init];
    [_store load];
    [self setUpFormatters];
    [self buildView];
    [[NSNotificationCenter defaultCenter] addObserver:self
                                             selector:@selector(storeChanged:)
                                                 name:WorldClockStoreDidChangeNotification
                                               object:_store];
    _timer = [[NSTimer scheduledTimerWithTimeInterval:1.0
                                               target:self
                                             selector:@selector(tick:)
                                             userInfo:nil
                                              repeats:YES] retain];
    [self tick:nil];
  }
  return self;
}

- (void)dealloc {
  [[NSNotificationCenter defaultCenter] removeObserver:self];
  [_timer invalidate];
  [_timer release];
  [_view release];
  [_store release];
  [_digitalFormatter release];
  [_dateFormatter release];
  [_rowTimeFormatter release];
  [super dealloc];
}

- (NSView *)view {
  return _view;
}

- (void)setUpFormatters {
  NSLocale *locale = [NSLocale currentLocale];

  _digitalFormatter = [[NSDateFormatter alloc] init];
  [_digitalFormatter setLocale:locale];
  [_digitalFormatter setDateStyle:NSDateFormatterNoStyle];
  [_digitalFormatter setTimeStyle:NSDateFormatterMediumStyle];

  _dateFormatter = [[NSDateFormatter alloc] init];
  [_dateFormatter setLocale:locale];
  [_dateFormatter setDateStyle:NSDateFormatterFullStyle];
  [_dateFormatter setTimeStyle:NSDateFormatterNoStyle];

  _rowTimeFormatter = [[NSDateFormatter alloc] init];
  [_rowTimeFormatter setLocale:locale];
  [_rowTimeFormatter setDateStyle:NSDateFormatterNoStyle];
  [_rowTimeFormatter setTimeStyle:NSDateFormatterShortStyle];
}

- (void)buildView {
  CGFloat W = APPM_SECTION_W, H = APPM_SECTION_H;
  CGFloat margin = APPM_MARGIN_SIDE;
  CGFloat topPanelH = 130.0;
  // Reserve a full standard-button row (APPM_BUTTON_H), like the Alarms and Stopwatch
  // sections, so the list's bottom edge lines up across all tabs even though the +/−
  // buttons themselves are the small variant.
  CGFloat bottomBarH = APPM_MARGIN_BOTTOM + APPM_BUTTON_H + APPM_SPACE_8;

  _view = [[NSView alloc] initWithFrame:NSMakeRect(0, 0, W, H)];

  // ---- Top panel: analog clock + digital readout ----
  NSView *top = [[[NSView alloc]
      initWithFrame:NSMakeRect(0, H - topPanelH, W, topPanelH)] autorelease];
  [top setAutoresizingMask:(NSViewWidthSizable | NSViewMinYMargin)];
  [_view addSubview:top];

  CGFloat faceSize = 104.0;
  _clockFace = [[[ClockFaceView alloc]
      initWithFrame:NSMakeRect(margin + 6, (topPanelH - faceSize) / 2.0, faceSize, faceSize)]
      autorelease];
  [_clockFace setTimeZone:[NSTimeZone localTimeZone]];
  [_clockFace setAutoresizingMask:NSViewMaxXMargin];
  [top addSubview:_clockFace];

  CGFloat tx = margin + 6 + faceSize + 20;
  CGFloat tw = W - tx - margin;

  // The time and its AM/PM marker are separate labels: the numeric part stays
  // left-aligned at tx (so it lines up with the date/location below), while the
  // meridian is pinned at a fixed x so it never slides as the digits change
  // width. Size that x to the widest possible time so the time never overruns it.
  NSDictionary *digitalAttrs =
      [NSDictionary dictionaryWithObject:APPM_FONT_DISPLAY forKey:NSFontAttributeName];
  CGFloat timeMaxW = ceil([self maxNumericTimeWidthWithAttributes:digitalAttrs]);
  CGFloat meridianGap = 6.0;
  CGFloat meridianX = tx + timeMaxW + meridianGap;

  _digitalLabel = ClockMakeLabel(NSMakeRect(tx, 74, timeMaxW, 36), APPM_FONT_DISPLAY,
                                 NSNaturalTextAlignment);
  [_digitalLabel setAutoresizingMask:(NSViewMaxXMargin | NSViewMinYMargin)];
  _meridianLabel = ClockMakeLabel(NSMakeRect(meridianX, 74, W - meridianX - margin, 36),
                                  APPM_FONT_DISPLAY, NSNaturalTextAlignment);
  [_meridianLabel setAutoresizingMask:(NSViewMaxXMargin | NSViewMinYMargin)];
  _dateLabel = ClockMakeLabel(NSMakeRect(tx, 52, tw, 18), APPM_FONT_BODY, NSNaturalTextAlignment);
  [_dateLabel setAutoresizingMask:(NSViewWidthSizable | NSViewMinYMargin)];
  _locationLabel = ClockMakeLabel(NSMakeRect(tx, 32, tw, 18), APPM_FONT_BODY, NSNaturalTextAlignment);
  [_locationLabel setAutoresizingMask:(NSViewWidthSizable | NSViewMinYMargin)];
  _offsetLabel = ClockMakeLabel(NSMakeRect(tx, 14, tw, 16), APPM_FONT_SMALL, NSNaturalTextAlignment);
  [_offsetLabel setAutoresizingMask:(NSViewWidthSizable | NSViewMinYMargin)];
  [_offsetLabel setTextColor:[NSColor darkGrayColor]];
  [top addSubview:_digitalLabel];
  [top addSubview:_meridianLabel];
  [top addSubview:_dateLabel];
  [top addSubview:_locationLabel];
  [top addSubview:_offsetLabel];

  // ---- City table ----
  NSRect scrollFrame =
      NSMakeRect(margin, bottomBarH, W - 2 * margin, H - topPanelH - bottomBarH - 4);
  NSScrollView *scroll = [[[NSScrollView alloc] initWithFrame:scrollFrame] autorelease];
  [scroll setHasVerticalScroller:YES];
  [scroll setBorderType:NSBezelBorder];
  [scroll setAutoresizingMask:(NSViewWidthSizable | NSViewHeightSizable)];

  _tableView = [[[WorldClockTableView alloc] initWithFrame:[scroll bounds]] autorelease];
  [_tableView setRowHeight:50.0];
  [_tableView setIntercellSpacing:NSMakeSize(3.0, 14.0)];
  [_tableView setAllowsMultipleSelection:NO];

  NSTableColumn *cityCol = [[[NSTableColumn alloc] initWithIdentifier:@"city"] autorelease];
  [[cityCol headerCell] setStringValue:NSLocalizedString(@"City", @"column header")];
  [cityCol setDataCell:[[[WorldClockCityCell alloc] init] autorelease]];
  [cityCol setWidth:300];
  [cityCol setEditable:NO];
  [_tableView addTableColumn:cityCol];

  NSTableColumn *timeCol = [[[NSTableColumn alloc] initWithIdentifier:@"time"] autorelease];
  [[timeCol headerCell] setStringValue:NSLocalizedString(@"Time", @"column header")];
  [timeCol setDataCell:[[[WorldClockTimeCell alloc] init] autorelease]];
  [timeCol setWidth:130];
  [timeCol setEditable:NO];
  [_tableView addTableColumn:timeCol];

  [_tableView setHeaderView:nil];
  [_tableView setDataSource:self];
  [_tableView setDelegate:self];
  [_tableView registerForDraggedTypes:[NSArray arrayWithObject:RowPboardType]];
  [scroll setDocumentView:_tableView];
  [_view addSubview:scroll];

  // ---- Bottom bar: + / - ----
  // Bottom-align the +/− on the bottom margin, like the Alarms/Stopwatch buttons.
  CGFloat by = APPM_MARGIN_BOTTOM;
  NSButton *add = ClockMakeButton(@"+", NSMakeRect(margin, by, 30, APPM_BUTTON_SMALL_H), self,
                                  @selector(addCity:));
  [add setAutoresizingMask:NSViewMaxYMargin];
  [_view addSubview:add];

  _removeButton = ClockMakeButton(@"−", NSMakeRect(margin + 30 + APPM_SPACE_8, by, 30,
                                                   APPM_BUTTON_SMALL_H),
                                  self, @selector(removeCity:));
  [_removeButton setEnabled:NO];
  [_removeButton setAutoresizingMask:NSViewMaxYMargin];
  [_view addSubview:_removeButton];
}

// ---- Live updates ----

// Split a localized time string into its numeric part and the AM/PM marker.
// A 24-hour locale has no meridian symbol, so the marker comes back empty.
- (void)splitTime:(NSString *)full
          numeric:(NSString **)numericOut
         meridian:(NSString **)meridianOut {
  NSString *am = [_digitalFormatter AMSymbol];
  NSString *pm = [_digitalFormatter PMSymbol];
  NSString *symbol = nil;
  if ([pm length] > 0 && [full rangeOfString:pm].location != NSNotFound) {
    symbol = pm;
  } else if ([am length] > 0 && [full rangeOfString:am].location != NSNotFound) {
    symbol = am;
  }

  NSString *timePart = full;
  NSString *meridian = @"";
  if (symbol != nil) {
    meridian = symbol;
    timePart = [[full stringByReplacingOccurrencesOfString:symbol withString:@""]
        stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
  }
  if (numericOut != NULL) {
    *numericOut = timePart;
  }
  if (meridianOut != NULL) {
    *meridianOut = meridian;
  }
}

// The numeric time (meridian stripped) for a UTC wall-clock h:m:s — used to
// drive the label and to measure the widest string. The caller sets the
// formatter's time zone.
- (NSString *)numericTimeForHour:(NSInteger)h minute:(NSInteger)m second:(NSInteger)s {
  NSDate *d = [NSDate dateWithTimeIntervalSince1970:(NSTimeInterval)(h * 3600 + m * 60 + s)];
  NSString *numeric = nil;
  [self splitTime:[_digitalFormatter stringFromDate:d] numeric:&numeric meridian:NULL];
  return numeric;
}

// Widest numeric time the current locale renders, so the meridian can sit just
// past it. Field widths are additive, so find the widest hour and the widest
// 2-digit field (minutes and seconds share the same 00–59 format) and measure
// the two together.
- (CGFloat)maxNumericTimeWidthWithAttributes:(NSDictionary *)attrs {
  [_digitalFormatter setTimeZone:[NSTimeZone timeZoneWithName:@"UTC"]];
  NSInteger bestHour = 0;
  NSInteger bestField = 0;
  CGFloat best = 0.0;
  for (NSInteger h = 0; h < 24; h++) {
    CGFloat w = [[self numericTimeForHour:h minute:0 second:0] sizeWithAttributes:attrs].width;
    if (w > best) {
      best = w;
      bestHour = h;
    }
  }
  best = 0.0;
  for (NSInteger n = 0; n < 60; n++) {
    CGFloat w = [[self numericTimeForHour:bestHour minute:n second:0] sizeWithAttributes:attrs].width;
    if (w > best) {
      best = w;
      bestField = n;
    }
  }
  return [[self numericTimeForHour:bestHour minute:bestField second:bestField]
      sizeWithAttributes:attrs].width;
}

- (void)setDigitalTime:(NSString *)full {
  NSString *numeric = nil;
  NSString *meridian = nil;
  [self splitTime:full numeric:&numeric meridian:&meridian];
  [_digitalLabel setStringValue:numeric];
  [_meridianLabel setStringValue:meridian];
}

- (void)tick:(NSTimer *)timer {
  NSDate *now = [NSDate date];
  NSTimeZone *local = [NSTimeZone localTimeZone];
  [_digitalFormatter setTimeZone:local];
  [_dateFormatter setTimeZone:local];

  [self setDigitalTime:[_digitalFormatter stringFromDate:now]];
  [_dateLabel setStringValue:[_dateFormatter stringFromDate:now]];
  [_locationLabel setStringValue:[CityDatabase displayNameForTimeZoneName:[local name]]];
  [_offsetLabel setStringValue:WCSubtitle(local, now,
                                          NSLocalizedString(@"Today", @"relative day"),
                                          NSLocalizedString(@"Tomorrow", @"relative day"),
                                          NSLocalizedString(@"Yesterday", @"relative day"),
                                          NSLocalizedString(@"HRS", @"hours-offset unit"))];

  [_clockFace setNeedsDisplay:YES];
  [_tableView reloadData];
}

- (void)storeChanged:(NSNotification *)note {
  [_tableView reloadData];
  [self updateButtons];
}

- (void)updateButtons {
  [_removeButton setEnabled:([_tableView selectedRow] >= 0)];
  // Main-menu items are validated lazily (only when their menu is shown), so
  // "Remove City" would stay stale-disabled after the selection changes. Force
  // the City submenu to re-validate now so the menu tracks the selection.
  [[[[NSApp mainMenu] itemWithTag:ClockMenuTagCity] submenu] update];
}

// ---- Actions ----

- (void)addCity:(id)sender {
  AddCityPanel *picker = [[[AddCityPanel alloc] init] autorelease];
  CityRecord *rec = [picker runModal];
  if (rec == nil) {
    return;
  }
  WorldClockEntry *entry = [[[WorldClockEntry alloc] initWithTimeZoneName:[rec timeZoneName]
                                                             displayName:[rec displayName]]
      autorelease];
  [_store addEntry:entry];
}

- (void)removeCity:(id)sender {
  NSInteger row = [_tableView selectedRow];
  if (row >= 0) {
    [_store removeEntryAtIndex:row];
  }
}

// "Remove City" follows the − button: only enabled with a row selected.
- (BOOL)validateMenuItem:(NSMenuItem *)item {
  if ([item action] == @selector(removeCity:)) {
    return ([_tableView selectedRow] >= 0);
  }
  return YES;
}

// ClockSection: what Edit → Copy copies for this tab — the selected city's time,
// or the main clock's local time when nothing is selected. Each matches the
// format shown in its place (rows omit seconds; the big readout includes them).
- (NSString *)copyableString {
  NSDate *now = [NSDate date];
  NSInteger row = [_tableView selectedRow];
  if (row >= 0) {
    NSTimeZone *tz = [[_store entryAtIndex:row] timeZone];
    if (tz == nil) {
      return nil;
    }
    [_rowTimeFormatter setTimeZone:tz];
    return [_rowTimeFormatter stringFromDate:now];
  }
  [_digitalFormatter setTimeZone:[NSTimeZone localTimeZone]];
  return [_digitalFormatter stringFromDate:now];
}

// ---- NSTableView data source ----

- (NSInteger)numberOfRowsInTableView:(NSTableView *)tableView {
  return [_store count];
}

- (id)tableView:(NSTableView *)tableView
    objectValueForTableColumn:(NSTableColumn *)column
                          row:(NSInteger)row {
  WorldClockEntry *entry = [_store entryAtIndex:row];
  NSString *ident = [column identifier];
  if ([ident isEqualToString:@"city"]) {
    return entry;
  }
  if ([ident isEqualToString:@"time"]) {
    NSTimeZone *tz = [entry timeZone];
    if (tz == nil) {
      return @"--";
    }
    [_rowTimeFormatter setTimeZone:tz];
    return [_rowTimeFormatter stringFromDate:[NSDate date]];
  }
  return @"";
}

- (void)tableViewSelectionDidChange:(NSNotification *)note {
  [self updateButtons];
}

// ---- Drag reordering ----

- (BOOL)tableView:(NSTableView *)tableView
    writeRowsWithIndexes:(NSIndexSet *)rowIndexes
            toPasteboard:(NSPasteboard *)pboard {
  NSData *data = [NSKeyedArchiver archivedDataWithRootObject:rowIndexes];
  [pboard declareTypes:[NSArray arrayWithObject:RowPboardType] owner:self];
  [pboard setData:data forType:RowPboardType];
  return YES;
}

- (NSDragOperation)tableView:(NSTableView *)tableView
                validateDrop:(id<NSDraggingInfo>)info
                 proposedRow:(NSInteger)row
       proposedDropOperation:(NSTableViewDropOperation)op {
  if (op == NSTableViewDropAbove) {
    return NSDragOperationMove;
  }
  return NSDragOperationNone;
}

- (BOOL)tableView:(NSTableView *)tableView
       acceptDrop:(id<NSDraggingInfo>)info
              row:(NSInteger)row
    dropOperation:(NSTableViewDropOperation)op {
  NSData *data = [[info draggingPasteboard] dataForType:RowPboardType];
  NSIndexSet *rows = [NSKeyedUnarchiver unarchiveObjectWithData:data];
  NSUInteger from = [rows firstIndex];
  if (from == NSNotFound) {
    return NO;
  }
  [_store moveEntryAtIndex:from toIndex:row];
  return YES;
}

@end
