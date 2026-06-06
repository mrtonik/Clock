// SPDX-License-Identifier: GPL-2.0-or-later
// Copyright (C) 2026 Michael Hupp

#import "ClockFaceView.h"

#import <math.h>

@implementation ClockFaceView

@synthesize timeZone = _timeZone;

- (void)dealloc {
  [_timeZone release];
  [super dealloc];
}

- (BOOL)isFlipped {
  return NO;
}

// +1 in a normal view, -1 in a flipped view (e.g. inside an NSTableView), so the
// dial reads 12-up regardless of the focus view's coordinate orientation.
static CGFloat FlipY(void) {
  return [[NSGraphicsContext currentContext] isFlipped] ? -1.0 : 1.0;
}

// Stroke a hand from the centre at angle (clockwise from 12 o'clock).
static void DrawHand(NSPoint center, CGFloat angle, CGFloat length, CGFloat width) {
  CGFloat fy = FlipY();
  NSPoint tip = NSMakePoint(center.x + length * sin(angle), center.y + fy * length * cos(angle));
  NSBezierPath *path = [NSBezierPath bezierPath];
  [path setLineWidth:width];
  [path setLineCapStyle:NSRoundLineCapStyle];
  [path moveToPoint:center];
  [path lineToPoint:tip];
  [path stroke];
}

+ (void)drawFaceInRect:(NSRect)rect
                  date:(NSDate *)date
              timeZone:(NSTimeZone *)tz
           showNumbers:(BOOL)showNumbers
        showSecondHand:(BOOL)showSecondHand {
  CGFloat side = MIN(rect.size.width, rect.size.height);
  CGFloat radius = side / 2.0 - 2.0;
  NSPoint center = NSMakePoint(NSMidX(rect), NSMidY(rect));

  // Dial.
  NSRect circle = NSMakeRect(center.x - radius, center.y - radius, radius * 2, radius * 2);
  NSBezierPath *dial = [NSBezierPath bezierPathWithOvalInRect:circle];
  [[NSColor whiteColor] set];
  [dial fill];
  [[NSColor blackColor] set];
  [dial setLineWidth:1.5];
  [dial stroke];

  // Tick marks. The small city-row glyph (compact) shows only short ticks at the
  // quarters (12/3/6/9) so its rim reads cleanly at ~19px radius; the big dial keeps
  // the full 12-tick band with longer ticks at the quarters.
  CGFloat fy = FlipY();
  BOOL compact = (radius < 30.0);
  for (int i = 0; i < 12; i++) {
    BOOL major = (i % 3 == 0);
    if (compact && !major) {
      continue;  // only the quarter ticks on the small clocks
    }
    CGFloat a = i * M_PI / 6.0;
    CGFloat outer = radius - 1.0;
    CGFloat inner = compact ? outer - MAX(1.5, radius * 0.12) : radius - (major ? 6.0 : 3.0);
    NSPoint p1 = NSMakePoint(center.x + outer * sin(a), center.y + fy * outer * cos(a));
    NSPoint p2 = NSMakePoint(center.x + inner * sin(a), center.y + fy * inner * cos(a));
    NSBezierPath *tick = [NSBezierPath bezierPath];
    [tick setLineWidth:(compact || !major) ? 0.75 : 1.5];
    [tick moveToPoint:p1];
    [tick lineToPoint:p2];
    [tick stroke];
  }

  if (showNumbers && radius >= 30.0) {
    NSDictionary *attrs = [NSDictionary
        dictionaryWithObjectsAndKeys:[NSFont systemFontOfSize:radius * 0.18], NSFontAttributeName,
                                     [NSColor blackColor], NSForegroundColorAttributeName, nil];
    NSArray *labels = [NSArray arrayWithObjects:@"12", @"3", @"6", @"9", nil];
    for (int i = 0; i < 4; i++) {
      CGFloat a = i * M_PI / 2.0;
      // Centre the digits a little inside the tick band (≈0.72·radius rather than
      // 0.82) so there's a clear margin between the rim ticks and the numbers.
      CGFloat r = radius * 0.72;
      NSString *s = [labels objectAtIndex:i];
      NSSize sz = [s sizeWithAttributes:attrs];
      NSPoint p = NSMakePoint(center.x + r * sin(a) - sz.width / 2.0,
                              center.y + fy * r * cos(a) - sz.height / 2.0);
      [s drawAtPoint:p withAttributes:attrs];
    }
  }

  // Hands.
  NSCalendar *cal = [NSCalendar currentCalendar];
  if (tz != nil) {
    [cal setTimeZone:tz];
  }
  NSDateComponents *c = [cal components:(NSCalendarUnitHour | NSCalendarUnitMinute |
                                         NSCalendarUnitSecond)
                              fromDate:date];
  CGFloat hour = [c hour] + [c minute] / 60.0;
  CGFloat minute = [c minute] + [c second] / 60.0;
  CGFloat second = [c second];

  [[NSColor blackColor] set];
  DrawHand(center, hour * M_PI / 6.0, radius * 0.5, MAX(1.5, radius * 0.06));
  DrawHand(center, minute * M_PI / 30.0, radius * 0.78, MAX(1.0, radius * 0.04));
  if (showSecondHand) {
    [[NSColor redColor] set];
    DrawHand(center, second * M_PI / 30.0, radius * 0.82, MAX(0.75, radius * 0.02));
  }

  // Hub.
  CGFloat hub = MAX(1.5, radius * 0.05);
  NSRect hubRect = NSMakeRect(center.x - hub, center.y - hub, hub * 2, hub * 2);
  [[NSColor blackColor] set];
  [[NSBezierPath bezierPathWithOvalInRect:hubRect] fill];
}

- (void)drawRect:(NSRect)dirtyRect {
  [[ClockFaceView class] drawFaceInRect:[self bounds]
                                   date:[NSDate date]
                               timeZone:_timeZone
                            showNumbers:YES
                         showSecondHand:YES];
}

@end
