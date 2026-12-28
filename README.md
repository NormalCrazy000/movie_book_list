# Unfinished

A personal Android app that answers one question: **what have I left half-way, and
where did I stop?** It tracks manga (volume), TV series (season and episode), books
(optional page) and films (optional minute). A second list keeps things you want to
start, each with a free-text note. A manga on either list can also keep the volumes you
still have to buy: type one (`7`) or a range (`5-9`) on its screen, and its row shows
`To buy: 3, 7, 12`. The *To buy* tab gathers them for every manga: tap a volume to
mark it as bought. Finished titles are deleted: there is no history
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

### Gradle checksums

Gradle checks every downloaded build dependency (Android Gradle plugin, Kotlin,
Flutter engine, …) against `android/gradle/verification-metadata.xml`, and the Gradle
distribution against `distributionSha256Sum` in
`android/gradle/wrapper/gradle-wrapper.properties`. After changing Flutter, a Gradle
plugin or a package with Android code, the build fails with a verification error until
you regenerate the list. A release build needs a key, so use a throwaway one:

```sh
d=$(mktemp -d)
keytool -genkey -keystore "$d/t.jks" -storepass throwaway -keypass throwaway \
  -alias t -keyalg RSA -validity 1 -dname CN=throwaway
flutter build apk --debug   # creates android/gradlew
(cd android && ANDROID_KEYSTORE_PATH="$d/t.jks" ANDROID_KEYSTORE_PASSWORD=throwaway \
  ANDROID_KEY_ALIAS=t ANDROID_KEY_PASSWORD=throwaway \
  ./gradlew --write-verification-metadata sha256 \
  -Ptarget-platform=android-arm,android-arm64,android-x64 assembleRelease assembleDebug)
rm -rf "$d"
```

Read the diff before committing it: new entries should only be the dependencies you
changed. For a new Gradle version, take `distributionSha256Sum` from
`https://services.gradle.org/distributions/gradle-X.Y-all.zip.sha256`.

## Release

Release APKs are signed **only on GitHub**, by the `release` workflow, which starts when
you push a version tag. The key is kept in the secrets of the `release` environment; it
is never in this folder, and release builds cannot be made locally
(`flutter build apk --release` fails on purpose). Designs:
[signing on GitHub](docs/superpowers/specs/2026-12-04-ci-release-signing-design.md),
[release on tag](docs/superpowers/specs/2026-12-05-release-on-tag-design.md).

### One-time setup

Run from this folder, signed in with `gh`.

1. Create the `release` environment, usable only from `main` and from `v*` tags
   (if you already created it before tags were used, run only the last command):

   ```sh
   gh api -X PUT "repos/{owner}/{repo}/environments/release" \
     -F 'deployment_branch_policy[protected_branches]=false' \
     -F 'deployment_branch_policy[custom_branch_policies]=true'
   gh api -X POST "repos/{owner}/{repo}/environments/release/deployment-branch-policies" \
     -f name=main
   gh api -X POST "repos/{owner}/{repo}/environments/release/deployment-branch-policies" \
     -f name='v*' -f type=tag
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

1. On a clean `main`, release the snapshot version in `pubspec.yaml` and push:

   ```sh
   tool/release.sh                 # e.g. 0.1.0-SNAPSHOT: tags v0.1.0, then 0.1.1-SNAPSHOT
   git push --atomic origin main v0.1.0   # both or neither
   ```

   The script commits `release: v0.1.0`, tags it, and commits the next snapshot; it
   never pushes. It bumps the last number: for `0.2.0`, first set `pubspec.yaml` to
   `version: 0.2.0-SNAPSHOT` and commit. Tags must be `vX.Y.Z` on commits of
   `main`: any other tag is refused before the key is used. The workflow runs the
   checks, signs the APK, checks its final manifest (no INTERNET, not debuggable,
   backup on) and attaches it to a **draft** release `v0.1.0`, visible only
   to you; older drafts are deleted. If a build fails, re-run it from the *Actions* tab.
2. Install it, either:
   - on the phone: open the repository's *Releases* page on GitHub (signed in),
     download `unfinished-v0.1.0.apk` from the draft and open it (allow installs from
     that app once); or
   - over USB (phone with *USB debugging* on):

     ```sh
     gh release download v0.1.0 -p '*.apk'
     adb install -r unfinished-v0.1.0.apk
     ```

Updating is the same with a higher version tag. The list is kept.

## Vulnerability checks

[OSV-Scanner](https://google.github.io/osv-scanner/) and [Trivy](https://trivy.dev) look for known vulnerabilities in the dependencies. They only report: whether to update is your decision.

- **On every commit**, on your computer: a warning, the commit goes on. Enable it once per clone with `git config core.hooksPath .githooks`.
- **On every push and every day**, on GitHub: the check turns red for any vulnerability.
- **By hand**: `scripts/vuln_scan.sh`, or `scripts/vuln_scan.sh --gradle` for the libraries that Gradle resolves (slower).

New versions wait: Dependabot proposes them only when they are at least 7 days old. Its security updates do not wait, if they are enabled in the repository settings.

To accept a vulnerability, list it in `osv-scanner.toml` and in `.trivyignore.yaml`, with the reason and an expiry date.

## License

[MIT](LICENSE) © 2026 NormalCrazy000
