#!/usr/bin/env bash
# Compares every Figma reference in test/figma_refs with the golden of the same
# name in test/goldens/goldens. Needs Pillow (python3 -m pip install pillow, or
# PYTHON=/path/to/venv/python). Run from the repo root.
set -u
PY=${PYTHON:-python3}
fail=0
for ref in test/figma_refs/*.png; do
  name=$(basename "$ref")
  cap="test/goldens/goldens/$name"
  if [ ! -f "$cap" ]; then echo "MISSING $name"; fail=1; continue; fi
  masks=()
  if [ -f test/figma_refs/masks.txt ]; then
    for m in $(grep -E "^$name " test/figma_refs/masks.txt | cut -d' ' -f2-); do masks+=(--mask "$m"); done
  fi
  printf '%-40s ' "$name"
  "$PY" -I tool/pixel/pixel_compare.py "$ref" "$cap" "${masks[@]+"${masks[@]}"}" || fail=1
done
exit $fail
