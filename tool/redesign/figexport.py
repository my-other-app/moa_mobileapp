# usage: figexport.py CODE-THEME=ID ... -> figdl/CODE-THEME.png at 1x
import json, sys, urllib.request, os
S=os.environ.get('MOA_FIG_DIR', os.path.expanduser('~/.cache/moa-figma')); os.makedirs(S+'/figdl',exist_ok=True); os.makedirs(S+'/nodes',exist_ok=True)
tok=open(os.path.expanduser('~/.config/moa/figma.token')).read().strip()
pairs=[a.split('=') for a in sys.argv[1:]]
ids=','.join(p[1] for p in pairs)
req=urllib.request.Request(f'https://api.figma.com/v1/images/HWxdE3fIrxxKkVdZvjIqLF?ids={ids}&format=png&scale=1',headers={'X-Figma-Token':tok})
d=json.load(urllib.request.urlopen(req,timeout=180))
for name,i in pairs:
    url=d['images'][i]; open(f'{S}/figdl/{name}.png','wb').write(urllib.request.urlopen(url,timeout=180).read()); print(name)
