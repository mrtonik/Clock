#!/usr/bin/env python3
# SPDX-License-Identifier: BSD-2-Clause
# Copyright (c) 2026 Michael Hupp
"""Persistence: alarms and cities survive a restart (goldstep Session.restart()
relaunches in the SAME sandbox), and malformed/oversized stored defaults are
loaded gracefully (no crash)."""

import time
import traceback

import clockflows as flows
from clockkit import (CLOCK_DOMAIN, DEFAULTS_KEY_ALARMS, DEFAULTS_KEY_CITIES,
                      Test, clock_session)


def round_trip(t):
    with clock_session() as s:
        b = s.bridge
        b.wait_content()
        # add a city and an alarm
        flows.add_city(b, "Reykjavik")
        b.switch_tab("Alarms")
        flows.add_alarm(b, "Standup")
        t.ok("Reykjavik" in (s.sandbox.read_default(CLOCK_DOMAIN, DEFAULTS_KEY_CITIES) or ""),
             "city written before restart")
        t.ok("Standup" in (s.sandbox.read_default(CLOCK_DOMAIN, DEFAULTS_KEY_ALARMS) or ""),
             "alarm written before restart")

        # relaunch in the same sandbox
        s.restart()
        b = s.bridge
        b.wait_content()
        t.ok(b.window_present("Clock"), "app relaunched in the same sandbox")

        # the alarm is loaded: selecting the row enables Edit
        b.switch_tab("Alarms")
        flows.select_table_row(b, dy_from_top=15, dx=100)
        t.ok(flows.wait_enabled(b, "Edit…"), "alarm reloaded after restart (row selectable)")

        # the city is loaded: a second row exists (home city + Reykjavik), so
        # selecting row 1 enables '−'. (Cell text isn't serialized; the WC tick
        # clears the selection, so retry.)
        b.switch_tab("World Clock")
        time.sleep(0.5)
        reloaded = False
        for _ in range(5):
            flows.select_table_row(b, dy_from_top=70)
            if flows.wait_enabled(b, "−", timeout=1.0):
                reloaded = True
                break
        t.ok(reloaded, "a second city row exists after restart (city reloaded)")


def malformed_defaults(t):
    # Wrong types / junk for both keys: arrays of non-dicts, a huge string, a
    # scalar where a list is expected. The stores skip non-dict entries, so the
    # app must launch cleanly and behave as if empty.
    bad = (
        "{\n"
        '  "%s" = ( "not-a-dict", 12345, { bogus = 1; } );\n'
        '  "%s" = "totally-not-an-array-%s";\n'
        "}\n" % (DEFAULTS_KEY_ALARMS, DEFAULTS_KEY_CITIES, "X" * 5000)
    )
    with clock_session(seed={CLOCK_DOMAIN: bad}) as s:
        b = s.bridge
        b.wait_content()
        t.ok(b.window_present("Clock"), "app launches with malformed stored defaults")
        t.eq(b.active_tab(), "World Clock", "UI usable after malformed load")
        t.ok(flows.add_city(b, "Reykjavik"), "can add a city after a malformed load")
        t.ok(s.app.alive(), "app alive after malformed-defaults load")


def main():
    t = Test("clock_persistence")
    try:
        round_trip(t)
        malformed_defaults(t)
    except SystemExit:
        raise
    except Exception:
        t.fail("persistence", traceback.format_exc())
    t.done()


if __name__ == "__main__":
    main()
