#!/usr/bin/env bash
# Usage: tool/release.sh
# Releases the X.Y.Z-SNAPSHOT version in pubspec.yaml: commits "release: vX.Y.Z",
# tags it vX.Y.Z, then commits "chore: start X.Y.(Z+1)-SNAPSHOT". Never pushes.
set -euo pipefail

cd "$(git rev-parse --show-toplevel)"

fail() {
  echo "error: $1" >&2
  exit 1
}

[[ $(git branch --show-current) == main ]] || fail "not on main"
[[ -z $(git status --porcelain) ]] || fail "uncommitted or untracked files; commit or remove them first"

current=$(sed -n 's/^version: //p' pubspec.yaml)
[[ $current =~ ^([0-9]+)\.([0-9]+)\.([0-9]+)-SNAPSHOT$ ]] ||
  fail "pubspec.yaml version '$current' is not X.Y.Z-SNAPSHOT"
version="${BASH_REMATCH[1]}.${BASH_REMATCH[2]}.${BASH_REMATCH[3]}"
next="${BASH_REMATCH[1]}.${BASH_REMATCH[2]}.$((BASH_REMATCH[3] + 1))-SNAPSHOT"
tag="v$version"

[[ -z $(git tag --list "$tag") ]] || fail "tag $tag already exists"

set_version() {
  sed -i "s/^version: .*/version: $1/" pubspec.yaml
}

set_version "$version"
git commit -q -am "release: $tag"
git tag "$tag"

set_version "$next"
git commit -q -am "chore: start $next"

echo "Tagged $tag; pubspec.yaml is now $next."
echo "Push both with: git push --atomic origin main $tag"
