# AGENTS.md

Instructions for coding agents (Claude Code, Codex, pi…) and humans working on this
repository. English only (ADR 0001).

movie_book_list: offline Android app (Flutter/Dart) to track manga, anime, films, TV
series and books. Architecture: [docs/architecture.md](docs/architecture.md),
decisions: [docs/adr/](docs/adr/).

## Commands

Toolchain: Flutter 3.50.1 (pinned in `pubspec.yaml`), Dart 3.14, JDK 21, Android SDK.

| What | Command |
| --- | --- |
| Install dependencies | `flutter pub get` |
| Regenerate code (Drift, l10n) | `flutter gen-l10n && dart run build_runner build --delete-conflicting-outputs` |
| Format | `dart format lib test integration_test tool` |
| Format check | `dart format --output=none --set-exit-if-changed lib test integration_test tool` |
| Lint + type checks | `flutter analyze --fatal-infos` |
| All tests (+ architecture rules) | `flutter test` |
| One test file / folder | `flutter test test/application/get_system_info_test.dart` / `flutter test test/ui` |
| Coverage gate | `flutter test --coverage && dart run tool/check_coverage.dart` |
| End-to-end (phone or emulator connected) | `flutter test integration_test` |
| Docs EN/IT pairs | `dart run tool/check_docs_i18n.dart` |
| Doc comments | `dart doc --dry-run` |
| Licences (calls pub.dev) | `dart run tool/check_licenses.dart` |
| Release APK + privacy check | `flutter build apk --release && tool/check_release_manifest.sh` |
| Android Lint | `(cd android && ./gradlew :app:lintRelease)` |
| **Full local check** | `tool/check.sh` (fast) · `tool/check.sh --android --licenses` (all native gates) |
| Run the app | `flutter run` |
| New schema snapshot after a Drift change | `dart run drift_dev make-migrations` |

Git hooks (once per clone): `git config core.hooksPath .githooks` (pre-commit: format +
analyze; commit-msg: Conventional Commits).

## CI only

These gates run only on GitHub Actions; results under the repository's **Actions** tab
(workflows `ci`, `security`), on the PR checks, and as an issue (labels `security` /
`docs`) when a weekly run fails.

| Gate | Workflow / job |
| --- | --- |
| Known vulnerabilities in `pubspec.lock` (OSV-Scanner) | `security` / `sca` |
| Workflow security (zizmor) | `security` / `workflows` |
| Secrets in the git history (gitleaks) | `security` / `secrets` |
| Markdown lint (markdownlint-cli2) | `ci` / `docs` |
| Relative links and translations (lychee, offline) | `ci` / `docs` |
| Mermaid diagrams render (mermaid-cli) | `ci` / `docs` |
| External links (lychee, weekly) | `ci` / `links-online` |
| End-to-end on an emulator (release PR and manual run) | `ci` / `e2e` |
| PR title is a Conventional Commit | `ci` / `commit-title` |

The weekly schedules run only from `main`. Check they are active with
`gh workflow list` and `gh run list --workflow security.yml --event schedule`.

## Rules

- **Architecture** (enforced by `test/architecture/architecture_test.dart`):
  `domain` imports only `dart:core/async/collection/math`; `application` → domain;
  `adapters` → domain + `application/ports/`; `ui` → application + domain (never
  adapters); `app` (composition root) → everything. `package:` imports only, no
  relative imports in `lib/`. No networking library or API anywhere.
- **Privacy**: the release APK must not request `INTERNET` and must keep backup
  disabled. Never add analytics, crash reporting or any network call. Never log titles
  or other user data.
- **Dependencies**: never add a package, plugin, action or tool without the owner's
  explicit approval of its library card; add its row to
  [docs/dependencies.md](docs/dependencies.md) (+ `.it.md`) in the same commit. Allowed
  licences: MIT, BSD-2/3-Clause, Apache-2.0, Zlib, ISC.
- **Database**: every schema change bumps `schemaVersion`, runs
  `dart run drift_dev make-migrations`, and commits the snapshot and a migration test.
  Never drop user data in a migration.
- **UI strings** in `lib/ui/l10n/app_en.arb` and `app_it.arb` (both, same keys).
- **Docs** in English (`*.md`, reference) **and** Italian (`*.it.md`), updated in the same
  commit, each with the language switch on line 3 (ADR 0001). Exceptions: this file,
  `CLAUDE.md`, `CHANGELOG.md`, code comments.
- **Doc comments** (`///`) on every public member.
- **Commits and PR titles**: Conventional Commits (`feat:`, `fix:`, `docs:`, `refactor:`,
  `test:`, `ci:`, `build:`, `chore:`, `deps:`); `feat!:` or a `BREAKING CHANGE:` footer
  for breaking changes (e.g. an incompatible CSV format). PRs are squash-merged, so the
  PR title becomes the commit.
- **Merging**: never merge a PR with a red check. GitHub Free cannot enforce required
  checks on this private repo, so this is a rule, not a setting. Agents never merge.
- **Releases**: cut only by the owner merging the release-please PR
  ([runbook](docs/operations/runbook.md)). Agents never cut a release, create `v*`
  tags or touch the signing secrets.
- Tests that need a device or emulator go in `integration_test/`; `flutter test` must
  need nothing but the Flutter SDK.

## Where things are

- Requirements, modules, conventions, gates: [docs/architecture.md](docs/architecture.md)
- Decisions: [docs/adr/](docs/adr/)
- Feature pages: [docs/features/](docs/features/) (one per feature)
- Planned work: [TODO.md](TODO.md)
