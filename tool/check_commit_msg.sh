#!/usr/bin/env bash
# Commit gate 15 (ADR 0008): Conventional Commits, needed by release-please.
# Usage: tool/check_commit_msg.sh <file-with-message>   (commit-msg hook)
#        tool/check_commit_msg.sh --text "<message>"    (CI, PR title)
set -euo pipefail

if [[ "${1:-}" == "--text" ]]; then msg="${2:-}"; else msg="$(head -n1 "$1")"; fi

# Merge and revert commits made by git itself are accepted as they are.
if [[ "$msg" =~ ^(Merge|Revert\ \") ]]; then exit 0; fi

types='feat|fix|docs|style|refactor|perf|test|build|ci|chore|revert|deps'
if [[ "$msg" =~ ^($types)(\([a-z0-9._/-]+\))?!?:\ [^[:space:]].{0,99}$ ]]; then
  exit 0
fi
cat >&2 <<MSG
FAIL: not a Conventional Commit: "$msg"
Expected: <type>(<optional scope>)!: <description>   (max 100 chars after ': ')
Types: ${types//|/, }. Use '!' or a 'BREAKING CHANGE:' footer for breaking changes.
Example: feat(list): filter titles by status
MSG
exit 1
