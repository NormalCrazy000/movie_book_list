import 'package:flutter_test/flutter_test.dart';
import 'package:movie_book_list/application/get_system_info.dart';
import 'package:movie_book_list/application/ports/app_info_source.dart';
import 'package:movie_book_list/application/ports/storage_health.dart';

final class _FakeAppInfo implements AppInfoSource {
  @override
  String get appVersion => '1.2.3';
}

final class _FakeStorage implements StorageHealth {
  _FakeStorage({this.fail = false});
  final bool fail;

  @override
  Future<String> engineVersion() async =>
      fail ? throw StateError('storage down') : 'SQLite 3.0.0';
}

void main() {
  test('returns the app version and the storage engine version', () async {
    final useCase = GetSystemInfo(
      appInfo: _FakeAppInfo(),
      storage: _FakeStorage(),
    );

    final info = await useCase();

    expect(info.appVersion, '1.2.3');
    expect(info.storageVersion, 'SQLite 3.0.0');
  });

  test('propagates a storage failure', () async {
    final useCase = GetSystemInfo(
      appInfo: _FakeAppInfo(),
      storage: _FakeStorage(fail: true),
    );

    await expectLater(useCase(), throwsStateError);
  });
}
