# Dipendenze esterne

> [English](dependencies.md) · **Italiano**

Tutto ciò che questo progetto scarica da fuori del repo, in una sola lista. Ogni voce
è stata approvata dal proprietario con la sua scheda (colonna *Approvato*).

Una riga si aggiunge o si toglie nello stesso commit della dipendenza. Le versioni
**non** sono elencate: la versione esatta, lo SHA, il digest o il checksum stanno nel
file indicato in *Dichiarato in*. Le dipendenze transitive non sono elencate: le
coprono `pubspec.lock` e le scansioni.

Licenze ammesse: MIT, BSD-2-Clause, BSD-3-Clause, Apache-2.0, Zlib, ISC, verificate da
[`tool/check_licenses.dart`](../tool/check_licenses.dart). Qualsiasi altra richiede un
sì esplicito, annotato nella sua riga e nelle `exceptions` dello script.

Ultimo controllo di sicurezza manuale: 2026-11-29, ricerca nel database OSV di drift e
sqlite3 durante il setup, pulito. Il controllo automatico settimanale è il workflow
`security` (GitHub → Actions → security).

L'SDK Flutter, l'SDK Dart, l'SDK Android, Gradle (wrapper) e il JDK sono la toolchain
approvata in [ADR 0004](adr/0004-flutter-and-dart-for-the-app.it.md) e
[ADR 0007](adr/0007-build-toolchain-and-packaging.it.md); i pacchetti inclusi nell'SDK
Flutter (`flutter_localizations`, `flutter_test`, `integration_test`) ne fanno parte.

## Librerie runtime

Incluse nell'APK.

| Nome | Scopo | Licenza | Dichiarato in | Approvato |
| --- | --- | --- | --- | --- |
| drift | Accesso tipizzato e reattivo a SQLite; migrazioni | MIT | [pubspec.yaml](../pubspec.yaml) | 2026-11-29, [ADR 0005](adr/0005-sqlite-with-drift-for-local-persistence.it.md) |
| sqlite3 | Binding Dart; include SQLite nell'app | MIT | [pubspec.yaml](../pubspec.yaml) | 2026-11-29, [ADR 0005](adr/0005-sqlite-with-drift-for-local-persistence.it.md) |
| path_provider | Percorso dello storage privato per il file del database | BSD-3-Clause | [pubspec.yaml](../pubspec.yaml) | 2026-11-29, [ADR 0005](adr/0005-sqlite-with-drift-for-local-persistence.it.md) |
| material_ui | Widget Material 3 (usciti dall'SDK Flutter nella 3.50) | BSD-3-Clause | [pubspec.yaml](../pubspec.yaml) | 2026-11-29, scheda Fase 5 |
| intl | Traduzioni e formati di date/numeri (gen-l10n) | BSD-3-Clause | [pubspec.yaml](../pubspec.yaml) | 2026-11-29, scheda Fase 4 |

## Librerie e tool di sviluppo

| Nome | Scopo | Dove gira | Licenza | Dichiarato in | Approvato |
| --- | --- | --- | --- | --- | --- |
| drift_dev | Generatore di codice di Drift, snapshot dello schema, test di migrazione | locale + CI | MIT | [pubspec.yaml](../pubspec.yaml) | 2026-11-29, [ADR 0005](adr/0005-sqlite-with-drift-for-local-persistence.it.md) |
| build_runner | Esegue i generatori di codice | locale + CI | BSD-3-Clause | [pubspec.yaml](../pubspec.yaml) | 2026-11-29, [ADR 0005](adr/0005-sqlite-with-drift-for-local-persistence.it.md) |
| flutter_lints | Set di regole di lint di base | locale + CI | BSD-3-Clause | [pubspec.yaml](../pubspec.yaml), [analysis_options.yaml](../analysis_options.yaml) | 2026-11-29, scheda Fase 4 |
| zizmor | Audit di sicurezza dei GitHub Actions (eseguito da zizmor-action) | solo CI | MIT | [security.yml](../.github/workflows/security.yml) | 2026-11-29, scheda Fase 4 |

## Plugin di build

Generati da `flutter create` e aggiornati insieme a Flutter (ADR 0007).

| Nome | Scopo | Licenza | Dichiarato in | Approvato |
| --- | --- | --- | --- | --- |
| Android Gradle Plugin (con Android Lint) | Build Android, Lint | Apache-2.0 | [settings.gradle.kts](../android/settings.gradle.kts) | 2026-11-29, [ADR 0007](adr/0007-build-toolchain-and-packaging.it.md) |
| Kotlin Gradle Plugin | Kotlin per l'app host Android | Apache-2.0 | [settings.gradle.kts](../android/settings.gradle.kts) | 2026-11-29, [ADR 0007](adr/0007-build-toolchain-and-packaging.it.md) |
| Flutter Gradle Plugin | Compila l'app Flutter dentro Gradle | BSD-3-Clause | [settings.gradle.kts](../android/settings.gradle.kts) (dall'SDK Flutter) | 2026-11-29, [ADR 0007](adr/0007-build-toolchain-and-packaging.it.md) |

## Hook pre-commit

Nessuno esterno: [`.githooks/`](../.githooks/) contiene semplici script di questo repo.

## Action della CI

Fissate a uno SHA di commit completo nel workflow, con il tag di versione in un commento.

| Nome | Scopo | Licenza | Dichiarato in | Approvato |
| --- | --- | --- | --- | --- |
| actions/checkout | Scarica il codice | MIT | [workflows](../.github/workflows/) | 2026-11-29, scheda Fase 4 |
| actions/setup-java | JDK Temurin 21 | MIT | [ci.yml](../.github/workflows/ci.yml), [release.yml](../.github/workflows/release.yml) | 2026-11-29, scheda Fase 4 |
| subosito/flutter-action | Flutter alla versione di `pubspec.yaml` | MIT | [workflows](../.github/workflows/) | 2026-11-29, scheda Fase 4 |
| reactivecircus/android-emulator-runner | Emulatore Android per i test end-to-end | Apache-2.0 | [ci.yml](../.github/workflows/ci.yml) | 2026-11-29, scheda Fase 4 |
| google/osv-scanner-action | Vulnerabilità note in `pubspec.lock` | Apache-2.0 | [security.yml](../.github/workflows/security.yml) | 2026-11-29, scheda Fase 4 |
| zizmorcore/zizmor-action | Esegue zizmor sui workflow | MIT | [security.yml](../.github/workflows/security.yml) | 2026-11-29, scheda Fase 4 |
| DavidAnson/markdownlint-cli2-action | Lint del Markdown | MIT | [ci.yml](../.github/workflows/ci.yml) | 2026-11-29, scheda Fase 4 |
| lycheeverse/lychee-action | Controllo dei link (offline a ogni run, online ogni settimana) | Apache-2.0 | [ci.yml](../.github/workflows/ci.yml) | 2026-11-29, scheda Fase 4 |
| dependabot/fetch-metadata | Etichetta `needs-approval` sulle PR major di Dependabot | MIT | [dependabot-label.yml](../.github/workflows/dependabot-label.yml) | 2026-11-29, scheda Fase 4 |
| googleapis/release-please-action | PR di release, tag e GitHub Release | Apache-2.0 | [release.yml](../.github/workflows/release.yml) | 2026-11-29, [ADR 0008](adr/0008-release-strategy.it.md) |

## Immagini Docker

| Immagine | Scopo | Usata in | Approvato |
| --- | --- | --- | --- |
| minlag/mermaid-cli (tag + digest) | Disegna ogni diagramma Mermaid | [tool/check_mermaid.sh](../tool/check_mermaid.sh), solo CI | 2026-11-29, scheda Fase 4 |

## Binari e script scaricati

| Nome | Origine | Scopo | Usato in | Approvato |
| --- | --- | --- | --- | --- |
| gitleaks | Release GitHub `gitleaks/gitleaks`, SHA-256 verificato | Ricerca di segreti nella storia git | [security.yml](../.github/workflows/security.yml), solo CI | 2026-11-29, scheda Fase 4 |
| Librerie native SQLite | Release GitHub di `simolus3/sqlite3.dart`, SHA-256 verificato dal build hook di `package:sqlite3` | Il motore SQLite incluso nell'app | build (locale + CI) | 2026-11-29, [ADR 0005](adr/0005-sqlite-with-drift-for-local-persistence.it.md) |

## Servizi

| Nome | Scopo | Dichiarato in | Approvato |
| --- | --- | --- | --- |
| Dependabot (GitHub) | PR settimanali di aggiornamento per `pub` e GitHub Actions, mai unite in automatico | [dependabot.yml](../.github/dependabot.yml) | 2026-11-29, scheda Fase 4 |
