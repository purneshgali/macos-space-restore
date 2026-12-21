# macOS Space Restore

Save window positions across Mac desktops (Spaces) and restore them when you log in or switch screens. Window sizes scale to the available space.

**Experimental · One active display at a time · [MIT](LICENSE)**

## Install with an AI agent

Send this one line to a coding agent running on your Mac.

```text
Set this up on my Mac: https://github.com/purneshgali/macos-space-restore
```

**For the agent** — Follow [SETUP-FOR-AGENTS.md](SETUP-FOR-AGENTS.md). Run the commands yourself. If the user hasn’t confirmed their layout, ask once before saving it:

> Should I save your windows as they are, or would you like to arrange them first? If you want a different split, resize the windows on each Space and tell me when you’re ready.

Capture all Spaces in one pass. A window using two thirds of the available width will keep roughly that share on another screen. No ratios to enter. Guide the user through Accessibility, verify a restore and ask before enabling login.

## Install with Homebrew

Agents using Homebrew should first run the [setup checks](SETUP-FOR-AGENTS.md#1-preview).

```sh
brew install purneshgali/tap/macos-space-restore
macos-space-restore preview
```

Preview only counts windows. [Continue with capture and verification](SETUP-FOR-AGENTS.md#2-save-the-layout) or see [upgrades and removal](SETUP-FOR-AGENTS.md#4-keep-or-remove).

## What to expect

- Arrange your windows before capture. Keep desktop order stable in Mission Control. A missing desktop pauses restoration.
- The helper works with open windows. Let macOS reopen your apps at login. Visit each desktop to finish resizing.
- One saved window and one open window for an app? The helper can move it between desktops. With multiple windows, it only resizes unique matches on their current desktops. It cannot tell documents apart.
- The helper looks for new windows for two minutes after startup, a display change or a manual restore.
- Full-screen windows and windows on all desktops are excluded. Minimum sizes can limit resizing.

## Privacy and compatibility

The helper needs Accessibility to control windows. It saves app IDs, desktop numbers and relative positions locally. No titles, screenshots or telemetry.

On Apple silicon running macOS 27.0.1, the installed helper moved a window back to its saved desktop and restored another window’s size and position. All 21 saved windows matched their layouts across six desktops.

Restoration after login or restart, sleep and wake, and physical display switches remains unverified.

This source build is signed locally and has no Apple notarization. It uses undocumented [macOS interfaces](NOTICE.md) that can change after an update.
