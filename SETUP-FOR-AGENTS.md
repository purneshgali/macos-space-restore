# Space Restore setup for local agents

Run setup on the user’s Mac as the logged-in user. Handle the commands yourself. Never use sudo, bypass macOS security or share the layout. Respect approvals already given.

## 1. Preview

Check for one active display, a regular desktop and Xcode Command Line Tools. Stop if another layout manager is running. If tools are missing, offer `xcode-select --install` and let the user finish the system prompt. Review the source and scripts before running them.

Choose one path. Get permission before installing software. Stop on errors.

- **Homebrew** — Run `brew install purneshgali/tap/macos-space-restore` if needed, then `macos-space-restore preview`.
- **Source** — From a fresh checkout, run `./scripts/build.sh`, then `".build/Space Restore.app/Contents/MacOS/SpaceRestore" --preview`. For the remaining steps replace `macos-space-restore` with `./scripts/setup.sh`.

Report the window and desktop counts. Stop on zero windows. Explain any relevant [matching limits](README.md#what-to-expect). If Space Restore or a saved layout already exists, preserve it and use the [maintenance steps](#4-keep-or-remove).

## 2. Save the layout

Run `macos-space-restore install` to copy the app to `~/Applications`. Ask the [layout question](README.md#install-with-an-ai-agent) unless the user already confirmed their arrangement. If they want changes, wait until they’re ready. Never guess a split or ask for percentages. One capture saves relative positions and sizes across all eligible Spaces.

Run each command separately and review the result before continuing.

```sh
macos-space-restore capture
macos-space-restore check
macos-space-restore authorize
```

The user must enable **Space Restore** in System Settings → Privacy & Security → Accessibility. Explain that this gives the app broad control over windows. Have them add `~/Applications/Space Restore.app` if missing. Leave terminal and agent permissions alone.

## 3. Test this session

Confirm permission to move windows before starting the helper. It runs in the background.

```sh
macos-space-restore start
sleep 5
macos-space-restore status
```

Verify a running job and Accessibility true. The terminal’s `check` can have different permissions. If the helper lacks access, confirm the user enabled it, then run `macos-space-restore restore` and recheck status.

Shift one approved single-window app slightly, or ask the user to do so if needed. Run `macos-space-restore restore`, wait five seconds and verify it returned with `macos-space-restore check`. Visit other desktops if resizing is pending. Report skipped windows and any unverified steps.

## 4. Keep or remove

Run each action as `macos-space-restore ACTION`.

- **Login** — After a successful test and explicit approval, run `enable-login`. Remind the user to let macOS reopen apps.
- **Daily use** — Use `restore` while loaded. Use `stop` to pause and `start` to resume.
- **Recapture** — Stop first. With permission, move `layout.json` to a private backup. Confirm the new arrangement, then run `capture`, `check` and `start`.
- **Upgrade** — Remove the helper as described below and keep the layout. Run `brew upgrade macos-space-restore` or build from a fresh checkout. Repeat setup without `capture` and approve the new build.
- **Uninstall** — Run `disable-login` if enabled, then `stop` if loaded. Have the user remove Accessibility access. Trash only the installed Space Restore app. For Homebrew, finish with `brew uninstall macos-space-restore`.

The folder `~/Library/Application Support/macOS Space Restore/` contains status, session settings and a plain-text layout listing app IDs and window positions. Keep it unless the user requests deletion. Disable login before removing it.
