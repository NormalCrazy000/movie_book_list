#!/usr/bin/env bash
# Local and CI check: format, analyze, tests, privacy rules in the manifest.
set -euo pipefail
cd "$(dirname "$0")/.."

manifest=android/app/src/main/AndroidManifest.xml

echo '> format'
dart format --output=none --set-exit-if-changed lib test tool
echo '> analyze'
flutter analyze --fatal-infos
echo '> test'
flutter test
echo '> manifest'
if grep -q 'android.permission.INTERNET' "$manifest"; then
  echo "error: $manifest must not request INTERNET" >&2
  exit 1
fi
if grep -q 'allowBackup="false"' "$manifest"; then
  echo "error: $manifest must keep Android Auto Backup enabled" >&2
  exit 1
fi
echo 'All checks passed.'
