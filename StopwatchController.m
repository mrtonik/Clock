// SPDX-License-Identifier: GPL-2.0-or-later
// Copyright (C) 2026 Michael Hupp

#import "StopwatchController.h"

#import "AppMetrics.h"
#import "ClockMenuTags.h"
#import "ClockUI.h"
#import "StopwatchFormat.h"
#import "StopwatchLap.h"
#import "WorldClockTableView.h"

// Uniform-button floor for this section's Start/Lap/Reset row; wider than the
// 69px HIG minimum so the three buttons read as a balanced group.
static const CGFloat SWButtonMinWidth = 80.0;

@implementation StopwatchController

- (id)init {
  self = [super init];
  if (self) {
    _laps = [[NSMutableArray alloc] init];
    [self buildView];
    [self updateDisplay];
    [self updateControls];
  }
  return self;
}

- (void)dealloc {
  [_displayTimer invalidate];
  [_displayTimer release];
  [_view release];
  [_laps release];
  [super dealloc];
}

- (NSView *)view {
  return _view;
}

// ---- View ----

- (void)buildView {
  CGFloat W = APPM_SECTION_W, H = APPM_SECTION_H;
  CGFloat margin = APPM_MARGIN_SIDE;
  CGFloat topPanelH = 120.0;
  CGFloat bottomBarH = APPM_MARGIN_BOTTOM + APPM_BUTTON_H + APPM_SPACE_8;

  _view = [[NSView alloc] initWithFrame:NSMakeRect(0, 0, W, H)];

  // ---- Top panel: big readout + Start/Lap/Reset ----
  NSView *top = [[[NSView alloc]
      initWithFrame:NSMakeRect(0, H - topPanelH, W, topPanelH)] autorelease];
  [top setAutoresizingMask:(NSViewWidthSizable | NSViewMinYMargin)];
  [_view addSubview:top];

  _timeLabel = [[[NSTextField alloc]
      initWithFrame:NSMakeRect(0, topPanelH - 62, W, 48)] autorelease];
  [_timeLabel setEditable:NO];
  [_timeLabel setSelectable:NO];
  [_timeLabel setBezeled:NO];
  [_timeLabel setBordered:NO];
  [_timeLabel setDrawsBackground:NO];
  [_timeLabel setAlignment:NSCenterTextAlignment];
  [_timeLabel setFont:ClockMonoFont(APPM_SIZE_DISPLAY_HUGE,
                                    [NSFont boldSystemFontOfSize:APPM_SIZE_DISPLAY_HUGE])];
  [_timeLabel setAutoresizingMask:(NSViewWidthSizable | NSViewMinYMargin)];
  [top addSubview:_timeLabel];

  // Widen the (uniform) buttons to the longest localized title so e.g. German
  // "Zurücksetzen" / French "Réinitialiser" don't truncate.
  CGFloat btnW = ClockFitButtonWidth([NSArray arrayWithObjects:
                     NSLocalizedString(@"Start", @"button"), NSLocalizedString(@"Stop", @"button"),
                     NSLocalizedString(@"Lap", @"button"), NSLocalizedString(@"Reset", @"button"), nil],
                                     SWButtonMinWidth);
  CGFloat btnH = APPM_BUTTON_H, gap = APPM_BUTTON_HGAP;
  CGFloat row = 3 * btnW + 2 * gap;
  CGFloat bx = (W - row) / 2.0;
  CGFloat by = 18.0;

  _startButton = ClockMakeButton(NSLocalizedString(@"Start", @"button"),
                                 NSMakeRect(bx, by, btnW, btnH), self, @selector(onStartStop:));
  _lapButton = ClockMakeButton(NSLocalizedString(@"Lap", @"button"),
                               NSMakeRect(bx + btnW + gap, by, btnW, btnH), self, @selector(onLap:));
  _resetButton = ClockMakeButton(NSLocalizedString(@"Reset", @"button"),
                                 NSMakeRect(bx + 2 * (btnW + gap), by, btnW, btnH), self,
                                 @selector(onReset:));
  [top addSubview:_startButton];
  [top addSubview:_lapButton];
  [top addSubview:_resetButton];

  // ---- Lap table ----
  NSRect scrollFrame =
      NSMakeRect(margin, bottomBarH, W - 2 * margin, H - topPanelH - bottomBarH - 4);
  NSScrollView *scroll = [[[NSScrollView alloc] initWithFrame:scrollFrame] autorelease];
  [scroll setHasVerticalScroller:YES];
  [scroll setBorderType:NSBezelBorder];
  [scroll setAutoresizingMask:(NSViewWidthSizable | NSViewHeightSizable)];

  // Reuse the World Clock table subclass: it just keeps Edit → Select All
  // greyed (the table is that item's validator once focused).
  _tableView = [[[WorldClockTableView alloc] initWithFrame:[scroll bounds]] autorelease];
  [_tableView setRowHeight:20.0];
  [_tableView setAllowsMultipleSelection:NO];

  NSTableColumn *lapCol = [self columnWithIdentifier:@"lap"
                                               title:NSLocalizedString(@"Lap", @"column header")
                                               width:90.0
                                           alignment:NSLeftTextAlignment];
  NSTableColumn *timeCol =
      [self columnWithIdentifier:@"time"
                           title:NSLocalizedString(@"Stopwatch.timeColumn",
                                                   @"stopwatch column header for a lap's split time")
                           width:160.0
                       alignment:NSRightTextAlignment];
  NSTableColumn *totalCol = [self columnWithIdentifier:@"total"
                                                 title:NSLocalizedString(@"Total", @"column header")
                                                 width:160.0
                                             alignment:NSRightTextAlignment];
  // Monospace the two numeric columns so their times right-align cleanly; the
  // "Lap N" label column stays in the proportional system font.
  NSFont *cellMono = ClockMonoFont(APPM_SIZE_BODY, APPM_FONT_BODY);
  [[timeCol dataCell] setFont:cellMono];
  [[totalCol dataCell] setFont:cellMono];
  [_tableView addTableColumn:lapCol];
  [_tableView addTableColumn:timeCol];
  [_tableView addTableColumn:totalCol];

  [_tableView setDataSource:self];
  [_tableView setDelegate:self];
  [scroll setDocumentView:_tableView];
  [_view addSubview:scroll];

  // ---- Bottom bar: Clear ----
  _clearButton = ClockMakeButton(NSLocalizedString(@"Clear", @"button"),
                                 NSMakeRect(margin, APPM_MARGIN_BOTTOM, APPM_BUTTON_MIN_W,
                                            APPM_BUTTON_H),
                                 self, @selector(onClear:));
  [_clearButton setAutoresizingMask:NSViewMaxYMargin];
  [_view addSubview:_clearButton];
}

- (NSTableColumn *)columnWithIdentifier:(NSString *)ident
                                  title:(NSString *)title
                                  width:(CGFloat)width
                              alignment:(NSTextAlignment)alignment {
  NSTableColumn *col = [[[NSTableColumn alloc] initWithIdentifier:ident] autorelease];
  [[col headerCell] setStringValue:title];
  [[col headerCell] setAlignment:alignment];
  [[col dataCell] setAlignment:alignment];
  [col setWidth:width];
  [col setEditable:NO];
  return col;
}

// ---- Timing ----

// Elapsed time right now: banked time plus the live portion of an active run.
- (NSTimeInterval)elapsed {
  if (_running) {
    return _accumulated + (ClockMonotonicNow() - _startStamp);
  }
  return _accumulated;
}

- (void)startDisplayTimer {
  if (_displayTimer != nil) {
    return;
  }
  // ~30 Hz so the centiseconds animate smoothly; runs only while counting.
  _displayTimer = [[NSTimer scheduledTimerWithTimeInterval:(1.0 / 30.0)
                                                    target:self
                                                  selector:@selector(displayTick:)
                                                  userInfo:nil
                                                   repeats:YES] retain];
}

- (void)stopDisplayTimer {
  [_displayTimer invalidate];
  [_displayTimer release];
  _displayTimer = nil;
}

- (void)displayTick:(NSTimer *)timer {
  [self updateDisplay];
}

// Render the elapsed string with the hundredths digits at ~60% size (baseline
// aligned, so they read as a subordinate fraction). The "." separator stays at
// the full size; only the two trailing digits shrink.
- (NSAttributedString *)attributedTime:(NSString *)time {
  CGFloat big = APPM_SIZE_DISPLAY_HUGE;
  CGFloat small = big * 0.6;
  NSColor *color = [NSColor controlTextColor];
  NSDictionary *bigAttrs = [NSDictionary
      dictionaryWithObjectsAndKeys:ClockMonoFont(big, [NSFont boldSystemFontOfSize:big]),
                                   NSFontAttributeName, color, NSForegroundColorAttributeName, nil];
  NSDictionary *smallAttrs = [NSDictionary
      dictionaryWithObjectsAndKeys:ClockMonoFont(small, [NSFont boldSystemFontOfSize:small]),
                                   NSFontAttributeName, color, NSForegroundColorAttributeName, nil];

  NSRange dot = [time rangeOfString:ClockDecimalSeparator() options:NSBackwardsSearch];
  NSUInteger split = (dot.location != NSNotFound) ? NSMaxRange(dot) : [time length];

  NSMutableAttributedString *out = [[[NSMutableAttributedString alloc]
      initWithString:[time substringToIndex:split] attributes:bigAttrs] autorelease];
  if (split < [time length]) {
    [out appendAttributedString:[[[NSAttributedString alloc]
        initWithString:[time substringFromIndex:split] attributes:smallAttrs] autorelease]];
  }
  NSMutableParagraphStyle *para = [[[NSMutableParagraphStyle alloc] init] autorelease];
  [para setAlignment:NSCenterTextAlignment];
  [out addAttribute:NSParagraphStyleAttributeName value:para range:NSMakeRange(0, [out length])];
  return out;
}

- (void)updateDisplay {
  [_timeLabel setAttributedStringValue:
      [self attributedTime:SWStringFromInterval([self elapsed], YES, ClockDecimalSeparator())]];
}

- (void)updateControls {
  [_startButton setTitle:(_running ? NSLocalizedString(@"Stop", @"button")
                                   : NSLocalizedString(@"Start", @"button"))];
  [_lapButton setEnabled:[self canLap]];
  [_resetButton setEnabled:[self canReset]];
  [_clearButton setEnabled:[self canClear]];
}

// Main-menu items validate lazily, so the Stopwatch submenu would go stale
// after a button press. Force it to re-validate against the new state.
- (void)syncMenu {
  [[[[NSApp mainMenu] itemWithTag:ClockMenuTagStopwatch] submenu] update];
}

// ---- StopwatchSection: commands shared by buttons and the menu ----

- (void)startStop {
  if (_running) {
    _accumulated += ClockMonotonicNow() - _startStamp;
    _running = NO;
    [self stopDisplayTimer];
  } else {
    _startStamp = ClockMonotonicNow();
    _running = YES;
    [self startDisplayTimer];
  }
  [self updateDisplay];
  [self updateControls];
  [self syncMenu];
}

- (void)lap {
  if (!_running) {
    return;
  }
  NSTimeInterval total = [self elapsed];
  NSTimeInterval prevTotal = ([_laps count] > 0)
                                 ? [(StopwatchLap *)[_laps objectAtIndex:0] totalInterval]
                                 : 0.0;
  StopwatchLap *lap = [[[StopwatchLap alloc] initWithIndex:([_laps count] + 1)
                                                       lap:(total - prevTotal)
                                                     total:total] autorelease];
  [_laps insertObject:lap atIndex:0];  // newest on top
  [_tableView reloadData];
  [self updateControls];
  [self syncMenu];
}

- (void)reset {
  if (![self canReset]) {
    return;
  }
  _accumulated = 0.0;
  [_laps removeAllObjects];
  [_tableView reloadData];
  [self updateDisplay];
  [self updateControls];
  [self syncMenu];
}

- (void)clearLaps {
  if (![self canClear]) {
    return;
  }
  [_laps removeAllObjects];
  [_tableView reloadData];
  [self updateControls];
  [self syncMenu];
}

- (BOOL)isRunning {
  return _running;
}

- (BOOL)canLap {
  return _running;
}

- (BOOL)canReset {
  return (!_running && _accumulated > 0.0);
}

- (BOOL)canClear {
  return ([_laps count] > 0);
}

// ---- Button actions (thin wrappers around the commands) ----

- (void)onStartStop:(id)sender {
  [self startStop];
}

- (void)onLap:(id)sender {
  [self lap];
}

- (void)onReset:(id)sender {
  [self reset];
}

- (void)onClear:(id)sender {
  [self clearLaps];
}

// ---- ClockSection: what Edit → Copy yields ----

- (NSString *)copyableString {
  NSInteger row = [_tableView selectedRow];
  if (row >= 0 && row < (NSInteger)[_laps count]) {
    StopwatchLap *lap = [_laps objectAtIndex:row];
    NSString *sep = ClockDecimalSeparator();
    return [NSString stringWithFormat:@"%@\t%@\t%@",
                                      [NSString stringWithFormat:NSLocalizedString(@"Lap %ld", @"lap row"),
                                                                 (long)[lap index]],
                                      SWStringFromInterval([lap lapInterval], YES, sep),
                                      SWStringFromInterval([lap totalInterval], YES, sep)];
  }
  return SWStringFromInterval([self elapsed], YES, ClockDecimalSeparator());
}

// ---- NSTableView data source ----

- (NSInteger)numberOfRowsInTableView:(NSTableView *)tableView {
  return [_laps count];
}

- (id)tableView:(NSTableView *)tableView
    objectValueForTableColumn:(NSTableColumn *)column
                          row:(NSInteger)row {
  StopwatchLap *lap = [_laps objectAtIndex:row];
  NSString *ident = [column identifier];
  if ([ident isEqualToString:@"lap"]) {
    return [NSString stringWithFormat:NSLocalizedString(@"Lap %ld", @"lap row"), (long)[lap index]];
  }
  if ([ident isEqualToString:@"time"]) {
    return SWStringFromInterval([lap lapInterval], YES, ClockDecimalSeparator());
  }
  if ([ident isEqualToString:@"total"]) {
    return SWStringFromInterval([lap totalInterval], YES, ClockDecimalSeparator());
  }
  return @"";
}

@end
