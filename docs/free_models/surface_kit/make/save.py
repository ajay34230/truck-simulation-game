import os,sys,json,shutil,re; os.chdir('/root/g3'); sys.path.insert(0,'.'); import batch; from PIL import Image
from concurrent.futures import ThreadPoolExecutor as X
T='/mnt/project-files/truck-game/free-assets/grab3d'; G={d[:2]:d for d in os.listdir(T) if re.match(r'\d\d-',d)}
def cp(a,b): shutil.copyfile(a,b); assert os.path.getsize(a)==os.path.getsize(b),b
import struct,numpy as np
def slim(a,b):
    """same file layout, values rounded (1/4 mm, 1/8192 picture tile, 1/256 normal) so that zip and git pack it small"""
    d=bytearray(open(a,'rb').read()); jl=struct.unpack('<I',d[12:16])[0]; j=json.loads(d[20:20+jl]); o=28+jl; done=set()
    for m in j['meshes']:
        for p in m['primitives']:
            for k,q in(('POSITION',4096),('NORMAL',256),('TEXCOORD_0',2048),('TEXCOORD_1',8192)):
                i=p['attributes'].get(k)
                if i is None or i in done: continue
                done.add(i); A=j['accessors'][i]; V=j['bufferViews'][A['bufferView']]; s=o+V.get('byteOffset',0)+A.get('byteOffset',0); n=A['count']*(2 if A['type']=='VEC2' else 3)
                x=np.frombuffer(d,'<f4',n,s); d[s:s+4*n]=((np.round(x*q)/q)+0.0).astype('<f4').tobytes()
    open(b,'wb').write(d); assert os.path.getsize(b)==len(d)
def f(r):
    no,g,n,t,mb=r; k=g[:2]
    if n in batch.WAIT: return n,None
    D=f'{T}/textured/{G[k]}'; os.makedirs(D,exist_ok=True); photo=n in batch.KEEP or k in('11','12'); s='small' if photo else 'lod'
    v=json.load(open(f'{s}/{n}.json')); m=dict(triangles=dict(original=v[0],near=v[1],far=v[2]),material='own pictures' if photo else 'surface kit')
    (cp if photo else slim)(f'{s}/{n}.glb',f'{D}/{n}.glb'); (cp if photo else slim)(f'{s}/{n}_far.glb',f'{D}/{n}_far.glb')
    if not photo:
        Image.open(f'out/{n}_shade.png').resize((512,512),Image.LANCZOS).save(f'/tmp/sh_{n}.png'); cp(f'/tmp/sh_{n}.png',f'{D}/{n}_shade.png'); m.update(json.load(open(f'out/{n}.json')))
    json.dump(m,open(f'{D}/{n}.json','w')); return n,m
if __name__=='__main__':
    sel=sys.argv[1:]; R=dict(X(6).map(f,[r for r in batch.reg if r[1][:2] in sel])); print(len(R),'left out:',[k for k,v in R.items() if v is None])
