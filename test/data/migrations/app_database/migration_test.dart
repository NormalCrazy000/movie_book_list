// dart format width=80
// ignore_for_file: unused_local_variable, unused_import
import 'package:drift/drift.dart';
import 'package:drift_dev/api/migrations_native.dart';
import 'package:unfinished/data/app_database.dart';
import 'package:flutter_test/flutter_test.dart';

import 'generated/schema.dart';

import 'generated/schema_v1.dart' as v1;
import 'generated/schema_v2.dart' as v2;

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late SchemaVerifier verifier;

  setUpAll(() {
    verifier = SchemaVerifier(GeneratedHelper());
  });

  group('simple database migrations', () {
    // These simple tests verify all possible schema updates with a simple (no
    // data) migration. This is a quick way to ensure that written database
    // migrations properly alter the schema.
    const versions = GeneratedHelper.versions;
    for (final (i, fromVersion) in versions.indexed) {
      group('from $fromVersion', () {
        for (final toVersion in versions.skip(i + 1)) {
          test('to $toVersion', () async {
            final schema = await verifier.schemaAt(fromVersion);
            final db = AppDatabase(schema.newConnection());
            await verifier.migrateAndValidate(db, toVersion);
            await db.close();
          });
        }
      });
    }
  });

  // v2 only adds the missing_volumes table: an existing manga must come
  // through unchanged, with no missing volumes.
  test('migration from v1 to v2 keeps the entries', () async {
    // The schema snapshots see dates as stored: Unix seconds.
    const createdAt = 1796410800;
    const updatedAt = 1796500860;
    const oldEntriesData = <v1.EntriesData>[
      v1.EntriesData(
        id: 1,
        type: 'manga',
        title: 'One Piece',
        status: 'inProgress',
        volume: 54,
        note: 'with Marco',
        createdAt: createdAt,
        updatedAt: updatedAt,
      ),
    ];
    const expectedNewEntriesData = <v2.EntriesData>[
      v2.EntriesData(
        id: 1,
        type: 'manga',
        title: 'One Piece',
        status: 'inProgress',
        volume: 54,
        note: 'with Marco',
        createdAt: createdAt,
        updatedAt: updatedAt,
      ),
    ];

    await verifier.testWithDataIntegrity(
      oldVersion: 1,
      newVersion: 2,
      createOld: v1.DatabaseAtV1.new,
      createNew: v2.DatabaseAtV2.new,
      openTestedDatabase: AppDatabase.new,
      createItems: (batch, oldDb) {
        batch.insertAll(oldDb.entries, oldEntriesData);
      },
      validateItems: (newDb) async {
        expect(await newDb.select(newDb.entries).get(), expectedNewEntriesData);
        expect(await newDb.select(newDb.missingVolumes).get(), isEmpty);
      },
    );
  });
}
