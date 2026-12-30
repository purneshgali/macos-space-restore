# Changelog

## Unreleased

## 0.6.1

- Wait for windows to settle after a display or desktop switch. Retry delayed resizes and give unchanged failures one more chance when revisiting a desktop.
- Tested by switching between desktops on a Mac. A physical monitor reconnect remains unverified for this patch. Apps can still enforce minimum window sizes.

## 0.6.0

- Skip the signing key prompt and helper restart when the verified installed app matches the incoming build.
- Pin individual Chrome and Brave windows to desktops without recapturing layouts. The running helper returns each window to its desktop on either screen, with one display active at a time.
- Add optional Raycast shortcuts to pin the focused window (⌃⌥⌘W), unpin it (⌃⌥⌘U) and list pins (⌃⌥⌘L).

## 0.5.0

- Add optional Raycast commands to restore, check and pause or resume layouts. Check lists mismatches by app and saved desktop.
- Bundle all three scripts with Homebrew. Agents offer to set up shortcuts when Raycast is installed.

## 0.4.1

- Check window positions and sizes after each resize. Retry missed or partial requests up to twice within five seconds, leaving new manual adjustments alone.
- Scan again five seconds after a display change to catch windows missed while macOS was switching screens.

## 0.4.0

- Switch automatically between built-in and external display layouts. Keep the original layout as the fallback.
- Use `macos-space-restore capture-display` to save a layout for the active screen type. Use one display at a time. Existing layouts and login settings stay in place.

## 0.3.0

- Sign installs and upgrades with a reusable local Keychain identity. Users upgrading from older builds may need to approve Accessibility once more.
- Preserve layouts and login settings. Stop before replacement if the original signing key is unavailable.
- Only approve Keychain requests for upgrades you initiated. No paid Apple account or system trust changes are required.

## 0.2.0

- Upgrade an installed app without replacing it by hand. Keep the saved layout and login preference.
- Show the release version in the app bundle.
- Set up with one prompt for a local agent.

## 0.1.0

- Capture and restore window layouts across Spaces on one active display.
- Build locally with Hardened Runtime and keep layout data private to the current user.
