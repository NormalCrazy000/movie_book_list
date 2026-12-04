# Release on Tag Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** The `release` workflow starts on a pushed `vX.Y.Z` tag whose commit is on `main`, and publishes a draft release named after the tag.

**Architecture:** The tag rules live in a small script, `tool/check_release_tag.sh`,
tested from Dart against a throwaway git repository; the workflow calls it before any
secret is used and passes the version it prints to `--build-name`.

**Tech Stack:** Bash, GitHub Actions, Dart tests (`dart:io` `Process`).

**Spec:** `docs/superpowers/specs/2026-12-05-release-on-tag-design.md`

## Global Constraints

- Tag format exactly `^v[0-9]+\.[0-9]+\.[0-9]+$`; tagged commit must be an ancestor of `origin/main`.
- `workflow_dispatch` removed; trigger `push: tags: ['v*']` only.
- Keep: pinned action SHAs, `persist-credentials: false`, secrets only via `env:`,
  keystore removed with `if: always()`, draft release, `contents: write` only on the job.
- Agents never push tags, change the environment or touch secrets.
- English, Conventional Commits with the `Co-Authored-By` trailer.

## Review Focus

1. Tag on a commit that is only on another branch → job fails before the keystore step.
2. Tag like `v1.2`, `v1.2.3-beta`, `release-1` → job fails with a clear message.
3. Re-run of a tag build → same tag; the existing draft for that tag must not be duplicated (delete it first, then create).
4. Pruning deletes other drafts only, never published releases or git tags.
5. Shallow checkout would break the ancestor check → checkout uses `fetch-depth: 0`.

---

### Task 1: Tag check script and tag-triggered workflow

**Files:**
- Create: `tool/check_release_tag.sh`
- Test: `test/tool/check_release_tag_test.dart`
- Modify: `.github/workflows/release.yml`, `README.md` (section "Release")

**Interfaces:**
- Produces: `tool/check_release_tag.sh TAG SHA MAIN_REF` — exit 0 and prints the
  version (`TAG` without `v`) on stdout when the tag format is valid and `SHA` is an
  ancestor of `MAIN_REF`; otherwise exit 1 with a one-line error on stderr. Runs `git`
  in the current directory.

- [ ] **Step 1: Write the failing tests** (`test/tool/check_release_tag_test.dart`): in
  `setUpAll` create a temp git repo (`git init -b main`, commits with
  `-c user.name=t -c user.email=t@example.com commit --allow-empty -m …`), a commit `onMain`
  on `main`, and a commit `offMain` on branch `side`. Run the script with
  `Process.run('bash', [scriptPath, tag, sha, 'main'], workingDirectory: repo)`.

```dart
test('valid tag on main prints the version', () async {
  final r = await check('v0.1.0', onMain);
  expect(r.exitCode, 0);
  expect((r.stdout as String).trim(), '0.1.0');
});
for (final tag in ['v1.2', 'v1.2.3-beta', 'release-1', '1.2.3', 'v1.2.x']) {
  test('rejects tag $tag', () async {
    final r = await check(tag, onMain);
    expect(r.exitCode, 1);
    expect(r.stderr, contains('vX.Y.Z'));
  });
}
test('rejects a commit that is not on main', () async {
  final r = await check('v0.1.0', offMain);
  expect(r.exitCode, 1);
  expect(r.stderr, contains('not on main'));
});
```

- [ ] **Step 2:** `flutter test test/tool` → FAIL (script missing).
- [ ] **Step 3:** Write `tool/check_release_tag.sh` (`set -euo pipefail`, `[[ $tag =~ … ]]`,
  `git merge-base --is-ancestor "$sha" "$main_ref"`), `chmod +x`.
- [ ] **Step 4:** `flutter test test/tool` → PASS.
- [ ] **Step 5:** Workflow changes in `release.yml`:
  - `on: push: tags: ['v*']` (remove `workflow_dispatch`, update the header comment);
  - checkout with `fetch-depth: 0`;
  - replace "Only from main" with a step after checkout, `id: tag`:
    `version=$(tool/check_release_tag.sh "$GITHUB_REF_NAME" "$GITHUB_SHA" origin/main)` and
    `echo "version=$version" >> "$GITHUB_OUTPUT"`;
  - build: add `--build-name "$VERSION"` with `VERSION: ${{ steps.tag.outputs.version }}` in `env:`;
  - draft step: `tag="$GITHUB_REF_NAME"`, APK `unfinished-$tag.apk`; first
    `gh release delete "$tag" --yes 2>/dev/null || true` only if that release is a draft
    (check with `gh release view "$tag" --json isDraft --jq .isDraft`), then
    `gh release create "$tag" "$apk" --draft --verify-tag --title "Unfinished $tag" --notes "Built from $GITHUB_SHA."`;
    prune: delete every other draft (`select(.isDraft and .tagName != $tag)`), with
    `set -o pipefail`.
- [ ] **Step 6:** Verify: YAML parses (`python3 -c "import yaml…"`); `grep -n '\${{'` shows
  expressions only in `env:`/`with:` lines; run the prune jq filter on sample data
  (`v0.1.0` draft, `v0.2.0` draft current, `v0.0.9` published, `build-5` draft) → prints
  `v0.1.0` and `build-5` only.
- [ ] **Step 7:** README "Release": one-time setup step 1 also adds
  `gh api -X POST "repos/{owner}/{repo}/environments/release/deployment-branch-policies" -f name='v*' -f type=tag`
  (with a line for owners who already created the environment: run only this command);
  "Build and install": `git tag v0.1.0 && git push origin v0.1.0` (tag a commit already
  pushed to `main`; next versions increase the number), draft named `v0.1.0`, APK
  `unfinished-v0.1.0.apk`, `gh release download v0.1.0 -p '*.apk'`; a failed build is re-run
  from the *Actions* tab.
- [ ] **Step 8:** Spec `2026-12-04-ci-release-signing-design.md`: add under *Trigger* a line
  `Superseded by [release on tag](2026-12-05-release-on-tag-design.md).`
- [ ] **Step 9:** `tool/check.sh` → exit 0.
- [ ] **Step 10:** Commit `ci: start the release build from version tags`.
- [ ] **Step 11 (owner):** add the tag policy, push, then `git tag v0.1.0 && git push origin v0.1.0`.
