# Release signing on GitHub — design (small change)

Date: 2026-12-04 · Status: approved, implemented ·
Changes: [unfinished tracker design](2026-12-04-unfinished-tracker-design.md), section *Install*.

## Intent

The owner does not want the release key or its passwords anywhere in the project
folder, not even in git-ignored files. Release APKs are therefore signed **only on
GitHub**, from repository secrets; the laptop never holds the key after creating it once.

## Goals / non-goals / anti-goals

- Goal: a signed release APK, built by GitHub on demand, that only the owner can download.
- Goal: no key material in the repo folder; `android/key.properties` disappears.
- Non-goal: publishing the app (Play Store, public releases), automatic releases on push.
- Anti-goal: the key in two places that both need protecting (no local signing path).

## Approaches

- **A. Sign on GitHub with secrets — chosen by the owner.**
- B. Local signing with the key moved to `~/.android-keys` — rejected: the key would stay
  on the laptop.
- A + B together — rejected: two places to protect.

## Design

- **Trigger:** manual only (`workflow_dispatch`), workflow `release`, runnable only on `main`.
  Superseded by [release on tag](2026-12-05-release-on-tag-design.md).
- **Secrets** in a GitHub *environment* named `release`, restricted to the `main` branch:
  `ANDROID_KEYSTORE_BASE64`, `ANDROID_KEYSTORE_PASSWORD`, `ANDROID_KEY_ALIAS`,
  `ANDROID_KEY_PASSWORD`. Fork pull requests never get them.
- **Job:** checkout → Flutter 3.50.1 → `tool/check.sh` → decode the keystore into
  `$RUNNER_TEMP` → `flutter build apk --release --build-number=<run number>` → delete
  the keystore → create a **draft** GitHub release `build-<run number>` with the APK
  attached. Drafts are visible only to people with write access, although the repo is
  public.
- **Gradle:** release signing reads only the four `ANDROID_*` environment variables
  (keystore path instead of base64). If any is missing, a release build fails with a
  message pointing to the README. `key.properties` support is removed. Debug builds are
  unchanged (`.debug` suffix, debug key).
- **Version:** `versionCode` = workflow run number, so every build installs over the
  previous one; `versionName` stays from `pubspec.yaml`.
- **Key creation (owner, once):** README gives commands that create the keystore in a
  RAM-only temporary folder (`/dev/shm`), upload it and the passwords with
  `gh secret set --env release`, copy it to offline storage, then delete it.
  Agents never create, read or upload the key.
- **Install:** on the phone, open the draft release on GitHub, download the APK and
  install it (allow installs from that app once); or `gh release download build-<n>`
  and `adb install -r`. Updating = run the workflow again and install the new APK.
- **Old drafts:** each run deletes earlier `build-*` drafts, so only the latest stays.

## Designer's calls (owner may override)

- Draft release instead of a workflow artifact: artifacts of public repos are
  downloadable by any signed-in GitHub user; drafts are not.
- Run number as `versionCode`; environment restricted to `main`; old drafts pruned.

## Left to the builder

Exact workflow step names; how Gradle reports missing variables; README wording.
