#!/usr/bin/env bash
# Usage: tool/check_apk.sh APK
# Checks the manifest of a built APK, after libraries have merged theirs into it:
# no INTERNET permission, not debuggable, Android Auto Backup not turned off.
# tool/check.sh only sees the app's own manifest. Uses aapt2 from $AAPT2, or the
# newest build-tools in $ANDROID_HOME.
set -euo pipefail

if [[ $# -ne 1 ]]; then
  echo "usage: $0 APK" >&2
  exit 1
fi
apk=$1
[[ -f $apk ]] || { echo "error: $apk not found" >&2; exit 1; }

aapt2=${AAPT2:-}
if [[ -z $aapt2 ]]; then
  sdk=${ANDROID_HOME:-${ANDROID_SDK_ROOT:-}}
  [[ -n $sdk ]] || { echo "error: set ANDROID_HOME or AAPT2" >&2; exit 1; }
  aapt2=$(find "$sdk/build-tools" -name aapt2 -type f | sort -V | tail -n 1)
  [[ -n $aapt2 ]] || { echo "error: no aapt2 under $sdk/build-tools" >&2; exit 1; }
fi

permissions=$("$aapt2" dump permissions "$apk")
manifest=$("$aapt2" dump xmltree --file AndroidManifest.xml "$apk")

failed=0
if grep -q "uses-permission: name='android.permission.INTERNET'" <<<"$permissions"; then
  echo "error: $apk requests INTERNET" >&2
  failed=1
fi
if grep -Eq ':debuggable\([^)]*\)=(true|-1)' <<<"$manifest"; then
  echo "error: $apk is debuggable" >&2
  failed=1
fi
if grep -Eq ':allowBackup\([^)]*\)=(false|0)' <<<"$manifest"; then
  echo "error: $apk turns off Android Auto Backup" >&2
  failed=1
fi
[[ $failed -eq 0 ]] || exit 1
echo "APK checks passed."
