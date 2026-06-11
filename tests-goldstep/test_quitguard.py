#!/usr/bin/env python3
# SPDX-License-Identifier: BSD-2-Clause
# Copyright (c) 2026 Michael Hupp
"""Quit guard: -applicationShouldTerminate warns when a stopwatch/timer is running,
and terminates silently when idle.

Quit runs a modal NSAlert, which blocks the invoking call, so Quit is fired from a
SECOND goldstep client on a background thread while the primary client detects and
dismisses the alert."""

import threading
import time

import clockflows as flows
from clockkit import clock_run
from goldstep import MCPClient, MCPError

QUIT_MSG = "Clock is still keeping time"


def fire_quit(server, pid, menu_id):
    """Invoke the Quit item from a fresh client (blocks while the alert is modal)."""
    def worker():
        c = MCPClient([server]).start()
        try:
            c.call_json("attach_app", {"pid": pid})
            c.call_json("invoke_menu_item", {"object_id": menu_id}, timeout=60)
        except MCPError:
            pass  # the app may terminate mid-call (idle quit)
        finally:
            c.close()
    th = threading.Thread(target=worker, daemon=True)
    th.start()
    return th


def body(t, s):
    b = s.bridge
    server = s.config.uibridge_server
    quit_id = b.menu_item_id("Clock", "Quit")
    t.ok(quit_id, "found the Quit menu item")

    # with the stopwatch running, quitting must warn
    b.switch_tab("Stopwatch")
    flows.click_button(b, "Start")
    t.ok(b.button("Stop"), "stopwatch running (app is 'active')")

    fire_quit(server, s.app.pid, quit_id)
    t.ok(b.wait_text(QUIT_MSG, timeout=8), "quit warning alert appears while running")
    cancel = None
    for _ in range(10):
        cancel = b.button("Cancel")
        if cancel:
            break
        time.sleep(0.3)
    t.ok(cancel, "alert has a Cancel button")
    b.tap(cancel, activate=True)
    time.sleep(1.0)
    t.ok(s.app.alive(), "Cancel keeps the app running")
    # ordered-out windows linger in the tree, so check the Cancel button is no
    # longer a *visible* widget rather than scanning window text.
    dismissed = False
    for _ in range(6):
        if b.button("Cancel") is None:
            dismissed = True
            break
        time.sleep(0.3)
    t.ok(dismissed, "alert dismissed (no visible Cancel button)")

    # make it idle, then quitting terminates with no warning
    flows.click_button(b, "Stop")
    flows.click_button(b, "Reset")
    time.sleep(0.3)
    t.ok(not b.button("Stop"), "stopwatch stopped/idle")

    fire_quit(server, s.app.pid, quit_id)
    gone = False
    for _ in range(15):
        if not s.app.alive():
            gone = True
            break
        time.sleep(0.3)
    t.ok(gone, "idle quit terminates the app with no warning")


if __name__ == "__main__":
    clock_run("clock_quitguard", body)
