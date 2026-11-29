import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:movie_book_list/adapters/persistence/app_database.dart';

// Integration test: real SQLite (bundled by package:sqlite3), in memory.
void main() {
  late AppDatabase db;

  setUp(() => db = AppDatabase(NativeDatabase.memory()));
  tearDown(() => db.close());

  test('reports the bundled SQLite version', () async {
    final version = await DriftStorageHealth(db).engineVersion();

    expect(version, matches(RegExp(r'^SQLite 3\.\d+\.\d+$')));
  });

  test('starts at schema version 1', () {
    expect(db.schemaVersion, 1);
  });
}
