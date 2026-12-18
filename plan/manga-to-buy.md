# manga-to-buy: Manga volumes still to buy

Each manga, besides the volume reached, keeps a list of volumes the user still has to
buy, so the app also answers "which volumes am I missing?" when at the comic shop.

## 1. missing-volumes: Missing volumes per manga

Every manga (in progress or to start) gets a list of missing volumes, edited on its
screen and summarized in its row on the lists.

### Decisions
- Only manga: series, books and films do not get missing volumes.
- Both lists: a to-start manga can have missing volumes too; they stay when it is started.
- A list of single volumes (holes allowed, e.g. 3, 7, 12), not "bought up to N".
- Stored in a new Drift table `MissingVolumes` (`entryId` → `entries.id`, `volume`),
  primary key (`entryId`, `volume`), so duplicates cannot exist; rows are deleted with
  their entry.
- Schema version 2: the migration only creates the table, no user data is touched.
- Input on the manga screen: one text field that accepts a single volume (`7`) or a
  range (`5-9`), plus an *Add* button; volumes below 1, malformed text and ranges
  of more than 200 volumes are refused with an error under the field; duplicates are
  ignored silently.
- Volumes are shown as chips sorted by number, each with an X to remove it.
- Changes to the list are stored with *Save*, like the other fields.
- Changing the type away from manga and saving clears the list.
- *Finished* and *Delete* also remove the missing volumes; *Undo* puts them back.
- Row on the lists: subtitle `To buy: 3, 7, 12` on one line, truncated; on a to-start
  manga that also has a note, the note stays first and the to-buy line goes below it.

### Changes
- `lib/domain/entry.dart`: `Entry.missingVolumes` (sorted, no duplicates, empty by
  default) in constructor, `copyWith`, `==`, `hashCode`; `normalized()` empties it
  unless the type is manga; a pure function that parses `7` / `5-9` into volumes or
  a problem; a `toBuyLabel` getter (`To buy: 3, 7, 12`, `null` when empty).
- `lib/data/app_database.dart`: `MissingVolumes` table, `schemaVersion` 2, migration
  creating the table, `PRAGMA foreign_keys = ON` in `beforeOpen`.
- Regenerate `app_database.g.dart`, run `dart run drift_dev make-migrations`
  (snapshot `drift_schemas/app_database/drift_schema_v2.json`).
- `lib/data/entry_repository.dart`: `watch` returns entries with their missing
  volumes; `add` and `save` write entry and volumes in one transaction (save replaces
  the volume set); `remove` returns the volumes with the entry and `restore` puts
  them back.
- `lib/ui/edit_entry_screen.dart`: for manga, the range field, *Add* button and chips.
- `lib/ui/entry_tile.dart`: the to-buy subtitle.
- Tests: `test/domain/entry_test.dart` (parsing, normalization, label),
  `test/data/entry_repository_test.dart` (add/save/remove/restore with volumes,
  type change clears), a migration test v1 → v2 under `test/data/migrations/`,
  `test/ui/edit_entry_screen_test.dart` and `test/ui/home_screen_test.dart`.

## 2. to-buy-tab: "To buy" tab

A third tab on the home screen lists every manga with missing volumes, so the user
sees everything to buy in one place and marks a volume as bought with a tap.

### Decisions
- Builds on the existing `MissingVolumes` table (`entryId` → `entries.id`, `volume`)
  and on `Entry.missingVolumes`, which are already stored and shown on the manga screen.
- Only manga, from both the in-progress and to-start lists, with at least one missing
  volume; sorted by title (case-insensitive).
- Each manga is a card with its title and its missing volumes as chips sorted by
  number; tapping the title opens the manga's edit screen.
- Tapping a chip asks for confirmation ("Mark Vol. 7 of <title> as bought?",
  *Cancel* / *Bought*); on *Bought* the volume is removed from the list.
- Marking a volume as bought does not change `updatedAt`, so the other lists keep
  their order.
- When the last volume of a manga is bought, the manga leaves the tab.
- Empty tab text: `Nothing to buy.`
- On this tab the type filter chips and the *Add* button are hidden.

### Changes
- `lib/data/entry_repository.dart`: `watchToBuy()` stream of manga with missing
  volumes, sorted by title; `markBought(int entryId, int volume)` deleting one row.
- `lib/ui/home_screen.dart`: `TabController` length 3, tab `To buy`, filter chips
  and FAB hidden on it.
- New `lib/ui/to_buy_list.dart`: the cards, chips and confirmation dialog.
- Tests: `test/data/entry_repository_test.dart` (`watchToBuy`, `markBought`, order
  of other lists unchanged), new `test/ui/to_buy_list_test.dart`,
  `test/ui/home_screen_test.dart` (third tab, filter and FAB hidden).
