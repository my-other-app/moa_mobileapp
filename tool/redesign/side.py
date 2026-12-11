# usage: side.py NAME [y0 y1] -> p12/side.png (ref | golden)
import sys, os
from PIL import Image
W='/Users/muhammedr/development/projects/moa_app_wt/app-redesign'
n=sys.argv[1]
r=Image.open(f'{W}/test/figma_refs/{n}.png').convert('RGB'); g=Image.open(f'{W}/test/goldens/goldens/{n}.png').convert('RGB')
y0=int(sys.argv[2]) if len(sys.argv)>2 else 0; y1=int(sys.argv[3]) if len(sys.argv)>3 else r.size[1]
w=r.size[0]; o=Image.new('RGB',(w*2+8,y1-y0),(255,0,0))
o.paste(r.crop((0,y0,w,y1)),(0,0)); o.paste(g.crop((0,y0,w,y1)),(w+8,0)); o.save(__import__('os').environ.get('MOA_FIG_DIR', __import__('os').path.expanduser('~/.cache/moa-figma'))+'/side.png')
