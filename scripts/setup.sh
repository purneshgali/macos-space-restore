#!/bin/zsh -f
set -eu
setopt pipefail
umask 077
cd "${0:A:h:h}"
[[ $EUID != 0 ]] || { echo "Run as the logged-in user."; exit 1; }
app="$HOME/Applications/Space Restore.app"
exe="$app/Contents/MacOS/SpaceRestore"
data="$HOME/Library/Application Support/macOS Space Restore"
label=local.spacerestore.community
domain="gui/$(id -u)"
login="$HOME/Library/LaunchAgents/$label.plist"
session="$data/$label.plist"
case "${1:-}" in
  install)
    [[ ! -e "$app" && ! -L "$app" && ! -e "$login" && ! -L "$login" ]] || { echo "Existing installation found. Stopping."; exit 1; }
    /usr/bin/codesign --verify --strict ".build/Space Restore.app"
    mkdir -p "$HOME/Applications"
    /usr/bin/ditto ".build/Space Restore.app" "$app"
    /usr/bin/codesign --verify --strict "$app"
    ;;
  capture|check|preview) "$exe" "--$1" ;;
  authorize) /usr/bin/open -n "$app" --args --authorize ;;
  start)
    [[ -x "$exe" && -s "$data/layout.json" ]] || { echo "Install and capture first."; exit 1; }
    if launchctl print "$domain/$label" >/dev/null 2>&1; then echo "Already loaded. Stop first."; exit 1; fi
    tmp=$(mktemp "$data/agent.XXXXXXXX")
    trap 'rm -f "$tmp"' EXIT
    /usr/bin/plutil -create xml1 "$tmp"
    /usr/bin/plutil -insert Label -string "$label" "$tmp"
    /usr/bin/plutil -insert ProgramArguments -array "$tmp"
    /usr/bin/plutil -insert ProgramArguments.0 -string "$exe" "$tmp"
    /usr/bin/plutil -insert ProgramArguments.1 -string "--watch" "$tmp"
    /usr/bin/plutil -insert RunAtLoad -bool YES "$tmp"
    /usr/bin/plutil -insert LimitLoadToSessionType -string Aqua "$tmp"
    /usr/bin/plutil -lint "$tmp"
    mv "$tmp" "$session"
    launchctl bootstrap "$domain" "$session"
    ;;
  status)
    job=$(launchctl print "$domain/$label" 2>/dev/null) || { echo "Not loaded. Run start."; exit 1; }
    pid=$(awk '$1=="pid" && $2=="=" {print $3; exit}' <<< "$job")
    [[ $pid == <-> ]] || { echo "Loaded but not running. Check the saved layout and try restore."; exit 1; }
    echo "Running (PID $pid)"
    if [[ -f "$data/status.txt" && ! -L "$data/status.txt" ]] && grep -q "^PID $pid " "$data/status.txt"; then
      cat "$data/status.txt"
      echo
    else
      echo "Waiting for the first scan. Check status again shortly."
      exit 1
    fi
    ;;
  restore) launchctl kickstart -k "$domain/$label" ;;
  stop) launchctl bootout "$domain/$label" ;;
  enable-login)
    [[ -f "$session" && ! -e "$login" && ! -L "$login" ]] || { echo "Run start first or check for existing login item."; exit 1; }
    mkdir -p "$HOME/Library/LaunchAgents"
    cp -n "$session" "$login"
    ;;
  disable-login)
    [[ -f "$login" && ! -L "$login" && -f "$session" ]] && cmp -s "$session" "$login" || { echo "No matching login item. Inspect manually."; exit 1; }
    rm "$login"
    ;;
  *) echo "Choose install, preview, capture, check, authorize, start, status, restore, stop, enable-login or disable-login."; exit 2 ;;
esac
