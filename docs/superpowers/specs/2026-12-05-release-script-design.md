# Release script — design (short)

## Intent

One command to cut a release: a commit with the release version and its tag, then a
commit that moves to the next snapshot version. Nothing more ("senza nessun orpello").

## Goals / non-goals

- Goal: `tool/release.sh` (no arguments) tags the release and starts the next snapshot.
- Non-goals: pushing, changelogs, choosing minor/major bumps, prompts, GitHub calls.
- Anti-goal: a tag on a commit that is not on `main`, or a dirty release commit.

## Approaches

- **Snapshot in pubspec, script with no arguments (chosen).** `pubspec.yaml` always
  holds the next version as `X.Y.Z-SNAPSHOT`; the script releases it and bumps the patch.
- Script taking the version as an argument: one more thing to type each time.
- Tag only, no version commits: what exists today; the user asked for the two commits.

## Design

- `pubspec.yaml` version starts at `0.1.0-SNAPSHOT` (was `0.1.0+1`).
- `tool/release.sh`:
  1. refuses unless on branch `main`, the working tree is clean, the pubspec version
     matches `X.Y.Z-SNAPSHOT`, and tag `vX.Y.Z` does not exist;
  2. writes `version: X.Y.Z`, commits `release: vX.Y.Z`, tags `vX.Y.Z` (lightweight);
  3. writes `version: X.Y.(Z+1)-SNAPSHOT`, commits `chore: start X.Y.(Z+1)-SNAPSHOT`;
  4. prints `git push origin main vX.Y.Z`; it does not push.
- Commits go through the normal pre-commit hook (checks run twice; accepted).
- The release workflow is unchanged: versionName still comes from the tag.
- Minor/major bump: edit the snapshot by hand before running the script.
- Tests: `test/tool/release_test.dart` against a throwaway git repo. README "Build and
  install" uses the script.

## Left to the builder

Exact error wording; how the version line is rewritten (sed on the `version:` line).
