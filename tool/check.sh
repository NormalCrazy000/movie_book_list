#!/usr/bin/env bash
# Full local check: every native gate (docs/architecture.md §9).
# Usage: tool/check.sh            fast gates (format, codegen, analyze, tests, docs)
#        tool/check.sh --android  also release APK, privacy manifest, Android Lint
#        tool/check.sh --licenses also the licence check (calls pub.dev)
set -euo pipefail
cd "$(dirname "$0")/.."

step() { printf '\n== %s\n' "$*"; }

step "pub get";           flutter pub get >/dev/null
step "codegen up to date"
flutter gen-l10n >/dev/null
dart run build_runner build --delete-conflicting-outputs >/dev/null 2>&1
git diff --exit-code -- '*.g.dart' lib/ui/l10n/gen drift_schemas \
  || { echo "FAIL: generated files are stale, commit them"; exit 1; }
step "format";            dart format --output=none --set-exit-if-changed lib test integration_test tool
step "analyze";           flutter analyze --fatal-infos
step "tests + coverage";  flutter test --coverage
step "coverage gate";     dart run tool/check_coverage.dart
step "docs EN/IT pairs";  dart run tool/check_docs_i18n.dart
step "doc comments";      dart doc --dry-run >/dev/null && echo "OK: dart doc"

for arg in "$@"; do
  case "$arg" in
    --android)
      step "release APK";      flutter build apk --release
      step "privacy manifest"; tool/check_release_manifest.sh
      step "Android Lint";     (cd android && ./gradlew :app:lintRelease -q)
      ;;
    --licenses)
      step "licences";         dart run tool/check_licenses.dart
      ;;
  esac
done
printf '\nAll checks passed.\n'
