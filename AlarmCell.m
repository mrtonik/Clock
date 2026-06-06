// SPDX-License-Identifier: GPL-2.0-or-later
// Copyright (C) 2026 Michael Hupp

#import "AlarmCell.h"

#import "AppMetrics.h"

@implementation AlarmCell

- (void)dealloc {
  [_titleFont release];
  [super dealloc];
}

// NSCell's -copyWithZone: bitwise-copies (NSCopyObject) then re-retains only the
// ivars it knows about — our _titleFont is left shared but un-retained, so the
// copy's -dealloc would over-release it. NSTableView copies the prepared data
// cell on click/draw, which then frees the font out from under the real cell
// (intermittent use-after-free crash on the next redraw). Retain it for the copy.
- (id)copyWithZone:(NSZone *)zone {
  AlarmCell *copy = [super copyWithZone:zone];
  copy->_titleFont = [_titleFont retain];
  return copy;
}

- (void)setTitleFont:(NSFont *)font {
  if (font != _titleFont) {
    [_titleFont release];
    _titleFont = [font retain];
  }
}

- (void)drawInteriorWithFrame:(NSRect)frame inView:(NSView *)controlView {
  NSDictionary *value = [self objectValue];
  if (![value isKindOfClass:[NSDictionary class]]) {
    return;
  }
  NSString *title = [value objectForKey:@"title"];
  NSString *subtitle = [value objectForKey:@"subtitle"];
  if (title == nil) {
    title = @"";
  }
  if (subtitle == nil) {
    subtitle = @"";
  }

  NSFont *titleFont = _titleFont ? _titleFont : APPM_FONT_LIST_TIME;

  BOOL hi = [self isHighlighted];
  NSColor *titleColor = hi ? [NSColor selectedTextColor] : [NSColor textColor];
  NSColor *subColor = hi ? [NSColor selectedTextColor] : [NSColor darkGrayColor];

  NSDictionary *titleAttrs = [NSDictionary
      dictionaryWithObjectsAndKeys:titleFont, NSFontAttributeName, titleColor,
                                   NSForegroundColorAttributeName, nil];
  NSDictionary *subAttrs = [NSDictionary
      dictionaryWithObjectsAndKeys:APPM_FONT_SMALL, NSFontAttributeName,
                                   subColor, NSForegroundColorAttributeName, nil];

  CGFloat inset = 6.0;
  CGFloat textX = frame.origin.x + inset;
  CGFloat textW = frame.size.width - 2 * inset;
  if (textW < 10.0) {
    return;
  }

  NSSize titleSz = [title sizeWithAttributes:titleAttrs];
  CGFloat gap = 2.0;
  // A subtitle-less row (e.g. "Every Day") centres the title alone.
  CGFloat subH = [subtitle length] > 0 ? [subtitle sizeWithAttributes:subAttrs].height : 0.0;
  CGFloat block = titleSz.height + ([subtitle length] > 0 ? gap + subH : 0.0);
  CGFloat top = frame.origin.y + (frame.size.height - block) / 2.0;

  [title drawInRect:NSMakeRect(textX, top, textW, titleSz.height) withAttributes:titleAttrs];
  if ([subtitle length] > 0) {
    [subtitle drawInRect:NSMakeRect(textX, top + titleSz.height + gap, textW, subH)
          withAttributes:subAttrs];
  }
}

@end
