#!/usr/bin/env python3
# SPDX-License-Identifier: BSD-2-Clause
# Copyright (c) 2026 Michael Hupp
"""i18n: Clock launches and renders under each shipped language without crashing,
keeping its structure (window, seven menus, controls, ticking readout). Assertions
are on structure/state, not on specific localized strings — except a sanity check
that non-English actually localizes the menu titles. Languages are selected via
the sandbox's NSLanguages (goldstep extra_defaults)."""

import traceback

from clockkit import Test, clock_session

# Clock ships English, German, French, Spanish (English.lproj etc.).
LANGS = ["English", "German", "French", "Spanish"]
EN_TOPS = {"Clock", "Edit", "World Clock", "Alarms", "Stopwatch", "Timer", "Window"}


def has_ticking_readout(b):
    for w in b.find(cls="NSTextField", visible_only=True):
        if any(ch.isdigit() for ch in (w.get("stringValue") or "")):
            return True
    return False


def check_lang(t, lang):
    with clock_session(languages=[lang]) as s:
        b = s.bridge
        b.wait_content()
        t.ok(b.window_present("Clock"), "%s: main window 'Clock' present" % lang)
        tops = set(b.menu_tree().keys())
        t.eq(len(tops), 7, "%s: seven top-level menus" % lang)
        t.ok(b.button("+") is not None, "%s: World Clock '+' control present" % lang)
        t.ok(has_ticking_readout(b), "%s: digital readout rendered" % lang)
        if lang == "English":
            t.eq(tops, EN_TOPS, "English: menu titles as expected")
        else:
            t.ne(tops, EN_TOPS, "%s: menu titles are localized" % lang)
        t.ok(s.app.alive(), "%s: app alive" % lang)


def main():
    t = Test("clock_i18n")
    for lang in LANGS:
        try:
            check_lang(t, lang)
        except SystemExit:
            raise
        except Exception:
            t.fail("%s: session" % lang, traceback.format_exc())
    t.done()


if __name__ == "__main__":
    main()
