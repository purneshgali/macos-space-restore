#!/bin/zsh -f
set -eu
umask 077
cd "${0:A:h:h}"
mkdir -p .build
if [[ -L .build || -e ".build/Space Restore.app" || -L ".build/Space Restore.app" ]]; then
  echo "Move the previous .build/Space Restore.app aside first." >&2
  exit 1
fi
out=$(mktemp -d "$PWD/.build.XXXXXXXX")
trap 'rm -rf "$out"' EXIT
app="$out/Space Restore.app"
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources"
cp LICENSE NOTICE.md "$app/Contents/Resources/"
info="$app/Contents/Info.plist"
/usr/bin/plutil -create xml1 "$info"
add() { /usr/bin/plutil -insert "$1" -string "$2" "$info"; }
add CFBundleIdentifier local.spacerestore.community
add CFBundleName "Space Restore"
add CFBundleExecutable SpaceRestore
version=$(awk '/^## [0-9]+[.][0-9]+[.][0-9]+$/ {print $2; exit}' CHANGELOG.md)
[[ -n "$version" ]] || { echo "Missing release version."; exit 1; }
add CFBundleShortVersionString "$version"
add CFBundleVersion "$version"
add CFBundlePackageType APPL
add NSAccessibilityUsageDescription "Move and resize open windows to your saved layout."
/usr/bin/plutil -insert LSUIElement -bool YES "$info"
/usr/bin/xcrun clang -fobjc-arc -c Sources/Bridge.m -o "$out/Bridge.o"
/usr/bin/xcrun swiftc Sources/main.swift Sources/Pins.swift "$out/Bridge.o" -o "$app/Contents/MacOS/SpaceRestore"
/usr/bin/codesign --force --options runtime --sign - "$app"
/usr/bin/codesign --verify --strict "$app"
"$app/Contents/MacOS/SpaceRestore" --test
mv "$app" .build/
