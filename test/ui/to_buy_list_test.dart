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
  missingVolumes: [55, 60],
);

void main() {
  late AppDatabase db;
  late EntryRepository repo;

  setUp(() {
    db = testDatabase();
    repo = EntryRepository(db);
  });
  tearDown(() => db.close());

  /// Opens the app on the *To buy* tab with [entries] stored.
  Future<void> pumpToBuy(WidgetTester tester, List<Entry> entries) async {
    for (final e in entries) {
      await repo.add(e);
    }
    await tester.pumpWidget(UnfinishedApp(repository: repo));
    await tester.pumpAndSettle();
    await tester.tap(find.text('To buy'));
    await tester.pumpAndSettle();
  }

  Future<void> tap(WidgetTester tester, Finder finder) async {
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  // Drift streams need real async; the widget tester runs on a fake clock.
  Future<List<Entry>> toBuy(WidgetTester tester) async =>
      (await tester.runAsync(() => repo.watchToBuy().first))!;

  testWidgets('shows each manga with its volumes, by title', (tester) async {
    await pumpToBuy(tester, [
      manga,
      const Entry(
        type: MediaType.manga,
        title: 'Berserk',
        status: EntryStatus.toStart,
        missingVolumes: [1],
      ),
      manga.copyWith(title: 'Akira', missingVolumes: []),
    ]);

    final titles = tester
        .widgetList<Text>(find.byType(Text))
        .map((t) => t.data)
        .where((d) => d == 'One Piece' || d == 'Berserk' || d == 'Akira')
        .toList();
    expect(titles, ['Berserk', 'One Piece']);
    expect(find.text('Vol. 55'), findsOneWidget);
    expect(find.text('Vol. 60'), findsOneWidget);
    expect(find.text('Vol. 1'), findsOneWidget);
  });

  testWidgets('empty tab', (tester) async {
    await pumpToBuy(tester, [manga.copyWith(missingVolumes: [])]);
    expect(find.text('Nothing to buy.'), findsOneWidget);
  });

  testWidgets('Cancel keeps the volume', (tester) async {
    await pumpToBuy(tester, [manga]);

    await tap(tester, find.text('Vol. 55'));
    expect(find.text('Mark Vol. 55 of One Piece as bought?'), findsOneWidget);
    await tap(tester, find.text('Cancel'));

    expect(find.text('Vol. 55'), findsOneWidget);
    expect((await toBuy(tester)).single.missingVolumes, [55, 60]);
  });

  testWidgets('Bought removes the volume', (tester) async {
    await pumpToBuy(tester, [manga]);

    await tap(tester, find.text('Vol. 55'));
    await tap(tester, find.text('Bought'));

    expect(find.text('Vol. 55'), findsNothing);
    expect(find.text('Vol. 60'), findsOneWidget);
    expect((await toBuy(tester)).single.missingVolumes, [60]);
  });

  testWidgets('buying the last volume removes the manga', (tester) async {
    await pumpToBuy(tester, [
      manga.copyWith(missingVolumes: [55]),
    ]);

    await tap(tester, find.text('Vol. 55'));
    await tap(tester, find.text('Bought'));

    expect(find.text('One Piece'), findsNothing);
    expect(find.text('Nothing to buy.'), findsOneWidget);
  });

  testWidgets('tapping the title opens the manga', (tester) async {
    await pumpToBuy(tester, [manga]);

    await tap(tester, find.text('One Piece'));

    expect(find.text('Edit entry'), findsOneWidget);
  });

  testWidgets('Delete from the tab and Undo bring the manga back', (
    tester,
  ) async {
    await pumpToBuy(tester, [manga]);

    await tap(tester, find.text('One Piece'));
    await tester.ensureVisible(find.text('Delete'));
    await tap(tester, find.text('Delete'));
    expect(find.text('One Piece'), findsNothing);
    expect(find.text('Nothing to buy.'), findsOneWidget);

    await tap(tester, find.text('Undo'));
    expect(find.text('One Piece'), findsOneWidget);
    expect(find.text('Vol. 55'), findsOneWidget);
    expect(find.text('Vol. 60'), findsOneWidget);
  });
}
