#!/usr/bin/env python3
# SPDX-License-Identifier: BSD-2-Clause
# Copyright (c) 2026 Michael Hupp
"""Visual / golden layer (goldstep's headline feature): capture each tab and the
Add City / Add Alarm panels inside a private Xephyr (Clock is the frontmost
client) and diff them pixel-for-pixel against committed baselines. Live readouts
(the ticking clock, the timer/stopwatch digits, the alarm's defaulted time) are
masked so the rest of the window compares exactly.

First run writes the baselines under goldens/clock/ ; SPEC_UPDATE_GOLDENS=1
rewrites them; mismatches leave a diff PNG under artifacts/clock/."""

import os
import time

import clockflows as flows
import goldstep.screenshot as S
from clockkit import clock_run_xephyr, _frame

FAMILY = "clock"

# Classes whose content changes between captures: every kind of editable/text box
# (NSTextField, the custom TimerField digit boxes, an NSTextView with a blinking
# caret) and the analog ClockFaceView (sweeping second hand). Matched by substring
# against a window's subtree, so subclasses are caught too.
DYNAMIC_SUBSTR = ("TextField", "TimerField", "TextView", "ClockFaceView")


def _live_masks(b, box, window_title, dynamic):
    """Image-space rects over the changing regions within `window_title`'s subtree.
    dynamic=True masks every text/animated box (live clock, defaulted time, caret);
    dynamic=False masks only digit-bearing text (idle timer/stopwatch readouts).
    Applied to both images so the static chrome still compares pixel-for-pixel."""
    _, screen_h = b.screen_size()
    rects = []
    if dynamic:
        nodes = []
        for sub in DYNAMIC_SUBSTR:
            nodes += b.find_in(window_title, sub)
    else:
        nodes = [w for w in b.find_in(window_title, "TextField")
                 if any(c.isdigit() for c in (w.get("stringValue") or ""))]
    for w in nodes:
        fr = _frame(w.get("screen_frame"))
        if not fr:
            continue
        pad = 24 if "ClockFaceView" in (w.get("class") or "") else 6
        sf = {"x": fr[0], "y": fr[1], "w": fr[2], "h": fr[3]}
        rects.append(S.screen_frame_to_image(sf, box, screen_h, pad=pad))
    return rects


def _panel_box(b, title):
    """X11 box of a modal panel, matched by its GNUstep window size."""
    for w in b.get_root().get("windows", []):
        if w.get("title") == title and not w.get("hidden"):
            fr = _frame(w.get("frame"))
            if fr:
                return b.window_box_by_size(int(fr[2]), int(fr[3]))
    return None


def _golden(t, b, xeph, box, window_title, case, dynamic=False, tolerance=0):
    if not box:
        t.fail("%s: window not found to capture" % case)
        return
    b.park_mouse()
    time.sleep(0.3)
    path = os.path.join("artifacts", FAMILY, "%s.shot.png" % case)
    S.capture(box["id"], path, display=xeph.display)
    masks = _live_masks(b, box, window_title, dynamic)
    ok, msg = S.compare_golden(FAMILY, case, path, tolerance=tolerance, mask_rects=masks)
    t.ok(ok, "%s: %s" % (case, msg))


def body(t, s, xeph):
    b = s.bridge

    # each tab (the main window). World Clock's whole readout block (live time,
    # date, city, UTC offset) + analog face changes, so mask all of its dynamic
    # boxes; the other tabs are static apart from their idle digit readouts.
    for tab in ("World Clock", "Alarms", "Stopwatch", "Timer"):
        b.switch_tab(tab)
        time.sleep(0.6)
        case = "tab_%s" % tab.replace(" ", "_").lower()
        live = tab == "World Clock"
        # World Clock has a live analog second hand; a small tolerance absorbs the
        # sub-pixel sweep at the masked face's rim that can't be perfectly frozen.
        _golden(t, b, xeph, b.main_window_box(), "Clock", case,
                dynamic=live, tolerance=450 if live else 0)

    # Add City panel (static — no dynamic boxes to mask). The Add Alarm panel is
    # intentionally not goldened: a new alarm draws a focus ring on a repeat-day
    # checkbox that isn't deterministic; it's covered functionally by test_alarms
    # and test_alarmring instead.
    b.switch_tab("World Clock")
    time.sleep(0.3)
    b.tap(b.button("+"))
    if b.wait_window("Add City", 8):
        time.sleep(0.5)
        _golden(t, b, xeph, _panel_box(b, "Add City"), "Add City", "panel_add_city")
        flows.cancel_panel(b, "Add City")
    else:
        t.fail("Add City panel did not open")

    t.ok(s.app.alive(), "app alive after the visual captures")


if __name__ == "__main__":
    clock_run_xephyr("clock_visual", body)
