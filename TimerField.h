// SPDX-License-Identifier: GPL-2.0-or-later
// Copyright (C) 2026 Michael Hupp

#import <AppKit/AppKit.h>

// One Hours/Minutes/Seconds spinner from the Timer mockup: a bezeled box with a
// centred, monospaced, zero-padded number and an NSStepper pinned inside its
// right edge. Typing and the stepper both clamp to [min, max]; the stepper wraps
// (59 -> 0) when asked. Any change fires the target/action so the controller can
// recompute the set duration.
@interface TimerField : NSView <NSTextFieldDelegate>
{
  NSTextField *_field;
  NSStepper *_stepper;
  NSInteger _min;
  NSInteger _max;
  id _target;       // not retained (standard target convention)
  SEL _action;
}

- (id)initWithFrame:(NSRect)frame
               font:(NSFont *)font
                min:(NSInteger)min
                max:(NSInteger)max
              wraps:(BOOL)wraps;

- (NSInteger)value;
- (void)setValue:(NSInteger)value;

// Disabled while the timer runs; the stepper greys and the text is read-only.
- (void)setEditable:(BOOL)editable;

- (void)setTarget:(id)target action:(SEL)action;

@end
