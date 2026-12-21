# Set up Space Restore

Follow these steps yourself or send this prompt to a local coding agent.

> Review the source in the folder I provided. Follow SETUP-FOR-AGENTS.md. Build and preview first. Ask before installing, moving windows or enabling login. I'll grant Accessibility myself. Keep my layout private and tell me what you verified.

## 1. Preview

Use the trusted checkout as the logged-in user. Review both source files and both scripts. Stop if another layout manager is active. Use one screen and a regular desktop. Never use sudo or bypass macOS security.

Run the [README preview](README.md#try-it-without-moving-windows) once. If tools are missing, offer `xcode-select --install` and let the user finish. The build refuses to overwrite `.build/Space Restore.app`.

Report the counts and explain [how matching works](README.md#what-to-expect). Stop on errors or zero windows. Get approval before continuing.

## 2. Save the layout

Arrange the windows to keep. From the repo root, run each command separately.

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
- **Upgrade** — Uninstall first and keep the layout. Build from a fresh checkout. Repeat setup without `capture` and approve the new build.
- **Uninstall** — Run `disable-login` if enabled, then `stop` if loaded. Remove Accessibility access and trash only the installed Space Restore app. Keep the data folder unless the user requests deletion.

The layout, status and session settings live in `~/Library/Application Support/macOS Space Restore/`. Keep this folder until login is disabled.
