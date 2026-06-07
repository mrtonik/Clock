// SPDX-License-Identifier: GPL-2.0-or-later
// Copyright (C) 2026 Michael Hupp

#import "AppDelegate.h"

#import "AlarmController.h"
#import "AlarmSection.h"
#import "AppMetrics.h"
#import "ClockMenuTags.h"
#import "ClockSection.h"
#import "StopwatchController.h"
#import "StopwatchSection.h"
#import "TimerController.h"
#import "TimerSection.h"
#import "WorldClockController.h"

// Stable internal section identifiers — never localized. Used as tab identifiers
// and _sections keys, decoupled from the (localized) display labels so menu/tab
// lookups stay language-independent.
static NSString *const SectionWorldClock = @"World Clock";
static NSString *const SectionAlarms = @"Alarms";
static NSString *const SectionStopwatch = @"Stopwatch";
static NSString *const SectionTimer = @"Timer";

// Localized display labels for the four sections. The same macro drives both a
// section's tab label and its menu-bar entry, so a menu title can never diverge
// from its tab — in any language.
#define ClockLabelWorldClock NSLocalizedString(@"World Clock", @"tab/menu")
#define ClockLabelAlarms     NSLocalizedString(@"Alarms", @"tab/menu")
#define ClockLabelStopwatch  NSLocalizedString(@"Stopwatch", @"tab/menu")
#define ClockLabelTimer      NSLocalizedString(@"Timer", @"tab/menu")

@implementation AppDelegate

- (void)dealloc {
  [_window release];
  [_worldClock release];
  [_stopwatch release];
  [_timer release];
  [_alarms release];
  [_sections release];
  [super dealloc];
}

// The controller backing the currently-selected tab, or nil.
- (id)activeSectionObject {
  NSString *ident = [[_tabView selectedTabViewItem] identifier];
  return (ident != nil) ? [_sections objectForKey:ident] : nil;
}

// The ClockSection for the currently-selected tab, or nil (e.g. placeholders).
- (id<ClockSection>)activeSection {
  id section = [self activeSectionObject];
  return [section conformsToProtocol:@protocol(ClockSection)] ? section : nil;
}

// The StopwatchSection for the active tab, or nil — so the Stopwatch menu items
// fire and validate only while that tab is up.
- (id<StopwatchSection>)activeStopwatch {
  id section = [self activeSectionObject];
  return [section conformsToProtocol:@protocol(StopwatchSection)] ? section : nil;
}

// The TimerSection for the active tab, or nil — so the Timer menu items fire and
// validate only while that tab is up.
- (id<TimerSection>)activeTimer {
  id section = [self activeSectionObject];
  return [section conformsToProtocol:@protocol(TimerSection)] ? section : nil;
}

// The AlarmSection for the active tab, or nil — so the Alarms menu items fire and
// validate only while that tab is up.
- (id<AlarmSection>)activeAlarms {
  id section = [self activeSectionObject];
  return [section conformsToProtocol:@protocol(AlarmSection)] ? section : nil;
}

// Edit → Copy fell through the responder chain to here (no text field claimed
// it): copy whatever the active section provides.
- (void)copy:(id)sender {
  NSString *str = [[self activeSection] copyableString];
  if ([str length] == 0) {
    return;
  }
  NSPasteboard *pb = [NSPasteboard generalPasteboard];
  [pb declareTypes:[NSArray arrayWithObject:NSStringPboardType] owner:nil];
  [pb setString:str forType:NSStringPboardType];
}

// Stopwatch menu commands: no explicit target, so they ride the responder
// chain down to here and forward to the active tab's stopwatch (nil elsewhere).
- (void)stopwatchStartStop:(id)sender {
  [[self activeStopwatch] startStop];
}

- (void)stopwatchLap:(id)sender {
  [[self activeStopwatch] lap];
}

- (void)stopwatchReset:(id)sender {
  [[self activeStopwatch] reset];
}

- (void)stopwatchClear:(id)sender {
  [[self activeStopwatch] clearLaps];
}

// Timer menu commands: same responder-chain forwarding as the Stopwatch items.
- (void)timerStart:(id)sender {
  [[self activeTimer] start];
}

- (void)timerStop:(id)sender {
  [[self activeTimer] stop];
}

- (void)timerReset:(id)sender {
  [[self activeTimer] reset];
}

// Alarms menu commands: same responder-chain forwarding as Stopwatch/Timer.
- (void)alarmAdd:(id)sender {
  [[self activeAlarms] addAlarm];
}

- (void)alarmEdit:(id)sender {
  [[self activeAlarms] editAlarm];
}

- (void)alarmDelete:(id)sender {
  [[self activeAlarms] deleteAlarm];
}

- (BOOL)validateMenuItem:(NSMenuItem *)item {
  SEL action = [item action];
  if (action == @selector(copy:)) {
    return ([[[self activeSection] copyableString] length] > 0);
  }
  id<StopwatchSection> sw = [self activeStopwatch];
  if (action == @selector(stopwatchStartStop:)) {
    [item setTitle:(sw != nil && [sw isRunning]) ? NSLocalizedString(@"Stop  (Space)", @"stopwatch menu")
                                                  : NSLocalizedString(@"Start  (Space)", @"stopwatch menu")];
    return (sw != nil);
  }
  if (action == @selector(stopwatchLap:)) {
    return (sw != nil && [sw canLap]);
  }
  if (action == @selector(stopwatchReset:)) {
    return (sw != nil && [sw canReset]);
  }
  if (action == @selector(stopwatchClear:)) {
    return (sw != nil && [sw canClear]);
  }
  id<TimerSection> tm = [self activeTimer];
  if (action == @selector(timerStart:)) {
    return (tm != nil && [tm canStart]);
  }
  if (action == @selector(timerStop:)) {
    return (tm != nil && [tm canStop]);
  }
  if (action == @selector(timerReset:)) {
    return (tm != nil && [tm canReset]);
  }
  id<AlarmSection> al = [self activeAlarms];
  if (action == @selector(alarmAdd:)) {
    return (al != nil);
  }
  if (action == @selector(alarmEdit:)) {
    return (al != nil && [al canEditSelection]);
  }
  if (action == @selector(alarmDelete:)) {
    return (al != nil && [al canDeleteSelection]);
  }
  return YES;
}

// Section submenus validate lazily; refresh them when the tab changes so their
// enabled state and the Start/Stop title track the now-active section.
// Arm the stopwatch's bare key equivalents (Space/L/Esc/D) only on the Stopwatch
// tab, where there's no text entry. Off-tab they're cleared so those plain keys
// reach text fields (alarm label, city search) instead of being swallowed by the
// menu — see the ivar note and NSMenu performKeyEquivalent: behaviour.
- (void)setStopwatchShortcutsActive:(BOOL)active {
  [_swStart setKeyEquivalent:active ? @" " : @""];
  [_swLap setKeyEquivalent:active ? @"l" : @""];
  [_swReset setKeyEquivalent:active ? @"\033" : @""];
  [_swClear setKeyEquivalent:active ? @"d" : @""];
}

- (void)tabView:(NSTabView *)tabView didSelectTabViewItem:(NSTabViewItem *)item {
  [self setStopwatchShortcutsActive:[[item identifier] isEqual:SectionStopwatch]];
  [_cityMenu update];
  [_alarmsMenu update];
  [_stopwatchMenu update];
  [_timerMenu update];
}

// "About Clock" → the standard GNUstep about panel (GSInfoPanel; its theme line is
// kept by design), fed the human version + author/licence. The version comes from
// the bundle's CFBundleShortVersionString so it can't drift; passing it as
// ApplicationRelease overrides the build-date stamp plistupdate writes there.
- (void)showAboutPanel:(id)sender {
  NSString *version = [[NSBundle mainBundle] objectForInfoDictionaryKey:@"CFBundleShortVersionString"];
  NSDictionary *info = [NSDictionary dictionaryWithObjectsAndKeys:
      @"Clock", @"ApplicationName",
      NSLocalizedString(@"A simple Clock for the Gershwin Desktop", @"about subtitle"),
          @"ApplicationDescription",
      (version != nil ? version : @""), @"ApplicationRelease",
      [NSArray arrayWithObject:@"Michael Hupp"], @"Authors",
      @"", @"Copyright",  // blanked: GSInfoPanel always lays out a copyright label, so an
                          // empty string drops the text (the slot itself can't be removed)
      NSLocalizedString(@"Released under the GNU GPL, version 2 or later", @"about licence"),
          @"CopyrightDescription",
      nil];
  [NSApp orderFrontStandardAboutPanelWithOptions:info];
}

- (void)buildMenu {
  NSMenu *menu = [[[NSMenu alloc] initWithTitle:@"Clock"] autorelease];

  // Application menu (app-named, bold): About / Hide / Quit, per the HIG app-menu
  // structure. GNUstep's Macintosh interface style renders the first submenu as the
  // application menu, so these standard items live here rather than loose on the bar.
  // App menu item shows the application name ("Clock", not localized).
  id<NSMenuItem> appItem = [menu addItemWithTitle:@"Clock" action:NULL keyEquivalent:@""];
  NSMenu *appMenu = [[[NSMenu alloc] initWithTitle:@"Clock"] autorelease];
  [appMenu addItemWithTitle:NSLocalizedString(@"About Clock", @"app menu")
                     action:@selector(showAboutPanel:)
              keyEquivalent:@""];
  [appMenu addItem:[NSMenuItem separatorItem]];
  [appMenu addItemWithTitle:NSLocalizedString(@"Hide", @"app menu") action:@selector(hide:)
              keyEquivalent:@"h"];
  [appMenu addItemWithTitle:NSLocalizedString(@"Quit", @"app menu") action:@selector(terminate:)
              keyEquivalent:@"q"];
  [menu setSubmenu:appMenu forItem:appItem];

  // Edit — directly after the app menu, per the HIG order
  // (App · Edit · «sections» · Window). Copy rides the responder chain (no explicit
  // target): a focused text field claims it first, otherwise it falls through to
  // -[AppDelegate copy:], which forwards to the active tab's ClockSection.
  id<NSMenuItem> edit = [menu addItemWithTitle:NSLocalizedString(@"Edit", @"menu") action:NULL
                                 keyEquivalent:@""];
  NSMenu *editMenu = [[[NSMenu alloc] initWithTitle:@"Edit"] autorelease];
  [editMenu addItemWithTitle:NSLocalizedString(@"Cut", @"edit menu") action:@selector(cut:)
               keyEquivalent:@"x"];
  [editMenu addItemWithTitle:NSLocalizedString(@"Copy", @"edit menu") action:@selector(copy:)
               keyEquivalent:@"c"];
  [editMenu addItemWithTitle:NSLocalizedString(@"Paste", @"edit menu") action:@selector(paste:)
               keyEquivalent:@"v"];
  [editMenu addItemWithTitle:NSLocalizedString(@"Select All", @"edit menu") action:@selector(selectAll:)
               keyEquivalent:@"a"];
  [menu setSubmenu:editMenu forItem:edit];

  // World Clock section menu (city add/remove). Its bar title uses the SAME localized
  // label as the World Clock tab, so the two never diverge in any language.
  id<NSMenuItem> wcItem = [menu addItemWithTitle:ClockLabelWorldClock action:NULL
                                   keyEquivalent:@""];
  _cityMenu = [[[NSMenu alloc] initWithTitle:@"World Clock"] autorelease];
  id<NSMenuItem> addItem = [_cityMenu addItemWithTitle:NSLocalizedString(@"Add City…", @"menu")
                                                action:@selector(addCity:)
                                         keyEquivalent:@"n"];
  [addItem setTarget:_worldClock];
  id<NSMenuItem> removeItem = [_cityMenu addItemWithTitle:NSLocalizedString(@"Remove City", @"menu")
                                                   action:@selector(removeCity:)
                                            keyEquivalent:@""];
  [removeItem setTarget:_worldClock];
  [wcItem setTag:ClockMenuTagCity];
  [menu setSubmenu:_cityMenu forItem:wcItem];

  id<NSMenuItem> alarms = [menu addItemWithTitle:ClockLabelAlarms action:NULL
                                   keyEquivalent:@""];
  _alarmsMenu = [[[NSMenu alloc] initWithTitle:@"Alarms"] autorelease];
  // No explicit target: these ride the responder chain to -[AppDelegate alarm…:],
  // forwarded to the active tab's alarm section (greyed on other tabs). ⌘ + a
  // letter (the Alarms tab has an editable label field in its modal, so bare keys
  // are unsafe). D/E/L avoid every standard ⌘ shortcut and the app's own
  // (N; X/C/V/A; H; Q; J/K/R), and differ from Stopwatch's bare D/L by modifier.
  [_alarmsMenu addItemWithTitle:NSLocalizedString(@"Add Alarm…", @"menu") action:@selector(alarmAdd:)
                  keyEquivalent:@"d"];
  [_alarmsMenu addItemWithTitle:NSLocalizedString(@"Edit Alarm…", @"menu") action:@selector(alarmEdit:)
                  keyEquivalent:@"e"];
  [_alarmsMenu addItemWithTitle:NSLocalizedString(@"Delete Alarm", @"menu") action:@selector(alarmDelete:)
                  keyEquivalent:@"l"];
  [alarms setTag:ClockMenuTagAlarms];
  [menu setSubmenu:_alarmsMenu forItem:alarms];

  id<NSMenuItem> stopwatch = [menu addItemWithTitle:ClockLabelStopwatch action:NULL
                                      keyEquivalent:@""];
  _stopwatchMenu = [[[NSMenu alloc] initWithTitle:@"Stopwatch"] autorelease];
  // No explicit target: these ride the responder chain to -[AppDelegate …],
  // which forwards to the active tab's stopwatch (greyed on other tabs).
  // Bare key equivalents (modifier mask 0, no Command): safe because the items
  // only validate/fire on the Stopwatch tab, which has no text entry. The key is
  // also spelled out in the title — Space/Esc don't render as a legible glyph in
  // the shortcut column, so the title hint is the reliable cue.
  id<NSMenuItem> swStart = [_stopwatchMenu addItemWithTitle:NSLocalizedString(@"Start  (Space)", @"stopwatch menu")
                                                     action:@selector(stopwatchStartStop:)
                                              keyEquivalent:@" "];
  [swStart setKeyEquivalentModifierMask:0];
  id<NSMenuItem> swLap = [_stopwatchMenu addItemWithTitle:NSLocalizedString(@"Lap  (L)", @"stopwatch menu")
                                                   action:@selector(stopwatchLap:)
                                            keyEquivalent:@"l"];
  [swLap setKeyEquivalentModifierMask:0];
  id<NSMenuItem> swReset = [_stopwatchMenu addItemWithTitle:NSLocalizedString(@"Reset  (Esc)", @"stopwatch menu")
                                                     action:@selector(stopwatchReset:)
                                              keyEquivalent:@"\033"];
  [swReset setKeyEquivalentModifierMask:0];
  id<NSMenuItem> swClear = [_stopwatchMenu addItemWithTitle:NSLocalizedString(@"Clear  (D)", @"stopwatch menu")
                                                     action:@selector(stopwatchClear:)
                                              keyEquivalent:@"d"];
  [swClear setKeyEquivalentModifierMask:0];
  _swStart = swStart;
  _swLap = swLap;
  _swReset = swReset;
  _swClear = swClear;
  [stopwatch setTag:ClockMenuTagStopwatch];
  [menu setSubmenu:_stopwatchMenu forItem:stopwatch];

  id<NSMenuItem> timer = [menu addItemWithTitle:ClockLabelTimer action:NULL
                                  keyEquivalent:@""];
  _timerMenu = [[[NSMenu alloc] initWithTitle:@"Timer"] autorelease];
  // Same responder-chain forwarding as Stopwatch (no explicit target → active
  // tab's timer; greyed elsewhere). Command + a letter here — unlike the
  // Stopwatch's bare keys — because the Timer tab has editable number fields, so
  // bare keystrokes must keep reaching the text. J/K/R avoid every standard
  // ⌘ shortcut and Eau renders them in the shortcut column.
  [_timerMenu addItemWithTitle:NSLocalizedString(@"Start", @"timer menu") action:@selector(timerStart:)
                 keyEquivalent:@"j"];
  [_timerMenu addItemWithTitle:NSLocalizedString(@"Stop", @"timer menu") action:@selector(timerStop:)
                 keyEquivalent:@"k"];
  [_timerMenu addItemWithTitle:NSLocalizedString(@"Reset", @"timer menu") action:@selector(timerReset:)
                 keyEquivalent:@"r"];
  [timer setTag:ClockMenuTagTimer];
  [menu setSubmenu:_timerMenu forItem:timer];

  // Window — standard even for a single-window app (HIG). Registered via
  // setWindowsMenu: so AppKit maintains the open-window list automatically.
  id<NSMenuItem> windowItem = [menu addItemWithTitle:NSLocalizedString(@"Window", @"menu") action:NULL
                                       keyEquivalent:@""];
  NSMenu *windowMenu = [[[NSMenu alloc] initWithTitle:@"Window"] autorelease];
  [windowMenu addItemWithTitle:NSLocalizedString(@"Minimize", @"window menu")
                        action:@selector(performMiniaturize:) keyEquivalent:@"m"];
  [windowMenu addItemWithTitle:NSLocalizedString(@"Zoom", @"window menu")
                        action:@selector(performZoom:) keyEquivalent:@""];
  [windowMenu addItem:[NSMenuItem separatorItem]];
  [windowMenu addItemWithTitle:NSLocalizedString(@"Bring All to Front", @"window menu")
                        action:@selector(arrangeInFront:) keyEquivalent:@""];
  [menu setSubmenu:windowMenu forItem:windowItem];
  [NSApp setWindowsMenu:windowMenu];

  [NSApp setMainMenu:menu];
}

// Identifier is a stable English constant (used for _sections lookup); label is
// the localized text shown on the tab.
- (void)addTab:(NSString *)identifier label:(NSString *)label view:(NSView *)view {
  NSTabViewItem *item = [[[NSTabViewItem alloc] initWithIdentifier:identifier] autorelease];
  [item setLabel:label];
  [item setView:view];
  [_tabView addTabViewItem:item];
}

- (void)applicationWillFinishLaunching:(NSNotification *)note {
  // Eau's minimum window width is 500; size the default a touch above it so the
  // 24px tab-content margins have room without squeezing the tables.
  NSRect frame = NSMakeRect(0, 0, 520, 440);
  _window = [[NSWindow alloc]
      initWithContentRect:frame
                styleMask:(NSTitledWindowMask | NSClosableWindowMask | NSMiniaturizableWindowMask |
                           NSResizableWindowMask)
                  backing:NSBackingStoreBuffered
                    defer:NO];
  [_window setTitle:@"Clock"];
  [_window setMinSize:NSMakeSize(APPM_WIN_MIN_W, 380)];
  // Single-window app: route the window-manager close button through
  // -terminate: (see -windowShouldClose:) so the quit-warning alert runs before
  // the window is ever torn down. setReleasedWhenClosed:NO guards _window from
  // becoming a dangling pointer should it ever close by another route.
  [_window setReleasedWhenClosed:NO];
  [_window setDelegate:self];

  CGFloat inset = APPM_SPACE_8;
  _tabView = [[[NSTabView alloc] initWithFrame:NSMakeRect(inset, inset,
                                                          frame.size.width - 2 * inset,
                                                          frame.size.height - 2 * inset)] autorelease];
  [_tabView setAutoresizingMask:(NSViewWidthSizable | NSViewHeightSizable)];
  [_tabView setDelegate:self];

  _worldClock = [[WorldClockController alloc] init];
  _stopwatch = [[StopwatchController alloc] init];
  _timer = [[TimerController alloc] init];
  _alarms = [[AlarmController alloc] init];
  _sections = [[NSMutableDictionary alloc] init];
  [_sections setObject:_worldClock forKey:SectionWorldClock];
  [_sections setObject:_alarms forKey:SectionAlarms];
  [_sections setObject:_stopwatch forKey:SectionStopwatch];
  [_sections setObject:_timer forKey:SectionTimer];
  [self buildMenu];
  [self addTab:SectionWorldClock label:ClockLabelWorldClock view:[_worldClock view]];
  [self addTab:SectionAlarms label:ClockLabelAlarms view:[_alarms view]];
  [self addTab:SectionStopwatch label:ClockLabelStopwatch view:[_stopwatch view]];
  [self addTab:SectionTimer label:ClockLabelTimer view:[_timer view]];
  // Initial tab is World Clock → stopwatch bare keys start disarmed.
  [self setStopwatchShortcutsActive:[[[_tabView selectedTabViewItem] identifier]
                                        isEqual:SectionStopwatch]];

  [[_window contentView] addSubview:_tabView];
  [_window center];
}

- (void)applicationDidFinishLaunching:(NSNotification *)note {
  [_window makeKeyAndOrderFront:nil];
  [NSApp activateIgnoringOtherApps:YES];
}

// Alarms/timers/the stopwatch only run while Clock is open (there is no
// background scheduler), so warn before quitting if any is still counting or
// armed — otherwise it would silently stop keeping time.
- (NSApplicationTerminateReply)applicationShouldTerminate:(NSApplication *)app {
  BOOL active = [_stopwatch isRunning] || [_timer isRunning] || [_alarms hasEnabledAlarms];
  if (!active) {
    return NSTerminateNow;
  }
  NSAlert *alert = [[[NSAlert alloc] init] autorelease];
  [alert setMessageText:NSLocalizedString(@"Clock is still keeping time", @"quit alert")];
  [alert setInformativeText:
      NSLocalizedString(@"A running timer or stopwatch, or an armed alarm, won't keep running once "
                        @"Clock is closed.", @"quit alert")];
  [alert addButtonWithTitle:NSLocalizedString(@"Quit Anyway", @"quit alert")];
  [alert addButtonWithTitle:NSLocalizedString(@"Cancel", @"button")];
  return ([alert runModal] == NSAlertFirstButtonReturn) ? NSTerminateNow : NSTerminateCancel;
}

// The window-manager close button reaches here via -performClose:. Route it
// through -terminate: (same path as menu Quit) so -applicationShouldTerminate:
// runs the quit-warning alert first, then return NO so the window is never closed
// out from under a cancelled quit. If termination proceeds, the app exits and the
// return value is moot. Because the window thus never closes on its own,
// -applicationShouldTerminateAfterLastWindowClosed: is intentionally not
// implemented (it would re-introduce the close-then-ask ordering this avoids).
- (BOOL)windowShouldClose:(id)sender {
  [NSApp terminate:sender];
  return NO;
}

@end
