import sys; sys.path.insert(0,'/root/w')
from glb import read; import numpy as np
for f,hw in(('cable_bridge_180m',3.9),('river_bridge_20m',4.4),('steel_bridge_24m',3.6),('timber_bridge_7m',1.6)):
    j,acc,_=read(f'/root/w/lbr/{f}.glb'); T=[]
    for m in j['meshes']:
        for p in m['primitives']: P=acc(p['attributes']['POSITION']); T.append(P[acc(p['indices']).reshape(-1,3)])
    X=np.concatenate(T); rng=np.random.default_rng(0); a=np.linalg.norm(np.cross(X[:,1]-X[:,0],X[:,2]-X[:,0]),axis=1); t=np.searchsorted(np.cumsum(a),rng.random(800000)*a.sum()).clip(0,len(X)-1); w=rng.random((800000,2)); w[w.sum(1)>1]=1-w[w.sum(1)>1]; q=X[t,0]+(X[t,1]-X[t,0])*w[:,:1]+(X[t,2]-X[t,0])*w[:,1:]
    b=q[(abs(q[:,0])<hw)&(q[:,1]>.12)&(q[:,1]<5)]; print(f,'in the way, 0.12 to 5 m high:',len(b), b.min(0).round(2) if len(b) else '', b.max(0).round(2) if len(b) else '', np.histogram(b[:,2],8,(-92,92))[0] if 'cable' in f else '', np.percentile(b[:,1],[50,90,99]).round(2) if len(b) else '')
    if 'cable' in f or 'timber' in f:
        h=b[b[:,1]>(.12 if 'cable' in f else .12)]; print(' x of what stands in the way:',np.histogram(h[:,0],14,(-hw,hw))); 
        for z0 in np.unique((h[:,2]//(10 if 'cable' in f else 1))): g=h[h[:,2]//(10 if 'cable' in f else 1)==z0]; print('  z',z0,len(g),'x',g[:,0].min().round(2),g[:,0].max().round(2),'closest to middle',abs(g[:,0]).min().round(2),'y',g[:,1].min().round(2),g[:,1].max().round(2))
