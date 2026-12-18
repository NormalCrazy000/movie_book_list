import 'package:flutter_test/flutter_test.dart';
import 'package:unfinished/data/app_database.dart';
import 'package:unfinished/data/entry_repository.dart';
import 'package:unfinished/domain/entry.dart';

import '../helpers/test_database.dart';

const manga = Entry(
  type: MediaType.manga,
  title: 'One Piece',
  status: EntryStatus.inProgress,
  volume: 54,
);
const series = Entry(
  type: MediaType.series,
  title: 'Severance',
  status: EntryStatus.inProgress,
  season: 2,
  episode: 5,
);

void main() {
  late AppDatabase db;
  late EntryRepository repo;
  late DateTime clock;

  setUp(() {
    db = testDatabase();
    clock = DateTime(2026, 12, 4, 20);
    // Every call moves time forward one minute, so ordering is deterministic.
    repo = EntryRepository(
      db,
      now: () => clock = clock.add(const Duration(minutes: 1)),
    );
  });
  tearDown(() => db.close());

  Future<List<Entry>> inProgress() => repo.watch(EntryStatus.inProgress).first;

  test('add then watch returns the entries, newest first', () async {
    final first = await repo.add(manga);
    await repo.add(series);

    final list = await inProgress();
    expect(list.map((e) => e.title), ['Severance', 'One Piece']);
    expect(first.id, isNotNull);
    expect(first.createdAt, isNotNull);
    expect(list.last, first);
  });

  test('add stores the normalized entry', () async {
    final e = await repo.add(manga.copyWith(title: '  One Piece  ', note: ' '));
    expect((e.title, e.note), ('One Piece', null));
  });

  test('add rejects a blank title', () async {
    await expectLater(
      repo.add(manga.copyWith(title: '  ')),
      throwsArgumentError,
    );
    expect(await inProgress(), isEmpty);
  });

  test('save stores only the fields of the new type', () async {
    final e = await repo.add(manga);
    await repo.save(e.copyWith(type: MediaType.film, minute: 30));

    final got = (await inProgress()).single;
    expect((got.type, got.volume, got.minute), (MediaType.film, null, 30));
  });

  test('save rejects an invalid entry and an entry without id', () async {
    final e = await repo.add(manga);
    await expectLater(repo.save(e.copyWith(volume: 0)), throwsArgumentError);
    await expectLater(repo.save(manga), throwsArgumentError);
    expect((await inProgress()).single.volume, 54);
  });

  test('save bumps updatedAt and moves the entry to the top', () async {
    final a = await repo.add(manga);
    await repo.add(series);
    await repo.save(a.copyWith(volume: 60));

    final list = await inProgress();
    expect(list.first.title, 'One Piece');
    expect(list.first.updatedAt!.isAfter(a.updatedAt!), isTrue);
    expect(list.first.createdAt, a.createdAt);
  });

  test('increment counts every call', () async {
    final e = await repo.add(manga);
    await Future.wait([
      repo.increment(e.id!),
      repo.increment(e.id!),
      repo.increment(e.id!),
    ]);
    expect((await inProgress()).single.volume, 57);
  });

  test('increment bumps the series episode', () async {
    final e = await repo.add(series);
    await repo.increment(e.id!);
    final got = (await inProgress()).single;
    expect((got.season, got.episode), (2, 6));
  });

  test('increment moves the entry to the top', () async {
    final a = await repo.add(manga);
    await repo.add(series);
    await repo.increment(a.id!);
    expect((await inProgress()).first.title, 'One Piece');
  });

  test('remove then restore gives back the same entry', () async {
    final e = await repo.add(manga.copyWith(note: 'with Marco'));
    final removed = await repo.remove(e.id!);
    expect(removed, e);
    expect(await inProgress(), isEmpty);

    await repo.restore(removed!);
    expect((await inProgress()).single, removed);
  });

  test('remove of a missing id returns null', () async {
    expect(await repo.remove(999), isNull);
  });

  test('watch separates the two lists', () async {
    await repo.add(manga);
    await repo.add(
      const Entry(
        type: MediaType.book,
        title: 'Dune',
        status: EntryStatus.toStart,
        note: 'from Anna',
      ),
    );

    expect((await inProgress()).map((e) => e.title), ['One Piece']);
    final toStart = await repo.watch(EntryStatus.toStart).first;
    expect(toStart.single.note, 'from Anna');
  });

  group('missing volumes', () {
    test('add stores them sorted and watch returns them', () async {
      final e = await repo.add(manga.copyWith(missingVolumes: [12, 3, 7]));
      expect(e.missingVolumes, [3, 7, 12]);
      expect((await inProgress()).single.missingVolumes, [3, 7, 12]);
    });

    test('a to-start manga keeps them', () async {
      await repo.add(
        const Entry(
          type: MediaType.manga,
          title: 'Berserk',
          status: EntryStatus.toStart,
          missingVolumes: [1, 2],
        ),
      );
      final toStart = await repo.watch(EntryStatus.toStart).first;
      expect(toStart.single.missingVolumes, [1, 2]);
    });

    test('save replaces the set', () async {
      final e = await repo.add(manga.copyWith(missingVolumes: [3, 7]));
      await repo.save(e.copyWith(missingVolumes: [7, 9]));
      expect((await inProgress()).single.missingVolumes, [7, 9]);
    });

    test('save with an empty list clears them', () async {
      final e = await repo.add(manga.copyWith(missingVolumes: [3]));
      await repo.save(e.copyWith(missingVolumes: []));
      expect((await inProgress()).single.missingVolumes, isEmpty);
    });

    test('changing the type away from manga clears them', () async {
      final e = await repo.add(manga.copyWith(missingVolumes: [3, 7]));
      await repo.save(e.copyWith(type: MediaType.book));
      expect((await inProgress()).single.missingVolumes, isEmpty);
      expect(await db.select(db.missingVolumes).get(), isEmpty);
    });

    test('watch keeps the volumes with their own entry', () async {
      await repo.add(manga.copyWith(missingVolumes: [3]));
      await repo.add(series);
      await repo.add(
        manga.copyWith(title: 'Berserk', missingVolumes: [40, 41]),
      );
      final list = await inProgress();
      expect(list.map((e) => e.title), ['Berserk', 'Severance', 'One Piece']);
      expect(list.map((e) => e.missingVolumes), [
        [40, 41],
        isEmpty,
        [3],
      ]);
    });

    test('remove deletes them and restore puts them back', () async {
      final e = await repo.add(manga.copyWith(missingVolumes: [3, 7]));
      final removed = await repo.remove(e.id!);
      expect(removed!.missingVolumes, [3, 7]);
      expect(await db.select(db.missingVolumes).get(), isEmpty);

      await repo.restore(removed);
      expect((await inProgress()).single, removed);
    });

    test('increment keeps them', () async {
      final e = await repo.add(manga.copyWith(missingVolumes: [60]));
      await repo.increment(e.id!);
      expect((await inProgress()).single.missingVolumes, [60]);
    });
  });

  group('to buy', () {
    Future<List<Entry>> toBuy() => repo.watchToBuy().first;

    test('watchToBuy lists manga with missing volumes from both lists, '
        'by title ignoring case', () async {
      await repo.add(manga.copyWith(missingVolumes: [60, 55]));
      await repo.add(manga.copyWith(title: 'Akira'));
      await repo.add(series);
      await repo.add(
        const Entry(
          type: MediaType.manga,
          title: 'berserk',
          status: EntryStatus.toStart,
          missingVolumes: [1],
        ),
      );

      final list = await toBuy();
      expect(list.map((e) => e.title), ['berserk', 'One Piece']);
      expect(list.map((e) => e.missingVolumes), [
        [1],
        [55, 60],
      ]);
    });

    test('markBought removes one volume', () async {
      final e = await repo.add(manga.copyWith(missingVolumes: [3, 7]));
      await repo.markBought(e.id!, 3);
      expect((await toBuy()).single.missingVolumes, [7]);
    });

    test('a manga leaves the list when its last volume is bought', () async {
      final e = await repo.add(manga.copyWith(missingVolumes: [3]));
      await repo.markBought(e.id!, 3);
      expect(await toBuy(), isEmpty);
      expect((await inProgress()).single.missingVolumes, isEmpty);
    });

    test('markBought keeps updatedAt and the order of the lists', () async {
      final a = await repo.add(manga.copyWith(missingVolumes: [3]));
      await repo.add(series);
      await repo.markBought(a.id!, 3);

      final list = await inProgress();
      expect(list.map((e) => e.title), ['Severance', 'One Piece']);
      expect(list.last.updatedAt, a.updatedAt);
    });
  });
}
