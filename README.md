# Unfinished

A personal Android app that answers one question: **what have I left half-way, and
where did I stop?** It tracks manga (volume), TV series (season and episode), books
(optional page) and films (optional minute). A second list keeps things you want to
start, each with a free-text note. Finished titles are deleted: there is no history
and no ratings.

Privacy: the app has no internet permission and no account. The data stays on the
phone; Android Auto Backup copies it to your Google account, so it comes back on a new
phone.

Design: [docs/superpowers/specs/2026-12-04-unfinished-tracker-design.md](docs/superpowers/specs/2026-12-04-unfinished-tracker-design.md).

## Requirements

- Flutter **3.50.1** (pinned in `pubspec.yaml`), with the Android SDK and a JDK
  (`flutter doctor` green for Android).

## Develop

```sh
flutter pub get
flutter run                 # debug build on a connected phone or emulator
tool/check.sh               # format, analyze, tests, manifest privacy check
```

Once per clone, enable the pre-commit hook (it runs `tool/check.sh`):

```sh
git config core.hooksPath .githooks
```

GitHub Actions runs the same `tool/check.sh` on every push and pull request.

Debug builds install as `dev.normalcrazy.unfinished.debug`, next to the real app,
so they never touch your list.

### Database changes

The database uses [Drift](https://drift.simonbinder.eu/). After changing a table:

1. bump `schemaVersion` in `lib/data/app_database.dart` and write the migration;
2. regenerate code: `dart run build_runner build --delete-conflicting-outputs`;
3. snapshot the schema: `dart run drift_dev make-migrations`;
4. add a migration test under `test/data/migrations/`. Never drop user data.

## Release

Release APKs are signed **only on GitHub**, by the manual `release` workflow, with a key
kept in the secrets of the `release` environment. The key is never in this folder, and
release builds cannot be made locally (`flutter build apk --release` fails on purpose).
Design: [docs/superpowers/specs/2026-12-04-ci-release-signing-design.md](docs/superpowers/specs/2026-12-04-ci-release-signing-design.md).

### One-time setup

Run from this folder, signed in with `gh`.

1. Create the `release` environment, usable only from `main`:

   ```sh
   gh api -X PUT "repos/{owner}/{repo}/environments/release" \
     -F 'deployment_branch_policy[protected_branches]=false' \
     -F 'deployment_branch_policy[custom_branch_policies]=true'
   gh api -X POST "repos/{owner}/{repo}/environments/release/deployment-branch-policies" \
     -f name=main
   ```

2. **If you already have a key** (for example `~/.android-keys/unfinished.jks` from
   an earlier local setup) **and the app signed with it is on your phone, reuse that
   key**: move it into a RAM-only folder and skip `keytool`. A new key cannot update
   the installed app: you would have to uninstall it and lose your list.

   ```sh
   d=$(mktemp -d -p /dev/shm)
   mv ~/.android-keys/unfinished.jks "$d/unfinished.jks"
   ```

   Otherwise create a new key there (alias `unfinished`; it never touches the disk):

   ```sh
   d=$(mktemp -d -p /dev/shm)
   keytool -genkey -v -keystore "$d/unfinished.jks" \
     -keyalg RSA -keysize 2048 -validity 10000 -alias unfinished
   ```

3. Upload the key and its password. `keytool` asks for **one** password (the keystore
   and the key share it), so enter that same password for both password secrets.
   Each `gh secret set` without input prompts for the value; for a reused key, use
   the alias and passwords it was created with.

   ```sh
   base64 -w0 "$d/unfinished.jks" | gh secret set ANDROID_KEYSTORE_BASE64 --env release
   gh secret set ANDROID_KEYSTORE_PASSWORD --env release
   gh secret set ANDROID_KEY_ALIAS --env release --body unfinished
   gh secret set ANDROID_KEY_PASSWORD --env release
   ```

4. Copy `"$d/unfinished.jks"` to offline storage (e.g. a USB stick), put the password
   in a password manager, then delete the key from the laptop:
   `rm -rf "$d"`, and if they exist, `rm -rf ~/.android-keys` and
   `rm -f android/key.properties` (left over from the earlier local setup).

**GitHub secrets cannot be read back: the offline copy is the only backup.** Updates
only install over the app if they are signed with the same key; if the key is lost
you must uninstall the app, and with it your list.

### Build and install

1. Start a build: `gh workflow run release --ref main` (or *Actions* → *release* →
   *Run workflow*). It runs the checks, then signs the APK and attaches it to a
   **draft** release `build-N`, visible only to you. Older build drafts are deleted.
2. Install it, either:
   - on the phone: open the repository's *Releases* page on GitHub (signed in),
     download `unfinished-build-N.apk` from the draft and open it (allow installs from
     that app once); or
   - over USB (phone with *USB debugging* on):

     ```sh
     gh release download build-N -p '*.apk'
     adb install -r unfinished-build-N.apk
     ```

Updating is the same: run the workflow again and install the new APK. The list is kept.
