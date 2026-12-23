#!/bin/zsh -f
# @raycast.schemaVersion 1
# @raycast.title Space Restore — Unpin Browser Window
# @raycast.mode compact
# @raycast.packageName Space Restore
# @raycast.icon 📌
# @raycast.description Remove the focused browser window’s pin and generated name.

set -eu
exe="$HOME/Applications/Space Restore.app/Contents/MacOS/SpaceRestore"
[[ -x "$exe" ]] || { echo "Install Space Restore first."; exit 1; }
# Let Raycast return focus to the browser before checking the window.
sleep 0.3
exec "$exe" --unpin 2>&1
