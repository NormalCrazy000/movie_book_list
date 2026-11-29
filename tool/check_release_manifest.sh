#!/usr/bin/env bash
# Privacy gate 4b (docs/architecture.md §9): the release APK must not request
# the INTERNET permission and must not allow Android backup.
# Usage: tool/check_release_manifest.sh [path/to/app-release.apk]
set -euo pipefail

apk="${1:-build/app/outputs/flutter-apk/app-release.apk}"
sdk="${ANDROID_HOME:-${ANDROID_SDK_ROOT:-$HOME/Android/Sdk}}"
aapt2="$(ls -d "$sdk"/build-tools/*/aapt2 2>/dev/null | sort -V | tail -1)"

[[ -f "$apk" ]] || { echo "APK not found: $apk (run: flutter build apk --release)"; exit 2; }
[[ -x "$aapt2" ]] || { echo "aapt2 not found under $sdk/build-tools"; exit 2; }

fail=0
perms="$("$aapt2" dump permissions "$apk")"
if grep -q "android.permission.INTERNET" <<<"$perms"; then
  echo "FAIL: release APK requests android.permission.INTERNET"; fail=1
fi
manifest="$("$aapt2" dump xmltree --file AndroidManifest.xml "$apk")"
if ! grep -Eq 'allowBackup.*=false|allowBackup\(0x[0-9a-f]+\)=false' <<<"$manifest"; then
  echo "FAIL: release APK does not set android:allowBackup=\"false\""; fail=1
fi

if [[ $fail -eq 0 ]]; then
  echo "OK: no INTERNET permission, backup disabled ($apk)"
  echo "Permissions:"; sed 's/^/  /' <<<"$perms"
fi
exit $fail
