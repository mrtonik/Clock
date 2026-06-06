// SPDX-License-Identifier: GPL-2.0-or-later
// Copyright (C) 2026 Michael Hupp

#import "AlarmEditPanel.h"

#import "AlarmEntry.h"
#import "AppMetrics.h"
#import "ClockSounds.h"
#import "ClockUI.h"
#import "TimerField.h"

@implementation AlarmEditPanel

- (void)dealloc {
  [_panel release];
  [super dealloc];
}

// A non-editable, borderless caption in the panel's default body font.
static NSTextField *Caption(NSRect frame, NSTextAlignment align) {
  return ClockMakeLabel(frame, APPM_FONT_BODY, align);
}

- (void)buildForAlarm:(AlarmEntry *)existing {
  // The control column is exactly the time-entry block wide; the label column is
  // sized to the widest localized caption. Time, Label and Sound share that grid
  // and the panel width follows, so longer (e.g. German) labels never truncate.
  CGFloat Hp = 330.0, margin = APPM_MARGIN_SIDE;

  NSDateFormatter *fmt = [[[NSDateFormatter alloc] init] autorelease];
  [fmt setLocale:[NSLocale currentLocale]];
  NSString *probe = [NSDateFormatter dateFormatFromTemplate:@"j"
                                                    options:0
                                                     locale:[NSLocale currentLocale]];
  _is12Hour = ([probe rangeOfString:@"a"].location != NSNotFound);

  NSFont *bigFont = APPM_FONT_TIME;
  // The box is the field width minus the stepper strip TimerField reserves on its
  // right, so size it to fit two 24pt digits with margin (≈ 54pt box → 70pt field).
  CGFloat fieldW = 70.0, fieldH = 44.0, colonW = 14.0, ampmW = 62.0, gap = APPM_SPACE_8;
  CGFloat timeBlockW = fieldW + colonW + fieldW + (_is12Hour ? gap + ampmW : 0.0);

  // Right-aligned caption column, wide enough for the longest localized label.
  NSDictionary *capAttrs =
      [NSDictionary dictionaryWithObject:APPM_FONT_BODY forKey:NSFontAttributeName];
  NSArray *caps = [NSArray arrayWithObjects:NSLocalizedString(@"Time:", @"alarm field label"),
                                            NSLocalizedString(@"Label:", @"alarm field label"),
                                            NSLocalizedString(@"Sound:", @"alarm field label"), nil];
  CGFloat labelW = 44.0;
  NSEnumerator *capE = [caps objectEnumerator];
  NSString *capStr;
  while ((capStr = [capE nextObject]) != nil) {
    CGFloat w = ceil([capStr sizeWithAttributes:capAttrs].width);
    if (w > labelW) {
      labelW = w;
    }
  }

  CGFloat controlX = margin + labelW + APPM_SPACE_8;
  CGFloat controlW = timeBlockW;            // Label field + Sound pop-up share this column
  CGFloat Wp = controlX + controlW + margin;

  _panel = [[NSPanel alloc] initWithContentRect:NSMakeRect(0, 0, Wp, Hp)
                                      styleMask:(NSTitledWindowMask | NSClosableWindowMask)
                                        backing:NSBackingStoreBuffered
                                          defer:NO];
  [_panel setTitle:existing ? NSLocalizedString(@"Edit Alarm", @"panel title")
                            : NSLocalizedString(@"Add Alarm", @"panel title")];
  NSView *content = [_panel contentView];

  // ---- Time row (right-aligned label, fields in the shared column) ----
  CGFloat timeY = Hp - APPM_MARGIN_TOP - fieldH;

  NSTextField *timeCap =
      Caption(NSMakeRect(margin, timeY + (fieldH - 22) / 2.0, labelW, 22), NSRightTextAlignment);
  [timeCap setStringValue:NSLocalizedString(@"Time:", @"alarm field label")];
  [content addSubview:timeCap];

  _hourField = [[[TimerField alloc] initWithFrame:NSMakeRect(controlX, timeY, fieldW, fieldH)
                                             font:bigFont
                                              min:(_is12Hour ? 1 : 0)
                                              max:(_is12Hour ? 12 : 23)
                                            wraps:YES] autorelease];
  [content addSubview:_hourField];

  NSTextField *colon = Caption(NSMakeRect(controlX + fieldW, timeY, colonW, fieldH),
                               NSCenterTextAlignment);
  [colon setStringValue:@":"];
  [colon setFont:bigFont];
  [content addSubview:colon];

  _minuteField = [[[TimerField alloc]
      initWithFrame:NSMakeRect(controlX + fieldW + colonW, timeY, fieldW, fieldH)
               font:bigFont
                min:0
                max:59
              wraps:YES] autorelease];
  [content addSubview:_minuteField];

  if (_is12Hour) {
    _ampmPopup = [[[NSPopUpButton alloc]
        initWithFrame:NSMakeRect(controlX + fieldW + colonW + fieldW + gap,
                                 timeY + (fieldH - 26) / 2.0, ampmW, 26.0)] autorelease];
    [_ampmPopup addItemWithTitle:[fmt AMSymbol]];
    [_ampmPopup addItemWithTitle:[fmt PMSymbol]];
    [content addSubview:_ampmPopup];
  }

  // ---- Label (same label/control columns as Time) ----
  CGFloat labelY = timeY - APPM_SPACE_16 - APPM_TEXTFIELD_H;
  NSTextField *labelCap = Caption(NSMakeRect(margin, labelY, labelW, 22), NSRightTextAlignment);
  [labelCap setStringValue:NSLocalizedString(@"Label:", @"alarm field label")];
  [content addSubview:labelCap];
  _labelField = [[[NSTextField alloc]
      initWithFrame:NSMakeRect(controlX, labelY, controlW, APPM_TEXTFIELD_H)] autorelease];
  [content addSubview:_labelField];

  // ---- Sound (same columns) ----
  CGFloat popupH = 26.0;
  CGFloat soundY = labelY - APPM_SPACE_16 - popupH;
  NSTextField *soundCap =
      Caption(NSMakeRect(margin, soundY + (popupH - 22) / 2.0, labelW, 22), NSRightTextAlignment);
  [soundCap setStringValue:NSLocalizedString(@"Sound:", @"alarm field label")];
  [content addSubview:soundCap];
  _soundPopup = [[[NSPopUpButton alloc]
      initWithFrame:NSMakeRect(controlX, soundY, controlW, popupH)] autorelease];
  [_soundPopup addItemsWithTitles:[ClockSounds systemSoundNames]];
  [content addSubview:_soundPopup];

  // When the runtime can't output sound, grey the picker and note it in the gap
  // below (the alarm still fires its alert). See planning.html §16.
  if (![ClockSounds outputAvailable]) {
    [_soundPopup setEnabled:NO];
    NSTextField *notice =
        Caption(NSMakeRect(controlX, soundY - 15.0, controlW, 13.0), NSLeftTextAlignment);
    [notice setStringValue:NSLocalizedString(@"Sound output unavailable", @"sound notice")];
    [notice setFont:APPM_FONT_SMALL];
    [notice setTextColor:[NSColor disabledControlTextColor]];
    [content addSubview:notice];
  }

  // ---- Repeat (left-aligned group header over seven weekday checkboxes, Monday-first) ----
  CGFloat repeatY = soundY - APPM_SPACE_20 - 20.0;
  NSTextField *repeatCap = Caption(NSMakeRect(margin, repeatY, 120, 20), NSLeftTextAlignment);
  [repeatCap setStringValue:NSLocalizedString(@"Repeat:", @"alarm field label")];
  [content addSubview:repeatCap];

  NSArray *names = [fmt weekdaySymbols];  // Sunday-first full names
  NSInteger order[7] = {2, 3, 4, 5, 6, 7, 1};  // Mon…Sun as NSCalendar weekdays
  CGFloat rowH = APPM_CHECKBOX_LINE;  // 20px baseline-to-baseline
  // Two columns (Mon–Thu | Fri–Sun) so the seven days read compactly.
  CGFloat indent = APPM_SPACE_8;
  CGFloat colGap = APPM_SPACE_16;
  CGFloat colW = (Wp - 2 * margin - indent - colGap) / 2.0;
  CGFloat col0X = margin + indent;
  CGFloat col1X = col0X + colW + colGap;
  CGFloat firstRowY = repeatY - APPM_SPACE_8 - rowH;
  for (NSInteger i = 0; i < 7; i++) {
    NSInteger weekday = order[i];           // 1–7
    NSInteger idx = weekday - 1;            // 0–6, the storage index
    BOOL second = (i >= 4);                 // first 4 in column 0, last 3 in column 1
    CGFloat x = second ? col1X : col0X;
    CGFloat y = firstRowY - (second ? (i - 4) : i) * rowH;
    NSButton *check =
        [[[NSButton alloc] initWithFrame:NSMakeRect(x, y, colW, rowH)] autorelease];
    [check setButtonType:NSSwitchButton];
    [check setTitle:[names objectAtIndex:idx]];
    [content addSubview:check];
    _dayChecks[idx] = check;
  }

  // ---- Cancel / Save (default lower-right, Cancel to its left, 12px apart) ----
  CGFloat btnW = 84.0;
  CGFloat saveX = Wp - margin - btnW;
  CGFloat cancelX = saveX - APPM_BUTTON_HGAP - btnW;
  NSButton *cancel = ClockMakeButton(NSLocalizedString(@"Cancel", @"button"),
                                     NSMakeRect(cancelX, APPM_MARGIN_BOTTOM, btnW, APPM_BUTTON_H),
                                     self, @selector(cancel:));
  [cancel setKeyEquivalent:@"\033"];  // Esc cancels (HIG)
  [content addSubview:cancel];

  NSButton *save = ClockMakeButton(NSLocalizedString(@"Save", @"button"),
                                   NSMakeRect(saveX, APPM_MARGIN_BOTTOM, btnW, APPM_BUTTON_H), self,
                                   @selector(save:));
  [save setKeyEquivalent:@"\r"];
  [content addSubview:save];

  [self prefillFromAlarm:existing];
}

- (void)prefillFromAlarm:(AlarmEntry *)existing {
  NSInteger hour = existing ? [existing hour] : 7;
  NSInteger minute = existing ? [existing minute] : 0;
  _editingEnabled = existing ? [existing enabled] : YES;

  if (_is12Hour) {
    NSInteger display = hour % 12;
    if (display == 0) {
      display = 12;
    }
    [_hourField setValue:display];
    [_ampmPopup selectItemAtIndex:(hour < 12 ? 0 : 1)];
  } else {
    [_hourField setValue:hour];
  }
  [_minuteField setValue:minute];

  [_labelField setStringValue:existing ? [existing label] : @""];

  NSString *sound = existing ? [existing soundName] : nil;
  if (sound != nil && [_soundPopup itemWithTitle:sound] != nil) {
    [_soundPopup selectItemWithTitle:sound];
  } else if ([_soundPopup itemWithTitle:@"Glass"] != nil) {
    [_soundPopup selectItemWithTitle:@"Glass"];
  }

  NSUInteger mask = existing ? [existing repeatMask] : 0;
  for (NSInteger idx = 0; idx < 7; idx++) {
    [_dayChecks[idx] setState:((mask & (1U << idx)) ? NSOnState : NSOffState)];
  }
}

- (AlarmEntry *)buildResult {
  AlarmEntry *entry = [[[AlarmEntry alloc] init] autorelease];
  [entry setEnabled:_editingEnabled];

  NSInteger hour;
  if (_is12Hour) {
    NSInteger h12 = [_hourField value] % 12;        // 12 → 0
    hour = h12 + ([_ampmPopup indexOfSelectedItem] == 1 ? 12 : 0);
  } else {
    hour = [_hourField value];
  }
  [entry setHour:hour];
  [entry setMinute:[_minuteField value]];
  [entry setLabel:[_labelField stringValue]];
  [entry setSoundName:[_soundPopup titleOfSelectedItem]];

  NSUInteger mask = 0;
  for (NSInteger idx = 0; idx < 7; idx++) {
    if ([_dayChecks[idx] state] == NSOnState) {
      mask |= (1U << idx);
    }
  }
  [entry setRepeatMask:mask];
  return entry;
}

- (AlarmEntry *)runModalForAlarm:(AlarmEntry *)existing {
  [self buildForAlarm:existing];
  [_panel center];
  [_panel makeKeyAndOrderFront:nil];
  // Land focus on the label, not a time spinner — otherwise the spinner opens
  // with its digits selected (a grey highlight block).
  [_panel makeFirstResponder:_labelField];
  NSInteger code = [NSApp runModalForWindow:_panel];
  [_panel orderOut:nil];
  return (code == 1) ? [self buildResult] : nil;
}

- (void)save:(id)sender {
  // Return/Save fire the default button without first ending editing, and a
  // clicked button never takes first responder — so the focused field (the label,
  // or a time spinner) still holds uncommitted text. Force the field editor to
  // resign so every field's edit lands before -buildResult reads it.
  [_panel makeFirstResponder:_panel];
  [NSApp stopModalWithCode:1];
}

- (void)cancel:(id)sender {
  [NSApp stopModalWithCode:0];
}

@end
