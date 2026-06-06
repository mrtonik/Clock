// SPDX-License-Identifier: GPL-2.0-or-later
// Copyright (C) 2026 Michael Hupp

#import <AppKit/AppKit.h>

// Shared timing/format/view helpers, factored out of the per-section controllers
// where they were duplicated verbatim. The view builders return autoreleased
// objects; the caller owns placement (frame, autoresizing mask, superview) and any
// further styling (text colour, mask overrides).

// Monotonic seconds: immune to wall-clock changes (NTP steps, DST), so elapsed and
// countdown timing only ever advance. CLOCK_MONOTONIC is POSIX and present on both
// Linux and FreeBSD; falls back to NSDate if it is somehow unavailable.
NSTimeInterval ClockMonotonicNow(void);

// A genuinely monospaced face at the given size for the numeric readouts: Eau's
// system font (Inter) is proportional with no reachable tabular-figures feature,
// so name a real monospaced font and fall back to the supplied font if it isn't
// installed — keeping the digits from jittering as they change.
NSFont *ClockMonoFont(CGFloat size, NSFont *fallback);

// The current locale's decimal separator ("." , "," …), "." as a fallback.
NSString *ClockDecimalSeparator(void);

// Uniform push-button width fitting the widest of the (localized) titles, never
// below minWidth — so translations like "Zurücksetzen" / "Réinitialiser" don't
// truncate at a fixed width.
CGFloat ClockFitButtonWidth(NSArray *titles, CGFloat minWidth);

// A rounded push button wired to target/action. The caller may override the
// autoresizing mask afterwards.
NSButton *ClockMakeButton(NSString *title, NSRect frame, id target, SEL action);

// An inert (non-editable, non-selectable, borderless, transparent) text field for
// static captions and readouts, in the given font and alignment. The caller sets
// the autoresizing mask and any text colour.
NSTextField *ClockMakeLabel(NSRect frame, NSFont *font, NSTextAlignment alignment);
