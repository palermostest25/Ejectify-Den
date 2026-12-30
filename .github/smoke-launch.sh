#!/bin/bash
# Launches the built app and fails if it does not stay running.
# Usage: smoke-launch.sh path/to/App.app
set -eo pipefail

APP="$1"
codesign -dvv "$APP" 2>&1 | grep -E '^(CodeDirectory|Signature|TeamIdentifier)'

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
