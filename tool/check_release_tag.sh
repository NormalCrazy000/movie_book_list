#!/usr/bin/env bash
# Usage: tool/check_release_tag.sh TAG SHA MAIN_REF
# Succeeds, printing the version (TAG without the "v"), only when TAG looks like
# vX.Y.Z and the tagged commit SHA is on MAIN_REF. Used by the release workflow
# before any secret is touched.
set -euo pipefail

if [[ $# -ne 3 ]]; then
  echo "usage: $0 TAG SHA MAIN_REF" >&2
  exit 1
fi
tag=$1
sha=$2
main_ref=$3

if [[ ! $tag =~ ^v([0-9]+\.[0-9]+\.[0-9]+)$ ]]; then
  echo "error: tag '$tag' is not a release tag; use vX.Y.Z, e.g. v0.1.0" >&2
  exit 1
fi

if ! git merge-base --is-ancestor "$sha" "$main_ref" 2>/dev/null; then
  echo "error: tagged commit $sha is not on main; tag a commit of main" >&2
  exit 1
fi

echo "${BASH_REMATCH[1]}"
