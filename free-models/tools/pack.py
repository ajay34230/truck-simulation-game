import json,os,glob,shutil,struct,csv,sys; from PIL import Image,ImageDraw,ImageFont
A='/mnt/project-files/truck-game/free-assets/approved/'; v=json.load(open('var.json')); rows=[]
G={}
def add(n,name,maker,url,p):
    f=p.split('/')[-1]
    g={'lv':'vehicles','ln':'nature'}.get(p.split('/')[0],p.split('/')[-2]); d=open(p,'rb').read(20); j=json.loads(open(p,'rb').read()[20:20+struct.unpack('<I',d[12:16])[0]])
    t=sum(j['accessors'][q['indices']]['count']//3 for m in j['meshes'] for q in m['primitives']); os.makedirs(A+g,exist_ok=True); shutil.copy(p,A+g+'/'+f); m=p[:-4]+'_paint.png'
    if os.path.exists(m): shutil.copy(m,A+g+'/')
    acc=[j['accessors'][q['attributes']['POSITION']] for m_ in j['meshes'][:1] for q in m_['primitives']]; sz=[max(a['max'][i] for a in acc)-min(a['min'][i] for a in acc) for i in range(3)]
    parts=[x['name'] for x in j['nodes'][1:]] if g=='vehicles' else []; G.setdefault(g,[]).append((n,name,p)); rows.append((n,name,g,f,t,os.path.getsize(p)//1000,'%.2f x %.2f x %.2f'%(sz[2],sz[0],sz[1]),', '.join(x for x in parts if x!='body'),'yes' if os.path.exists(m) else '',maker,url))
    far=p[:-4]+'_far.glb'
    if os.path.exists(far): shutil.copy(far,A+g+'/')
for n,name,sec,maker,tris,url in v:
    s=url.rstrip('/').split('/')[-1]; f=s.replace('-','_')+'.glb'; p=next((q for q in ['lv/'+f]+glob.glob('ls/*/'+f)+['ln/'+f] if os.path.exists(q)),None)
    vs=[p] if p else sorted(glob.glob('ln/'+f[:-4]+'_[abc].glb'))
    if not vs: print('missing',n,name,s); continue
    for p in vs: add(n,name if len(vs)==1 else name.split(',')[0]+' '+p[-5].upper(),maker,url,p)
rows.sort(); o=['# Light versions of numbers 39 to 170','','Made by the scripts in `tools/`. Size is length x width x height in metres. People and animals stand still for now, they have no bones yet.','','| No. | Name | File | Triangles | kB | Size | Turning parts | Repaint mask |','|---|---|---|---|---|---|---|---|']
o+=['| %d | %s | %s/%s | %s | %d | %s | %s | %s |'%(r[0],r[1],r[2],r[3],format(r[4],','),r[5],r[6],r[7],r[8]) for r in rows]; open(A+'LIGHT_MODELS.md','w').write('\n'.join(o)+'\n')
L=[l for l in open(A+'LICENCES.csv').read().split('\n') if l and not (l.split(' ')[0].isdigit() and int(l.split(' ')[0])>38)]
L+=['%d %s,%s,%s,CC0,"reduced, new picture layout, real size"'%(r[0],r[1].replace(',',''),r[9].replace(',',' and'),r[10]) for r in rows]; open(A+'LICENCES.csv','w').write('\n'.join(L)+'\n')
json.dump(G,open('groups.json','w')); print({g:len(x) for g,x in G.items()},sum(r[5] for r in rows)//1000,'MB')
