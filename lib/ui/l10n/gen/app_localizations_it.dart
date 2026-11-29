// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Italian (`it`).
class AppLocalizationsIt extends AppLocalizations {
  AppLocalizationsIt([String locale = 'it']) : super(locale);

  @override
  String get appTitle => 'Le mie liste';

  @override
  String get homeEmpty => 'Ancora niente qui.';

  @override
  String get aboutTitle => 'Informazioni';

  @override
  String get aboutVersion => 'Versione';

  @override
  String get aboutStorage => 'Archivio';

  @override
  String get aboutPrivacy =>
      'Tutti i dati restano su questo dispositivo. L\'app non si collega mai a internet.';

  @override
  String get errorGeneric => 'Qualcosa è andato storto.';
}
