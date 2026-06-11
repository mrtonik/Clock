#!/usr/bin/env python3
# SPDX-License-Identifier: BSD-2-Clause
# Copyright (c) 2026 Michael Hupp
"""Menu bar: the section menus enable only on their own tab, the Stopwatch item's
Start/Stop title flips with state, and menu-driven actions work."""

import time

from clockkit import clock_run


def body(t, s):
    b = s.bridge

    # World Clock tab: other sections' items are greyed off-tab
    t.eq(b.active_tab(), "World Clock", "start on World Clock")
    t.ok(not b.menu_enabled("Stopwatch", "Start  (Space)"), "Stopwatch Start greyed off its tab")
    t.ok(not b.menu_enabled("Alarms", "Add Alarm…"), "Add Alarm greyed off its tab")
    t.ok(not b.menu_enabled("Timer", "Reset"), "Timer Reset greyed off its tab")
    edit_items = [it.get("title") for it in b.menu_tree().get("Edit", {}).get("items", [])]
    t.ok(all(x in edit_items for x in ("Cut", "Copy", "Paste", "Select All")),
         "Edit menu exposes the standard items")

    # Stopwatch tab: its items enable; driving Start via the MENU flips the item
    # title to Stop, then back
    b.switch_tab("Stopwatch")
    t.ok(b.menu_enabled("Stopwatch", "Start  (Space)"), "Stopwatch Start enabled on its tab")
    t.ok(not b.menu_enabled("Alarms", "Add Alarm…"), "Add Alarm still greyed on Stopwatch tab")
    b.invoke_menu("Stopwatch", "Start  (Space)")
    time.sleep(0.4)
    t.ok(b.button("Stop"), "menu Start ran the stopwatch (button shows Stop)")
    t.ok(b.menu_item("Stopwatch", "Stop  (Space)"), "menu item title flipped to Stop while running")
    b.invoke_menu("Stopwatch", "Stop  (Space)")
    time.sleep(0.3)
    t.ok(b.button("Start"), "menu Stop halted the stopwatch (button shows Start)")
    b.invoke_menu("Stopwatch", "Reset  (Esc)")  # leave it clean

    # Timer tab gating
    b.switch_tab("Timer")
    t.ok(not b.menu_enabled("Stopwatch", "Start  (Space)"), "Stopwatch greyed on Timer tab")
    t.ok(not b.menu_enabled("Timer", "Start"), "Timer Start greyed at 00:00:00")

    # Alarms tab gating
    b.switch_tab("Alarms")
    t.ok(b.menu_enabled("Alarms", "Add Alarm…"), "Add Alarm enabled on Alarms tab")
    t.ok(not b.menu_enabled("Stopwatch", "Start  (Space)"), "Stopwatch greyed on Alarms tab")

    t.ok(s.app.alive(), "app alive after menu exercises")


if __name__ == "__main__":
    clock_run("clock_menus", body)
