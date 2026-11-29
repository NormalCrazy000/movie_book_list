/// Port that tells which version of the app is running.
abstract interface class AppInfoSource {
  /// The version name of the running build, e.g. `0.1.0`.
  String get appVersion;
}
