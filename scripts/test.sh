#!/bin/zsh -f
set -eu
cd "${0:A:h:h}"
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
cp -R Sources scripts LICENSE NOTICE.md CHANGELOG.md "$tmp"
cd "$tmp"
./scripts/build.sh
export HOME="$tmp/home" PATH="$tmp:$PATH"
mkdir "$HOME"
cat > launchctl <<'MOCK'
#!/bin/sh
case "$1" in
  print) echo "state = ${STATE:-running}" ;;
  kickstart) echo restart >> "$HOME/events"; exit "${FAIL:-0}" ;;
  *) exit 2 ;;
esac
MOCK
chmod +x launchctl
setup=./scripts/setup.sh
app="$HOME/Applications/Space Restore.app"
data="$HOME/Library/Application Support/macOS Space Restore"
login="$HOME/Library/LaunchAgents/local.spacerestore.community.plist"
"$setup" install
if "$setup" install; then exit 1; fi
mkdir -p "$data" "${login:h}"
echo layout > "$data/layout.json"
echo login > "$login"
# Simulate an earlier signed build.
plutil -replace CFBundleVersion -string 1 "$app/Contents/Info.plist"
codesign --force --sign - "$app"
cp -R "$app" old.app
FAIL=1 "$setup" upgrade && exit 1
diff -qr old.app "$app"
[[ $(cat "$HOME/events") == restart ]]
STATE=stopped "$setup" upgrade
diff -qr ".build/Space Restore.app" "$app"
[[ $(cat "$HOME/events") == restart ]]
"$setup" upgrade | grep 'Already up to date'
mv "$app" new.app
mv old.app "$app"
"$setup" upgrade
[[ $(wc -l < "$HOME/events") -eq 2 ]]
diff -qr new.app "$app"
[[ $(cat "$data/layout.json") == layout && $(cat "$login") == login ]]
echo invalid >> ".build/Space Restore.app/Contents/Info.plist"
if "$setup" upgrade; then exit 1; fi
diff -qr new.app "$app"
echo "Upgrade, rollback and persistence tests passed."
