import 'package:material_ui/material_ui.dart';
import 'package:movie_book_list/application/get_system_info.dart';
import 'package:movie_book_list/ui/about/about_controller.dart';
import 'package:movie_book_list/ui/about/about_screen.dart';
import 'package:movie_book_list/ui/home/home_screen.dart';
import 'package:movie_book_list/ui/l10n/gen/app_localizations.dart';

/// The root widget: theme, localisation and navigation.
class MovieBookListApp extends StatelessWidget {
  /// Creates the app from the use cases the screens need.
  const MovieBookListApp({required this.getSystemInfo, super.key});

  /// Use case behind the *About* screen.
  final GetSystemInfo getSystemInfo;

  @override
  Widget build(BuildContext context) {
    const seed = Colors.indigo;
    return MaterialApp(
      onGenerateTitle: (context) => AppLocalizations.of(context).appTitle,
      theme: ThemeData(colorSchemeSeed: seed),
      darkTheme: ThemeData(colorSchemeSeed: seed, brightness: Brightness.dark),
      // Not AppLocalizations.localizationsDelegates: the generated list still
      // uses flutter_localizations' Material delegate, which does not provide
      // the MaterialLocalizations of package:material_ui.
      localizationsDelegates: const [
        AppLocalizations.delegate,
        ...GlobalMaterialLocalizations.delegates,
      ],
      supportedLocales: AppLocalizations.supportedLocales,
      home: Builder(
        builder: (context) => HomeScreen(
          onOpenAbout: () => Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) {
                final controller = AboutController(getSystemInfo);
                // The screen shows a spinner until load() completes.
                // ignore: discarded_futures
                controller.load();
                return AboutScreen(controller: controller);
              },
            ),
          ),
        ),
      ),
    );
  }
}
