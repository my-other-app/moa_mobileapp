Figma helpers for the app redesign (file key HWxdE3fIrxxKkVdZvjIqLF).
Token: ~/.config/moa/figma.token (never commit or print it).
Cache dir: $MOA_FIG_DIR (default ~/.cache/moa-figma) with figdl/ (PNG refs) and nodes/ (node JSON).
Python: ~/.pyenv/versions/3.11.11/bin/python3 (plain python3 on this Mac prints nothing).
  fnodes.py ID...            node JSON -> nodes/
  tree.py ID [depth]         outline with coords/fills/fonts
  figexport.py CODE-THEME=ID 1x PNG -> figdl/
  blank.py SRC NAME          copy a ref into test/figma_refs, greying masks.txt rects
  side.py NAME [y0 y1]       ref | golden side by side -> side.png
  cmp.sh PREFIX              pixel_compare --edges with masks
