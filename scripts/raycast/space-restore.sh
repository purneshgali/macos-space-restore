#!/bin/zsh -f
# @raycast.schemaVersion 1
# @raycast.title Space Restore — Restore Windows
# @raycast.mode compact
# @raycast.packageName Space Restore
# @raycast.icon 🖥️
# @raycast.description Reapply the saved layout for the active display.

set -eu
job="gui/$(id -u)/local.spacerestore.community"
if ! launchctl print "$job" >/dev/null 2>&1; then
  echo "Space Restore is paused or not set up. Resume it first."
  exit 1
fi
launchctl kickstart -k "$job"
echo "Restore requested. Visit each desktop to finish resizing."
