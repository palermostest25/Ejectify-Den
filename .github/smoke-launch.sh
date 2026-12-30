#!/bin/bash
# Launches the built app and fails if it does not stay running.
# Usage: smoke-launch.sh path/to/App.app
set -eo pipefail

APP="$1"
codesign -dvv "$APP" 2>&1 | grep -E '^(CodeDirectory|Signature|TeamIdentifier)'

# Runners may have SIP off, which skips library validation, so launching alone would
# not catch this. Check for the exemption explicitly.
csrutil status || true
if ! codesign -d --entitlements - --xml "$APP" 2>/dev/null | grep -q 'disable-library-validation'; then
  echo "::error::Ad-hoc build lacks the library validation exemption and will not start on a normal Mac."
  exit 1
fi

"$APP/Contents/MacOS/Ejectify" > "$RUNNER_TEMP/launch.log" 2>&1 &
PID=$!
sleep 15

if ! kill -0 "$PID" 2>/dev/null; then
  cat "$RUNNER_TEMP/launch.log"
  echo "::error::Ejectify exited right after launch."
  exit 1
fi

echo "Ejectify is still running after 15 seconds."
kill "$PID"
