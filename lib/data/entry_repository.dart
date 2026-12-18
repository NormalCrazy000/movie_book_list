import 'package:drift/drift.dart';
import 'package:unfinished/data/app_database.dart';
import 'package:unfinished/domain/entry.dart';

/// Reads and writes [Entry] values in the [AppDatabase].
final class EntryRepository {
  /// Creates the repository; [now] is the clock (tests pass a fake one).
  EntryRepository(this._db, {DateTime Function()? now})
    : _now = now ?? DateTime.now;

  final AppDatabase _db;
  final DateTime Function() _now;

  /// The entries on one list, most recently changed first, each with its
  /// missing volumes.
  Stream<List<Entry>> watch(EntryStatus status) {
    final entries = _db.entries;
    final volumes = _db.missingVolumes;
    // Left join: one row per missing volume, or one with no volume. Watching
    // the join also updates the stream when only the volumes change.
    final query =
        _db.select(entries).join([
            leftOuterJoin(volumes, volumes.entryId.equalsExp(entries.id)),
          ])
          ..where(entries.status.equalsValue(status))
          ..orderBy([
            OrderingTerm.desc(entries.updatedAt),
            OrderingTerm.desc(entries.id),
            OrderingTerm.asc(volumes.volume),
          ]);
    return query.watch().map(_grouped);
  }

  /// The manga with volumes still to buy, from both lists, by title, each
  /// with its missing volumes.
  Stream<List<Entry>> watchToBuy() {
    final entries = _db.entries;
    final volumes = _db.missingVolumes;
    // Inner join: only entries with at least one missing volume, which only
    // manga can have.
    final query =
        _db.select(entries).join([
          innerJoin(volumes, volumes.entryId.equalsExp(entries.id)),
        ])..orderBy([
          // SQLite's NOCASE ignores the case of ASCII letters only: `È`
          // still sorts apart from `è`.
          OrderingTerm.asc(entries.title.collate(Collate.noCase)),
          OrderingTerm.asc(entries.id),
          OrderingTerm.asc(volumes.volume),
        ]);
    return query.watch().map(_grouped);
  }

  /// Marks one volume of a manga as bought by removing it from the volumes
  /// to buy. `updatedAt` is left alone, so the other lists keep their order.
  Future<void> markBought(int entryId, int volume) => (_db.delete(
    _db.missingVolumes,
  )..where((t) => t.entryId.equals(entryId) & t.volume.equals(volume))).go();

  /// Stores a new entry and returns it as stored (with id and timestamps).
  ///
  /// Throws [ArgumentError] if the entry has problems.
  Future<Entry> add(Entry entry) async {
    final e = _valid(entry);
    final now = _now();
    return _db.transaction(() async {
      final id = await _db
          .into(_db.entries)
          .insert(_toCompanion(e.copyWith(createdAt: now, updatedAt: now)));
      await _insertVolumes(id, e.missingVolumes);
      return (await _load(id))!;
    });
  }

  /// Replaces a stored entry and marks it as just changed.
  ///
  /// Throws [ArgumentError] if the entry has problems or no id.
  Future<void> save(Entry entry) async {
    final id = entry.id;
    if (id == null) throw ArgumentError.value(entry, 'entry', 'has no id');
    final e = _valid(entry);
    final now = _now();
    await _db.transaction(() async {
      await (_db.update(_db.entries)..where((t) => t.id.equals(id))).write(
        _toCompanion(e).copyWith(
          id: const Value.absent(),
          createdAt: const Value.absent(),
          updatedAt: Value(now),
        ),
      );
      // The form holds the whole list, so it replaces the stored one.
      await (_db.delete(
        _db.missingVolumes,
      )..where((t) => t.entryId.equals(id))).go();
      await _insertVolumes(id, e.missingVolumes);
    });
  }

  /// Next volume (manga) or next episode (series), in one SQL statement so
  /// quick repeated taps all count. Other entries are left alone.
  Future<void> increment(int id) => _db.customUpdate(
    'UPDATE entries SET '
    "volume = CASE WHEN type = 'manga' THEN volume + 1 ELSE volume END, "
    "episode = CASE WHEN type = 'series' THEN episode + 1 ELSE episode END, "
    'updated_at = ? '
    "WHERE id = ? AND status = 'inProgress' AND type IN ('manga', 'series')",
    variables: [Variable<DateTime>(_now()), Variable<int>(id)],
    updates: {_db.entries},
    updateKind: UpdateKind.update,
  );

  /// Deletes an entry with its missing volumes and returns it, so it can be
  /// [restore]d; `null` if there was none.
  Future<Entry?> remove(int id) => _db.transaction(() async {
    final entry = await _load(id);
    if (entry == null) return null;
    // The missing volumes go with it (foreign key on delete cascade).
    await (_db.delete(_db.entries)..where((t) => t.id.equals(id))).go();
    return entry;
  });

  /// Puts back an entry returned by [remove], with its id, timestamps and
  /// missing volumes.
  Future<void> restore(Entry entry) => _db.transaction(() async {
    await _db.into(_db.entries).insert(_toCompanion(entry));
    await _insertVolumes(entry.id!, entry.missingVolumes);
  });

  /// The stored entry with its missing volumes; `null` if there is none.
  Future<Entry?> _load(int id) async {
    final row = await (_db.select(
      _db.entries,
    )..where((t) => t.id.equals(id))).getSingleOrNull();
    if (row == null) return null;
    final volumes =
        await (_db.select(_db.missingVolumes)
              ..where((t) => t.entryId.equals(id))
              ..orderBy([(t) => OrderingTerm.asc(t.volume)]))
            .map((r) => r.volume)
            .get();
    return _toEntry(row, volumes);
  }

  Future<void> _insertVolumes(int entryId, List<int> volumes) => _db.batch((b) {
    b.insertAll(_db.missingVolumes, [
      for (final volume in volumes)
        MissingVolumesCompanion.insert(entryId: entryId, volume: volume),
    ]);
  });

  Entry _valid(Entry entry) {
    final problems = entry.problems();
    if (problems.isNotEmpty) {
      throw ArgumentError.value(entry, 'entry', 'invalid: $problems');
    }
    return entry.normalized();
  }

  /// Turns joined rows (one per missing volume, or one with no volume) into
  /// entries, keeping the order of the query.
  List<Entry> _grouped(List<TypedResult> rows) {
    // Insertion order keeps the order of the query.
    final byId = <int, (EntryRow, List<int>)>{};
    for (final row in rows) {
      final entry = row.readTable(_db.entries);
      final (_, missing) = byId.putIfAbsent(entry.id, () => (entry, []));
      final volume = row.readTableOrNull(_db.missingVolumes)?.volume;
      if (volume != null) missing.add(volume);
    }
    return [for (final (row, missing) in byId.values) _toEntry(row, missing)];
  }

  static Entry _toEntry(EntryRow r, List<int> missingVolumes) => Entry(
    id: r.id,
    type: r.type,
    title: r.title,
    status: r.status,
    volume: r.volume,
    season: r.season,
    episode: r.episode,
    page: r.page,
    minute: r.minute,
    note: r.note,
    missingVolumes: missingVolumes,
    createdAt: r.createdAt,
    updatedAt: r.updatedAt,
  );

  static EntriesCompanion _toCompanion(Entry e) => EntriesCompanion(
    id: e.id == null ? const Value.absent() : Value(e.id!),
    type: Value(e.type),
    title: Value(e.title),
    status: Value(e.status),
    volume: Value(e.volume),
    season: Value(e.season),
    episode: Value(e.episode),
    page: Value(e.page),
    minute: Value(e.minute),
    note: Value(e.note),
    createdAt: Value(e.createdAt!),
    updatedAt: Value(e.updatedAt!),
  );
}
