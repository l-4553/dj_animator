#!/bin/sh
# Live FX check on the real audio hardware: plays a quiet 440 Hz tone, launches DJ Animator in self-test mode
# (it switches live FX on, holds every effect and records what it really outputs), prints PASS/FAIL.
# Needs build/DJ Animator.app (make app), an unlocked screen and the System Audio Recording permission.
cd "$(dirname "$0")/.."
if pgrep -q -f "DJ Animator.app/Contents/MacOS/DJAnimator"; then
    # A running DJ Animator with Live FX on mutes the test tone for every other tap.
    echo "Quit the running DJ Animator first."
    exit 1
fi
TMP=$(mktemp -d)
LOG="$TMP/fx.log"
python3 - "$TMP/tone.wav" <<'PY'
import math, struct, sys, wave
w = wave.open(sys.argv[1], "wb"); w.setnchannels(2); w.setsampwidth(2); w.setframerate(48000)
w.writeframes(b"".join(struct.pack("<hh", *(2 * [int(9000 * math.sin(2 * math.pi * 440 * i / 48000))])) for i in range(48000 * 60)))
w.close()
PY
afplay -v 0.15 "$TMP/tone.wav" &
PLAYER=$!
sleep 1
open -n --env DJANIMATOR_FX_SELFTEST="$LOG" "build/DJ Animator.app"
sleep 2
APP=$(pgrep -n -f "DJ Animator.app/Contents/MacOS/DJAnimator")
for _ in $(seq 1 60); do [ -f "$LOG" ] && break; sleep 1; done
kill "$PLAYER" 2>/dev/null
if [ ! -f "$LOG" ]; then
    [ -n "$APP" ] && kill "$APP" 2>/dev/null
    echo "No result after 60 s (screen locked? permission prompt waiting?)"
    exit 1
fi
cat "$LOG"
grep -q "ALL PASSED" "$LOG"
