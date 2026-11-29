import 'package:material_ui/material_ui.dart';
import 'package:movie_book_list/ui/l10n/gen/app_localizations.dart';

/// The start screen. The lists of titles arrive with the first features.
class HomeScreen extends StatelessWidget {
  /// Creates the screen; [onOpenAbout] opens the *About* screen.
  const HomeScreen({required this.onOpenAbout, super.key});

  /// Called when the user taps the info button.
  final VoidCallback onOpenAbout;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.appTitle),
        actions: [
          IconButton(
            icon: const Icon(Icons.info_outline),
            tooltip: l10n.aboutTitle,
            onPressed: onOpenAbout,
          ),
        ],
      ),
      body: Center(child: Text(l10n.homeEmpty)),
    );
  }
}
