#!/usr/bin/env python3
# SPDX-License-Identifier: BSD-2-Clause
# Copyright (c) 2026 Michael Hupp
"""Cross-cutting misuse / hostile input: format-strings, regex metacharacters,
quotes, whitespace and very long text in the search and label fields; rapid modal
open/cancel; and unicode/emoji/format-string labels injected via stored defaults.
The bar for every case is the same: the app must not crash or misbehave."""

import traceback

import clockflows as flows
from clockkit import CLOCK_DOMAIN, DEFAULTS_KEY_ALARMS, Test, clock_session

NASTY_SEARCHES = [
    "%s%n%x%p%d",          # format-string specifiers
    ".*+?[()]{}|^$\\",     # regex metacharacters
    "'; DROP TABLE --",    # sql-ish injection
    '"></><script>',       # markup
    "      ",              # whitespace only
    "Z" * 200,             # very long
]


def field_misuse(t):
    with clock_session() as s:
        b = s.bridge
        b.wait_content()
        # City search: hostile queries must not crash the picker
        for q in NASTY_SEARCHES:
            t.ok(flows.open_add_city(b), "open Add City (%r)" % q[:10])
            flows.type_in_search(b, q)
            add = b.button("Add")
            t.ok(add is not None and not add["enabled"], "no spurious match for %r" % q[:10])
            t.ok(flows.cancel_panel(b, "Add City"), "panel cancels after %r" % q[:10])
            t.ok(s.app.alive(), "alive after search %r" % q[:10])

        # Alarm label: format-string + quotes + backslash, persisted literally
        b.switch_tab("Alarms")
        nasty = '%n%s%x DROP "quote" back\\slash <amp&>'
        t.ok(flows.add_alarm(b, nasty), "alarm with a format-string/quoted label saves")
        saved = s.sandbox.read_default(CLOCK_DOMAIN, DEFAULTS_KEY_ALARMS) or ""
        t.ok("DROP" in saved, "hostile label stored literally (no format-string crash)")
        t.ok(s.app.alive(), "alive after hostile alarm label")


def modal_spam(t):
    with clock_session() as s:
        b = s.bridge
        b.wait_content()
        for _ in range(8):
            b.tap(b.button("+"))
            b.wait_window("Add City", 4)
            flows.cancel_panel(b, "Add City")
        t.ok(s.app.alive(), "alive after rapid Add City open/cancel x8")
        t.ok(not b.window_present("Add City"), "no modal left open after spam")


def seeded_unicode(t):
    # Emoji/CJK/format-string can't be typed via XTEST, so inject them through the
    # stored alarm and confirm the app loads and renders them without crashing.
    label = '🕐 日本語 %n%s café ™ \\u202e'
    seed = (
        "{\n  \"%s\" = (\n"
        "    { enabled = 1; hour = 8; minute = 30; label = \"%s\"; "
        "soundName = Glass; repeatMask = 31; }\n"
        "  );\n}\n" % (DEFAULTS_KEY_ALARMS, label)
    )
    with clock_session(seed={CLOCK_DOMAIN: seed}) as s:
        b = s.bridge
        b.wait_content()
        t.ok(b.window_present("Clock"), "launches with an emoji/CJK/format-string alarm label")
        b.switch_tab("Alarms")
        flows.select_table_row(b, dy_from_top=15, dx=100)
        t.ok(flows.wait_enabled(b, "Edit…"), "seeded unicode alarm loaded (row selectable)")
        t.ok(s.app.alive(), "alive rendering the hostile unicode label")


def main():
    t = Test("clock_misuse")
    for fn in (field_misuse, modal_spam, seeded_unicode):
        try:
            fn(t)
        except SystemExit:
            raise
        except Exception:
            t.fail(fn.__name__, traceback.format_exc())
    t.done()


if __name__ == "__main__":
    main()
