# Risoluzione dei problemi

> [English](troubleshooting.md) · **Italiano**

| Sintomo | Causa | Soluzione |
| --- | --- | --- |
| "App non installata" / "conflitto di pacchetti" durante l'aggiornamento | L'app installata è firmata con un'altra chiave (es. una build debug, o una chiave di release persa) | Esporta in CSV, disinstalla, installa il nuovo APK, importa. Le build debug hanno id `….debug` e non vanno mai in conflitto |
| La schermata *Informazioni* mostra un errore invece della versione di SQLite | Il file del database non si è aperto | Riavvia l'app; se persiste, esporta ciò che puoi e reinstalla. Segnalalo con la versione mostrata |
| Job CI `dart`: "generated files are stale" | `*.g.dart`, `lib/ui/l10n/gen/` o `drift_schemas/` non rigenerati | `flutter gen-l10n && dart run build_runner build --delete-conflicting-outputs`, poi commit |
| Job CI `android`: fallisce il controllo privacy del manifest | Un nuovo plugin ha aggiunto il permesso `INTERNET` o attivato il backup | Togli il plugin, oppure (solo con un ADR) rimuovi il permesso con `tools:node="remove"` |
| Fallisce `commit-title` | Il titolo della PR non è un Conventional Commit | Rinomina la PR, es. `feat(list): filter by status` |
| `flutter pub get` in locale si lamenta della versione di Flutter | Il Flutter locale è diverso da `environment: flutter:` in `pubspec.yaml` | Aggiorna Flutter a quella versione |
