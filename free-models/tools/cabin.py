# closed cabin: the inside skin of the cab of truck 43 (rays from the driver's place), with holes where its glass is
import bpy
from bake import *; from tree import glb,jpg; import os
from mathutils.bvhtree import BVHTree; from mathutils import Vector; from scipy.ndimage import gaussian_filter,binary_dilation,label
k='refrigerated-truck'; P,N,U,I,T=load(f'dv/{k}/{k}.glb'); e=np.ptp(P,0); g=P[:,1].min(); P=(P-[(P[:,0].min()+P[:,0].max())/2,g,(P[:,2].min()+P[:,2].max())/2])*(np.array([2.5,3.45,7.0])/e); F=I.reshape(-1,3)
bv=BVHTree.FromPolygons([Vector(p) for p in P],[tuple(map(int,f)) for f in F]); B=np.asarray(T['base'].convert('RGB'))/255.
O=np.array([0,1.78,2.45]); lo,hi=np.array([-1.19,1.02,1.62]),np.array([1.19,2.52,3.6])
# six sides seen from the middle: name, forward, right, up, half size right/up
S=[('front',[0,0,1],[-1,0,0],[0,1,0],1.15,.75),('left',[1,0,0],[0,0,1],[0,1,0],.95,.75),('right',[-1,0,0],[0,0,-1],[0,1,0],.95,.75),('back',[0,0,-1],[1,0,0],[0,1,0],1.15,.75),('roof',[0,1,0],[-1,0,0],[0,0,-1],1.15,.95),('floor',[0,-1,0],[-1,0,0],[0,0,1],1.15,.95)]
dep=dict(front=.95,left=1.15,right=1.15,back=.95,roof=.75,floor=.75)
def hit(d):
    d=d/np.linalg.norm(d); t=min(((hi if d[i]>0 else lo)[i]-O[i])/d[i] for i in range(3) if abs(d[i])>1e-6); p,n,i,q=bv.ray_cast(Vector(O),Vector(d),float(t)); lum=1.; sat=0
    if p is not None:
        t=q; f=F[i]; a,b,c=P[f]; v0,v1,v2=b-a,c-a,np.array(p)-a; d00,d01,d11,d20,d21=v0@v0,v0@v1,v1@v1,v2@v0,v2@v1; D=d00*d11-d01*d01+1e-12; v=(d11*d20-d01*d21)/D; w=(d00*d21-d01*d20)/D; u=U[f[0]]*(1-v-w)+U[f[1]]*v+U[f[2]]*w; c=B[int(u[1]*len(B))%len(B),int(u[0]*len(B))%len(B)]; lum=c.mean()
    return O+d*t,lum,p is not None
TX,TY,G=682,512,24; YS=1.22; IN=.035
def rows(a):
    s,y=a; nm,f,r,u,a_,b=S[s]; f,r,u=map(np.array,(f,r,u)); return [hit(f*dep[nm]+r*a_*((x+.5)/TX*2-1)+u*b*(1-(y+.5)/TY*2))[1] for x in range(TX)]
def place(p): q=(p-O); q=q*(1-IN/np.linalg.norm(q)); p=O+q; return np.array([-p[0],(p[1]-1.02)*YS,-(p[2]-2.45)])
if __name__=='__main__':
    from concurrent.futures import ProcessPoolExecutor as PP
    if not os.path.exists('lum.npy'):
        with PP(4) as p: L=np.array(list(p.map(rows,[(s,y) for s in range(6) for y in range(TY)],chunksize=64))).reshape(6,TY,TX)
        np.save('lum.npy',L)
    L=np.load('lum.npy'); im=np.zeros((2*TY,3*TX+2,4),'u1'); lea=np.asarray(Image.open('/mnt/project-files/truck-game/free-assets/surfaces/brown_leather/brown_leather_albedo_1k.jpg').convert('L').resize((512,512)))/255.; lea=lea/gaussian_filter(lea,20,mode='wrap'); lea=np.tile(lea,(2,3))[:TY,:TX]
    V=[];N_=[];U_=[];Q=[]
    for s,(nm,f,r,u,a,b) in enumerate(S):
        l=gaussian_filter(L[s],1.2); yy=np.arange(TY)[:,None]/TY; gl=(l<.6); lb,n=label(gl)
        if nm in('back','floor'): gl[:]=False
        for c in range(1,n+1):
            m=lb==c; ys=np.where(m)[0].mean()/TY
            if m.sum()<9000 or (nm in('front','left','right') and ys>.8): gl[m]=False
        if nm=='front': gl&=yy<.66
        from_edge=__import__('scipy.ndimage',fromlist=['x']).distance_transform_edt(np.pad(gl,1,mode='edge'))[1:-1,1:-1]; hole=(from_edge>7)&(gaussian_filter(l,2)>.2); wind=np.zeros_like(gl)
        for c in range(1,n+1):
            m=lb==c
            if (nm=='left' and m[:,-3:].any() or nm=='right' and m[:,:3].any()) and gl[m].any(): wind|=m&(from_edge>7)
        hole|=wind; 
        if nm in('left','right'):
            hole=(from_edge>9)&~wind; hole=gaussian_filter(hole.astype(float),9)>.5; hole|=gaussian_filter(wind.astype(float),5)>.5
            X_,Y_=np.meshgrid(np.arange(TX),np.arange(TY)); X_=X_ if nm=='left' else TX-1-X_; t_=np.clip((Y_-40)/250.,0,1.15); hole&=~(np.abs(X_-(446+26*t_))<8)|wind
        lb2,n2=label(hole)
        for c in range(1,n2+1):
            if (lb2==c).sum()<2500: hole[lb2==c]=False
        seal=gl&~hole
        if nm in('front','roof'): hole=gaussian_filter((from_edge>7).astype(float),7)>.5
        hs=gaussian_filter(hole.astype(float),1.6); al=np.clip((.5-hs)/.25+.5,0,1); rub=np.clip(gaussian_filter(gl.astype(float),6)*1.7,0,1)*(~hole)
        base=np.array([112,110,105.] if nm in('roof',) else [44,43,42] if nm=='floor' else [84,84,86.]); shade=np.clip(l/.93,.72,1.03)**1.6 if nm in('left','right') else 1.; col=base*((1+(lea-1)*.55)*shade)[...,None]; col=col*(1-rub[...,None]*.8)+np.array([12,12,13])*rub[...,None]*.8
        ox,oy=s%3*TX,s//3*TY; im[oy:oy+TY,ox:ox+TX,:3]=np.clip(col,0,255); im[oy:oy+TY,ox:ox+TX,3]=al*255
        f,r,u=map(np.array,(f,r,u)); o=len(V)
        for y in range(G+1):
            for x in range(G+1): V.append(place(hit(f*dep[nm]+r*a*(x/G*2-1)+u*b*(1-y/G*2))[0])); U_.append([(ox+.5+x/G*(TX-1))/(3*TX+2),(oy+.5+y/G*(TY-1))/(2*TY)])
        for y in range(G):
            for x in range(G): i=o+y*(G+1)+x; Q+=[[i,i+1,i+G+2],[i,i+G+2,i+G+1]]
    V=np.array(V);Q=np.array(Q); c=np.array([0,(O[1]-1.02)*YS,0]); fn=np.cross(V[Q[:,1]]-V[Q[:,0]],V[Q[:,2]]-V[Q[:,0]]); fl=((V[Q].mean(1)-c)*fn).sum(1)>0; Q[fl]=Q[fl][:,::-1]
    # even out small bumps, so that the window edges run straight
    k_,iv=np.unique(V.round(3),axis=0,return_inverse=True); iv=iv.reshape(-1); d=k_-c; r_=np.linalg.norm(d,axis=1); d/=r_[:,None]; E=np.unique(np.sort(np.r_[iv[Q[:,[0,1]]],iv[Q[:,[1,2]]],iv[Q[:,[2,0]]]],1),axis=0); dg=np.bincount(E.reshape(-1),minlength=len(k_))
    for _ in range(14): r_=.4*r_+.6*(np.bincount(E[:,0],r_[E[:,1]],len(k_))+np.bincount(E[:,1],r_[E[:,0]],len(k_)))/dg
    V=(c+d*r_[:,None])[iv]
    k_=np.unique(iv); vn=np.zeros((iv.max()+1,3));  fn=np.cross(V[Q[:,1]]-V[Q[:,0]],V[Q[:,2]]-V[Q[:,0]]); [np.add.at(vn,iv[Q[:,t]],fn) for t in range(3)]; N_=nz(vn)[iv]
    A=im[...,3]; col=fill(im[...,:3],np.where(A>0,0,-1)); I2=Image.fromarray(np.dstack([col,A]),'RGBA').resize((2048,1024),Image.LANCZOS); b=io.BytesIO(); I2.save(b,'PNG',optimize=True); I2.convert('RGBA').resize((1024,512)).save('r/shell.png'); os.makedirs('lc',exist_ok=True)
    glb('lc/cabin_shell.glb',[('cabin_shell',0,V,N_,np.array(U_),Q)],[('cabin_shell',b.getvalue())],[dict(name='cabin_shell',alphaMode='MASK',alphaCutoff=.5,pbrMetallicRoughness=dict(baseColorTexture=dict(index=0),metallicFactor=0,roughnessFactor=.72))],'cabin_shell'); print(len(Q),V.min(0).round(2),V.max(0).round(2),os.path.getsize('lc/cabin_shell.glb')//1000)
