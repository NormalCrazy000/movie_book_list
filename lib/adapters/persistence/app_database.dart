import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:movie_book_list/application/ports/storage_health.dart';
import 'package:path_provider/path_provider.dart';

part 'app_database.g.dart';

/// The app's SQLite database. Tables are added by the features; every schema
/// change bumps [schemaVersion] and adds a migration test (docs/architecture.md
/// §7).
@DriftDatabase(tables: [])
final class AppDatabase extends _$AppDatabase {
  /// Opens the database on the given [executor] (a file or memory).
  AppDatabase(super.executor);

  /// Opens the database file `app.sqlite` in the app's private storage.
  static Future<AppDatabase> openInAppStorage() async {
    final dir = await getApplicationSupportDirectory();
    final file = File('${dir.path}/app.sqlite');
    return AppDatabase(NativeDatabase.createInBackground(file));
  }

  @override
  int get schemaVersion => 1;
}

/// [StorageHealth] backed by the app's SQLite database.
final class DriftStorageHealth implements StorageHealth {
  /// Creates the adapter for the given database.
  const DriftStorageHealth(this._database);

  final AppDatabase _database;

  @override
  Future<String> engineVersion() async {
    final row = await _database
        .customSelect('SELECT sqlite_version() AS v')
        .getSingle();
    return 'SQLite ${row.read<String>('v')}';
  }
}
