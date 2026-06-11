#!/usr/bin/env python3
# SPDX-License-Identifier: BSD-2-Clause
# Copyright (c) 2026 Michael Hupp
"""Alarms tab — end-of-alarm modal ring. Sets a one-shot alarm for the next
wall-clock minute, waits for it to fire, and dismisses the application-modal alert
via its single Stop button (the only enabled 'Stop' anywhere). Tree-only, so it
never hand-rolls a modal session (which would use-after-free Eau's ring panel)."""

import datetime
import time

import clockflows as flows
from clockkit import clock_run, _frame


def panel_digit_fields(b):
    """The Add Alarm panel's hour + minute boxes (digit text), left to right."""
    fs = [w for w in b.find_in("Add Alarm", "NSTextField") if (w.get("stringValue") or "").isdigit()]
    return sorted(fs, key=lambda w: _frame(w["screen_frame"])[0])


def ampm_popup(b):
    """The AM/PM pop-up (12-hour locales only), by its AM/PM title."""
    return next((w for w in b.find_in("Add Alarm", "NSPopUpButton")
                 if w.get("title") in ("AM", "PM")), None)


def set_period(b, period):
    """Switch the AM/PM pop-up. Item titles aren't exposed, so pick by position:
    the menu lists AM (top) then PM (bottom). New alarms default to AM."""
    pop = ampm_popup(b)
    if pop is None or pop.get("title") == period:
        return
    b.tap(pop, activate=True)
    time.sleep(0.6)
    mv = b.first(cls="NSMenuView")
    dy = 13 if period == "AM" else 40
    b.click_point_in(_frame(mv["screen_frame"]), 31, dy, activate=True)
    time.sleep(0.4)


def alert_stop(b):
    """The ring alert's Stop button = the only enabled 'Stop' in the app."""
    return next((w for w in b.find(cls="NSButton", visible_only=True) or []
                 if w.get("title") == "Stop" and w.get("enabled")), None)


def body(t, s):
    b = s.bridge
    t.ok(b.switch_tab("Alarms"), "switched to Alarms tab")

    # Aim at the next minute, leaving >=25s to fill the form before it fires.
    now = datetime.datetime.now()
    target = now.replace(second=0, microsecond=0) + datetime.timedelta(minutes=1)
    if (60 - now.second) < 25:
        target += datetime.timedelta(minutes=1)
    h24, m = target.hour, target.minute
    h12 = h24 % 12 or 12

    b.tap(b.button("+"))
    t.ok(b.wait_window("Add Alarm", 8), "Add Alarm panel open")
    twelve = ampm_popup(b) is not None
    flows.set_timer_field(b, panel_digit_fields(b)[0], str(h12 if twelve else h24))
    flows.set_timer_field(b, panel_digit_fields(b)[1], str(m))
    if twelve:
        set_period(b, "AM" if h24 < 12 else "PM")
    flows.set_alarm_label(b, "Add Alarm", "Ring Test")
    flows.click_button(b, "Save")
    t.ok(not b.window_present("Add Alarm"), "alarm saved (panel closed)")

    # At the minute boundary the 1 Hz checker fires the one-shot and pops the modal.
    secs = (target - datetime.datetime.now()).total_seconds()
    stop = None
    deadline = time.time() + secs + 30
    while time.time() < deadline:
        stop = alert_stop(b)
        if stop:
            break
        time.sleep(0.5)
    t.ok(stop, "alarm fired: modal ring with a single Stop button")

    # Stop dismisses it (focus the alert window for the XTEST click); app survives.
    dismissed = False
    for _ in range(6):
        cur = alert_stop(b)
        if cur is None:
            dismissed = True
            break
        b.tap(cur, activate=True)
        time.sleep(0.6)
    t.ok(dismissed, "Stop dismisses the ring alert")
    t.ok(s.app.alive(), "app alive after the alarm fires and is stopped")


if __name__ == "__main__":
    clock_run("clock_alarmring", body)
