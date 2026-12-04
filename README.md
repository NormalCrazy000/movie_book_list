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

## Release key

Release builds are signed with **your** key and fail without it. Create it once:

```sh
mkdir -p ~/.android-keys
keytool -genkey -v -keystore ~/.android-keys/unfinished.jks \
  -keyalg RSA -keysize 2048 -validity 10000 -alias unfinished
```

Then create `android/key.properties` (git-ignored):

```properties
storeFile=/home/<you>/.android-keys/unfinished.jks
storePassword=<store password>
keyAlias=unfinished
keyPassword=<key password>
```

**Keep an offline copy of the keystore and both passwords** (e.g. a USB stick and a
password manager). Updates only install over the app if they are signed with the
same key: if you lose it, you must uninstall the app, and with it your list.

## Install on the phone

1. On the phone, enable *Developer options* → *USB debugging*, and connect it.
2. Run:

```sh
flutter build apk --release
flutter install --release
```

Run the same two commands to update: the list is kept.
