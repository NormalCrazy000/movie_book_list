# Release Script Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** `tool/release.sh` commits and tags the release version, then commits the next snapshot version.

**Architecture:** One bash script that rewrites the `version:` line of `pubspec.yaml`, tested by a Dart test against a throwaway git repo (same pattern as `test/tool/check_release_tag_test.dart`).

**Tech Stack:** bash, git, flutter_test.

**Spec:** `docs/superpowers/specs/2026-12-05-release-script-design.md`

## Global Constraints

- English everywhere (code, messages, docs, commits).
- The script never pushes and never calls GitHub.
- Version format in pubspec between releases: `X.Y.Z-SNAPSHOT` (no `+build`).
- Commit messages exactly `release: vX.Y.Z` and `chore: start X.Y.(Z+1)-SNAPSHOT`; tag `vX.Y.Z`, lightweight.
- `tool/check.sh` must stay green; release workflow unchanged.

## Review Focus

- Multi-digit patch: `0.1.9-SNAPSHOT` → release `0.1.9`, next `0.1.10-SNAPSHOT`.
- Untracked files count as a dirty tree (refuse).
- A refusal leaves the repo exactly as it was (no commit, no tag, pubspec untouched).
- The script works when run from a subdirectory of the repo.
- Flutter accepts `0.1.0-SNAPSHOT` as a pubspec version (`flutter pub get` and analyze pass).

---

### Task 1: Release script

**Files:**
- Create: `tool/release.sh` (executable)
- Create: `test/tool/release_test.dart`
- Modify: `pubspec.yaml:5` → `version: 0.1.0-SNAPSHOT`
- Modify: `README.md` ("Build and install" step 1)

**Interfaces:**
- Produces: `tool/release.sh` (no args). Exit 0 and stdout ending with `git push origin main vX.Y.Z` on success; exit 1 with `error: ...` on stderr otherwise. Works from the repo root found via `git rev-parse --show-toplevel`.

- [ ] **Step 1: Write the failing tests** in `test/tool/release_test.dart`. Each test creates its own temp repo (env without `GIT_*` vars, `-c user.name/user.email`), on branch `main`, with a committed `pubspec.yaml` containing `name: x\nversion: <v>\n`.
  - `releases the snapshot and starts the next one`: from `0.1.0-SNAPSHOT` → exit 0; `git show v0.1.0:pubspec.yaml` contains `version: 0.1.0`; `git log -1 --format=%s v0.1.0` == `release: v0.1.0`; HEAD pubspec contains `version: 0.1.1-SNAPSHOT`; `git log -1 --format=%s` == `chore: start 0.1.1-SNAPSHOT`; `git rev-parse HEAD~1` == `git rev-parse v0.1.0`; stdout contains `git push origin main v0.1.0`.
  - `multi-digit patch`: `0.1.9-SNAPSHOT` → tag `v0.1.9`, HEAD has `0.1.10-SNAPSHOT`.
  - `works from a subdirectory`: run with cwd `<repo>/sub` → exit 0.
  - Refusals, each asserting exit 1, stderr starts with `error:`, HEAD unchanged, `git tag` empty (except the pre-made tag), `git status --porcelain` unchanged:
    - `refuses off main` (checkout `-b side`);
    - `refuses a dirty tree` (untracked file `junk`);
    - `refuses a non-snapshot version` (`0.1.0+1`);
    - `refuses an existing tag` (pre-create `v0.1.0`).
- [ ] **Step 2: Run** `flutter test test/tool/release_test.dart` — Expected: FAIL (script missing).
- [ ] **Step 3: Implement `tool/release.sh`** with `set -euo pipefail`; cd to toplevel; checks in spec order; version read with `sed -n 's/^version: //p' pubspec.yaml`, matched against `^([0-9]+)\.([0-9]+)\.([0-9]+)-SNAPSHOT$`; rewrite with `sed -i "s/^version: .*/version: $new/" pubspec.yaml`; `git commit -q -am`; `git tag`.
- [ ] **Step 4: Run** `flutter test test/tool/release_test.dart` — Expected: all pass.
- [ ] **Step 5: Set pubspec to `0.1.0-SNAPSHOT`, update README step 1** to: `tool/release.sh` then `git push origin main v0.1.0`, with one line on bumping minor/major by editing the snapshot. Run `tool/check.sh` — Expected: `All checks passed.`
- [ ] **Step 6: Commit** `feat: add a release script that tags and starts the next snapshot`.
