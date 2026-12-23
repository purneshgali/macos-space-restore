# Space Restore setup for local agents

Run setup on the user’s Mac as the logged-in user. Handle the commands yourself. Never use sudo, bypass macOS security or share the layout. Respect approvals already given.

After verifying setup or an upgrade, check for Raycast with `open -Rb com.raycast.macos`. If installed and the shortcuts are missing, offer once, “Would you like me to set up Raycast shortcuts to restore, check and pause or resume your layout?” Follow [optional Raycast shortcuts](#optional-raycast-shortcuts) only with approval. Skip this if Raycast is absent or the user already declined.

## 1. Preview

Check for one active display, a regular desktop and Xcode Command Line Tools. Stop if another layout manager is running. If tools are missing, offer `xcode-select --install` and let the user finish the system prompt. Review the [source](https://github.com/purneshgali/macos-space-restore/tree/main/Sources) and [scripts](https://github.com/purneshgali/macos-space-restore/tree/main/scripts) before running them.

Choose one path. Get permission before installing software. Stop on errors.

- **Homebrew** — Run `brew install purneshgali/tap/macos-space-restore` if needed, then `macos-space-restore preview`.
- **Source** — Clone https://github.com/purneshgali/macos-space-restore into a fresh folder. From there, run `./scripts/build.sh`, then `".build/Space Restore.app/Contents/MacOS/SpaceRestore" --preview`. For the remaining steps replace `macos-space-restore` with `./scripts/setup.sh`.

Report the window and desktop counts. Stop on zero windows. Explain any relevant [matching limits](README.md#what-to-expect). If Space Restore or a saved layout already exists, preserve it. For [separate layouts](#separate-layouts), skip fresh setup. Otherwise use the [maintenance steps](#4-keep-or-remove).

## 2. Save the layout

Explain the [Keychain prompt](#signing-and-upgrades), then run `macos-space-restore install` to sign the app locally and copy it to `~/Applications`.

Unless already confirmed, ask “Would you like one layout or separate laptop and external layouts? Is this screen ready to save?” If they want changes, wait until they’re ready. Never guess a split or ask for percentages. One capture saves relative positions and sizes across all eligible Spaces.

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

If the user chose separate layouts, continue below. Otherwise skip to [maintenance](#4-keep-or-remove).

## Separate layouts

Use v0.4.1 or later for resize verification and retries. [Upgrade](#4-keep-or-remove) older installs first. Keep `layout.json` as the required default. If it already suits one screen, save only the other screen. All external monitors share one layout.

1. Record `macos-space-restore status` and login state. If running, run `macos-space-restore stop` before switching or arranging windows. Leave login unchanged.
2. Ask the user to activate only the target screen. Run `macos-space-restore check` and confirm `builtin` or `external`. If the screen is unavailable, defer its capture.
3. Wait for the user to confirm the arrangement across Spaces. Run `macos-space-restore capture-display`, then `macos-space-restore check`. This saves all eligible windows to `layout-builtin.json` or `layout-external.json`. To replace an existing layout, get permission and move only that file to a private backup first. Restore it if capture fails.
4. Repeat for the other screen only if needed. If previously running, resume with `macos-space-restore start` even if capture was deferred. Leave stopped helpers stopped.
5. With the helper running, test both directions when the user can switch screens. Leave one display active and visit the relevant Spaces. Do not run `restore` during this test.
6. After each switch, wait five seconds, confirm the display in `macos-space-restore status` and run `macos-space-restore check`. A resize request is pending until verified. The helper can retry twice within five seconds of the first attempt. Recheck after retries and report any remaining mismatches or untested switches. Leave saved layouts intact.

## 4. Keep or remove

Run each action as `macos-space-restore ACTION`.

- **Login** — After a successful test and explicit approval, run `enable-login`. Remind the user to let macOS reopen apps.
- **Daily use** — Use `restore` while loaded. Use `stop` to pause and `start` to resume.
- **Recapture** — Stop first. With permission, move `layout.json` to a private backup. Confirm the new arrangement, then run `capture`, `check` and `start`.
- **Upgrade** — Record helper status and login state. Confirm permission to restart a running helper and move windows. Run `brew upgrade macos-space-restore && macos-space-restore upgrade`. For source installs, build a fresh checkout and run `./scripts/setup.sh upgrade`. Follow [signing and upgrades](#signing-and-upgrades) below.
- **Uninstall** — Run `disable-login` if enabled, then `stop` if loaded. Have the user remove Accessibility access. Trash only the installed Space Restore app. For Homebrew, finish with `brew uninstall macos-space-restore`.

The folder `~/Library/Application Support/macOS Space Restore/` contains status, session settings and plain-text layouts listing app IDs and window positions. Keep it unless the user requests deletion. Disable login before removing it.

## Optional Raycast shortcuts

Use v0.5.0 or later. Review the scripts in `$(brew --prefix macos-space-restore)/libexec/scripts/raycast` for Homebrew or [scripts/raycast](scripts/raycast) for source installs. They call the installed app and its session job directly.

1. Copy the three executable `.sh` files into a dedicated local folder. Add that folder in Raycast Settings → Script Commands, or use an existing script directory. Avoid duplicates and preserve existing commands.
2. In Raycast Settings → Shortcuts, search for Space Restore. Check for conflicts before recording these suggested hotkeys. Keep existing bindings unless the user approves a change.

| Hotkey | Command | Effect |
| --- | --- | --- |
| ⌃⌥⌘R | Space Restore — Restore Windows | Reapply the active layout while running. Visit pending desktops. |
| ⌃⌥⌘S | Space Restore — Check Windows | Read-only report by saved desktop and app. Older helpers show counts only. |
| ⌃⌥⌘P | Pause or Resume Space Restore | Pause for this session. Resuming reapplies the layout. |

3. With permission to move windows, test the actual hotkeys. Check that S leaves the helper running, P pauses it, a second P resumes it and R starts a fresh restore. Verify with `status` and `check`. Preserve login settings and saved layouts.
4. To remove the integration, clear its three hotkeys and remove only the three copied scripts. Resume first if the user wants restoration active.

## Signing and upgrades

- Install and upgrade create or reuse **Space Restore Local Signing** in the user’s login Keychain. If macOS prompts, the user can choose **Allow** for the expected `codesign` request for `SpaceRestoreSigning`. Never ask for a password in chat, choose Always Allow or change certificate trust. If the user cancels, stop and leave the current installation in place.
- Keep the key for future updates. If signing fails, stop. Check that the login Keychain is unlocked and the original identity is available. Never delete or regenerate an existing identity to force an upgrade.
- Preserve the layout and login files. Do not recapture or re-enable login. Leave stopped helpers stopped. For a running helper, wait five seconds, run `status` and `check`, and compare against the pre-upgrade state.
- The first upgrade from an older ad hoc build may need renewed Accessibility approval. If access is missing, run `authorize` and have the user approve the installed app. If the old entry persists, ask before resetting **only** Space Restore with `tccutil reset Accessibility local.spacerestore.community`. Repeat authorization, then run `restore` with permission and verify helper status.
