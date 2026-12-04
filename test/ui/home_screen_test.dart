import 'package:flutter_test/flutter_test.dart';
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
    repo = EntryRepository(db);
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
}
