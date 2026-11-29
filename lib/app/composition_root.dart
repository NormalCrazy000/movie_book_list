import 'package:movie_book_list/adapters/persistence/app_database.dart';
import 'package:movie_book_list/adapters/platform/build_app_info_source.dart';
import 'package:movie_book_list/app/app.dart';
import 'package:movie_book_list/application/get_system_info.dart';

/// Creates the adapters and use cases and returns the root widget.
///
/// The only place that knows every module (docs/architecture.md §6).
Future<MovieBookListApp> buildApp() async {
  final database = await AppDatabase.openInAppStorage();
  final getSystemInfo = GetSystemInfo(
    appInfo: const BuildAppInfoSource(),
    storage: DriftStorageHealth(database),
  );
  return MovieBookListApp(getSystemInfo: getSystemInfo);
}
