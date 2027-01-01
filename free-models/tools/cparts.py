from bake import *; import os
def run(a):
    k,name,size,ax,nt,res,turn=a; P,N,U,I,T=load(f'dv/{k}/{k}.glb'); t=np.array([-1,1,-1.]) if turn else np.ones(3); P,N=P*t,N*t; S=source(P,N,U,I,T,2048); F=I.reshape(-1,3); s=size/np.ptp(P[:,ax]); lo,hi=P.min(0),P.max(0)
    if name=='steering_wheel': rad=np.hypot(P[:,0]-(lo[0]+hi[0])/2,P[:,1]-(lo[1]+hi[1])/2); rim=P[rad>.93*rad.max()]; c=np.array([(lo[0]+hi[0])/2,(lo[1]+hi[1])/2,rim[:,2].mean()]); print('rim thick',np.ptp(rim[:,2])*s,'outer r',rad.max()*s)
    else: c=np.array([(lo[0]+hi[0])/2,lo[1],(lo[2]+hi[2])/2])
    lab=np.zeros(len(F),int); names=[name]
    if name=='gear_lever': lab=(P[F][...,1].max(1)>lo[1]+.075*(hi[1]-lo[1])).astype(int); names=['plate','lever']
    parts=[]
    for i,n in enumerate(names): J=F[lab==i].reshape(-1); V,Q=cut(P,J,min(nt if n!='plate' else 160,len(J)//3)); parts.append((V,Q,corner_normals(V,Q,60)))
    us,_=atlas(parts,res,3); B,O,M,d=bake(parts,us,S,res); w=W(); o=head(w,dict(base=B,orm=O,nor=M,mat=T['mat']),name,res); o['nodes']=[{'name':name,'children':list(range(1,len(names)+1))}]; o['meshes']=[]
    for i,(n,(V,Q,cn),u) in enumerate(zip(names,parts,us)): o['meshes'].append({'name':n,'primitives':[out_part(w,(V-c)*s,Q,cn,u,np.zeros(3))]}); o['nodes'].append({'name':n if len(names)>1 else name+'_mesh','mesh':i})
    o['scenes']=[{'nodes':[0]}]; os.makedirs('lc',exist_ok=True); w.save(o,f'lc/{name}.glb'); print(name,sum(len(p[1]) for p in parts),(np.ptp(P,0)*s).round(3),os.path.getsize(f'lc/{name}.glb')//1000)
from concurrent.futures import ProcessPoolExecutor as PP
if __name__=='__main__':
    with PP(3) as p: list(p.map(run,[('car-steering-wheel','steering_wheel',.482,0,4500,1024,0),('car-front-seat','driver_seat',1.22,1,3500,1024,1),('manual-gear-shifter','gear_lever',.40,1,2000,512,0)]))
