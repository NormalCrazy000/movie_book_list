import 'package:material_ui/material_ui.dart';
import 'package:movie_book_list/ui/about/about_controller.dart';
import 'package:movie_book_list/ui/l10n/gen/app_localizations.dart';

/// Shows the app version, the storage check and the privacy statement.
class AboutScreen extends StatelessWidget {
  /// Creates the screen bound to [controller].
  const AboutScreen({required this.controller, super.key});

  /// Source of the screen's state.
  final AboutController controller;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.aboutTitle)),
      body: ListenableBuilder(
        listenable: controller,
        builder: (context, _) => switch (controller.state) {
          AboutLoading() => const Center(child: CircularProgressIndicator()),
          AboutFailed() => Center(child: Text(l10n.errorGeneric)),
          AboutLoaded(:final info) => ListView(
            children: [
              ListTile(
                title: Text(l10n.aboutVersion),
                subtitle: Text(info.appVersion, key: const Key('appVersion')),
              ),
              ListTile(
                title: Text(l10n.aboutStorage),
                subtitle: Text(info.storageVersion),
              ),
              ListTile(subtitle: Text(l10n.aboutPrivacy)),
            ],
          ),
        },
      ),
    );
  }
}
