import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:unfinished/data/app_database.dart';
import 'package:unfinished/data/entry_repository.dart';
import 'package:unfinished/domain/entry.dart';
import 'package:unfinished/ui/app.dart';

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
const book = Entry(
  type: MediaType.book,
  title: 'Dune',
  status: EntryStatus.inProgress,
  page: 212,
);
const film = Entry(
  type: MediaType.film,
  title: 'Oppenheimer',
  status: EntryStatus.inProgress,
  minute: 72,
);

void main() {
  late AppDatabase db;
  late EntryRepository repo;

  setUp(() {
    db = testDatabase();
    // A clock that moves one minute per write, as on a phone used over time.
    var clock = DateTime(2026, 12, 4, 20);
    repo = EntryRepository(
      db,
      now: () => clock = clock.add(const Duration(minutes: 1)),
    );
  });
  tearDown(() => db.close());

  Future<void> pumpApp(WidgetTester tester, List<Entry> entries) async {
    for (final e in entries) {
      await repo.add(e);
    }
    await tester.pumpWidget(UnfinishedApp(repository: repo));
    await tester.pumpAndSettle();
  }

  testWidgets('shows in-progress entries with their stop point', (
    tester,
  ) async {
    await pumpApp(tester, [manga, series, book, film]);

    expect(find.text('One Piece'), findsOneWidget);
    expect(find.text('Vol. 54'), findsOneWidget);
    expect(find.text('S2 E5'), findsOneWidget);
    expect(find.text('p. 212'), findsOneWidget);
    expect(find.text('1:12'), findsOneWidget);
  });

  testWidgets('To start tab shows the note', (tester) async {
    await pumpApp(tester, [
      manga,
      const Entry(
        type: MediaType.book,
        title: 'Piranesi',
        status: EntryStatus.toStart,
        note: 'from Anna',
      ),
    ]);
    expect(find.text('Piranesi'), findsNothing);

    await tester.tap(find.text('To start'));
    await tester.pumpAndSettle();

    expect(find.text('Piranesi'), findsOneWidget);
    expect(find.text('from Anna'), findsOneWidget);
    expect(find.text('One Piece'), findsNothing);
  });

  testWidgets('Manga chip hides series', (tester) async {
    await pumpApp(tester, [manga, series]);

    await tester.tap(find.text('Manga'));
    await tester.pumpAndSettle();

    expect(find.text('One Piece'), findsOneWidget);
    expect(find.text('Severance'), findsNothing);
  });

  testWidgets('+1 bumps the volume', (tester) async {
    await pumpApp(tester, [manga]);

    await tester.tap(find.text('+1'));
    await tester.pumpAndSettle();

    expect(find.text('Vol. 55'), findsOneWidget);
  });

  testWidgets('+1 bumps the series episode', (tester) async {
    await pumpApp(tester, [series]);

    await tester.tap(find.text('+1'));
    await tester.pumpAndSettle();

    expect(find.text('S2 E6'), findsOneWidget);
  });

  testWidgets('quick +1 taps on a lower row stay on that entry', (
    tester,
  ) async {
    // One Piece is older, so it is the second row.
    await pumpApp(tester, [
      manga,
      manga.copyWith(title: 'Berserk', volume: 10),
    ]);
    expect(find.text('Vol. 54'), findsOneWidget);

    await tester.tap(find.text('+1').at(1));
    await tester.pump(const Duration(milliseconds: 200));
    await tester.tap(find.text('+1').at(1));
    await tester.pump(const Duration(milliseconds: 200));

    expect(find.text('Vol. 56'), findsOneWidget);
    expect(find.text('Vol. 10'), findsOneWidget);

    // Once the taps stop, the list re-sorts: the bumped entry goes on top.
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();
    final titles = tester
        .widgetList<Text>(find.byType(Text))
        .map((t) => t.data)
        .where((d) => d == 'One Piece' || d == 'Berserk')
        .toList();
    expect(titles, ['One Piece', 'Berserk']);
  });

  testWidgets('no +1 on books and films', (tester) async {
    await pumpApp(tester, [book, film]);
    expect(find.text('+1'), findsNothing);
  });

  testWidgets('empty states', (tester) async {
    await pumpApp(tester, []);
    expect(find.text('Nothing in progress.'), findsOneWidget);

    await tester.tap(find.text('To start'));
    await tester.pumpAndSettle();
    expect(find.text('Nothing to start.'), findsOneWidget);

    await tester.tap(find.text('To buy'));
    await tester.pumpAndSettle();
    expect(find.text('Nothing to buy.'), findsOneWidget);
  });

  testWidgets('To buy tab hides the type filter and Add', (tester) async {
    await pumpApp(tester, []);
    expect(find.byType(ChoiceChip), findsNWidgets(5));
    expect(find.byTooltip('Add'), findsOneWidget);

    await tester.tap(find.text('To buy'));
    await tester.pumpAndSettle();
    expect(find.byType(ChoiceChip), findsNothing);
    expect(find.byTooltip('Add'), findsNothing);

    // Back on a list, they come back.
    await tester.tap(find.text('To start'));
    await tester.pumpAndSettle();
    expect(find.byType(ChoiceChip), findsNWidgets(5));
    expect(find.byTooltip('Add'), findsOneWidget);
  });

  testWidgets('long title and note do not overflow', (tester) async {
    await pumpApp(tester, [
      manga.copyWith(title: 'A' * 300),
      Entry(
        type: MediaType.film,
        title: 'B' * 300,
        status: EntryStatus.toStart,
        note: 'C' * 2000,
      ),
    ]);
    expect(tester.takeException(), isNull);

    await tester.tap(find.text('To start'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('a manga row shows the volumes to buy', (tester) async {
    await pumpApp(tester, [
      manga.copyWith(missingVolumes: [3, 7, 12]),
    ]);
    expect(find.text('To buy: 3, 7, 12'), findsOneWidget);
    expect(find.text('Vol. 54'), findsOneWidget);
  });

  testWidgets('a to-start manga shows the note, then the volumes to buy', (
    tester,
  ) async {
    await pumpApp(tester, [
      const Entry(
        type: MediaType.manga,
        title: 'Berserk',
        status: EntryStatus.toStart,
        note: 'from Anna',
        missingVolumes: [1, 2],
      ),
    ]);
    await tester.tap(find.text('To start'));
    await tester.pumpAndSettle();

    final note = tester.getTopLeft(find.text('from Anna'));
    final toBuy = tester.getTopLeft(find.text('To buy: 1, 2'));
    expect(note.dy, lessThan(toBuy.dy));
  });

  testWidgets('many volumes to buy do not overflow', (tester) async {
    await pumpApp(tester, [
      manga.copyWith(missingVolumes: [for (var v = 1; v <= 200; v++) v]),
      Entry(
        type: MediaType.manga,
        title: 'B' * 300,
        status: EntryStatus.toStart,
        note: 'C' * 2000,
        missingVolumes: [for (var v = 1; v <= 200; v++) v],
      ),
    ]);
    expect(tester.takeException(), isNull);

    await tester.tap(find.text('To start'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
