<!-- SPDX-License-Identifier: BSD-2-Clause -->
# Clock — goldstep test suite (worked example)

A complete UI test suite for the **Clock** app, written on the standalone
[**goldstep**](https://github.com/mrtonik/goldstep) harness. It doubles as
goldstep's worked example: how to point goldstep at a real GNUstep / Gershwin
app, drive it tree-only, verify persisted state, handle modals, and add
golden-image coverage.

It mirrors (and exceeds) the legacy bespoke suite in `../uibridge/`, built on
goldstep instead of a hand-rolled harness. The two run side by side; this one is
the goldstep version.

## What it covers — 12 files / 201 checks, 0 failures

`smoke` · `worldclock` · `alarms` · `alarmring` (waits for a real next-minute
fire) · `stopwatch` · `timer` · `menus` · `i18n` (EN/DE/FR/ES) · `persistence`
(restart + malformed defaults) · `quitguard` (modal) · `misuse` (hostile input) ·
`visual` (per-window golden diffs of each tab + the Add City panel, captured in a
private Xephyr with the live clock face / readouts masked).

## Layout

| File | Role |
|---|---|
| `clockkit.py` | Clock's vocabulary on goldstep — locate Clock, seed its defaults + `NSLanguages`, switch tabs, app-specific finders. The app layer the pattern recommends. |
| `clockflows.py` | Reusable interaction flows (add city/alarm, set the timer fields, …). |
| `test_*.py` | One file per area; each emits TAP and sandboxes its own Clock. |
| `goldens/clock/*.png` | Committed visual baselines. |

## Requirements

- A Gershwin / GNUstep desktop on **X11** with the **Eau** theme (it vends the
  UIBridge service Clock attaches through).
- A patched **`UIBridgeServer`** on `$UIBRIDGE_SERVER` (XTEST input + the
  `x11_chord` / `x11_activate_window` tools).
- **goldstep** importable — `run.sh` puts `$GOLDSTEP_DIR` (default
  `~/build/goldstep`) on `PYTHONPATH`.
- `xdotool`, ImageMagick, `Xephyr`, Python 3.

## Run

```sh
./run.sh                                       # build Clock, run all test_*.py
./run.sh test_smoke.py                         # one file (still builds first)
SKIP_BUILD=1 ./run.sh                          # skip the build
UIBRIDGE_SERVER=/path/to/UIBridgeServer ./run.sh
SPEC_UPDATE_GOLDENS=1 ./run.sh test_visual.py  # (re)write golden baselines
```

Each test runs Clock under a throwaway GNUstep defaults sandbox — your real
alarms/cities are never touched. Output is TAP; the runner exits non-zero if any
file fails.

## goldstep features it exercises

- sandboxed launch + UIBridge attach; **tree-only** assertions (never
  `invoke_selector`)
- XTEST mouse/keyboard; **modal handling** — `quitguard` fires the blocking Quit
  from a *second* goldstep client on a thread while the first dismisses the alert
- **defaults seeding + readback** (`Sandbox.write_plist_file` / `read_default`),
  `Session.prepare` (seed before launch) and `Session.restart` (persistence across
  a relaunch in the same sandbox)
- `NSLanguages` via the sandbox `extra_defaults` (i18n across four locales)
- a private **Xephyr** (Clock frontmost) + per-window **golden diffs with
  animation masking** for the live clock
