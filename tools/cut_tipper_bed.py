"""Cuts the raised bed of the approved orange_dump_truck free and lowers it, so the game can tip it (truck_model.gd "tip").
Run once: needs free-models/approved/vehicles/orange_dump_truck.glb of branch v0.8-free-models unpacked in /tmp/veh."""
import json,struct,numpy as np
from scipy.sparse import coo_matrix; from scipy.sparse.csgraph import connected_components
b=open('/tmp/veh/free-models/approved/vehicles/orange_dump_truck.glb','rb').read(); n=struct.unpack('<I',b[12:16])[0]; j=json.loads(b[20:20+n]); d=b[28+n:]
T={5126:np.float32,5123:np.uint16,5125:np.uint32,5121:np.uint8,5122:np.int16,5120:np.int8}; W={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4}
def acc(i):
    a=j['accessors'][i]; v=j['bufferViews'][a['bufferView']]; t=T[a['componentType']]; w=W[a['type']]; st=v.get('byteStride',0); o=v.get('byteOffset',0)+a.get('byteOffset',0)
    assert st in (0,w*t().nbytes),st
    return np.frombuffer(d,t,a['count']*w,o).reshape(-1,w)
for nd in j['nodes']: print({k:v for k,v in nd.items() if k!='children'})
me=j['meshes'][[x for x in j['nodes'] if x.get('name')=='body'][0]['mesh']]['primitives'][0]; print(me)
p=acc(me['attributes']['POSITION']); ix=acc(me['indices']).reshape(-1,3).astype(int)
key=np.round(p*500).astype(int); _,w=np.unique(key,axis=0,return_inverse=True); w=w.ravel(); f=w[ix]; m=w.max()+1
g=coo_matrix((np.ones(len(f)*2),(np.r_[f[:,0],f[:,1]],np.r_[f[:,1],f[:,2]])),shape=(m,m)); k,l=connected_components(g,directed=False)
fl=l[f[:,0]]
for c in np.argsort(-np.bincount(fl,minlength=k))[:25]:
    q=p[ix[fl==c].ravel()]; print(c,(fl==c).sum(),q.min(0).round(2),q.max(0).round(2))
# ---- cut the bed free and lower it
A=me['attributes']; P=p.copy(); N=acc(A['NORMAL']).copy(); U=acc(A['TEXCOORD_0']).copy(); G=acc(A['TANGENT']).copy()
hinge=np.array([0,1.67,3.02]); ang=np.radians(31.0); c,s=np.cos(ang),np.sin(ang)
# height over the underside of the raised bed
def over(q): dz=q[:,2]-hinge[2]; dy=q[:,1]-hinge[1]; return dy*c+dz*s*1.0
c,s=np.cos(np.radians(28.8)),np.sin(np.radians(28.8)); h=over(P); c,s=np.cos(ang),np.sin(ang); v=P[ix]; hf=h[ix]; cen=v.mean(1); hc=hf.mean(1)
bed=(hf.min(1)>-0.16)&(cen[:,1]>1.45)&(cen[:,2]>-0.9)
bed|=(hc>0.0)&(cen[:,2]>-0.9)&(cen[:,1]>1.75)
# strut, flaps and cables under the raised bed: out of sight when it is down
loose=~bed&(cen[:,2]>-0.75)&(v[:,:,1].max(1)>1.72)
print('bed',bed.sum(),'loose',loose.sum(),'rest',(~bed&~loose).sum())
def rot(q,o=hinge):
    r=q-o if o is not None else q.copy(); y=r[:,1]*c+r[:,2]*s; z=-r[:,1]*s+r[:,2]*c; r=np.c_[r[:,0],y,z]; return (r+o if o is not None else r).astype(np.float32)
def pack(mask,turn):
    f=ix[mask]; uq,inv=np.unique(f,return_inverse=True); q,nn,t=P[uq],N[uq].astype(np.float32),G[uq].astype(np.float32).copy()
    if turn: q=rot(q)-np.array([0,0.05,0]); nn=rot(nn,None); t[:,:3]=rot(t[:,:3],None)
    return q.astype(np.float32),nn,U[uq],t,inv.reshape(-1,3).astype(np.uint16)
B=pack(bed,True); tv=B[0][B[4].astype(int)]; fn=np.cross(tv[:,1]-tv[:,0],tv[:,2]-tv[:,0]); area=np.linalg.norm(fn,axis=1)/2; fn/=np.maximum(1e-9,2*area)[:,None]; tc=tv.mean(1)
# The bed is a closed block in the model: its lid goes, its rear wall becomes a flap, and the walls get an inside.
lid=(fn[:,1]>0.8)&(tc[:,1]>2.3)&(tc[:,1]<3.25)&(tc[:,2]>-0.75); gate=(fn[:,2]>0.8)&(tc[:,2]>3.35)
print('lid',lid.sum(),area[lid].sum().round(2),'gate',gate.sum(),area[gate].sum().round(2))
def take(mask,inside,least=0.0):
    f=B[4][mask&(area>least)].astype(int); uq,inv=np.unique(f,return_inverse=True); f=inv.reshape(-1,3)
    if not inside: return [B[0][uq],B[1][uq],B[2][uq],B[3][uq],f]
    return [(B[0][uq]-B[1][uq]*0.05).astype(np.float32),-B[1][uq],B[2][uq],B[3][uq],f[:,::-1]]
def join(x,y): return tuple([np.concatenate([p_,q_]) for p_,q_ in zip(x[:4],y[:4])]+[np.concatenate([x[4],y[4]+len(x[0])]).astype(np.uint16)])
wall=~lid&~gate
parts={'body':pack(~bed&~loose,False),'bed':join(take(wall,False),take(wall,True,0.0004)),'gate':join(take(gate,False),take(gate,True))}
for k_,v_ in parts.items(): print(k_,len(v_[4]),v_[0].min(0).round(2),v_[0].max(0).round(2))
data=bytearray(d)
def add(a,kind,ct,target=None):
    while len(data)%4: data.append(0)
    o=len(data); r=a.tobytes(); data.extend(r); j['bufferViews'].append({'buffer':0,'byteOffset':o,'byteLength':len(r)}); e={'bufferView':len(j['bufferViews'])-1,'componentType':ct,'count':a.size if kind=='SCALAR' else len(a),'type':kind}
    if kind=='VEC3': e['min']=[float(x) for x in a.min(0)]; e['max']=[float(x) for x in a.max(0)]
    j['accessors'].append(e); return len(j['accessors'])-1
ut=j['accessors'][A['TEXCOORD_0']]; un=ut.get('normalized',False)
def prim(t):
    u=t[2]; i={'POSITION':add(t[0],'VEC3',5126),'NORMAL':add(t[1],'VEC3',5126),'TEXCOORD_0':add(u,'VEC2',ut['componentType']),'TANGENT':add(t[3],'VEC4',5126)}
    if un: j['accessors'][i['TEXCOORD_0']]['normalized']=True
    return {'attributes':i,'indices':add(t[4].ravel(),'SCALAR',5123),'material':0}
b0=[x for x in j['nodes'] if x.get('name')=='body'][0]; j['meshes'][b0['mesh']]['primitives']=[prim(parts['body'])]
par=[x for x in j['nodes'] if 'children' in x][0]
for w_ in ('bed','gate'): j['meshes'].append({'name':w_,'primitives':[prim(parts[w_])]}); j['nodes'].append({'name':w_,'mesh':len(j['meshes'])-1}); par['children'].append(len(j['nodes'])-1)
# drop what is no longer used
used=sorted({a for m_ in j['meshes'] for q in m_['primitives'] for a in list(q['attributes'].values())+[q['indices']]}); mp={a:i for i,a in enumerate(used)}
for m_ in j['meshes']:
    for q in m_['primitives']: q['attributes']={k_:mp[v_] for k_,v_ in q['attributes'].items()}; q['indices']=mp[q['indices']]
j['accessors']=[j['accessors'][a] for a in used]
while len(data)%4: data.append(0)
j['buffers'][0]['byteLength']=len(data); t=json.dumps(j).encode(); t+=b' '*(-len(t)%4)
open('/tmp/quarry_tipper.glb','wb').write(struct.pack('<III',0x46546C67,2,28+len(t)+len(data))+struct.pack('<II',len(t),0x4E4F534A)+t+struct.pack('<II',len(data),0x4E4942)+bytes(data))
