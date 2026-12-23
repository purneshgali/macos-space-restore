#!/bin/zsh -f
# @raycast.schemaVersion 1
# @raycast.title Space Restore — Check Windows
# @raycast.mode fullOutput
# @raycast.packageName Space Restore
# @raycast.icon 🔎
# @raycast.description Compare open windows to the saved layout without moving them.

set -eu
exe="$HOME/Applications/Space Restore.app/Contents/MacOS/SpaceRestore"
[[ -x "$exe" ]] || { echo "Install Space Restore first."; exit 1; }
export SPACE_RESTORE_DETAILS=1
exec "$exe" --check
