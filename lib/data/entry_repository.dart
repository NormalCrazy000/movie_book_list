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

  /// The entries on one list, most recently changed first.
  Stream<List<Entry>> watch(EntryStatus status) {
    final query = _db.select(_db.entries)
      ..where((t) => t.status.equalsValue(status))
      ..orderBy([
        (t) => OrderingTerm.desc(t.updatedAt),
        (t) => OrderingTerm.desc(t.id),
      ]);
    return query.watch().map((rows) => rows.map(_toEntry).toList());
  }

  /// Stores a new entry and returns it as stored (with id and timestamps).
  ///
  /// Throws [ArgumentError] if the entry has problems.
  Future<Entry> add(Entry entry) async {
    final e = _valid(entry);
    final now = _now();
    final id = await _db
        .into(_db.entries)
        .insert(_toCompanion(e.copyWith(createdAt: now, updatedAt: now)));
    return _toEntry(
      await (_db.select(
        _db.entries,
      )..where((t) => t.id.equals(id))).getSingle(),
    );
  }

  /// Replaces a stored entry and marks it as just changed.
  ///
  /// Throws [ArgumentError] if the entry has problems or no id.
  Future<void> save(Entry entry) async {
    final id = entry.id;
    if (id == null) throw ArgumentError.value(entry, 'entry', 'has no id');
    final e = _valid(entry);
    await (_db.update(_db.entries)..where((t) => t.id.equals(id))).write(
      _toCompanion(e).copyWith(
        id: const Value.absent(),
        createdAt: const Value.absent(),
        updatedAt: Value(_now()),
      ),
    );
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

  /// Deletes an entry and returns it, so it can be [restore]d; `null` if
  /// there was none.
  Future<Entry?> remove(int id) => _db.transaction(() async {
    final row = await (_db.select(
      _db.entries,
    )..where((t) => t.id.equals(id))).getSingleOrNull();
    if (row == null) return null;
    await (_db.delete(_db.entries)..where((t) => t.id.equals(id))).go();
    return _toEntry(row);
  });

  /// Puts back an entry returned by [remove], with its id and timestamps.
  Future<void> restore(Entry entry) =>
      _db.into(_db.entries).insert(_toCompanion(entry));

  Entry _valid(Entry entry) {
    final problems = entry.problems();
    if (problems.isNotEmpty) {
      throw ArgumentError.value(entry, 'entry', 'invalid: $problems');
    }
    return entry.normalized();
  }

  static Entry _toEntry(EntryRow r) => Entry(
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
