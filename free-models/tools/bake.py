# cuts a Mint model down, makes a new picture layout and carries colour, normal and roughness/metal over from the full model
import sys; sys.path.insert(0,'/root/w'); from glb import *; import xatlas; from scipy.spatial import cKDTree; from scipy.ndimage import distance_transform_edt as edt
nz=lambda v:v/(np.linalg.norm(v,axis=-1,keepdims=True)+1e-12)
def weld(P,dec=5):
    k,i,inv=np.unique(P.round(dec),axis=0,return_index=True,return_inverse=True); return i,inv.reshape(-1)
def cut(P,I,nt,err=(.01,.03,.08)):
    i,inv=weld(P); V=P[i]; J=inv[I].reshape(-1,3); J=J[(J[:,0]!=J[:,1])&(J[:,1]!=J[:,2])&(J[:,0]!=J[:,2])]; J=J.reshape(-1).astype('u4')
    if len(J)//3<=nt: return V,J.reshape(-1,3)
    vn=np.zeros_like(V); T=J.reshape(-1,3); f=np.cross(V[T[:,1]]-V[T[:,0]],V[T[:,2]]-V[T[:,0]]); [np.add.at(vn,T[:,k],f) for k in range(3)]; vn=nz(vn)
    out=np.zeros(len(J),'u4'); e=np.ptp(V,0).max()
    for opt in(0,8):
        for er in err:
            n=mosimp(out,J,(V/e).astype('f4'),vn.astype('f4'),np.array([.15]*3,'f4'),nt*3,er,opt)
            if 0<n<=nt*3.3: break
        if 0<n<=nt*3.3: break
    J=out[:n].copy(); k,J=np.unique(J,return_inverse=True); return V[k],J.reshape(-1,3)
def corner_normals(V,T,deg=42):
    """smooth where the surface is smooth, hard at real edges"""
    f=np.cross(V[T[:,1]]-V[T[:,0]],V[T[:,2]]-V[T[:,0]]); u=nz(f); c=np.cos(np.radians(deg)); at=[[] for _ in V]
    for t,a in enumerate(T):
        for v in a: at[v].append(t)
    N=np.zeros((len(T),3,3))
    for v,L in enumerate(at):
        L=np.array(L); 
        if not len(L): continue
        D=u[L]@u[L].T; S=(D>c)@f[L]; 
        for q,t in enumerate(L): N[t,np.where(T[t]==v)[0][0]]=S[q]
    return nz(N)
def raster(U,res):
    """triangle and corner weights of every texel"""
    tri=np.full((res,res),-1,'i4'); W=np.zeros((res,res,3),'f4'); V=U*res-.5
    A,B,C=V[:,0],V[:,1],V[:,2]; D=(B[:,0]-A[:,0])*(C[:,1]-A[:,1])-(B[:,1]-A[:,1])*(C[:,0]-A[:,0]); lo=np.maximum(np.floor(V.min(1)).astype(int),0); hi=np.minimum(np.ceil(V.max(1)).astype(int),res-1)
    for t in np.where(np.abs(D)>1e-9)[0]:
        x0,y0=lo[t]; x1,y1=hi[t]
        if x1<x0 or y1<y0: continue
        a,b,c,d=A[t],B[t],C[t],D[t]; gx=np.arange(x0,x1+1)[None]-a[0]; gy=np.arange(y0,y1+1)[:,None]-a[1]
        v=(gx*(c[1]-a[1])-gy*(c[0]-a[0]))/d; w=((b[0]-a[0])*gy-(b[1]-a[1])*gx)/d; u=1-v-w; m=(u>=-.03)&(v>=-.03)&(w>=-.03)
        s=tri[y0:y1+1,x0:x1+1]; s[m]=t; q=W[y0:y1+1,x0:x1+1]; q[...,0][m]=u[m]; q[...,1][m]=v[m]; q[...,2][m]=w[m]
    return tri,W
def tang(P,U):
    e1,e2=P[:,1]-P[:,0],P[:,2]-P[:,0]; d1,d2=U[:,1]-U[:,0],U[:,2]-U[:,0]; r=d1[:,0]*d2[:,1]-d2[:,0]*d1[:,1]; s=np.sign(r)+(r==0); return nz((e1*d2[:,1:]-e2*d1[:,1:])*s[:,None]),nz((e2*d1[:,:1]-e1*d2[:,:1])*s[:,None])
def source(P,N,U,I,T,res=2048):
    F=I.reshape(-1,3); tri,W=raster(U[F],res); m=tri>=0; t=tri[m]; w=W[m][...,None]; g=lambda im:None if im is None else np.asarray(im.convert('RGB').resize((res,res),Image.LANCZOS) if im.size!=(res,res) else im.convert('RGB'))[m]
    p=(P[F[t]]*w).sum(1); n=nz((N[F[t]]*w).sum(1)); b,o,nm=g(T['base']),g(T['orm']),g(T['nor'])
    if nm is not None: ta,bi=tang(P[F],U[F]); x=nm/127.5-1; n=nz(ta[t]*x[:,:1]-bi[t]*x[:,1:2]+n*x[:,2:]); 
    return p,nz((N[F[t]]*w).sum(1)),b,o,n
def atlas(parts,res,pad=3):
    """parts = [(V,T,cornerN)]; gives corner UVs per part"""
    P=np.concatenate([V[T].reshape(-1,3) for V,T,_ in parts]); N=np.concatenate([n.reshape(-1,3) for *_,n in parts]); q=np.repeat(np.arange(len(parts)),[len(T)*3 for _,T,_ in parts])
    k=np.c_[P.round(5),N.round(2),q]; _,i,inv=np.unique(k,axis=0,return_index=True,return_inverse=True); at=xatlas.Atlas(); at.add_mesh(P[i].astype('f4'),inv.reshape(-1,3).astype('u4'),N[i].astype('f4'))
    co=xatlas.ChartOptions(); co.max_iterations=2; co.normal_deviation_weight=1.2; po=xatlas.PackOptions(); po.resolution=res; po.padding=pad; po.bilinear=True; po.bruteForce=False
    at.generate(co,po); _,ix,uv=at[0]
    if at.atlas_count>1:
        s=.93*(at.atlas_count**-.5)*at.texels_per_unit
        while at.atlas_count>1: po.texels_per_unit=s; at=(lambda a:(a.add_mesh(P[i].astype('f4'),inv.reshape(-1,3).astype('u4'),N[i].astype('f4')),a)[1])(xatlas.Atlas()); at.generate(co,po); _,ix,uv=at[0]; s*=.93
    U=uv[ix.reshape(-1)].astype('f8'); sz=np.array([at.width,at.height]); U=U*sz/res if max(sz)<=res else U
    out=[];o=0
    for _,T,_ in parts: out.append(U[o:o+len(T)*3].reshape(-1,3,2)); o+=len(T)*3
    return out,at.utilization
def fill(im,tri):
    i=edt(tri<0,return_distances=False,return_indices=True); return im[i[0],i[1]]
def bake(parts,us,S,res,nw=.015):
    P=np.concatenate([V[T] for V,T,_ in parts]); N=np.concatenate([n for *_,n in parts]); U=np.concatenate(us); tri,W=raster(U,res); m=tri>=0; t=tri[m]; w=W[m][...,None]
    p=(P[t]*w).sum(1); n=nz((N[t]*w).sum(1)); sp,sn,sb,so,snn=S; ext=np.ptp(sp,0).max(); kd=cKDTree(np.c_[sp,sn*ext*nw]); d,j=kd.query(np.c_[p,n*ext*nw],workers=2)
    B=np.zeros((res,res,3),'u1'); B[m]=sb[j]; O=None
    if so is not None: O=np.zeros_like(B); O[m]=so[j]
    # normal picture in the new layout
    ta,bi=tang(P,U); tt=nz(ta[t]-n*(ta[t]*n).sum(1,keepdims=True)); h=np.sign((np.cross(n,tt)*bi[t]).sum(1,keepdims=True)); h[h==0]=1; bt=np.cross(n,tt)*h; x=snn[j]; bad=(x*n).sum(1)<.25; x=np.where(bad[:,None],n,x)
    q=np.stack([(x*tt).sum(1),-(x*bt).sum(1),(x*n).sum(1)],1); M=np.full((res,res,3),(128,128,255),'u1'); M[m]=np.round((nz(q)+1)*127.5)
    return Image.fromarray(fill(B,tri)),(None if O is None else Image.fromarray(fill(O,tri))),Image.fromarray(fill(M,tri)),float(np.median(d)/ext)
def out_part(w,V,T,n,U,off,mat=0):
    P=V[T].reshape(-1,3)-off; n=n.reshape(-1,3); U=U.reshape(-1,2); ta,bi=tang(P.reshape(-1,3,3),U.reshape(-1,3,2)); ta=np.repeat(ta,3,0); bi=np.repeat(bi,3,0); s=np.sign((np.cross(n,ta)*bi).sum(1)); s[s==0]=1
    k=np.c_[P.round(5),n.round(3),U.round(5),s]; _,i,inv=np.unique(k,axis=0,return_index=True,return_inverse=True); inv=inv.reshape(-1); at=np.zeros((len(i),3)); np.add.at(at,inv,ta); g=n[i]; at=nz(at-g*(at*g).sum(1,keepdims=True)); bad=~(np.abs(at).sum(1)>.1); at[bad]=nz(np.cross(g[bad],[0.31,.9,.2]))
    pr=prim(w,P[i],g,U[i],inv,mat); pr['attributes']['TANGENT']=w.acc(np.c_[at,-s[i]].astype('<f4'),'VEC4',34962); return pr
