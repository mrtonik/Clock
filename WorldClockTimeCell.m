// SPDX-License-Identifier: GPL-2.0-or-later
// Copyright (C) 2026 Michael Hupp

#import "WorldClockTimeCell.h"

#import "AppMetrics.h"

@implementation WorldClockTimeCell

- (void)drawInteriorWithFrame:(NSRect)frame inView:(NSView *)controlView {
  NSString *str = [self stringValue];
  if ([str length] == 0) {
    return;
  }

  NSFont *font = [self font];
  if (font == nil) {
    font = [NSFont systemFontOfSize:[NSFont systemFontSize]];
  }
  NSColor *color = [self isHighlighted] ? [NSColor selectedTextColor] : [NSColor textColor];
  NSDictionary *attrs = [NSDictionary
      dictionaryWithObjectsAndKeys:font, NSFontAttributeName, color,
                                   NSForegroundColorAttributeName, nil];

  // Mirror WorldClockCityCell: a body name line + 2px gap + small subtitle line,
  // the block centred in the row. Centre the time on that name line.
  CGFloat nameH = [@"Mg" sizeWithAttributes:
      [NSDictionary dictionaryWithObject:APPM_FONT_BODY
                                  forKey:NSFontAttributeName]].height;
  CGFloat subH = [@"Mg" sizeWithAttributes:
      [NSDictionary dictionaryWithObject:APPM_FONT_SMALL
                                  forKey:NSFontAttributeName]].height;
  CGFloat block = nameH + 2.0 + subH;
  CGFloat nameCenter = frame.origin.y + (frame.size.height - block) / 2.0 + nameH / 2.0;

  NSSize sz = [str sizeWithAttributes:attrs];
  NSRect r = NSMakeRect(frame.origin.x + 2.0, nameCenter - sz.height / 2.0,
                        frame.size.width - 2.0, sz.height);
  [str drawInRect:r withAttributes:attrs];
}

@end
