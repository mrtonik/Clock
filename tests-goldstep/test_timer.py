#!/usr/bin/env python3
# SPDX-License-Identifier: BSD-2-Clause
# Copyright (c) 2026 Michael Hupp
"""Timer tab: set H/M/S, start/stop(pause)/reset, the live countdown, the
end-of-timer modal alert (shown even with no sound bundles in the sandbox), and
input misuse (clamping, junk, start-at-zero gating)."""

import time

import clockflows as flows
from clockkit import clock_run


def alert_stop(b):
    """The end-of-timer alert's Stop button: the only *enabled* 'Stop' while the
    alert is up (the Clock window's own Stop is disabled during the modal)."""
    for w in b.find(cls="NSButton", visible_only=True) or []:
        if w.get("title") == "Stop" and w.get("enabled"):
            return w
    return None


def clock_stop(b):
    """The Clock main window's own Stop button (scoped to that window's subtree)."""
    return next((w for w in b.find_in("Clock", "NSButton") if w.get("title") == "Stop"), None)


def body(t, s):
    b = s.bridge
    t.ok(b.switch_tab("Timer"), "switched to Timer tab")

    # idle: all zero, Start disabled (nothing to count)
    fields = flows.timer_value_fields(b)
    t.eq(len(fields), 3, "three H/M/S entry fields present")
    t.ok(not b.button("Start")["enabled"], "Start disabled at 00:00:00")

    # misuse: clamping & junk on the seconds field
    flows.set_timer_field(b, flows.timer_value_fields(b)[2], "999")
    t.eq(flows.field_value(b, 2), "59", "seconds 999 clamps to 59")
    flows.set_timer_field(b, flows.timer_value_fields(b)[2], "abc")
    t.eq(flows.field_value(b, 2), "00", "non-numeric seconds becomes 00")
    flows.set_timer_field(b, flows.timer_value_fields(b)[2], "-5")
    t.eq(flows.field_value(b, 2), "00", "negative seconds clamps to 00")

    # set a real short duration -> Start enables
    flows.set_timer_field(b, flows.timer_value_fields(b)[2], "3")
    t.ok(flows.wait_enabled(b, "Start"), "Start enables once a duration is set")

    # start: counts down, Stop enabled, Start disabled
    flows.click_button(b, "Start")
    t.ok(flows.wait_enabled(b, "Stop"), "Stop enabled while running")
    t.ok(not b.button("Start")["enabled"], "Start disabled while running")
    before = flows.field_value(b, 2)
    time.sleep(1.2)
    after = flows.field_value(b, 2)
    t.ne(before, after, "seconds field counts down (%s -> %s)" % (before, after))

    # stop pauses; Reset enabled; resume possible
    flows.click_button(b, "Stop")
    paused = flows.field_value(b, 2)
    t.ok(flows.wait_enabled(b, "Reset"), "Reset enabled after Stop")
    time.sleep(0.6)
    t.eq(flows.field_value(b, 2), paused, "countdown frozen while paused")

    # reset restores the set duration (3s) and re-enables editing/Start
    flows.click_button(b, "Reset")
    time.sleep(0.3)
    t.eq(flows.field_value(b, 2), "03", "Reset restores the dialed-in 3 seconds")

    # fire: a 2s timer reaches zero and pops the app-modal "Timer Finished" alert
    flows.set_timer_field(b, flows.timer_value_fields(b)[2], "2")
    flows.click_button(b, "Start")
    t.ok(b.wait_text("Timer Finished", timeout=8), "end-of-timer alert appears")
    t.ok(b.wait_text("2 seconds", timeout=2), "alert shows the duration in natural language")
    cs = clock_stop(b)
    t.ok(cs and not cs.get("enabled"), "Clock's own Stop is disabled while the alert is modal")
    stop = alert_stop(b)
    t.ok(stop, "alert has a single enabled Stop button")
    b.tap(stop)
    dismissed = False
    for _ in range(10):
        if alert_stop(b) is None:
            dismissed = True
            break
        time.sleep(0.3)
    t.ok(dismissed, "Stop dismisses the end-of-timer alert")
    t.ok(s.app.alive(), "app alive after the timer fires and is stopped")
    if (b.button("Reset") or {}).get("enabled"):
        flows.click_button(b, "Reset")

    # start-at-zero gating (the modal teardown can briefly perturb the fields)
    fields = []
    for _ in range(10):
        fields = flows.timer_value_fields(b)
        if len(fields) == 3:
            break
        time.sleep(0.3)
    t.eq(len(fields), 3, "H/M/S fields addressable again after the alert")
    flows.set_timer_field(b, fields[2], "0")
    t.ok(not b.button("Start")["enabled"], "Start disabled again at 00:00:00")


if __name__ == "__main__":
    clock_run("clock_timer", body)
