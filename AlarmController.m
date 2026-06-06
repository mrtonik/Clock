// SPDX-License-Identifier: GPL-2.0-or-later
// Copyright (C) 2026 Michael Hupp

#import "AlarmController.h"

#import "AlarmCell.h"
#import "AlarmEditPanel.h"
#import "AlarmEntry.h"
#import "AlarmScheduleFormat.h"
#import "AlarmStore.h"
#import "AppMetrics.h"
#import "ClockMenuTags.h"
#import "ClockSounds.h"
#import "ClockUI.h"
#import "WorldClockTableView.h"

// The ring loops on fire; cap it so an unattended alarm doesn't sound forever.
static const NSTimeInterval AlarmRingMaxSeconds = 300.0;

@implementation AlarmController

- (id)init {
  self = [super init];
  if (self) {
    _store = [[AlarmStore alloc] init];
    [_store load];
    [self setUpFormatters];
    [self buildView];
    [self updateButtons];
    [[NSNotificationCenter defaultCenter] addObserver:self
                                             selector:@selector(storeChanged:)
                                                 name:AlarmStoreDidChangeNotification
                                               object:_store];
    // Start from the current minute so only future minutes fire (no stale catch-up).
    _lastMinuteKey = (long)(floor([NSDate timeIntervalSinceReferenceDate] / 60.0));
    _checkTimer = [[NSTimer scheduledTimerWithTimeInterval:1.0
                                                    target:self
                                                  selector:@selector(checkAlarms:)
                                                  userInfo:nil
                                                   repeats:YES] retain];
  }
  return self;
}

- (void)dealloc {
  [[NSNotificationCenter defaultCenter] removeObserver:self];
  [_checkTimer invalidate];
  [_checkTimer release];
  [self stopRinging];
  [_timeFormatter release];
  [_onceFormatter release];
  [_store release];
  [_view release];
  [super dealloc];
}

- (NSView *)view {
  return _view;
}

- (void)setUpFormatters {
  NSLocale *locale = [NSLocale currentLocale];

  _timeFormatter = [[NSDateFormatter alloc] init];
  [_timeFormatter setLocale:locale];
  [_timeFormatter setDateStyle:NSDateFormatterNoStyle];
  [_timeFormatter setTimeStyle:NSDateFormatterShortStyle];

  // Weekday + month/day/year, localized — e.g. "Mon, May 13, 2025".
  _onceFormatter = [[NSDateFormatter alloc] init];
  [_onceFormatter setLocale:locale];
  [_onceFormatter setDateFormat:[NSDateFormatter dateFormatFromTemplate:@"EEEMMMdyyyy"
                                                                options:0
                                                                 locale:locale]];
}

// ---- View ----

- (void)buildView {
  CGFloat W = APPM_SECTION_W, H = APPM_SECTION_H;
  CGFloat margin = APPM_MARGIN_SIDE;
  CGFloat headingH = 18.0;
  CGFloat bottomBarH = APPM_MARGIN_BOTTOM + APPM_BUTTON_H + APPM_SPACE_8;

  _view = [[NSView alloc] initWithFrame:NSMakeRect(0, 0, W, H)];

  // ---- Heading ----
  NSTextField *heading =
      ClockMakeLabel(NSMakeRect(margin, H - APPM_MARGIN_TOP - headingH, 200.0, headingH),
                     APPM_FONT_BODY_BOLD, NSNaturalTextAlignment);
  [heading setStringValue:NSLocalizedString(@"Alarms", @"tab/menu")];
  [heading setAutoresizingMask:(NSViewWidthSizable | NSViewMinYMargin)];
  [_view addSubview:heading];

  // ---- Table ----
  CGFloat listTop = H - APPM_MARGIN_TOP - headingH - APPM_SPACE_8;
  NSRect scrollFrame = NSMakeRect(margin, bottomBarH, W - 2 * margin, listTop - bottomBarH);
  NSScrollView *scroll = [[[NSScrollView alloc] initWithFrame:scrollFrame] autorelease];
  [scroll setHasVerticalScroller:YES];
  [scroll setBorderType:NSBezelBorder];
  [scroll setAutoresizingMask:(NSViewWidthSizable | NSViewHeightSizable)];

  _tableView = [[[WorldClockTableView alloc] initWithFrame:[scroll bounds]] autorelease];
  [_tableView setRowHeight:50.0];
  [_tableView setIntercellSpacing:NSMakeSize(3.0, 2.0)];
  [_tableView setAllowsMultipleSelection:NO];

  NSTableColumn *onCol = [[[NSTableColumn alloc] initWithIdentifier:@"on"] autorelease];
  NSButtonCell *check = [[[NSButtonCell alloc] init] autorelease];
  [check setButtonType:NSSwitchButton];
  [check setImagePosition:NSImageOnly];
  [check setTitle:@""];
  [onCol setDataCell:check];
  [onCol setWidth:26.0];
  [onCol setEditable:NO];
  [_tableView addTableColumn:onCol];

  NSTableColumn *alarmCol = [[[NSTableColumn alloc] initWithIdentifier:@"alarm"] autorelease];
  AlarmCell *alarmCell = [[[AlarmCell alloc] init] autorelease];
  [alarmCell setTitleFont:APPM_FONT_LIST_TIME];
  [alarmCol setDataCell:alarmCell];
  [alarmCol setWidth:180.0];
  [alarmCol setEditable:NO];
  [_tableView addTableColumn:alarmCol];

  NSTableColumn *repeatCol = [[[NSTableColumn alloc] initWithIdentifier:@"repeat"] autorelease];
  AlarmCell *repeatCell = [[[AlarmCell alloc] init] autorelease];
  [repeatCell setTitleFont:APPM_FONT_BODY];
  [repeatCol setDataCell:repeatCell];
  [repeatCol setWidth:210.0];
  [repeatCol setEditable:NO];
  [_tableView addTableColumn:repeatCol];

  [_tableView setHeaderView:nil];
  [_tableView setDataSource:self];
  [_tableView setDelegate:self];
  // Single click toggles the checkbox column; double click edits the row.
  [_tableView setTarget:self];
  [_tableView setAction:@selector(onTableClick:)];
  [_tableView setDoubleAction:@selector(onEdit:)];
  [scroll setDocumentView:_tableView];
  [_view addSubview:scroll];

  // ---- Bottom bar: + / - / Edit… ----
  // +/− are small (17px) icon buttons; Edit… is a normal (20px) push button.
  // Bottom-align all three on the bottom margin.
  CGFloat editY = APPM_MARGIN_BOTTOM;
  CGFloat smallY = editY;
  CGFloat removeX = margin + 30 + APPM_SPACE_8;
  CGFloat editX = removeX + 30 + APPM_SPACE_12;
  NSButton *add = ClockMakeButton(@"+", NSMakeRect(margin, smallY, 30, APPM_BUTTON_SMALL_H), self,
                                  @selector(onAdd:));
  [add setAutoresizingMask:NSViewMaxYMargin];
  [_view addSubview:add];

  _removeButton = ClockMakeButton(@"−", NSMakeRect(removeX, smallY, 30, APPM_BUTTON_SMALL_H), self,
                                  @selector(onRemove:));
  [_removeButton setEnabled:NO];
  [_removeButton setAutoresizingMask:NSViewMaxYMargin];
  [_view addSubview:_removeButton];

  // Width fits the localized title (min 69) so "Bearbeiten…"/"Modifier…" don't clip.
  NSString *editTitle = NSLocalizedString(@"Edit…", @"button");
  CGFloat editW = ClockFitButtonWidth([NSArray arrayWithObject:editTitle], APPM_BUTTON_MIN_W);
  _editButton = ClockMakeButton(editTitle, NSMakeRect(editX, editY, editW, APPM_BUTTON_H), self,
                                @selector(onEdit:));
  [_editButton setEnabled:NO];
  [_editButton setAutoresizingMask:NSViewMaxYMargin];
  [_view addSubview:_editButton];
}

// ---- Row formatting ----

- (NSString *)timeStringForHour:(NSInteger)hour minute:(NSInteger)minute {
  NSCalendar *cal = [NSCalendar currentCalendar];
  NSDateComponents *dc = [cal components:(NSCalendarUnitYear | NSCalendarUnitMonth |
                                          NSCalendarUnitDay)
                                fromDate:[NSDate date]];
  [dc setHour:hour];
  [dc setMinute:minute];
  [dc setSecond:0];
  NSDate *date = [cal dateFromComponents:dc];
  return date ? [_timeFormatter stringFromDate:date] : @"";
}

- (NSString *)repeatTitleForEntry:(AlarmEntry *)entry {
  NSUInteger mask = [entry repeatMask];
  switch (AlarmRepeatCategory(mask)) {
    case AlarmRepeatOnce:
      return NSLocalizedString(@"Once", @"alarm repeat");
    case AlarmRepeatEveryDay:
      return NSLocalizedString(@"Every Day", @"alarm repeat");
    case AlarmRepeatWeekdays:
      return NSLocalizedString(@"Weekdays", @"alarm repeat");
    case AlarmRepeatWeekends:
      return NSLocalizedString(@"Weekends", @"alarm repeat");
    case AlarmRepeatCustom:
    default:
      return AlarmDayList(mask, [_timeFormatter shortWeekdaySymbols],
                          [[NSCalendar currentCalendar] firstWeekday]);
  }
}

- (NSString *)repeatDetailForEntry:(AlarmEntry *)entry {
  NSUInteger mask = [entry repeatMask];
  switch (AlarmRepeatCategory(mask)) {
    case AlarmRepeatOnce: {
      NSDate *next = [entry nextFireDateAfter:[NSDate date]
                                     calendar:[NSCalendar currentCalendar]];
      return next ? [_onceFormatter stringFromDate:next] : @"";
    }
    case AlarmRepeatWeekdays:
    case AlarmRepeatWeekends:
      return AlarmDayList(mask, [_timeFormatter shortWeekdaySymbols],
                          [[NSCalendar currentCalendar] firstWeekday]);
    case AlarmRepeatEveryDay:
    case AlarmRepeatCustom:
    default:
      return @"";  // title already carries the full meaning
  }
}

// ---- Firing ----

- (void)checkAlarms:(NSTimer *)timer {
  NSDate *now = [NSDate date];
  long minuteKey = (long)(floor([now timeIntervalSinceReferenceDate] / 60.0));
  if (minuteKey == _lastMinuteKey) {
    return;  // still inside a minute we've already handled
  }
  _lastMinuteKey = minuteKey;

  NSDateComponents *c =
      [[NSCalendar currentCalendar] components:(NSCalendarUnitHour | NSCalendarUnitMinute |
                                                NSCalendarUnitWeekday)
                                      fromDate:now];
  NSInteger hour = [c hour], minute = [c minute], weekday = [c weekday];
  NSUInteger dayBit = (1U << (weekday - 1));

  BOOL rang = NO;
  BOOL disabledAny = NO;
  NSUInteger count = [_store count];
  for (NSUInteger i = 0; i < count; i++) {
    AlarmEntry *entry = [_store entryAtIndex:i];
    if (![entry enabled] || [entry hour] != hour || [entry minute] != minute) {
      continue;
    }
    NSUInteger mask = [entry repeatMask];
    if (mask != 0 && !(mask & dayBit)) {
      continue;  // repeating alarm, but not today
    }
    if (!rang) {
      [self startRingingForEntry:entry];
      rang = YES;
    }
    if (mask == 0) {
      [entry setEnabled:NO];  // one-shot: don't ring again
      disabledAny = YES;
    }
  }
  if (disabledAny) {
    [_store commit];  // persist + reload (unchecks the fired one-shots)
  }
}

// ---- Ringing ----

- (void)startRingingForEntry:(AlarmEntry *)entry {
  [self stopRinging];
  // Sound only if this runtime can actually output it; otherwise the alarm still
  // fires visually (the modal alert below) — it just doesn't ring.
  if ([ClockSounds outputAvailable]) {
    NSString *path = [ClockSounds pathForSoundNamed:[entry soundName]];
    _alarmSound = [[NSSound alloc] initWithContentsOfFile:path byReference:NO];
    [_alarmSound setLoops:YES];  // ring continuously at the backend, no run-loop upkeep
    [_alarmSound play];
  }
  _ringing = YES;
  _ringStart = [NSDate timeIntervalSinceReferenceDate];
  [self showRingAlertForEntry:entry];
}

// Application-modal: an alarm is an app-level event the user must acknowledge, not a
// floating tool (an NSPanel would hide when Clock isn't active, leaving the sound
// playing with no visible Stop). We can't just call -[NSAlert runModal]: GNUstep's
// -runModalForWindow: blocks in DPSPeekEvent (distantFuture) between events and never
// services NSTimers, so neither the 5-minute cap nor the sound-loop upkeep would run.
// Instead we build the alert's panel ourselves (the two steps -runModal does
// internally — _setupPanel / sizePanelToFit, reached via performSelector to stay
// warning-free) and drive the modal session in a loop we own. The Stop button calls
// -stopModal, making runModalSession: return a non-continue code; the cap just breaks.
- (void)showRingAlertForEntry:(AlarmEntry *)entry {
  NSString *label = [[entry label] length] > 0 ? [entry label]
                                               : NSLocalizedString(@"Alarm", @"default alarm label");
  NSAlert *alert = [[[NSAlert alloc] init] autorelease];
  [alert setMessageText:label];
  [alert setInformativeText:[self timeStringForHour:[entry hour] minute:[entry minute]]];
  [alert addButtonWithTitle:NSLocalizedString(@"Stop", @"button")];

  [alert performSelector:@selector(_setupPanel)];  // builds the GSAlertPanel (-window)
  NSWindow *panel = [alert window];
  if ([panel respondsToSelector:@selector(sizePanelToFit)]) {
    [panel performSelector:@selector(sizePanelToFit)];
  }

  NSModalSession session = [NSApp beginModalSessionForWindow:panel];
  while (_ringing) {
    if ([NSDate timeIntervalSinceReferenceDate] - _ringStart >= AlarmRingMaxSeconds) {
      break;  // unattended 5-minute cap
    }
    if ([NSApp runModalSession:session] != NSRunContinuesResponse) {
      break;  // Stop clicked
    }
    if (_alarmSound != nil && ![_alarmSound isPlaying]) {
      [_alarmSound play];  // fallback if the backend ignores setLoops:
    }
    // Pace the loop (~10 Hz) and let the rest of the app's timers/events run.
    [[NSRunLoop currentRunLoop] runMode:NSDefaultRunLoopMode
                             beforeDate:[NSDate dateWithTimeIntervalSinceNow:0.1]];
  }
  [NSApp endModalSession:session];
  [panel orderOut:nil];
  [self stopRinging];
}

- (void)stopRinging {
  _ringing = NO;
  [_alarmSound stop];
  [_alarmSound release];
  _alarmSound = nil;
}

// ---- Selection / buttons ----

- (void)updateButtons {
  BOOL hasSelection = ([_tableView selectedRow] >= 0);
  [_removeButton setEnabled:hasSelection];
  [_editButton setEnabled:hasSelection];
  // Main-menu items validate lazily; force the Alarms submenu to track the
  // selection now (same fix the World Clock uses for "Remove City").
  [[[[NSApp mainMenu] itemWithTag:ClockMenuTagAlarms] submenu] update];
}

- (void)storeChanged:(NSNotification *)note {
  [_tableView reloadData];
  [self updateButtons];
}

// ---- AlarmSection (shared by buttons and the menu) ----

- (void)addAlarm {
  AlarmEditPanel *panel = [[[AlarmEditPanel alloc] init] autorelease];
  AlarmEntry *entry = [panel runModalForAlarm:nil];
  if (entry != nil) {
    [_store addEntry:entry];
  }
}

- (void)editAlarm {
  NSInteger row = [_tableView selectedRow];
  if (row < 0) {
    return;
  }
  AlarmEditPanel *panel = [[[AlarmEditPanel alloc] init] autorelease];
  AlarmEntry *edited = [panel runModalForAlarm:[_store entryAtIndex:row]];
  if (edited != nil) {
    [_store replaceEntryAtIndex:row withEntry:edited];
  }
}

- (void)deleteAlarm {
  NSInteger row = [_tableView selectedRow];
  if (row >= 0) {
    [_store removeEntryAtIndex:row];
  }
}

- (BOOL)canEditSelection {
  return ([_tableView selectedRow] >= 0);
}

- (BOOL)canDeleteSelection {
  return ([_tableView selectedRow] >= 0);
}

- (BOOL)hasEnabledAlarms {
  return [_store hasEnabledAlarms];
}

// ---- Button / table actions ----

- (void)onAdd:(id)sender {
  [self addAlarm];
}

- (void)onRemove:(id)sender {
  [self deleteAlarm];
}

- (void)onEdit:(id)sender {
  [self editAlarm];
}

// Single click in the checkbox column toggles that alarm's enabled flag.
- (void)onTableClick:(id)sender {
  NSInteger col = [_tableView clickedColumn];
  NSInteger row = [_tableView clickedRow];
  if (row < 0 || col < 0) {
    return;
  }
  NSTableColumn *column = [[_tableView tableColumns] objectAtIndex:col];
  if ([[column identifier] isEqualToString:@"on"]) {
    AlarmEntry *entry = [_store entryAtIndex:row];
    [entry setEnabled:![entry enabled]];
    [_store commit];
  }
}

// ---- ClockSection ----

- (NSString *)copyableString {
  NSInteger row = [_tableView selectedRow];
  if (row < 0) {
    return nil;
  }
  AlarmEntry *entry = [_store entryAtIndex:row];
  return [self timeStringForHour:[entry hour] minute:[entry minute]];
}

// ---- NSTableView data source ----

- (NSInteger)numberOfRowsInTableView:(NSTableView *)tableView {
  return [_store count];
}

- (id)tableView:(NSTableView *)tableView
    objectValueForTableColumn:(NSTableColumn *)column
                          row:(NSInteger)row {
  AlarmEntry *entry = [_store entryAtIndex:row];
  NSString *ident = [column identifier];
  if ([ident isEqualToString:@"on"]) {
    return [NSNumber numberWithBool:[entry enabled]];
  }
  if ([ident isEqualToString:@"alarm"]) {
    NSString *label = [entry label] ? [entry label] : @"";
    return [NSDictionary dictionaryWithObjectsAndKeys:
        [self timeStringForHour:[entry hour] minute:[entry minute]], @"title",
        label, @"subtitle", nil];
  }
  if ([ident isEqualToString:@"repeat"]) {
    return [NSDictionary dictionaryWithObjectsAndKeys:
        [self repeatTitleForEntry:entry], @"title",
        [self repeatDetailForEntry:entry], @"subtitle", nil];
  }
  return @"";
}

- (void)tableViewSelectionDidChange:(NSNotification *)note {
  [self updateButtons];
}

@end
