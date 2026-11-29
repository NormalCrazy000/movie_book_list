import 'package:movie_book_list/application/ports/app_info_source.dart';
import 'package:movie_book_list/application/ports/storage_health.dart';

/// What the *About* screen shows about the running app.
final class SystemInfo {
  /// Creates the info shown on the *About* screen.
  const SystemInfo({required this.appVersion, required this.storageVersion});

  /// The app's version name, from `pubspec.yaml` at build time.
  final String appVersion;

  /// The version of the storage engine the app talks to.
  final String storageVersion;
}

/// Use case: collect the app version and check the local storage.
final class GetSystemInfo {
  /// Creates the use case from its ports.
  const GetSystemInfo({required this._appInfo, required this._storage});

  final AppInfoSource _appInfo;
  final StorageHealth _storage;

  /// Returns the version and storage info; throws if storage is unreachable.
  Future<SystemInfo> call() async => SystemInfo(
    appVersion: _appInfo.appVersion,
    storageVersion: await _storage.engineVersion(),
  );
}
