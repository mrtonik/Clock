#!/usr/bin/env python3
# SPDX-License-Identifier: BSD-2-Clause
# Copyright (c) 2026 Michael Hupp
"""Alarms tab: add/edit/delete via the modal, the enabled checkbox, repeat days,
selection gating, persistence, and label misuse. Alarm rows use a custom cell
(not serialized), so state is verified via the sandbox 'Alarms' defaults and the
selection-driven button gating (this tab has no per-second reload)."""

import time

import clockflows as flows
from clockkit import CLOCK_DOMAIN, DEFAULTS_KEY_ALARMS, clock_run


def alarms_default(s):
    return s.sandbox.read_default(CLOCK_DOMAIN, DEFAULTS_KEY_ALARMS) or ""


def no_alarms(s):
    # An empty list still prints '(\n)'; a dict entry ('{') means an alarm exists.
    return "{" not in alarms_default(s)


def delete_first_alarm(b, s):
    """Select the first alarm row and remove it, retrying (the selection click can
    race app activation). True when the list is empty."""
    for _ in range(4):
        flows.select_table_row(b, dy_from_top=15, dx=100)
        if flows.wait_enabled(b, "−", timeout=1.5):
            flows.click_button(b, "−")
            time.sleep(0.4)
        if no_alarms(s):
            return True
    return no_alarms(s)


def body(t, s):
    b = s.bridge
    t.ok(b.switch_tab("Alarms"), "switched to Alarms tab")

    # clean state: list empty, +/menu enabled, −/Edit disabled
    t.ok(b.button("+")["enabled"], "'+' enabled")
    t.ok(not b.button("−")["enabled"], "'−' disabled with no selection")
    t.ok(not b.button("Edit…")["enabled"], "Edit disabled with no selection")
    t.eq(b.menu_enabled("Alarms", "Add Alarm…"), True, "Add Alarm menu enabled on tab")
    t.ok(no_alarms(s), "no alarms persisted initially")

    # add an alarm (label + Monday repeat)
    t.ok(flows.add_alarm(b, "Wake Up", days=["Monday"]), "Add Alarm panel: set label/day, Save closes it")
    t.ok("Wake Up" in alarms_default(s), "alarm persisted with its label")
    t.ok("enabled = 1" in alarms_default(s), "new alarm is enabled")

    # a row now exists: selecting it enables −/Edit + the menu items
    flows.select_table_row(b, dy_from_top=15, dx=100)
    t.ok(flows.wait_enabled(b, "Edit…"), "Edit enabled once an alarm row is selected")
    t.ok(b.button("−")["enabled"], "'−' enabled with selection")
    t.ok(b.menu_enabled("Alarms", "Delete Alarm"), "Delete Alarm menu enabled with selection")

    # edit it: change the label, Save
    flows.click_button(b, "Edit…")
    t.ok(b.wait_window("Edit Alarm", 8), "Edit Alarm panel opens for the row")
    flows.set_alarm_label(b, "Edit Alarm", "Get Up")
    flows.click_button(b, "Save")
    time.sleep(0.4)
    t.ok("Get Up" in alarms_default(s), "edited label persisted")
    t.ok("Wake Up" not in alarms_default(s), "old label replaced")

    # toggle the enabled checkbox (leftmost column of the row)
    before = alarms_default(s)
    flows.select_table_row(b, dy_from_top=15, dx=10)  # click the checkbox column
    time.sleep(0.4)
    t.ok("enabled = 0" in alarms_default(s), "checkbox toggled the alarm off")
    t.ne(alarms_default(s), before, "toggling changed the persisted state")

    # delete it
    t.ok(delete_first_alarm(b, s), "alarm deleted (none persisted)")

    # misuse: a very long label saves without crashing
    t.ok(flows.add_alarm(b, "L" * 200), "alarm with a 200-char label saves")
    t.ok("L" * 50 in alarms_default(s), "long label persisted (no crash/truncation error)")
    delete_first_alarm(b, s)

    # misuse: Cancel discards a new alarm
    b.tap(b.button("+"))
    t.ok(b.wait_window("Add Alarm", 8), "Add Alarm panel re-opens")
    flows.set_alarm_label(b, "Add Alarm", "Discarded")
    t.ok(flows.cancel_panel(b, "Add Alarm"), "Esc cancels the Add Alarm panel")
    t.ok(no_alarms(s), "cancelled alarm was not added")

    t.ok(s.app.alive(), "app alive after alarm exercises")


if __name__ == "__main__":
    clock_run("clock_alarms", body)
