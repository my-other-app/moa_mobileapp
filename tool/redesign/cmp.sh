#!/bin/bash
# usage: cmp.sh <prefix>  -> pixel_compare --edges with masks for matching refs
W=/Users/muhammedr/development/projects/moa_app_wt/app-redesign
PY=/Users/muhammedr/.pyenv/versions/3.11.11/bin/python3
cd $W
for ref in test/figma_refs/$1*.png; do
  name=$(basename $ref); cap=test/goldens/goldens/$name
  masks=(); for m in $(grep -E "^$name " test/figma_refs/masks.txt | cut -d' ' -f2-); do masks+=(--mask "$m"); done
  printf '%-44s ' $name; $PY -I tool/pixel/pixel_compare.py $ref $cap "${masks[@]}" --edges 2>&1 | tail -6
done
