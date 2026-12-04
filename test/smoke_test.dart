import 'package:flutter_test/flutter_test.dart';
import 'package:unfinished/data/entry_repository.dart';
import 'package:unfinished/ui/app.dart';

import 'helpers/test_database.dart';

void main() {
  testWidgets('app starts', (tester) async {
    final db = testDatabase();
    addTearDown(db.close);

    await tester.pumpWidget(UnfinishedApp(repository: EntryRepository(db)));
    await tester.pumpAndSettle();

    expect(find.text('Unfinished'), findsOneWidget);
  });
}
