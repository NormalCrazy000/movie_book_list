// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'My lists';

  @override
  String get homeEmpty => 'Nothing here yet.';

  @override
  String get aboutTitle => 'About';

  @override
  String get aboutVersion => 'Version';

  @override
  String get aboutStorage => 'Storage';

  @override
  String get aboutPrivacy =>
      'All data stays on this device. The app never connects to the internet.';

  @override
  String get errorGeneric => 'Something went wrong.';
}
