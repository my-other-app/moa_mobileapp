# usage: fnodes.py ID... -> nodes/<id>.json (REST, geometry off)
import json, sys, urllib.request, os
S=os.environ.get('MOA_FIG_DIR', os.path.expanduser('~/.cache/moa-figma')); os.makedirs(S+'/figdl',exist_ok=True); os.makedirs(S+'/nodes',exist_ok=True)
tok=open(os.path.expanduser('~/.config/moa/figma.token')).read().strip()
ids=','.join(sys.argv[1:])
req=urllib.request.Request(f'https://api.figma.com/v1/files/HWxdE3fIrxxKkVdZvjIqLF/nodes?ids={ids}',headers={'X-Figma-Token':tok})
d=json.load(urllib.request.urlopen(req,timeout=120))
for k,v in d['nodes'].items():
    json.dump(v['document'],open(f"{S}/nodes/{k.replace(':','-')}.json",'w')); print(k, v['document']['name'])
