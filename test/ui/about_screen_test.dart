import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:movie_book_list/app/app.dart';
import 'package:movie_book_list/application/get_system_info.dart';
import 'package:movie_book_list/application/ports/app_info_source.dart';
import 'package:movie_book_list/application/ports/storage_health.dart';

final class _FakeAppInfo implements AppInfoSource {
  @override
  String get appVersion => '9.8.7';
}

final class _FakeStorage implements StorageHealth {
  _FakeStorage({this.fail = false});
  final bool fail;

  @override
  Future<String> engineVersion() async =>
      fail ? throw StateError('down') : 'SQLite 3.99.0';
}

Widget _app({bool storageFails = false}) => MovieBookListApp(
  getSystemInfo: GetSystemInfo(
    appInfo: _FakeAppInfo(),
    storage: _FakeStorage(fail: storageFails),
  ),
);

void main() {
  testWidgets('opens About from home and shows version and storage', (
    tester,
  ) async {
    await tester.pumpWidget(_app());
    expect(find.text('Nothing here yet.'), findsOneWidget);

    await tester.tap(find.byTooltip('About'));
    await tester.pumpAndSettle();

    expect(find.text('9.8.7'), findsOneWidget);
    expect(find.text('SQLite 3.99.0'), findsOneWidget);
  });

  testWidgets('shows a generic error when storage is unreachable', (
    tester,
  ) async {
    await tester.pumpWidget(_app(storageFails: true));
    await tester.tap(find.byTooltip('About'));
    await tester.pumpAndSettle();

    expect(find.text('Something went wrong.'), findsOneWidget);
  });

  testWidgets('speaks Italian on an Italian device', (tester) async {
    tester.platformDispatcher.localesTestValue = const [Locale('it')];
    addTearDown(tester.platformDispatcher.clearLocalesTestValue);

    await tester.pumpWidget(_app());

    expect(find.text('Ancora niente qui.'), findsOneWidget);
  });
}
