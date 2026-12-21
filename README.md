# macOS Space Restore

Save a layout across macOS desktops, then restore it after login or when you switch screens. Window sizes scale to the available space.

**Experimental · One active display at a time · [MIT](LICENSE)**

## Install with an AI agent

Copy this prompt into Codex, Claude Code or another coding agent running on your Mac.

```text
Help me install macOS Space Restore from https://github.com/purneshgali/macos-space-restore
Clone it into a new folder. Review the source and scripts, then follow SETUP-FOR-AGENTS.md.
Build and preview first. Show me the window and desktop counts before installing.
Ask before installing, moving windows or enabling login. I'll grant Accessibility myself.
Keep my layout private. Tell me what you verified and how to uninstall.
```

## Install with Homebrew

Use one active screen and a regular desktop. Stop if another layout manager is running.

```sh
brew install purneshgali/tap/macos-space-restore
macos-space-restore preview
```

Homebrew builds from source with Xcode Command Line Tools. Preview counts windows without moving them. If the counts look right, [finish setup](SETUP-FOR-AGENTS.md#2-save-the-layout). Use `macos-space-restore` in place of `./scripts/setup.sh` for every step.

The app in `~/Applications` is a separate copy. [Remove the helper](SETUP-FOR-AGENTS.md#4-keep-or-remove) before running `brew uninstall macos-space-restore`. For updates, see the same guide.

## Try it without moving windows

Review the source and scripts first. Use one screen and a regular desktop. Stop if another layout manager is active. From the project folder, build with Xcode Command Line Tools.

```sh
./scripts/build.sh
".build/Space Restore.app/Contents/MacOS/SpaceRestore" --preview
```

Preview counts windows without saving your layout or requesting Accessibility.

If the counts look right, [continue with manual setup](SETUP-FOR-AGENTS.md#2-save-the-layout). No paid Apple account is needed.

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
