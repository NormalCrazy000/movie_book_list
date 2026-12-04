# Unfinished Tracker Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** An offline Android app, "Unfinished", that lists manga, series, books and films
in progress (with where you stopped) and to start (with a free-text note).

**Architecture:** Three small folders: `lib/domain` (pure Dart entry model and rules),
`lib/data` (Drift SQLite database + `EntryRepository`), `lib/ui` (Material 3 screens
that talk to the repository directly, using Drift streams and `StatefulWidget`s; no
state-management package). `lib/main.dart` opens the database and starts the app.

**Tech Stack:** Flutter 3.50.1, Dart 3.14, Drift 2.35 + `sqlite3` 3.x, Material
(`package:material_ui/material_ui.dart`, as `flutter create` generates on 3.50).

**Spec:** `docs/superpowers/specs/2026-12-04-unfinished-tracker-design.md`

## Global Constraints

- Android only; `applicationId` / namespace `dev.normalcrazy.unfinished`; app label
  `Unfinished`; Dart package name `unfinished`.
- Everything in English: code, comments, UI strings, README, commit messages
  (Conventional Commits, each ending with the `Co-Authored-By` trailer in use).
- No network: no `INTERNET` permission in `android/app/src/main/AndroidManifest.xml`,
  no networking package, no analytics or crash reporting. Never log titles or notes.
- Android Auto Backup stays enabled: never set `android:allowBackup="false"`.
- Dependencies limited to: `drift: 2.35.4`, `sqlite3: 3.9.2`, `path_provider: 2.1.6`,
  `material_ui` (version `flutter create` pins), dev: `drift_dev: 2.35.3`,
  `build_runner: 2.17.1`, `flutter_lints: 6.0.0`. Exact versions, no carets.
- Light process: `tool/check.sh` (format check, analyze, test, manifest check), a
  pre-commit hook running it, one GitHub Actions workflow running it. Nothing else.
- Release builds must be signed with the owner's key from git-ignored
  `android/key.properties`; a release build without it **fails** (never falls back to
  the debug key).

## Review Focus

1. Title of only spaces → rejected with "Enter a title" (Task 2 `problems`, Task 5 form test).
2. `0`, negative or empty number in a required stop field → rejected, nothing saved (Task 2, Task 5).
3. Changing the type of an entry after typing numbers (e.g. manga vol. 7 → film) →
   only the new type's fields are stored (Task 2 `normalized`, Task 3 save test).
4. Tapping `+1` several times quickly → every tap counts (Task 3 atomic `increment`).
5. Very long title or note → list row ellipsizes, no overflow error (Task 4 widget test).

---

### Task 1: Scaffold, checks and hook

**Files:**
- Create (via `flutter create`): `pubspec.yaml`, `lib/main.dart`, `android/**`, `analysis_options.yaml`, `.gitignore`
- Create: `tool/check.sh`, `.githooks/pre-commit`, `.github/workflows/check.yml`, `test/smoke_test.dart`
- Delete: `test/widget_test.dart` (generated counter test)

**Interfaces:**
- Produces: package `unfinished`; `tool/check.sh` (exit 0 = all green) used by every later task.

- [ ] **Step 1:** In the repo root run
  `flutter create --platforms=android --org dev.normalcrazy --project-name unfinished --description "Track what you left half-way." .`
  Expected: `android/app/build.gradle.kts` has `applicationId = "dev.normalcrazy.unfinished"`.
- [ ] **Step 2:** Set `android:label="Unfinished"` in `android/app/src/main/AndroidManifest.xml`;
  confirm the main manifest has no `INTERNET` permission and no `allowBackup="false"`.
- [ ] **Step 3:** In `pubspec.yaml`: `version: 0.1.0+1`, `environment: flutter: 3.50.1`, add the
  exact dependency versions from Global Constraints (`flutter pub add` then remove carets),
  `flutter pub get`.
- [ ] **Step 4:** Replace `lib/main.dart` with a minimal `MaterialApp(title: 'Unfinished', home: Scaffold(body: Center(child: Text('Unfinished'))))`
  (replaced in Task 4) and write `test/smoke_test.dart`:

```dart
testWidgets('app starts', (tester) async {
  await tester.pumpWidget(const UnfinishedApp());
  expect(find.text('Unfinished'), findsOneWidget);
});
```

  (`UnfinishedApp` is a `StatelessWidget` in `lib/main.dart` for now.)
- [ ] **Step 5:** Write `tool/check.sh` (`set -euo pipefail`), running in order:
  `dart format --output=none --set-exit-if-changed lib test tool`,
  `flutter analyze --fatal-infos`, `flutter test`, then
  `! grep -q 'android.permission.INTERNET' android/app/src/main/AndroidManifest.xml`
  and `! grep -q 'allowBackup="false"' android/app/src/main/AndroidManifest.xml`
  with a clear message on failure. `chmod +x`.
- [ ] **Step 6:** `.githooks/pre-commit` runs `tool/check.sh`; `chmod +x`; run
  `git config core.hooksPath .githooks`.
- [ ] **Step 7:** `.github/workflows/check.yml`: on `push` and `pull_request`, ubuntu-latest,
  `permissions: contents: read`, `actions/checkout` (`persist-credentials: false`),
  `subosito/flutter-action` with `flutter-version: 3.50.1`, then `flutter pub get` and `tool/check.sh`.
  Pin both actions to a full commit SHA with the tag in a comment.
- [ ] **Step 8:** Run `tool/check.sh`. Expected: exit 0, 1 test passed.
- [ ] **Step 9:** Commit `build: scaffold the Unfinished Flutter app with checks`.

### Task 2: Entry domain model

**Files:**
- Create: `lib/domain/entry.dart`
- Test: `test/domain/entry_test.dart`

**Interfaces:**
- Produces (all in `package:unfinished/domain/entry.dart`):

```dart
enum MediaType { manga, series, book, film }
enum EntryStatus { toStart, inProgress }
enum EntryProblem { emptyTitle, missingVolume, missingSeason, missingEpisode, numberTooSmall }

final class Entry {
  const Entry({this.id, required this.type, required this.title, required this.status,
      this.volume, this.season, this.episode, this.page, this.minute, this.note,
      this.createdAt, this.updatedAt});
  final int? id; final MediaType type; final String title; final EntryStatus status;
  final int? volume, season, episode, page, minute; final String? note;
  final DateTime? createdAt, updatedAt;
  Entry normalized();          // see rules below
  Set<EntryProblem> problems(); // checks normalized(); empty set = valid
  Entry started();             // toStart -> inProgress with defaults
  Entry incremented();         // manga volume+1, series episode+1; StateError otherwise
  Entry nextSeason();          // series only: season+1, episode=1; StateError otherwise
  String? get stopPointLabel;  // null when there is nothing to show
}
String formatMinute(int minutes); // 72 -> "1:12", 5 -> "0:05", 125 -> "2:05"
```

  `Entry` has value equality (`==`/`hashCode` over all fields) and a `copyWith`.

Rules:
- `normalized()`: trims title; `note` trimmed, empty → `null`; keeps only the stop fields
  of its type (manga: volume; series: season, episode; book: page; film: minute);
  when `status == toStart` clears all stop fields.
- `problems()` (on the normalized entry): `emptyTitle` if title empty; when in progress:
  manga without volume → `missingVolume`; series without season → `missingSeason`,
  without episode → `missingEpisode`; any volume/season/episode/page < 1 or minute < 0
  → `numberTooSmall`.
- `started()`: status `inProgress`; manga volume 1, series S1 E1 when missing; book/film unchanged.
- `stopPointLabel`: manga `Vol. 54`, series `S2 E5`, book `p. 212`, film `formatMinute(m)`;
  `null` for to-start entries or when the optional field is empty.

- [ ] **Step 1: Write the failing tests** in `test/domain/entry_test.dart`, at least:

```dart
const manga = Entry(type: MediaType.manga, title: 'One Piece', status: EntryStatus.inProgress, volume: 54);
test('normalized trims title and drops empty note', () {
  final e = manga.copyWith(title: '  One Piece ', note: '   ').normalized();
  expect(e.title, 'One Piece'); expect(e.note, isNull);
});
test('normalized keeps only fields of the type', () {
  final e = manga.copyWith(type: MediaType.film, minute: 30).normalized();
  expect(e.volume, isNull); expect(e.minute, 30);
});
test('normalized clears stop fields when to start', () {
  expect(manga.copyWith(status: EntryStatus.toStart).normalized().volume, isNull);
});
test('blank title is a problem', () {
  expect(manga.copyWith(title: '   ').problems(), {EntryProblem.emptyTitle});
});
test('in-progress series needs season and episode', () {
  const s = Entry(type: MediaType.series, title: 'Severance', status: EntryStatus.inProgress);
  expect(s.problems(), {EntryProblem.missingSeason, EntryProblem.missingEpisode});
});
test('zero volume and negative minute are too small', () {
  expect(manga.copyWith(volume: 0).problems(), {EntryProblem.numberTooSmall});
  const f = Entry(type: MediaType.film, title: 'Dune', status: EntryStatus.inProgress, minute: -1);
  expect(f.problems(), {EntryProblem.numberTooSmall});
});
test('book and film need no stop point', () {
  const b = Entry(type: MediaType.book, title: 'Dune', status: EntryStatus.inProgress);
  expect(b.problems(), isEmpty); expect(b.stopPointLabel, isNull);
});
test('started sets defaults', () {
  const s = Entry(type: MediaType.series, title: 'X', status: EntryStatus.toStart);
  final st = s.started();
  expect((st.status, st.season, st.episode), (EntryStatus.inProgress, 1, 1));
});
test('incremented and nextSeason', () {
  expect(manga.incremented().volume, 55);
  const s = Entry(type: MediaType.series, title: 'X', status: EntryStatus.inProgress, season: 2, episode: 9);
  expect(s.incremented().episode, 10);
  expect((s.nextSeason().season, s.nextSeason().episode), (3, 1));
  expect(() => manga.nextSeason(), throwsStateError);
});
test('labels', () {
  expect(manga.stopPointLabel, 'Vol. 54');
  expect(const Entry(type: MediaType.series, title: 'X', status: EntryStatus.inProgress, season: 2, episode: 5).stopPointLabel, 'S2 E5');
  expect(const Entry(type: MediaType.book, title: 'X', status: EntryStatus.inProgress, page: 212).stopPointLabel, 'p. 212');
  expect(formatMinute(72), '1:12'); expect(formatMinute(5), '0:05'); expect(formatMinute(0), '0:00');
});
```

- [ ] **Step 2:** Run `flutter test test/domain`. Expected: FAIL (library missing).
- [ ] **Step 3:** Implement `lib/domain/entry.dart` per the interface and rules (imports only `dart:` libraries).
- [ ] **Step 4:** Run `flutter test test/domain`. Expected: all PASS. Then `tool/check.sh` green.
- [ ] **Step 5:** Commit `feat: entry model with stop-point rules`.

### Task 3: Database and repository

**Files:**
- Create: `lib/data/app_database.dart` (+ generated `app_database.g.dart`, committed), `lib/data/entry_repository.dart`, `build.yaml`
- Create (generated): `drift_schemas/app_database/drift_schema_v1.json`
- Test: `test/data/entry_repository_test.dart`, `test/helpers/test_database.dart`

**Interfaces:**
- Consumes: `Entry`, `MediaType`, `EntryStatus`, `EntryProblem` (Task 2).
- Produces:

```dart
// lib/data/app_database.dart
@DriftDatabase(tables: [Entries])
final class AppDatabase extends _$AppDatabase {
  AppDatabase(super.executor);
  static Future<AppDatabase> open(); // file 'unfinished.sqlite' in getApplicationSupportDirectory()
  @override int get schemaVersion => 1;
}
// lib/data/entry_repository.dart
final class EntryRepository {
  EntryRepository(AppDatabase db, {DateTime Function()? now}); // default DateTime.now
  Stream<List<Entry>> watch(EntryStatus status); // updatedAt desc, then id desc
  Future<Entry> add(Entry entry);    // normalizes; ArgumentError if problems(); sets id/createdAt/updatedAt
  Future<void> save(Entry entry);    // normalizes; ArgumentError if problems() or id null; bumps updatedAt
  Future<void> increment(int id);    // single SQL UPDATE (volume = volume + 1 / episode = episode + 1), bumps updatedAt
  Future<Entry?> remove(int id);     // deletes, returns what was removed
  Future<void> restore(Entry entry); // re-inserts with same id and timestamps
}
// test/helpers/test_database.dart
AppDatabase testDatabase(); // AppDatabase(DatabaseConnection(NativeDatabase.memory(), closeStreamsSynchronously: true))
```

  Table `entries`: `id` autoincrement; `type`, `status` as `textEnum`; `title` text;
  `volume`, `season`, `episode`, `page`, `minute` nullable int; `note` nullable text;
  `createdAt`, `updatedAt` datetime. `build.yaml`: `databases: app_database: lib/data/app_database.dart`,
  `schema_dir: drift_schemas/`, `test_dir: test/data/migrations/`,
  `store_date_time_values_as_text: false`.

- [ ] **Step 1: Write failing tests** (fake clock that advances 1 minute per call):

```dart
test('add then watch returns the entry, newest first', ...);   // two adds -> second first
test('add rejects a blank title', () async {
  await expectLater(repo.add(manga.copyWith(title: ' ')), throwsArgumentError);
});
test('save stores only the fields of the new type', () async {
  final e = await repo.add(manga);                         // volume 54
  await repo.save(e.copyWith(type: MediaType.film, minute: 30));
  final got = (await repo.watch(EntryStatus.inProgress).first).single;
  expect((got.volume, got.minute), (null, 30));
});
test('increment counts every call', () async {
  final e = await repo.add(manga);
  await Future.wait([repo.increment(e.id!), repo.increment(e.id!), repo.increment(e.id!)]);
  expect((await repo.watch(EntryStatus.inProgress).first).single.volume, 57);
});
test('increment moves the entry to the top', ...);
test('remove then restore gives back the same entry', () async {
  final e = await repo.add(manga);
  final removed = await repo.remove(e.id!);
  expect(await repo.watch(EntryStatus.inProgress).first, isEmpty);
  await repo.restore(removed!);
  expect((await repo.watch(EntryStatus.inProgress).first).single, removed);
});
test('watch separates the two lists', ...);
```

- [ ] **Step 2:** Run `flutter test test/data`. Expected: FAIL (missing library).
- [ ] **Step 3:** Implement table, `AppDatabase`, `EntryRepository`; write `build.yaml`.
- [ ] **Step 4:** Run `dart run build_runner build --delete-conflicting-outputs`, then
  `dart run drift_dev make-migrations`. Expected: `drift_schemas/app_database/drift_schema_v1.json` exists.
- [ ] **Step 5:** Run `flutter test test/data`, then `tool/check.sh`. Expected: all PASS / exit 0.
- [ ] **Step 6:** Commit `feat: store entries in SQLite with Drift`.

### Task 4: Home screen with tabs, filters and +1

**Files:**
- Create: `lib/ui/app.dart`, `lib/ui/home_screen.dart`, `lib/ui/entry_tile.dart`
- Modify: `lib/main.dart` (open DB, `runApp(UnfinishedApp(repository: ...))`), `test/smoke_test.dart` (use `testDatabase()`)
- Test: `test/ui/home_screen_test.dart`

**Interfaces:**
- Consumes: `EntryRepository`, `testDatabase()` (Task 3); `Entry.stopPointLabel` (Task 2).
- Produces: `UnfinishedApp({required EntryRepository repository})` (Material 3,
  `ColorScheme.fromSeed`, `themeMode: ThemeMode.system`, light + dark);
  `HomeScreen({required EntryRepository repository})`;
  `EntryTile({required Entry entry, VoidCallback? onIncrement, required VoidCallback onTap})`.
  Task 5 plugs in by: FAB and row tap call `Navigator.push` of
  `EditEntryScreen` (created in Task 5); until then they open nothing.

Exact copy: tabs `In progress`, `To start`; chips `All`, `Manga`, `Series`, `Book`, `Film`
(single select, default `All`, filter applies to the current tab); empty states
`Nothing in progress.` / `Nothing to start.`; FAB tooltip `Add`; `+1` as a `TextButton`
with text `+1`, shown only on in-progress manga and series rows. Row: type icon
(manga `Icons.auto_stories`, series `Icons.tv`, book `Icons.menu_book`, film `Icons.movie`),
title (one line, ellipsis), stop-point label trailing; to-start rows show the note
(one line, ellipsis) as subtitle.

- [ ] **Step 1: Write failing widget tests:**

```dart
testWidgets('shows in-progress entries with their stop point', ...); // 'One Piece', 'Vol. 54'
testWidgets('To start tab shows the note', ...);
testWidgets('Manga chip hides series', ...);
testWidgets('+1 bumps the volume', (tester) async {
  // add manga vol 54, pump, tap find.text('+1'), pumpAndSettle
  expect(find.text('Vol. 55'), findsOneWidget);
});
testWidgets('no +1 on books and films', ...);
testWidgets('empty state', ...); // 'Nothing in progress.'
testWidgets('long title does not overflow', (tester) async {
  // add manga with title 'A' * 300 and note 'B' * 2000; pump
  expect(tester.takeException(), isNull);
});
```

- [ ] **Step 2:** Run `flutter test test/ui`. Expected: FAIL.
- [ ] **Step 3:** Implement `app.dart`, `home_screen.dart`, `entry_tile.dart`; wire `main.dart`
  (`WidgetsFlutterBinding.ensureInitialized()`, `await AppDatabase.open()`).
- [ ] **Step 4:** Run `flutter test`, then `tool/check.sh`. Expected: all PASS / exit 0.
- [ ] **Step 5:** Commit `feat: home screen with in-progress and to-start lists`.

### Task 5: Add / edit screen with Start, Finished, Delete and Undo

**Files:**
- Create: `lib/ui/edit_entry_screen.dart`
- Modify: `lib/ui/home_screen.dart` (FAB and row tap open the screen; show undo snackbar)
- Test: `test/ui/edit_entry_screen_test.dart`

**Interfaces:**
- Consumes: `Entry` API (Task 2), `EntryRepository` (Task 3), `HomeScreen` (Task 4).
- Produces:

```dart
final class Removal { const Removal(this.entry, this.message); final Entry entry; final String message; }
class EditEntryScreen extends StatefulWidget {
  const EditEntryScreen({required this.repository, this.entry, required this.newStatus});
  // entry == null -> new entry with status newStatus (the tab the FAB was pressed on)
  // pops with Removal? : non-null after Finished/Delete so HomeScreen shows the snackbar
}
```

Behaviour and copy:
- App bar title `New entry` / `Edit entry`. Fields: `Title`, `Type` (segmented or dropdown:
  Manga/Series/Book/Film), stop fields only when status is in progress and only for the
  type: `Volume`; `Season` + `Episode`; `Page (optional)`; `Minute (optional)`; always
  `Note (optional)` (multi-line). Number fields: digits-only keyboard and input filter.
- New in-progress manga/series prefill `1` in volume / season / episode.
- Validation messages from `problems()` and parsing: `Enter a title`, `Enter a volume`,
  `Enter a season`, `Enter an episode`, `Must be at least 1` (minute: `Must be 0 or more`).
- Buttons: `Save` (add or save, then pop with `null`); for existing in-progress series a
  `Next season` button (applies `nextSeason()` to the form); for existing to-start entries
  `Start` (switches the form to in-progress via `started()`, user then saves);
  for existing in-progress entries `Finished`; for every existing entry `Delete`.
- `Finished` → `repository.remove`, pop with `Removal(entry, 'Marked as finished')`;
  `Delete` → same with `'Deleted'`. Home shows a `SnackBar` with that message and an
  `Undo` action calling `repository.restore(entry)`.

- [ ] **Step 1: Write failing widget tests** (pump `UnfinishedApp` with `testDatabase()`):

```dart
testWidgets('add a manga in progress', ...);        // FAB, type 'Berserk', Save -> row 'Vol. 1'
testWidgets('add to start with a note', ...);       // on To start tab; note visible in list
testWidgets('blank title shows Enter a title', ...); // '   ' -> error, nothing saved
testWidgets('zero volume is rejected', ...);        // '0' -> 'Must be at least 1'
testWidgets('Start moves the entry to In progress with S1 E1', ...);
testWidgets('Next season sets episode 1', ...);     // S2 E9 -> Save -> 'S3 E1'
testWidgets('Finished removes and Undo restores', (tester) async {
  // open row, tap 'Finished', pumpAndSettle -> row gone, 'Marked as finished' visible
  // tap 'Undo', pumpAndSettle -> row back with same stop point
});
testWidgets('switching manga to film drops the volume', ...); // edit type -> Film, Save -> no 'Vol.' text
```

- [ ] **Step 2:** Run `flutter test test/ui/edit_entry_screen_test.dart`. Expected: FAIL.
- [ ] **Step 3:** Implement `edit_entry_screen.dart`, wire it into `home_screen.dart`.
- [ ] **Step 4:** Run `flutter test`, then `tool/check.sh`. Expected: all PASS / exit 0.
- [ ] **Step 5:** Commit `feat: add, edit, start, finish and delete entries with undo`.

### Task 6: Release signing, install and README

**Files:**
- Modify: `android/app/build.gradle.kts`, `android/.gitignore` (ensure `key.properties`, `*.jks`, `*.keystore`)
- Create: `README.md`

**Interfaces:**
- Consumes: the whole app.
- Produces: `flutter build apk --release` signed with `android/key.properties`
  (`storeFile`, `storePassword`, `keyAlias`, `keyPassword`).

- [ ] **Step 1:** In `build.gradle.kts` load `rootProject.file("key.properties")` into
  `java.util.Properties`; create `signingConfigs.release` from it; `buildTypes.release`
  uses it. If the file is missing, any task whose name contains `Release` fails with
  `Missing android/key.properties: see README "Release key"` (check in
  `gradle.taskGraph.whenReady` or by throwing `GradleException` when the release
  signing config is resolved). Debug builds keep working without it, with
  `applicationIdSuffix = ".debug"` so they never replace the installed release.
- [ ] **Step 2:** Verify: with no `key.properties`, `flutter build apk --debug` succeeds and
  `flutter build apk --release` fails with the message above.
- [ ] **Step 3:** Write `README.md`: what the app is (one paragraph, from the spec's Intent);
  requirements (Flutter 3.50.1, Android SDK, JDK); `flutter pub get`, `flutter run`;
  `tool/check.sh` and `git config core.hooksPath .githooks`; regenerate code
  (`dart run build_runner build --delete-conflicting-outputs`, and
  `dart run drift_dev make-migrations` after any schema change, with `schemaVersion` bumped
  and a migration test); **Release key**: the owner runs
  `keytool -genkey -v -keystore ~/.android-keys/unfinished.jks -keyalg RSA -keysize 2048 -validity 10000 -alias unfinished`,
  writes `android/key.properties`, and keeps an offline copy of the keystore and passwords
  (losing it means uninstalling and losing the list on the next update);
  **Install**: phone with USB debugging, `flutter build apk --release && flutter install --release`;
  privacy: no internet, data on the phone, Android Auto Backup to the owner's Google account.
- [ ] **Step 4:** Run `tool/check.sh`. Expected: exit 0.
- [ ] **Step 5:** Commit `build: sign release builds with the owner's key; add README`.
- [ ] **Step 6 (owner, not the agent):** create the keystore and `key.properties`, then run
  the install command with the phone connected. The agent never creates or reads the keystore.
