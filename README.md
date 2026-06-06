<p align="center">
  <img src="screenshots/logo.png" alt="Clock icon" width="112">
</p>

# Clock

**A simple Clock for the Gershwin Desktop — world clock, alarms, stopwatch, and timer.**

<p align="center">
  <img src="screenshots/worldclock.png" alt="Clock — World Clock" width="540">
</p>

Clock is a small, native application for the **Gershwin** desktop: a world clock, alarms,
a stopwatch, and a countdown timer in a single tabbed window. It is fully localized
(English, German, French, Spanish) and built to the Gershwin Human Interface Guidelines.
Version 0.1.

## Features

- **World Clock** — analog + digital local time, plus a list of any IANA timezones/cities
  with DST-correct offsets and Today/Tomorrow/Yesterday indicators.
- **Alarms** — multiple alarms with repeat schedules (once, every day, weekdays, weekends,
  or custom days); they ring in-app with a chosen sound.
- **Stopwatch** — start/stop, laps, and a clearable list; driven by a monotonic clock, so it
  never drifts with the wall clock.
- **Timer** — an hours/minutes/seconds countdown with a selectable end-of-timer sound.
- **Localized** — English, German, French, and Spanish, including timezone city and country
  names; dates, times, and number formats follow the active locale.
- **Eau / HIG-aligned, fully programmatic UI** — no Gorm/XIB/NIB model files.

## Screenshots

<p align="center">
  <img src="screenshots/montage.png" alt="World Clock, Alarms, Stopwatch, and Timer tabs" width="880">
</p>

## A Gershwin app, not vanilla GNUstep

Clock is written for **Gershwin**, a GNUstep-based desktop environment, and is built around
its conventions rather than generic GNUstep:

- It targets the Gershwin desktop with **Eau** as the default theme — it renders as Eau, not
  the generic GNUstep look.
- Modern toolchain: built with `clang` against the `gnustep-2.2` runtime (**libobjc2**,
  non-fragile ABI v2) — not the legacy GCC/fragile-ABI path.
- **Fully programmatic UI** — no Gorm/XIB/NIB model files.
- Integrates with Gershwin's NSSound **plug-in domains** for audio (with capability detection
  and a graceful silent fallback) and uses `plistupdate` build metadata.

It also **conforms to the Gershwin HIG (Eau)**:

- A single source of layout truth (`AppMetrics.h`): Eau margins, the 8–24 spacing scale,
  capsule buttons, and a 500-px minimum window.
- Menu bar in HIG order — app menu (About / Hide / Quit) · Edit · the section menus · Window —
  with only the active section's menu enabled.
- Dialogs follow the rules: no separator rules; the default button is bottom-right with Cancel
  to its left; Esc cancels; an ellipsis (…) marks only items that open another dialog; buttons
  in a row share one bottom edge.
- The theme owns the fonts, and a firing alarm uses an application-modal alert rather than a
  floating panel.

It still *compiles* on a generic GNUstep with the `gnustep-2.2` runtime, but it is *designed
around* these Gershwin conventions.

## Requirements

- **Platforms:** Linux and FreeBSD.
- **Build / runtime:** GNUstep Make, `clang`, the `gnustep-2.2` runtime (libobjc2), and the
  GNUstep base/GUI libraries with the Eau theme — the Gershwin defaults.
- **Sound (optional).** Alarm and timer audio needs an NSSound *sink* and *source* on the
  GNUstep bundle search path. Gershwin's `/System` ships none, so install the stock GNUstep
  bundles — `AudioOutput.nssound` (output, via libao) and `Sndfile.nssound` (decoder, via
  libsndfile). Either symlink/copy them into `~/Library/Bundles` (per-user, **no root**) or
  into `/System/Library/Bundles` (root). Without them, Clock detects the absence, disables the
  sound controls, and alarms/timers notify *silently*.

## Build

Clock builds **in place** — there is no install step and no root required. Move the resulting
`Clock.app` wherever you like afterwards.

```sh
. /System/Library/Makefiles/GNUstep.sh
gmake
```

Use **`gmake`** (GNU make) — on FreeBSD, plain `make` is BSD make and cannot parse
GNUmakefiles. The build produces `Clock.app` in the project directory; it does not assume its
install location, so you can move it to `~/Applications` (or anywhere) and run it from there.

## Localization

Clock ships in English, German, French, and Spanish. **Help wanted:** native review of the
French and Spanish strings, and of the timezone city names — cities not yet covered fall back
to their IANA spelling (e.g. "Busingen" rather than "Büsingen").

## Notes & limitations

- Alarms and timers ring **only while Clock is open** — there is no background scheduler.
  Clock warns you on quit if a timer or stopwatch is running, or an alarm is armed.

## License

Clock is released under the **GNU General Public License, version 2 or later**.
See [LICENSE](LICENSE).
