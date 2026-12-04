import 'package:material_ui/material_ui.dart';
import 'package:unfinished/data/entry_repository.dart';
import 'package:unfinished/ui/home_screen.dart';

/// The root widget: Material 3 theme following the system light/dark mode.
class UnfinishedApp extends StatelessWidget {
  /// Creates the app on top of [repository].
  const UnfinishedApp({required this.repository, super.key});

  /// Where the entries are stored.
  final EntryRepository repository;

  @override
  Widget build(BuildContext context) {
    const seed = Colors.teal;
    return MaterialApp(
      title: 'Unfinished',
      theme: ThemeData(colorSchemeSeed: seed),
      darkTheme: ThemeData(colorSchemeSeed: seed, brightness: Brightness.dark),
      themeMode: ThemeMode.system,
      home: HomeScreen(repository: repository),
    );
  }
}
