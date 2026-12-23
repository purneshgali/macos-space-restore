# macOS Space Restore

Save window positions across Mac desktops (Spaces) and restore them when you log in or switch screens. Window sizes scale to the available space.

**Experimental · One active display at a time · [MIT](LICENSE)**

## Set up with an agent

Send this to an agent running on your Mac.

```text
Set up macOS Space Restore using https://github.com/purneshgali/macos-space-restore/blob/main/SETUP-FOR-AGENTS.md
```

Choose one layout or [separate laptop and external layouts](SETUP-FOR-AGENTS.md#separate-layouts). Your agent can save your current arrangement or wait while you resize windows once per screen. No ratios to enter. You’ll grant Accessibility and decide whether to start at login.

## Install with Homebrew

<details>
<summary>Commands for manual setup and upgrades</summary>

Use one display and stop any other layout manager first.

```sh
brew install purneshgali/tap/macos-space-restore
macos-space-restore preview
```

[Finish setup](SETUP-FOR-AGENTS.md#2-save-the-layout) after checking the counts. To update both Homebrew and the installed app, run:

```sh
brew upgrade macos-space-restore && macos-space-restore upgrade
```

Your layout and login settings stay in place. A running helper restarts and may move windows. Upgrading from before 0.3.0 may require one more Accessibility approval. See [maintenance](SETUP-FOR-AGENTS.md#4-keep-or-remove) and [release notes](CHANGELOG.md).

</details>

## Optional Raycast shortcuts

If Raycast is installed, your agent will offer to [set up shortcuts](SETUP-FOR-AGENTS.md#optional-raycast-shortcuts). Suggested hotkeys use Control + Option + Command with **R** to restore, **S** to check windows and **P** to pause or resume.

## What to expect

- The helper switches layouts automatically with one active screen. All external monitors share one layout. With no matching layout, it uses your original one.
- Arrange your windows before capture. Keep desktop order stable in Mission Control. A missing desktop pauses restoration.
- The helper works with open windows. Let macOS reopen your apps at login. Visit each desktop to finish resizing.
- One saved window and one open window for an app? The helper can move it between desktops. With multiple windows, it only resizes unique matches on their current desktops. It cannot tell documents apart.
- The helper looks for new windows for two minutes after startup, a display change or a manual restore.
- Full-screen windows and windows on all desktops are excluded. Minimum sizes can limit resizing.

## Privacy and compatibility

The helper needs Accessibility to control windows. It saves app IDs, desktop numbers and relative positions locally. No titles, screenshots or telemetry.

On Apple silicon running macOS 27.0.1, the installed helper moved a window back to its saved desktop and restored another window’s size and position. All 21 saved windows matched their layouts across six desktops.

In a physical disconnect and reconnect test, Brave and Teams automatically returned to their saved sizes on both screens. Restoration after login, restart and wake remains unverified.

Install and upgrade reuse a non-exportable signing key in your login Keychain so macOS can recognize updates. Approve only signing requests you initiated. Preview never creates a key. No paid Apple account is needed.

The app is locally signed and has no Apple notarization. It uses undocumented [macOS interfaces](NOTICE.md) that can change after an update.
