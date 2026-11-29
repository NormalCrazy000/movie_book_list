# 0007. Build con il tool Flutter e Gradle, toolchain fissata, APK firmato

- Stato: accettato
- Data: 2026-11-29

> [English](0007-build-toolchain-and-packaging.md) · **Italiano**

## Contesto

L'app Android deve essere compilata allo stesso modo in locale e in CI, e installata
come APK che si aggiorna sempre sopra la versione precedente (stesso application id,
stessa chiave di firma, `versionCode` crescente).

## Opzioni considerate

1. **Tool Flutter + `pub` + Gradle wrapper Android generato da Flutter**, versione di
   Flutter fissata in `pubspec.yaml` (`environment: flutter:`) e letta dalla CI: la
   build Flutter standard / il proprietario tiene un'installazione globale di Flutter.
2. **FVM** (Flutter Version Management) per fissare Flutter per progetto / un tool in
   più da installare; non serve per un solo progetto.
3. **Una configurazione Gradle personalizzata** / contro le convenzioni di Flutter.

## Decisione

Opzione 1:

- **Package manager**: `pub` (`flutter pub`), lockfile `pubspec.lock` committato.
- **Versioni fissate**: Flutter **3.50.1** in `pubspec.yaml`, Dart `^3.14.0`,
  **JDK 21** (il JDK che Flutter usa già sulla macchina del proprietario, da Android
  Studio; supportato dall'Android Gradle Plugin generato da Flutter; la CI usa Temurin 21), Gradle tramite il wrapper.
- **Application id**: `dev.normalcrazy.movie_book_list` (non si può cambiare dopo la
  prima installazione senza perdere i dati: da confermare dal proprietario).
- **minSdk Android**: il default di Flutter (`flutter.minSdkVersion`).
- **Packaging**: le build di release sono `flutter build apk --release`, firmate con un
  keystore di release il cui file e le cui password esistono solo come segreti di
  GitHub Actions (e nel backup offline del proprietario). Le build debug usano la
  chiave di debug.
- **Version code**: calcolato dalla versione SemVer (ADR 0008), così cresce sempre.

## Conseguenze

- Un solo APK universale (tutte le ABI) per semplificare l'installazione; si divide
  per ABI solo se la dimensione diventa un problema.
- Perdere il keystore vuol dire non poter più installare aggiornamenti sopra l'app
  esistente (serve disinstallare, dati persi se non esportati prima in CSV): il
  proprietario ne tiene un backup offline.
- Da rivedere se: l'app arriva sul Play Store (allora App Bundle e Play App Signing).
