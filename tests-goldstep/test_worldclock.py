#!/usr/bin/env python3
# SPDX-License-Identifier: BSD-2-Clause
# Copyright (c) 2026 Michael Hupp
"""World Clock tab: live readout, add/remove city via the modal picker and
buttons, search filtering, and misuse of the picker. Add/remove are verified
against the persisted defaults (table cell text isn't serialized in the UI tree,
so the saved domain is the reliable source of truth)."""

import time

import clockflows as flows
from clockkit import CLOCK_DOMAIN, DEFAULTS_KEY_CITIES, clock_run, _frame


def body(t, s):
    b = s.bridge
    t.eq(b.active_tab(), "World Clock", "starts on World Clock tab")

    # digital readout has a value
    lbl = b.first(cls="NSTextField")
    t.ok(lbl and lbl.get("stringValue"),
         "digital readout has a value (%r)" % (lbl or {}).get("stringValue"))

    # clean-state gating
    t.ok(b.button("+") and b.button("+")["enabled"], "'+' enabled")
    t.ok(b.button("−") and not b.button("−")["enabled"], "'−' disabled with no selection")

    def cities():
        return s.sandbox.read_plist_file(CLOCK_DOMAIN) or ""

    # add a city (happy path)
    t.ok(flows.add_city(b, "Reykjavik"), "Add City panel: search, pick, Add closes the panel")
    t.ok("Reykjavik" in cities(), "added city is in the saved list")

    # select the added city and remove it; the list reloads on the 1 Hz tick
    # (which clears the selection), so select + '−' is retried.
    removed = False
    for _ in range(5):
        flows.select_table_row(b, dy_from_top=70)  # row 1 (home city is row 0)
        mb = b.button("−")
        if mb and mb.get("enabled"):
            b.tap(mb)
        time.sleep(0.4)
        if "Reykjavik" not in cities():
            removed = True
            break
    t.ok(removed, "selecting a city row and clicking '−' removes it")

    # search misuse: garbage yields no results, Add stays disabled. Row text isn't
    # serialized once scrolled off, so measure the picker table's content height.
    def picker_h():
        tv = b.first_in("Add City", "TableView")
        fr = _frame(tv.get("frame") or tv.get("screen_frame")) if tv else None
        return fr[3] if fr else 0
    t.ok(flows.open_add_city(b), "re-open Add City panel")
    full_h = picker_h()
    flows.type_in_search(b, "zzzqqqxxnotacity")
    add = b.button("Add")
    t.ok(add and not add["enabled"], "Add disabled when search has no matches")
    t.ok(picker_h() < full_h, "no-match search collapses the results list")
    b.type_text("\x08" * 20)  # clear back to empty
    time.sleep(0.5)
    t.ok(picker_h() >= full_h, "empty search restores the full city list")
    t.ok(flows.cancel_panel(b, "Add City"), "Esc cancels the panel")
    t.ok("Reykjavik" not in cities(), "cancel added no city")

    # persistence to the sandbox under the right key
    flows.add_city(b, "Reykjavik")
    time.sleep(0.3)
    raw = cities()
    t.ok("Reykjavik" in raw, "added city persisted to the sandbox")
    t.ok(DEFAULTS_KEY_CITIES in raw, "persisted under the WorldClockEntries key")

    t.ok(s.app.alive(), "app alive after world-clock exercises")


if __name__ == "__main__":
    clock_run("clock_worldclock", body)
