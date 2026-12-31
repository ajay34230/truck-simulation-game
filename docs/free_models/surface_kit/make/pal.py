# palette per model: colour clusters with roughness/metal and geometry stats
import json,struct,sys,io,numpy as np
from PIL import Image
CT={5120:np.int8,5121:np.uint8,5122:np.int16,5123:np.uint16,5125:np.uint32,5126:np.float32}; NC={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4}
def load(f):
    d=open(f,'rb').read(); n=struct.unpack('<I',d[12:16])[0]; j=json.loads(d[20:20+n]); return j,d[28+n:]
def acc(j,b,i):
    a=j['accessors'][i]; v=j['bufferViews'][a['bufferView']]; o=v.get('byteOffset',0)+a.get('byteOffset',0); t=CT[a['componentType']]; c=NC[a['type']]
    st=v.get('byteStride',0)
    if st and st!=c*np.dtype(t).itemsize:
        return np.stack([np.frombuffer(b,t,c,o+k*st) for k in range(a['count'])])
    return np.frombuffer(b,t,a['count']*c,o).reshape(-1,c)
def img(j,b,t):
    im=j['images'][j['textures'][t]['source']]; v=j['bufferViews'][im['bufferView']]; o=v.get('byteOffset',0); return Image.open(io.BytesIO(b[o:o+v['byteLength']])).convert('RGB')
if __name__=='__main__':
    for f in sys.argv[1:]:
        j,b=load(f); print('##',f, 'ext',j.get('extensionsUsed'))
        for m in j['meshes']:
            for p in m['primitives']:
                M=j['materials'][p['material']]; q=M['pbrMetallicRoughness']
                if 'baseColorTexture' not in q: print('  flat',M['name'],[round(x,2) for x in q.get('baseColorFactor',[1])],q.get('roughnessFactor'),q.get('metallicFactor'),M.get('alphaMode')); continue
                P=acc(j,b,p['attributes']['POSITION']); U=acc(j,b,p['attributes']['TEXCOORD_0']); I=acc(j,b,p['indices']).reshape(-1,3).astype(int)
                C=np.asarray(img(j,b,q['baseColorTexture']['index']).resize((1024,1024))); R=np.asarray(img(j,b,q['metallicRoughnessTexture']['index']).resize((1024,1024))) if 'metallicRoughnessTexture' in q else C*0+128
                uv=U[I].mean(1); x=np.clip((uv*1024).astype(int),0,1023); c=C[x[:,1],x[:,0]].astype(int); r=R[x[:,1],x[:,0]].astype(int)
                e=np.cross(P[I[:,1]]-P[I[:,0]],P[I[:,2]]-P[I[:,0]]); A=np.linalg.norm(e,axis=1)/2; n=e/(2*A[:,None]+1e-12)
                k=np.concatenate([c//24,r[:,1:]//24],1); K,iv=np.unique(k,axis=0,return_inverse=True); iv=iv.ravel(); ar=np.bincount(iv,A)
                print('  ',M['name'],'tris',len(I),'keys',len(K))
                for t in np.argsort(-ar)[:16]:
                    s=iv==t; w=A[s]/A[s].sum(); print('    ',f'{ar[t]/A.sum():.3f}','rgb',(c[s]*w[:,None]).sum(0).astype(int),'rough',int((r[s,1]*w).sum()),'met',int((r[s,2]*w).sum()),'up',round(float((n[s,1]*w).sum()),2),'|ny|',round(float((abs(n[s,1])*w).sum()),2),'n',s.sum())
