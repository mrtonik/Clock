// SPDX-License-Identifier: GPL-2.0-or-later
// Copyright (C) 2026 Michael Hupp

#import "TimerController.h"

#import "AppMetrics.h"
#import "ClockMenuTags.h"
#import "ClockSounds.h"
#import "ClockUI.h"
#import "TimerField.h"
#import "TimerFormat.h"

// The system alert-sound library (absolute /System path is sanctioned). Its
// .wav files populate the pop-up and are played by name when the timer ends.
static NSString *const TimerSoundsDir = @"/System/Library/Sounds";
// The alarm loops on end; cap it so an unattended timer doesn't ring forever.
static const NSTimeInterval TimerAlarmMaxSeconds = 300.0;
// User-defaults key persisting the chosen end-of-timer sound across launches.
static NSString *const TimerSoundDefaultsKey = @"TimerEndSound";
// Uniform-button floor for the Start/Stop/Reset row (matches the Stopwatch's),
// wider than the 69px HIG minimum so the three read as a balanced group.
static const CGFloat TimerButtonMinWidth = 80.0;

@implementation TimerController

- (id)init {
  self = [super init];
  if (self) {
    _state = TimerStateIdle;
    [self buildView];
    [self updateControls];
  }
  return self;
}

- (void)dealloc {
  [_displayTimer invalidate];
  [_displayTimer release];
  [self stopAlarm];
  [_view release];
  [super dealloc];
}

- (NSView *)view {
  return _view;
}

// ---- View ----

- (void)buildView {
  CGFloat W = APPM_SECTION_W, H = APPM_SECTION_H;

  _view = [[NSView alloc] initWithFrame:NSMakeRect(0, 0, W, H)];

  // ---- Top: Hours : Minutes : Seconds spinners ----
  CGFloat fieldW = 92.0, fieldH = 46.0, colonW = 18.0;
  CGFloat fieldY = H - 116.0, captionY = fieldY + fieldH + 4.0;
  CGFloat row = 3 * fieldW + 2 * colonW;
  CGFloat fx = (W - row) / 2.0;
  NSFont *bigMono =
      ClockMonoFont(APPM_SIZE_DISPLAY_MED, [NSFont boldSystemFontOfSize:APPM_SIZE_DISPLAY_MED]);

  _hoursField = [self fieldAtX:fx y:fieldY width:fieldW height:fieldH
                          font:bigMono max:99 wraps:NO];
  CGFloat mxc = fx + fieldW;
  [self addColonAtX:mxc y:fieldY width:colonW height:fieldH];
  CGFloat mx = mxc + colonW;
  _minutesField = [self fieldAtX:mx y:fieldY width:fieldW height:fieldH
                            font:bigMono max:59 wraps:YES];
  CGFloat sxc = mx + fieldW;
  [self addColonAtX:sxc y:fieldY width:colonW height:fieldH];
  CGFloat sx = sxc + colonW;
  _secondsField = [self fieldAtX:sx y:fieldY width:fieldW height:fieldH
                            font:bigMono max:59 wraps:YES];

  [self addCaption:NSLocalizedString(@"Hours", @"timer field") atX:fx y:captionY width:fieldW];
  [self addCaption:NSLocalizedString(@"Minutes", @"timer field") atX:mx y:captionY width:fieldW];
  [self addCaption:NSLocalizedString(@"Seconds", @"timer field") atX:sx y:captionY width:fieldW];

  // ---- Middle: sound pop-up (label + pop-up centred as a group) ----
  CGFloat soundLabelW = 200.0, soundPopupW = 210.0;
  CGFloat soundLeft = (W - (soundLabelW + APPM_SPACE_8 + soundPopupW)) / 2.0;
  NSTextField *soundLabel = ClockMakeLabel(NSMakeRect(soundLeft, 176.0, soundLabelW, 20.0),
                                           APPM_FONT_BODY, NSRightTextAlignment);
  [soundLabel setStringValue:NSLocalizedString(@"Sound when Timer Ends:", @"timer sound label")];
  [soundLabel setAutoresizingMask:(NSViewMinYMargin)];
  [_view addSubview:soundLabel];

  _soundPopup = [[[NSPopUpButton alloc]
      initWithFrame:NSMakeRect(soundLeft + soundLabelW + APPM_SPACE_8, 173.0, soundPopupW, 25.0)]
      autorelease];
  [self populateSounds];
  // Wire the action after populating so the initial programmatic selection
  // doesn't count as a user change.
  [_soundPopup setTarget:self];
  [_soundPopup setAction:@selector(onSoundChanged:)];
  [_soundPopup setAutoresizingMask:(NSViewMinYMargin)];
  [_view addSubview:_soundPopup];

  // When the runtime can't output sound, grey the picker and say why (the timer
  // still fires visually). See planning.html §16.
  if (![ClockSounds outputAvailable]) {
    [_soundPopup setEnabled:NO];
    CGFloat noticeW = soundLabelW + APPM_SPACE_8 + soundPopupW;
    NSTextField *notice = ClockMakeLabel(NSMakeRect(soundLeft, 155.0, noticeW, 14.0),
                                         APPM_FONT_SMALL, NSCenterTextAlignment);
    [notice setStringValue:NSLocalizedString(@"Sound output unavailable — the timer will notify silently.",
                                             @"sound notice")];
    [notice setTextColor:[NSColor disabledControlTextColor]];
    [notice setAutoresizingMask:(NSViewMinYMargin)];
    [_view addSubview:notice];
  }

  // ---- Bottom: Start / Stop / Reset ----
  CGFloat btnW = ClockFitButtonWidth([NSArray arrayWithObjects:
                     NSLocalizedString(@"Start", @"button"), NSLocalizedString(@"Stop", @"button"),
                     NSLocalizedString(@"Reset", @"button"), nil],
                                     TimerButtonMinWidth);
  CGFloat btnH = APPM_BUTTON_H, gap = APPM_BUTTON_HGAP;
  CGFloat brow = 3 * btnW + 2 * gap;
  CGFloat bx = (W - brow) / 2.0, by = 70.0;
  _startButton = ClockMakeButton(NSLocalizedString(@"Start", @"button"),
                                 NSMakeRect(bx, by, btnW, btnH), self, @selector(onStart:));
  _stopButton = ClockMakeButton(NSLocalizedString(@"Stop", @"button"),
                                NSMakeRect(bx + btnW + gap, by, btnW, btnH), self,
                                @selector(onStop:));
  _resetButton = ClockMakeButton(NSLocalizedString(@"Reset", @"button"),
                                 NSMakeRect(bx + 2 * (btnW + gap), by, btnW, btnH), self,
                                 @selector(onReset:));
  [_view addSubview:_startButton];
  [_view addSubview:_stopButton];
  [_view addSubview:_resetButton];
}

- (TimerField *)fieldAtX:(CGFloat)x
                       y:(CGFloat)y
                   width:(CGFloat)width
                  height:(CGFloat)height
                    font:(NSFont *)font
                     max:(NSInteger)max
                   wraps:(BOOL)wraps {
  TimerField *f = [[[TimerField alloc] initWithFrame:NSMakeRect(x, y, width, height)
                                                font:font
                                                 min:0
                                                 max:max
                                               wraps:wraps] autorelease];
  [f setTarget:self action:@selector(onFieldChanged:)];
  [f setAutoresizingMask:(NSViewMinXMargin | NSViewMaxXMargin | NSViewMinYMargin)];
  [_view addSubview:f];
  return f;
}

// Lift (points) applied to the ":" glyph's baseline so it sits centered with the
// digits. GNUstep vertically centers the borderless label's text, which puts the
// colon's *centroid* at the box center — but the dots sit low in the line box (a
// lot of empty descender space beneath them), so it reads a touch low next to the
// digits. Frame/height tweaks don't help (the cell re-centers regardless); a
// baseline offset does. ~3pt lands the dots symmetrically within the 26pt digits.
static const CGFloat TimerColonBaselineLift = 3.0;

- (void)addColonAtX:(CGFloat)x y:(CGFloat)y width:(CGFloat)width height:(CGFloat)height {
  NSFont *font =
      ClockMonoFont(APPM_SIZE_DISPLAY_MED, [NSFont boldSystemFontOfSize:APPM_SIZE_DISPLAY_MED]);
  NSTextField *colon = ClockMakeLabel(NSMakeRect(x, y, width, height), font, NSCenterTextAlignment);
  NSMutableParagraphStyle *ps = [[[NSMutableParagraphStyle alloc] init] autorelease];
  [ps setAlignment:NSCenterTextAlignment];
  NSDictionary *attrs = [NSDictionary dictionaryWithObjectsAndKeys:
      font, NSFontAttributeName, ps, NSParagraphStyleAttributeName,
      [NSNumber numberWithDouble:TimerColonBaselineLift], NSBaselineOffsetAttributeName, nil];
  [colon setAttributedStringValue:[[[NSAttributedString alloc] initWithString:@":"
                                                                   attributes:attrs] autorelease]];
  [colon setAutoresizingMask:(NSViewMinXMargin | NSViewMaxXMargin | NSViewMinYMargin)];
  [_view addSubview:colon];
}

// Captions sit flush-left over their fields (the frame's x is the field's left
// edge), not centered over the field+stepper group.
- (void)addCaption:(NSString *)text atX:(CGFloat)x y:(CGFloat)y width:(CGFloat)width {
  NSTextField *label =
      ClockMakeLabel(NSMakeRect(x, y, width, 16.0), APPM_FONT_SMALL, NSLeftTextAlignment);
  [label setStringValue:text];
  [label setAutoresizingMask:(NSViewMinXMargin | NSViewMaxXMargin | NSViewMinYMargin)];
  [_view addSubview:label];
}

// ---- Sound list ----

// Fill the pop-up with the system alert sounds (.wav base names, sorted) and
// restore the saved choice (falling back to "Glass", then the first entry).
- (void)populateSounds {
  NSArray *files = [[NSFileManager defaultManager] contentsOfDirectoryAtPath:TimerSoundsDir
                                                                       error:NULL];
  NSMutableArray *names = [NSMutableArray array];
  NSEnumerator *e = [files objectEnumerator];
  NSString *file;
  while ((file = [e nextObject]) != nil) {
    if ([[file pathExtension] isEqualToString:@"wav"]) {
      [names addObject:[file stringByDeletingPathExtension]];
    }
  }
  [names sortUsingSelector:@selector(caseInsensitiveCompare:)];
  [_soundPopup addItemsWithTitles:names];

  NSString *saved =
      [[NSUserDefaults standardUserDefaults] stringForKey:TimerSoundDefaultsKey];
  if (saved != nil && [_soundPopup itemWithTitle:saved] != nil) {
    [_soundPopup selectItemWithTitle:saved];
  } else if ([_soundPopup itemWithTitle:@"Glass"] != nil) {
    [_soundPopup selectItemWithTitle:@"Glass"];
  }
}

// Persist the chosen alarm sound so it sticks across launches.
- (void)onSoundChanged:(id)sender {
  [[NSUserDefaults standardUserDefaults] setObject:[_soundPopup titleOfSelectedItem]
                                            forKey:TimerSoundDefaultsKey];
  [[NSUserDefaults standardUserDefaults] synchronize];
}

// Absolute path of the currently-selected alarm sound, or nil if the list is empty.
- (NSString *)selectedSoundPath {
  NSString *name = [_soundPopup titleOfSelectedItem];
  if ([name length] == 0) {
    return nil;
  }
  return [[TimerSoundsDir stringByAppendingPathComponent:name]
      stringByAppendingPathExtension:@"wav"];
}

// ---- Duration helpers ----

- (NSTimeInterval)durationFromFields {
  return (NSTimeInterval)([_hoursField value] * 3600 + [_minutesField value] * 60 +
                          [_secondsField value]);
}

// Show whole seconds across the three fields (display-only while running).
- (void)showSeconds:(NSTimeInterval)seconds {
  TimerHMS hms = TimerSplitInterval(seconds);
  [_hoursField setValue:hms.hours];
  [_minutesField setValue:hms.minutes];
  [_secondsField setValue:hms.seconds];
}

// ---- Timing ----

- (void)startDisplayTimer {
  if (_displayTimer != nil) {
    return;
  }
  // ~10 Hz: the readout is whole seconds, but a snappy tick lands the zero-stop
  // and the second flips promptly.
  _displayTimer = [[NSTimer scheduledTimerWithTimeInterval:0.1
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
  NSTimeInterval rem = _endStamp - ClockMonotonicNow();
  if (rem <= 0.0) {
    [self finish];
  } else {
    [self showSeconds:rem];
  }
}

// Countdown reached zero: stop, zero the readout, then ring + show the alert.
- (void)finish {
  [self stopDisplayTimer];
  _remaining = 0.0;
  _state = TimerStatePaused;
  [self showSeconds:0.0];
  [self updateControls];
  [self syncMenu];
  [self startAlarm];  // rings + runs the modal alert (blocks until Stop / cap)
}

// ---- Alarm: ring the chosen sound and show a modal "Timer Finished" alert,
//      until the user stops it or the 5-minute cap elapses ----

- (void)startAlarm {
  [self stopAlarm];
  // Sound only if this runtime can output it; the modal alert below is the visual
  // "timer ended" cue either way (so a silent runtime still notifies). The sound
  // re-loops via the NSSound delegate, which the modal run loop services.
  if ([ClockSounds outputAvailable]) {
    _alarmSound = [[NSSound alloc] initWithContentsOfFile:[self selectedSoundPath]
                                              byReference:NO];
    [_alarmSound setDelegate:self];
    [_alarmSound play];
  }
  _alarming = YES;
  [self showTimerAlert];
}

// Application-modal acknowledgment of the end-of-timer event (HIG: announce an
// event the user must notice → app-modal alert). Use Eau's own -[NSAlert runModal]
// (the same path the quit dialog uses): Eau swizzles it to manage focus and to
// order out / free its alert panel itself, so we must NOT drive the modal session
// or touch the panel by hand — doing so use-after-frees the panel Eau deallocs on
// the Stop click. Eau's modal loop services default-mode timers (its own button
// handler relies on -performSelector:afterDelay:), so the cap timer below fires.
- (void)showTimerAlert {
  NSAlert *alert = [[[NSAlert alloc] init] autorelease];
  [alert setMessageText:NSLocalizedString(@"Timer Finished", @"end-of-timer alert title")];
  [alert setInformativeText:TimerHumanizeDuration(_setDuration)];
  [alert addButtonWithTitle:NSLocalizedString(@"Stop", @"button")];

  // Unattended 5-minute cap: ends the modal even if the user never clicks Stop.
  NSTimer *cap = [NSTimer scheduledTimerWithTimeInterval:TimerAlarmMaxSeconds
                                                  target:self
                                                selector:@selector(alarmCapFired:)
                                                userInfo:nil
                                                 repeats:NO];
  [alert runModal];
  [cap invalidate];
  [self stopAlarm];
  [self updateControls];
  [self syncMenu];
}

// The cap elapsed with the alert still up: end the modal so showTimerAlert returns.
- (void)alarmCapFired:(NSTimer *)timer {
  [NSApp stopModal];
}

- (void)stopAlarm {
  _alarming = NO;
  [_alarmSound stop];
  [_alarmSound setDelegate:nil];
  [_alarmSound release];
  _alarmSound = nil;
}

// NSSound finished a pass — replay it so the alarm rings continuously.
- (void)sound:(NSSound *)sound didFinishPlaying:(BOOL)finished {
  if (_alarming && sound == _alarmSound) {
    [_alarmSound play];
  }
}

// ---- Controls / validation ----

- (void)updateControls {
  BOOL idle = (_state == TimerStateIdle);
  [_hoursField setEditable:idle];
  [_minutesField setEditable:idle];
  [_secondsField setEditable:idle];
  [_startButton setEnabled:[self canStart]];
  [_stopButton setEnabled:[self canStop]];
  [_resetButton setEnabled:[self canReset]];
}

// Main-menu items validate lazily; refresh the Timer submenu after each action.
- (void)syncMenu {
  [[[[NSApp mainMenu] itemWithTag:ClockMenuTagTimer] submenu] update];
}

// ---- TimerSection: commands shared by buttons and the menu ----

- (void)start {
  if (![self canStart]) {
    return;
  }
  if (_state == TimerStateIdle) {
    _setDuration = [self durationFromFields];
    _remaining = _setDuration;
  }
  _endStamp = ClockMonotonicNow() + _remaining;
  _state = TimerStateRunning;
  [self startDisplayTimer];
  [self showSeconds:_remaining];
  [self updateControls];
  [self syncMenu];
}

- (void)stop {
  if (![self canStop]) {
    return;
  }
  _remaining = _endStamp - ClockMonotonicNow();
  if (_remaining < 0.0) {
    _remaining = 0.0;
  }
  _state = TimerStatePaused;
  [self stopDisplayTimer];
  [self showSeconds:_remaining];
  [self updateControls];
  [self syncMenu];
}

- (void)reset {
  if (![self canReset]) {
    return;
  }
  [self stopAlarm];
  [self stopDisplayTimer];
  _remaining = _setDuration;
  _state = TimerStateIdle;
  [self showSeconds:_setDuration];
  [self updateControls];
  [self syncMenu];
}

- (BOOL)isRunning {
  return (_state == TimerStateRunning);
}

- (BOOL)canStart {
  if (_state == TimerStateRunning) {
    return NO;
  }
  return ((_state == TimerStateIdle) ? [self durationFromFields] : _remaining) > 0.0;
}

// The alarm runs inside its own modal loop (the Clock window is blocked there),
// so Stop only governs pausing a running countdown; the alert owns silencing.
- (BOOL)canStop {
  return (_state == TimerStateRunning);
}

- (BOOL)canReset {
  return (_state != TimerStateIdle);
}

// ---- Button / field actions ----

- (void)onStart:(id)sender {
  [self start];
}

- (void)onStop:(id)sender {
  [self stop];
}

- (void)onReset:(id)sender {
  [self reset];
}

// Editing a field (only possible while Idle) redefines the set duration.
- (void)onFieldChanged:(id)sender {
  if (_state == TimerStateIdle) {
    _setDuration = [self durationFromFields];
    _remaining = _setDuration;
    [self updateControls];
    [self syncMenu];
  }
}

// ---- ClockSection: what Edit -> Copy yields ----

- (NSString *)copyableString {
  return [NSString stringWithFormat:@"%02ld:%02ld:%02ld", (long)[_hoursField value],
                                    (long)[_minutesField value], (long)[_secondsField value]];
}

@end
