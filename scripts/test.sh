#!/bin/zsh -f
set -eu
setopt pipefail
umask 077
cd "${0:A:h:h}"
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
cp -R Sources scripts LICENSE NOTICE.md CHANGELOG.md "$tmp"
cd "$tmp"
./scripts/build.sh
kc="$tmp/trial.keychain-db"
security create-keychain -p trial "$kc"
trap 'security delete-keychain "$kc" || true; rm -rf "$tmp"' EXIT
mkdir -p "$tmp/home/Library/Keychains"
ln -s "$kc" "$tmp/home/Library/Keychains/login.keychain-db"
# Only the disposable fixture allows unattended signing. Install the unmodified app.
sed 's|-T ""|-T /usr/bin/codesign|' scripts/sign.py > provision.py
provision() {
  HOME="$tmp/home" /usr/bin/python3 -I -c 'import runpy; runpy.run_path("provision.py")["generate"]()'
  security set-key-partition-list -S apple-tool:,apple: -s -k trial "$kc" >/dev/null
}
provision
export PATH="$tmp:$PATH"
cat > launchctl <<'MOCK'
#!/bin/sh
case "$1" in
  print) [ ! -f "$HOME/paused" ] && echo "state = ${STATE:-running}" ;;
  bootout) [ "$2" = "gui/$(id -u)/local.spacerestore.community" ] && touch "$HOME/paused" ;;
  bootstrap)
    [ "$2" = "gui/$(id -u)" ] &&
    [ "$3" = "$HOME/Library/Application Support/macOS Space Restore/local.spacerestore.community.plist" ] &&
    rm "$HOME/paused" ;;
  kickstart) echo restart >> "$HOME/events"; exit "${FAIL:-0}" ;;
  *) exit 2 ;;
esac
MOCK
chmod +x launchctl
setup=./scripts/setup.sh
export HOME="$tmp/home"
app="$HOME/Applications/Space Restore.app"
data="$HOME/Library/Application Support/macOS Space Restore"
login="$HOME/Library/LaunchAgents/local.spacerestore.community.plist"
requirement() { codesign -d -r- "$app" 2>&1 | grep '^designated => .*certificate leaf'; }
"$setup" install
first=$(requirement)
if "$setup" install; then exit 1; fi
mkdir -p "$data" "${login:h}"
echo layout > "$data/layout.json"
echo laptop > "$data/layout-builtin.json"
echo monitor > "$data/layout-external.json"
echo login > "$login"
echo session > "$data/${login:t}"
# An existing ad hoc installation must migrate without touching user state.
plutil -replace CFBundleVersion -string 1 "$app/Contents/Info.plist"
codesign --force --sign - "$app"
cp -R "$app" old.app
if FAIL=1 "$setup" upgrade; then exit 1; fi
diff -qr old.app "$app"
[[ $(cat "$HOME/events") == restart ]]
STATE=stopped "$setup" upgrade
[[ $(requirement) == "$first" && $(cat "$HOME/events") == restart ]]
"$setup" upgrade | grep 'Already up to date'
# A changed signed build must retain the exact requirement across processes.
build=".build/Space Restore.app"
plutil -replace CFBundleVersion -string 999 "$build/Contents/Info.plist"
codesign --force --options runtime --sign - "$build"
"$setup" upgrade
[[ $(requirement) == "$first" && $(wc -l < "$HOME/events") -eq 2 ]]
[[ $(plutil -extract CFBundleVersion raw "$app/Contents/Info.plist") == 999 ]]
cp -R "$app" new.app
security delete-keychain "$kc"
security create-keychain -p trial "$kc"
if "$setup" upgrade; then exit 1; fi
[[ -z $(security find-certificate -a -c 'Space Restore Local Signing' "$kc") ]]
provision
if "$setup" upgrade; then exit 1; fi
diff -qr new.app "$app"
echo invalid >> "$build/Contents/Info.plist"
if "$setup" upgrade; then exit 1; fi
diff -qr new.app "$app"
# Exercise the Raycast entry points with a fake app and the mock launch service.
exe="$app/Contents/MacOS/SpaceRestore"
rm "$exe"
cat > "$exe" <<'CHECK'
#!/bin/sh
[ "$1" = --check ] && [ "$SPACE_RESTORE_DETAILS" = 1 ]
CHECK
chmod +x "$exe"
./scripts/raycast/space-check.sh
./scripts/raycast/space-toggle.sh
[[ -e "$HOME/paused" ]]
if ./scripts/raycast/space-restore.sh; then exit 1; fi
[[ $(wc -l < "$HOME/events") -eq 2 ]]
./scripts/raycast/space-toggle.sh
[[ ! -e "$HOME/paused" ]]
./scripts/raycast/space-restore.sh
[[ $(wc -l < "$HOME/events") -eq 3 ]]
echo "Raycast command tests passed."
[[ $(cat "$data/layout.json") == layout && $(cat "$login") == login ]]
[[ $(cat "$data/layout-builtin.json") == laptop && $(cat "$data/layout-external.json") == monitor ]]
[[ $(cat "$data/${login:t}") == session ]]
echo "Signing, migration, rollback and persistence tests passed."
