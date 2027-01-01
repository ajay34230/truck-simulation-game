# light trees: the crown becomes a set of see-through cards, each one a real picture of its own part of the crown; the trunk is cut down
from gl import *; import time,gc
from scipy.sparse import coo_matrix; from scipy.sparse.csgraph import connected_components as CC; from scipy.ndimage import gaussian_filter
from scipy.cluster.vq import kmeans2
# name: (cards groups, tile px, picture size, triangles of wood, wood picture, variants to keep)
T_={'jacaranda_tree':(84,144,2048,2200,512,1),'tree_small_02':(40,112,1024,900,512,1),'island_tree_01':(40,112,1024,1000,512,1),'island_tree_02':(40,112,1024,900,512,1),'pine_tree_01':(48,100,1024,700,512,3),'fir_tree_01':(48,100,1024,700,512,3),'searsia_lucida':(16,85,512,220,256,3),'wild_rooibos_bush':(9,102,512,90,128,3),'didelta_spinosa':(16,85,512,220,256,3)}
rng=np.random.default_rng(4)
def pts(P,N,U,F,n,B,A):
    a=np.linalg.norm(np.cross(P[F[:,1]]-P[F[:,0]],P[F[:,2]]-P[F[:,0]]),axis=1); c=np.cumsum(a); t=np.searchsorted(c,rng.random(n)*c[-1]).clip(0,len(F)-1); r=rng.random((n,2),'f4'); r[r.sum(1)>1]=1-r[r.sum(1)>1]; w=np.c_[1-r.sum(1),r].astype('f4'); f=F[t]
    mix=lambda X:sum(X[f[:,k]]*w[:,k:k+1] for k in range(3)); u=mix(U)%1; h,wd=B.shape[:2]; y,x=(u[:,1]*h).astype(int).clip(0,h-1),(u[:,0]*wd).astype(int).clip(0,wd-1); k=slice(None)
    if A is not None: k=A[y,x]>105
    return mix(P)[k].astype('f4'),nz(mix(N))[k].astype('f4'),B[y,x][k],(y[k],x[k]),c[-1]
def shot(Q,C,c,d,up,px,py,box=None,ss=2):
    '''picture of the points, seen from direction d: colour and see-through'''
    r=nz(np.cross(up,d)); u=np.cross(d,r); q=Q-c; a,b,z=q@r,q@u,q@d
    if box is None: a0,a1=np.percentile(a,[.4,99.6]); b0,b1=np.percentile(b,[.4,99.6])
    else: a0,a1,b0,b1=box
    W_,H_=px*ss,py*ss; i=((a-a0)/(a1-a0)*W_).astype(int); j=((b1-b)/(b1-b0)*H_).astype(int); m=(i>=0)&(i<W_)&(j>=0)&(j<H_); i,j,z,cc=i[m],j[m],z[m],C[m]; o=np.argsort(z); I=np.zeros((H_*W_,3)); K=np.zeros(H_*W_); id=j[o]*W_+i[o]; I[id]=cc[o]; K[id]=1
    # small holes between sampled points
    I=I.reshape(H_,W_,3); K=K.reshape(H_,W_); g=gaussian_filter(K,.7); I2=np.stack([gaussian_filter(I[...,t]*K,.7) for t in range(3)],-1)/(g[...,None]+1e-6); h=(K==0)&(g>.42); I[h]=I2[h]; K[h]=1
    s=lambda X:X.reshape(py,ss,px,ss,-1).mean((1,3)); k=s(K[...,None])[...,0]; I=s(I*K[...,None])/(k[...,None]+1e-6); return I,k,(a0,a1,b0,b1),r,u,z
def wood(L,M,nt,res):
    '''the thick pieces of trunk and branches, cut down, with their own small picture'''
    Ps,Fs,o=[],[],0; S=[[],[],[],[],[]]
    ar=[np.linalg.norm(np.cross(l[2][l[5][:,1]]-l[2][l[5][:,0]],l[2][l[5][:,2]]-l[2][l[5][:,0]]),axis=1).sum() for l in L]
    for l,a in zip(L,ar):
        P,N,U,F=l[2:]; _,w=np.unique((P*1e4).round(),axis=0,return_inverse=True); w=w.reshape(-1); f=w[F]; n=w.max()+1; k,cc=CC(coo_matrix((np.ones(len(f)*2,'i1'),(np.r_[f[:,0],f[:,1]],np.r_[f[:,1],f[:,2]])),shape=(n,n)),False); c=cc[f[:,0]]
        X=P[F]; ta=np.linalg.norm(np.cross(X[:,1]-X[:,0],X[:,2]-X[:,0]),axis=1)/2; A=np.bincount(c,ta,k); lo=np.full((k,3),1e9); hi=-lo; cm=X.mean(1); [np.minimum.at(lo[:,q],c,cm[:,q]) for q in range(3)]; [np.maximum.at(hi[:,q],c,cm[:,q]) for q in range(3)]; ln=np.linalg.norm(np.maximum(hi-lo,1e-6),axis=1); th=A/ln; sc=A*np.sqrt(th); sc[A==0]=0
        S_=np.sort(sc)[::-1]; keep=sc>=S_[min(KEEP-1,len(S_)-1)]; keep&=sc>sc.max()*.004; F=F[keep[c]]; Fs.append(F+o); Ps.append(P); o+=len(P)
        B=np.asarray(M[l[1]]['base'].convert('RGB')); q=pts(P,N,U,F,500000,B,None); mt=np.asarray(M[l[1]]['orm'].convert('RGB').resize(B.shape[1::-1])); S[0].append(q[0]); S[1].append(q[1]); S[2].append(q[2]); S[3].append(mt[q[3]]); S[4].append(q[1])
    V,F=cut(np.concatenate(Ps).astype('f8'),np.concatenate(Fs).reshape(-1).astype('u4'),nt); n=corner_normals(V,F,70); us,_=atlas([(V,F,n)],res,2); src=[np.concatenate(s) for s in S]; src=[src[0].astype('f8'),src[1].astype('f8'),src[2],src[3],src[4].astype('f8')]; B,O,Q,_=bake([(V,F,n)],us,src,res); return V,F,n,us[0],B,O
KEEP=30
def jpg(im,q=88): b=io.BytesIO(); im.save(b,'JPEG',quality=q); return b.getvalue()
def one(k,nm,L,M,al):
    t0=time.time(); G,tile,res,nw,wr,_=T_[k]; leaf=[];
    A=None if al is None else np.asarray(Image.open(al).convert('L'))
    lv=[l for l in L if any(s in M[l[1]]['name'] for s in('leav','twig')) or k=='didelta_spinosa']; wd=[l for l in L if not any(l is q for q in lv)] if k!='didelta_spinosa' else L
    tot=7e6 if res>1024 else 4.5e6 if res>512 else 2e6; ar=[np.linalg.norm(np.cross(l[2][l[5][:,1]]-l[2][l[5][:,0]],l[2][l[5][:,2]]-l[2][l[5][:,0]]),axis=1).sum() for l in lv]
    R=[pts(l[2],l[3],l[4],l[5],int(tot*a/sum(ar)),np.asarray(M[l[1]]['base'].convert('RGB')),A if A is None or A.shape==np.asarray(M[l[1]]['base']).shape[:2] else np.asarray(Image.fromarray(A).resize(M[l[1]]['base'].size))) for l,a in zip(lv,ar)]
    R+=[pts(l[2],l[3],l[4],l[5],int(tot*.12),np.asarray(M[l[1]]['base'].convert('RGB')),None) for l in wd if 'trunk' not in M[l[1]]['name'] and k!='didelta_spinosa' and not(k.startswith('island') and M[l[1]]['name']==k)]
    P=np.concatenate([r[0] for r in R]); C=np.concatenate([r[2] for r in R]).astype('f4'); del R; gc.collect()
    V,F,n,uw,WB,WO=wood(wd,M,nw,wr); gmin=min(V[:,1].min(),P[:,1].min()); H=max(P[:,1].max(),V[:,1].max())
    # light from the sky: darker where much foliage is above and around
    lo,hi=P.min(0),P.max(0); cell=(hi-lo).max()/36; ix=((P-lo)/cell).astype(int); D=np.zeros(ix.max(0)+1); np.add.at(D,tuple(ix.T),1); D/=np.percentile(D[D>0],75); D=np.minimum(D,1.6); ab=np.cumsum(D[:,::-1],1)[:,::-1]-D*.5; ab=gaussian_filter(ab,.8); sh=.58+.42*np.exp(-ab/3.2); C=C*sh[tuple(ix.T)][:,None]
    ctr=(lo+hi)/2; s=rng.choice(len(P),min(40000,len(P)),False); sc=np.array([1,1.15,1]); cen,_=kmeans2(P[s]*sc,G,iter=12,minit='++',seed=3); lab=cKDTree(cen).query(P*sc,workers=1)[1]; cen=cen/sc
    n2=2*G; cols=res//tile; assert cols*cols>=n2,(cols*cols,n2); AT=np.zeros((res,res,3)); AL=np.zeros((res,res)); Vs=[];Ns=[];Us=[]; up=np.array([0,1.,0]); rad=(hi-lo)/2; i=0; cr=np.array([ctr[0],lo[1]+.35*(hi[1]-lo[1]),ctr[2]])
    for g in range(G):
        m=lab==g
        if m.sum()<200: continue
        Q=P[m].astype('f8'); K=C[m]; c=Q.mean(0)
        if k=='jacaranda_tree' and c[1]<lo[1]+.2*(hi[1]-lo[1]): continue   # a low twig that would hang in the air
        o=(c-cr)/rad; hz=np.array([o[0],0,o[2]]); hz=nz(hz) if np.linalg.norm(hz)>.05 else nz(rng.normal(size=3)*[1,0,1]); a=rng.uniform(-.5,.5); c_,s_=np.cos(a),np.sin(a); hz=np.array([hz[0]*c_-hz[2]*s_,0,hz[0]*s_+hz[2]*c_]); top=max(0,o[1])
        for d in(nz(hz+up*(.25+.5*top)),nz(np.array([-hz[2],0,hz[0]])+up*(.15+(.9 if g%3==0 else .2)))):
            Z,A2,(a0,a1,b0,b1),r,u,z=shot(Q,K,c,d,up,tile-4,tile-4); y,x=i//cols*tile+2,i%cols*tile+2; AT[y:y+tile-4,x:x+tile-4]=Z; AL[y:y+tile-4,x:x+tile-4]=A2; zz=np.median(z)*.5
            q=np.array([c+r*e*1.08+u*f*1.08+d*zz for e,f in((a0,b0),(a1,b0),(a1,b1),(a0,b1))]); Vs.append(q); nn=nz((q-cr)/rad*np.array([1,1,1])+up*.25); Ns.append(nn); Us.append(np.array([[x,y+tile-4],[x+tile-4,y+tile-4],[x+tile-4,y],[x,y]])/res); i+=1
    m=AL>.02; ti=np.where(m,0,-1); AT=fill(AT.clip(0,255).astype('u1'),ti); al8=(np.clip(AL*1.9,0,1)*255).astype('u1'); X=np.dstack([AT,al8])
    w=W(); mats=[]; imgs=[]
    b=io.BytesIO(); Image.fromarray(X,'RGBA').save(b,'PNG',optimize=True); leafpng=b.getvalue()
    return dict(V=V,F=F,n=n,uw=uw,WB=WB,WO=WO,cards=(np.array(Vs),np.array(Ns),np.array(Us)),png=leafpng,g=gmin,H=H,P=P,C=C,t=t0)
def glb(f,prims,imgs,mats,name):
    B=b''; vw=[];ac=[]
    def v(d,t=None):
        nonlocal B; B=B.ljust(-(-len(B)//4)*4,b'\0'); q=dict(buffer=0,byteOffset=len(B),byteLength=len(d)); q.update({'target':t} if t else {}); vw.append(q); B+=d; return len(vw)-1
    def a(x,ty,ct,t,mm=False): x=np.ascontiguousarray(x); q=dict(bufferView=v(x.tobytes(),t),componentType=ct,count=len(x),type=ty); q.update(dict(min=x.min(0).tolist(),max=x.max(0).tolist()) if mm else {}); ac.append(q); return len(ac)-1
    ms=[]
    for nm,mt,P,N,U,I in prims: ms.append(dict(name=nm,primitives=[dict(material=mt,attributes=dict(POSITION=a(P.astype('<f4'),'VEC3',5126,34962,True),NORMAL=a(N.astype('<f4'),'VEC3',5126,34962),TEXCOORD_0=a(U.astype('<f4'),'VEC2',5126,34962)),indices=a(I.reshape(-1).astype('<u2'),'SCALAR',5123,34963))]))
    im=[dict(bufferView=v(d),mimeType='image/png' if d[:4]==b'\x89PNG' else 'image/jpeg',name=n) for n,d in imgs]
    j=dict(asset=dict(version='2.0'),scene=0,scenes=[dict(nodes=[0])],nodes=[dict(name=name,children=list(range(1,len(ms)+1)))]+[dict(name=m['name'],mesh=i) for i,m in enumerate(ms)],meshes=ms,materials=mats,textures=[dict(source=i,sampler=0) for i in range(len(im))],samplers=[dict(magFilter=9729,minFilter=9987,wrapS=33071,wrapT=33071)],images=im,accessors=ac,bufferViews=vw,buffers=[dict(byteLength=0)])
    B=B.ljust(-(-len(B)//4)*4,b'\0'); j['buffers'][0]['byteLength']=len(B); J=json.dumps(j).encode(); J=J.ljust(-(-len(J)//4)*4); open(f,'wb').write(struct.pack('<4sIIII',b'glTF',2,28+len(J)+len(B),len(J),0x4E4F534A)+J+struct.pack('<II',len(B),0x4E4942)+B)
def run(k):
    L,M=loadg(f'dv/{k}/{k}.gltf'); al=next((f'dv/{k}/textures/{a}.jpg' for a in('leaves_alpha','twig_alpha','Alpha') if os.path.exists(f'dv/{k}/textures/{a}.jpg')),None); ns=list(dict.fromkeys(l[0] for l in L))[:T_[k][5]]; os.makedirs('ln',exist_ok=True)
    for q,nn in enumerate(ns):
        l=[x for x in L if x[0]==nn]; r=one(k,nn,l,M,al); f=k+('_'+'abc'[q] if len(ns)>1 else ''); V,F,n,uw=r['V'],r['F'],r['n'],r['uw']; base=np.median(V[V[:,1]<r['g']+.06*(r['H']-r['g'])],0); off=np.array([base[0],0,base[2]])
        X=np.c_[V[F].reshape(-1,3)-off,n.reshape(-1,3),uw.reshape(-1,2)]; u,i=np.unique(X.round(5),axis=0,return_inverse=True); cv,cn,cu=r['cards']; m=len(cv); I=(np.arange(m)[:,None,None]*4+np.array([[0,1,2],[0,2,3]])).reshape(-1); I=np.r_[I,I[::-1]+m*4]; cv,cn,cu=[np.r_[e,e] for e in(cv,cn,cu)]
        mat=[dict(name=f+'_wood',pbrMetallicRoughness=dict(baseColorTexture=dict(index=0),metallicFactor=0,roughnessFactor=.95)),dict(name=f+'_leaves',alphaMode='MASK',alphaCutoff=.4,doubleSided=False,pbrMetallicRoughness=dict(baseColorTexture=dict(index=1),metallicFactor=0,roughnessFactor=.9))]
        glb(f'ln/{f}.glb',[('wood',0,u[:,:3],u[:,3:6],u[:,6:],i.reshape(-1)),('leaves',1,(cv-off).reshape(-1,3),cn.reshape(-1,3),cu.reshape(-1,2),I)],[('wood',jpg(r['WB'] if isinstance(r['WB'],Image.Image) else Image.fromarray(r['WB']))),('leaves',r['png'])],mat,f)
        # far version: two crossed pictures of the whole tree
        P,C=r['P']-off,r['C']; q2=cKDTree  # leaves
        wp=[]; a=np.linalg.norm(np.cross(V[F[:,1]]-V[F[:,0]],V[F[:,2]]-V[F[:,0]]),axis=1); t=np.searchsorted(np.cumsum(a),rng.random(400000)*a.sum()).clip(0,len(F)-1); b=rng.random((400000,2)); b[b.sum(1)>1]=1-b[b.sum(1)>1]; b=np.c_[1-b.sum(1),b]; wx=(V[F[t]]*b[...,None]).sum(1)-off; uu=(uw.reshape(-1,3,2)[t]*b[...,None]).sum(1); WBa=np.asarray(r['WB']); S=len(WBa); wc=WBa[(uu[:,1]*S).astype(int).clip(0,S-1),(uu[:,0]*S).astype(int).clip(0,S-1)]*.7; P=np.r_[P,wx]; C=np.r_[C,wc]
        hx=np.abs(P[:,[0,2]]).max()*1.01; y0,y1=P[:,1].min(),P[:,1].max()*1.01; big=T_[k][2]>512; h=512 if big else 256; wdt=h//2; R=np.zeros((h,h,4),'u1'); vs=[];us=[];nrm=[]
        for e,d in enumerate((np.array([0,0,1.]),np.array([1.,0,0]))):
            Z,A2,_,rr,uu2,_=shot(P,C,np.zeros(3),d,np.array([0,1.,0]),wdt,h,(-hx,hx,y0,y1),3); Z=fill(Z.clip(0,255).astype('u1'),np.where(A2>.02,0,-1)); R[:,e*wdt:(e+1)*wdt]=np.dstack([Z,(np.clip(A2*1.5,0,1)*255).astype('u1')]); vs+=[rr*x+np.array([0,y,0]) for x,y in((-hx,y0),(hx,y0),(hx,y1),(-hx,y1))]; g=1/h; us+=[(e*.5+g,1),(e*.5+.5-g,1),(e*.5+.5-g,0),(e*.5+g,0)]; nrm+=[nz(np.array([0,.7,0])+rr*x/hx*.6+d*.3) for x in(-hx,hx,hx,-hx)]
        bb=io.BytesIO(); Image.fromarray(R,'RGBA').save(bb,'PNG',optimize=True); m2=dict(mat[1]); m2['name']=f+'_far'; m2['pbrMetallicRoughness']=dict(baseColorTexture=dict(index=0),metallicFactor=0,roughnessFactor=.9); glb(f'ln/{f}_far.glb',[('far',0,np.array(vs*2),np.array(nrm*2),np.array(us*2),np.array([0,1,2,0,2,3,4,5,6,4,6,7,10,9,8,11,10,8,14,13,12,15,14,12]))],[('far',bb.getvalue())],[m2],f+'_far')
        print(f,len(F),'wood +',m*4,'leaf tris',os.path.getsize(f'ln/{f}.glb')//1000,'kB far',os.path.getsize(f'ln/{f}_far.glb')//1000,'kB height',round(float(r['H']-r['g']),1),round(time.time()-r['t'],1),'s',flush=True); del r; gc.collect()
if __name__=='__main__':
    for k in sys.argv[1:] or T_: run(k)
