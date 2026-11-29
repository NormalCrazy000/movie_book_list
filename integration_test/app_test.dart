import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:movie_book_list/main.dart' as app;

// End-to-end on a real device or emulator: the real composition root, real
// SQLite file, real build version (gate 6c).
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('starts, opens About, shows the version and SQLite', (
    tester,
  ) async {
    await app.main();
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip(RegExp('About|Informazioni')));
    await tester.pumpAndSettle();

    expect(find.textContaining(RegExp(r'^SQLite 3\.')), findsOneWidget);
    expect(find.text('unknown'), findsNothing);
  });
}
