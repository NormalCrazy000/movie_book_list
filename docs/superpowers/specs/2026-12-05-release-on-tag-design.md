# Release on tag — design (small change)

Date: 2026-12-05 · Status: approved by the owner ·
Changes: [release signing on GitHub](2026-12-04-ci-release-signing-design.md), section *Trigger*.

## Intent

The owner wants the signed release build to start by pushing a version tag
(`git tag v0.1.0 && git push origin v0.1.0`) instead of running the workflow by hand.

## Goals / non-goals / anti-goals

- Goal: pushing a `v*` tag on a commit of `main` produces a draft release named after the tag.
- Non-goal: public releases, changelog generation, automatic tagging.
- Anti-goal: two ways to start a release (manual + tag) to keep safe; a signed APK from
  a commit that is not on `main`.

## Approaches

- **Tag only — chosen.** One path to protect; failed builds are re-run from GitHub.
- Tag + manual dispatch — rejected: two entry points.
- Publish the release instead of a draft — rejected: the repo is public, the APK would be too.

## Design

- **Trigger:** `push` of tags matching `v*`; `workflow_dispatch` removed.
- **Tag check (first step, before any secret is used):** the tag must match
  `v<major>.<minor>.<patch>` (digits only) and the tagged commit must be an ancestor of
  `origin/main` (checkout with full history); otherwise the job fails.
- **Environment `release`:** deployment policies `main` (branch) **and** `v*` (tag);
  the owner adds the tag policy once with `gh api` (README).
- **Version:** `versionName` = tag without `v` (`--build-name`); `versionCode` = run
  number (`--build-number`), unchanged, so every build installs over the previous one.
- **Release:** draft release on the pushed tag, title `Unfinished vX.Y.Z`, APK
  `unfinished-vX.Y.Z.apk`. Other draft releases are deleted, so only the newest draft
  stays; published releases are never touched. The git tags themselves are kept.
- **README:** "Build and install" uses tags; one-time setup gains the tag policy.

## Designer's calls (owner may override)

- Strict `vX.Y.Z` tag format; drafts of any name are pruned (only this workflow makes drafts).

## Left to the builder

Exact step names and shell; README wording.
