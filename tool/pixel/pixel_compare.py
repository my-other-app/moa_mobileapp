"""Compare a Flutter golden with its Figma reference (app copy of the club
dashboard's apps/clubs/e2e/tools/pixel_compare.py, same bar).

Usage: python3 -I pixel_compare.py REF.png CAP.png [--mask x0,y0,x1,y1 ...]
       [--bg RRGGBB] [--json]

Transparent pixels (Figma exports of components) are laid on --bg, default
the page colour for the theme in the file name: #151918 for *-dark.png, else
#ffffff (the goldens draw on the same colour). Small images use one box the
size of the image for the offset check.

Both images are taken at 1x and the same size (the capture is cropped/padded to
the reference). Reports:
  mean   mean absolute RGB difference over the unmasked area (0-255); pass <= 2.0
         (app screens in dark, *-dark.png under test/figma_refs/screen-*: <= 2.5, owner Q10,
         only with no offsets and exact colours; copy identical is checked by eye)
  region the worst 64x64 tile's mean difference and where it is
  offset the shift (dx, dy in -3..3) that best aligns each 128x128 tile with
         content; any tile whose best shift is beyond +-1px is listed
Masks cover owner-approved differences (noted in SCREENS.md) and are drawn grey
on both images before comparing. Exit code 0 = pass, 1 = fail.
"""
import json, sys
from PIL import Image, ImageChops, ImageDraw, ImageStat

THRESH, TILE, BOX = 2.0, 64, 128

BG = None

def load(p, size=None):
    src = Image.open(p).convert("RGBA")
    bg = BG or ((0x15, 0x19, 0x18) if p.endswith("-dark.png") else (255, 255, 255))
    im = Image.new("RGB", src.size, bg); im.paste(src, (0, 0), src)
    if size and im.size != size:
        c = Image.new("RGB", size, (255, 255, 255)); c.paste(im.crop((0, 0, *size)), (0, 0)); im = c
    return im

def mean(a, b):
    return sum(ImageStat.Stat(ImageChops.difference(a, b)).mean) / 3

def main(argv):
    global BG
    if "--bg" in argv:
        h = argv[argv.index("--bg") + 1].lstrip("#"); BG = tuple(int(h[i:i + 2], 16) for i in (0, 2, 4))
    ref_p, cap_p = argv[0], argv[1]
    masks = [tuple(int(v) for v in argv[i + 1].split(",")) for i, a in enumerate(argv) if a == "--mask"]
    ref = load(ref_p); cap = load(cap_p, ref.size)
    for im in (ref, cap):
        d = ImageDraw.Draw(im)
        for m in masks: d.rectangle(m, fill=(128, 128, 128))
    W, H = ref.size
    m = mean(ref, cap)
    worst = (0.0, 0, 0)
    for y in range(0, H, TILE):
        for x in range(0, W, TILE):
            box = (x, y, min(x + TILE, W), min(y + TILE, H))
            v = mean(ref.crop(box), cap.crop(box))
            if v > worst[0]: worst = (v, x, y)
    offsets = []
    box = min(BOX, W - 6, H - 6)
    for y in range(3 if box < BOX else 0, max(H - box, 1), box):
        for x in range(3 if box < BOX else 0, max(W - box, 1), box):
            r = ref.crop((x, y, x + box, y + box))
            if ImageStat.Stat(r.convert("L")).stddev[0] < 8: continue  # flat: nothing to align
            best = min(((mean(r, cap.crop((x + dx, y + dy, x + dx + box, y + dy + box))), dx, dy)
                        for dx in range(-3, 4) for dy in range(-3, 4) if 0 <= x + dx and 0 <= y + dy and x + dx + box <= W and y + dy + box <= H))
            if (abs(best[1]) > 1 or abs(best[2]) > 1) and best[0] < mean(r, cap.crop((x, y, x + box, y + box))) - 1:
                offsets.append({"x": x, "y": y, "dx": best[1], "dy": best[2]})
    # Exact tokens: the reference's main flat colours must appear exactly.
    counts = sorted(ref.getcolors(W * H) or [], reverse=True)
    capset = {c for _, c in (cap.getcolors(W * H) or [])}
    main_cols = [c for n, c in counts[:6] if n >= max(20, W * H // 200)]
    # +-1 per channel: alpha-blend rounding (shadows over the page colour).
    near = lambda c: any(abs(c[0] - d[0]) <= 1 and abs(c[1] - d[1]) <= 1 and abs(c[2] - d[2]) <= 1 for d in capset)
    missing = ["#%02x%02x%02x" % c for c in main_cols if c not in capset and not near(c)]
    bar = 2.5 if ref_p.split('/')[-1].startswith('screen-') and ref_p.endswith('-dark.png') else THRESH
    ok = m <= bar and not offsets and not missing
    out = {"mean": round(m, 2), "worst_tile": {"mean": round(worst[0], 1), "x": worst[1], "y": worst[2]}, "offsets": offsets[:12], "missing_colours": missing, "pass": ok}
    if "--json" in argv: print(json.dumps(out))
    else: print(f"{'PASS' if ok else 'FAIL'} mean {out['mean']} worst {out['worst_tile']} offsets {len(offsets)} {offsets[:4]} missing {missing}")
    return 0 if ok else 1

if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
