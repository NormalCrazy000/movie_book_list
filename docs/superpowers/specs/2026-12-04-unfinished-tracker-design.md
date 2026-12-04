# Unfinished tracker — design

Date: 2026-12-04 · Status: draft, awaiting owner approval

## Intent

A personal Android app that answers one question: **"what have I left half-way, and
where did I stop?"** for manga, TV series, books and films. It also keeps a short list
of things the owner wants to start, each with a free-text note.

The repository was emptied on purpose (commit `4e0ea9d`, "Remove all"): this is a
fresh start. Nothing from the previous project (code, rules, CI, docs) carries over.

## Goals

- See at a glance everything in progress, with the exact stop point.
- Update the stop point in one or two taps.
- Keep a "to start" list with a free-text note per entry.
- Work fully offline; data stays on the phone.

## Non-goals

- History of finished titles, ratings, statistics.
- Anime or other media types (not requested; easy to add later).
- Search, sync, accounts, metadata lookup from the internet, covers/images.
- iOS, desktop, web (Flutter keeps the door open, but not built now).
- CSV export/import (possible later).

## Anti-goals

- Heavy process around a small app: no multi-workflow CI, no bilingual docs, no
  architecture-enforcement test suites. The previous attempt was deleted; do not
  rebuild its ceremony.
- Any network call, analytics or crash reporting.

## Constraints

- Flutter 3.50.1 / Dart 3.14 (already installed), Android only.
- Everything in English: code, comments, UI strings, docs, commit messages.
- Existing git repo with GitHub remote `NormalCrazy000/movie_book_list`; keep the
  repository name. Commits in Conventional Commits style.

## Approaches considered

1. **Flutter + local SQLite** — **chosen by the owner.** Toolchain already installed,
   same technology as before, iOS possible later. Cost: APK of roughly 20–50 MB.
2. Kotlin + Jetpack Compose — lightest and most native, but Android-only and needs IDE
   setup not present on this machine.
3. Installable web app (PWA) — no APK, but the browser can wipe its storage, which
   defeats an app whose whole job is to remember.

## What the owner decided

### Media types and stop point

| Type | Stop point | Required? |
| --- | --- | --- |
| Manga | volume (integer ≥ 1) | yes, when in progress |
| Series | season + episode (integers ≥ 1) | yes, when in progress |
| Book | page (integer ≥ 1) | optional |
| Film | minute (integer ≥ 0, shown as `h:mm`) | optional |

### Two lists

- **In progress** — titles started and not finished, with their stop point.
- **To start** — titles not yet begun, with a free-text note.

When a title is **finished it is deleted**: there is no history.

### Note

Every entry has one optional free-text note (the owner asked for it on "to start"
entries; it is also available on in-progress ones — designer's call, see below).

### Install

Superseded by [release signing on GitHub](2026-12-04-ci-release-signing-design.md).

Owner decided: installed **from the laptop over USB** (`flutter install --release`),
no APK published anywhere. Release builds are signed with **one dedicated release
key**, created once, so updates install over the app and backup restore keeps working:

- keystore kept **outside the repo** (e.g. `~/.android-keys/unfinished.jks`), read
  through a git-ignored `android/key.properties`;
- the owner keeps an offline copy of the keystore and its passwords; losing it means
  uninstalling and starting the list again on the next update;
- the README explains how to create the key and how to install.

## Designer's calls (owner may override)

- **Data model**: one `entries` table — `id`, `type` (manga/series/book/film),
  `title` (non-empty, trimmed), `status` (`toStart` / `inProgress`), `volume`,
  `season`, `episode`, `page`, `minute` (all nullable integers, only the ones relevant
  to `type` are used), `note` (nullable text), `createdAt`, `updatedAt`.
- **Home screen**: two tabs, *In progress* and *To start*. Each tab is sorted by
  `updatedAt`, most recent first. A row of filter chips (All / Manga / Series / Book /
  Film) filters the current tab. A floating "+" button adds an entry to the current tab.

  ```text
  ┌──────────────────────────────────┐
  │ In progress │ To start           │
  │ [All] [Manga] [Series] [Book] [Film]
  │ ──────────────────────────────── │
  │ 📖 One Piece          Vol. 54  [+1]
  │ 📺 Severance          S2 E5    [+1]
  │ 📕 Dune               p. 212       │
  │ 🎬 Oppenheimer        1:12         │
  │                              (+) │
  └──────────────────────────────────┘
  ```

- **Quick update**: manga and series rows show a `+1` button (next volume / next
  episode). Tapping a row opens the edit screen, where every field can be changed
  (including "next season", which sets episode to 1).
- **Edit screen actions**: *Start* (to start → in progress; asks for the initial stop
  point, defaulting to volume 1 / S1 E1 / empty), *Finished* (deletes, with an
  "Undo" snackbar), *Delete* (removes a to-start entry or one dropped without
  finishing; same undo). Finished and Delete behave the same on data; both exist
  because the wording matters to the user.
- **Moving back**: an in-progress entry cannot be moved back to "to start" (not
  requested; avoid extra UI).
- **Storage**: SQLite via the Drift package (typed queries, tested migrations).
  Schema starts at version 1.
- **State management**: plain Flutter (`ChangeNotifier` / streams from Drift); no
  state-management package.
- **Backup** (owner decided): Android Auto Backup **enabled**, so the list comes back
  on a new phone through the owner's Google account. This is the only way data leaves
  the device, and it is handled by Android, not the app.
- **Permissions**: the release APK requests no `INTERNET` permission.
- **Light process**: `dart format` + `flutter analyze` + `flutter test` run by a single
  `tool/check.sh` and a pre-commit hook; one small GitHub Actions workflow running the
  same check on push/PR. Tests: unit tests for domain logic (stop-point rules, +1,
  formatting), Drift tests on an in-memory database, widget tests for the main flows.
- **Docs**: a short `README.md` (what it is, how to run, how to check). No other docs
  required.
- **App name** shown on the phone: "Unfinished". Package id:
  `dev.normalcrazy.unfinished` — deliberately **new**, so it never collides with the
  old project's `dev.normalcrazy.movie_book_list` (a different signing key or its
  leftover v1 database) if that build is still on the phone.
- **Theme**: Material 3, follows system light/dark.

## Left to the builder

- Folder layout under `lib/` (keep it simple: e.g. `data/`, `domain/`, `ui/`).
- Exact widgets, icons and colours within Material 3.
- Dependency choices beyond Flutter SDK + Drift (+ its generator and
  `sqlite3_flutter_libs`/`path_provider` as Drift requires); keep the list minimal.
- Validation messages and empty-state text.
