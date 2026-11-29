# 0005. Store data in SQLite through Drift

- Status: accepted
- Date: 2026-11-29

> **English** · [Italiano](0005-sqlite-with-drift-for-local-persistence.it.md)

## Context

Thousands of titles (up to 10,000), on the device only, filtered by type and status
and searched by name in < 100 ms. Data integrity matters: there is no server copy, so a
schema change must never lose data. The data is relational and simple (titles with a
type, a status, progress and a "where" field).

## Options considered

1. **SQLite through Drift**: typed queries and tables generated from Dart code, reactive
   queries (`watch`) for the UI, built-in migration tooling with **schema snapshots and
   generated migration tests**, indexes for search and filters; SQLite itself is the
   most tested embedded database there is / needs code generation (`build_runner`),
   SQLite is bundled in the APK (about 1–2 MB).
2. **SQLite through `sqflite`** with hand-written SQL, the boring option: no code
   generation / untyped queries, migrations and their tests written by hand, Android
   and iOS only (desktop needs another package).
3. **ObjectBox / Isar (object databases)**: fast, no SQL / no relational queries, Isar
   is no longer actively maintained, ObjectBox has a proprietary core; harder to
   inspect and to migrate.
4. **A JSON file**: no dependency / everything loaded in memory, no indexes, a crash
   during a write can corrupt the whole file.

## Decision

**Drift 2.35.4** (code generator `drift_dev` 2.35.3, run with `build_runner` 2.17.1),
on **`sqlite3` 3.9.2**, which bundles SQLite into the app through Dart build hooks
(the older `sqlite3_flutter_libs` is end-of-life). The database file is opened in the
app's private storage with a few lines of our own code (`NativeDatabase` from drift +
**`path_provider` 2.1.6**, by flutter.dev) instead of `drift_flutter`, which still pulls
in two end-of-life packages. Drift's migration tests directly support
the data-integrity target.

## Consequences

- Generated files (`*.g.dart`) are produced by `build_runner`; CI regenerates them and
  fails if the committed ones are stale.
- Every schema change bumps the schema version, saves a schema snapshot and comes with
  a migration test.
- Drift lives only in the persistence adapter: the domain does not import it.
- Revisit if: Drift stops being maintained, or code generation becomes a maintenance
  burden.
