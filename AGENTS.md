# Setting up Space Restore

For installation requests, follow [SETUP-FOR-AGENTS.md](SETUP-FOR-AGENTS.md) on the user’s Mac. Run the commands yourself. Confirm the layout before capture, let the user grant Accessibility and verify restoration before offering login setup. After setup or upgrade, [check for browser pins and Raycast shortcuts](SETUP-FOR-AGENTS.md#optional-features). For [browser pins](SETUP-FOR-AGENTS.md#browser-pins) alone, use the existing installation if it supports pins. Never recapture layouts for pinning.

For code or documentation work, skip installation and leave the user’s windows and saved layout alone.

## Maintaining the project

- Work on `main`. Run `./scripts/test.sh` before pushing. It builds in a temporary folder and tests upgrades with a mock login service and a disposable signing keychain. Keep real keys and layouts out of tests. GitHub Actions repeats this on every push to main.
- Add user-facing changes under Unreleased in [CHANGELOG.md](CHANGELOG.md). Documentation alone needs no new tag. Group fixes into patch releases and features into minor releases.
- For a release, move pending notes into a new `## X.Y.Z` section below the empty Unreleased heading. The build reads the version from there. Push the tested commit and wait for CI.
- Keep a clean sibling checkout of [homebrew-tap](https://github.com/purneshgali/homebrew-tap). Run `./scripts/release.py` to preview. Only with publication approval, add `--publish` to tag the tested commit, create the GitHub release and push the formula checksum and URL. Never move a published tag.
- Verify the published formula with `brew test purneshgali/tap/macos-space-restore`. Test app replacement in a temporary home with a mocked launchctl. Never use the developer’s live layout for tests.
