#!/bin/zsh -f
# @raycast.schemaVersion 1
# @raycast.title Space Restore — List Pinned Windows
# @raycast.mode fullOutput
# @raycast.packageName Space Restore
# @raycast.icon 📌
# @raycast.description Show saved Chrome and Brave pins and their desktop numbers.

set -eu
exe="$HOME/Applications/Space Restore.app/Contents/MacOS/SpaceRestore"
[[ -x "$exe" ]] || { echo "Install Space Restore first."; exit 1; }
exec "$exe" --pins 2>&1
