# Space Restore setup for local agents

Run setup on the user’s Mac as the logged-in user. Handle the commands yourself. Never use sudo, bypass macOS security or share the layout. Respect approvals already given.

For a pin or shortcut request on an existing installation, start at [optional features](#optional-features). Skip installation, signing and layout capture unless an upgrade is needed and approved.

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

If requested, set up [separate layouts](#separate-layouts). Finish setup and upgrades with [optional features](#optional-features).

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

## Optional features

Check silently with `open -Rb` followed by each bundle ID (`com.raycast.macos`, `com.google.Chrome`, `com.brave.Browser`). Check pin support with `macos-space-restore pins` or `./scripts/setup.sh pins` for source installs. An empty list means supported. If the command is unknown, offer an [upgrade](#4-keep-or-remove) to v0.6.0 or later for both the command and installed helper. Preserve layouts and login settings. Keep existing pins private.

Offer missing options once. Include only installed apps and supported features. Respect earlier answers. For example, “Would you like me to pin any Chrome or Brave windows to specific desktops, set up Raycast shortcuts, or both?” Pinning works without Raycast. For other apps including Safari, offer ordinary layout restoration. Adding an app ID alone cannot enable pinning.

## Optional Raycast shortcuts

Review the scripts in `$(brew --prefix macos-space-restore)/libexec/scripts/raycast` for Homebrew or [scripts/raycast](scripts/raycast) for source installs. Offer R/S/P from v0.5.0 onward. Include W/U/L when the helper supports pins and all three pin scripts are present. Offer W/U/L even if R/S/P are already configured. Keep existing bindings. ⌃⌥⌘ means Control + Option + Command.

1. Copy the selected executable `.sh` files into a dedicated local folder. Add that folder in Raycast Settings → Script Commands, or use an existing script directory. Avoid duplicates and preserve existing commands.
2. In Raycast Settings → Shortcuts, search for Space Restore. Check for conflicts before recording these suggested hotkeys. Keep existing bindings unless the user approves a change.

| Hotkey | Script | Command | Effect |
| --- | --- | --- | --- |
| ⌃⌥⌘R | `space-restore.sh` | Space Restore — Restore Windows | Reapply the active layout while running. Visit pending desktops. |
| ⌃⌥⌘S | `space-check.sh` | Space Restore — Check Windows | Read-only report by saved desktop and app. Older helpers show counts only. |
| ⌃⌥⌘P | `space-toggle.sh` | Pause or Resume Space Restore | Pause for this session. Resuming reapplies the layout. |
| ⌃⌥⌘W | `space-pin.sh` | Space Restore — Pin Browser Window | Pin the focused Chrome or Brave window to its current desktop. |
| ⌃⌥⌘U | `space-unpin.sh` | Space Restore — Unpin Browser Window | Remove its pin and generated name. |
| ⌃⌥⌘L | `space-pins.sh` | Space Restore — List Pinned Windows | Show saved pins, including closed windows. |

3. With permission to move windows, test the actual hotkeys. Test only selected actions. S is read-only, P toggles the session and R starts a fresh restore. For W/U/L follow [browser pins](#browser-pins). Verify with `status` and `check`. Preserve login settings and saved layouts.
4. To remove the integration, clear its hotkeys and remove only the copied scripts. Resume first if the user wants restoration active.

## Browser pins

Pin each window separately. Two windows of the same browser can live on different desktops. Keep one display active. Pins control the desktop. A uniquely matched layout entry controls size. No recapture is needed.

1. Confirm the browser window and destination desktop. Explain that pinning assigns a generated name and applies across both screens. Use a regular, unnamed Chrome or Brave window. Leave custom names, private windows and Dock assignments alone.
2. Check `status` for a running helper with Accessibility access. Pinning also needs the caller to read the focused window. Prefer Raycast if it already has access. Leave permissions to the user.
3. With approval, place the window on the chosen desktop and focus it. If unsure, ask the user to focus it. Use ⌃⌥⌘W or run `macos-space-restore pin` in the background so the browser stays focused. For source installs use `./scripts/setup.sh pin`. Let the user approve Automation for the intended browser if prompted.
4. Check `pins` or ⌃⌥⌘L for the right browser and desktop. With permission, move the window to another desktop, wait a few seconds and confirm it returns without running Restore. A saved rule alone does not prove the move. Keep requested pins. Remove disposable test pins.
5. To change desktops, focus the window, run `unpin` or ⌃⌥⌘U, move it and pin again. After a browser restart, visit the window’s desktop. If its generated name was lost, get approval before running `macos-space-restore forget-pin ID` with the 12-character code from `pins`. Pin again as needed.

## Signing and upgrades

Only build and upgrade for an intended app change. Skip both for pins, shortcuts, documentation and layout edits. Preserve `pins.json`, layouts and login settings. If the installer reports “Already up to date,” stop there. No restart or new approval is needed.

- First installs and changed builds create or reuse **Space Restore Local Signing** in the user’s login Keychain. If macOS prompts, the user can choose **Allow** for the expected `codesign` request for `SpaceRestoreSigning`. Never ask for a password in chat, choose Always Allow or change certificate trust. If the user cancels, stop and leave the current installation in place.
- Keep the key for future updates. If signing fails, stop. Check that the login Keychain is unlocked and the original identity is available. Never delete or regenerate an existing identity to force an upgrade.
- Preserve the layout and login files. Do not recapture or re-enable login. Leave stopped helpers stopped. For a running helper, wait five seconds, run `status` and `check`, and compare against the pre-upgrade state.
- The first upgrade from an older ad hoc build may need renewed Accessibility approval. If access is missing, run `authorize` and have the user approve the installed app. If the old entry persists, ask before resetting **only** Space Restore with `tccutil reset Accessibility local.spacerestore.community`. Repeat authorization, then run `restore` with permission and verify helper status.
