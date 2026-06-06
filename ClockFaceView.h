// SPDX-License-Identifier: GPL-2.0-or-later
// Copyright (C) 2026 Michael Hupp

#import <AppKit/AppKit.h>

@class NSTimeZone;

// Analog clock face. Draws the time for its time zone; reusable drawing routine
// is exposed so table cells can render a small glyph for the same look.
@interface ClockFaceView : NSView
{
  NSTimeZone *_timeZone;
}

@property (retain) NSTimeZone *timeZone;

// Draw an analog face for date/tz inside rect.
// showNumbers: draw 12/3/6/9. showSecondHand: draw the sweep hand.
+ (void)drawFaceInRect:(NSRect)rect
                  date:(NSDate *)date
              timeZone:(NSTimeZone *)tz
           showNumbers:(BOOL)showNumbers
        showSecondHand:(BOOL)showSecondHand;

@end
