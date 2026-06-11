#!/usr/bin/env python3
# SPDX-License-Identifier: BSD-2-Clause
# Copyright (c) 2026 Michael Hupp
"""Smoke: a sandboxed Clock launches, attaches over UIBridge, comes up on the
World Clock tab with the expected menu bar, switches tabs, and runs against a
clean defaults DB under Clock's own domain inside the throwaway sandbox (never
the real prefs)."""

from clockkit import (CLOCK_DOMAIN, DEFAULTS_KEY_ALARMS, DEFAULTS_KEY_CITIES,
                      TABS, clock_run)


def body(t, s):
    b = s.bridge

    # launch + attach
    t.ok(s.app.alive(), "Clock launched and is alive")
    t.ok(b.get_root().get("NSApp"), "attached: NSApp present")
    t.ok("Clock" in b.window_titles(), "main window 'Clock' is visible")

    # opens on World Clock with its add/remove buttons
    t.eq(b.active_tab(), "World Clock", "opens on the World Clock tab")
    t.ok(b.button("+"), "World Clock '+' (add city) button present")
    t.ok(b.button("−"), "World Clock '−' (remove city) button present")

    # full menu bar
    mt = b.menu_tree()
    for top in ("Clock", "Edit", "World Clock", "Alarms", "Stopwatch", "Timer"):
        t.ok(top in mt, "menu bar has '%s'" % top)
    t.ok(b.menu_item("Clock", "Quit"), "Clock menu has Quit")
    t.ok(b.menu_item("Alarms", "Add Alarm…"), "Alarms menu has 'Add Alarm…'")

    # sandbox isolation: defaults live in the throwaway dir, and a fresh DB has
    # no user alarms (clean slate, real prefs untouched).
    t.ok(s.sandbox.dir.startswith("/tmp/") or "/goldstep-" in s.sandbox.dir,
         "defaults sandboxed to a throwaway dir")
    raw = s.sandbox.read_plist_file(CLOCK_DOMAIN)
    t.ok(raw is None or DEFAULTS_KEY_ALARMS not in raw,
         "fresh sandbox has no stored alarms")

    # tab switching round-trips
    for tab in ("Alarms", "Stopwatch", "Timer", "World Clock"):
        b.switch_tab(tab)
        t.eq(b.active_tab(), tab, "switch to %s tab" % tab)

    t.ok(s.app.alive(), "Clock still alive after the smoke run")


if __name__ == "__main__":
    clock_run("clock_smoke", body)
