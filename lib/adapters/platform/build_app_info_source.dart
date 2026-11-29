import 'package:flutter/services.dart';
import 'package:movie_book_list/application/ports/app_info_source.dart';

/// Reads the version that the Flutter tool embedded at build time
/// (`version:` in `pubspec.yaml`, or `--build-name`).
final class BuildAppInfoSource implements AppInfoSource {
  /// Creates the adapter.
  const BuildAppInfoSource();

  @override
  String get appVersion => appBuildName ?? 'unknown';
}
