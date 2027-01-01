from gl import *; import time
R_={'namaqualand_cliff_01':(3500,1024),'mountainside':(4000,1024),'rock_face_01':(2500,1024),'boulder_01':(900,512),'namaqualand_boulder_04':(1200,512),'rock_moss_set_01':(420,512),'sand_rocks_small_01':(2600,512),'tree_stump_01':(1200,512),'dead_tree_trunk_02':(1800,512)}
def run(k):
    t=time.time(); nt,res=R_[k]; L,M=loadg(f'dv/{k}/{k}.gltf'); T=M[0]; parts=[]; src=[]; org=[]
    P=np.concatenate([l[2] for l in L]); N=np.concatenate([l[3] for l in L]); U=np.concatenate([l[4] for l in L]); o=np.cumsum([0]+[len(l[2]) for l in L]); I=np.concatenate([l[5]+q for l,q in zip(L,o)]).reshape(-1).astype('u4'); U=U-np.floor(U.min(0)) if U.min()<0 else U
    if U.max()>1.001: print(k,'uv up to',U.max(0)); U=U%1
    S=source(P,N,U,I,T,2048 if res>512 else 1024)
    for l in L: V,F=cut(l[2],l[5].reshape(-1).astype('u4'),nt); parts.append((V,F,corner_normals(V,F)))
    us,ut=atlas(parts,res,3 if res>512 else 2); B,O,Q,d=bake(parts,us,S,res); w=W(); o=head(w,dict(base=B,orm=O,nor=Q,mat=T['mat']),k,res); o['nodes']=[{'name':k,'children':[]}] if len(L)>1 else []; o['meshes']=[]; g=min(p[0][:,1].min() for p in parts)
    for i,((V,F,n),u) in enumerate(zip(parts,us)):
        nm=k if len(L)==1 else 'stone_%d'%(i+1); c=np.array([(V[:,0].min()+V[:,0].max())/2,V[:,1].min() if len(L)>1 else max(g,0) if 0 else 0,(V[:,2].min()+V[:,2].max())/2]); c[1]=c[1] if len(L)>1 else 0
        o['meshes'].append({'name':nm,'primitives':[out_part(w,V-c,F,n,u,np.zeros(3))]}); nd={'name':nm,'mesh':i}
        if len(L)>1: nd['translation']=[float(c[0]),0,float(c[2])]; o['nodes'][0]['children'].append(len(o['nodes']))
        o['nodes'].append(nd)
    o['scenes']=[{'nodes':[0]}]; os.makedirs('ln',exist_ok=True); w.save(o,f'ln/{k}.glb'); print(k,sum(len(p[1]) for p in parts),os.path.getsize(f'ln/{k}.glb')//1000,'kB',np.ptp(P,0).round(1),round(time.time()-t,1),flush=True)
if __name__=='__main__':
    from concurrent.futures import ProcessPoolExecutor as PP
    with PP(4) as p: list(p.map(run,sys.argv[1:] or R_))
