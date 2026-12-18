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

void main() {
  late AppDatabase db;
  late EntryRepository repo;

  setUp(() {
    db = testDatabase();
    repo = EntryRepository(db);
  });
  tearDown(() => db.close());

  Future<void> pumpApp(
    WidgetTester tester, [
    List<Entry> entries = const [],
  ]) async {
    for (final e in entries) {
      await repo.add(e);
    }
    await tester.pumpWidget(UnfinishedApp(repository: repo));
    await tester.pumpAndSettle();
  }

  Finder field(String label) => find.widgetWithText(TextFormField, label);

  Future<void> tap(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  Future<void> openNew(WidgetTester tester) =>
      tap(tester, find.byTooltip('Add'));

  // Drift streams need real async; the widget tester runs on a fake clock.
  Future<List<Entry>> stored(WidgetTester tester, EntryStatus status) async =>
      (await tester.runAsync(() => repo.watch(status).first))!;

  testWidgets('add a manga in progress', (tester) async {
    await pumpApp(tester);
    await openNew(tester);
    expect(find.text('New entry'), findsOneWidget);

    await tester.enterText(field('Title'), 'Berserk');
    await tap(tester, find.text('Save'));

    expect(find.text('Berserk'), findsOneWidget);
    expect(find.text('Vol. 1'), findsOneWidget);
  });

  testWidgets('add a book to start with a note', (tester) async {
    await pumpApp(tester);
    await tap(tester, find.text('To start'));
    await openNew(tester);
    await tap(tester, find.text('Book'));
    expect(field('Page (optional)'), findsNothing);

    await tester.enterText(field('Title'), 'Piranesi');
    await tester.enterText(field('Note (optional)'), 'from Anna');
    await tap(tester, find.text('Save'));

    expect(find.text('Piranesi'), findsOneWidget);
    expect(find.text('from Anna'), findsOneWidget);
    expect(
      (await stored(tester, EntryStatus.toStart)).single.type,
      MediaType.book,
    );
  });

  testWidgets('blank title shows Enter a title and saves nothing', (
    tester,
  ) async {
    await pumpApp(tester);
    await openNew(tester);

    await tester.enterText(field('Title'), '   ');
    await tap(tester, find.text('Save'));

    expect(find.text('Enter a title'), findsOneWidget);
    expect(await stored(tester, EntryStatus.inProgress), isEmpty);
  });

  testWidgets('zero volume is rejected', (tester) async {
    await pumpApp(tester);
    await openNew(tester);

    await tester.enterText(field('Title'), 'Berserk');
    await tester.enterText(field('Volume'), '0');
    await tap(tester, find.text('Save'));

    expect(find.text('Must be at least 1'), findsOneWidget);
    expect(await stored(tester, EntryStatus.inProgress), isEmpty);
  });

  testWidgets('empty episode is rejected', (tester) async {
    await pumpApp(tester);
    await openNew(tester);
    await tap(tester, find.text('Series'));

    await tester.enterText(field('Title'), 'Severance');
    await tester.enterText(field('Episode'), '');
    await tap(tester, find.text('Save'));

    expect(find.text('Enter an episode'), findsOneWidget);
    expect(await stored(tester, EntryStatus.inProgress), isEmpty);
  });

  testWidgets('number fields take digits only, at most 6', (tester) async {
    await pumpApp(tester);
    await openNew(tester);

    await tester.enterText(field('Volume'), '-12a3456789');
    final text = tester.widget<EditableText>(
      find.descendant(of: field('Volume'), matching: find.byType(EditableText)),
    );
    expect(text.controller.text, '123456');
  });

  testWidgets('Start moves the entry to In progress at S1 E1', (tester) async {
    await pumpApp(tester, [
      const Entry(
        type: MediaType.series,
        title: 'Severance',
        status: EntryStatus.toStart,
      ),
    ]);
    await tap(tester, find.text('To start'));
    await tap(tester, find.text('Severance'));
    expect(find.text('Finished'), findsNothing);

    await tap(tester, find.text('Start'));
    await tap(tester, find.text('Save'));
    await tap(tester, find.text('In progress'));

    expect(find.text('S1 E1'), findsOneWidget);
    expect(await stored(tester, EntryStatus.toStart), isEmpty);
  });

  testWidgets('Next season sets episode 1', (tester) async {
    await pumpApp(tester, [
      const Entry(
        type: MediaType.series,
        title: 'Severance',
        status: EntryStatus.inProgress,
        season: 2,
        episode: 9,
      ),
    ]);
    await tap(tester, find.text('Severance'));
    expect(find.text('Edit entry'), findsOneWidget);

    await tap(tester, find.text('Next season'));
    await tap(tester, find.text('Save'));

    expect(find.text('S3 E1'), findsOneWidget);
  });

  testWidgets('Finished removes the entry and Undo restores it', (
    tester,
  ) async {
    await pumpApp(tester, [manga]);
    await tap(tester, find.text('One Piece'));

    await tap(tester, find.text('Finished'));
    expect(find.text('One Piece'), findsNothing);
    expect(find.text('Marked as finished'), findsOneWidget);

    await tap(tester, find.text('Undo'));
    expect(find.text('One Piece'), findsOneWidget);
    expect(find.text('Vol. 54'), findsOneWidget);
  });

  testWidgets('Delete removes a to-start entry', (tester) async {
    await pumpApp(tester, [
      const Entry(
        type: MediaType.book,
        title: 'Piranesi',
        status: EntryStatus.toStart,
      ),
    ]);
    await tap(tester, find.text('To start'));
    await tap(tester, find.text('Piranesi'));

    await tap(tester, find.text('Delete'));

    expect(find.text('Deleted'), findsOneWidget);
    expect(await stored(tester, EntryStatus.toStart), isEmpty);
  });

  testWidgets('double tap on Save adds one entry and returns home', (
    tester,
  ) async {
    await pumpApp(tester);
    await openNew(tester);
    await tester.enterText(field('Title'), 'Berserk');

    await tester.tap(find.text('Save'));
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    expect(find.text('Berserk'), findsOneWidget);
    expect(find.byTooltip('Add'), findsOneWidget);
    expect(await stored(tester, EntryStatus.inProgress), hasLength(1));
  });

  testWidgets('double tap on Finished returns home once', (tester) async {
    await pumpApp(tester, [manga]);
    await tap(tester, find.text('One Piece'));

    await tester.ensureVisible(find.text('Finished'));
    await tester.tap(find.text('Finished'));
    await tester.tap(find.text('Finished'));
    await tester.pumpAndSettle();

    expect(find.byTooltip('Add'), findsOneWidget);
    expect(find.text('Marked as finished'), findsOneWidget);
  });

  testWidgets('a new entry has no Finished or Delete', (tester) async {
    await pumpApp(tester);
    await openNew(tester);
    expect(find.text('Finished'), findsNothing);
    expect(find.text('Delete'), findsNothing);
  });

  testWidgets('switching a manga to film drops the volume', (tester) async {
    await pumpApp(tester, [manga]);
    await tap(tester, find.text('One Piece'));

    await tap(tester, find.text('Film'));
    await tap(tester, find.text('Save'));

    expect(find.text('Vol. 54'), findsNothing);
    final got = (await stored(tester, EntryStatus.inProgress)).single;
    expect((got.type, got.volume, got.minute), (MediaType.film, null, null));
  });

  testWidgets('editing keeps the note and changes the title', (tester) async {
    await pumpApp(tester, [manga.copyWith(note: 'with Marco')]);
    await tap(tester, find.text('One Piece'));

    await tester.enterText(field('Title'), 'One Piece (colour)');
    await tap(tester, find.text('Save'));

    final got = (await stored(tester, EntryStatus.inProgress)).single;
    expect(
      (got.title, got.note, got.volume),
      ('One Piece (colour)', 'with Marco', 54),
    );
  });

  group('volumes to buy', () {
    Future<void> addVolumes(WidgetTester tester, String text) async {
      await tester.enterText(field('Volumes to buy'), text);
      await tap(tester, find.text('Add'));
    }

    testWidgets('a volume and a range become sorted chips and are saved', (
      tester,
    ) async {
      await pumpApp(tester, [manga]);
      await tap(tester, find.text('One Piece'));

      await addVolumes(tester, '5-7');
      await addVolumes(tester, '3');
      // A duplicate is ignored without an error.
      await addVolumes(tester, '6');

      final chips = tester
          .widgetList<InputChip>(find.byType(InputChip))
          .map((c) => (c.label as Text).data);
      expect(chips, ['Vol. 3', 'Vol. 5', 'Vol. 6', 'Vol. 7']);
      expect(
        tester.widget<TextFormField>(field('Volumes to buy')).controller!.text,
        isEmpty,
      );

      await tap(tester, find.text('Save'));
      expect(find.text('To buy: 3, 5, 6, 7'), findsOneWidget);
      final got = (await stored(tester, EntryStatus.inProgress)).single;
      expect(got.missingVolumes, [3, 5, 6, 7]);
    });

    testWidgets('bad text shows an error and adds nothing', (tester) async {
      await pumpApp(tester, [manga]);
      await tap(tester, find.text('One Piece'));

      await addVolumes(tester, '9-5');
      expect(find.text('Enter a volume or a range, e.g. 5-9'), findsOneWidget);
      await addVolumes(tester, '0');
      expect(find.text('Must be at least 1'), findsOneWidget);
      await addVolumes(tester, '1-201');
      expect(find.text('At most 200 volumes at a time'), findsOneWidget);
      expect(find.byType(InputChip), findsNothing);

      // A good value clears the error.
      await addVolumes(tester, '2');
      expect(find.text('At most 200 volumes at a time'), findsNothing);
    });

    testWidgets('Save adds the text still in the field', (tester) async {
      await pumpApp(tester, [manga]);
      await tap(tester, find.text('One Piece'));

      await tester.enterText(field('Volumes to buy'), '4');
      await tap(tester, find.text('Save'));

      final got = (await stored(tester, EntryStatus.inProgress)).single;
      expect(got.missingVolumes, [4]);
    });

    testWidgets('Save with bad text in the field shows the error', (
      tester,
    ) async {
      await pumpApp(tester, [manga]);
      await tap(tester, find.text('One Piece'));

      await tester.enterText(field('Volumes to buy'), '0');
      await tap(tester, find.text('Save'));

      expect(find.text('Must be at least 1'), findsOneWidget);
      expect(find.text('Edit entry'), findsOneWidget);
      final got = (await stored(tester, EntryStatus.inProgress)).single;
      expect(got.missingVolumes, isEmpty);
    });

    testWidgets('the X on a chip removes the volume', (tester) async {
      await pumpApp(tester, [
        manga.copyWith(missingVolumes: [3, 7]),
      ]);
      await tap(tester, find.text('One Piece'));

      await tap(tester, find.byTooltip('Remove volume 3'));
      expect(find.text('Vol. 3'), findsNothing);
      await tap(tester, find.text('Save'));

      final got = (await stored(tester, EntryStatus.inProgress)).single;
      expect(got.missingVolumes, [7]);
    });

    testWidgets('a to-start manga has the field, a book does not', (
      tester,
    ) async {
      await pumpApp(tester);
      await tap(tester, find.text('To start'));
      await openNew(tester);
      expect(field('Volumes to buy'), findsOneWidget);

      await tester.enterText(field('Title'), 'Berserk');
      await addVolumes(tester, '1-2');
      await tap(tester, find.text('Save'));
      final got = (await stored(tester, EntryStatus.toStart)).single;
      expect(got.missingVolumes, [1, 2]);

      await tap(tester, find.text('Berserk'));
      await tap(tester, find.text('Book'));
      expect(field('Volumes to buy'), findsNothing);
    });

    testWidgets('switching a manga to book clears them', (tester) async {
      await pumpApp(tester, [
        manga.copyWith(missingVolumes: [3]),
      ]);
      await tap(tester, find.text('One Piece'));

      await tap(tester, find.text('Book'));
      await tap(tester, find.text('Save'));

      expect(find.text('To buy: 3'), findsNothing);
      final got = (await stored(tester, EntryStatus.inProgress)).single;
      expect(got.missingVolumes, isEmpty);
    });

    testWidgets('Undo after Finished brings them back', (tester) async {
      await pumpApp(tester, [
        manga.copyWith(missingVolumes: [3, 7]),
      ]);
      await tap(tester, find.text('One Piece'));

      await tap(tester, find.text('Finished'));
      await tap(tester, find.text('Undo'));

      expect(find.text('To buy: 3, 7'), findsOneWidget);
    });
  });
}
