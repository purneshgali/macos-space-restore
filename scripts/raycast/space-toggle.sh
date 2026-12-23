#!/bin/zsh -f
# @raycast.schemaVersion 1
# @raycast.title Pause or Resume Space Restore
# @raycast.mode compact
# @raycast.packageName Space Restore
# @raycast.icon ⏯️
# @raycast.description Toggle restoration for this session without changing login settings.

set -eu
domain="gui/$(id -u)"
label=local.spacerestore.community
data="$HOME/Library/Application Support/macOS Space Restore"
session="$data/$label.plist"
if launchctl print "$domain/$label" >/dev/null 2>&1; then
  launchctl bootout "$domain/$label"
  echo "Space Restore paused for this session."
else
  [[ -f "$session" && -O "$session" && ! -L "$session" && -s "$data/layout.json" &&
     -x "$HOME/Applications/Space Restore.app/Contents/MacOS/SpaceRestore" ]] || {
    echo "Finish Space Restore setup first."
    exit 1
  }
  launchctl bootstrap "$domain" "$session"
  echo "Space Restore resumed. Visit each desktop to finish resizing."
fi
