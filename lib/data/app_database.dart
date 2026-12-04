import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path_provider/path_provider.dart';
import 'package:unfinished/domain/entry.dart';

part 'app_database.g.dart';

/// One row per title on either list. Only the stop-point columns of the
/// entry's type are filled.
@DataClassName('EntryRow')
class Entries extends Table {
  /// Primary key.
  IntColumn get id => integer().autoIncrement()();

  /// [MediaType] by name.
  TextColumn get type => textEnum<MediaType>()();

  /// Trimmed, non-empty title.
  TextColumn get title => text()();

  /// [EntryStatus] by name.
  TextColumn get status => textEnum<EntryStatus>()();

  /// Manga volume.
  IntColumn get volume => integer().nullable()();

  /// Series season.
  IntColumn get season => integer().nullable()();

  /// Series episode.
  IntColumn get episode => integer().nullable()();

  /// Book page.
  IntColumn get page => integer().nullable()();

  /// Film minute.
  IntColumn get minute => integer().nullable()();

  /// Free-text note.
  TextColumn get note => text().nullable()();

  /// When the entry was first stored.
  DateTimeColumn get createdAt => dateTime()();

  /// When the entry was last changed; lists are sorted by it.
  DateTimeColumn get updatedAt => dateTime()();
}

/// The app's SQLite database. Every schema change bumps [schemaVersion], runs
/// `dart run drift_dev make-migrations` and adds a migration test.
@DriftDatabase(tables: [Entries])
final class AppDatabase extends _$AppDatabase {
  /// Opens the database on [executor] (a file, or memory in tests).
  AppDatabase(super.executor);

  /// Opens `unfinished.sqlite` in the app's private storage.
  static Future<AppDatabase> open() async {
    final dir = await getApplicationSupportDirectory();
    final file = File('${dir.path}/unfinished.sqlite');
    return AppDatabase(NativeDatabase.createInBackground(file));
  }

  @override
  int get schemaVersion => 1;
}
