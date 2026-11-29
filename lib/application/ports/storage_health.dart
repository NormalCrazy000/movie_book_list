/// Port that checks that the local storage engine is reachable.
abstract interface class StorageHealth {
  /// The version of the storage engine (e.g. the SQLite version).
  ///
  /// Throws if the storage cannot be opened or queried.
  Future<String> engineVersion();
}
