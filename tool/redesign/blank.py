# usage: blank.py SRC NAME -> copies SRC to test/figma_refs/NAME, blanking masks.txt rects grey
import sys
from PIL import Image, ImageDraw
W='/Users/muhammedr/development/projects/moa_app_wt/app-redesign'
src,name=sys.argv[1],sys.argv[2]
im=Image.open(src).convert('RGB'); d=ImageDraw.Draw(im)
for line in open(f'{W}/test/figma_refs/masks.txt'):
    p=line.split()
    if p and p[0]==name:
        for r in p[1:]:
            x0,y0,x1,y1=map(int,r.split(',')); d.rectangle([x0,y0,x1-1,y1-1],fill=(128,128,128))
im.save(f'{W}/test/figma_refs/{name}',optimize=True)
