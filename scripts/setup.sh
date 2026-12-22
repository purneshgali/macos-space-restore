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
build=".build/Space Restore.app"
case "${1:-}" in
  install|upgrade)
    if [[ "$1" == install ]]; then
      [[ ! -e "$app" && ! -L "$app" && ! -e "$login" && ! -L "$login" ]] || {
        echo "Existing installation found. Stopping."; exit 1; }
      mkdir -p "$HOME/Applications"
    else
      [[ -d "$app" && ! -L "$app" && -O "$app" && -x "$exe" ]] || {
        echo "Expected an installed Space Restore app owned by this user."; exit 1; }
      /usr/bin/codesign --verify --strict -R "=identifier \"$label\"" "$app"
    fi
    /usr/bin/codesign --verify --strict -R "=identifier \"$label\"" "$build"
    tmp=$(mktemp -d "$HOME/Applications/.space-restore.XXXXXXXX")
    trap 'rm -rf "$tmp"' EXIT
    candidate="$tmp/Space Restore.app"
    /usr/bin/ditto "$build" "$candidate"
    /usr/bin/python3 -I scripts/sign.py "$candidate" "$app"
    "$candidate/Contents/MacOS/SpaceRestore" --test
    if [[ "$1" == install ]]; then
      mv -n "$candidate" "$app"
      [[ ! -e "$candidate" ]] || exit 1
      exit 0
    fi
    # The CMS signature can change on every signing even for the same build.
    code_hash() { /usr/bin/codesign -dv --verbose=4 "$1" 2>&1 | awk -F= '/^CDHash=/ {print $2}'; }
    installed_hash=$(code_hash "$app")
    if [[ -n "$installed_hash" && "$installed_hash" == "$(code_hash "$candidate")" ]]; then
      echo "Already up to date."; exit 0
    fi
    # An atomic exchange leaves the installed app intact if staging or the swap fails.
    swap_apps() {
      /usr/bin/xcrun swift -e '
        import Darwin
        if renamex_np(CommandLine.arguments[1], CommandLine.arguments[2], UInt32(RENAME_SWAP)) != 0 {
          perror("Cannot exchange apps"); exit(1)
        }' "$app" "$candidate"
    }
    job=$(launchctl print "$domain/$label" 2>/dev/null || true)
    swap_apps
    if [[ "$job" == *"state = running"* ]] && ! launchctl kickstart -k "$domain/$label"; then
      if ! swap_apps; then
        trap - EXIT
        echo "Rollback failed. Previous app retained at $candidate" >&2
        exit 1
      fi
      echo "Restart failed. Restored previous app." >&2
      exit 1
    fi
    echo "Updated Space Restore. Check Accessibility after restarting."
    ;;
  capture|capture-display|check|preview) "$exe" "--$1" ;;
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
  *) echo "Choose install, upgrade, preview, capture, capture-display, check, authorize, start, status, restore, stop, enable-login or disable-login."; exit 2 ;;
esac
