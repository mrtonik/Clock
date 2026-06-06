// SPDX-License-Identifier: GPL-2.0-or-later
// Copyright (C) 2026 Michael Hupp

#import "ClockUI.h"

#import <time.h>

NSTimeInterval ClockMonotonicNow(void) {
#if defined(CLOCK_MONOTONIC)
  struct timespec ts;
  if (clock_gettime(CLOCK_MONOTONIC, &ts) == 0) {
    return (NSTimeInterval)ts.tv_sec + (NSTimeInterval)ts.tv_nsec / 1.0e9;
  }
#endif
  return [NSDate timeIntervalSinceReferenceDate];
}

NSFont *ClockMonoFont(CGFloat size, NSFont *fallback) {
  NSFont *mono = [NSFont fontWithName:@"SourceCodePro-Regular" size:size];
  return mono ? mono : fallback;
}

NSString *ClockDecimalSeparator(void) {
  NSString *s = [[NSLocale currentLocale] objectForKey:NSLocaleDecimalSeparator];
  return ([s length] > 0) ? s : @".";
}

CGFloat ClockFitButtonWidth(NSArray *titles, CGFloat minWidth) {
  NSDictionary *attrs = [NSDictionary
      dictionaryWithObject:[NSFont systemFontOfSize:[NSFont systemFontSize]]
                    forKey:NSFontAttributeName];
  CGFloat w = minWidth;
  NSEnumerator *e = [titles objectEnumerator];
  NSString *t;
  while ((t = [e nextObject]) != nil) {
    CGFloat tw = ceil([t sizeWithAttributes:attrs].width) + 28.0;  // rounded-bezel padding
    if (tw > w) {
      w = tw;
    }
  }
  return w;
}

NSButton *ClockMakeButton(NSString *title, NSRect frame, id target, SEL action) {
  NSButton *b = [[[NSButton alloc] initWithFrame:frame] autorelease];
  [b setTitle:title];
  [b setBezelStyle:NSRoundedBezelStyle];
  [b setTarget:target];
  [b setAction:action];
  [b setAutoresizingMask:(NSViewMinXMargin | NSViewMaxXMargin | NSViewMaxYMargin)];
  return b;
}

NSTextField *ClockMakeLabel(NSRect frame, NSFont *font, NSTextAlignment alignment) {
  NSTextField *label = [[[NSTextField alloc] initWithFrame:frame] autorelease];
  [label setEditable:NO];
  [label setSelectable:NO];
  [label setBezeled:NO];
  [label setBordered:NO];
  [label setDrawsBackground:NO];
  [label setFont:font];
  [label setAlignment:alignment];
  return label;
}
