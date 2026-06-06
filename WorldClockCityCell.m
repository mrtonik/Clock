// SPDX-License-Identifier: GPL-2.0-or-later
// Copyright (C) 2026 Michael Hupp

#import "WorldClockCityCell.h"

#import "AppMetrics.h"
#import "ClockFaceView.h"
#import "WorldClockEntry.h"
#import "WorldClockFormat.h"

@implementation WorldClockCityCell

- (void)drawInteriorWithFrame:(NSRect)frame inView:(NSView *)controlView {
  WorldClockEntry *entry = [self objectValue];
  if (![entry isKindOfClass:[WorldClockEntry class]]) {
    return;
  }
  NSTimeZone *tz = [entry timeZone];
  NSDate *now = [NSDate date];

  CGFloat inset = 4.0;
  CGFloat glyph = frame.size.height - 2 * inset;
  NSRect glyphRect = NSMakeRect(frame.origin.x + inset, frame.origin.y + inset, glyph, glyph);
  [ClockFaceView drawFaceInRect:glyphRect
                           date:now
                       timeZone:tz
                    showNumbers:NO
                 showSecondHand:NO];

  CGFloat textX = NSMaxX(glyphRect) + 8.0;
  CGFloat textW = NSMaxX(frame) - textX - inset;
  if (textW < 10.0) {
    return;
  }

  BOOL hi = [self isHighlighted];
  NSColor *title = hi ? [NSColor selectedTextColor] : [NSColor textColor];
  NSColor *sub = hi ? [NSColor selectedTextColor] : [NSColor darkGrayColor];

  NSDictionary *titleAttrs = [NSDictionary
      dictionaryWithObjectsAndKeys:APPM_FONT_BODY, NSFontAttributeName, title,
                                   NSForegroundColorAttributeName, nil];
  NSDictionary *subAttrs = [NSDictionary
      dictionaryWithObjectsAndKeys:APPM_FONT_SMALL, NSFontAttributeName, sub,
                                   NSForegroundColorAttributeName, nil];

  NSString *name = [entry displayName] ? [entry displayName] : @"";
  NSString *subtitle = tz ? WCSubtitle(tz, now,
                                       NSLocalizedString(@"Today", @"relative day"),
                                       NSLocalizedString(@"Tomorrow", @"relative day"),
                                       NSLocalizedString(@"Yesterday", @"relative day"),
                                       NSLocalizedString(@"HRS", @"hours-offset unit"))
                          : @"";

  NSSize nameSz = [name sizeWithAttributes:titleAttrs];
  NSSize subSz = [subtitle sizeWithAttributes:subAttrs];
  CGFloat gap = 2.0;
  CGFloat block = nameSz.height + gap + subSz.height;
  CGFloat top = frame.origin.y + (frame.size.height - block) / 2.0;

  [name drawInRect:NSMakeRect(textX, top, textW, nameSz.height) withAttributes:titleAttrs];
  [subtitle drawInRect:NSMakeRect(textX, top + nameSz.height + gap, textW, subSz.height)
        withAttributes:subAttrs];
}

@end
