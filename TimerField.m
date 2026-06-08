// SPDX-License-Identifier: GPL-2.0-or-later
// Copyright (C) 2026 Michael Hupp

#import "TimerField.h"

static const CGFloat TimerFieldStepperWidth = 19.0;  // ≈ Aqua regular stepper width

@implementation TimerField

- (id)initWithFrame:(NSRect)frame
               font:(NSFont *)font
                min:(NSInteger)min
                max:(NSInteger)max
              wraps:(BOOL)wraps {
  self = [super initWithFrame:frame];
  if (self) {
    _min = min;
    _max = max;

    // The box and the stepper sit side by side: the text field takes the left of
    // the widget, the stepper a fixed strip on its right. Keeping them separate
    // (rather than the stepper on top of the box's right edge) means the centred
    // digits never collide with the arrows, whatever the box width.
    CGFloat gap = 2.0;  // HIG: 2px between a stepper and its field
    CGFloat fieldW = frame.size.width - TimerFieldStepperWidth - gap;
    _field = [[NSTextField alloc] initWithFrame:NSMakeRect(0, 0, fieldW, frame.size.height)];
    [_field setBezeled:YES];
    [_field setBordered:YES];
    [_field setDrawsBackground:YES];
    [_field setAlignment:NSCenterTextAlignment];
    [_field setFont:font];
    [_field setDelegate:self];
    [self addSubview:_field];

    _stepper = [[NSStepper alloc]
        initWithFrame:NSMakeRect(fieldW + gap, 0, TimerFieldStepperWidth, frame.size.height)];
    [_stepper setMinValue:(double)min];
    [_stepper setMaxValue:(double)max];
    [_stepper setIncrement:1.0];
    [_stepper setValueWraps:wraps];
    [_stepper setAutorepeat:YES];
    [_stepper setTarget:self];
    [_stepper setAction:@selector(stepperChanged:)];
    // HIG: let the stepper keep its natural toolkit height — don't stretch it to
    // the tall display field. Size to fit, then center it vertically beside the box.
    [_stepper sizeToFit];
    CGFloat stepperH = [_stepper frame].size.height;
    [_stepper setFrame:NSMakeRect(fieldW + gap, (frame.size.height - stepperH) / 2.0,
                                  TimerFieldStepperWidth, stepperH)];
    [self addSubview:_stepper];

    [self setValue:min];
  }
  return self;
}

- (void)dealloc {
  [_field setDelegate:nil];
  [_field release];
  [_stepper release];
  [super dealloc];
}

- (NSInteger)value {
  // Pull any in-progress typing into the cell first. Pressing Return or clicking
  // a button (neither moves first responder off the field) leaves the typed text
  // in the field editor, uncommitted — so reading the stepper alone would return
  // the stale prior value. validateEditing is a no-op when nothing is being edited.
  [_field validateEditing];
  NSInteger value = [[_field stringValue] integerValue];
  if (value < _min) {
    value = _min;
  } else if (value > _max) {
    value = _max;
  }
  return value;
}

- (void)setValue:(NSInteger)value {
  if (value < _min) {
    value = _min;
  } else if (value > _max) {
    value = _max;
  }
  [_stepper setIntValue:(int)value];
  [_field setStringValue:[NSString stringWithFormat:@"%02ld", (long)value]];
}

- (void)setEditable:(BOOL)editable {
  [_field setEditable:editable];
  [_field setSelectable:editable];
  [_stepper setEnabled:editable];
}

- (void)setTarget:(id)target action:(SEL)action {
  _target = target;
  _action = action;
}

- (void)notifyChanged {
  if (_target != nil && _action != NULL) {
    [_target performSelector:_action withObject:self];
  }
}

// ---- Stepper ----

- (void)stepperChanged:(id)sender {
  [self setValue:(NSInteger)[_stepper intValue]];
  [self notifyChanged];
}

// ---- Manual entry: clamp + re-pad on commit ----

- (void)controlTextDidEndEditing:(NSNotification *)note {
  [self setValue:[[_field stringValue] integerValue]];
  [self notifyChanged];
}

@end
