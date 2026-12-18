import 'package:flutter_test/flutter_test.dart';
import 'package:unfinished/domain/entry.dart';

const manga = Entry(
  type: MediaType.manga,
  title: 'One Piece',
  status: EntryStatus.inProgress,
  volume: 54,
);

Entry inProgress(
  MediaType type, {
  int? season,
  int? episode,
  int? page,
  int? minute,
}) => Entry(
  type: type,
  title: 'X',
  status: EntryStatus.inProgress,
  season: season,
  episode: episode,
  page: page,
  minute: minute,
);

void main() {
  group('normalized', () {
    test('trims the title and drops a blank note', () {
      final e = manga.copyWith(title: '  One Piece ', note: '   ').normalized();
      expect(e.title, 'One Piece');
      expect(e.note, isNull);
    });

    test('trims a note that has text', () {
      expect(
        manga.copyWith(note: ' with Marco ').normalized().note,
        'with Marco',
      );
    });

    test('keeps only the fields of the type', () {
      final e = manga.copyWith(type: MediaType.film, minute: 30).normalized();
      expect(e.volume, isNull);
      expect(e.minute, 30);
    });

    test('clears the stop point when to start', () {
      final e = manga.copyWith(status: EntryStatus.toStart).normalized();
      expect(e.volume, isNull);
    });
  });

  group('problems', () {
    test('a valid manga has none', () {
      expect(manga.problems(), isEmpty);
    });

    test('a blank title is a problem', () {
      expect(manga.copyWith(title: '   ').problems(), {
        EntryProblem.emptyTitle,
      });
    });

    test('an in-progress manga needs a volume', () {
      const m = Entry(
        type: MediaType.manga,
        title: 'X',
        status: EntryStatus.inProgress,
      );
      expect(m.problems(), {EntryProblem.missingVolume});
    });

    test('an in-progress series needs season and episode', () {
      expect(inProgress(MediaType.series).problems(), {
        EntryProblem.missingSeason,
        EntryProblem.missingEpisode,
      });
    });

    test('a to-start manga needs no volume', () {
      const m = Entry(
        type: MediaType.manga,
        title: 'X',
        status: EntryStatus.toStart,
      );
      expect(m.problems(), isEmpty);
    });

    test('zero volume and negative minute are too small', () {
      expect(manga.copyWith(volume: 0).problems(), {
        EntryProblem.numberTooSmall,
      });
      expect(inProgress(MediaType.film, minute: -1).problems(), {
        EntryProblem.numberTooSmall,
      });
      expect(inProgress(MediaType.book, page: 0).problems(), {
        EntryProblem.numberTooSmall,
      });
    });

    test('minute zero is fine', () {
      expect(inProgress(MediaType.film, minute: 0).problems(), isEmpty);
    });

    test('book and film need no stop point', () {
      expect(inProgress(MediaType.book).problems(), isEmpty);
      expect(inProgress(MediaType.film).problems(), isEmpty);
    });
  });

  group('started', () {
    test('a series starts at S1 E1', () {
      const s = Entry(
        type: MediaType.series,
        title: 'X',
        status: EntryStatus.toStart,
      );
      final st = s.started();
      expect(
        (st.status, st.season, st.episode),
        (EntryStatus.inProgress, 1, 1),
      );
    });

    test('a manga starts at volume 1', () {
      const m = Entry(
        type: MediaType.manga,
        title: 'X',
        status: EntryStatus.toStart,
      );
      expect(m.started().volume, 1);
    });

    test('a book starts without a page', () {
      const b = Entry(
        type: MediaType.book,
        title: 'X',
        status: EntryStatus.toStart,
      );
      final st = b.started();
      expect((st.status, st.page), (EntryStatus.inProgress, null));
    });
  });

  group('incremented and nextSeason', () {
    test('manga goes to the next volume', () {
      expect(manga.incremented().volume, 55);
    });

    test('series goes to the next episode', () {
      expect(
        inProgress(
          MediaType.series,
          season: 2,
          episode: 9,
        ).incremented().episode,
        10,
      );
    });

    test('next season resets the episode', () {
      final s = inProgress(
        MediaType.series,
        season: 2,
        episode: 9,
      ).nextSeason();
      expect((s.season, s.episode), (3, 1));
    });

    test('books, films and to-start entries cannot be incremented', () {
      expect(
        () => inProgress(MediaType.book, page: 3).incremented(),
        throwsStateError,
      );
      expect(() => inProgress(MediaType.film).incremented(), throwsStateError);
      expect(
        () => manga.copyWith(status: EntryStatus.toStart).incremented(),
        throwsStateError,
      );
      expect(() => manga.nextSeason(), throwsStateError);
    });
  });

  group('stopPointLabel', () {
    test('per type', () {
      expect(manga.stopPointLabel, 'Vol. 54');
      expect(
        inProgress(MediaType.series, season: 2, episode: 5).stopPointLabel,
        'S2 E5',
      );
      expect(inProgress(MediaType.book, page: 212).stopPointLabel, 'p. 212');
      expect(inProgress(MediaType.film, minute: 72).stopPointLabel, '1:12');
    });

    test('null when there is nothing to show', () {
      expect(inProgress(MediaType.book).stopPointLabel, isNull);
      expect(
        manga.copyWith(status: EntryStatus.toStart).stopPointLabel,
        isNull,
      );
    });
  });

  test('formatMinute', () {
    expect(formatMinute(72), '1:12');
    expect(formatMinute(5), '0:05');
    expect(formatMinute(0), '0:00');
    expect(formatMinute(125), '2:05');
  });

  test('value equality', () {
    expect(manga.copyWith(), manga);
    expect(manga.copyWith().hashCode, manga.hashCode);
    expect(manga.copyWith(volume: 1), isNot(manga));
    final withVolumes = manga.copyWith(missingVolumes: [3, 7]);
    expect(manga.copyWith(missingVolumes: [3, 7]), withVolumes);
    expect(
      manga.copyWith(missingVolumes: [3, 7]).hashCode,
      withVolumes.hashCode,
    );
    expect(manga.copyWith(missingVolumes: [3, 8]), isNot(withVolumes));
  });

  group('missingVolumes', () {
    test('empty by default', () {
      expect(manga.missingVolumes, isEmpty);
    });

    test('normalized sorts them and drops duplicates', () {
      expect(
        manga
            .copyWith(missingVolumes: [12, 3, 7, 3])
            .normalized()
            .missingVolumes,
        [3, 7, 12],
      );
    });

    test('normalized keeps them on a to-start manga', () {
      final e = manga
          .copyWith(status: EntryStatus.toStart, missingVolumes: [1, 2])
          .normalized();
      expect(e.missingVolumes, [1, 2]);
    });

    test('normalized empties them unless the type is manga', () {
      final e = manga
          .copyWith(type: MediaType.book, missingVolumes: [1, 2])
          .normalized();
      expect(e.missingVolumes, isEmpty);
    });

    test('started keeps them', () {
      final e = manga.copyWith(
        status: EntryStatus.toStart,
        missingVolumes: [4],
      );
      expect(e.started().missingVolumes, [4]);
    });

    test('a volume below 1 is too small', () {
      expect(manga.copyWith(missingVolumes: [0]).problems(), {
        EntryProblem.numberTooSmall,
      });
    });

    test('toBuyLabel lists them, null when none', () {
      expect(
        manga.copyWith(missingVolumes: [3, 7, 12]).toBuyLabel,
        'To buy: 3, 7, 12',
      );
      expect(manga.toBuyLabel, isNull);
    });
  });

  group('parseVolumes', () {
    // Records compare lists by identity, so the fields are checked apart.
    void expectVolumes(String text, List<int> volumes) {
      final got = parseVolumes(text);
      expect(got.problem, isNull);
      expect(got.volumes, volumes);
    }

    test('a single volume', () {
      expectVolumes('7', [7]);
    });

    test('a range, spaces allowed', () {
      expectVolumes(' 5 - 9 ', [5, 6, 7, 8, 9]);
      expectVolumes('4-4', [4]);
    });

    test('malformed text', () {
      for (final text in ['', ' ', 'abc', '5-', '-5', '5-9-10', '9-5', '1,2']) {
        expect(parseVolumes(text).problem, VolumeInputProblem.malformed);
        expect(parseVolumes(text).volumes, isEmpty);
      }
    });

    test('a volume below 1', () {
      expect(parseVolumes('0').problem, VolumeInputProblem.tooSmall);
      expect(parseVolumes('0-3').problem, VolumeInputProblem.tooSmall);
    });

    test('a range of at most 200 volumes', () {
      expect(parseVolumes('1-200').volumes, hasLength(200));
      expect(parseVolumes('1-201').problem, VolumeInputProblem.rangeTooLong);
    });
  });
}
