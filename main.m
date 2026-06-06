// SPDX-License-Identifier: GPL-2.0-or-later
// Copyright (C) 2026 Michael Hupp

#import <AppKit/AppKit.h>

#import "AppDelegate.h"

// The runtime's built-in default for NSBoldFont is "Helvetica-Bold", which is
// not installed here. When unset by the theme/global defaults, every
// +boldSystemFontOfSize: logs "…can't be found." and silently falls back to the
// *regular* system face — so bold text renders un-bold, and that fallback font
// (same family name as the regular face, but a distinct object) desyncs the
// attributed-string attribute cache and crashes drawing later. Pin NSBoldFont
// to the system font's own bold variant (e.g. Inter-Medium -> Inter-Bold),
// derived at runtime so no typeface is hard-coded. Registered in the lowest
// priority domain, so a theme/global default still wins if one is ever set.
static void RegisterBoldSystemFontDefault(void) {
  NSFont *system = [NSFont systemFontOfSize:0.0];
  NSFont *bold = [[NSFontManager sharedFontManager] convertFont:system
                                                    toHaveTrait:NSBoldFontMask];
  if (bold != nil && ![[bold fontName] isEqualToString:[system fontName]]) {
    [[NSUserDefaults standardUserDefaults]
        registerDefaults:[NSDictionary dictionaryWithObject:[bold fontName]
                                                     forKey:@"NSBoldFont"]];
  }
}

int main(int argc, const char *argv[]) {
  NSAutoreleasePool *pool = [NSAutoreleasePool new];
  NSApplication *app = [NSApplication sharedApplication];
  RegisterBoldSystemFontDefault();
  [app setDelegate:[AppDelegate new]];
  [pool drain];
  return NSApplicationMain(argc, argv);
}
