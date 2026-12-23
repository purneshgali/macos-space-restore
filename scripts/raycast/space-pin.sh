#!/bin/zsh -f
# @raycast.schemaVersion 1
# @raycast.title Space Restore — Pin Browser Window
# @raycast.mode compact
# @raycast.packageName Space Restore
# @raycast.icon 📌
# @raycast.description Pin the focused Chrome or Brave window to this desktop.

set -eu
exe="$HOME/Applications/Space Restore.app/Contents/MacOS/SpaceRestore"
[[ -x "$exe" ]] || { echo "Install Space Restore first."; exit 1; }
# Let Raycast return focus to the browser before checking the window.
sleep 0.3
exec "$exe" --pin 2>&1
