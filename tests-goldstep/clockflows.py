# SPDX-License-Identifier: BSD-2-Clause
# Copyright (c) 2026 Michael Hupp
"""Reusable Clock interaction flows on top of ClockBridge, shared by the test
files. All driving is through goldstep's stable tools + XTEST; detection uses
window titles, visible widget state, and the persisted defaults (never
placeholders, never invoke_selector)."""

import time

from clockkit import _frame


def button(b, title, timeout=4):
    """Wait for and return a visible NSButton with this exact title."""
    deadline = time.time() + timeout
    while time.time() < deadline:
        w = b.button(title)
        if w:
            return w
        time.sleep(0.2)
    return None


def wait_enabled(b, title, timeout=3):
    """Poll until a button reports enabled (input is processed asynchronously, so
    state can lag the click that caused it)."""
    deadline = time.time() + timeout
    while time.time() < deadline:
        w = b.button(title)
        if w and w.get("enabled"):
            return True
        time.sleep(0.2)
    return False


def click_button(b, title, timeout=4):
    w = button(b, title, timeout)
    if not w:
        raise AssertionError("button %r not found" % title)
    b.tap(w)
    return w


# ---- World Clock ----
def open_add_city(b):
    """Click '+' on the World Clock tab; True once the Add City panel is up."""
    b.tap(b.button("+"))
    return b.wait_window("Add City", timeout=8)


def type_in_search(b, query):
    """Focus the Add City search field, then type the query."""
    fld = b.first_in("Add City", "NSTextField")
    if not fld:
        return False
    b.tap(fld)
    time.sleep(0.2)
    b.type_text(query)
    time.sleep(0.6)
    return True


def add_city(b, query, row=0):
    """Open panel, type query, pick a result row, Add. True if the panel closed."""
    if not open_add_city(b):
        return False
    if not type_in_search(b, query):
        return False
    tbl = b.first_in("Add City", "TableView")
    if not tbl:
        return False
    b.click_point_in(_frame(tbl["screen_frame"]), 40, 9 + row * 17)  # ~17px rows
    time.sleep(0.3)
    add = b.button("Add")
    if not add or not add.get("enabled"):
        return False
    b.tap(add)
    for _ in range(20):
        if not b.window_present("Add City"):
            return True
        time.sleep(0.2)
    return False


def cancel_panel(b, title):
    """Esc-cancel an open modal panel (Cancel has the Escape key equivalent)."""
    b.type_text("\x1b")
    for _ in range(20):
        if not b.window_present(title):
            return True
        time.sleep(0.2)
    return False


def select_table_row(b, dy_from_top, dx=60):
    """Click a row in the active tab's first visible NSTableView."""
    tbl = b.first(cls="TableView")
    if not tbl:
        return False
    b.click_point_in(_frame(tbl["screen_frame"]), dx, dy_from_top)
    time.sleep(0.3)
    return True


# ---- Timer ----
def timer_value_fields(b):
    """The Timer tab's three H/M/S entry fields (numeric), left to right."""
    fs = [w for w in b.find(cls="NSTextField", visible_only=True)
          if (w.get("stringValue") or "").isdigit()]
    return sorted(fs, key=lambda w: _frame(w["screen_frame"])[0])


def set_timer_field(b, field, text):
    """Set an H/M/S field: click its right edge (cursor lands after the centered
    digits), clear, type, commit with Tab (endEditing/clamp). Clicking the centre
    would drop the cursor between the two zeros and prepend instead."""
    sf = _frame(field["screen_frame"])
    b.click_point_in(sf, int(sf[2] - 8), int(sf[3] / 2))
    time.sleep(0.2)
    b.type_text("\x08" * 4 + text + "\t")
    time.sleep(0.3)


def field_value(b, index):
    """Current string of the Timer field at index 0=H,1=M,2=S (re-read live)."""
    fs = timer_value_fields(b)
    return fs[index].get("stringValue") if index < len(fs) else None


# ---- Alarms ----
def panel_label_field(b, title):
    """The Add/Edit Alarm label field = the widest NSTextField in that panel."""
    flds = b.find_in(title, "NSTextField")
    return max(flds, key=lambda w: _frame(w["screen_frame"])[2]) if flds else None


def set_alarm_label(b, title, text):
    fld = panel_label_field(b, title)
    if not fld:
        return False
    b.tap(fld)
    time.sleep(0.2)
    b.type_text("\x08" * 60 + text)   # clear any prefilled text, then type
    time.sleep(0.2)
    return True


def check_day(b, title, day):
    for w in b.find_in(title, "NSButton"):
        if w.get("title") == day:
            b.tap(w)
            return True
    return False


def add_alarm(b, label, days=()):
    """Open Add Alarm, set the label and any repeat days, Save. True on close."""
    b.tap(b.button("+"))
    if not b.wait_window("Add Alarm", 8):
        return False
    set_alarm_label(b, "Add Alarm", label)
    for d in days:
        check_day(b, "Add Alarm", d)
    click_button(b, "Save")
    for _ in range(20):
        if not b.window_present("Add Alarm"):
            return True
        time.sleep(0.2)
    return False
