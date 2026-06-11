#!/bin/sh
# SPDX-License-Identifier: BSD-2-Clause
# Copyright (c) 2026 Michael Hupp
#
# Build Clock, then run the goldstep-driven UI tests. Each test_*.py is an
# independent TAP stream that launches its own sandboxed Clock (never touching
# the real alarms/cities). Exits nonzero if any file fails.
#
#   ./run.sh                       # build Clock, run all test_*.py
#   ./run.sh test_smoke.py         # run one file (still builds first)
#   SKIP_BUILD=1 ./run.sh          # skip the build step
#   SPEC_UPDATE_GOLDENS=1 ./run.sh # (re)write golden baselines
set -u
HERE=$(cd "$(dirname "$0")" && pwd)
CLOCK_SRC=$(cd "$HERE/.." && pwd)   # the Clock app source = this suite's parent (repo root)
cd "$HERE"

if [ -z "${PYTHON:-}" ]; then
  for c in python3.11 python3 python; do
    command -v "$c" >/dev/null 2>&1 && { PYTHON=$c; break; }
  done
fi
[ -n "${PYTHON:-}" ] || { echo "Bail out! no python"; exit 2; }

: "${UIBRIDGE_SERVER:=$HOME/Library/Tools/UIBridgeServer}"; export UIBRIDGE_SERVER
[ -x "$UIBRIDGE_SERVER" ] || { echo "Bail out! UIBRIDGE_SERVER not executable: $UIBRIDGE_SERVER"; exit 2; }
[ -n "${DISPLAY:-}" ] || { echo "Bail out! no DISPLAY"; exit 2; }

# The reusable harness lives in the standalone goldstep package.
: "${GOLDSTEP_DIR:=$HOME/build/goldstep}"; export GOLDSTEP_DIR
case ":${PYTHONPATH:-}:" in *":$GOLDSTEP_DIR:"*) ;; *) PYTHONPATH="$GOLDSTEP_DIR${PYTHONPATH:+:$PYTHONPATH}";; esac
export PYTHONPATH
export GOLDSTEP_GOLDENS="$HERE/goldens" GOLDSTEP_ARTIFACTS="$HERE/artifacts"

if [ -z "${GNUSTEP_MAKEFILES:-}" ] && [ -r /System/Library/Makefiles/GNUstep.sh ]; then
  . /System/Library/Makefiles/GNUstep.sh
fi

if [ -z "${SKIP_BUILD:-}" ]; then
  echo "=== building Clock ==="
  ( cd "$CLOCK_SRC" && gmake ) >/tmp/clock-goldstep-build.log 2>&1 || {
    echo "Bail out! Clock build failed (see /tmp/clock-goldstep-build.log)"; tail -8 /tmp/clock-goldstep-build.log; exit 2; }
fi

# Reap any sandboxed Clock that outlived a hard-killed test.
cleanup() { pkill -9 -f "goldstep-" 2>/dev/null; rm -rf /tmp/goldstep-* 2>/dev/null; }
trap cleanup EXIT INT TERM

if [ "$#" -gt 0 ]; then files="$*"; else files=$(ls test_*.py 2>/dev/null); fi
[ -n "$files" ] || { echo "no test files"; exit 0; }

rc=0; pass=0; fail=0
for f in $files; do
  echo "=== $f ==="
  if "$PYTHON" "$f"; then pass=$((pass + 1)); else fail=$((fail + 1)); rc=1; fi
done
echo "=== suite: $pass file(s) passed, $fail failed ==="
exit $rc
