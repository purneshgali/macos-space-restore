# macOS Space Restore

Save a layout across macOS desktops, then restore it after login or when you switch screens. Window sizes scale to the available space.

**Experimental · One active display at a time · [MIT](LICENSE)**

## Try it without moving windows

Review the source first. On a regular desktop, use Xcode Command Line Tools to build from the project folder.

```sh
./scripts/build.sh
".build/Space Restore.app/Contents/MacOS/SpaceRestore" --preview
```

Preview counts windows without saving your layout or requesting Accessibility.

[Set up the helper yourself or with an AI agent](SETUP-FOR-AGENTS.md). No paid Apple account is needed.

## What to expect

- Arrange your windows before capture. Keep desktop order stable in Mission Control. A missing desktop pauses restoration.
- The helper works with open windows. Let macOS reopen your apps at login. Visit each desktop to finish resizing.
- One saved window and one open window for an app? The helper can move it between desktops. With multiple windows, it only resizes unique matches on their current desktops. It cannot tell documents apart.
- The helper looks for new windows for two minutes after startup, a display change or a manual restore. Run `./scripts/setup.sh restore` to retry.
- Full-screen windows and windows on all desktops are excluded. Minimum sizes can limit resizing.

## Privacy and compatibility

The helper needs Accessibility to control windows. It saves app IDs, desktop numbers and relative positions locally. No titles, screenshots or telemetry.

On Apple silicon running macOS 27.0.1, the installed helper moved a window back to its saved desktop and restored another window’s size and position. All 21 saved windows matched their layouts across six desktops.

Restoration after login or restart, sleep and wake, and physical display switches remains unverified.

This source build is signed locally and has no Apple notarization. It uses undocumented [macOS interfaces](NOTICE.md) that can change after an update.
