#!/usr/bin/env python3
# SPDX-License-Identifier: BSD-2-Clause
# Copyright (c) 2026 Michael Hupp
"""Stopwatch tab: start/stop/lap/reset/clear via buttons and the menu, button +
menu gating, the running readout, and rapid-toggle misuse."""

import re
import time

import clockflows as flows
from clockkit import clock_run


def readout(b):
    """The big stopwatch time string (MM:SS.cc), from the visible readout field."""
    for w in b.find(cls="NSTextField", visible_only=True):
        v = w.get("stringValue") or ""
        if re.search(r"\d\d[:.]\d\d", v):
            return v
    return None


def body(t, s):
    b = s.bridge
    t.ok(b.switch_tab("Stopwatch"), "switched to Stopwatch tab")

    # idle gating: Start present; Lap/Reset/Clear disabled
    t.ok(b.button("Start"), "Start button present")
    t.ok(not b.button("Lap")["enabled"], "Lap disabled while idle")
    t.ok(not b.button("Reset")["enabled"], "Reset disabled while idle")
    t.ok(not b.button("Clear")["enabled"], "Clear disabled while idle")
    t.eq(b.menu_item("Stopwatch", "Start  (Space)")["enabled"], True, "menu Start enabled on tab")

    # start: title flips to Stop, readout advances, menu shows Stop
    z = readout(b)
    flows.click_button(b, "Start")
    t.ok(flows.wait_enabled(b, "Lap"), "Lap enabled after Start")
    t.ok(b.button("Stop"), "Start button became Stop while running")
    time.sleep(0.7)
    t.ne(readout(b), z, "readout advances while running (%r -> %r)" % (z, readout(b)))
    t.ok("Stop" in (b.menu_item("Stopwatch", "Stop  (Space)") or {}).get("title", ""),
         "menu item reads Stop while running")

    # laps: rows aren't serialized, so verify via Clear gating (canClear = laps>0)
    flows.click_button(b, "Lap")
    time.sleep(0.3)
    flows.click_button(b, "Lap")
    t.ok(flows.wait_enabled(b, "Clear"), "lapping records laps (Clear enabled)")

    # stop: title back to Start, Reset enabled
    flows.click_button(b, "Stop")
    t.ok(flows.wait_enabled(b, "Reset"), "Reset enabled after Stop")
    t.ok(b.button("Start"), "Stop button became Start after stop")

    # reset: readout returns to zero, laps cleared (Clear disabled)
    flows.click_button(b, "Reset")
    time.sleep(0.3)
    t.ok(re.match(r"00[:.]00", readout(b) or ""), "readout reset to zero (%r)" % readout(b))
    t.ok(not b.button("Clear")["enabled"], "reset clears laps (Clear disabled)")

    # run/lap/stop then Clear path
    flows.click_button(b, "Start")
    time.sleep(0.3)
    flows.click_button(b, "Lap")
    time.sleep(0.2)
    flows.click_button(b, "Stop")
    t.ok(flows.wait_enabled(b, "Clear"), "Clear enabled with laps present")
    flows.click_button(b, "Clear")
    time.sleep(0.3)
    t.ok(not b.button("Clear")["enabled"], "Clear empties the lap list (Clear disabled)")

    # misuse: hammer Start/Stop rapidly; app stays alive & consistent
    for _ in range(8):
        sb = b.button("Start") or b.button("Stop")
        b.tap(sb)
        time.sleep(0.12)
    t.ok(s.app.alive(), "app alive after rapid start/stop toggling")
    if b.button("Stop"):
        flows.click_button(b, "Stop")
    t.eq(b.active_tab(), "Stopwatch", "still on Stopwatch tab after misuse")


if __name__ == "__main__":
    clock_run("clock_stopwatch", body)
