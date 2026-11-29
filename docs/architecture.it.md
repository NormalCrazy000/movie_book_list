# Architettura di movie_book_list

> [English](architecture.md) · **Italiano**

Documento vivo. Si modifica con una PR; ogni decisione significativa ha un ADR in
`docs/adr/`. Le due versioni (inglese e italiano) si aggiornano insieme (ADR 0001).

## 1. Contesto e obiettivo

App personale, **offline e senza account**, per tenere traccia di **manga, anime, film,
serie TV e libri**: quelli finiti, quelli in corso (da finire) e quelli che si vogliono
iniziare. La usa **una sola persona** (il proprietario), all'inizio solo su **Android**,
ma lo stack deve permettere di portarla in seguito su altre piattaforme (iOS, desktop,
web) senza riscriverla.

I dati restano **solo sul dispositivo**: non c'è backend, sincronizzazione né
chiamate di rete. Il passaggio di dati da e verso l'esterno avviene solo con
**import/export CSV** avviato dall'utente.

Forma: app mobile installata tramite **APK firmato** pubblicato come release su GitHub.

## 2. Casi d'uso principali

Solo i nomi: ognuno diventa una feature con `feature-workflow`.

1. Aggiungere un titolo a mano (tipo, titolo, stato).
2. Cambiare lo stato di un titolo: *voglio iniziare* → *in corso* → *finito*.
3. Aggiornare il progresso: episodio (anime/serie), volume o capitolo (manga), pagina
   o capitolo (libro).
4. Indicare dove lo si sta guardando o leggendo (es. "Crunchyroll", "Netflix",
   "cartaceo").
5. Modificare ed eliminare un titolo.
6. Vedere la lista filtrata per tipo e per stato.
7. Cercare un titolo per nome.
8. Esportare tutto in CSV.
9. Importare da CSV (anche come ripristino di un backup).

## 3. Attributi di qualità (in ordine)

| # | Attributo | Target (misurabile) |
| --- | --- | --- |
| 1 | **Privacy dei dati** | Il manifest Android della build di release **non** contiene il permesso `INTERNET` (verificato in CI). Nessun SDK di analytics, crash reporting o pubblicità. I dati sono salvati solo nello storage privato dell'app; l'export avviene solo su un file scelto dall'utente. |
| 2 | **Offline** | Il 100% delle funzioni è disponibile in modalità aereo. Nessuna funzione dipende dalla rete. |
| 2 | **Velocità** | Avvio a freddo < 2 s su un Android di fascia media; lista di 5.000 titoli fluida (senza scatti visibili, ~60 fps); ricerca e filtri < 100 ms su 5.000 titoli; import CSV di 5.000 righe < 5 s. |
| 3 | **Semplicità di manutenzione** | Un solo linguaggio per tutta l'app; logica di dominio senza dipendenze dal framework UI; regole sulle dipendenze tra moduli verificate da un tool; poche dipendenze esterne, ognuna approvata. |
| 3 | **Integrità dei dati** (conseguenza di privacy e offline: non esiste una copia sul server) | Le migrazioni del database non perdono mai dati (test su ogni migrazione). Export → import di un CSV restituisce gli stessi dati (test di round-trip). |
| 4 | **Aspetto e UX** | Material Design 3, tema chiaro e scuro; le azioni frequenti (cambio stato, +1 episodio) si fanno con un tocco dalla lista. |
| 5 | **Scalabilità** | Fino a 10.000 titoli sullo stesso dispositivo senza peggiorare i target di velocità. Multi-utente: non richiesto. |

## 4. Vincoli e non-obiettivi

### Vincoli

- Piattaforma iniziale: **Android**. Lo stack deve essere multipiattaforma e leggero.
- **Nessun backend** e **nessun login**.
- Inserimento dei titoli **solo a mano**: nessun catalogo esterno.
- Budget: **0 €**. Nessuna pubblicazione sugli store per ora (niente costi Play Store).
- Visibilità del repository: **privato** (ADR 0002). I minuti di
  GitHub Actions del piano gratuito sono limitati, quindi la CI deve restare leggera.
- Git hosting e CI: **GitHub + GitHub Actions**, monorepo.
- Release: **versioni numerate** con un **APK firmato sempre con la stessa chiave**,
  così si aggiorna sopra la versione installata senza disinstallarla. La release nasce
  da una **PR di release che approva e unisce il proprietario**. La chiave di firma non
  entra mai nel repository: resta un segreto di GitHub Actions, con un backup offline
  tenuto dal proprietario.

### Non-obiettivi

- Funzioni social, profili, condivisione di liste.
- Raccomandazioni.
- Sincronizzazione tra dispositivi, cloud, account.
- Chiamate di rete di qualsiasi tipo (cataloghi, copertine scaricate, notifiche di
  nuovi episodi).
- Pubblicazione su Play Store o App Store (rinviata, non esclusa).
- Multi-utente.

## 5. Stack tecnologico

| Area | Scelta | Versione | ADR |
| --- | --- | --- | --- |
| Lingua della documentazione | Inglese (riferimento) + italiano | – | [0001](adr/0001-documentation-in-english-and-italian.it.md) |
| Visibilità del repository | Privato | – | [0002](adr/0002-repository-visibility-private.it.md) |
| Licenza del progetto | Nessuna, tutti i diritti riservati | – | [0003](adr/0003-project-licence.it.md) |
| Linguaggio e framework UI | Dart + Flutter | Dart 3.14.0, Flutter 3.50.1 | [0004](adr/0004-flutter-and-dart-for-the-app.it.md) |
| Persistenza | SQLite tramite Drift | drift 2.35.4, drift_dev 2.35.3, sqlite3 3.9.2, path_provider 2.1.6, build_runner 2.17.1 | [0005](adr/0005-sqlite-with-drift-for-local-persistence.it.md) |
| Gestione dello stato e collegamento | Strumenti integrati di Flutter + iniezione via costruttore | – | [0006](adr/0006-built-in-state-management-and-manual-wiring.it.md) |
| Build, package manager, packaging | Tool Flutter + pub + Gradle wrapper, JDK 21, APK universale firmato | – | [0007](adr/0007-build-toolchain-and-packaging.it.md) |
| Release | SemVer, release-please, APK su GitHub Releases | release-please-action 5.0.0 | [0008](adr/0008-release-strategy.it.md) |

## 6. Architettura

### Stile

**Monolite modulare con porte e adapter**, dentro un solo package Flutter:

- **domain**: entità, value object e le *porte* del dominio (interfacce astratte come
  `MediaRepository`). Dart puro: niente Flutter, niente Drift, niente `dart:io`.
- **application**: i casi d'uso (aggiungere un titolo, cambiare stato, aggiornare il
  progresso, esportare…). Dipende solo dal dominio. Le porte per esigenze non di
  dominio (versione dell'app, stato dell'archivio) stanno in `lib/application/ports/`.
- **adapters**: le implementazioni delle porte: `persistence` (Drift/SQLite), più
  avanti `csv`. Conoscono il dominio, mai la UI.
- **ui**: schermate Flutter, widget e i loro controller (ADR 0006). Chiamano i casi
  d'uso, mai gli adapter.
- **app**: la composition root (`lib/main.dart`, `lib/app/`): crea il database, gli
  adapter, i casi d'uso e i controller, e avvia l'app. L'unico punto che conosce tutti
  i moduli.

Un solo package (invece di un package Dart per modulo) tiene semplice la build per un
solo sviluppatore. I confini sono garantiti da un test di architettura invece che da
file `pubspec.yaml` separati.

### Contesto del sistema e container

```mermaid
flowchart LR
  owner([Proprietario<br/>unico utente])
  subgraph phone[Telefono Android]
    app[App movie_book_list<br/>Flutter]
    db[(Database SQLite<br/>storage privato dell'app)]
    picker[Selettore file Android<br/>Storage Access Framework]
    csv[/File CSV<br/>scelto dall'utente/]
  end
  gh[GitHub Releases<br/>APK firmato]

  owner -->|usa| app
  app -->|legge / scrive| db
  app -->|export / import tramite| picker
  picker --> csv
  owner -.->|scarica e installa gli aggiornamenti| gh
```

L'app non ha nessun collegamento di rete: l'unica freccia che esce dal telefono è il
proprietario che scarica a mano un nuovo APK.

```mermaid
flowchart TB
  subgraph app[App Flutter]
    ui[ui<br/>schermate, widget, controller]
    application[application<br/>casi d'uso]
    domain[domain<br/>entità, porte]
    persistence[adapters/persistence<br/>repository Drift]
    csvad[adapters/csv<br/>più avanti]
    root[app<br/>composition root]
  end
  sqlite[(SQLite)]

  root --> ui
  root --> application
  root --> persistence
  root --> csvad
  ui --> application
  ui --> domain
  application --> domain
  persistence -->|implementa le porte di| domain
  csvad -->|implementa le porte di| domain
  persistence --> sqlite
```

### Moduli e regole sulle dipendenze

| Modulo | Percorso | Responsabilità | Può dipendere da |
| --- | --- | --- | --- |
| domain | `lib/domain/` | Entità (`MediaItem`, `MediaType`, `Status`, progresso), validazione, porte | solo `dart:core`, `dart:async`, `dart:collection`, `dart:math` |
| application | `lib/application/` | Casi d'uso, una classe per caso d'uso | domain |
| adapters | `lib/adapters/<nome>/` | Implementazioni delle porte (persistence, platform; csv più avanti) | domain, solo `application/ports/`, Flutter, le proprie librerie (Drift, sqlite3, path_provider) |
| ui | `lib/ui/` | Schermate, widget, controller, stringhe della UI (`lib/ui/l10n/`) | application, domain, Flutter, material_ui, intl |
| app | `lib/main.dart`, `lib/app/` | Collegamento e avvio | tutto |

Regole aggiuntive:

- Nessun modulo può importare librerie di rete (`package:http`, `package:dio`,
  `HttpClient` di `dart:io`, `package:web_socket_channel`…): i dati non lasciano mai il
  dispositivo. Il controllo del manifest di release (nessun permesso `INTERNET`) fa da
  rinforzo.
- Gli import dentro `lib/` usano `package:movie_book_list/...` (niente import
  relativi), così le regole si controllano in modo affidabile.
- Il codice generato (`*.g.dart`) appartiene al modulo del file che l'ha generato.

Garantite da: `test/architecture/architecture_test.dart`, un test semplice (nessuna
libreria in più) che legge ogni import in `lib/` e fallisce su qualunque import non
permesso dalla tabella sopra. Gira insieme agli altri test, in locale e in CI.

### Struttura delle cartelle

```text
.
├── AGENTS.md  CLAUDE.md  README.md  README.it.md  TODO.md  TODO.it.md  CHANGELOG.md
├── pubspec.yaml  pubspec.lock  analysis_options.yaml  build.yaml  l10n.yaml
├── .editorconfig  .gitignore
├── release-please-config.json  .release-please-manifest.json
├── android/                    generata da Flutter (unica piattaforma per ora)
├── lib/
│   ├── main.dart               entry point, chiama la composition root
│   ├── app/                    composition root, widget App, tema
│   ├── domain/                 entità, value object, porte
│   ├── application/            casi d'uso
│   ├── adapters/
│   │   ├── persistence/        database Drift, tabelle, implementazioni dei repository
│   │   └── platform/           info di build (versione dell'app)
│   └── ui/                     schermate, widget, controller
│       └── l10n/               app_en.arb, app_it.arb (+ gen/, generati)
├── drift_schemas/              snapshot dello schema, uno per versione
├── test/                       rispecchia lib/
│   ├── domain/  application/  ui/
│   ├── adapters/persistence/   SQLite reale (in memoria) + test di migrazione
│   └── architecture/           regole sulle dipendenze
├── integration_test/           end-to-end: emulatore in CI, telefono del proprietario in locale
├── tool/                       script di controllo (copertura, licenze, docs, manifest…)
├── .githooks/                  hook pre-commit e commit-msg
├── docs/                       questa documentazione (EN + IT)
└── .github/
    ├── workflows/              ci.yml  security.yml  release.yml
    └── dependabot.yml o renovate.json
```

Le altre piattaforme si aggiungono in seguito con
`flutter create --platforms=<ios|linux|...> .`, senza toccare `lib/`.

## 7. Convenzioni trasversali

- **Configurazione e segreti**: l'app non ha configurazione a runtime né segreti. Gli
  unici segreti sono il keystore di release con le sue password e il token di
  release-please: solo segreti di GitHub Actions, scritti in file temporanei durante
  il job di release. `android/key.properties`, `*.jks` e `*.keystore` sono in
  `.gitignore`.
- **Gestione degli errori**: il dominio valida i propri input e lancia errori di
  dominio tipizzati (una gerarchia sealed `DomainError`); gli adapter traducono gli
  errori del database in errori di dominio; i controller li intercettano ed espongono
  un messaggio leggibile; la UI lo mostra (SnackBar o in linea). Gli errori inattesi
  sono intercettati da `FlutterError.onError` / `PlatformDispatcher.onError` e mostrati
  come messaggio generico, mai inviati da nessuna parte.
- **Logging e osservabilità**: `log()` di `dart:developer` solo nelle build debug;
  niente logging remoto, analytics o crash reporting (privacy). I log non contengono
  mai titoli o altri dati dell'utente, solo id e tipi di errore. La versione dell'app è
  visibile in una schermata *Informazioni* (il walking skeleton).
- **Contratto esterno (nessuna API HTTP)**: l'app non ha API. L'unico formato esterno è
  il **file CSV** di import/export, documentato in `docs/api/csv-format.md` quando si
  costruisce la feature: UTF-8, riga di intestazione, una riga per titolo, una versione
  del formato. Una modifica che rende illeggibili i file vecchi è una modifica
  incompatibile (ADR 0008).
- **Persistenza e migrazioni**: lo `schemaVersion` di Drift parte da 1; ogni modifica
  lo aumenta, salva uno snapshot in `drift_schemas/`
  (`dart run drift_dev make-migrations`) e aggiunge un test di migrazione (drift_dev
  genera i file di test quando le versioni dello schema sono almeno due). Le migrazioni
  non cancellano mai dati dell'utente. Date in UTC, mostrate nell'ora locale.
- **Debug e release**: le build debug usano il suffisso `.debug` nell'application id,
  così una build di sviluppo sul telefono del proprietario non impedisce mai di
  installare la release firmata.
- **Accessibilità e tema**: Material 3, tema chiaro e scuro secondo il sistema,
  etichette semantiche sui pulsanti con sola icona.
- **Localizzazione**: la UI è in **italiano e inglese**, secondo la lingua del dispositivo
  (inglese come riserva), con `gen-l10n` di Flutter (`flutter_localizations` dell'SDK +
  `intl`): stringhe in `lib/ui/l10n/app_en.arb` e `app_it.arb`, mai scritte nei widget. Un
  test fallisce se una chiave manca in uno dei due file.
- **Versioni e release**: SemVer da `pubspec.yaml`, PR di release-please unita dal
  proprietario, APK firmato su GitHub Releases (ADR 0008).

## 8. Strategia di test

| Livello | Ambito | Framework | Posizione | Dove gira |
| --- | --- | --- | --- | --- |
| Unit | domain, application, controller (con porte finte) | `flutter_test` (SDK) | `test/domain/`, `test/application/`, `test/ui/` | locale + CI |
| Integrazione | adapter di persistenza su **SQLite reale** in memoria (`NativeDatabase.memory()`), senza Docker | `flutter_test` | `test/adapters/persistence/` | locale + CI |
| Migrazione | ogni versione dello schema si aggiorna all'ultima senza perdere dati (generati da `drift_dev`) | `flutter_test` | `test/adapters/persistence/migrations/` | locale + CI |
| Widget | le schermate si disegnano e reagiscono ai tocchi, con casi d'uso finti | `flutter_test` | `test/ui/` | locale + CI |
| Architettura | le regole sulle dipendenze del §6 | `flutter_test` | `test/architecture/` | locale + CI |
| End-to-end | l'app vera su emulatore Android: avvio, aggiunta di un titolo, lo si vede | `integration_test` (SDK) | `integration_test/` | CI (emulatore) sulla PR di release e a mano; in locale sul telefono del proprietario via adb (sua scelta) |

- Nomi: `<file>_test.dart` nel percorso speculare; i nomi dei test descrivono il
  comportamento ("sposta un titolo da in corso a finito").
- Il comando locale di default (`flutter test`) non richiede nulla oltre all'SDK
  Flutter.
- Un test di prestazioni (5.000 titoli: ricerca e filtro < 100 ms sull'adapter di
  persistenza) ha il tag `perf` e si lancia su richiesta, non come gate: i tempi sui
  runner condivisi della CI sono troppo variabili.
- **Obiettivo di copertura**: ≥ 80% delle righe su `lib/domain/` e `lib/application/`
  (file generati esclusi), verificato in CI da `flutter test --coverage`. UI e
  collegamento sono coperti da test widget ed end-to-end, non da una percentuale.

## 9. Controlli di qualità e sicurezza

I tool *nativi* arrivano con l'SDK Flutter, l'SDK Android o i nostri script in `tool/`
e girano in locale e in CI; quelli *solo CI* sono action o immagini fissate e non
vengono mai installati sulla macchina del proprietario (a meno che non lo scelga lui).

| # | Controllo | Tool | Classe | Pre-commit | CI | Fallisce su |
| --- | --- | --- | --- | --- | --- | --- |
| 1 | Formatter | `dart format` (SDK) | nativo | sì | `ci.yml` | un file non formattato |
| 2 | Linter | `flutter analyze` + `flutter_lints` + regole extra in `analysis_options.yaml` | nativo | sì | `ci.yml` | qualsiasi errore, warning o info (`--fatal-infos`) |
| 3 | Rigore dei tipi | analyzer Dart `strict-casts`, `strict-inference`, `strict-raw-types` | nativo | sì (stessa esecuzione) | `ci.yml` | qualsiasi violazione |
| 4 | Analisi statica (parte Android) | Android Lint (`gradlew lintRelease`, incluso nell'Android Gradle Plugin) | nativo | no (lento) | `ci.yml` | errori, compresi `allowBackup` e componenti esportati |
| 4b | Privacy: manifest di release | `tool/check_release_manifest.sh` (`aapt2` dell'SDK Android) | nativo | no | `ci.yml` | permesso `INTERNET` o `allowBackup=true` nell'APK di release |
| 5 | Regole di architettura | `test/architecture/architecture_test.dart` | nativo | no | `ci.yml` | un import vietato (§6), una libreria di rete, un import relativo in `lib/` |
| 6 | Test + copertura | `flutter test --coverage` + `tool/check_coverage.dart` | nativo | no | `ci.yml` | un test fallito; < 80% su domain + application |
| 6b | Codice generato aggiornato | `dart run build_runner build` + `git diff --exit-code` | nativo | no | `ci.yml` | `*.g.dart` o snapshot dello schema non aggiornati |
| 6c | End-to-end | `integration_test` (SDK) su emulatore (`android-emulator-runner`) | solo CI; in locale sul telefono del proprietario | no | `ci.yml` (PR di release + a mano) | uno scenario fallito |
| 7 | SAST | analyzer + controlli sulle API vietate nel test di architettura (nessun tool dedicato: il supporto Dart di Semgrep è a maturità *develop*, CodeQL non supporta Dart) | nativo | – | `ci.yml` | come 2 e 5 |
| 8 | SCA (runtime + sviluppo, lockfile) | OSV-Scanner su `pubspec.lock` | solo CI | no | `security.yml` | qualsiasi vulnerabilità nota |
| 8b | Licenze | `tool/check_licenses.dart` (licenza di ogni pacchetto del lockfile da pub.dev, allowlist) | nativo | no | `security.yml` | una licenza non nell'allowlist |
| 8c | Supply chain della CI | zizmor (action fissate a uno SHA, `permissions` minimi, injection) | solo CI | no | `security.yml` | qualsiasi segnalazione |
| 9 | Segreti | gitleaks (storia del branch) | solo CI | no | `security.yml` | qualsiasi segreto trovato |
| 10 | Container / IaC | – (nessun Dockerfile né IaC) | – | – | – | – |
| 11 | Hook pre-commit | `.githooks/` (hook git semplici, `git config core.hooksPath .githooks`) | nativo | – | – | formato, analyze, messaggio di commit |
| 12 | CI | GitHub Actions: `ci.yml`, `security.yml` (push su `main`, PR, settimanale, a mano), `release.yml` | – | – | – | – |
| 13 | Aggiornamento dipendenze | Dependabot (`pub`, `github-actions`), attesa di 7 giorni, solo PR, major con etichetta `needs-approval` | GitHub | – | – | – |
| 14 | Docs: Markdown | markdownlint-cli2 | solo CI | no | `ci.yml` | una regola violata |
| 14b | Docs: link | lychee (`--offline` a ogni run, link esterni ogni settimana) | solo CI | no | `ci.yml` | un link rotto, una traduzione mancante |
| 14c | Docs: Mermaid | mermaid-cli disegna ogni diagramma | solo CI | no | `ci.yml` | un diagramma che non si disegna |
| 14d | Docs: coppie EN/IT | `tool/check_docs_i18n.dart` | nativo | no | `ci.yml` | un `*.md` senza il suo `*.it.md` (o viceversa) |
| 14e | Doc comment | analyzer `public_member_api_docs` + `dart doc` | nativo | lint sì | `ci.yml` | un membro pubblico non documentato, un warning di `dart doc` |
| 15 | Messaggi di commit | `tool/check_commit_msg.sh` (regex Conventional Commits) | nativo | hook `commit-msg` | `ci.yml` sul titolo della PR | un messaggio che non è un Conventional Commit |
| 15b | Release | release-please → `release.yml` (APK firmato + SHA-256) | solo CI | – | `release.yml` | – |

**Blocca il merge**: su un repository privato con GitHub Free la protezione dei branch e
le ruleset non sono disponibili, quindi GitHub non può imporre i controlli richiesti. La
regola è per convenzione: mai unire una PR con un controllo rosso (vedi `AGENTS.md`). Da
rivedere se il piano cambia.

**Licenze ammesse per le dipendenze**: MIT, BSD-2-Clause, BSD-3-Clause, Apache-2.0,
Zlib, ISC (ADR 0003). Qualsiasi altra richiede un sì esplicito del proprietario.

## 10. Decisioni rinviate e lacune note

Tracciate in *Più avanti* in [TODO.it.md](../TODO.it.md).

- **Dimensione dell'APK**: l'APK universale è ~52 MB (tre ABI), sopra i 15–20 MB
  stimati nell'ADR 0004. Compilare solo per `android-arm64` (+ `android-arm`) o dividere
  per ABI la ridurrebbe; non ancora fatto per tenere un solo APK per ogni telefono.
- **Accesso al file CSV**: la libreria per scegliere un file tramite lo Storage Access
  Framework di Android si sceglie con la feature di export, con la sua scheda.
- **I controlli obbligatori non sono imposti**: GitHub Free non ha la protezione dei
  branch sui repository privati; "mai unire con un controllo rosso" è una regola in
  `AGENTS.md`.
- **Le dipendenze Gradle non sono scansionate**: OSV-Scanner legge solo
  `pubspec.lock`; le dipendenze Gradle di Android arrivano dal template di Flutter e non
  sono bloccate.
- **Non aggiornati da Dependabot**: l'SDK Flutter, i plugin Gradle e l'immagine Docker
  di mermaid-cli: un controllo manuale mensile.
- **Target di prestazioni** (avvio a freddo, 5.000 titoli): si misurano con le feature
  che creano le liste, non con il walking skeleton.
