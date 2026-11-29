# Configuration

> **English** · [Italiano](configuration.it.md)

The app has **no runtime configuration** and no settings file: nothing to configure on
the phone. Everything below is used only at **build time**.

## Build-time environment variables

Read by [`android/app/build.gradle.kts`](../../android/app/build.gradle.kts) for release
signing. Locally they can come from a git-ignored `android/key.properties` instead
(keys `storeFile`, `storePassword`, `keyAlias`, `keyPassword`). Without them, release
builds are signed with the debug key (good for checks, not installable over a real
release).

| Variable | Meaning | Required | Secret |
| --- | --- | --- | --- |
| `ANDROID_KEYSTORE_PATH` | Path of the release keystore file (`.jks`) | for signed releases | no (the file is) |
| `ANDROID_KEYSTORE_PASSWORD` | Keystore password | for signed releases | yes |
| `ANDROID_KEY_ALIAS` | Alias of the signing key | for signed releases | no |
| `ANDROID_KEY_PASSWORD` | Password of the signing key | for signed releases | yes |

## GitHub Actions secrets

Set once by the owner (Settings → Secrets and variables → Actions), see the
[runbook](runbook.md).

| Secret | Used by | Content |
| --- | --- | --- |
| `ANDROID_KEYSTORE_BASE64` | `release.yml` | The release keystore, base64-encoded |
| `ANDROID_KEYSTORE_PASSWORD` | `release.yml` | Keystore password |
| `ANDROID_KEY_ALIAS` | `release.yml` | Key alias |
| `ANDROID_KEY_PASSWORD` | `release.yml` | Key password |
| `RELEASE_PLEASE_TOKEN` | `release.yml` | Fine-grained token: this repo only, *Contents* and *Pull requests* read/write |

## Build options

| Option | Where | Meaning |
| --- | --- | --- |
| `version:` | [`pubspec.yaml`](../../pubspec.yaml) | App version (SemVer), updated by release-please only |
| `--build-number` | `release.yml` | Android `versionCode` = `MAJOR*10000 + MINOR*100 + PATCH` |
| `applicationIdSuffix ".debug"` | `build.gradle.kts` | Debug builds install next to the release app |
