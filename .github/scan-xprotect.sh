#!/bin/bash
# Scans every Mach-O in an app bundle against Apple's current XProtect rules.
# Usage: scan-xprotect.sh path/to/App.app
set -eo pipefail

APP="$1"
sudo xprotect update || echo "::warning::Could not update XProtect; using installed rules."
xprotect version || true
brew list yara >/dev/null 2>&1 || brew install yara

RULES=/var/protected/xprotect/XProtect.bundle/Contents/Resources/XProtect.yara
if ! sudo test -f "$RULES"; then
  RULES=/Library/Apple/System/Library/CoreServices/XProtect.bundle/Contents/Resources/XProtect.yara
fi
sudo cat "$RULES" > "$RUNNER_TEMP/XProtect.yara"
echo "Rules: $RULES ($(grep -cE '^(private )?rule ' "$RUNNER_TEMP/XProtect.yara") rules)"

find "$APP" -type f -print0 | while IFS= read -r -d '' FILE; do
  if file -b "$FILE" | grep -q 'Mach-O'; then
    echo "Scanning ${FILE#"$APP"/} $(shasum -a 256 "$FILE" | cut -d' ' -f1)"
    yara -w "$RUNNER_TEMP/XProtect.yara" "$FILE" | tee -a "$RUNNER_TEMP/matches.txt"
  fi
done

if [ -s "$RUNNER_TEMP/matches.txt" ]; then
  echo "::error::XProtect rules matched this build."
  exit 1
fi
echo "No XProtect rule matched."
