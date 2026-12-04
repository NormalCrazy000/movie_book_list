# Release Signing on GitHub Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Release APKs are signed only by a manual GitHub workflow from environment secrets and delivered as a draft release; no key material in the project folder.

**Architecture:** Gradle reads the release signing values only from four environment
variables. A new `release` workflow (manual, `main` only, environment `release`) runs
the checks, decodes the keystore into `$RUNNER_TEMP`, builds, deletes the keystore,
publishes a draft release `build-<run number>` and prunes older `build-*` drafts.

**Tech Stack:** Gradle Kotlin DSL, GitHub Actions, `gh` CLI (preinstalled on runners).

**Spec:** `docs/superpowers/specs/2026-12-04-ci-release-signing-design.md`

## Global Constraints

- Env var names exactly: `ANDROID_KEYSTORE_PATH`, `ANDROID_KEYSTORE_PASSWORD`,
  `ANDROID_KEY_ALIAS`, `ANDROID_KEY_PASSWORD` (Gradle); secrets exactly:
  `ANDROID_KEYSTORE_BASE64`, `ANDROID_KEYSTORE_PASSWORD`, `ANDROID_KEY_ALIAS`,
  `ANDROID_KEY_PASSWORD`, in environment `release`.
- No `key.properties` support anywhere; no fallback to the debug key for release.
- Workflow: `workflow_dispatch` only; refuses any ref other than `refs/heads/main`;
  actions pinned by SHA (same `actions/checkout` and `subosito/flutter-action` SHAs as
  `.github/workflows/check.yml`); `persist-credentials: false`; secrets reach `run:`
  steps only through `env:` (never `${{ }}` inside a script).
- `versionCode` = `github.run_number` via `--build-number`.
- Agents never create, read or upload the real key, never create the environment or
  secrets, and never push without the owner's go-ahead.
- Docs and commits in English, Conventional Commits with the `Co-Authored-By` trailer.

## Review Focus

1. A secret missing or empty in the environment → the build fails with the README pointer, no unsigned or debug-signed APK is published.
2. Workflow started from a branch other than `main` → refused before any secret is used.
3. Keystore file left on the runner after a failed build → removed by an `if: always()` step.
4. Two runs close together → each publishes its own draft; pruning deletes only older `build-*` drafts, never published releases.
5. Secret values in logs → none echoed; base64 decoded via a file, not printed.

---

### Task 1: Gradle signs release builds only from environment variables

**Files:**
- Modify: `android/app/build.gradle.kts`
- Modify: `README.md` (section "Release key" → replaced in Task 2; here only remove `key.properties` mentions if any break)

**Interfaces:**
- Produces: `flutter build apk --release` succeeds only when the four `ANDROID_*`
  variables are set and the keystore exists; otherwise fails with
  `Missing release signing: set ANDROID_KEYSTORE_PATH, ANDROID_KEYSTORE_PASSWORD, ANDROID_KEY_ALIAS, ANDROID_KEY_PASSWORD (see README "Release")`.

- [ ] **Step 1 (RED):** create a throwaway keystore in `/dev/shm` (`keytool -genkey … -validity 1`),
  export the four `ANDROID_*` variables pointing to it, run `flutter build apk --release`.
  Expected: FAIL with `Missing android/key.properties` (current code ignores env vars).
- [ ] **Step 2:** In `build.gradle.kts` replace the `key.properties` block: read the four
  variables with `System.getenv`, treat blank as missing; create `signingConfigs.release`
  only when all four are present; `taskGraph.whenReady` fails any `*Release*` task of this
  project when they are not, with the message above. Remove `import java.util.Properties`.
- [ ] **Step 3 (GREEN):** same command as Step 1. Expected: `✓ Built …app-release.apk`;
  `apksigner verify --print-certs` (build-tools) shows `CN=throwaway`.
- [ ] **Step 4:** unset the variables, run `flutter build apk --release`. Expected: FAIL with the
  new message. Set only three of them. Expected: same FAIL. Run `flutter build apk --debug`.
  Expected: success.
- [ ] **Step 5:** delete the throwaway keystore; `tool/check.sh` → exit 0.
- [ ] **Step 6:** Commit `build!: sign release builds only from environment variables`
  with footer `BREAKING CHANGE: android/key.properties is no longer read; release builds are signed on GitHub.`

### Task 2: Release workflow and README

**Files:**
- Create: `.github/workflows/release.yml`
- Modify: `README.md` (replace sections "Release key" and "Install on the phone")
- Modify: `docs/superpowers/specs/2026-12-04-unfinished-tracker-design.md` (section *Install*: one line pointing to the new design)

**Interfaces:**
- Consumes: Task 1's env var contract.

Workflow outline (`release.yml`):

```yaml
name: release
on:
  workflow_dispatch:
permissions:
  contents: read
concurrency:
  group: release
  cancel-in-progress: false
jobs:
  build:
    runs-on: ubuntu-latest
    environment: release
    permissions:
      contents: write   # create/delete draft releases
    steps:
      - name: Only from main
        if: github.ref != 'refs/heads/main'
        run: { echo "::error::Run the release workflow from main"; exit 1 }   # as a multi-line run
      - checkout (pinned, persist-credentials: false)
      - flutter-action (pinned, 3.50.1)
      - run: flutter pub get
      - run: tool/check.sh
      - name: Decode keystore
        env: { KEYSTORE_BASE64: secrets.ANDROID_KEYSTORE_BASE64 }
        run: printf '%s' "$KEYSTORE_BASE64" | base64 -d > "$RUNNER_TEMP/release.jks"
      - name: Build
        env: ANDROID_KEYSTORE_PATH=$RUNNER_TEMP/release.jks + the three password/alias secrets
        run: flutter build apk --release --build-number "$GITHUB_RUN_NUMBER"
      - name: Remove keystore
        if: always()
        run: rm -f "$RUNNER_TEMP/release.jks"
      - name: Draft release
        env: { GH_TOKEN: github.token }
        run: |
          tag="build-$GITHUB_RUN_NUMBER"
          cp build/app/outputs/flutter-apk/app-release.apk "unfinished-$tag.apk"
          gh release create "$tag" "unfinished-$tag.apk" --draft --target "$GITHUB_SHA" \
            --title "Unfinished $tag" --notes "Built from $GITHUB_SHA"
          gh release list --json tagName,isDraft --limit 100 \
            --jq ".[] | select(.isDraft and (.tagName | startswith(\"build-\")) and .tagName != \"$tag\") | .tagName" \
            | xargs -r -n1 gh release delete --yes
```

- [ ] **Step 1:** Write `release.yml` as above (real YAML, `${{ secrets.* }}` only inside `env:`).
- [ ] **Step 2: Verify** `python3 -c "import yaml,sys; yaml.safe_load(open('.github/workflows/release.yml'))"`
  → no error; `grep -n '\${{' .github/workflows/release.yml` shows expressions only in
  `if:`/`env:` lines. If `actionlint` or `zizmor` is installed, run it → no findings.
- [ ] **Step 3:** README: replace "Release key" and "Install on the phone" with:
  **One-time setup** (owner) —
  1. create the environment: `gh api -X PUT repos/{owner}/{repo}/environments/release -F 'deployment_branch_policy[protected_branches]=false' -F 'deployment_branch_policy[custom_branch_policies]=true'`
     then `gh api -X POST repos/{owner}/{repo}/environments/release/deployment-branch-policies -f name=main`;
  2. `d=$(mktemp -d -p /dev/shm)`, `keytool -genkey -v -keystore "$d/unfinished.jks" -keyalg RSA -keysize 2048 -validity 10000 -alias unfinished`;
  3. `base64 -w0 "$d/unfinished.jks" | gh secret set ANDROID_KEYSTORE_BASE64 --env release`,
     `gh secret set ANDROID_KEYSTORE_PASSWORD --env release` (prompts), same for
     `ANDROID_KEY_ALIAS` (value `unfinished`) and `ANDROID_KEY_PASSWORD`;
  4. copy `"$d/unfinished.jks"` to offline storage, store both passwords in a password manager, `rm -rf "$d"`;
  warning: GitHub secrets cannot be read back — the offline copy is the only backup.
  **Build and install** — `gh workflow run release --ref main` (or Actions tab → release →
  Run workflow); when done, on the phone open the repo's Releases page signed in, download
  the APK from the draft `build-N`, install (allow the browser/GitHub app once);
  or `gh release download build-N -p '*.apk'` + `adb install -r unfinished-build-N.apk`.
  Note: release builds cannot be made locally.
- [ ] **Step 4:** In the unfinished tracker design, *Install* section: add
  `Superseded by [release signing on GitHub](2026-12-04-ci-release-signing-design.md).`
- [ ] **Step 5:** `tool/check.sh` → exit 0.
- [ ] **Step 6:** Commit `ci: build signed release APKs on GitHub as draft releases`.
- [ ] **Step 7 (owner, after push):** one-time setup, then run the workflow once and install.
