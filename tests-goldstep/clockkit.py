# SPDX-License-Identifier: BSD-2-Clause
# Copyright (c) 2026 Michael Hupp
"""Clock-specific helper layer over the reusable `goldstep` harness.

This is the pattern goldstep is meant to be used in: keep the generic plumbing
(sandbox, session, UIBridge/XTEST bridge, Xephyr, screenshots, TAP) in goldstep,
and put the *app's* vocabulary here — how to locate Clock, seed its defaults,
switch tabs, and the few app-specific finders the tests speak in. The tests
import from `clockkit`, never from `goldstep` directly, so they read in Clock
terms.

Tree-only: state is read from the live UIBridge tree (find_widgets / menus /
visible field values); `invoke_selector` is never used.
"""

import os
import re
import sys
import time

# Locate goldstep: prefer $PYTHONPATH / installed, else the sibling build tree.
_GOLDSTEP = os.environ.get("GOLDSTEP_DIR") or os.path.expanduser("~/build/goldstep")
if os.path.isdir(_GOLDSTEP) and _GOLDSTEP not in sys.path:
    sys.path.insert(0, _GOLDSTEP)

import goldstep                                   # noqa: E402
from goldstep import Test, MCPError              # noqa: E402,F401  (re-exported for tests)

# --- Clock specifics ---------------------------------------------------------
HERE = os.path.dirname(os.path.abspath(__file__))


def _find_clock_app():
    """Clock.app, relative to this suite; honours $CLOCK_APP."""
    env = os.environ.get("CLOCK_APP")
    if env:
        return env
    for c in (os.path.join(HERE, "..", "Clock", "Clock.app"),
              os.path.join(HERE, "..", "Clock.app")):
        if os.path.isdir(c):
            return os.path.normpath(c)
    return os.path.normpath(os.path.join(HERE, "..", "Clock", "Clock.app"))


CLOCK_APP = _find_clock_app()
CLOCK_BIN = os.path.join(CLOCK_APP, "Clock")

# Clock persists under its bundle id; mirror the in-app constants.
CLOCK_DOMAIN = "org.gershwin.Clock"
DEFAULTS_KEY_ALARMS = "Alarms"
DEFAULTS_KEY_CITIES = "WorldClockEntries"

TABS = ("World Clock", "Alarms", "Stopwatch", "Timer")


def _frame(s):
    """'{x = 12; y = 34; width = 56; height = 78}' -> (12.0, 34.0, 56.0, 78.0)."""
    nums = [float(n) for n in re.findall(r"[-\d.]+", s or "")]
    return tuple(nums[:4]) if len(nums) >= 4 else None


# --- Clock-flavoured bridge --------------------------------------------------
class ClockBridge(goldstep.Bridge):
    """goldstep.Bridge + Clock's UI vocabulary (tabs, named buttons, modal-scoped
    finders). All tree-only."""

    # ---- finders ----
    def first(self, cls=None, text=None, tag=None, visible_only=True):
        hits = self.find(cls=cls, text=text, tag=tag, visible_only=visible_only)
        return hits[0] if hits else None

    def button(self, title, visible_only=True):
        """First visible NSButton with this EXACT title (match in Python — the
        server-side `text` filter is a regex, and titles like '+' are special)."""
        for w in self.find(cls="NSButton", visible_only=visible_only):
            if w.get("title") == title:
                return w
        return None

    def window_object(self, title):
        for w in self.get_root().get("windows", []):
            if not w.get("hidden") and w.get("title") == title:
                return w.get("object_id")
        return None

    @staticmethod
    def _walk(node, cls, out):
        if isinstance(node, dict):
            if node.get("object_id") and (cls is None or cls in (node.get("class") or "")):
                out.append(node)
            for key in ("subviews", "windows"):
                for child in node.get(key, []) or []:
                    ClockBridge._walk(child, cls, out)
            cv = node.get("contentView")
            if isinstance(cv, dict):
                ClockBridge._walk(cv, cls, out)

    def find_in(self, window_title, cls):
        """Widgets of class `cls` within ONE window's subtree — to target a modal's
        fields/table rather than the main window's same-class widgets."""
        obj = self.window_object(window_title)
        if not obj:
            return []
        out = []
        self._walk(self.c.call_json("get_full_tree", {"object_id": obj}), cls, out)
        return out

    def first_in(self, window_title, cls):
        hits = self.find_in(window_title, cls)
        return hits[0] if hits else None

    # ---- windows ----
    def window_present(self, title):
        return title in self.window_titles()

    def wait_window(self, title, timeout=8):
        deadline = time.time() + timeout
        while time.time() < deadline:
            if self.window_present(title):
                return True
            time.sleep(0.25)
        return False

    def wait_gone(self, title, timeout=8):
        deadline = time.time() + timeout
        while time.time() < deadline:
            if not self.window_present(title):
                return True
            time.sleep(0.25)
        return False

    # ---- tabs (English menu/button labels; functional tests run in en) ----
    def active_tab(self):
        """Which of the four tabs is selected, inferred from the section menus
        (each enables only on its own tab) and tab-unique buttons."""
        if self.menu_enabled("Stopwatch", "Start  (Space)"):
            return "Stopwatch"
        if self.menu_enabled("Alarms", "Add Alarm…"):
            return "Alarms"
        titles = [w.get("title") for w in self.find(cls="NSButton", visible_only=True)]
        if "Stop" in titles:            # Timer has Start/Stop/Reset; Stopwatch doesn't
            return "Timer"
        return "World Clock"

    # px from the tab view's left edge for the en layout; switch_tab sweeps if it misses.
    _TAB_OFFSETS = {"World Clock": 110, "Alarms": 243, "Stopwatch": 309, "Timer": 369}

    def switch_tab(self, name):
        if self.active_tab() == name:
            return True
        tv = _frame(self.first(cls="NSTabView", visible_only=False).get("screen_frame"))
        _, h = self.screen_size()
        y = int(h - (tv[1] + tv[3]) + 12)        # into the tab row (X11 top sense)
        guess = self._TAB_OFFSETS.get(name)
        if guess is not None:
            self.mouse_move(int(tv[0] + guess), y); self.click(); time.sleep(0.25)
            if self.active_tab() == name:
                return True
        x = int(tv[0]) + 12
        while x < int(tv[0] + tv[2]):
            self.mouse_move(x, y); self.click(); time.sleep(0.2)
            if self.active_tab() == name:
                return True
            x += 14
        return self.active_tab() == name

    # ---- readiness ----
    def wait_content(self, timeout=15):
        """Clock flips its window visible a beat before its views register; poll
        until buttons exist, then raise the window so XTEST lands on it."""
        deadline = time.time() + timeout
        while time.time() < deadline:
            if self.find(cls="NSButton", visible_only=True):
                xid = self.main_window_xid()
                if xid:
                    self.activate(xid)
                return True
            time.sleep(0.25)
        return False

    def _to_x11(self, frame):
        """Center of a gnustep frame tuple (x,y,w,h) in X11 coords (Y flipped)."""
        _, h = self.screen_size()
        return int(frame[0] + frame[2] / 2.0), int(h - (frame[1] + frame[3] / 2.0))

    def activate_for(self, frame):
        """Raise our app's innermost X11 window containing the frame's center, so
        XTEST input isn't swallowed by an occluding window (a modal over the main
        one). Returns the chosen X11 window dict, or None."""
        cx, cy = self._to_x11(frame)
        best = None
        for xw in self.x11_windows():
            if not self.nested and self.pid is not None and xw.get("pid") != self.pid:
                continue
            w, h = xw.get("width", 0), xw.get("height", 0)
            if w <= 2 or h <= 2:
                continue
            if xw["x"] <= cx <= xw["x"] + w and xw["y"] <= cy <= xw["y"] + h:
                if best is None or w * h < best["width"] * best["height"]:
                    best = xw
        if best:
            self.activate(best["id"])
            time.sleep(0.2)
        return best

    def tap(self, widget, activate=False):
        """Click a widget returned by find()/find_in() (its screen_frame is a str).
        With activate=True, raise its window first (for modals/pop-ups)."""
        if activate:
            self.activate_for(_frame(widget.get("screen_frame")))
        return self.click_find_widget(widget)

    def click_point_in(self, frame, dx, dy_from_top, button=1, activate=False):
        """Click at (dx from left, dy_from_top from the TOP edge) inside a parsed
        gnustep frame tuple (x,y,w,h) — for table rows / time fields that aren't
        their own addressable widgets."""
        if activate:
            self.activate_for(frame)
        _, h = self.screen_size()
        x = int(frame[0] + dx)
        y = int(h - (frame[1] + frame[3]) + dy_from_top)
        self.mouse_move(x, y)
        return self.click(button)

    def wait_text(self, text, timeout=10):
        """Block until `text` appears anywhere in the tree (for modal alerts)."""
        return self.c.call_json("wait_for_text", {"text": text, "timeout": timeout},
                                timeout=timeout + 5)


# --- session / run wrappers --------------------------------------------------
def _languages_defaults(languages):
    return {"NSLanguages": list(languages)} if languages else None


def _seed_prepare(seed):
    if not seed:
        return None
    def prep(sandbox):
        for domain, data in seed.items():
            sandbox.write_plist_file(domain, data)
    return prep


def _session_kw(languages, seed, ready_timeout):
    return dict(bridge_cls=ClockBridge, ready_timeout=ready_timeout,
                extra_defaults=_languages_defaults(languages),
                prepare=_seed_prepare(seed))


def clock_session(*, languages=None, seed=None, ready_timeout=25, display=None, keep=False):
    """A configured (not yet entered) goldstep.Session for Clock — for tests that
    drive the lifecycle themselves (i18n loops several languages; persistence
    calls s.restart())."""
    return goldstep.Session(CLOCK_BIN, name="Clock", display=display, keep=keep,
                            **_session_kw(languages, seed, ready_timeout))


def clock_run(name, body, *, languages=None, seed=None, ready_timeout=25):
    """Run body(t, s) as a TAP test against a fresh sandboxed Clock; waits for the
    UI to realize before handing over."""
    def wrapped(t, s):
        s.bridge.wait_content()
        body(t, s)
    goldstep.run(name, CLOCK_BIN, wrapped, app_name="Clock",
                 **_session_kw(languages, seed, ready_timeout))


def clock_run_xephyr(name, body, *, size=(1100, 720), languages=None, seed=None,
                     ready_timeout=25):
    """Like clock_run() but inside a private Xephyr (Clock frontmost) — for the
    visual/golden tests. body(t, s, xeph)."""
    def wrapped(t, s, xeph):
        s.bridge.wait_content()
        body(t, s, xeph)
    goldstep.run_xephyr(name, CLOCK_BIN, wrapped, size=size, app_name="Clock",
                        **_session_kw(languages, seed, ready_timeout))
