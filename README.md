# movie_book_list

> **English** · [Italiano](README.it.md)

A personal, offline Android app to track the manga, anime, films, TV series and books
you have finished, are following or want to start. No account, no network: data stays
on the phone and moves only through CSV export/import.

## Prerequisites

- Flutter **3.50.1** (the version in [`pubspec.yaml`](pubspec.yaml)), with the Android
  SDK and JDK 21 (`flutter doctor` should be green for Android).
- Once per clone, enable the git hooks: `git config core.hooksPath .githooks`.

## Run

```sh
flutter pub get
flutter run            # on a connected phone or emulator (debug build, id ….debug)
```

## Check

```sh
tool/check.sh                         # format, codegen, analyze, tests, coverage, docs
tool/check.sh --android --licenses    # + release APK, privacy manifest, Android Lint, licences
```

All commands, and the gates that run only in CI: [AGENTS.md](AGENTS.md).

## Install a release

Download the APK from the latest GitHub Release and open it on the phone:
[runbook](docs/operations/runbook.md).

## More

- Documentation: [docs/](docs/README.md)
- Planned work: [TODO.md](TODO.md)
- Changes per version: [CHANGELOG.md](CHANGELOG.md)

Licence: none. All rights reserved ([ADR 0003](docs/adr/0003-project-licence.md)).
