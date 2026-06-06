// SPDX-License-Identifier: GPL-2.0-or-later
// Copyright (C) 2026 Michael Hupp

#import <AppKit/AppKit.h>

// A two-line table cell: a title line over a smaller grey subtitle, the pair
// vertically centred and left-aligned. Used for both the alarm column (big bold
// time + label) and the repeat column (schedule title + day list); the title
// font distinguishes them. Its objectValue is an NSDictionary with @"title" and
// @"subtitle" strings (either may be empty).
@interface AlarmCell : NSCell
{
  NSFont *_titleFont;
}

// Defaults to the bold system font at 18pt if never set.
- (void)setTitleFont:(NSFont *)font;

@end
