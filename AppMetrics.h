// SPDX-License-Identifier: GPL-2.0-or-later
// Copyright (C) 2026 Michael Hupp

#import <AppKit/AppKit.h>

// Eau appearance metrics, applied app-wide.
//
// These mirror the Eau theme's HIG spec, which lives in the theme *source* at
// /Developer/Library/Sources/gershwin-eau-theme/AppearanceMetrics.h. That header
// is NOT installed (the Eau.theme bundle ships only the compiled binary), and its
// values are private `static const`s the runtime never applies to custom views —
// so we copy the subset we use here and reference it ourselves. Keep this file as
// the single source of truth: don't hard-code layout numbers in the views.
//
// Values copied verbatim from the Eau spec (referenced line numbers for tracing):
//   margins 46-49, spacing scale 139-147, buttons 38-44, inputs 52-65, window 16.

#ifndef CLOCK_APP_METRICS_H
#define CLOCK_APP_METRICS_H

// Margin between content and the window/pane edge: 14 top, 24 sides, 20 bottom.
// Top is 14 per gershwin-hig-eau.md (the Eau theme spec itself says 15; we accept
// a 1px divergence to match the canonical doc).
#define APPM_MARGIN_TOP     14.0
#define APPM_MARGIN_SIDE    24.0
#define APPM_MARGIN_BOTTOM  20.0

// Spacing scale — all inter-control spacing must be one of these (multiples of 4).
#define APPM_SPACE_8        8.0    // a control and its label/icon
#define APPM_SPACE_12       12.0   // between push/pop-up buttons, fields; tab pane ↔ window top
#define APPM_SPACE_16       16.0   // between primary control groups
#define APPM_SPACE_20       20.0   // among control groups without a box

// Buttons: normal 20 high, small/icon 17, never narrower than 69; 12 between push
// buttons horizontally.
#define APPM_BUTTON_H       20.0
#define APPM_BUTTON_SMALL_H 17.0
#define APPM_BUTTON_MIN_W   69.0
#define APPM_BUTTON_HGAP    12.0

// Inputs / toggles.
#define APPM_TEXTFIELD_H    22.0   // text input field height
#define APPM_CHECKBOX_LINE  20.0   // checkbox / radio label baseline-to-baseline

// Window.
#define APPM_WIN_MIN_W      500.0

// Section view design canvas — the nominal size each tab's content view is built
// at before it autoresizes to fill the tab area; a layout origin, not a limit.
#define APPM_SECTION_W      500.0
#define APPM_SECTION_H      380.0

// Font sizes (points). The fonts below are built from these so no view hardcodes a
// size. Body 13 and Small 11 are the Eau roles used here.
#define APPM_SIZE_BODY      13.0
#define APPM_SIZE_SMALL     11.0

// Oversized display/readout sizes — larger than any HIG tier, so not "roles", but
// centralised here so the readouts hardcode nothing. The Stopwatch/Timer pass the
// *size* to their monospaced-font helper; the others use the bold system face.
#define APPM_SIZE_DISPLAY_HUGE 38.0  // Stopwatch elapsed readout
#define APPM_SIZE_DISPLAY      28.0  // World Clock digital time
#define APPM_SIZE_DISPLAY_MED  26.0  // Timer H:M:S spinners
#define APPM_SIZE_TIME         24.0  // Alarm time picker
#define APPM_SIZE_LIST_TIME    18.0  // Alarm-list row time (emphasized)

// Fonts — the theme owns the typeface; we only pick the metric size/weight.
//   Body 13 (message text, list/table default), Small 11 (informative text, list
//   headers, captions).
#define APPM_FONT_BODY       ([NSFont systemFontOfSize:APPM_SIZE_BODY])
#define APPM_FONT_BODY_BOLD  ([NSFont boldSystemFontOfSize:APPM_SIZE_BODY])
#define APPM_FONT_SMALL      ([NSFont systemFontOfSize:APPM_SIZE_SMALL])
#define APPM_FONT_DISPLAY    ([NSFont boldSystemFontOfSize:APPM_SIZE_DISPLAY])
#define APPM_FONT_TIME       ([NSFont boldSystemFontOfSize:APPM_SIZE_TIME])
#define APPM_FONT_LIST_TIME  ([NSFont boldSystemFontOfSize:APPM_SIZE_LIST_TIME])

#endif  // CLOCK_APP_METRICS_H
