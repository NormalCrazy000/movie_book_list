# Troubleshooting

> **English** · [Italiano](troubleshooting.it.md)

| Symptom | Cause | Fix |
| --- | --- | --- |
| "App not installed" / "package conflicts" when updating | The installed app was signed with another key (e.g. a debug build, or a lost release key) | Export to CSV, uninstall, install the new APK, import. Debug builds have the id `….debug` and never conflict |
| The *About* screen shows an error instead of the SQLite version | The database file could not be opened | Restart the app; if it persists, export what you can and reinstall. Report it with the version shown |
| CI `dart` job: "generated files are stale" | `*.g.dart`, `lib/ui/l10n/gen/` or `drift_schemas/` not regenerated | `flutter gen-l10n && dart run build_runner build --delete-conflicting-outputs`, commit |
| CI `android` job: privacy manifest fails | A new plugin added the `INTERNET` permission or enabled backup | Remove the plugin, or (only with an ADR) override the permission with `tools:node="remove"` |
| `commit-title` fails | The PR title is not a Conventional Commit | Rename the PR, e.g. `feat(list): filter by status` |
| Local `flutter pub get` complains about the Flutter version | Local Flutter differs from `environment: flutter:` in `pubspec.yaml` | Upgrade Flutter to that version |
