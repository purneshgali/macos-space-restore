# Set up Space Restore

Follow these steps yourself or [copy the agent prompt](README.md#install-with-an-ai-agent).

## 1. Preview

Use the trusted checkout as the logged-in user. Review both source files and both scripts. Stop if another layout manager is active. Use one screen and a regular desktop. Never use sudo or bypass macOS security.

Run the [README preview](README.md#try-it-without-moving-windows) once. If tools are missing, offer `xcode-select --install` and let the user finish. The build refuses to overwrite `.build/Space Restore.app`.

Report the counts and explain [how matching works](README.md#what-to-expect). Stop on errors or zero windows. Get approval before continuing.

## 2. Save the layout

Arrange the windows to keep. Run each command separately from the project folder. **Homebrew users** can run these commands anywhere by replacing `./scripts/setup.sh` with `macos-space-restore`, starting with `macos-space-restore install`.

```sh
./scripts/setup.sh install
./scripts/setup.sh capture
./scripts/setup.sh check
./scripts/setup.sh authorize
```

Installation and capture refuse to overwrite existing work. Keep `layout.json` out of chat and Git.

**The user enables Space Restore** in System Settings → Privacy & Security → Accessibility. Add `~/Applications/Space Restore.app` if needed. The helper needs broad control over other apps. Leave terminal and agent permissions alone.

## 3. Test this session

Ask before moving windows. This starts a background helper with no settings window.

```sh
./scripts/setup.sh start
sleep 5
./scripts/setup.sh status
```

Check for a running job and Accessibility true. The terminal's `check` can have different permissions. If the helper lacks access, run `./scripts/setup.sh restore` after approval and check status again.

Shift one single-window app slightly. Run `./scripts/setup.sh restore`, wait five seconds and confirm it returned. Visit the other desktops and run `./scripts/setup.sh check`. Report skipped windows and any tests still outstanding.

## 4. Keep or remove

Run the following actions with `./scripts/setup.sh ACTION`.

- **Login** — Only after a successful test and explicit approval, run `enable-login`. Let macOS reopen apps.
- **Daily use** — Use `restore` while loaded. Use `stop` to pause and `start` to resume.
- **Recapture** — Stop first. With permission, move `layout.json` to a private backup. Arrange windows, then run `capture` and `start`.
- **Upgrade** — Remove the helper as described below and keep the layout. Run `brew upgrade macos-space-restore` or build from a fresh checkout. Repeat setup without `capture` and approve the new build.
- **Uninstall** — Run `disable-login` if enabled, then `stop` if loaded. Remove Accessibility access and trash only the installed Space Restore app. Keep the data folder unless the user requests deletion.

The folder `~/Library/Application Support/macOS Space Restore/` contains status, session settings and a plain-text layout listing app IDs and window positions. Uninstall keeps it by default. Disable login before removing it.
