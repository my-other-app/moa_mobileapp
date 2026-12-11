# usage: tree.py ID [maxdepth] -> compact outline with coords relative to frame
import json, sys, os
S=os.environ.get('MOA_FIG_DIR', os.path.expanduser('~/.cache/moa-figma')); os.makedirs(S+'/figdl',exist_ok=True); os.makedirs(S+'/nodes',exist_ok=True)
d=json.load(open(f"{S}/nodes/{sys.argv[1].replace(':','-')}.json"))
MAX=int(sys.argv[2]) if len(sys.argv)>2 else 99
ox,oy=d['absoluteBoundingBox']['x'],d['absoluteBoundingBox']['y']
def col(p):
    if p.get('type')!='SOLID' or p.get('visible') is False: return p.get('type','?')[:4]
    c=p['color']; a=p.get('opacity',1)*c.get('a',1)
    s='#%02x%02x%02x'%(round(c['r']*255),round(c['g']*255),round(c['b']*255))
    return s+('' if a>=0.999 else '@%.2f'%a)
def walk(n,dep):
    if n.get('visible') is False: return
    b=n.get('absoluteBoundingBox') or {}
    x=b.get('x',0)-ox; y=b.get('y',0)-oy
    s=f"{'  '*dep}{n['type'][:4]} {n.get('name','')[:40]!r} {x:.0f},{y:.0f} {b.get('width',0):.0f}x{b.get('height',0):.0f}"
    f=[col(p) for p in n.get('fills',[]) if p.get('visible',True)]
    if f: s+=' fill='+','.join(f)
    st=[col(p) for p in n.get('strokes',[]) if p.get('visible',True)]
    if st: s+=f" stroke={','.join(st)}/{n.get('strokeWeight')}"
    if n.get('cornerRadius'): s+=f" r={n['cornerRadius']}"
    if n.get('layoutMode'): s+=f" {n['layoutMode'][0]} gap={n.get('itemSpacing',0)} pad={n.get('paddingLeft',0)},{n.get('paddingTop',0)},{n.get('paddingRight',0)},{n.get('paddingBottom',0)}"
    if n.get('effects'): s+=' fx='+','.join(e['type'] for e in n['effects'] if e.get('visible',True))
    if n['type']=='TEXT':
        t=n.get('style',{}); s+=f" [{t.get('fontFamily')} {t.get('fontWeight')} {t.get('fontSize')}/{t.get('lineHeightPx',0):.1f} ls={t.get('letterSpacing',0):.2f}] {n.get('characters','')[:90]!r}"
    print(s)
    if dep<MAX and n['type']!='TEXT':
        for c in n.get('children',[]): walk(c,dep+1)
walk(d,0)
