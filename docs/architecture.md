# movie_book_list architecture

> **English** · [Italiano](architecture.it.md)

Living document. Change it through a PR, and add an ADR in `docs/adr/` for every
significant decision. The English and Italian versions are updated together (ADR 0001).

## 1. Context and goal

A personal, **offline, account-less** app to keep track of **manga, anime, films, TV
series and books**: the ones finished, the ones in progress (to finish) and the ones
the user wants to start. It is used by **a single person** (the owner), at first only
on **Android**, but the stack must allow porting it later to other platforms (iOS,
desktop, web) without a rewrite.

Data stays **on the device only**: there is no backend, no sync and no network call.
Data moves in or out only through a **CSV import/export** started by the user.

Form: a mobile app installed from a **signed APK** published as a GitHub release.

## 2. Main use cases

Names only: each one becomes a feature with `feature-workflow`.

1. Add a title by hand (type, title, status).
2. Change a title's status: *want to start* → *in progress* → *finished*.
3. Update progress: episode (anime/series), volume or chapter (manga), page or chapter
   (book).
4. Record where it is being watched or read (e.g. "Crunchyroll", "Netflix", "paper").
5. Edit and delete a title.
6. See the list filtered by type and status.
7. Search a title by name.
8. Export everything to CSV.
9. Import from CSV (also to restore a backup).

## 3. Quality attributes (ranked)

| # | Attribute | Target (measurable) |
| --- | --- | --- |
| 1 | **Data privacy** | The release build's Android manifest does **not** contain the `INTERNET` permission (checked in CI). No analytics, crash-reporting or ads SDK. Data is stored only in the app's private storage; export goes only to a file the user picks. |
| 2 | **Offline** | 100% of the features work in airplane mode. No feature depends on the network. |
| 2 | **Speed** | Cold start < 2 s on a mid-range Android phone; a list of 5,000 titles scrolls smoothly (no visible jank, ~60 fps); search and filters < 100 ms on 5,000 titles; CSV import of 5,000 rows < 5 s. |
| 3 | **Maintainability** | One language for the whole app; domain logic with no dependency on the UI framework; module dependency rules checked by a tool; few external dependencies, each one approved. |
| 3 | **Data integrity** (follows from privacy and offline: there is no server copy) | Database migrations never lose data (a test for every migration). Export → import of a CSV gives back the same data (round-trip test). |
| 4 | **Look and UX** | Material Design 3, light and dark theme; frequent actions (status change, +1 episode) take one tap from the list. |
| 5 | **Scalability** | Up to 10,000 titles on the same device without missing the speed targets. Multi-user: not required. |

## 4. Constraints and non-goals

### Constraints

- Initial platform: **Android**. The stack must be cross-platform and lightweight.
- **No backend** and **no login**.
- Titles are entered **by hand only**: no external catalogue.
- Budget: **€0**. No store publishing for now (no Play Store fee).
- Repository visibility: **private** (ADR 0002). GitHub Actions minutes on the free
  plan are limited, so CI must stay light.
- Git hosting and CI: **GitHub + GitHub Actions**, monorepo.
- Releases: **numbered versions** with an APK **always signed with the same key**, so it
  installs over the existing version without uninstalling it. A release starts from a
  **release PR that the owner approves and merges**. The signing key never enters the
  repository: it is a GitHub Actions secret, with an offline backup kept by the owner.

### Non-goals

- Social features, profiles, shared lists.
- Recommendations.
- Sync between devices, cloud, accounts.
- Network calls of any kind (catalogues, downloaded covers, new-episode notifications).
- Publishing to the Play Store or App Store (postponed, not excluded).
- Multiple users.

## 5. Technology stack

| Area | Choice | Version | ADR |
| --- | --- | --- | --- |
| Documentation language | English (reference) + Italian | – | [0001](adr/0001-documentation-in-english-and-italian.md) |
| Repository visibility | Private | – | [0002](adr/0002-repository-visibility-private.md) |
| Project licence | None, all rights reserved | – | [0003](adr/0003-project-licence.md) |
| Language and UI framework | Dart + Flutter | Dart 3.14.0, Flutter 3.50.1 | [0004](adr/0004-flutter-and-dart-for-the-app.md) |
| Persistence | SQLite through Drift | drift 2.35.4, drift_dev 2.35.3, sqlite3 3.9.2, path_provider 2.1.6, build_runner 2.17.1 | [0005](adr/0005-sqlite-with-drift-for-local-persistence.md) |
| State management and wiring | Flutter built-ins + constructor injection | – | [0006](adr/0006-built-in-state-management-and-manual-wiring.md) |
| Build, package manager, packaging | Flutter tool + pub + Gradle wrapper, JDK 21, signed universal APK | – | [0007](adr/0007-build-toolchain-and-packaging.md) |
| Releases | SemVer, release-please, APK on GitHub Releases | release-please-action 5.0.0 | [0008](adr/0008-release-strategy.md) |

## 6. Architecture

### Style

**Modular monolith with ports and adapters**, inside a single Flutter package:

- **domain**: entities, value objects and the domain *ports* (abstract interfaces such
  as `MediaRepository`). Plain Dart: no Flutter, no Drift, no `dart:io`.
- **application**: the use cases (add a title, change status, update progress,
  export…). Depends only on the domain. Ports for non-domain needs (app version,
  storage health) live in `lib/application/ports/`.
- **adapters**: implementations of the ports: `persistence` (Drift/SQLite), later
  `csv`. They know the domain, never the UI.
- **ui**: Flutter screens, widgets and their controllers (ADR 0006). They call use
  cases, never adapters.
- **app**: the composition root (`lib/main.dart`, `lib/app/`): creates the database,
  the adapters, the use cases and the controllers, and starts the app. The only
  place that knows every module.

A single package (rather than one Dart package per module) keeps the build simple for
one developer. The boundaries are enforced by an architecture test instead of by
`pubspec.yaml` files.

### System context and containers

```mermaid
flowchart LR
  owner([Owner<br/>single user])
  subgraph phone[Android phone]
    app[movie_book_list app<br/>Flutter]
    db[(SQLite database<br/>app private storage)]
    picker[Android file picker<br/>Storage Access Framework]
    csv[/CSV file<br/>chosen by the user/]
  end
  gh[GitHub Releases<br/>signed APK]

  owner -->|uses| app
  app -->|reads / writes| db
  app -->|export / import via| picker
  picker --> csv
  owner -.->|downloads and installs updates| gh
```

There is no network edge from the app: the only arrow out of the phone is the owner
downloading a new APK by hand.

```mermaid
flowchart TB
  subgraph app[Flutter app]
    ui[ui<br/>screens, widgets, controllers]
    application[application<br/>use cases]
    domain[domain<br/>entities, ports]
    persistence[adapters/persistence<br/>Drift repositories]
    csvad[adapters/csv<br/>later]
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
  persistence -->|implements ports of| domain
  csvad -->|implements ports of| domain
  persistence --> sqlite
```

### Modules and dependency rules

| Module | Path | Responsibility | May depend on |
| --- | --- | --- | --- |
| domain | `lib/domain/` | Entities (`MediaItem`, `MediaType`, `Status`, progress), validation, ports | `dart:core`, `dart:async`, `dart:collection`, `dart:math` only |
| application | `lib/application/` | Use cases, one class per use case | domain |
| adapters | `lib/adapters/<name>/` | Port implementations (persistence, platform; csv later) | domain, `application/ports/` only, Flutter, their own libraries (Drift, sqlite3, path_provider) |
| ui | `lib/ui/` | Screens, widgets, controllers, UI strings (`lib/ui/l10n/`) | application, domain, Flutter, material_ui, intl |
| app | `lib/main.dart`, `lib/app/` | Wiring and startup | everything |

Additional rules:

- No module may import networking libraries (`package:http`, `package:dio`,
  `dart:io`'s `HttpClient`, `package:web_socket_channel`…): data never leaves the
  device. The release manifest check (no `INTERNET` permission) backs this up.
- Imports inside `lib/` use `package:movie_book_list/...` (no relative imports), so the
  rules can be checked reliably.
- Generated code (`*.g.dart`) belongs to the module of the file that generated it.

Enforced by: `test/architecture/architecture_test.dart`, a plain test (no extra
library) that reads every import in `lib/` and fails on any import not allowed by the
table above. It runs with the other tests, locally and in CI.

### Directory layout

```text
.
├── AGENTS.md  CLAUDE.md  README.md  README.it.md  TODO.md  TODO.it.md  CHANGELOG.md
├── pubspec.yaml  pubspec.lock  analysis_options.yaml  build.yaml  l10n.yaml
├── .editorconfig  .gitignore
├── release-please-config.json  .release-please-manifest.json
├── android/                    generated by Flutter (only platform for now)
├── lib/
│   ├── main.dart               entry point, calls the composition root
│   ├── app/                    composition root, App widget, theme
│   ├── domain/                 entities, value objects, ports
│   ├── application/            use cases
│   ├── adapters/
│   │   ├── persistence/        Drift database, tables, repository implementations
│   │   └── platform/           build info (app version)
│   └── ui/                     screens, widgets, controllers
│       └── l10n/               app_en.arb, app_it.arb (+ gen/, generated)
├── drift_schemas/              schema snapshots, one per schema version
├── test/                       mirrors lib/
│   ├── domain/  application/  ui/
│   ├── adapters/persistence/   real SQLite (in memory) + migration tests
│   └── architecture/           dependency rules
├── integration_test/           end-to-end: emulator in CI, owner's phone locally
├── tool/                       check scripts (coverage, licences, docs, manifest…)
├── .githooks/                  pre-commit and commit-msg hooks
├── docs/                       this documentation (EN + IT)
└── .github/
    ├── workflows/              ci.yml  security.yml  release.yml
    └── dependabot.yml or renovate.json
```

Other platforms are added later with `flutter create --platforms=<ios|linux|...> .`,
without touching `lib/`.

## 7. Cross-cutting conventions

- **Configuration and secrets**: the app has no runtime configuration and no secrets.
  The only secrets are the release keystore and its passwords, and the release-please
  token: GitHub Actions secrets only, written to temporary files during the release job.
  `android/key.properties`, `*.jks` and `*.keystore` are git-ignored.
- **Error handling**: the domain validates its inputs and throws typed domain errors
  (a sealed `DomainError` hierarchy); adapters translate database errors into domain
  errors; controllers catch them and expose a user-readable message; the UI shows it
  (SnackBar or inline). Unexpected errors are caught by `FlutterError.onError` /
  `PlatformDispatcher.onError` and shown as a generic message, never sent anywhere.
- **Logging and observability**: `dart:developer` `log()` in debug builds only; no
  remote logging, analytics or crash reporting (privacy). Logs never contain titles or
  other user data, only ids and error types. The app's version is visible on an
  *About* screen (the walking skeleton).
- **External contract (no HTTP API)**: the app has no API. Its only external format is
  the **CSV file** of import/export, documented in `docs/api/csv-format.md` when the
  feature is built: UTF-8, header row, one row per title, a format version. A change that
  makes old files unreadable is a breaking change (ADR 0008).
- **Persistence and migrations**: Drift `schemaVersion` starts at 1; every change bumps
  it, saves a snapshot in `drift_schemas/` (`dart run drift_dev make-migrations`) and
  adds a migration test (drift_dev generates the test files once there are two schema
  versions). Migrations never drop user data. Dates in UTC, shown in local
  time.
- **Debug vs release**: debug builds use the application id suffix `.debug`, so a
  development build on the owner's phone never blocks installing the signed release.
- **Accessibility and theme**: Material 3, light and dark theme following the system,
  semantic labels on icon-only buttons.
- **Localisation**: the UI is in **Italian and English**, following the device language
  (English as fallback), with Flutter's `gen-l10n` (`flutter_localizations` from the SDK +
  `intl`): strings in `lib/ui/l10n/app_en.arb` and `app_it.arb`, never hard-coded in
  widgets. A test fails if a key is missing in one of the two files.
- **Versioning and releases**: SemVer from `pubspec.yaml`, release-please PR merged by
  the owner, signed APK on GitHub Releases (ADR 0008).

## 8. Testing strategy

| Level | Scope | Framework | Location | Runs in |
| --- | --- | --- | --- | --- |
| Unit | domain, application, controllers (with fake ports) | `flutter_test` (SDK) | `test/domain/`, `test/application/`, `test/ui/` | local + CI |
| Integration | persistence adapter against a **real SQLite** in memory (`NativeDatabase.memory()`), no Docker needed | `flutter_test` | `test/adapters/persistence/` | local + CI |
| Migration | every schema version upgrades to the latest without data loss (generated by `drift_dev`) | `flutter_test` | `test/adapters/persistence/migrations/` | local + CI |
| Widget | screens render and react to taps, with fake use cases | `flutter_test` | `test/ui/` | local + CI |
| Architecture | the dependency rules of §6 | `flutter_test` | `test/architecture/` | local + CI |
| End-to-end | the real app on an Android emulator: start, add a title, see it | `integration_test` (SDK) | `integration_test/` | CI (emulator) on the release PR and by hand; locally on the owner's phone via adb (owner's choice) |

- Naming: `<file>_test.dart` next to the mirrored path; test names describe behaviour
  ("moves a title from in progress to finished").
- The default local command (`flutter test`) needs nothing beyond the Flutter SDK.
- A performance test (5,000 titles: search and filter < 100 ms on the persistence
  adapter) is tagged `perf` and run on demand, not as a gate: timings on shared CI
  runners are too noisy.
- **Coverage target**: ≥ 80% line coverage on `lib/domain/` and `lib/application/`
  (generated files excluded), checked in CI from `flutter test --coverage`. UI and
  wiring are covered by widget and end-to-end tests, not by a percentage.

## 9. Quality and security gates

*Native* tools come with the Flutter SDK, the Android SDK or our own scripts in
`tool/` and run locally and in CI; *CI only* tools are pinned actions or images and are
never installed on the owner's machine (unless the owner chooses so).

| # | Gate | Tool | Class | Pre-commit | CI | Fails on |
| --- | --- | --- | --- | --- | --- | --- |
| 1 | Formatter | `dart format` (SDK) | native | yes | `ci.yml` | any file not formatted |
| 2 | Linter | `flutter analyze` + `flutter_lints` + extra rules in `analysis_options.yaml` | native | yes | `ci.yml` | any error, warning or info (`--fatal-infos`) |
| 3 | Type strictness | Dart analyzer `strict-casts`, `strict-inference`, `strict-raw-types` | native | yes (same run) | `ci.yml` | any violation |
| 4 | Static analysis (Android layer) | Android Lint (`gradlew lintRelease`, part of the Android Gradle Plugin) | native | no (slow) | `ci.yml` | errors, including `allowBackup` and exported components |
| 4b | Privacy: release manifest | `tool/check_release_manifest.sh` (`aapt2` from the Android SDK) | native | no | `ci.yml` | `INTERNET` permission or `allowBackup=true` in the release APK |
| 5 | Architecture rules | `test/architecture/architecture_test.dart` | native | no | `ci.yml` | a forbidden import (§6), a network library, a relative import in `lib/` |
| 6 | Tests + coverage | `flutter test --coverage` + `tool/check_coverage.dart` | native | no | `ci.yml` | a failing test; < 80% on domain + application |
| 6b | Generated code up to date | `dart run build_runner build` + `git diff --exit-code` | native | no | `ci.yml` | stale `*.g.dart` or schema snapshots |
| 6c | End-to-end | `integration_test` (SDK) on an emulator (`android-emulator-runner`) | CI only; locally on the owner's phone | no | `ci.yml` (release PR + manual) | a failing scenario |
| 7 | SAST | analyzer + forbidden-API checks in the architecture test (no dedicated tool: Semgrep's Dart support is at *develop* maturity, CodeQL has no Dart) | native | – | `ci.yml` | as 2 and 5 |
| 8 | SCA (runtime + dev, lockfile) | OSV-Scanner on `pubspec.lock` | CI only | no | `security.yml` | any known vulnerability |
| 8b | Licences | `tool/check_licenses.dart` (licence of every locked package from pub.dev, allowlist) | native | no | `security.yml` | a licence not in the allowlist |
| 8c | CI supply chain | zizmor (actions pinned to a SHA, least `permissions`, injection) | CI only | no | `security.yml` | any finding |
| 9 | Secrets | gitleaks (history of the branch) | CI only | no | `security.yml` | any secret found |
| 10 | Container / IaC | – (no Dockerfile or IaC) | – | – | – | – |
| 11 | Pre-commit hooks | `.githooks/` (plain git hooks, `git config core.hooksPath .githooks`) | native | – | – | format, analyze, commit message |
| 12 | CI | GitHub Actions: `ci.yml`, `security.yml` (push to `main`, PR, weekly, manual), `release.yml` | – | – | – | – |
| 13 | Dependency updates | Dependabot (`pub`, `github-actions`), 7-day cooldown, PRs only, majors labelled `needs-approval` | GitHub | – | – | – |
| 14 | Docs: Markdown | markdownlint-cli2 | CI only | no | `ci.yml` | any rule violation |
| 14b | Docs: links | lychee (`--offline` on every run, online links weekly) | CI only | no | `ci.yml` | a broken link, a missing translation |
| 14c | Docs: Mermaid | mermaid-cli renders every diagram | CI only | no | `ci.yml` | a diagram that doesn't render |
| 14d | Docs: EN/IT pairs | `tool/check_docs_i18n.dart` | native | no | `ci.yml` | a `*.md` without its `*.it.md` (or vice versa) |
| 14e | Doc comments | analyzer `public_member_api_docs` + `dart doc` | native | lint yes | `ci.yml` | an undocumented public member, a `dart doc` warning |
| 15 | Commit messages | `tool/check_commit_msg.sh` (Conventional Commits regex) | native | `commit-msg` hook | `ci.yml` on the PR title | a message that isn't a Conventional Commit |
| 15b | Release | release-please → `release.yml` (signed APK + SHA-256) | CI only | – | `release.yml` | – |

**Blocks merge**: on a private repository on GitHub Free, branch protection and rulesets
are not available, so required checks cannot be enforced by GitHub. The rule is by
convention: never merge a PR with a red check (see `AGENTS.md`). Revisit if the plan
changes.

**Allowed dependency licences**: MIT, BSD-2-Clause, BSD-3-Clause, Apache-2.0, Zlib, ISC
(ADR 0003). Anything else needs the owner's explicit yes.

## 10. Deferred decisions and known gaps

Tracked under *Later* in [TODO.md](../TODO.md).

- **APK size**: the universal APK is ~52 MB (three ABIs), above the 15–20 MB estimated
  in ADR 0004. Building only for `android-arm64` (+ `android-arm`) or splitting per ABI
  would bring it down; not done yet to keep one APK for every phone.
- **CSV file access**: the library to pick a file through Android's Storage Access
  Framework is chosen with the export feature, with its own library card.
- **Required checks are not enforced**: GitHub Free has no branch protection on private
  repositories; "never merge with a red check" is a rule in `AGENTS.md`.
- **Gradle dependencies are not scanned**: OSV-Scanner reads `pubspec.lock` only; the
  Android Gradle dependencies come with Flutter's template and are not locked.
- **Not updated by Dependabot**: the Flutter SDK, the Gradle plugins and the
  mermaid-cli Docker image: a monthly manual check.
- **Performance targets** (cold start, 5,000 titles) are measured with the features
  that create the lists, not by the walking skeleton.
