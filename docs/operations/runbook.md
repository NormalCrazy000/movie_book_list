# Runbook

> **English** · [Italiano](runbook.it.md)

## One-time setup: the release signing key

The same key must sign **every** release, forever: Android refuses an update signed
with a different key. Losing it means uninstalling the app (export to CSV first).

1. Create the keystore on your own machine, outside the repository:

   ```sh
   keytool -genkeypair -v -keystore ~/movie_book_list-release.jks \
     -keyalg RSA -keysize 4096 -validity 36500 -alias release
   ```

2. **Back it up offline** (e.g. an encrypted USB stick and a password manager entry
   with the passwords). It never goes into git.
3. Store it in the repository secrets:

   ```sh
   base64 -w0 ~/movie_book_list-release.jks | gh secret set ANDROID_KEYSTORE_BASE64
   gh secret set ANDROID_KEYSTORE_PASSWORD
   gh secret set ANDROID_KEY_ALIAS --body release
   gh secret set ANDROID_KEY_PASSWORD
   ```

## One-time setup: the release-please token

A PR opened with the default `GITHUB_TOKEN` does not start the CI workflows, so
release-please needs its own token.

1. GitHub → Settings → Developer settings → Fine-grained tokens → *Generate new token*:
   repository access *Only select repositories* → this repo; permissions *Contents:
   Read and write*, *Pull requests: Read and write*; expiry of your choice (put a
   reminder in [TODO.md](../../TODO.md)).
2. `gh secret set RELEASE_PLEASE_TOKEN` and paste it.

## Cutting a release

1. Work lands on `main` through PRs with Conventional Commit titles (`feat: …`,
   `fix: …`).
2. release-please keeps a PR *chore: release X.Y.Z* open with the version and the
   changelog. The end-to-end tests run on it.
3. When you want a release, **you** review and merge that PR. Agents never do.
4. `release.yml` tags `vX.Y.Z`, creates the GitHub Release and attaches
   `movie_book_list-X.Y.Z.apk` and `SHA256SUMS.txt`.

Dry run without publishing: Actions → *release* → *Run workflow* (builds and signs the
APK, uploads nothing).

## Installing or updating on the phone

1. Download the APK and `SHA256SUMS.txt` from the GitHub Release.
2. Optional: check it, `sha256sum -c SHA256SUMS.txt`.
3. Open the APK on the phone (allow *install unknown apps* for the browser or file
   manager the first time). Updates install over the existing app and keep the data.

## Backup and restore

Android backup is disabled on purpose (privacy). The backup is the **CSV export**
(feature still to build): export before changing phone or uninstalling, import on the
new install.

## Health

The *About* screen shows the version and the SQLite version: if it shows a version, the
database opened correctly.
