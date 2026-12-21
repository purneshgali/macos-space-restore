#!/usr/bin/env python3
"""Publish the newest changelog section after testing main. Dry run by default."""
import argparse
import hashlib
import json
import os
from pathlib import Path
import re
import subprocess

root = Path(__file__).resolve().parents[1]
tap = root.parent / "homebrew-tap"
repo = "purneshgali/macos-space-restore"
formula = tap / "Formula/macos-space-restore.rb"


def output(*args, cwd=root):
    return subprocess.check_output(args, cwd=cwd, text=True).strip()


def require(condition, message):
    if not condition:
        raise SystemExit(message)


def check_main(folder, project):
    require(output("git", "branch", "--show-current", cwd=folder) == "main"
            and not output("git", "status", "--porcelain", cwd=folder),
            f"Use a clean main branch in {folder}")
    url = f"https://github.com/{project}.git"
    require(output("git", "remote", "get-url", "--push", "origin", cwd=folder) == url,
            f"Check origin in {folder}")
    head = output("git", "rev-parse", "HEAD", cwd=folder)
    require(output("git", "ls-remote", url, "refs/heads/main").split()[0] == head,
            f"Sync main in {folder}")
    return head


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--publish", action="store_true")
    args = parser.parse_args()
    sha = check_main(root, repo)
    check_main(tap, "purneshgali/homebrew-tap")
    sections = re.split(r"^## ", (root / "CHANGELOG.md").read_text(), flags=re.M)
    require(sections[1].strip() == "Unreleased", "Move pending changes into a version section.")
    version, notes = sections[2].strip().split("\n", 1)
    require(re.fullmatch(r"\d+\.\d+\.\d+", version) and notes.strip(), "Check release notes.")
    tag = "v" + version
    old = formula.read_text()
    previous = re.search(r"/tags/v([0-9.]+)\.tar\.gz", old).group(1)
    require(tuple(map(int, version.split("."))) > tuple(map(int, previous.split("."))),
            "The tap already has this version or a newer one.")
    subprocess.run(["./scripts/test.sh"], cwd=root, check=True)
    print(f"{tag} at {sha}\n{notes.strip()}", flush=True)
    if not args.publish:
        return
    env = dict(os.environ)
    if "GH_TOKEN" not in env:
        env["GH_TOKEN"] = output("gh", "auth", "token", "-h", "github.com", "-u", "purneshgali")

    def gh(*args):
        return subprocess.check_output(["gh", *args], env=env, text=True).strip()

    require(gh("api", "user", "--jq", ".login") == "purneshgali", "Check GitHub account.")
    runs = json.loads(gh("api", f"repos/{repo}/actions/workflows/test.yml/runs?branch=main&head_sha={sha}"))
    require(runs["workflow_runs"] and runs["workflow_runs"][0]["conclusion"] == "success",
            "Wait for a successful Test workflow on this commit.")
    # Resume a partial release only when the remote tag already points here.
    ref = "refs/tags/" + tag
    existing = output("git", "ls-remote", "origin", ref)
    if existing:
        require(existing.split()[0] == sha, "Refusing to move a published tag.")
    else:
        subprocess.run(["git", "push", "origin", f"{sha}:{ref}"], cwd=root, check=True)
    url = f"https://github.com/{repo}/archive/refs/tags/{tag}.tar.gz"
    archive = subprocess.check_output(["curl", "-fsSL", "--retry", "3", "--retry-all-errors", url])
    digest = hashlib.sha256(archive).hexdigest()
    updated = old.replace(f"/tags/v{previous}.tar.gz", f"/tags/{tag}.tar.gz")
    updated, count = re.subn(r'sha256 "[0-9a-f]{64}"', f'sha256 "{digest}"', updated)
    require(count == 1 and f'url "{url}"' in updated, "Unexpected formula format.")
    releases = json.loads(gh("api", f"repos/{repo}/releases"))
    if not any(r["tag_name"] == tag for r in releases):
        print(gh("release", "create", tag, "--repo", repo, "--verify-tag",
                 "--title", tag, "--notes", notes.strip()))
    require(formula.read_text() == old, "Tap changed while releasing.")
    formula.write_text(updated)
    subprocess.run(["ruby", "-c", formula], check=True)
    subprocess.run(["git", "commit", "-m", f"Update macOS Space Restore to {tag}",
                    "--", formula], cwd=tap, check=True)
    subprocess.run(["git", "push", "origin", "main"], cwd=tap, check=True)


if __name__ == "__main__":
    main()
