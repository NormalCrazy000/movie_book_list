#!/usr/bin/env bash
# Docs gate 14c: every ```mermaid block in the Markdown files must render.
# CI only (needs Docker and the pinned mermaid-cli image).
set -euo pipefail
image="minlag/mermaid-cli:12.0.1@sha256:18938e53497376d524e04b1fc0bf7b6d61a491ce9ff7032bb2855d57155acb10"
out="$(mktemp -d)"; chmod 777 "$out"
n=0
while IFS= read -r -d '' md; do
  awk -v dir="$out" -v base="$(echo "$md" | tr '/.' '__')" '
    /^```mermaid[[:space:]]*$/ { inb=1; i++; f=dir "/" base "_" i ".mmd"; next }
    inb && /^```[[:space:]]*$/ { inb=0; close(f); next }
    inb { print > f }' "$md"
done < <(find . -name '*.md' -not -path './build/*' -not -path './.dart_tool/*' -print0)
for f in "$out"/*.mmd; do
  [[ -e "$f" ]] || continue
  n=$((n+1))
  docker run --rm -u "$(id -u):$(id -g)" -v "$out:/data" "$image" \
    -i "/data/$(basename "$f")" -o "/data/$(basename "$f").svg" >/dev/null \
    || { echo "FAIL: diagram does not render: $(basename "$f")"; sed 's/^/  /' "$f"; exit 1; }
done
echo "OK: $n Mermaid diagrams render"
